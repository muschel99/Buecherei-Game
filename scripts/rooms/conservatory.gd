class_name Conservatory
extends Node3D
## Glasanbau (Wintergarten) hinter der Bücherei (Etappe 8d, Zettel 03 der Oase – fertiger Zustand; Skizze der Entwicklerin).
## Gehört zum Laden: Man richtet ihn im Gestaltungsmodus ein wie den Laden (Room.extra_build_areas), Besucher gehen hinein,
## stöbern an Regalen und setzen sich zum Lesen (LibraryVisits plant ihre Wege auch hier).
## Gebaut beim Start (Kind des Raums, Room.with_conservatory):
## - Modell assets/models/world/conservatory.glb (tools/blender/build_storybook_conservatory.py): Brüstung aus Backstein, weiße
##   Holzwände mit Glas, Glasdach, Terrakotta-Boden, Stufen in den Garten. Es wird wie draußen beleuchtet (Himmelslicht,
##   main.gd OUTDOOR_LIT_GROUP); Möbel darin bekommen ein weiches Tageslicht von oben (wie im Hinterzimmer).
## - Durchgang in der Rückwand des Ladens (CSG-Loch, Aussparung der Wandfarbe, Sockelleiste unterbrochen, Futter, Zierleisten,
##   Schwelle); seine zwei Glasflügel stehen offen und liegen im Wintergarten flach an der Wand. Die Ziegelhaut der Fassade wird im
##   Durchgang nicht gezeichnet (storybook.gdshaderinc library_cut2).
## - Doppeltür in den Garten (ConservatoryDoors, E), Kollision (Boden, Wände, Rampe über die Stufen), eine Wand zum Aufhängen
##   (Rückwand der Bücherei im Wintergarten), Sperrzonen vor den Türen.
## Maße: GameConfig.conservatory_size (Breite, Tiefe ab der Rückwand); den Rest bringt das Modell mit (Punkt
## „GameSpot_conservatory_room“). Lage: Ursprung des Modells auf der Rückwand des Ladens (LIBRARY_BACK_Z) in der Mitte.

const MODEL := preload("res://assets/models/world/conservatory.glb")
const LEAF := preload("res://assets/models/world/conservatory_door.glb")
const TRIM_MAT := preload("res://assets/materials/wood_dark.tres")
## Außenkante der Ladenrückwand (z im Raum) und ihre Dicke (Mitte bei 4,1)
const LIBRARY_BACK_Z := 4.2
const WALL := 0.2
## Abstand der Fläche zum Einrichten von den Außenkanten (wie im Blender-Script room_info): seitlich, hinten (Hauswand), vorn
const INSET_SIDE := 0.24
const INSET_BACK := 0.12
const INSET_FRONT := 0.23
## Futter und Zierleisten des Durchgangs auf der Ladenseite (m)
const LINING := 0.025
const ARCHITRAVE := 0.08
## So weit stehen die offenen Glasflügel des Durchgangs vor der Ziegelhaut (m)
const LEAF_GAP := 0.025

var room: Room
var info: Dictionary = {}
var doors: ConservatoryDoors


## Fläche zum Einrichten (x/z im Raum des Ladens).
static func build_rect() -> Rect2:
	var size := GameConfig.conservatory_size
	var x := size.x / 2.0 - INSET_SIDE
	return Rect2(-x, LIBRARY_BACK_Z + INSET_BACK, 2.0 * x, size.y - INSET_BACK - INSET_FRONT)


## Durchgang in der Ladenrückwand (x/z im Raum): Besucher dürfen hier gehen, obwohl es keine Fläche zum Einrichten ist.
func passage_rect() -> Rect2:
	if info.is_empty():
		return Rect2()
	var half := float((info.inner as Array)[0]) - LINING
	return Rect2(-half, LIBRARY_BACK_Z - WALL - 0.05, 2.0 * half, WALL + INSET_BACK + 0.1)


