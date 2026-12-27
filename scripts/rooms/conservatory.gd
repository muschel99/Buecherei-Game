class_name Conservatory
extends Node3D
## Glasanbau (Wintergarten) hinter der Bücherei (Etappe 8d, Zettel 03 der Oase; Umbau nach der Testrunde, Wünsche der
## Entwicklerin: ebenerdig mit den Stufen innen, größer und zur Seite gerückt, mit der Ecke des Hinterzimmers darin, abgeschrägte
## Ecken, Walmdach, Tür auf der schrägen Ecke zur Gasse, breiter Bogen als Durchgang).
## Gehört zum Laden: Man richtet ihn im Gestaltungsmodus ein wie den Laden (Fläche: has_build_point, Raster: build_rects), Besucher
## gehen hinein, stöbern an Regalen und setzen sich zum Lesen (LibraryVisits plant ihre Wege auch hier). Sein Boden liegt tiefer als
## der Laden (Höhe des Gartens): floor_offset sagt, wie tief der Boden an einer Stelle liegt (Room.floor_offset, Besucher).
## Gebaut beim Start (Kind des Raums, Room.with_conservatory):
## - Modell assets/models/world/conservatory.glb (tools/blender/build_storybook_conservatory.py): Brüstung aus Backstein, weiße
##   Holzwände mit Glas, Walmdach aus Glas, Terrakotta-Boden, halbrunde Stufen vom Durchgang hinunter. Es wird wie draußen
##   beleuchtet (Himmelslicht, main.gd OUTDOOR_LIT_GROUP); Möbel darin bekommen ein weiches Tageslicht von oben.
## - Durchgang in der Rückwand des Ladens als breiter, flacher Bogen (CSG-Loch, Aussparung der Wandfarbe, Sockelleiste
##   unterbrochen, Futter und Zierleisten als gebogene Leisten, Schwelle). Die Ziegelhaut der Fassade wird im Bogen nicht
##   gezeichnet (storybook.gdshaderinc library_cut2 mit Bogen library_cut2_arch).
## - Doppeltür auf der linken schrägen Ecke (ConservatoryDoors, E), Kollision (Boden, Wände, Schräge über die Stufen, Schwelle),
##   Wände zum Aufhängen (Rückwand der Bücherei, Ziegelhaut des Hinterzimmers), Sperrzonen vor dem Durchgang, auf den Stufen und
##   innen vor der Tür (sie geht nach außen auf).
## - Farben nach der App „Fassade“ (Zettel 03b der Oase, Reiter „Glasanbau“): Streben, Schnörkel und Stufen haben im Modell eigene
##   Materialien (DESIGN_SURFACES); apply_design ersetzt sie nach der gebauten Wahl (FacadeDesign.changed) – auch an den Türflügeln.
##   make_preview baut daraus das Modell fürs Polaroid der App.
## Maße: GameConfig.conservatory_* ; den Rest bringt das Modell mit (Punkt „GameSpot_conservatory_room“, Modell-Koordinaten:
## Ursprung auf der Rückwand des Ladens (LIBRARY_BACK_Z) bei x = 0, x wie im Laden).

const MODEL := preload("res://assets/models/world/conservatory.glb")
const TRIM_MAT := preload("res://assets/materials/wood_dark.tres")
## Material im Modell (Blender-Name) → Kategorie der App „Fassade“ (FacadeDesign), die es ersetzt
const DESIGN_SURFACES := {"Wintergarten Weiß": "conservatory_frame", "Wintergarten Zier": "conservatory_trim",
	"Stufen Wintergarten": "conservatory_steps"}
## Vorschau (make_preview): Backstein der Rückwand und des Hinterzimmers, Rasen, warmes Licht im Durchgang
const PREVIEW_BRICK := preload("res://assets/materials/storybook/ziegel_braun.tres")
const PREVIEW_LAWN := preload("res://assets/materials/storybook/rasen_garten.tres")
const PREVIEW_INSIDE := Color(0.38, 0.29, 0.21)
const PREVIEW_SOIL := Color(0.33, 0.24, 0.17)
## Außenkante der Ladenrückwand (z im Raum) und ihre Dicke (Mitte bei 4,1)
const LIBRARY_BACK_Z := 4.2
const WALL := 0.2
## Futter und Zierleisten des Durchgangs auf der Ladenseite (m)
const LINING := 0.025
const ARCHITRAVE := 0.08
## Punkte des Bogens (je Viertel)
const ARCH_STEPS := 24

var room: Room
var info: Dictionary = {}
var doors: ConservatoryDoors
## Schräge über die Stufen (eigener Körper: das Wegenetz der Besucher sieht darin kein Hindernis)
var stairs_body: StaticBody3D
## Grundriss außen (Modell x/z, ohne die Ecke des Hinterzimmers), Fläche zum Einrichten (Raum x/z), Raster-Rechtecke (Raum)
var _outline := PackedVector2Array()
var _build := PackedVector2Array()
var _rects: Array[Rect2] = []
## Durchgang: Mitte x, halbe lichte Breite, Kämpferhöhe, Stich (Raum)
var _pass_x := 0.0
var _pass_half := 1.2
var _spring := 2.0
var _rise := 0.45


