class_name SnowMap
extends Node3D
## Schnee-Karte (seit dem Winter 22.12.2026, `.scratch/winter/`). Schnee soll nur dort liegen, wo er in echt hinfällt: auf
## Dächern, Fensterbänken, Mauern, Gehwegen und Rasen, aber nie unter Dächern, Markisen oder Bänken. Dafür schaut einmal eine
## Kamera senkrecht von oben auf alles Feste draußen (Render-Ebene SNOW_LAYER als Merkzeichen; aufgenommen werden schlichte
## Kopien in einer eigenen Welt) und merkt sich je Bildpunkt die Höhe der obersten Fläche (Höhenkarte, Shader snow_map_bake,
## globaler Wert snow_height_map; ohne Pflanzen, Leute und Fahrzeuge). Dazu kommt ein Bild der Spuren
## (snow_trail_map): r = Fahrspuren der Autos, g = festgetretener Schnee in der Mitte der Gehwege, in den Gassen und vor der
## Ladentür. Beide liegen über GameConfig.snow_map_area; die Shader lesen sie (snow.gdshaderinc).
##
## Aufgenommen wird erst, wenn Winter ist – einmal, und neu, wenn sich draußen etwas Festes ändert (neue Fassade, Erweiterungen,
## Möbel im Draußen-Raum). Bis die erste Karte fertig ist, hält Season den Schnee zurück. Ohne Bildschirm (headless) gibt es keine
## Karte (dann läge Schnee auf allem, was nach oben zeigt). Was zum Leben auf der Straße gehört, bekommt snow_mode
## (storybook.gdshaderinc): Autos 1 (Schnee auf dem Dach), alles andere 2 (kein Schnee: Fahrräder, Taschen, Tassen …).
## main.gd legt den Knoten unter Outside an. Werte: GameConfig.snow_*.

const BAKE_SHADER := preload("res://assets/shaders/snow_map_bake.gdshader")
## Render-Ebene für alles, was in die Karte kommt (die Kamera der Karte sieht nur sie)
const SNOW_LAYER := 13
## Böden (Shader), die in die Karte kommen
const GROUND_SHADERS := ["storybook_ground.gdshader"]
## Was fest draußen steht (Pfade unter der Hauptszene): alles darunter außer Pflanzen kommt in die Karte
const SOLID_PATHS := ["Outside/Houses", "Outside/Alley", "Outside/OppositeAlley", "Outside/Plaza", "Outside/Benches",
	"Outside/StreetFurniture", "Outside/Street/Lamps", "Outside/GatePark/Model", "UpperFloors", "EntranceSteps",
	"GroundFloorRoom/Facade", "GroundFloorRoom/Conservatory/Model", "ExpansionSites", "OutdoorArea"]
## Was darunter nicht in die Karte kommt (bewegt sich oder ist nur im Gestaltungsmodus zu sehen)
const SKIP_NAMES := ["LooseBooks", "BuildGrid", "Fireflies", "Dragonflies", "Fish1", "Fish2"]
## So lange nach der letzten Änderung draußen wird neu aufgenommen (s)
const REBAKE_DELAY := 1.0

## Die fertigen Bilder bleiben, solange das Spiel läuft (die Shader halten nur ihre Kennung)
static var _height_texture: ImageTexture
static var _trail_texture: ImageTexture

var _main: Node
var _street_life: Node
var _ready_to_bake := false
var _baked := false
var _baking := false
var _rebake_in := -1.0
var _bake_count := 0


func _ready() -> void:
	_main = get_parent().get_parent()
	_street_life = get_parent().get_node_or_null("StreetLife")
	if _wants_snow():
		Season.hold_snow()
	_setup.call_deferred()


func _exit_tree() -> void:
	var tree := get_tree()
	if tree.node_added.is_connected(_on_node_added):
		tree.node_added.disconnect(_on_node_added)
		tree.node_removed.disconnect(_on_node_removed)
	RenderingServer.global_shader_parameter_set(&"snow_map_rect", Vector4.ZERO)
	Season.release_snow()