func build(owner_room: Room) -> void:
	room = owner_room
	position = Vector3(0.0, 0.0, LIBRARY_BACK_Z)
	var model := MODEL.instantiate() as Node3D
	model.name = "Model"
	add_child(model)
	model.add_to_group(&"outdoor_lit")   # main.gd OUTDOOR_LIT_GROUP
	var spot := model.find_child("GameSpot_conservatory_room", true, false) as Node3D
	if spot:
		var parsed: Variant = JSON.parse_string(str((spot.get_meta("extras", {}) as Dictionary).get("room", "")))
		if parsed is Dictionary:
			info = parsed
	if info.is_empty():
		push_warning("Glasanbau: Angaben im Modell fehlen (GameSpot_conservatory_room)")
		return
	_passage()
	_colliders()
	_inner_leaves()
	_garden_doors()
	_glass_without_shadow(self)
	_daylight()
	_keep_clear(Vector3(0.0, 1.0, -WALL / 2.0 - 0.45), "Vor dem Durchgang zum Wintergarten bitte frei lassen.")
	_keep_clear(Vector3(0.0, 1.0, float(info.skin) + 0.45), "Vor dem Durchgang zum Laden bitte frei lassen.")
	var door: Array = info.door
	_keep_clear(Vector3(0.0, 1.0, float(info.depth) - float(info.wall) - float(door[0]) / 2.0 - 0.05),
		"Hier gehen die Türen zum Garten auf – bitte frei lassen.", Vector3(float(door[0]) * 2.0 + 0.3, 2.0, float(door[0]) + 0.1))
	# Fassaden-Haut im Durchgang nicht zeichnen; Zimmerpflanzen im Wintergarten färben sich im Herbst nicht
	var half := float((info.inner as Array)[0])
	var cut_a := to_global(Vector3(-half, 0.002, -WALL - 0.05))
	var cut_b := to_global(Vector3(half, float((info.inner as Array)[1]), float(info.skin) + 0.015))
	RenderingServer.global_shader_parameter_set(&"library_cut2_min", cut_a.min(cut_b))
	RenderingServer.global_shader_parameter_set(&"library_cut2_max", cut_a.max(cut_b))
	var hw := float(info.half_width)
	var in_a := to_global(Vector3(-hw, -0.2, float(info.skin)))
	var in_b := to_global(Vector3(hw, float(info.ridge) + 0.5, float(info.depth)))
	RenderingServer.global_shader_parameter_set(&"season_inside2_min", in_a.min(in_b))
	RenderingServer.global_shader_parameter_set(&"season_inside2_max", in_a.max(in_b))


## Glas wirft keinen Schatten (die Sonne scheint durch das Dach, nur die Sprossen zeichnen Streifen).
func _glass_without_shadow(node: Node) -> void:
	var mesh_instance := node as MeshInstance3D
	if mesh_instance and mesh_instance.mesh:
		for i in mesh_instance.mesh.get_surface_count():
			var material := mesh_instance.mesh.surface_get_material(i)
			if material and String(material.resource_name).begins_with("Glas"):
				mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_glass_without_shadow(child)