## Fläche zum Einrichten als Rechtecke (Raum x/z) – fürs Raster im Gestaltungsmodus.
func build_rects() -> Array[Rect2]:
	return _rects


## Umgebendes Rechteck (Raum x/z) – für das Wegenetz der Besucher.
func bounds() -> Rect2:
	var result := Rect2()
	for rect in _rects:
		result = rect if result.size == Vector2.ZERO else result.merge(rect)
	return result


## Liegt der Punkt (Raum x/z) auf der Fläche zum Einrichten (ohne die abgeschrägten Ecken und das Hinterzimmer)?
func has_build_point(p: Vector2) -> bool:
	return _build.size() > 2 and Geometry2D.is_point_in_polygon(p, _build)


## Höhe des Bodens über dem Ladenboden an der Stelle local (Raum): 0 außerhalb des Anbaus, auf den Stufen deren Höhe, sonst
## die Höhe des Fliesenbodens (negativ).
func floor_offset(local: Vector3) -> float:
	if info.is_empty():
		return 0.0
	var p := Vector2(local.x, local.z - LIBRARY_BACK_Z)
	var stairs: Dictionary = info.stairs
	var dz := p.y - float(stairs.z)
	if dz < 0.0 or not Geometry2D.is_point_in_polygon(p, _outline):
		return 0.0
	var dx := p.x - float(stairs.x)
	var heights: Array = stairs.y
	for k in 3:
		var rx := float((stairs.rx as Array)[k])
		var rz := float((stairs.rz as Array)[k])
		if (dx / rx) * (dx / rx) + (dz / rz) * (dz / rz) <= 1.0:
			return float(heights[k])
	return float(info.floor)


## Durchgang in der Ladenrückwand (x/z im Raum): Besucher dürfen hier gehen, obwohl es keine Fläche zum Einrichten ist.
func passage_rect() -> Rect2:
	if info.is_empty():
		return Rect2()
	var half := _pass_half - LINING
	return Rect2(_pass_x - half, LIBRARY_BACK_Z - WALL - 0.05, 2.0 * half, WALL + float(info.skin) + 0.3)


## Öffnung des Durchgangs in der Ladenrückwand (x und Höhe im Raum, bis zum Scheitel des Bogens) – dort darf kein Verdecker
## stecken (main.gd _add_library_occluders), sonst fehlt beim Durchschauen alles dahinter.
func passage_opening() -> Rect2:
	if info.is_empty():
		return Rect2()
	return Rect2(_pass_x - _pass_half, 0.0, 2.0 * _pass_half, _spring + _rise)


func build(owner_room: Room) -> void:
	room = owner_room
	position = Vector3(0.0, 0.0, LIBRARY_BACK_Z)
	var model := MODEL.instantiate() as Node3D
	model.name = "Model"
	add_child(model)
	model.add_to_group(&"outdoor_lit")   # main.gd OUTDOOR_LIT_GROUP
	info = _info_of(model)
	if info.is_empty():
		push_warning("Glasanbau: Angaben im Modell fehlen (GameSpot_conservatory_room)")
		return
	_outline = _points(info.outline)
	_build = _points(info.build, LIBRARY_BACK_Z)
	for r: Array in info.rects:
		_rects.append(Rect2(float(r[0]), float(r[1]) + LIBRARY_BACK_Z, float(r[2]) - float(r[0]), float(r[3]) - float(r[1])))
	var passage: Array = info.passage
	_pass_x = float(passage[0])
	_pass_half = float(passage[1])
	_spring = float(passage[2])
	_rise = float(passage[3])
	_passage()
	_colliders()
	_garden_doors()
	apply_design(self, FacadeDesign.config)
	FacadeDesign.changed.connect(_on_design_changed)
	_glass_without_shadow(self)
	_daylight()
	var floor_y := float(info.floor)
	var stairs: Dictionary = info.stairs
	var srx := float((stairs.rx as Array)[2])
	var srz := float((stairs.rz as Array)[2])
	_keep_clear(Vector3(_pass_x, 1.0, -WALL / 2.0 - 0.45), "Vor dem Durchgang zum Wintergarten bitte frei lassen.",
		Vector3(_pass_half * 2.0 + 0.4, 2.0, 0.9))
	_keep_clear(Vector3(float(stairs.x), floor_y + 1.0, float(stairs.z) + (srz + 0.3) / 2.0), "Die Stufen bitte frei lassen.",
		Vector3(srx * 2.0 + 0.3, 2.0, srz + 0.3))
	var door: Dictionary = info.door
	var half := float(door.half)
	var yaw := deg_to_rad(float(door.yaw))
	var outward := Vector3(sin(yaw), 0.0, cos(yaw))
	var door_c := Vector3(float((door.center as Array)[0]), floor_y + 1.0, float((door.center as Array)[1]))
	# (die Flügel gehen nach außen auf – drinnen bleibt nur der Weg zur Tür frei; draußen hält GardenArea den Schwenkbereich frei)
	_keep_clear(door_c - outward * (float(info.wall) / 2.0 + 0.35), "Vor der Gartentür bitte frei lassen.",
		Vector3(half * 2.0 + 0.2, 2.0, 0.7), yaw)
	_shader_cuts()


