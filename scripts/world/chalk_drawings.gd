class_name ChalkDrawings
extends Node3D
## Kreidebilder auf den Gehwegen (seit der Design-Runde „22 Verbesserungen“): Himmel und Hölle, Sonne, Blumen, Katze … liegen
## als dünne Flächen knapp über dem Pflaster (Shader assets/shaders/chalk_drawing.gdshader, Bilder assets/textures/chalk/).
## Regen wäscht sie langsam und ungleichmäßig weg. Jeden Morgen werden weggewaschene (und ein paar andere) Bilder neu gemalt –
## an einem anderen freien Platz, aber nur, wo man gerade nicht hinschaut (StreetLife.is_visible_spot): Nichts erscheint
## oder verschwindet vor den Augen. Draußen wird nichts gespeichert – nach dem Laden liegen neue Bilder.
## Plätze: auf beiden Gehwegen entlang der Straße, nicht vor der Bücherei (dort ist der Draußen-Raum zum Gestalten) und nur,
## wo nichts steht (Abfrage der Kollision: Häuser, Treppen, Straßenmöbel, Möbel, Sperrzonen).
## Werte: GameConfig, Abschnitt „Kreidebilder“. Liegt unter „Outside“ (main.gd).

const TEXTURE_DIR := "res://assets/textures/chalk/"
## Kollision, die einen Platz belegt: world (1), furniture (4), build_blocker (5)
const BLOCKING_MASK := 1 | 8 | 16
## Mögliche Plätze: so weit entlang der Straße (x), in diesem Abstand
const SPOT_RANGE := 14.0
const SPOT_STEP := 1.5
## Vor der Bücherei (Draußen-Raum) und ein Stück daneben bleibt frei
const LIBRARY_KEEP_CLEAR := 4.6

var _rng := RandomNumberGenerator.new()
var _textures := {}  # Name → Texture2D
## Mögliche Plätze auf den Gehwegen: Vector3(x, z, 0) – ob dort ein Bild Platz hat, wird je Bild mit seiner Größe geprüft.
## Auch die liegenden Bilder merken sich ihren Platz so: Vector3(x, z, Drehung in rad).
var _candidates: Array[Vector3] = []
## Liegende Bilder: {"name", "spot" (Vector3), "mesh", "material", "wash", "renew"}
var _items: Array[Dictionary] = []
var _street_life: Node
## Höhe des Gehwegs in diesem Knoten (StreetLayout rechnet in der Hauptszene, „Outside“ liegt tiefer)
var _ground := 0.0
var _timer := 0.0
var _ready_done := false


func _ready() -> void:
	_rng.randomize()
	for drawing_name: String in GameConfig.chalk_drawings:
		var path := TEXTURE_DIR + drawing_name + ".png"
		if ResourceLoader.exists(path):
			_textures[drawing_name] = load(path)
	GameClock.morning.connect(_on_morning)
	_setup.call_deferred()


func _setup() -> void:
	# Erst prüfen, wenn alles draußen steht und die Physik es kennt
	await get_tree().physics_frame
	await get_tree().physics_frame
	_street_life = get_parent().get_node_or_null("StreetLife")
	_ground = to_local(Vector3(0.0, StreetLayout.ground_y(), 0.0)).y
	var z_near := (StreetLayout.HOUSE_FRONT + StreetLayout.curb_z()) / 2.0
	var z_far := (StreetLayout.far_curb_z() + StreetLayout.opposite_front_z()) / 2.0
	var x := -SPOT_RANGE
	while x <= SPOT_RANGE:
		if absf(x) > LIBRARY_KEEP_CLEAR:
			_candidates.append(Vector3(x, z_near, 0.0))
		_candidates.append(Vector3(x, z_far, 0.0))
		x += SPOT_STEP
	for i in GameConfig.chalk_count:
		_add_drawing(true)
	_ready_done = true


func _process(delta: float) -> void:
	if not _ready_done:
		return
	# Regen wäscht die Kreide weg
	if Weather.rain > 0.01:
		for item in _items:
			item.wash = minf(1.0, item.wash + Weather.rain * delta / GameConfig.chalk_wash_seconds)
			item.material.set_shader_parameter("wash", item.wash)
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = 2.0
	# Neu malen, wo man gerade nicht hinschaut (der alte und der neue Platz)
	for item in _items.duplicate():
		if item.renew and not _is_seen(item.spot, item.name):
			_remove(item)
			if not _add_drawing(false):
				break


## Jeden Morgen: weggewaschene Bilder und ein paar andere werden neu gemalt (sobald niemand hinschaut).
func _on_morning(_day: int) -> void:
	for item in _items:
		if item.wash >= GameConfig.chalk_renew_wash or _rng.randf() < GameConfig.chalk_renew_share:
			item.renew = true
	# Fehlen welche (zu wenig Platz beim letzten Mal), noch einmal versuchen
	while _items.size() < GameConfig.chalk_count:
		if not _add_drawing(false):
			break