## Erst wenn Straße, Häuser, Fassade und Pflanzen stehen (wie AutumnLeaves).
func _setup() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	mark_ground(get_parent())
	for path: String in SOLID_PATHS:
		var node := _main.get_node_or_null(path)
		if node:
			mark_solid(node)
	if _street_life:
		_set_street_modes(_street_life)
	_set_shelter()
	get_tree().node_added.connect(_on_node_added)
	get_tree().node_removed.connect(_on_node_removed)
	var outdoor := _main.get_node_or_null("OutdoorArea") as Room
	if outdoor:
		outdoor.layout_changed.connect(_on_outdoor_changed)
	Season.changed.connect(_on_season_changed)
	_ready_to_bake = true
	if _wants_snow():
		_bake()
	else:
		Season.release_snow()


## Kleiner geschlossener Unterstand (Telefonzelle): drinnen kein Schnee, obwohl schräger Schnee unter die Kante wehen könnte
## (die Karte von oben sieht die Glaswände nicht). Gruppe „snow_shelter“, Innenmaß in metadata/shelter_size, Ursprung unten mittig.
func _set_shelter() -> void:
	var shelter := get_tree().get_first_node_in_group(&"snow_shelter") as Node3D
	if shelter == null or not _main.is_ancestor_of(shelter):
		return
	var size: Vector3 = shelter.get_meta(&"shelter_size", Vector3.ONE)
	var frame := shelter.global_transform.orthonormalized()
	var box := Transform3D(Basis(frame.basis.x * size.x / 2.0, frame.basis.y * size.y / 2.0, frame.basis.z * size.z / 2.0),
		frame * Vector3(0.0, size.y / 2.0 + 0.02, 0.0))
	RenderingServer.global_shader_parameter_set(&"season_inside4", box.affine_inverse())


func _wants_snow() -> bool:
	return Season.is_winter() or Season.winter > 0.0


func _on_season_changed(_season: String) -> void:
	if _wants_snow() and not _baked and not _baking:
		_bake()


func _process(delta: float) -> void:
	if _rebake_in < 0.0:
		return
	_rebake_in -= delta
	if _rebake_in < 0.0 and _wants_snow():
		_bake()


## Neu aufnehmen, wenn eine Weile nichts mehr geändert wurde (nur im Winter; sonst beim nächsten Winter).
func _queue_rebake() -> void:
	if not _ready_to_bake:
		return
	if _wants_snow():
		_rebake_in = REBAKE_DELAY
	else:
		_baked = false


func _on_outdoor_changed() -> void:
	var outdoor := _main.get_node_or_null("OutdoorArea")
	if outdoor:
		mark_solid(outdoor)
	_queue_rebake()


func _on_node_added(node: Node) -> void:
	var geometry := node as GeometryInstance3D
	if geometry == null:
		return
	if _street_life and _street_life.is_ancestor_of(geometry):
		_set_street_mode(geometry)
		return
	var root := _solid_root(geometry)
	if root:
		if _is_solid(geometry):
			geometry.set_layer_mask_value(SNOW_LAYER, true)
			_queue_rebake()
	elif get_parent().is_ancestor_of(geometry) and _is_ground(geometry):
		geometry.set_layer_mask_value(SNOW_LAYER, true)
		_queue_rebake()


func _on_node_removed(node: Node) -> void:
	var geometry := node as GeometryInstance3D
	# (das Viereck der Aufnahme selbst zählt nicht – sonst nähme die Karte sich immer wieder neu auf)
	if geometry and geometry.get_layer_mask_value(SNOW_LAYER) and is_inside_tree() and not is_ancestor_of(geometry):
		_queue_rebake()


## Unter welchem festen Teil der Welt liegt das (null = unter keinem)?
func _solid_root(node: Node) -> Node:
	for path: String in SOLID_PATHS:
		var root := _main.get_node_or_null(path)
		if root and root.is_ancestor_of(node):
			var p := node
			while p != root:
				if String(p.name) in SKIP_NAMES:
					return null
				p = p.get_parent()
			return root
	return null


