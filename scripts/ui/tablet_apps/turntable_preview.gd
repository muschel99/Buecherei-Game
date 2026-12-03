class_name TurntablePreview
extends SubViewport
## Polaroid 2 der App „Fassade“ (seit Etappe 6b): ein Modell dreht sich langsam auf einem runden Sockel
## – die gewählte Theke (show_counter) oder ein Stück Hauswand mit dem Briefkasten (show_letterbox):
## außen der Einwurf auf der Fassade (Anstrich bzw. Stein des Erdgeschosses), innen das Gegenstück.
## Seit Zettel 03b der Oase auch der Glasanbau (show_conservatory): Er schwenkt nur hin und her (dahinter steht die Hauswand),
## je Richtung GameConfig.facade_conservatory_swing Grad.
## Eigene kleine Welt mit warmem Licht wie im Fotostudio; eine Umdrehung dauert
## GameConfig.facade_turntable_period Sekunden.

const BACKGROUND := Color(0.84, 0.78, 0.69)
const PLINTH_COLOR := Color(0.42, 0.3, 0.22)
## Innen: warmer Putz wie im Laden
const INSIDE_PLASTER := Color(0.64, 0.58, 0.5)
const FACADE_PAINT := "res://assets/materials/storybook/facade_paint.tres"
## Wandstück: Breite, Höhe (unten, oben) und Dicke wie die Hauswand am Rückgabekasten (m)
const WALL_WIDTH := 1.1
const WALL_BOTTOM := 0.5
const WALL_TOP := 1.42
const WALL_THICKNESS := 0.2
## Blickrichtung der Kamera (leicht von oben)
const VIEW_DIRECTION := Vector3(0.0, 0.32, 1.0)
## Glasanbau: flacher von vorn (man sieht durchs Glas bis zu den Stufen)
const VIEW_CONSERVATORY := Vector3(0.0, 0.2, 1.0)
const FIELD_OF_VIEW := 32.0

var _pivot: Node3D
var _camera: Camera3D
var _plinth: MeshInstance3D
var _key := ""
## Hin und her statt im Kreis: so weit (Bogenmaß, 0 = dreht sich ganz), Zeit seit dem Start
var _swing := 0.0
var _swing_time := 0.0


func _init() -> void:
	own_world_3d = true
	size = GameConfig.facade_preview_size
	Settings.match_preview_quality(self)  # gleiche Kantenglättung wie das Spiel (kein zweites Vorbereiten der Materialien)
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = BACKGROUND
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.95, 0.88, 0.8)
	environment.ambient_light_energy = 0.35
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	add_child(world_environment)
	# Warmes Hauptlicht mit Schatten von links oben, sanftes Gegenlicht
	var key_light := DirectionalLight3D.new()
	key_light.light_color = Color(1.0, 0.92, 0.8)
	key_light.light_energy = 0.75
	key_light.shadow_enabled = true
	key_light.rotation_degrees = Vector3(-42.0, -35.0, 0.0)
	add_child(key_light)
	var fill := DirectionalLight3D.new()
	fill.light_color = Color(0.85, 0.9, 1.0)
	fill.light_energy = 0.25
	fill.rotation_degrees = Vector3(-20.0, 150.0, 0.0)
	add_child(fill)
	_camera = Camera3D.new()
	_camera.fov = FIELD_OF_VIEW
	add_child(_camera)
	_pivot = Node3D.new()
	_pivot.name = "Pivot"
	add_child(_pivot)
	_plinth = MeshInstance3D.new()
	_plinth.name = "Plinth"
	var disc := CylinderMesh.new()
	disc.height = 0.06
	disc.radial_segments = 64
	_plinth.mesh = disc
	var plinth_material := StandardMaterial3D.new()
	plinth_material.albedo_color = PLINTH_COLOR
	plinth_material.roughness = 0.7
	_plinth.material_override = plinth_material
	add_child(_plinth)
	set_process(false)


## Läuft die Vorschau (dreht sich und wird gezeichnet) oder steht sie?
func set_active(active: bool) -> void:
	render_target_update_mode = SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED
	set_process(active)