## Durchgang in der Ladenrückwand: CSG-Loch, Aussparung der Wandfarbe, Sockelleiste in zwei Teilen, Futter (durch Wand und
## Ziegelhaut), Zierleisten auf der Ladenseite, Schwelle.
func _passage() -> void:
	var inner: Array = info.inner
	var half := float(inner[0])
	var height := float(inner[1])
	var skin := float(info.skin)
	var shop_wall := room.get_node_or_null("Structure/WallBack") as CSGBox3D
	if shop_wall:
		var hole := CSGBox3D.new()
		hole.name = "ConservatoryHole"
		hole.operation = CSGShape3D.OPERATION_SUBTRACTION
		hole.size = Vector3(half * 2.0, height, WALL * 3.0)
		hole.position = Vector3(0.0, height / 2.0 - shop_wall.position.y, 0.0)
		shop_wall.add_child(hole)
	var paint := room.get_node_or_null("Walls/Back") as PaintableWall
	if paint:
		var u0 := paint.to_local(room.to_global(Vector3(-half, 0.0, LIBRARY_BACK_Z - WALL))).x
		var u1 := paint.to_local(room.to_global(Vector3(half, 0.0, LIBRARY_BACK_Z - WALL))).x
		var a := minf(u0, u1)
		var b := maxf(u0, u1)
		var shapes: Array[PackedVector2Array] = [PackedVector2Array([Vector2(a, 0.0), Vector2(b, 0.0), Vector2(b, height), Vector2(a, height)])]
		paint.set_opening_shapes(shapes)
	var old_skirting := room.get_node_or_null("Structure/SkirtingBack") as Node3D
	if old_skirting:
		old_skirting.visible = false
		var z := old_skirting.position.z
		_room_box("SkirtingBackLeft", Vector3(-3.0, 0.0, z - 0.01), Vector3(-half - ARCHITRAVE, 0.1, z + 0.01))
		_room_box("SkirtingBackRight", Vector3(half + ARCHITRAVE, 0.0, z - 0.01), Vector3(3.0, 0.1, z + 0.01))
	# Futter (Raumkoordinaten des Ladens): von der Innenfläche der Ladenwand bis vor die Ziegelhaut
	var z0 := LIBRARY_BACK_Z - WALL - 0.004
	var z1 := LIBRARY_BACK_Z + skin + 0.004
	_room_box("PassageLiningLeft", Vector3(-half - 0.004, 0.0, z0), Vector3(-half + LINING, height, z1))
	_room_box("PassageLiningRight", Vector3(half - LINING, 0.0, z0), Vector3(half + 0.004, height, z1))
	_room_box("PassageLiningTop", Vector3(-half - 0.004, height - LINING, z0), Vector3(half + 0.004, height + 0.004, z1))
	_room_box("PassageThreshold", Vector3(-half - 0.004, -0.002, z0 - 0.012), Vector3(half + 0.004, 0.012, z1 + 0.004))
	# Zierleisten auf der Ladenseite (1,5 cm vor der Wand)
	var zf := LIBRARY_BACK_Z - WALL
	_room_box("PassageTrimLeft", Vector3(-half - ARCHITRAVE + 0.005, 0.0, zf - 0.015), Vector3(-half + 0.005, height + 0.005, zf + 0.006))
	_room_box("PassageTrimRight", Vector3(half - 0.005, 0.0, zf - 0.015), Vector3(half + ARCHITRAVE - 0.005, height + 0.005, zf + 0.006))
	_room_box("PassageTrimTop", Vector3(-half - ARCHITRAVE + 0.005, height - 0.005, zf - 0.015),
		Vector3(half + ARCHITRAVE - 0.005, height + ARCHITRAVE - 0.005, zf + 0.006))


## Kasten in Raumkoordinaten des Ladens (von a bis b) aus dunklem Holz wie die Leisten im Laden.
func _room_box(box_name: String, a: Vector3, b: Vector3) -> void:
	var mesh := MeshInstance3D.new()
	mesh.name = box_name
	var box := BoxMesh.new()
	box.size = (b - a).abs()
	mesh.mesh = box
	mesh.material_override = TRIM_MAT
	mesh.position = to_local(room.to_global((a + b) / 2.0))
	add_child(mesh)


