class_name GardenArea
extends Node3D
## Der große Garten hinter Bücherei und Pub gehört zur Bücherei (seit Zettel 04 der Oase): Man gestaltet ihn im Gestaltungsmodus
## wie den Draußen-Raum vor der Tür – der Draußen-Raum (Room.outdoor) nimmt ihn als weitere Fläche an (Gruppe GROUP). Gestalten darf
## man auf dem Rasen; frei bleiben der Bach mit seinem Ufer, die Brücke mit dem Weg zur Veranda, die Kieswege, die Trittsteine und
## der Weg zur Rundbank, der Platz um die Bank und die Vogeltränke und die Beete an den Mauern. Glasanbau und Holzhäuschen gestaltet
## man von drinnen. Mauern und Hauswände prüft der Gestaltungsmodus über ihre Kollision („Zu nah an der Wand.“).
## Gebaut von Alley (setup); Koordinaten x/z wie unter „Outside“ (der Knoten liegt dort ohne Verschiebung, Boden y = 0).
## Wegenetz (find_path, AStarGrid2D mit NAV_STEP): Wer zu einem Gartenmöbel geht (Spaziergänger, Bücherei-Gäste, Katzen), läuft auf
## dem Rasen und den Wegen um Bauten, Beete, Bach, Mauern und die aufgestellten Möbel herum. Der feste Teil wird nach dem Start
## nach und nach ausgemessen (nav_ready), die Möbel bei jeder Änderung im Draußen-Raum neu eingetragen (attach_room).

const GROUP := &"garden_build_areas"
## Abstand zu den Gartenmauern und Hausrückseiten (m)
const WALL_GAP := 0.25
## So hoch über dem Rasen darf ein Punkt liegen und gehört noch zum Garten (Dinge auf Tischen, Hängendes an Laternen …)
const MAX_HEIGHT := 2.6

## Rasen (x/z), Rechtecke ohne Überlappung (fürs Raster im Gestaltungsmodus)
var _lawn: Array[Rect2] = []
## Was frei bleibt, je mit Hinweis für den Gestaltungsmodus: {"line": PackedVector2Array, "half": float}, {"circle": Vector2,
## "radius": float}, {"poly": PackedVector2Array} oder {"box": Rect2, "xform": Transform2D (Lage des Rechtecks)}; dazu "text" und
## "solid" = true, wenn man dort auch nicht gehen kann (Bauten, Beete – fürs Wegenetz), "clear" = true: was ein älterer Spielstand
## dort stehen hat, kommt nach dem Laden ins Lager (clear_buildings)
var _keep_free: Array[Dictionary] = []


## Rasen und freie Stellen aus der Lage des Gartens: model = Modell des Gartens (Pflanzplätze der Beete), pub_back = Rückseite des
## Hauses hinter der Gasse (z), row_back = Rückseite der Häuser neben der Bücherei (z).
func setup(model: Node3D, pub_back: float, row_back: float) -> void:
	add_to_group(GROUP)
	var right := StreetLayout.backyard_right_x()
	var left := GameConfig.backyard_left_x
	var back := GameConfig.backyard_back_wall_z
	var g := WALL_GAP
	_lawn = [Rect2(right + g, pub_back + g, left - right - 2.0 * g, back - pub_back - 2.0 * g),
		Rect2(StreetLayout.HOUSE_LEFT + g, minf(row_back, StreetLayout.HOUSE_BACK) + g, left - StreetLayout.HOUSE_LEFT - 2.0 * g,
			pub_back - minf(row_back, StreetLayout.HOUSE_BACK))]
	_add_buildings()
	_add_water()
	_add_paths(pub_back)
	_add_beds(model)


## Liegt der Punkt (Welt) auf dem Rasen, wo man etwas aufstellen darf?
func has_build_point(world: Vector3) -> bool:
	return on_lawn(world) and refusal(world).is_empty()


## Warum hier nichts stehen darf (leer = darf, oder der Punkt liegt gar nicht im Garten).
func refusal(world: Vector3) -> String:
	if not on_lawn(world):
		return ""
	var local := to_local(world)
	var p := Vector2(local.x, local.z)
	for zone in _keep_free:
		if _in_zone(zone, p):
			return String(zone.text)
	return ""


## Liegt der Punkt (Welt) über dem Rasen des Gartens (ohne die freien Stellen zu beachten)?
func on_lawn(world: Vector3) -> bool:
	var local := to_local(world)
	if local.y < -0.3 or local.y > MAX_HEIGHT:
		return false
	for rect in _lawn:
		if rect.has_point(Vector2(local.x, local.z)):
			return true
	return false


