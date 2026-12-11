class_name Doorsteps
extends Node3D
## Kleine Dinge an den Haustüren (seit der Design-Runde „22 Verbesserungen“):
## - Hausnummern aus Messing auf dem Türblatt (schwingen mit der Tür) – auf der Seite der Bücherei ungerade, gegenüber
##   gerade, entlang der Straße aufsteigend (Läden haben ihre Nummer nicht auf der Glastür).
## - Fußmatten aus Kokos vor den Türen (mit Rand und eingewebtem Motiv, Shader assets/shaders/doormat.gdshader) – nur, wo der
##   Boden vor der Tür eben ist und nichts im Weg steht.
## - Milchflaschen neben manchen Haustüren: morgens früh gebracht, im Lauf des Vormittags hereingeholt. Sie erscheinen und
##   verschwinden nur, wenn man gerade nicht hinschaut (StreetLife.is_visible_spot). Den Kübeln neben den Türen (Pflanzplätze der
##   Häuser, Greenery) weichen sie aus.
## Alles hängt an den Türen der Straße (HouseDoor, Gruppe „house_doors“), aus Code gebaut; jedes Haus sieht immer gleich aus.
## Werte: GameConfig, Abschnitt „Haustüren“. Liegt unter „Outside“ (main.gd).

const GROUND_MASK := 1
## Was einen Platz belegt: world (1), furniture (4)
const BLOCK_MASK := 1 | 8
const MAT_SIZE := Vector2(0.72, 0.44)
const MAT_HEIGHT := 0.012
const BRASS := Color(0.86, 0.66, 0.3)
const COIR := [Color(0.62, 0.45, 0.27), Color(0.56, 0.4, 0.24), Color(0.66, 0.5, 0.32)]
const MAT_INK := [Color(0.3, 0.19, 0.12), Color(0.22, 0.3, 0.2), Color(0.42, 0.14, 0.12), Color(0.18, 0.2, 0.3)]
const CAP_COLORS := [Color(0.8, 0.8, 0.82), Color(0.86, 0.7, 0.3), Color(0.8, 0.22, 0.2), Color(0.28, 0.45, 0.78)]

var _rng := RandomNumberGenerator.new()
## Milchflaschen: {"node", "spot" (Vector2 x, z), "take_in" (Stunde)}
var _bottles: Array[Dictionary] = []
var _street_life: Node
var _greenery: Greenery
var _timer := 0.0
var _bottle_mesh: ArrayMesh
var _cap_mesh: ArrayMesh
var _bottle_material: StandardMaterial3D
var _cap_materials: Array[StandardMaterial3D] = []


func _ready() -> void:
	_setup.call_deferred()


func _setup() -> void:
	# Die Türen entstehen beim Start des Straßenlebens – kurz warten, bis es sie gibt (und die Physik die Häuser kennt)
	for i in 60:
		await get_tree().physics_frame
		if i > 3 and not get_tree().get_nodes_in_group(HouseDoor.GROUP).is_empty():
			break
	_street_life = get_parent().get_node_or_null("StreetLife")
	_greenery = get_tree().get_first_node_in_group(Greenery.GROUP) as Greenery
	_make_bottle_parts()
	var near: Array[HouseDoor] = []
	var far: Array[HouseDoor] = []
	for node in get_tree().get_nodes_in_group(HouseDoor.GROUP):
		var door := node as HouseDoor
		if door == null or door.width > 2.0:
			continue  # Tore (Gartenpforten, Einfahrten) bekommen nichts
		if door.out_dir.z < -0.3 or (absf(door.out_dir.z) <= 0.3 and door.out_dir.x < 0.0):
			near.append(door)
		else:
			far.append(door)
	near.sort_custom(_by_x)
	far.sort_custom(_by_x)
	for list_index in 2:
		var list: Array[HouseDoor] = near if list_index == 0 else far
		for i in list.size():
			var door := list[i]
			_rng.seed = hash(str(door.get_path()))
			var number := i * 2 + (1 if list_index == 0 else 2)
			_decorate(door, number)
	_update_bottles(true)


func _by_x(a: HouseDoor, b: HouseDoor) -> bool:
	return a.global_position.x < b.global_position.x


func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0 or _bottles.is_empty():
		return
	_timer = 3.0
	_update_bottles(false)


## Milchflaschen zeigen oder hereinholen – je nach Uhrzeit, nur wenn gerade niemand hinschaut (außer beim Start).
func _update_bottles(at_start: bool) -> void:
	var hour := GameClock.minute_of_day() / 60.0
	for entry in _bottles:
		var node := entry.node as Node3D
		var wanted := hour >= GameConfig.milk_delivery_hour and hour < float(entry.take_in)
		if node.visible == wanted:
			continue
		if not at_start and _street_life and _street_life.has_method("is_visible_spot") \
				and _street_life.is_visible_spot(entry.spot, 0.4, 0.3):
			continue
		node.visible = wanted