## Böden (Straße, Gehwege, Treppen …) kommen in die Karte.
static func mark_ground(node: Node) -> void:
	var geometry := node as GeometryInstance3D
	if geometry and _is_ground(geometry):
		geometry.set_layer_mask_value(SNOW_LAYER, true)
	for child in node.get_children(true):
		mark_ground(child)


static func _is_ground(geometry: GeometryInstance3D) -> bool:
	var mesh_instance := geometry as MeshInstance3D
	if mesh_instance == null or mesh_instance.mesh == null:
		return false
	for i in mesh_instance.mesh.get_surface_count():
		var material := mesh_instance.get_active_material(i) as ShaderMaterial
		if material and material.shader and material.shader.resource_path.get_file() in GROUND_SHADERS:
			return true
	return false


## Alles Feste darunter kommt in die Karte – ohne Pflanzen (wiegen sich im Wind, Schnee liegt auch unter ihnen), Partikel und
## was sich bewegt (SKIP_NAMES). Auch „interne“ Kinder zählen (das Modell eines PlacedFurniture ist eins).
static func mark_solid(node: Node) -> void:
	if String(node.name) in SKIP_NAMES:
		return
	var geometry := node as GeometryInstance3D
	if geometry and _is_solid(geometry):
		geometry.set_layer_mask_value(SNOW_LAYER, true)
	for child in node.get_children(true):
		mark_solid(child)


static func _is_solid(geometry: GeometryInstance3D) -> bool:
	if geometry is GPUParticles3D or geometry is CPUParticles3D or geometry is MultiMeshInstance3D:
		return false
	var mesh_instance := geometry as MeshInstance3D
	if mesh_instance and mesh_instance.mesh:
		for i in mesh_instance.mesh.get_surface_count():
			var material := mesh_instance.get_active_material(i) as ShaderMaterial
			if material and material.shader and material.shader.resource_path.ends_with("storybook_plant.gdshader"):
				return false
	return true


## Kein Winter für alles darunter (snow_mode 2: kein Schnee, Laub bleibt), z. B. das Buch im Hauptmenü (liegt drinnen). Eigene
## kleine Welten darin (SubViewport, z. B. der Garten im Buch) bleiben wie sie sind.
static func no_winter(node: Node) -> void:
	if node is SubViewport:
		return
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).set_instance_shader_parameter(&"snow_mode", 2)
	for child in node.get_children(true):
		no_winter(child)


## Leben auf der Straße: Autos behalten ihren Schnee auf dem Dach (1), alles andere bekommt keinen (2).
func _set_street_modes(node: Node) -> void:
	if node is GeometryInstance3D:
		_set_street_mode(node as GeometryInstance3D)
	for child in node.get_children(true):
		_set_street_modes(child)


func _set_street_mode(geometry: GeometryInstance3D) -> void:
	var mode := 2
	var p := geometry.get_parent()
	while p != null and p != _street_life:
		if p is VehicleModel:
			mode = 1
			break
		p = p.get_parent()
	geometry.set_instance_shader_parameter(&"snow_mode", mode)