## Rasen als Rechtecke (x/z wie unter „Outside“) – fürs Raster im Gestaltungsmodus.
func grid_rects() -> Array[Rect2]:
	return _lawn.duplicate()


## Liegt p (x/z) in dieser freien Stelle?
static func _in_zone(zone: Dictionary, p: Vector2) -> bool:
	if zone.has("line"):
		var line: PackedVector2Array = zone.line
		for i in range(1, line.size()):
			if Geometry2D.get_closest_point_to_segment(p, line[i - 1], line[i]).distance_to(p) < float(zone.half):
				return true
		return false
	if zone.has("circle"):
		return p.distance_to(zone.circle) < float(zone.radius)
	if zone.has("poly"):
		return Geometry2D.is_point_in_polygon(p, zone.poly)
	if zone.has("box"):
		return (zone.box as Rect2).has_point((zone.xform as Transform2D).affine_inverse() * p)
	return false


## Glasanbau, Hinterzimmer und Holzhäuschen: von drinnen gestalten (ihre Wände haben Kollision).
func _add_buildings() -> void:
	var x := GameConfig.conservatory_x
	var z0 := Conservatory.LIBRARY_BACK_Z
	var z1 := z0 + GameConfig.conservatory_depth
	var ch := GameConfig.conservatory_chamfer
	_keep_free.append({"poly": PackedVector2Array([Vector2(x.x, z0), Vector2(x.x, z1 - ch), Vector2(x.x + ch, z1),
		Vector2(x.y - ch, z1), Vector2(x.y, z1 - ch), Vector2(x.y, z0)]), "text": "Den Glasanbau gestaltest du von drinnen.",
		"solid": true, "clear": true})
	_keep_free.append({"box": BackRoom.back_area().grow(0.2), "xform": Transform2D.IDENTITY, "text": "Zu nah an der Wand."})
	_keep_free.append({"poly": StreetLayout.backyard_cottage_corners(), "text": "Das Häuschen richtest du von drinnen ein.",
		"solid": true})
	# hinter dem Häuschen (die Mauern enden an seinen Seitenwänden): dort kommt man nicht hin
	var ends := StreetLayout.backyard_wall_ends()
	var left := GameConfig.backyard_left_x
	var back := GameConfig.backyard_back_wall_z
	_keep_free.append({"poly": PackedVector2Array([Vector2(ends.y - 0.3, back + 0.5), Vector2(left + 0.5, back + 0.5),
		Vector2(left + 0.5, ends.x - 0.3)]), "text": "Hinter das Häuschen kommt man nicht.", "solid": true})


## Bach mit Ufer (Schilf, Steine) und die Brücke samt Rampen – an ihrem Ende geht es gleich auf die Veranda des Häuschens.
func _add_water() -> void:
	var turn := deg_to_rad(GameConfig.backyard_bridge_turn)
	var along := Vector2(sin(turn), cos(turn))
	var center := GameConfig.backyard_bridge_center
	var size := GameConfig.backyard_bridge_size
	var start := center - along * size.x / 2.0
	var end := center + along * size.x / 2.0
	_keep_free.append({"line": PackedVector2Array([start - along * 1.0, end + along * 1.1]), "half": size.y / 2.0 + 0.3,
		"text": "Der Weg über die Brücke bleibt frei."})
	_keep_free.append({"line": StreetLayout.backyard_stream_line(), "half": GameConfig.backyard_stream_width / 2.0 + 0.3,
		"text": "Zu nah am Bach."})