## Die Angaben des Punkts „GameSpot_conservatory_room“ im Modell (leer = fehlen).
static func _info_of(model: Node3D) -> Dictionary:
	var spot := model.find_child("GameSpot_conservatory_room", true, false) as Node3D
	if spot == null:
		return {}
	var parsed: Variant = JSON.parse_string(str((spot.get_meta("extras", {}) as Dictionary).get("room", "")))
	return parsed if parsed is Dictionary and (parsed as Dictionary).has("passage") else {}


# --- Farben (App „Fassade“, Zettel 03b) ---

func _on_design_changed() -> void:
	apply_design(self, FacadeDesign.config)


## Streben, Schnörkel und Stufen unter root nach der Wahl design (FacadeDesign.config oder ein Entwurf) belegen.
static func apply_design(root: Node, design: Dictionary) -> void:
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh == null:
			continue
		for i in mesh_instance.mesh.get_surface_count():
			var material := mesh_instance.mesh.surface_get_material(i)
			if material == null or not DESIGN_SURFACES.has(String(material.resource_name)):
				continue
			var option := FacadeDesign.get_option(DESIGN_SURFACES[String(material.resource_name)], design)
			mesh_instance.set_surface_override_material(i, _design_material(material, option))


## Ersatz für ein Material des Modells: eigenes Material der Wahl, sonst das Modell-Material in ihrer Farbe (null = wie im Modell).
static func _design_material(model_material: Material, option: FacadeOption) -> Material:
	if option == null:
		return null
	if option.material:
		return option.material
	if option.color.a > 0.0:
		return FurnitureUtils.tinted_material(model_material, option.color)
	return null


## Ein ruhiges Modell des Glasanbaus fürs Polaroid der App „Fassade“, gefärbt nach design: der Anbau mit geschlossenen Türen,
## dahinter die Rückwand der Bücherei (gewählte Rückwand) mit warmem Licht im Durchgang und das Hinterzimmer als schlichte Backstein-Körper, darunter
## ein Stück Garten (Rasen auf Erde). Ursprung wie im Modell (auf der Rückwand bei x = 0, Ladenboden).
static func make_preview(design: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "ConservatoryPreview"
	var model := MODEL.instantiate() as Node3D
	root.add_child(model)
	var data := _info_of(model)
	if data.is_empty():
		return root
	var door: Dictionary = data.door
	var leaves := ConservatoryDoors.closed_leaves(float(door.half), door.get("hinge", [0.0, 0.002, 0.0]) as Array)
	leaves.position = Vector3(float((door.center as Array)[0]), float(door.sill), float((door.center as Array)[1]))
	leaves.rotation.y = deg_to_rad(float(door.yaw))
	root.add_child(leaves)
	var x_min := INF
	var x_max := -INF
	var z_max := 0.0
	for p: Array in data.outline:
		x_min = minf(x_min, float(p[0]))
		x_max = maxf(x_max, float(p[0]))
		z_max = maxf(z_max, float(p[1]))
	var skin := float(data.skin)
	var ground := float(data.ground)
	var top := float(data.top)
	# Rückwand der Bücherei (in der gewählten Wand, seit der Testrunde nach Zettel 04 der Oase) und Hinterzimmer (bis knapp vor
	# die Ziegelhaut, dort liegen Leisten und Blech des Modells)
	var back_wall := LibraryFacade.sheltered(LibraryFacade.back_wall_material(design))
	root.add_child(_preview_box(Vector3(x_min - 0.5, ground - 0.05, -0.35), Vector3(x_max + 0.5, top + 0.9, skin - 0.004),
		back_wall if back_wall else PREVIEW_BRICK))
	var bump: Array = data.bump
	var bump_wall := LibraryFacade.sheltered(LibraryFacade.back_wall_material(design), true)
	root.add_child(_preview_box(Vector3(float(bump[0]), ground - 0.05, skin - 0.01), Vector3(x_max + 0.5, top + 0.15,
		float(bump[1]) - 0.004), bump_wall if bump_wall else PREVIEW_BRICK))
	# Durchgang: warmes Licht aus dem Laden (Bogen knapp vor der Wand)
	var passage: Array = data.passage
	var px := float(passage[0])
	var half := float(passage[1])
	var spring := float(passage[2])
	var rise := float(passage[3])
	var outline := PackedVector2Array([Vector2(px - half, 0.0)])
	for k in ARCH_STEPS + 1:
		var a := PI - PI * k / ARCH_STEPS
		outline.append(Vector2(px + half * cos(a), spring + rise * sin(a)))
	outline.append(Vector2(px + half, 0.0))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.BACK)
	var triangles := Geometry2D.triangulate_polygon(outline)
	for t in range(0, triangles.size(), 3):
		for j in 3:
			var q := outline[triangles[t + j]]
			tool.add_vertex(Vector3(q.x, q.y, skin - 0.002))
	var glow := MeshInstance3D.new()
	glow.mesh = tool.commit()
	var lit := StandardMaterial3D.new()
	lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lit.albedo_color = PREVIEW_INSIDE
	lit.cull_mode = BaseMaterial3D.CULL_DISABLED
	glow.material_override = lit
	root.add_child(glow)
	# Ein Stück Garten darunter: Rasen auf Erde (deckt das Fundament ab)
	var lawn_a := Vector3(x_min - 0.5, ground - 0.06, -0.35)
	var lawn_b := Vector3(x_max + 0.5, ground - 0.002, z_max + 0.7)
	root.add_child(_preview_box(lawn_a, lawn_b, PREVIEW_LAWN))
	var soil := StandardMaterial3D.new()
	soil.albedo_color = PREVIEW_SOIL
	soil.roughness = 1.0
	root.add_child(_preview_box(Vector3(lawn_a.x + 0.02, ground - 0.3, lawn_a.z + 0.02), Vector3(lawn_b.x - 0.02, ground - 0.058,
		lawn_b.z - 0.02), soil))
	apply_design(root, design)
	return root