func _bake() -> void:
	_rebake_in = -1.0
	if _baking:
		_rebake_in = REBAKE_DELAY  # noch einmal, sobald diese Aufnahme fertig ist
		return
	if DisplayServer.get_name() == "headless":
		Season.release_snow()
		return
	_baking = true
	var area := GameConfig.snow_map_area
	var heights: Image = await _render_heights(area)
	var trails: Image = await _render_trails(area)
	_baking = false
	if not is_inside_tree():
		return
	if heights == null or heights.is_empty() or trails == null or trails.is_empty():
		push_warning("SnowMap: Schnee-Karte konnte nicht aufgenommen werden")
		Season.release_snow()
		return
	if not heights.get_format() in [Image.FORMAT_RGBH, Image.FORMAT_RGBAH, Image.FORMAT_RGBF, Image.FORMAT_RGBAF]:
		push_warning("SnowMap: Höhenkarte ohne Kommazahlen (Format %d) – Schnee ungenau" % heights.get_format())
	_height_texture = ImageTexture.create_from_image(heights)
	_trail_texture = ImageTexture.create_from_image(trails)
	RenderingServer.global_shader_parameter_set(&"snow_height_map", _height_texture)
	RenderingServer.global_shader_parameter_set(&"snow_trail_map", _trail_texture)
	# zuletzt: erst jetzt lesen die Shader die Karten
	RenderingServer.global_shader_parameter_set(&"snow_map_rect", Vector4(area.position.x, area.position.y, area.size.x,
		area.size.y))
	_baked = true
	_bake_count += 1
	print_verbose("SnowMap: Karte aufgenommen (%d. Mal)" % _bake_count)
	Season.release_snow()


## Höhenkarte (r = oberste Fläche, g/b = niedrigste im Umkreis der kurzen/weiten Reichweite), als Bild mit Kommazahlen. Die
## Kamera schaut in eine eigene kleine Welt mit schlichten Kopien von allem Festen (gleiche Form, ein einfaches Material): So
## zeichnet die Grafikkarte nur Höhen statt aller Bilderbuch-Materialien der ganzen Stadt.
func _render_heights(area: Rect2) -> Image:
	var heights := GameConfig.snow_map_heights
	var size := Vector2i(GameConfig.snow_map_pixels, roundi(GameConfig.snow_map_pixels * area.size.y / area.size.x))
	var pixel := area.size.x / float(size.x)
	var viewport := _make_viewport(size)
	viewport.use_hdr_2d = true
	viewport.world_3d = World3D.new()
	add_child(viewport)
	var plain := StandardMaterial3D.new()
	plain.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	plain.cull_mode = BaseMaterial3D.CULL_DISABLED
	var copies := _add_copies(viewport.world_3d.scenario, plain)
	var top := heights.x + heights.y + 1.0
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.size = area.size.y
	camera.near = 0.05
	camera.far = top - heights.x + 1.0
	camera.environment = _plain_environment()
	var attributes := CameraAttributesPractical.new()
	attributes.auto_exposure_enabled = false
	attributes.exposure_multiplier = 1.0
	camera.attributes = attributes
	camera.compositor = Compositor.new()
	camera.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(area.get_center().x, top, area.get_center().y))
	viewport.add_child(camera)
	camera.current = true
	var quad := MeshInstance3D.new()
	quad.mesh = QuadMesh.new()
	var material := ShaderMaterial.new()
	material.shader = BAKE_SHADER
	material.set_shader_parameter("heights", heights)
	material.set_shader_parameter("near_px", GameConfig.snow_reach.x / pixel)
	material.set_shader_parameter("far_px", GameConfig.snow_reach.y / pixel)
	material.set_shader_parameter("near_samples", GameConfig.snow_reach_samples.x)
	material.set_shader_parameter("far_samples", GameConfig.snow_reach_samples.y)
	quad.material_override = material
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	quad.custom_aabb = AABB(Vector3(-1000.0, -1000.0, -1000.0), Vector3(2000.0, 2000.0, 2000.0))
	quad.position = camera.position + Vector3.DOWN
	viewport.add_child(quad)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image: Image = viewport.get_texture().get_image() if is_inside_tree() else null
	for copy in copies:
		RenderingServer.free_rid(copy)
	viewport.queue_free()
	return image


## Schlichte Kopien von allem, was in die Karte gehört (Render-Ebene SNOW_LAYER, sichtbar, in der Spielwelt), in der Welt der
## Aufnahme: gleiches Netz, gleiche Lage, Material plain.
func _add_copies(scenario: RID, plain: Material) -> Array[RID]:
	var copies: Array[RID] = []
	var viewport := get_viewport()
	for node in _main.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh == null or not mesh_instance.get_layer_mask_value(SNOW_LAYER):
			continue
		if not mesh_instance.is_visible_in_tree() or mesh_instance.get_viewport() != viewport:
			continue
		var copy := RenderingServer.instance_create2(mesh_instance.mesh.get_rid(), scenario)
		RenderingServer.instance_set_transform(copy, mesh_instance.global_transform)
		RenderingServer.instance_geometry_set_material_override(copy, plain.get_rid())
		copies.append(copy)
	return copies