func _decorate(door: HouseDoor, number: int) -> void:
	var c := door.center()
	var out := door.out_dir
	var lat := door.latch_dir
	if not door.has_bell:
		_add_number(door, number, c, out)
	# Das Türblatt sitzt in der Mauer: Matte und Flaschen kommen vor die Außenseite der Wand (neben der Tür gemessen)
	var reveal := _wall_front(c, out, lat, door.width)
	# Türschwellen und Stufen der Häuser haben keine Kollision: ihre Oberkante misst ein Strahl auf die sichtbaren Netze
	var meshes := _house_meshes(door)
	if _rng.randf() < GameConfig.doormat_share:
		_add_mat(c + out * reveal, out, lat, meshes)
	if not door.has_bell and _rng.randf() < GameConfig.milk_share:
		_add_bottles(door, c + out * reveal, out, lat, meshes)


## Wie weit die Außenseite der Wand vor dem Türblatt liegt (Strahl neben der Tür auf die Wand; ohne Treffer 12 cm)
func _wall_front(c: Vector3, out: Vector3, lat: Vector3, width: float) -> float:
	var space := get_world_3d().direct_space_state
	var best := INF
	for side: float in [-1.0, 1.0]:
		var at := c + lat * side * (width / 2.0 + 0.3) + Vector3.UP * 1.0
		var query := PhysicsRayQueryParameters3D.create(at + out * 1.5, at - out * 0.5, GROUND_MASK)
		var hit := space.intersect_ray(query)
		if not hit.is_empty():
			best = minf(best, (hit.position - c).dot(out))
	return clampf(best, 0.0, 0.6) if best < INF else 0.12


## Messingziffern auf dem Türblatt (Kind der Tür: geht mit auf und zu)
func _add_number(door: HouseDoor, number: int, c: Vector3, out: Vector3) -> void:
	# Außenseite des Türblatts: die am weitesten nach außen reichende Ecke der Blatt-Modelle
	var front := 0.0
	var found := false
	for child in door.get_children():
		var mesh := child as MeshInstance3D
		if mesh == null:
			continue
		var box := mesh.get_aabb()
		for k in 8:
			var corner := mesh.global_transform * box.get_endpoint(k)
			front = maxf(front, (corner - c).dot(out)) if found else (corner - c).dot(out)
			found = true
	if not found:
		return
	var label := Label3D.new()
	label.name = "HouseNumber"
	label.text = str(number)
	label.font = load("res://assets/ui/fonts/PlayfairDisplay-Bold.woff2")
	label.font_size = 96
	label.pixel_size = 0.0011
	label.modulate = BRASS
	label.outline_size = 10
	label.outline_modulate = BRASS.darkened(0.45)
	label.shaded = true
	label.double_sided = false
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	door.add_child(label)
	var right := (-out).cross(Vector3.UP).normalized()
	label.global_transform = Transform3D(Basis(right, Vector3.UP, out), c + out * (front + 0.003) + Vector3.UP * door.height * 0.6)


## Fußmatte vor der Tür: direkt an der Wand, auf einer ebenen Türschwelle oder – liegt dort eine kleinere Schwelle oder Stufe – gleich
## davor auf dem Gehweg. Nur wo die Matte ganz eben liegt und nichts im Weg steht.
func _add_mat(c: Vector3, out: Vector3, lat: Vector3, meshes: Array[MeshInstance3D]) -> void:
	for extra: float in [0.0, 0.08, 0.16, 0.24, 0.32, 0.4, 0.48]:
		var center := c + out * (MAT_SIZE.y / 2.0 + 0.03 + extra)
		var heights: Array[float] = []
		for corner: Vector2 in [Vector2.ZERO, Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1),
				Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)]:
			var y := _surface_at(center + lat * corner.x * MAT_SIZE.x / 2.0 + out * corner.y * MAT_SIZE.y / 2.0, c.y, meshes)
			if is_nan(y):
				return
			heights.append(y)
		if heights.max() - heights.min() > 0.012:
			continue
		if absf(heights[0] - c.y) > 0.3:
			return
		var top: float = heights.max()
		if not _is_free(Vector3(center.x, top + 0.17, center.z), Vector3(MAT_SIZE.x, 0.3, MAT_SIZE.y), out):
			return
		_place_mat(center, top, out)
		return