static func _preview_box(a: Vector3, b: Vector3, material: Material) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = (b - a).abs()
	mesh_instance.mesh = box
	mesh_instance.material_override = material
	mesh_instance.position = (a + b) / 2.0
	return mesh_instance


## Zahlenpaare aus den Angaben → Punkte (z um dz verschoben).
func _points(list: Array, dz: float = 0.0) -> PackedVector2Array:
	var result := PackedVector2Array()
	for p: Array in list:
		result.append(Vector2(float(p[0]), float(p[1]) + dz))
	return result


## Story: Bretter im Durchgang (ExpansionSites)
var passage_boarded := false


## Mitte des Durchgangs auf Brusthöhe (Welt; die Geschichte zeigt darauf).
func passage_center() -> Vector3:
	return to_global(Vector3(_pass_x, 1.2, LIBRARY_BACK_Z))


func set_passage_boarded(on: bool) -> void:
	passage_boarded = on
	_shader_cuts()


## Fassaden-Haut im Bogen nicht zeichnen; Zimmerpflanzen im Wintergarten färben sich im Herbst nicht.
func _shader_cuts() -> void:
	# (vernagelt: nur die Ziegelhaut ausschneiden, nicht die Bretter davor im Bogen)
	var from := -0.06 if passage_boarded else -WALL - 0.05
	var cut_a := to_global(Vector3(_pass_x - _pass_half, 0.002, from))
	var cut_b := to_global(Vector3(_pass_x + _pass_half, _spring + _rise, float(info.skin) + 0.015))
	RenderingServer.global_shader_parameter_set(&"library_cut2_min", cut_a.min(cut_b))
	RenderingServer.global_shader_parameter_set(&"library_cut2_max", cut_a.max(cut_b))
	RenderingServer.global_shader_parameter_set(&"library_cut2_arch", Vector2(to_global(Vector3(0.0, _spring, 0.0)).y, _rise))
	var x_min := INF
	var x_max := -INF
	var z_max := 0.0
	for p in _outline:
		x_min = minf(x_min, p.x)
		x_max = maxf(x_max, p.x)
		z_max = maxf(z_max, p.y)
	var in_a := to_global(Vector3(x_min, float(info.floor) - 0.2, float(info.skin)))
	var in_b := to_global(Vector3(x_max, float(info.top) + 0.5, z_max))
	RenderingServer.global_shader_parameter_set(&"season_inside2_min", in_a.min(in_b))
	RenderingServer.global_shader_parameter_set(&"season_inside2_max", in_a.max(in_b))
	# … ohne die abgeschrägten Ecken (seit Schritt 2 des Winters; sonst blieb der Rasen dort ohne Schnee): die schrägen Kanten des
	# Umrisses, draußen ist die Seite weg von der Mitte
	var cuts: Array[Vector3] = []
	var middle := Vector2.ZERO
	for p in _outline:
		middle += p / _outline.size()
	for i in _outline.size():
		var p: Vector2 = _outline[i]
		var q: Vector2 = _outline[(i + 1) % _outline.size()]
		if absf(q.x - p.x) > 0.05 and absf(q.y - p.y) > 0.05 and cuts.size() < 2:
			var away := (p + q) / 2.0 + ((p + q) / 2.0 - middle)
			cuts.append(Room.cut_plane(to_global(Vector3(p.x, 0.0, p.y)), to_global(Vector3(q.x, 0.0, q.y)),
				to_global(Vector3(away.x, 0.0, away.y))))
	while cuts.size() < 2:
		cuts.append(Vector3(0.0, 0.0, 1.0))
	RenderingServer.global_shader_parameter_set(&"season_inside2_cut_a", cuts[0])
	RenderingServer.global_shader_parameter_set(&"season_inside2_cut_b", cuts[1])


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