## Spuren (r = Fahrspuren, g = festgetreten) als weiche Bänder, zusammengezählt.
func _render_trails(area: Rect2) -> Image:
	var size := Vector2i(GameConfig.snow_trail_pixels, roundi(GameConfig.snow_trail_pixels * area.size.y / area.size.x))
	var viewport := _make_viewport(size)
	viewport.disable_3d = true
	add_child(viewport)
	var back := ColorRect.new()
	back.color = Color.BLACK
	back.size = Vector2(size)
	viewport.add_child(back)
	var drawing := MeshInstance2D.new()
	drawing.mesh = trail_mesh(area, Vector2(size) / area.size)
	var material := CanvasItemMaterial.new()
	material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	drawing.material = material
	viewport.add_child(drawing)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image: Image = viewport.get_texture().get_image() if is_inside_tree() else null
	viewport.queue_free()
	if image and not image.is_empty():
		image.convert(Image.FORMAT_RG8)
	return image


static func _make_viewport(size: Vector2i) -> SubViewport:
	var viewport := SubViewport.new()
	viewport.size = size
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	viewport.msaa_2d = Viewport.MSAA_DISABLED
	viewport.msaa_3d = Viewport.MSAA_DISABLED
	viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	viewport.use_taa = false
	viewport.use_debanding = false
	viewport.use_occlusion_culling = false
	viewport.mesh_lod_threshold = 0.0
	viewport.positional_shadow_atlas_size = 0
	viewport.scaling_3d_scale = 1.0
	viewport.gui_disable_input = true
	return viewport


## Umgebung ohne alles (kein Himmel, keine Nachbearbeitung): die Höhen kommen unverändert im Bild an.
static func _plain_environment() -> Environment:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color.BLACK
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color.BLACK
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	environment.tonemap_exposure = 1.0
	environment.tonemap_white = 1.0
	return environment


## Alle Spuren als Dreiecke in Bildpunkten (scale = Bildpunkte je m).
static func trail_mesh(area: Rect2, scale: Vector2) -> ArrayMesh:
	var verts := PackedVector2Array()
	var colors := PackedColorArray()
	var route := StreetPaths.centerline()
	var length := route.length()
	var steps := maxi(2, ceili(length / 0.5))
	# Fahrspuren: je Fahrtrichtung ein leicht grauer Streifen (0,25) und zwei Radspuren (voll)
	for direction: int in [1, -1]:
		var lane := StreetPaths.lane_offset(direction, GameConfig.snow_track_lane)
		var lane_centers := PackedVector2Array()
		var lane_normals := PackedVector2Array()
		var lane_halves := PackedFloat32Array()
		for i in steps + 1:
			var s := length * float(i) / float(steps)
			lane_centers.append(route.point_at(s, lane))
			lane_normals.append(route.normal_at(s))
			lane_halves.append(GameConfig.snow_track_half_gauge + GameConfig.snow_track_width)
		_add_band(verts, colors, lane_centers, lane_normals, lane_halves, Color(0.25, 0.0, 0.0), area, scale)
		for wheel: float in [-1.0, 1.0]:
			var lat := lane + wheel * GameConfig.snow_track_half_gauge
			var centers := PackedVector2Array()
			var normals := PackedVector2Array()
			var halves := PackedFloat32Array()
			for i in steps + 1:
				var s := length * float(i) / float(steps)
				centers.append(route.point_at(s, lat))
				normals.append(route.normal_at(s))
				halves.append(GameConfig.snow_track_width / 2.0)
			_add_band(verts, colors, centers, normals, halves, Color(1.0, 0.0, 0.0), area, scale)
	# Gehwege: in der Mitte des bequemen Streifens festgetreten
	for side: int in [1, -1]:
		var walk := StreetPaths.sidewalk_route(side)
		var centers := PackedVector2Array()
		var normals := PackedVector2Array()
		var halves := PackedFloat32Array()
		for i in steps + 1:
			var s := length * float(i) / float(steps)
			var comfort := walk.comfort_at(s)
			centers.append(walk.point_at(s, (comfort.x + comfort.y) / 2.0))
			normals.append(walk.normal_at(s))
			halves.append(maxf(absf(comfort.y - comfort.x) / 2.0 + 0.2, 0.4))
		_add_band(verts, colors, centers, normals, halves, Color(0.0, 1.0, 0.0), area, scale)
	# Zur Ladentür: vom Gehweg die Treppe hinauf
	var door3 := StreetLayout.door_center()
	var door := Vector2(door3.x, door3.z)
	var entrance := StreetPaths.library_entrance()
	var outward := (entrance - door).normalized()
	_add_path(verts, colors, PackedVector2Array([door - outward * 0.2, entrance + outward * 1.5]), 0.65, area, scale)
	# Gassen
	_add_path(verts, colors, StreetPaths.library_alley_points(), StreetPaths.library_alley_half_width() * 0.8, area, scale)
	_add_path(verts, colors, StreetPaths.opposite_alley_points(), maxf(StreetPaths.opposite_alley_half_width(), 0.4),
		area, scale)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	if not verts.is_empty():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	return mesh