## Die Matte selbst: lokales z zeigt von der Tür weg (zum Betrachter), damit das Motiv für Ankommende aufrecht steht
func _place_mat(center: Vector3, top: float, out: Vector3) -> void:
	var mesh := MeshInstance3D.new()
	mesh.name = "Doormat"
	var box := BoxMesh.new()
	box.size = Vector3(MAT_SIZE.x, MAT_HEIGHT, MAT_SIZE.y)
	mesh.mesh = box
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = load("res://assets/shaders/doormat.gdshader")
	material.set_shader_parameter("coir", COIR[_rng.randi() % COIR.size()])
	material.set_shader_parameter("ink", MAT_INK[_rng.randi() % MAT_INK.size()])
	material.set_shader_parameter("motif", _rng.randi() % 5)
	material.set_shader_parameter("size_m", MAT_SIZE)
	mesh.material_override = material
	add_child(mesh, true)
	var away := Vector3(out.x, 0.0, out.z).normalized()
	mesh.global_transform = Transform3D(Basis(Vector3.UP.cross(away), Vector3.UP, away),
		Vector3(center.x, top + MAT_HEIGHT / 2.0, center.z))


## Ein bis drei Milchflaschen neben der Tür (erst auf der Scharnierseite versuchen, dann auf der Griffseite) – nur auf ebenem Grund
## am Boden oder auf der Türschwelle (nicht halb auf ihrer Kante, nicht oben auf dem Sockel der Hauswand). Steht der Sockel im
## Weg, rücken sie ein Stück von der Wand ab; liegt dort die Kante der Schwelle, etwas weiter zur Seite oder ganz auf die Schwelle.
func _add_bottles(door: HouseDoor, c: Vector3, out: Vector3, lat: Vector3, meshes: Array[MeshInstance3D]) -> void:
	for side: float in [-1.0, 1.0]:
		for beside: float in [0.24, 0.34, 0.14]:
			for extra: float in [0.0, 0.08, 0.16]:
				var spot := c + out * (0.16 + extra) + lat * side * (door.width / 2.0 + beside)
				if _bottle_spot_ok(spot, c.y, out, lat, meshes) \
						and _place_bottles(spot, _surface_at(spot, c.y, meshes), out, lat):
					return


## Ist der Platz für die Flaschen (etwa 14 x 10 cm) eben und höchstens 6 cm über dem Boden (Schwelle ja, Sockel nein)?
func _bottle_spot_ok(spot: Vector3, around_y: float, out: Vector3, lat: Vector3, meshes: Array[MeshInstance3D]) -> bool:
	var ground := _ground_at(spot, around_y)
	var y := _surface_at(spot, around_y, meshes)
	if is_nan(ground) or is_nan(y) or absf(ground - around_y) > 0.3 or y - ground > 0.06:
		return false
	if _greenery and _greenery.plant_near(Vector3(spot.x, y, spot.z), 0.1):
		return false  # Kübel oder Beet neben der Tür
	for offset: Vector3 in [lat * 0.07, -lat * 0.07, out * 0.05, -out * 0.05]:
		var y2 := _surface_at(spot + offset, around_y, meshes)
		if is_nan(y2) or absf(y2 - y) > 0.008:
			return false
	return true


## Stellt die Flaschen hin (false, wenn dort etwas im Weg steht).
func _place_bottles(spot: Vector3, y: float, out: Vector3, lat: Vector3) -> bool:
	if not _is_free(Vector3(spot.x, y + 0.22, spot.z), Vector3(0.3, 0.38, 0.3), out):
		return false
	var group := Node3D.new()
	group.name = "MilkBottles"
	add_child(group, true)
	group.global_position = Vector3(spot.x, y, spot.z)
	var count := _rng.randi_range(1, 3)
	var cap := _cap_materials[_rng.randi() % _cap_materials.size()]
	for k in count:
		var offset := lat * (k - (count - 1) / 2.0) * 0.085 + out * _rng.randf_range(-0.02, 0.02)
		for part: Array in [[_bottle_mesh, _bottle_material], [_cap_mesh, cap]]:
			var mi := MeshInstance3D.new()
			mi.mesh = part[0]
			mi.material_override = part[1]
			group.add_child(mi)
			mi.global_position = group.global_position + offset
	var local := to_local(group.global_position)
	_bottles.append({"node": group, "spot": Vector2(local.x, local.z),
		"take_in": _rng.randf_range(GameConfig.milk_take_in_hours.x, GameConfig.milk_take_in_hours.y)})
	return true


## Oberkante unter p: Boden (Kollision) oder höher liegende sichtbare Fläche des Hauses (Schwelle, Stufe), NAN ohne Boden.
func _surface_at(p: Vector3, around_y: float, meshes: Array[MeshInstance3D]) -> float:
	var ground := _ground_at(p, around_y)
	if is_nan(ground):
		return NAN
	var top := _visual_top(meshes, p, ground)
	return maxf(ground, top) if not is_nan(top) else ground


