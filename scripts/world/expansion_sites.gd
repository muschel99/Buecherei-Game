class_name ExpansionSites
extends Node
## Baut die Sperren der Erweiterungen in der Welt auf und ab (Story „Das Buch der Torgasse“, Stand: Autoload Expansions):
## - terrace: altes Gerümpel an der Hauswand vor der Bücherei
## - garden: eingestürzter Torbogen mit Bretterwand und Schutthaufen statt des Gartentors (AlleyGate)
## - conservatory: Bretter im Durchgang vom Laden, Bretter an der Gartentür, blindes (verstaubtes) Glas
## - cottage: Bretter an Tür und Fenstern des Holzhäuschens, die Tür geht nicht auf
## Solange die Handwerker arbeiten (BUILDING), steht eine kleine Baustelle davor. Modelle: assets/models/world/blockades/
## (tools/blender/build_storybook_blockades.py). main.gd legt den Knoten nach dem Laden an: Was gesperrt ist, steht sofort da.
## Wird später etwas fertig, verschwindet die Sperre nur, wenn gerade niemand hinsieht (oder beim Schlafen).

const FOLDER := "res://assets/models/world/blockades/"
## Verstaubtes Glas (solange der Glasanbau gesperrt ist): undurchsichtig, matt
const DUSTY_COLOR := Color(0.78, 0.79, 0.73)

var _life: StreetLife
var _room: Room
var _gate: AlleyGate
var _cottage: Node3D
var _cottage_door: Door
## id -> was dafür gerade in der Welt steht (Knoten), wird beim Öffnen entfernt
var _parts: Dictionary = {}
## id -> Baustelle davor
var _works: Dictionary = {}
## id -> Stand, der gerade zu sehen ist (Expansions.State)
var _shown: Dictionary = {}
var _check := 0.0
var _asleep := false


func _ready() -> void:
	_room = Lending.find_room()
	_gate = get_tree().get_first_node_in_group(AlleyGate.GROUP) as AlleyGate
	var outside := get_parent().get_node_or_null("Outside") as Node3D
	if outside:
		_cottage = outside.find_child("Cottage", true, false) as Node3D
	if _cottage:
		_cottage_door = _cottage.get_node_or_null("Door") as Door
	for data in Expansions.all():
		_apply(data.id)
	GameClock.woke_up.connect(_on_woke_up)
	_ensure_bed()


func _process(delta: float) -> void:
	_check -= delta
	if _check > 0.0:
		return
	_check = GameConfig.expansion_swap_check
	for data in Expansions.all():
		if int(_shown.get(data.id, -1)) != Expansions.state(data.id) and not _is_seen(data.id):
			_apply(data.id)


## Solange das Holzhäuschen nicht hergerichtet ist, schläft man im Hinterzimmer auf Herrn Quasts altem Bett (Kopfteil an der Wand
## zum Laden, neben der Tür).
func _ensure_bed() -> void:
	if Expansions.is_done("cottage") or _room == null or not _room.with_back_room:
		return
	var id := BackRoom.OLD_BED_ID
	var bed := Catalog.get_furniture(id)
	if bed == null or _room.count_placed(id) > 0 or Inventory.get_total_count(id) > 0:
		return
	var area := BackRoom.back_area()
	var size := bed.get_footprint_size()
	var spot := Vector3(area.position.x + 0.04 + size.y / 2.0, 0.0, area.position.y + 0.03 + size.x / 2.0)
	_room.add_furniture(bed, _room.global_transform * Transform3D(Basis(Vector3.UP, PI / 2.0), spot), null)


## Beim Aufwachen ist das Bild noch dunkel: sofort umbauen.
func _on_woke_up() -> void:
	for data in Expansions.all():
		if int(_shown.get(data.id, -1)) != Expansions.state(data.id):
			_apply(data.id)