## Kollision (Ebene world): Boden, Brüstung und Glaswände bis unter das Dach, Schwelle der Gartentür, Pfeiler, Rampe über die Stufen.
## Die Rückwand der Bücherei im Wintergarten ist eine Wand zum Aufhängen (ohne den Durchgang).
func _colliders() -> void:
	var body := StaticBody3D.new()
	body.name = "Body"
	add_child(body)
	var hw := float(info.half_width)
	var depth := float(info.depth)
	var wall := float(info.wall)
	var skin := float(info.skin)
	var ground := float(info.ground)
	var eaves := float(info.eaves)
	var door: Array = info.door
	var door_edge := float(door[0]) + float(door[2])
	_collider(body, Vector3(-hw + wall, -0.3, 0.0), Vector3(hw - wall, 0.0, depth - wall))
	_collider(body, Vector3(-door_edge, -0.3, depth - wall), Vector3(door_edge, 0.005, depth + 0.03))
	for side: float in [-1.0, 1.0]:
		_collider(body, Vector3(side * hw, ground - 0.1, skin), Vector3(side * (hw - wall), eaves, depth))
		_collider(body, Vector3(side * door_edge, ground - 0.1, depth - wall), Vector3(side * (hw - wall), eaves, depth))
	_collider(body, Vector3(-door_edge, float(door[1]), depth - wall), Vector3(door_edge, eaves, depth))
	var pier: Array = info.pier
	if pier.size() == 4:
		_collider(body, Vector3(float(pier[0]), ground - 0.1, float(pier[2])), Vector3(float(pier[1]), eaves, float(pier[3])))
	# Rampe von der Schwelle auf den Rasen (über die Stufen hinweg)
	var steps: Array = info.steps
	var run := float(steps[2]) - float(steps[1])
	var drop := -ground
	var pitch := atan2(drop, run)
	var length := Vector2(run, drop).length()
	var ramp := CollisionShape3D.new()
	var ramp_box := BoxShape3D.new()
	ramp_box.size = Vector3(float(steps[0]) * 2.0, 0.04, length + 0.05)
	ramp.shape = ramp_box
	ramp.transform = Transform3D(Basis(Vector3.RIGHT, pitch), Vector3(0.0, -drop / 2.0 - 0.02 * cos(pitch), float(steps[1]) + run / 2.0))
	body.add_child(ramp)
	# Wand zum Aufhängen: Rückwand der Bücherei im Wintergarten, links und rechts vom Durchgang
	var inner: Array = info.inner
	var half := float(inner[0]) + float(inner[2])
	var hang_walls: Array[Node] = []
	for side: float in [-1.0, 1.0]:
		var hang := StaticBody3D.new()
		hang.name = "HangWallLeft" if side < 0.0 else "HangWallRight"
		add_child(hang)
		_collider(hang, Vector3(side * half, 0.0, skin - 0.03), Vector3(side * (hw - wall), eaves - 0.12, skin))
		hang_walls.append(hang)
	room.add_hang_walls(hang_walls)


func _collider(body: StaticBody3D, a: Vector3, b: Vector3) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = (b - a).abs()
	shape.shape = box
	shape.position = (a + b) / 2.0
	body.add_child(shape)


## Die Glasflügel des Durchgangs stehen offen und liegen im Wintergarten flach an der Wand (vor den weißen Zierleisten).
func _inner_leaves() -> void:
	var leaf: Array = info.leaf
	var half := float((info.door as Array)[0])
	var z := float(info.skin) + LEAF_GAP + float(leaf[2]) / 2.0
	for side: float in [-1.0, 1.0]:
		var hinge := Node3D.new()
		hinge.name = "PassageLeafLeft" if side < 0.0 else "PassageLeafRight"
		hinge.position = Vector3(side * (half - 0.002), 0.0, z)
		hinge.add_to_group(&"outdoor_lit")   # wie der Bau beleuchtet
		add_child(hinge)
		var model := LEAF.instantiate() as Node3D
		model.name = "Leaf"
		# Modell reicht nach -x: rechts um 180° gedreht liegt es nach außen (+x) an der Wand, links so, wie es ist
		if side > 0.0:
			model.rotation.y = PI
		hinge.add_child(model)