## Kieswege (dieselben Stützpunkte wie build_storybook_backyard.py gravel_path – das Modell rundet sie), Trittsteine und der Weg
## der Spaziergänger zur Rundbank, Platz um Bank und Vogeltränke.
func _add_paths(pub_back: float) -> void:
	var mid := (StreetLayout.HOUSE_LEFT + StreetLayout.alley_far_x()) / 2.0
	var turn := deg_to_rad(GameConfig.backyard_bridge_turn)
	var along := Vector2(sin(turn), cos(turn))
	var start := GameConfig.backyard_bridge_center - along * GameConfig.backyard_bridge_size.x / 2.0
	_keep_free.append({"line": PackedVector2Array([Vector2(mid, pub_back - 0.2), Vector2(mid + 0.4, pub_back + 1.6),
		Vector2(mid + 2.0, pub_back + 3.2), Vector2(mid + 3.6, pub_back + 6.2), start - along * 1.4, start + along * 0.05]),
		"half": 0.8, "text": "Der Kiesweg bleibt frei."})
	# schmaler Weg von der Tür des Glasanbaus (auf der linken Schräge) hinüber zum Kiesweg
	var x0 := GameConfig.conservatory_x.x
	var ch := GameConfig.conservatory_chamfer
	var door := Vector2(x0 + ch / 2.0, Conservatory.LIBRARY_BACK_Z + GameConfig.conservatory_depth - ch / 2.0)
	var out := Vector2(-1.0, 1.0).normalized()
	var s1 := door + out * 0.8
	_keep_free.append({"line": PackedVector2Array([door, s1, Vector2(s1.x - 0.55, s1.y + 0.2), Vector2(mid + 1.5, s1.y + 0.3)]),
		"half": 0.7, "text": "Der Weg zur Tür bleibt frei."})
	# die Flügel gehen nach außen auf (je 0,65 m breit): vor der Tür bleibt ihr Schwenkbereich frei
	_keep_free.append({"line": PackedVector2Array([door, door + out * 0.75]), "half": 0.85, "text": "Hier gehen die Türen auf.",
		"clear": true})
	# Rundbank um den Baum, Vogeltränke dahinter, Trittsteine und der Weg aus der Gasse zur Bank (Spaziergänger, Alley)
	var tree := StreetLayout.garden_tree()
	var lane_x := StreetPaths.library_alley_points()[1].x
	_keep_free.append({"circle": tree, "radius": Alley.BENCH_APPROACH + 0.3, "text": "Rund um die Bank bleibt Platz."})
	_keep_free.append({"circle": tree + Vector2(1.8, 3.2), "radius": 0.65, "text": "Hier steht die Vogeltränke."})
	_keep_free.append({"line": PackedVector2Array([Vector2(StreetLayout.alley_far_x() + 0.5, tree.y + 0.9),
		Vector2(tree.x + 0.6, tree.y + 0.9)]), "half": 0.55, "text": "Die Trittsteine bleiben frei."})
	_keep_free.append({"line": PackedVector2Array([Vector2(lane_x, pub_back - 0.2), Vector2(lane_x, tree.y + 1.6)]), "half": 0.6,
		"text": "Der Weg zur Bank bleibt frei."})
	# Spaziergänger gehen aus der Gasse quer zu ihren Plätzen an der Bank (StreetLife._garden_actions)
	for angle in Alley.BENCH_WALKER_SEATS:
		var approach := tree + Vector2(cos(angle), sin(angle)) * Alley.BENCH_APPROACH
		_keep_free.append({"line": PackedVector2Array([Vector2(lane_x, approach.y), approach]), "half": 0.5,
			"text": "Der Weg zur Bank bleibt frei."})


## Beete an den Mauern (Pflanzplätze „PlantSpot_bed_…“ im Modell): dort wachsen schon Blumen.
func _add_beds(model: Node3D) -> void:
	if model == null:
		return
	for node in model.find_children("PlantSpot_bed_*", "Node3D", true, false):
		var spot := node as Node3D
		var extras: Dictionary = spot.get_meta("extras", {})
		var size := Vector2(float(extras.get("width", 1.0)), float(extras.get("depth", 1.0))) + Vector2(0.3, 0.3)
		var local := to_local(spot.global_position)
		var p := Vector2(local.x, local.z)
		if not _lawn.any(func(rect: Rect2) -> bool: return rect.grow(0.5).has_point(p)):
			continue
		# Drehung um die Hochachse: lokal x/z des Pflanzplatzes in x/z des Gartens
		var ax := global_basis.inverse() * spot.global_basis.x
		var xform := Transform2D(Vector2(ax.x, ax.z).normalized(), Vector2(-ax.z, ax.x).normalized(), p)
		_keep_free.append({"box": Rect2(-size / 2.0, size), "xform": xform, "text": "Hier wachsen Blumen.", "solid": true})


# --- Wege im Garten (Gäste der Bücherei, Spaziergänger, Katzen) ---

## Raster der Wege (m) und Abstand der Wegmitte zu Möbeln, Mauern und Bauten (m, etwa eine halbe Figur)
const NAV_STEP := 0.2
const NAV_CLEARANCE := 0.3
## So viele Zellen werden je Physik-Bild ausgemessen (das feste Raster entsteht nach dem Start in kleinen Stücken, ohne Ruckeln)
const NAV_SCAN_PER_FRAME := 900