## Den jetzigen Stand zeigen.
func _apply(id: String) -> void:
	var state := Expansions.state(id)
	_shown[id] = state
	var locked := state != Expansions.State.DONE
	if locked and not _parts.has(id):
		_parts[id] = _block(id)
	elif not locked and _parts.has(id):
		for node: Node in _parts[id]:
			if is_instance_valid(node):
				node.queue_free()
		_parts.erase(id)
		_unblock(id)
	var building := state == Expansions.State.BUILDING
	if building and not _works.has(id):
		var works := _add_works(id)
		if works:
			_works[id] = works
	elif not building and _works.has(id):
		(_works[id] as Node).queue_free()
		_works.erase(id)
	_refresh_paths.call_deferred()


## Wege neu: Gäste im Laden, Spaziergänger draußen, Wegenetz im Garten.
func _refresh_paths() -> void:
	# (erst wenn die alten Kollisionen wirklich weg sind)
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	if _room:
		_room.layout_changed.emit()
	var garden := get_tree().get_first_node_in_group(GardenArea.GROUP) as GardenArea
	if garden:
		garden.rescan()
	var life := _street_life()
	if life:
		life.refresh_static_obstacles()


func _street_life() -> StreetLife:
	if not is_instance_valid(_life):
		_life = get_tree().get_first_node_in_group(StreetLife.GROUP) as StreetLife
	return _life


# --- Sperren aufbauen ---

func _block(id: String) -> Array[Node]:
	match id:
		"terrace":
			return _block_terrace()
		"garden":
			return _block_garden()
		"conservatory":
			return _block_conservatory()
		"cottage":
			return _block_cottage()
	return []


func _unblock(id: String) -> void:
	match id:
		"garden":
			if _gate:
				_gate.set_blocked(false)
		"conservatory":
			_set_glass_dusty(false)
			if _room and _room.conservatory:
				_room.conservatory.set_passage_boarded(false)
				if _room.conservatory.doors:
					_room.conservatory.doors.set_locked(false)
		"cottage":
			if _cottage_door:
				_cottage_door.set_locked(false)


## Altes Gerümpel an der Hauswand neben dem Schaufenster; Passanten gehen außen herum.
func _block_terrace() -> Array[Node]:
	var holder := Node3D.new()
	holder.name = "BlockadeTerrace"
	get_parent().get_node("Outside").add_child(holder)
	holder.global_position = Vector3(GameConfig.terrace_junk_x, StreetLayout.ground_y(), StreetLayout.HOUSE_FRONT)
	holder.rotation.y = PI   # Modell: +z zur Straße (die Straße liegt bei -z)
	holder.add_child(_model("terrace"))
	var body := _body(holder)
	_box(body, Vector3(-0.42, 0.36, 0.34), Vector3(1.12, 0.72, 0.66))
	_box(body, Vector3(0.56, 0.3, 0.31), Vector3(0.48, 0.6, 0.48))
	for x: float in [-0.72, -0.25, 0.2, 0.58]:
		var obstacle := StreetObstacle.new()
		obstacle.radius = 0.4
		obstacle.position = Vector3(x, 0.0, 0.36)
		holder.add_child(obstacle)
	return [holder]


## Der eingestürzte Torbogen statt des Gartentors.
func _block_garden() -> Array[Node]:
	if _gate == null:
		return []
	_gate.set_blocked(true)
	var holder := Node3D.new()
	holder.name = "BlockadeGarden"
	_gate.get_parent().add_child(holder)
	holder.transform = _gate.transform
	holder.add_child(_model("alley"))
	var body := _body(holder)
	# Pfeiler und Bretterwand, davor der Haufen als schräge Hülle (man klettert nicht hinauf: oben steht die Wand, vorn ist es steil)
	_box(body, Vector3(0.0, 1.6, 0.21), Vector3(2.83, 3.2, 0.42))
	_box(body, Vector3(1.36, 1.2, -0.16), Vector3(0.04, 2.4, 0.3))
	var shape := CollisionShape3D.new()
	var hull := ConvexPolygonShape3D.new()
	hull.points = PackedVector3Array([Vector3(-1.4, 0, 0), Vector3(1.4, 0, 0), Vector3(-1.3, 0, -1.25), Vector3(1.3, 0, -1.25),
		Vector3(-1.4, 0.5, 0), Vector3(1.4, 0.5, 0), Vector3(-0.8, 1.15, 0), Vector3(0.9, 1.15, 0), Vector3(-0.7, 0.55, -0.95),
		Vector3(0.8, 0.55, -0.95), Vector3(-1.25, 0.3, -0.9), Vector3(1.25, 0.3, -0.9)])
	shape.shape = hull
	body.add_child(shape)
	return [holder]