## Umriss des Bogens (Raum x, y) von links unten über den Bogen nach rechts unten, um off nach außen versetzt; dazu je Punkt die
## Richtung nach außen.
func _arch_line(off: float) -> Array:
	var pts := PackedVector2Array()
	var normals := PackedVector2Array()
	pts.append(Vector2(_pass_x - _pass_half - off, 0.0))
	normals.append(Vector2.LEFT)
	for k in ARCH_STEPS + 1:
		var a := PI - PI * k / ARCH_STEPS
		var n := Vector2(cos(a) / _pass_half, sin(a) / _rise).normalized()
		pts.append(Vector2(_pass_x + _pass_half * cos(a), _spring + _rise * sin(a)) + n * off)
		normals.append(n)
	pts.append(Vector2(_pass_x + _pass_half + off, 0.0))
	normals.append(Vector2.RIGHT)
	return [pts, normals]


## Durchgang in der Ladenrückwand: CSG-Loch als Bogen, Aussparung der Wandfarbe, Sockelleiste in zwei Teilen, Futter (durch Wand
## und Ziegelhaut) und Zierleisten auf der Ladenseite als gebogene Leisten, Schwelle.
func _passage() -> void:
	var skin := float(info.skin)
	var outline: PackedVector2Array = _arch_line(0.0)[0]
	var shop_wall := room.get_node_or_null("Structure/WallBack") as CSGBox3D
	if shop_wall:
		var hole := CSGPolygon3D.new()
		hole.name = "ConservatoryHole"
		hole.operation = CSGShape3D.OPERATION_SUBTRACTION
		var hole_shape := outline.duplicate()
		var last := hole_shape.size() - 1
		hole_shape[0] = Vector2(hole_shape[0].x, -0.05)
		hole_shape[last] = Vector2(hole_shape[last].x, -0.05)
		hole.polygon = hole_shape
		hole.depth = WALL * 3.0
		shop_wall.add_child(hole)
		# Umriss in Raumkoordinaten, hinter der Wand beginnend (CSGPolygon3D zieht nach -z)
		hole.transform = shop_wall.global_transform.affine_inverse() * room.global_transform \
			* Transform3D(Basis(), Vector3(0.0, 0.0, LIBRARY_BACK_Z + WALL))
	var paint := room.get_node_or_null("Walls/Back") as PaintableWall
	if paint:
		var shape := PackedVector2Array()
		for p in outline:
			var local := paint.to_local(room.to_global(Vector3(p.x, p.y, LIBRARY_BACK_Z - WALL)))
			shape.append(Vector2(local.x, p.y))
		var shapes: Array[PackedVector2Array] = [shape]
		paint.set_opening_shapes(shapes)
	var old_skirting := room.get_node_or_null("Structure/SkirtingBack") as Node3D
	if old_skirting:
		old_skirting.visible = false
		var z := old_skirting.position.z
		_room_box("SkirtingBackLeft", Vector3(-3.0, 0.0, z - 0.01), Vector3(_pass_x - _pass_half - ARCHITRAVE, 0.1, z + 0.01))
		_room_box("SkirtingBackRight", Vector3(_pass_x + _pass_half + ARCHITRAVE, 0.0, z - 0.01), Vector3(3.0, 0.1, z + 0.01))
	# Futter: von der Innenfläche der Ladenwand bis vor die Ziegelhaut; Zierleisten 1,5 cm vor der Wand auf der Ladenseite
	_arch_band("PassageLining", -LINING, 0.004, LIBRARY_BACK_Z - WALL - 0.004, LIBRARY_BACK_Z + skin + 0.004)
	_arch_band("PassageTrim", -0.005, ARCHITRAVE - 0.005, LIBRARY_BACK_Z - WALL - 0.015, LIBRARY_BACK_Z - WALL + 0.006)
	_room_box("PassageThreshold", Vector3(_pass_x - _pass_half - 0.004, -0.002, LIBRARY_BACK_Z - WALL - 0.016),
		Vector3(_pass_x + _pass_half + 0.004, 0.012, LIBRARY_BACK_Z + skin + 0.004))