## Draußen-Raum (Möbel im Garten), meldet sich mit attach_room an
var outdoor: Room
var _nav: AStarGrid2D
var _nav_origin := Vector2.ZERO
var _nav_size := Vector2i.ZERO
## Feste Hindernisse je Zelle (1 = fest: Mauer, Bach, Bank, Bau, Beet; außerhalb des Rasens) – einmal ausgemessen
var _nav_static := PackedByteArray()
var _nav_scanned := 0
var _nav_dirty := true
## Möbel im Garten (neu gesammelt, sobald sich etwas ändert)
var _furniture: Array[PlacedFurniture] = []
var _furniture_dirty := true


## Der Draußen-Raum meldet sich an: ändern sich seine Möbel, werden die Wege neu gelegt.
func attach_room(room: Room) -> void:
	outdoor = room
	room.layout_changed.connect(_on_layout_changed)


## Nach dem Laden (Room.load_save_data): Was in einem älteren Spielstand im Garten dort steht, wo jetzt der Glasanbau steht oder
## seine Tür aufgeht (seit der Testrunde nach Zettel 04 der Oase ist er größer und die Tür geht nach außen auf), kommt ins Lager –
## mit einem Hinweis. Geprüft werden der Fußpunkt und die Ecken des Umrisses (Zonen mit "clear").
func clear_buildings() -> void:
	if outdoor == null:
		return
	var moved := 0
	for item in outdoor.get_placed_furniture():
		if item.data == null or item.data.is_fixed or item.support_uid > 0 or not on_lawn(item.global_position):
			continue
		if not _hits_building(item):
			continue
		Inventory.add_furniture(item.data.get_id(), 1, item.variant)
		for dependent in outdoor.get_dependents(item):
			if dependent.data:
				Inventory.add_furniture(dependent.data.get_id(), 1, dependent.variant)
		outdoor.remove_furniture(item)
		moved += 1
	if moved > 0:
		Notice.post(self, "Aus dem Weg ins Lager gelegt (Garten): %d" % moved)


func _hits_building(item: PlacedFurniture) -> bool:
	var box := Conservatory.visual_bounds(item)
	var points: Array[Vector3] = [item.global_position]
	if box.size != Vector3.ZERO:
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
			points.append(box.position + Vector3(box.size.x * corner.x, 0.0, box.size.z * corner.y))
	for point in points:
		var local := to_local(point)
		for zone in _keep_free:
			if zone.get("clear", false) and _in_zone(zone, Vector2(local.x, local.z)):
				return true
	return false


func _on_layout_changed() -> void:
	_nav_dirty = true
	_furniture_dirty = true


## Feste Hindernisse haben sich geändert (Sperren der Story, ExpansionSites): alles neu ausmessen.
func rescan() -> void:
	_nav_scanned = 0
	_nav_dirty = true


## Ist das Wegenetz fertig ausgemessen? (Bis dahin geht niemand zu Plätzen im Garten.)
func nav_ready() -> bool:
	return _nav_size != Vector2i.ZERO and _nav_scanned >= _nav_size.x * _nav_size.y


func _physics_process(_delta: float) -> void:
	if _lawn.is_empty() or nav_ready():
		return
	if _nav_size == Vector2i.ZERO:
		var bounds := _lawn[0]
		for rect in _lawn:
			bounds = bounds.merge(rect)
		_nav_origin = bounds.position
		_nav_size = Vector2i(ceili(bounds.size.x / NAV_STEP), ceili(bounds.size.y / NAV_STEP))
		_nav_static.resize(_nav_size.x * _nav_size.y)
	var space := get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = NAV_CLEARANCE
	cylinder.height = 1.4
	query.shape = cylinder
	query.collision_mask = FurnitureUtils.WORLD_LAYER_BIT
	var total := _nav_size.x * _nav_size.y
	var stop := mini(total, _nav_scanned + NAV_SCAN_PER_FRAME)
	for i in range(_nav_scanned, stop):
		var p := _cell_center(Vector2i(i % _nav_size.x, i / _nav_size.x))
		var solid := not _lawn.any(func(rect: Rect2) -> bool: return rect.has_point(p)) or _static_zone(p)
		if not solid:
			query.transform = Transform3D(Basis.IDENTITY, to_global(Vector3(p.x, 0.15 + 0.7, p.y)))
			solid = not space.intersect_shape(query, 1).is_empty()
		_nav_static[i] = 1 if solid else 0
	_nav_scanned = stop
	_nav_dirty = true