func _process(delta: float) -> void:
	if _swing > 0.0:
		_swing_time += delta
		_pivot.rotation.y = sin(_swing_time * TAU / maxf(GameConfig.facade_turntable_period, 1.0)) * _swing
		return
	_pivot.rotate_y(TAU / maxf(GameConfig.facade_turntable_period, 1.0) * delta)


## Zeigt eine Theke (die Kundenseite zuerst schräg zur Kamera).
func show_counter(counter: CounterData) -> void:
	var path := counter.scene_path if counter else ""
	if path == _key:
		return
	_key = path
	_clear(0.5)
	if not path.is_empty() and ResourceLoader.exists(path):
		_pivot.add_child((load(path) as PackedScene).instantiate() as Node3D)
	_frame_camera()


## Zeigt ein Stück Hauswand mit dem Briefkasten: außen der Einwurf auf der Fassade (outside_material =
## Anstrich bzw. Stein des Erdgeschosses), innen das Gegenstück (inside_path).
func show_letterbox(slot: ReturnSlotData, inside_path: String, outside_material: Material) -> void:
	var key := "%s|%s|%s" % [slot.scene_path if slot else "", inside_path, outside_material.get_instance_id() if outside_material else 0]
	if key == _key:
		return
	_key = key
	# Die Straßenseite (-Z) zuerst schräg zur Kamera
	_clear(PI - 0.6)
	# Lage wie am Rückgabekasten: Ursprung in der Mitte der Wand am Boden, +Z = innen, -Z = Straße
	var middle := (WALL_BOTTOM + WALL_TOP) / 2.0
	var height := WALL_TOP - WALL_BOTTOM
	var plaster := StandardMaterial3D.new()
	plaster.albedo_color = INSIDE_PLASTER
	plaster.roughness = 0.95
	_pivot.add_child(_box(Vector3(WALL_WIDTH, height, WALL_THICKNESS), Vector3(0.0, middle, 0.0), plaster))
	var cladding := GameConfig.facade_slot_out
	_pivot.add_child(_box(Vector3(WALL_WIDTH + 0.02, height + 0.02, cladding),
		Vector3(0.0, middle, -WALL_THICKNESS / 2.0 - cladding / 2.0 + 0.002), outside_material))
	if slot and not slot.scene_path.is_empty() and ResourceLoader.exists(slot.scene_path):
		var outside := (load(slot.scene_path) as PackedScene).instantiate() as Node3D
		# wie SlotPoint im Rückgabekasten: zur Straße gedreht, 1 m hoch, auf der Fassade
		outside.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 1.0, -WALL_THICKNESS / 2.0 - cladding))
		_pivot.add_child(outside)
	if not inside_path.is_empty() and ResourceLoader.exists(inside_path):
		var inside := (load(inside_path) as PackedScene).instantiate() as Node3D
		inside.position = Vector3(0.0, 0.0, WALL_THICKNESS / 2.0)
		_pivot.add_child(inside)
	_frame_camera()


## Zeigt den Glasanbau nach dem Entwurf (Streben, Schnörkel, Stufen) von der Gartenseite; er schwenkt nur hin und her.
func show_conservatory(design: Dictionary) -> void:
	var key := "conservatory|%s|%s|%s" % [design.get("conservatory_frame", ""), design.get("conservatory_trim", ""),
		design.get("conservatory_steps", "")]
	if key == _key:
		return
	var keep_time := _key.begins_with("conservatory|")   # beim Umfärben nicht von vorn schwenken
	_key = key
	_clear(0.0)
	var model := Conservatory.make_preview(design)
	# Mitte des Modells auf die Drehachse
	var bounds := FurnitureUtils.get_local_aabb(model)
	model.position = -Vector3(bounds.get_center().x, 0.0, bounds.get_center().z)
	_pivot.add_child(model)
	_swing = deg_to_rad(GameConfig.facade_conservatory_swing)
	if not keep_time:
		_swing_time = 0.0
	_plinth.visible = false   # das Stück Garten ist der Sockel
	_frame_swing(VIEW_CONSERVATORY)