## Bretter im Durchgang vom Laden und außen an der Gartentür, blindes Glas.
func _block_conservatory() -> Array[Node]:
	if _room == null or _room.conservatory == null or _room.conservatory.info.is_empty():
		return []
	var nodes: Array[Node] = []
	var conservatory := _room.conservatory
	var opening := conservatory.passage_opening()
	var passage := Node3D.new()
	passage.name = "BlockadePassage"
	_room.add_child(passage)
	passage.position = Vector3(opening.get_center().x, 0.0, Conservatory.LIBRARY_BACK_Z - Conservatory.WALL)
	passage.add_child(_model("passage"))
	var body := _body(passage)
	_box(body, Vector3(0.0, opening.size.y / 2.0, 0.12), Vector3(opening.size.x, opening.size.y, 0.12))
	nodes.append(passage)
	var doors := conservatory.doors
	if doors:
		doors.set_locked(true)
		var boards := Node3D.new()
		boards.name = "BlockadeGardenDoor"
		boards.add_to_group(&"outdoor_lit")
		conservatory.add_child(boards)
		boards.transform = doors.transform
		boards.add_child(_model("glass_door"))
		nodes.append(boards)
	_set_glass_dusty(true)
	conservatory.set_passage_boarded(true)
	return nodes


## Bretter vor Tür und Fenstern des Holzhäuschens.
func _block_cottage() -> Array[Node]:
	if _cottage == null:
		return []
	if _cottage_door:
		_cottage_door.set_locked(true)
	var boards := Node3D.new()
	boards.name = "BlockadeCottage"
	_cottage.add_child(boards)
	boards.add_child(_model("cottage"))
	return [boards]


## Glas des Wintergartens blind vor Staub (true) oder wieder klar.
func _set_glass_dusty(dusty: bool) -> void:
	if _room == null or _room.conservatory == null:
		return
	var dust: StandardMaterial3D = null
	if dusty:
		dust = StandardMaterial3D.new()
		dust.albedo_color = DUSTY_COLOR
		dust.roughness = 0.95
		dust.metallic_specular = 0.2
		# ein Hauch eigenes Licht: Tageslicht scheint durch den Staub
		dust.emission_enabled = true
		dust.emission = DUSTY_COLOR
		dust.emission_energy_multiplier = 0.08
		var noise := FastNoiseLite.new()
		noise.frequency = 0.012
		noise.fractal_octaves = 3
		var gradient := Gradient.new()
		gradient.set_color(0, Color(0.72, 0.72, 0.68))
		gradient.set_color(1, Color(1.0, 1.0, 0.97))
		var texture := NoiseTexture2D.new()
		texture.noise = noise
		texture.color_ramp = gradient
		texture.seamless = true
		dust.albedo_texture = texture
		dust.uv1_triplanar = true
		dust.uv1_scale = Vector3.ONE * 0.7
	for node in _room.conservatory.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh == null:
			continue
		for i in mesh_instance.mesh.get_surface_count():
			var material := mesh_instance.mesh.surface_get_material(i)
			if material and String(material.resource_name).begins_with("Glas"):
				mesh_instance.set_surface_override_material(i, dust)