## Festgetretener Weg entlang einiger Punkte (m) mit gleicher halber Breite.
static func _add_path(verts: PackedVector2Array, colors: PackedColorArray, points: PackedVector2Array, half: float, area: Rect2,
		scale: Vector2) -> void:
	if points.size() < 2:
		return
	var centers := PackedVector2Array()
	var normals := PackedVector2Array()
	var halves := PackedFloat32Array()
	for i in points.size():
		var before := points[maxi(i - 1, 0)]
		var after := points[mini(i + 1, points.size() - 1)]
		var dir := (after - before).normalized()
		centers.append(points[i])
		normals.append(Vector2(-dir.y, dir.x))
		halves.append(half)
	_add_band(verts, colors, centers, normals, halves, Color(0.0, 1.0, 0.0), area, scale)


## Band entlang einer Linie: in der Mitte voll, zu den Rändern weich auslaufend (Profil quer zur Linie).
static func _add_band(verts: PackedVector2Array, colors: PackedColorArray, centers: PackedVector2Array, normals: PackedVector2Array,
		halves: PackedFloat32Array, color: Color, area: Rect2, scale: Vector2) -> void:
	const PROFILE: Array[Vector2] = [Vector2(-1.0, 0.0), Vector2(-0.45, 1.0), Vector2(0.45, 1.0), Vector2(1.0, 0.0)]
	for i in centers.size() - 1:
		for k in PROFILE.size() - 1:
			var a0 := (centers[i] + normals[i] * halves[i] * PROFILE[k].x - area.position) * scale
			var a1 := (centers[i] + normals[i] * halves[i] * PROFILE[k + 1].x - area.position) * scale
			var b0 := (centers[i + 1] + normals[i + 1] * halves[i + 1] * PROFILE[k].x - area.position) * scale
			var b1 := (centers[i + 1] + normals[i + 1] * halves[i + 1] * PROFILE[k + 1].x - area.position) * scale
			var c0 := Color(color.r * PROFILE[k].y, color.g * PROFILE[k].y, color.b * PROFILE[k].y, 1.0)
			var c1 := Color(color.r * PROFILE[k + 1].y, color.g * PROFILE[k + 1].y, color.b * PROFILE[k + 1].y, 1.0)
			verts.append_array(PackedVector2Array([a0, a1, b1, a0, b1, b0]))
			colors.append_array(PackedColorArray([c0, c1, c1, c0, c1, c0]))