## Material für die Außenseite aus dem Entwurf: Naturstein oder der Anstrich des Erdgeschosses.
static func outside_material_for(design: Dictionary) -> Material:
	var ground := FacadeDesign.get_option("ground", design)
	if ground and ground.material:
		return ground.material
	var paint := FacadeDesign.get_option("ground_color", design)
	var base := load(FACADE_PAINT) as Material if ResourceLoader.exists(FACADE_PAINT) else StandardMaterial3D.new()
	return FurnitureUtils.tinted_material(base, paint.color if paint else Color(0.13, 0.25, 0.18))


## Leert den Drehteller; start = Drehung, mit der es losgeht (dreht sich wieder ganz).
func _clear(start: float = 0.0) -> void:
	for child in _pivot.get_children():
		_pivot.remove_child(child)
		child.queue_free()
	_pivot.rotation = Vector3(0.0, start, 0.0)
	_swing = 0.0
	_plinth.visible = true


func _box(box_size: Vector3, center: Vector3, material: Material) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = box_size
	mesh_instance.mesh = box
	mesh_instance.material_override = material
	mesh_instance.position = center
	return mesh_instance


## Kamera für ein Modell, das nur hin und her schwenkt (±_swing): in jeder Lage ganz im Bild, aber möglichst groß. view = Richtung
## von der Mitte zur Kamera.
func _frame_swing(view: Vector3) -> void:
	var bounds := FurnitureUtils.get_local_aabb(_pivot)
	var target := Vector3(0.0, bounds.get_center().y, 0.0)
	var back := view.normalized()
	var basis := Basis.looking_at(-back, Vector3.UP)
	# Bildwinkel senkrecht (fov) und waagerecht (das Polaroid zeigt etwa ein Quadrat), mit etwas Rand
	var tan_half := tan(deg_to_rad(FIELD_OF_VIEW / 2.0)) * 0.92
	var distance := 0.0
	var depth := 0.0
	for k in 9:
		var turn := Basis(Vector3.UP, lerpf(-_swing, _swing, k / 8.0))
		for i in 8:
			var q := turn * bounds.get_endpoint(i) - target
			var toward := q.dot(back)
			distance = maxf(distance, toward + maxf(absf(q.dot(basis.x)), absf(q.dot(basis.y))) / tan_half)
			depth = maxf(depth, absf(toward))
	_camera.transform = Transform3D(basis, target + back * distance)
	_camera.near = maxf(distance - depth * 1.5, 0.05)
	_camera.far = distance + depth * 2.0


## Kamera so, dass das Modell beim Drehen nie aus dem Bild ragt; der Sockel liegt darunter.
func _frame_camera() -> void:
	var bounds := FurnitureUtils.get_local_aabb(_pivot)
	if bounds.size == Vector3.ZERO:
		bounds = AABB(Vector3(-0.5, 0.0, -0.5), Vector3.ONE)
	# Drehung um die Mitte: Radius in der Waagerechten, Höhe bleibt
	var flat := maxf(Vector2(bounds.position.x, bounds.position.z).length(), Vector2(bounds.end.x, bounds.end.z).length())
	flat = maxf(flat, Vector2(bounds.position.x, bounds.end.z).length())
	flat = maxf(flat, Vector2(bounds.end.x, bounds.position.z).length())
	var bottom := bounds.position.y
	var top := bounds.end.y
	var plinth_mesh := _plinth.mesh as CylinderMesh
	plinth_mesh.top_radius = flat * 0.82
	plinth_mesh.bottom_radius = flat * 0.84
	_plinth.position = Vector3(0.0, bottom - plinth_mesh.height / 2.0 - 0.005, 0.0)
	var center := Vector3(0.0, (bottom + top) / 2.0 - 0.03, 0.0)
	var radius := Vector2(flat, (top - bottom) / 2.0).length()
	var distance := radius / sin(deg_to_rad(FIELD_OF_VIEW / 2.0)) * 0.98
	var eye := center + VIEW_DIRECTION.normalized() * distance
	_camera.transform = Transform3D(Basis.looking_at(center - eye, Vector3.UP), eye)
	_camera.near = maxf(distance - radius * 2.5, 0.05)
	_camera.far = distance + radius * 3.0