## Ein neues Bild auf einen freien Platz legen (nicht dort, wo man gerade hinschaut – außer beim Start).
func _add_drawing(at_start: bool) -> bool:
	var names: Array = _textures.keys().filter(_not_shown)
	if names.is_empty():
		return false
	var drawing_name: String = names[_rng.randi() % names.size()]
	var size_m: Vector2 = GameConfig.chalk_drawings[drawing_name]
	var order := range(_candidates.size())
	order.shuffle()
	for index: int in order:
		var base := _candidates[index]
		# Mit der Länge entlang der Straße, etwas schief (Himmel und Hölle fast gerade)
		var tilt := deg_to_rad(_rng.randf_range(-4.0, 4.0) if drawing_name == "hopscotch" else _rng.randf_range(-25.0, 25.0))
		var spot := Vector3(base.x + _rng.randf_range(-0.4, 0.4), base.y + _rng.randf_range(-0.25, 0.25), PI / 2.0 + tilt)
		if _rng.randf() < 0.5:
			spot.z += PI
		if not _far_from_others(spot) or not _is_free(spot, size_m):
			continue
		if not at_start and _is_seen(spot, drawing_name):
			continue
		_items.append(_create(drawing_name, spot, size_m, _rng.randf_range(0.0, 0.3) if at_start else 0.0))
		return true
	return false


## Für Testbilder (--chalk im Bildwerkzeug): genau diese Bilder auf die freien Plätze nahe near (x, z) legen.
func show_for_test(names: PackedStringArray, near: Vector2) -> void:
	for item in _items.duplicate():
		_remove(item)
	var order := _candidates.duplicate()
	order.sort_custom(func(a: Vector3, b: Vector3) -> bool:
		return Vector2(a.x, a.y).distance_to(near) < Vector2(b.x, b.y).distance_to(near))
	for drawing_name in names:
		if not _textures.has(drawing_name):
			continue
		var size_m: Vector2 = GameConfig.chalk_drawings[drawing_name]
		for base in order:
			var spot := Vector3(base.x, base.y, PI / 2.0 + deg_to_rad(_rng.randf_range(-8.0, 8.0)))
			var crowded := false
			for item in _items:
				if Vector2(spot.x, spot.y).distance_to(Vector2(item.spot.x, item.spot.y)) < (size_m.y + 0.8):
					crowded = true
			if not crowded and _is_free(spot, size_m):
				_items.append(_create(drawing_name, spot, size_m, 0.0))
				break


func _not_shown(drawing_name: String) -> bool:
	for item in _items:
		if item.name == drawing_name:
			return false
	return true


func _far_from_others(spot: Vector3) -> bool:
	for item in _items:
		if Vector2(spot.x, spot.y).distance_to(Vector2(item.spot.x, item.spot.y)) < GameConfig.chalk_min_distance:
			return false
	return true


## Steht dort nichts? (Kasten in Bildgröße plus Rand, knapp über dem Gehweg bis Kniehöhe)
func _is_free(spot: Vector3, size_m: Vector2) -> bool:
	var space := get_world_3d().direct_space_state
	var box := BoxShape3D.new()
	box.size = Vector3(size_m.x + 0.4, 0.8, size_m.y + 0.4)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.collision_mask = BLOCKING_MASK
	query.collide_with_areas = false
	query.transform = global_transform * Transform3D(Basis(Vector3.UP, spot.z), Vector3(spot.x, _ground + 0.48, spot.y))
	if not space.intersect_shape(query, 1).is_empty():
		return false
	# Der Boden darunter muss Gehweg sein (nicht Fahrbahn, nicht Treppe): Strahl von oben
	var ray := PhysicsRayQueryParameters3D.create(global_transform * Vector3(spot.x, _ground + 0.5, spot.y),
		global_transform * Vector3(spot.x, _ground - 0.3, spot.y), 1)
	var hit := space.intersect_ray(ray)
	return not hit.is_empty() and absf(to_local(hit.position).y - _ground) < 0.03


## Sieht man den Platz gerade? (Mitte und die beiden Enden)
func _is_seen(spot: Vector3, drawing_name: String) -> bool:
	if _street_life == null or not _street_life.has_method("is_visible_spot"):
		return false
	var size_m: Vector2 = GameConfig.chalk_drawings.get(drawing_name, Vector2.ONE)
	var along := Vector2(sin(spot.z), cos(spot.z)) * size_m.y * 0.45
	for p: Vector2 in [Vector2(spot.x, spot.y), Vector2(spot.x, spot.y) + along, Vector2(spot.x, spot.y) - along]:
		if _street_life.is_visible_spot(p, 0.1, size_m.x * 0.5):
			return true
	return false


func _create(drawing_name: String, spot: Vector3, size_m: Vector2, wash: float) -> Dictionary:
	var mesh := MeshInstance3D.new()
	mesh.name = "Chalk_" + drawing_name
	var plane := PlaneMesh.new()
	plane.size = size_m
	mesh.mesh = plane
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = load("res://assets/shaders/chalk_drawing.gdshader")
	material.set_shader_parameter("drawing", _textures[drawing_name])
	material.set_shader_parameter("size_m", size_m)
	material.set_shader_parameter("opacity", GameConfig.chalk_opacity)
	material.set_shader_parameter("wash", wash)
	mesh.material_override = material
	# 4 mm über dem Pflaster (nie in derselben Ebene – sonst flimmert es)
	mesh.transform = Transform3D(Basis(Vector3.UP, spot.z), Vector3(spot.x, _ground + 0.004, spot.y))
	add_child(mesh)
	return {"name": drawing_name, "spot": spot, "mesh": mesh, "material": material, "wash": wash, "renew": false}


func _remove(item: Dictionary) -> void:
	_items.erase(item)
	(item.mesh as Node).queue_free()