## Kleine Baustelle (Böcke, Werkzeugkiste …) neben der Sperre – am ersten freien Platz (steht überall schon etwas: keine).
func _add_works(id: String) -> Node3D:
	var parent := get_parent().get_node("Outside") as Node3D
	var spots: Array[Transform3D] = []
	match id:
		"terrace":
			spots = [_spot(Vector3(GameConfig.terrace_junk_x + 1.75, StreetLayout.ground_y(), StreetLayout.HOUSE_FRONT - 0.4), 180.0)]
		"garden":
			spots = [_gate.global_transform * _spot(Vector3(-0.55, 0.0, -2.0), 86.0)]
		"conservatory":
			parent = _room
			var x := _room.conservatory.passage_opening().get_center().x + 0.2
			spots = [_room.global_transform * _spot(Vector3(x, 0.0, Conservatory.LIBRARY_BACK_Z - 0.75), 180.0)]
		"cottage":
			spots = [_cottage.global_transform * _spot(Vector3(2.0, 0.0, 3.2), 12.0),
				_cottage.global_transform * _spot(Vector3(-2.0, 0.0, 3.2), -10.0)]
	for spot in spots:
		if _is_taken(spot.origin):
			continue
		var works := Node3D.new()
		works.name = "Works" + id.capitalize()
		works.add_child(_model("works"))
		parent.add_child(works)
		works.global_transform = spot
		var body := _body(works)
		_box(body, Vector3(0.0, 0.35, 0.0), Vector3(1.4, 0.7, 0.46))
		if id == "terrace" or id == "garden":
			for x: float in [-0.5, 0.0, 0.5]:
				var obstacle := StreetObstacle.new()
				obstacle.radius = 0.4
				obstacle.position = Vector3(x, 0.0, 0.0)
				works.add_child(obstacle)
		return works
	return null


func _spot(at: Vector3, turn: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), at)


## Steht dort (Welt) schon ein Möbelstück?
func _is_taken(at: Vector3) -> bool:
	for node in get_tree().get_nodes_in_group(SaveManager.PERSIST_GROUP):
		if not node is Room:
			continue
		for item in (node as Room).get_placed_furniture():
			if item.data and item.global_position.distance_to(at) < 0.9 + item.data.get_footprint_size().length() / 2.0:
				return true
	return false


func _model(model_name: String) -> Node3D:
	var scene := load(FOLDER + model_name + ".glb") as PackedScene
	var model := scene.instantiate() as Node3D
	model.name = "Model"
	return model


func _body(parent: Node3D) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1   # Ebene "world": sperrt den Weg und die Sicht
	body.collision_mask = 0
	parent.add_child(body)
	return body


func _box(body: StaticBody3D, center: Vector3, size: Vector3) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = center
	body.add_child(shape)


# --- Sieht gerade jemand hin? ---

## Liegt die Baustelle im Blickfeld? (ein paar Punkte der Sperre, mit freier Sicht; ganz nah dran zählt immer als gesehen)
func _is_seen(id: String) -> bool:
	var camera := get_viewport().get_camera_3d()
	var life := _street_life()
	if camera == null or life == null:
		return false
	for point in _watch_points(id):
		if camera.global_position.distance_to(point) < 2.5 or life.is_visible_point(point):
			return true
	return false


func _watch_points(id: String) -> Array[Vector3]:
	var points: Array[Vector3] = []
	var base: Node3D = null
	var offsets: Array[Vector3] = []
	match id:
		"terrace":
			for x: float in [-0.8, 0.0, 0.8, 1.8]:
				points.append(Vector3(GameConfig.terrace_junk_x + x, StreetLayout.ground_y() + 0.6, StreetLayout.HOUSE_FRONT - 0.75))
		"garden":
			base = _gate
			offsets = [Vector3(0, 1.4, -1.4), Vector3(0, 3.0, -0.1), Vector3(-1.1, 2.4, -0.1), Vector3(1.1, 2.4, -0.1), Vector3(0, 2.2, 0.7)]
		"conservatory":
			if _room and _room.conservatory:
				points.append(_room.to_global(Vector3(_room.conservatory.passage_opening().get_center().x, 1.2, Conservatory.LIBRARY_BACK_Z - 0.5)))
				points.append(_room.to_global(Vector3(_room.conservatory.passage_opening().get_center().x, 2.2, Conservatory.LIBRARY_BACK_Z - 0.5)))
				if _room.conservatory.doors:
					points.append(_room.conservatory.doors.to_global(Vector3(0.0, 1.2, 0.6)))
					points.append(_room.conservatory.doors.to_global(Vector3(0.0, 2.6, 0.8)))
		"cottage":
			base = _cottage
			offsets = [Vector3(0, 1.3, 2.9), Vector3(-1.8, 1.5, 2.9), Vector3(1.8, 1.5, 2.9), Vector3(2.0, 0.5, 3.6)]
	if base:
		for offset in offsets:
			points.append(base.to_global(offset))
	return points