## Feste Stellen ohne eigene Kollision: Bauten von innen, hinter dem Häuschen, Beete, Bach (dort steht nur eine unsichtbare Wand).
func _static_zone(p: Vector2) -> bool:
	for zone in _keep_free:
		if zone.get("solid", false) and _in_zone(zone, p):
			return true
	var stream := StreetLayout.backyard_stream_line()
	for i in range(1, stream.size()):
		if Geometry2D.get_closest_point_to_segment(p, stream[i - 1], stream[i]).distance_to(p) \
				< GameConfig.backyard_stream_width / 2.0 + 0.1:
			return true
	return false


## Möbel im Garten: Zellen unter ihrer Grundfläche (mit Abstand) sind fest; dazu die festen Hindernisse.
func _ensure_nav() -> void:
	if not _nav_dirty or not nav_ready():
		return
	_nav_dirty = false
	if _nav == null:
		_nav = AStarGrid2D.new()
		_nav.region = Rect2i(Vector2i.ZERO, _nav_size)
		_nav.cell_size = Vector2.ONE
		_nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		_nav.update()
	for i in _nav_static.size():
		_nav.set_point_solid(Vector2i(i % _nav_size.x, i / _nav_size.x), _nav_static[i] == 1)
	for item in garden_furniture():
		var half := item.data.get_footprint_size() / 2.0 + Vector2(NAV_CLEARANCE, NAV_CLEARANCE)
		var local := to_local(item.global_position)
		var reach := half.length()
		var c0 := _cell_of(Vector2(local.x, local.z) - Vector2(reach, reach))
		var c1 := _cell_of(Vector2(local.x, local.z) + Vector2(reach, reach))
		var inverse := item.global_transform.affine_inverse()
		for x in range(maxi(c0.x, 0), mini(c1.x + 1, _nav_size.x)):
			for y in range(maxi(c0.y, 0), mini(c1.y + 1, _nav_size.y)):
				var p := _cell_center(Vector2i(x, y))
				var in_item := inverse * to_global(Vector3(p.x, local.y, p.y))
				if absf(in_item.x) < half.x and absf(in_item.z) < half.y:
					_nav.set_point_solid(Vector2i(x, y), true)


## Möbel, die im Garten auf dem Rasen stehen (nicht auf anderen Möbeln, nicht vor der Bücherei oder in der Gasse, nicht auf der
## Veranda des Holzhäuschens – das gehört der Spielfigur allein, seit der Testrunde nach Zettel 04 der Oase).
func garden_furniture() -> Array[PlacedFurniture]:
	if _furniture_dirty:
		_furniture_dirty = false
		_furniture.clear()
		if outdoor:
			for item in outdoor.get_placed_furniture():
				if item.data and item.support_uid <= 0 and on_lawn(item.global_position) \
						and not outdoor.in_build_frame(item.global_position):
					_furniture.append(item)
	var result: Array[PlacedFurniture] = []
	# erst prüfen, dann typisieren (ein gelöschtes Möbelstück in einer typisierten Schleife hält Godot 4.6 an)
	for item_any: Variant in _furniture:
		if is_instance_valid(item_any) and not (item_any as Node).is_queued_for_deletion():
			result.append(item_any as PlacedFurniture)
	return result


## Steht an der Stelle p (x/z) ein Möbelstück im Garten (Grundfläche um margin vergrößert)? Für Katzen, die frei umherstreifen.
func furniture_at(p: Vector2, margin: float) -> bool:
	for item in garden_furniture():
		var half := item.data.get_footprint_size() / 2.0 + Vector2(margin, margin)
		var in_item := item.global_transform.affine_inverse() * to_global(Vector3(p.x, to_local(item.global_position).y, p.y))
		if absf(in_item.x) < half.x and absf(in_item.z) < half.y:
			return true
	return false


## Sitzplätze auf Möbeln im Garten.
func garden_seats() -> Array[SeatPoint]:
	var result: Array[SeatPoint] = []
	for item in garden_furniture():
		for node in item.find_children("*", "SeatPoint", true, false):
			result.append(node as SeatPoint)
	return result