## Die Netze des Hauses, zu dem die Tür gehört (nicht die Tür selbst).
func _house_meshes(door: HouseDoor) -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	var house: Node = door.get_parent()
	for _i in 6:
		if house == null or house is HouseFacade or house.get_parent() == null:
			break
		house = house.get_parent()
	if house == null:
		return found
	for node in house.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh != null and not door.is_ancestor_of(mi):
			found.append(mi)
	return found


## Höchste sichtbare Fläche der Netze bei p (x/z) zwischen dem Boden und 35 cm darüber, NAN wenn keine.
func _visual_top(meshes: Array[MeshInstance3D], p: Vector3, ground: float) -> float:
	var best := NAN
	for mi in meshes:
		var box := mi.global_transform * mi.get_aabb()
		if p.x < box.position.x or p.x > box.end.x or p.z < box.position.z or p.z > box.end.z:
			continue
		if box.position.y > ground + 0.35 or box.end.y < ground - 0.02:
			continue
		var tri := mi.mesh.generate_triangle_mesh()
		if tri == null:
			continue
		var to_mesh := mi.global_transform.affine_inverse()
		var hit := tri.intersect_ray(to_mesh * Vector3(p.x, ground + 0.35, p.z), (to_mesh.basis * Vector3.DOWN).normalized())
		if hit.is_empty():
			continue
		var y := (mi.global_transform * (hit.position as Vector3)).y
		if y > ground + 0.003 and y < ground + 0.35 and (is_nan(best) or y > best):
			best = y
	return best


## Höhe des Bodens unter p (Strahl von oben), NAN ohne Treffer
func _ground_at(p: Vector3, around_y: float) -> float:
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(Vector3(p.x, around_y + 0.6, p.z), Vector3(p.x, around_y - 0.6, p.z), GROUND_MASK)
	var hit := space.intersect_ray(query)
	return NAN if hit.is_empty() else float(hit.position.y)


## Steht im Kasten (Mitte, Größe; ausgerichtet nach out) etwas?
func _is_free(center: Vector3, size: Vector3, out: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	var shape := BoxShape3D.new()
	shape.size = size
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = BLOCK_MASK
	var right := (-out).cross(Vector3.UP).normalized()
	query.transform = Transform3D(Basis(right, Vector3.UP, out), center)
	return space.intersect_shape(query, 1).is_empty()


## Flasche (gedrehter Umriss, geschlossen) und Deckel aus Folie
func _make_bottle_parts() -> void:
	var body := [Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.034, 0.006), Vector2(0.034, 0.12), Vector2(0.03, 0.15),
		Vector2(0.018, 0.18), Vector2(0.016, 0.205), Vector2(0.019, 0.21), Vector2(0.0, 0.21)]
	var cap := [Vector2(0.0, 0.208), Vector2(0.0205, 0.208), Vector2(0.0205, 0.218), Vector2(0.017, 0.222), Vector2(0.0, 0.222)]
	_bottle_mesh = _lathe(body)
	_cap_mesh = _lathe(cap)
	_bottle_material = StandardMaterial3D.new()
	_bottle_material.albedo_color = Color(0.97, 0.96, 0.93)
	_bottle_material.roughness = 0.18
	_bottle_material.clearcoat_enabled = true
	_bottle_material.clearcoat = 0.6
	for color: Color in CAP_COLORS:
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.metallic = 0.7
		m.roughness = 0.35
		_cap_materials.append(m)


## Drehkörper aus einem Umriss (Radius, Höhe), beginnt und endet auf der Achse – also geschlossen.
static func _lathe(profile: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 14
	for i in profile.size() - 1:
		var a: Vector2 = profile[i]
		var b: Vector2 = profile[i + 1]
		for k in sides:
			var t0 := TAU * k / sides
			var t1 := TAU * (k + 1) / sides
			var a0 := Vector3(cos(t0) * a.x, a.y, sin(t0) * a.x)
			var a1 := Vector3(cos(t1) * a.x, a.y, sin(t1) * a.x)
			var b0 := Vector3(cos(t0) * b.x, b.y, sin(t0) * b.x)
			var b1 := Vector3(cos(t1) * b.x, b.y, sin(t1) * b.x)
			var mid := (t0 + t1) / 2.0
			var slope := Vector2(b.y - a.y, -(b.x - a.x)).normalized()
			var n := Vector3(cos(mid) * slope.x, slope.y, sin(mid) * slope.x).normalized()
			for tri: Array in [[a0, b0, b1], [a0, b1, a1]]:
				var p0: Vector3 = tri[0]
				var p1: Vector3 = tri[1]
				var p2: Vector3 = tri[2]
				if (p1 - p0).cross(p2 - p0).length() < 1e-9:
					continue
				if (p1 - p0).cross(p2 - p0).dot(n) > 0.0:
					var swap := p1
					p1 = p2
					p2 = swap
				for v: Vector3 in [p0, p1, p2]:
					st.set_normal(n)
					st.add_vertex(v)
	return st.commit()