## Gebogene Leiste entlang des Bogens (Raumkoordinaten): quer von off_a bis off_b (nach außen), in der Tiefe von z0 bis z1.
func _arch_band(band_name: String, off_a: float, off_b: float, z0: float, z1: float) -> void:
	var line_a: Array = _arch_line(off_a)
	var line_b: Array = _arch_line(off_b)
	var a: PackedVector2Array = line_a[0]
	var b: PackedVector2Array = line_b[0]
	var normals: PackedVector2Array = line_a[1]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in a.size() - 1:
		var a0 := Vector3(a[k].x, a[k].y, 0.0)
		var a1 := Vector3(a[k + 1].x, a[k + 1].y, 0.0)
		var b0 := Vector3(b[k].x, b[k].y, 0.0)
		var b1 := Vector3(b[k + 1].x, b[k + 1].y, 0.0)
		var n := Vector3(normals[k].x + normals[k + 1].x, normals[k].y + normals[k + 1].y, 0.0).normalized()
		var front := Vector3(0.0, 0.0, z0)
		var back := Vector3(0.0, 0.0, z1)
		_quad(tool, a0 + front, a1 + front, b1 + front, b0 + front, Vector3.FORWARD)
		_quad(tool, a0 + back, a1 + back, b1 + back, b0 + back, Vector3.BACK)
		_quad(tool, a0 + front, a1 + front, a1 + back, a0 + back, -n)
		_quad(tool, b0 + front, b1 + front, b1 + back, b0 + back, n)
	for k: int in [0, a.size() - 1]:
		var pa := Vector3(a[k].x, a[k].y, 0.0)
		var pb := Vector3(b[k].x, b[k].y, 0.0)
		_quad(tool, pa + Vector3(0, 0, z0), pb + Vector3(0, 0, z0), pb + Vector3(0, 0, z1), pa + Vector3(0, 0, z1), Vector3.DOWN)
	var mesh := MeshInstance3D.new()
	mesh.name = band_name
	mesh.mesh = tool.commit()
	mesh.material_override = TRIM_MAT
	mesh.transform = transform.affine_inverse()   # Raumkoordinaten (Kind dieses Knotens)
	add_child(mesh)


## Viereck mit Richtung nach außen (Godot zeichnet Vorderseiten im Uhrzeigersinn).
func _quad(tool: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, normal: Vector3) -> void:
	for tri: Array in [[p0, p1, p2], [p0, p2, p3]]:
		var v0: Vector3 = tri[0]
		var v1: Vector3 = tri[1]
		var v2: Vector3 = tri[2]
		if (v1 - v0).cross(v2 - v0).dot(normal) > 0.0:
			var swap := v1
			v1 = v2
			v2 = swap
		for v: Vector3 in [v0, v1, v2]:
			tool.set_normal(normal)
			tool.add_vertex(v)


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