## Wo man vor dem Hinsetzen steht (x/z wie unter „Outside“): vor dem Sitz – steht dort ein Tisch, seitlich daneben;
## Vector2.INF, wenn kein freier Platz dort ist oder das Wegenetz noch nicht fertig ist.
func seat_approach(seat: SeatPoint) -> Vector2:
	_ensure_nav()
	if _nav == null:
		return Vector2.INF
	var front3 := to_local(seat.global_position + seat.global_basis.z * 0.5)
	var aside_x := to_local(seat.global_position + seat.global_basis.x * 0.55 + seat.global_basis.z * 0.15)
	var aside_y := to_local(seat.global_position - seat.global_basis.x * 0.55 + seat.global_basis.z * 0.15)
	for p3: Vector3 in [front3, aside_x, aside_y]:
		var p := Vector2(p3.x, p3.z)
		var free := nearest_walkable(p)
		if free != Vector2.INF and free.distance_to(p) < 0.35:
			return free
	return Vector2.INF


## Kann man hier gehen (x/z)? (Rasen, nicht an Möbeln, Mauern, Bauten, Bach, Beeten)
func is_walkable(p: Vector2) -> bool:
	_ensure_nav()
	if _nav == null:
		return false
	var c := _cell_of(p)
	return _nav.region.has_point(c) and not _nav.is_point_solid(c)


## Nächste Stelle, an der man gehen kann (Mitte einer freien Zelle), sonst Vector2.INF.
func nearest_walkable(p: Vector2) -> Vector2:
	_ensure_nav()
	if _nav == null:
		return Vector2.INF
	var c := _nearest_cell(_cell_of(p))
	return Vector2.INF if c == Vector2i(-1, -1) else _cell_center(c)


## Weg von a nach b (x/z) um alles herum, geglättet; leer, wenn es keinen gibt (oder das Wegenetz noch nicht fertig ist).
## a und b selbst sind Anfang und Ende (sie dürfen knapp neben dem Wegenetz liegen, z. B. vor einer Tür).
func find_path(a: Vector2, b: Vector2) -> PackedVector2Array:
	_ensure_nav()
	if _nav == null:
		return PackedVector2Array()
	var ca := _nearest_cell(_cell_of(a))
	var cb := _nearest_cell(_cell_of(b))
	if ca == Vector2i(-1, -1) or cb == Vector2i(-1, -1):
		return PackedVector2Array()
	var cells := _nav.get_id_path(ca, cb)
	if cells.is_empty():
		return PackedVector2Array()
	var points := PackedVector2Array([a])
	# Glätten: von jeder Zelle so weit wie möglich geradeaus (freie Sicht über das Raster)
	var i := 0
	while i < cells.size() - 1:
		var j := cells.size() - 1
		while j > i + 1 and not _clear_line(cells[i], cells[j]):
			j -= 1
		if j < cells.size() - 1:
			points.append(_cell_center(cells[j]))
		i = j
	points.append(b)
	return points


## Ist die gerade Linie von a nach b (x/z) überall begehbar?
func clear_line(a: Vector2, b: Vector2) -> bool:
	_ensure_nav()
	return _nav != null and _clear_line(_cell_of(a), _cell_of(b))


func _clear_line(a: Vector2i, b: Vector2i) -> bool:
	var steps := maxi(absi(b.x - a.x), absi(b.y - a.y)) * 2
	for k in steps + 1:
		var t := float(k) / maxf(steps, 1)
		var c := Vector2i(roundi(lerpf(a.x, b.x, t)), roundi(lerpf(a.y, b.y, t)))
		if not _nav.region.has_point(c) or _nav.is_point_solid(c):
			return false
	return true


func _cell_of(p: Vector2) -> Vector2i:
	return Vector2i(floori((p.x - _nav_origin.x) / NAV_STEP), floori((p.y - _nav_origin.y) / NAV_STEP))


func _cell_center(c: Vector2i) -> Vector2:
	return _nav_origin + (Vector2(c) + Vector2(0.5, 0.5)) * NAV_STEP


## Nächste freie Zelle (Suche in wachsenden Ringen, bis 1,6 m), sonst (-1, -1).
func _nearest_cell(c: Vector2i) -> Vector2i:
	for r in 9:
		var best := Vector2i(-1, -1)
		var best_d := INF
		for dx in range(-r, r + 1):
			for dy in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var n := c + Vector2i(dx, dy)
				if _nav.region.has_point(n) and not _nav.is_point_solid(n):
					var d := Vector2(dx, dy).length()
					if d < best_d:
						best_d = d
						best = n
		if best != Vector2i(-1, -1):
			return best
	return Vector2i(-1, -1)