func _garden_doors() -> void:
	var door: Array = info.door
	var leaf: Array = info.leaf
	doors = ConservatoryDoors.new()
	doors.name = "GardenDoors"
	doors.add_to_group(&"outdoor_lit")   # wie der Bau beleuchtet
	add_child(doors)
	doors.position = Vector3(0.0, 0.0, float(info.depth) - float(info.wall) / 2.0)
	doors.setup(float(door[0]), float(leaf[1]), float(leaf[2]))


## Weiches Tageslicht für Möbel und Bücher im Wintergarten (nur Innen-Ebene, folgt dem Tag wie das Licht der Fenster).
func _daylight() -> void:
	var rect := build_rect()
	for k in 2:
		var light := OmniLight3D.new()
		light.name = "Daylight%d" % k
		light.shadow_enabled = false
		light.light_color = GameConfig.window_daylight_color
		light.light_energy = GameConfig.window_daylight_energy * GameConfig.conservatory_daylight
		light.light_specular = 0.0
		light.omni_range = 4.2
		light.omni_attenuation = 1.2
		light.light_cull_mask = 1 << (GameConfig.INDOOR_RENDER_LAYER - 1)
		light.light_volumetric_fog_energy = 0.0
		light.position = to_local(room.to_global(Vector3(rect.position.x + rect.size.x * (0.27 + 0.46 * k), 2.6, rect.get_center().y)))
		light.add_to_group(RoomOpenings.DAYLIGHT_GROUP)
		add_child(light)


## Sperrzone (Ebene build_blocker), damit dort nichts hingestellt wird. center in Koordinaten dieses Knotens.
func _keep_clear(center: Vector3, text: String, size: Vector3 = Vector3.ZERO) -> void:
	var area := Area3D.new()
	area.name = "KeepClear"
	area.collision_layer = 16
	area.collision_mask = 0
	area.monitoring = false
	area.set_meta("keep_clear_text", text)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size if size != Vector3.ZERO else Vector3(float((info.inner as Array)[0]) * 2.0 + 0.4, 2.0, 0.9)
	shape.shape = box
	area.add_child(shape)
	area.position = center
	add_child(area)


## Nach dem Laden: Was im Durchgang, davor oder im Schwenkbereich der Gartentür steht, kommt ins Lager – mit einem Hinweis.
func clear_doorways() -> void:
	if info.is_empty():
		return
	var half := float((info.inner as Array)[0]) + 0.1
	var door: Array = info.door
	var zones: Array[AABB] = [
		AABB(to_global(Vector3(-half, 0.05, -WALL - 0.65)), Vector3(half * 2.0, 1.95, WALL + float(info.skin) + 1.25)),
		AABB(to_global(Vector3(-float(door[0]) - 0.1, 0.05, float(info.depth) - float(info.wall) - float(door[0]) - 0.1)),
			Vector3(float(door[0]) * 2.0 + 0.2, 1.95, float(door[0]) + 0.1)),
	]
	var moved := 0
	for item in room.get_placed_furniture():
		if item.data == null or item.data.is_fixed or item.data.is_essential or item.support_uid > 0:
			continue
		var box := _visual_bounds(item)
		if box.size == Vector3.ZERO:
			continue
		for zone in zones:
			if box.intersects(zone):
				Inventory.add_furniture(item.data.get_id(), 1, item.variant)
				for dependent in room.get_dependents(item):
					if dependent.data:
						Inventory.add_furniture(dependent.data.get_id(), 1, dependent.variant)
				room.remove_furniture(item)
				moved += 1
				break
	if moved > 0:
		Notice.post(self, "Für den Durchgang zum Wintergarten ins Lager gelegt: %d" % moved)


func _visual_bounds(node: Node3D) -> AABB:
	var result := AABB()
	var first := true
	for child in node.find_children("*", "VisualInstance3D", true, false):
		var visual := child as VisualInstance3D
		var box := visual.global_transform * visual.get_aabb()
		if first:
			result = box
			first = false
		else:
			result = result.merge(box)
	return result