## Kollision (Ebene world): Boden, Wände bis unter das Dach (an der Tür nur Pfosten und Sturz), Schwelle und flache Schräge
## davor, Schräge über die Stufen, Boden im Durchgang. Wände zum Aufhängen: Rückwand der Bücherei und Hinterzimmer im Anbau.
func _colliders() -> void:
	var body := StaticBody3D.new()
	body.name = "Body"
	add_child(body)
	var floor_y := float(info.floor)
	var ground := float(info.ground)
	var eaves := float(info.eaves)
	var wall := float(info.wall)
	for part: Array in info.floor_parts:
		var points := PackedVector3Array()
		for p: Array in part:
			points.append(Vector3(float(p[0]), floor_y, float(p[1])))
			points.append(Vector3(float(p[0]), floor_y - 0.3, float(p[1])))
		_hull(body, points)
	# Wände entlang der Mitte der Brüstung
	var center := _points(info.center)
	var door: Dictionary = info.door
	for i in center.size() - 1:
		var a := center[i]
		var b := center[i + 1]
		var length := a.distance_to(b)
		if i == int(info.door_segment):
			var d_from := float(door.from)
			var d_to := float(door.to)
			_wall_box(body, a, b, 0.0, d_from + float(door.jamb), ground - 0.1, eaves, wall)
			_wall_box(body, a, b, d_to - float(door.jamb), length, ground - 0.1, eaves, wall)
			_wall_box(body, a, b, d_from, d_to, float(door.head), eaves, wall)
			_wall_box(body, a, b, d_from, d_to, float(info.found), float(door.sill), wall + 0.1, 0.05)
		else:
			_wall_box(body, a, b, -wall * 0.21, length + wall * 0.21, ground - 0.1, eaves, wall)
	# flache Schräge vom Stein vor der Tür auf die Schwelle
	var yaw := deg_to_rad(float(door.yaw))
	var outward := Vector3(sin(yaw), 0.0, cos(yaw))
	var door_c := Vector3(float((door.center as Array)[0]), 0.0, float((door.center as Array)[1]))
	var run := 0.45
	var drop := float(door.sill) - (ground + 0.03)
	var ramp := CollisionShape3D.new()
	var ramp_box := BoxShape3D.new()
	ramp_box.size = Vector3(float(door.half) * 2.0, 0.04, Vector2(run, drop).length())
	ramp.shape = ramp_box
	var start := door_c + outward * (wall / 2.0 + 0.05)
	ramp.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, atan2(drop, run)),
		start + outward * (run / 2.0) + Vector3(0.0, float(door.sill) - drop / 2.0 - 0.02, 0.0))
	body.add_child(ramp)
	# Schräge über die Stufen: Hülle vom Podest (Ladenhöhe) bis zur Linie, an der sie den Boden trifft
	var stairs: Dictionary = info.stairs
	var sx := float(stairs.x)
	var sz := float(stairs.z)
	var rx: Array = stairs.rx
	var rz: Array = stairs.rz
	var heights: Array = stairs.y
	var hull := PackedVector3Array()
	for j in 17:
		var t := PI * j / 16.0
		hull.append(Vector3(sx + float(rx[0]) * cos(t), float(heights[0]), sz + float(rz[0]) * sin(t)))
		hull.append(Vector3(sx + float(rx[3]) * cos(t), floor_y, sz + float(rz[3]) * sin(t)))
		hull.append(Vector3(sx + float(rx[3]) * cos(t), floor_y - 0.1, sz + float(rz[3]) * sin(t)))
	stairs_body = StaticBody3D.new()
	stairs_body.name = "Stairs"
	add_child(stairs_body)
	_hull(stairs_body, hull)
	# Boden im Durchgang (Wanddicke)
	_collider(body, Vector3(_pass_x - _pass_half, -0.3, -WALL - 0.05), Vector3(_pass_x + _pass_half, 0.0, float(info.skin) + 0.02))
	# Wände zum Aufhängen
	var hang_walls: Array[Node] = []
	var k := 0
	for h: Array in info.hang:
		var hang := StaticBody3D.new()
		hang.name = "HangWall%d" % k
		add_child(hang)
		_collider(hang, Vector3(float(h[0]), float(h[4]), float(h[1])), Vector3(float(h[2]), float(h[5]), float(h[3])))
		hang_walls.append(hang)
		k += 1
	room.add_hang_walls(hang_walls)


## Wandstück entlang a→b (Grundriss des Modells) von u0 bis u1, Höhe y0 bis y1, Dicke thick (shift nach außen).
func _wall_box(body: StaticBody3D, a: Vector2, b: Vector2, u0: float, u1: float, y0: float, y1: float, thick: float,
		shift: float = 0.0) -> void:
	var along := (b - a).normalized()
	var outward := Vector2(along.y, -along.x)
	if outward.dot(Vector2(_pass_x, 2.0) - a) > 0.0:   # (der Punkt liegt sicher im Anbau)
		outward = -outward
	var c := a + along * (u0 + u1) / 2.0 + outward * shift
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(u1 - u0, y1 - y0, thick)
	shape.shape = box
	shape.transform = Transform3D(Basis(Vector3.UP, atan2(-along.y, along.x)), Vector3(c.x, (y0 + y1) / 2.0, c.y))
	body.add_child(shape)


func _hull(body: StaticBody3D, points: PackedVector3Array) -> void:
	var shape := CollisionShape3D.new()
	var hull := ConvexPolygonShape3D.new()
	hull.points = points
	shape.shape = hull
	body.add_child(shape)


func _collider(body: StaticBody3D, a: Vector3, b: Vector3) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = (b - a).abs()
	shape.shape = box
	shape.position = (a + b) / 2.0
	body.add_child(shape)


func _garden_doors() -> void:
	var door: Dictionary = info.door
	var leaf: Array = door.leaf
	doors = ConservatoryDoors.new()
	doors.name = "GardenDoors"
	doors.add_to_group(&"outdoor_lit")   # wie der Bau beleuchtet
	add_child(doors)
	doors.position = Vector3(float((door.center as Array)[0]), float(door.sill), float((door.center as Array)[1]))
	doors.rotation.y = deg_to_rad(float(door.yaw))
	doors.setup(float(door.half), float(leaf[1]), float(leaf[2]), door.get("hinge", [0.0, 0.002, 0.0]) as Array)


## Weiches Tageslicht für Möbel und Bücher im Wintergarten (nur Innen-Ebene, folgt dem Tag wie das Licht der Fenster).
func _daylight() -> void:
	var area := bounds()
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
		var spot := Vector3(area.position.x + area.size.x * (0.27 + 0.46 * k), float(info.floor) + 2.2, area.get_center().y + 0.3)
		light.position = to_local(room.to_global(spot))
		light.add_to_group(RoomOpenings.DAYLIGHT_GROUP)
		add_child(light)


## Sperrzone (Ebene build_blocker), damit dort nichts hingestellt wird. center in Koordinaten dieses Knotens, yaw um die Hochachse.
func _keep_clear(center: Vector3, text: String, size: Vector3, yaw: float = 0.0) -> void:
	var area := Area3D.new()
	area.name = "KeepClear"
	area.collision_layer = 16
	area.collision_mask = 0
	area.monitoring = false
	area.set_meta("keep_clear_text", text)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	area.add_child(shape)
	area.transform = Transform3D(Basis(Vector3.UP, yaw), center)
	add_child(area)


## Nach dem Laden: Was im Durchgang, auf den Stufen oder im Schwenkbereich der Tür steht, kommt ins Lager – ebenso, was noch aus
## dem alten Glasanbau (Boden auf Ladenhöhe, anderer Grundriss) übrig ist und jetzt nicht mehr passt. Mit einem Hinweis.
func clear_doorways() -> void:
	if info.is_empty():
		return
	var stairs: Dictionary = info.stairs
	var srx := float((stairs.rx as Array)[2]) + 0.1
	var srz := float((stairs.rz as Array)[2]) + 0.1
	var door: Dictionary = info.door
	var half := float(door.half)
	var door_c := to_global(Vector3(float((door.center as Array)[0]), float(door.sill), float((door.center as Array)[1])))
	var reach := half + 0.3
	var zones: Array[AABB] = [
		AABB(to_global(Vector3(_pass_x - _pass_half - 0.1, 0.05, -WALL - 0.65)), Vector3(_pass_half * 2.0 + 0.2, 1.95, WALL + 0.7)),
		AABB(to_global(Vector3(float(stairs.x) - srx, float(info.floor) + 0.05, float(stairs.z))), Vector3(srx * 2.0, 2.4, srz)),
		AABB(door_c - Vector3(reach, -0.05, reach), Vector3(reach * 2.0, 1.95, reach * 2.0)),
	]
	var moved := 0
	for item in room.get_placed_furniture():
		if item.data == null or item.data.is_fixed or item.data.is_essential or item.support_uid > 0:
			continue
		var box := visual_bounds(item)
		if box.size == Vector3.ZERO:
			continue
		var blocked := zones.any(func(zone: AABB) -> bool: return box.intersects(zone))
		if not blocked:
			blocked = _misplaced(item)
		if blocked:
			Inventory.add_furniture(item.data.get_id(), 1, item.variant)
			for dependent in room.get_dependents(item):
				if dependent.data:
					Inventory.add_furniture(dependent.data.get_id(), 1, dependent.variant)
			room.remove_furniture(item)
			moved += 1
	if moved > 0:
		Notice.post(self, "Aus dem Weg ins Lager gelegt (Wintergarten): %d" % moved)


## Steht ein Möbelstück im Anbau, aber nicht auf seiner Fläche, nicht auf seinem Boden oder nicht an einer seiner Wände
## (Spielstand vom alten Glasanbau: Boden auf Ladenhöhe, anderer Grundriss)?
func _misplaced(item: PlacedFurniture) -> bool:
	var local := room.to_local(item.global_position)
	var p := Vector2(local.x, local.z - LIBRARY_BACK_Z)
	# im Anbau – oder hinter der Ladenwand, wo der alte Anbau stand (nicht im Hinterzimmer)
	var behind := p.y > -0.02 and p.x > -3.0 and p.x < float((info.bump as Array)[0])
	if not behind and not Geometry2D.is_point_in_polygon(p, _outline):
		return false
	if item.data.allows(FurnitureData.PLACE_FLOOR) and absf(local.y - floor_offset(local)) < 0.03:
		return not has_build_point(Vector2(local.x, local.z))
	if item.data.is_hanging():
		return not _on_hang_wall(p, local.y)
	return true   # steht noch auf der Höhe des alten Bodens


## Hängt etwas (Modell x/z, Höhe y) an einer der Wände zum Aufhängen im Anbau?
func _on_hang_wall(p: Vector2, y: float) -> bool:
	for h: Array in info.hang:
		if p.x > float(h[0]) - 0.15 and p.x < float(h[2]) + 0.15 and p.y > float(h[1]) - 0.25 and p.y < float(h[3]) + 0.25 \
				and y > float(h[4]) - 0.3 and y < float(h[5]) + 0.3:
			return true
	return false


## Umriss aller sichtbaren Teile eines Knotens (Welt) – auch für GardenArea.clear_buildings.
static func visual_bounds(node: Node3D) -> AABB:
	var result := AABB()
	var first := true
	# nur sichtbare Körper: Lichter zählen nicht (ihr Kasten ist so groß wie ihre Reichweite – eine Stehlampe im Hinterzimmer
	# „stand“ sonst bei jedem Laden vor der Tür und kam ins Lager)
	for child in node.find_children("*", "MeshInstance3D", true, false):
		var visual := child as MeshInstance3D
		var box := visual.global_transform * visual.get_aabb()
		if first:
			result = box
			first = false
		else:
			result = result.merge(box)
	return result
