class_name Room
extends Node3D
## Ein Raum des Hauses: verwaltet seine Möbel, Wandfarbe und Boden.
##
## Der Gestaltungsmodus fügt hier Möbel hinzu, verschiebt und entfernt sie.
## (Ob etwas im Inventar ist, regelt der Gestaltungsmodus mit Inventory.)
## Der Raum merkt sich alles im Spielstand (Gruppe "persist", siehe SaveManager).

## Wird gesendet, wenn sich Möbel, Wandfarbe oder Boden ändern.
signal layout_changed

## Eindeutiger Name dieses Raums im Spielstand.
@export var save_key: String = "ground_floor_room"
## Wandfarbe, Boden und Decke beim allerersten Start (ids aus data/surfaces/).
@export var default_wall_id: String = "wall_warm_plaster"
@export var default_floor_id: String = "floor_oak_planks"
@export var default_ceiling_id: String = "ceiling_warm_white"
## Innenfläche des Raums (x und z in Metern), in der Möbel stehen dürfen.
@export var build_area: Rect2 = Rect2(-3.0, -4.0, 6.0, 8.0)
## Hinterzimmer anbauen (seit Etappe 7, BackRoom): dann gehört seine Fläche auch zum Bauen.
@export var with_back_room: bool = false
## Glasanbau hinter dem Laden (seit Etappe 8d, Zettel 03 der Oase, Conservatory): seine Fläche gehört auch zum Bauen.
@export var with_conservatory: bool = false
var conservatory: Conservatory
## Weitere Flächen zum Bauen (x/z), z. B. das Hinterzimmer.
var extra_build_areas: Array[Rect2] = []
## Höhe des Fußbodens.
@export var floor_height: float = 0.0
## Draußen (seit „Draußen gestalten“, Szene scenes/rooms/outdoor_area.tscn): ein Raum ohne Wände, Boden- und Deckenbelag –
## nur Möbel (aus der Abteilung „Draußen“, siehe FurnitureData.is_outdoor), ausgelegte Bücher und Spielstand. Was auf dem
## Boden steht, bekommt Hindernisse für Passanten (StreetObstacle), Sitzplätze für Passanten (StreetSeat). Seit Zettel 04 der Oase
## gehört auch der große Garten dazu (garden, GardenArea: Rasen ohne Wege, Bach, Beete und Bauten).
@export var outdoor: bool = false
## Zuhause (seit Etappe 8d, Holzhäuschen im Garten): ein Innenraum ohne die Besonderheiten der Bücherei (keine abgeschrägte Ecke,
## kein Laden, keine Bauteile „Structure“) – Wände (Walls/…) und Boden (FloorCovering) legt das Spiel selbst an, alle Innen-Möbel
## sind erlaubt. Der Gestaltungsmodus findet ihn über die Gruppe HOME_GROUP.
@export var home: bool = false
const HOME_GROUP := &"home_rooms"
## Weitere, gedrehte Flächen zum Bauen (seit Etappe 8d, Veranda des Häuschens): je {"xform": Transform3D (Lage der Fläche im
## Raum: Mitte, x/z wie die Fläche), "rect": Rect2 (x/z in dieser Lage)}. Knoten der Gruppe OUTDOOR_AREA_GROUP (Metadaten
## "size" = Vector2) melden sich so beim Draußen-Raum an.
var extra_build_frames: Array[Dictionary] = []
const OUTDOOR_AREA_GROUP := &"outdoor_build_areas"
## Der große Garten (seit Zettel 04 der Oase, GardenArea): gehört draußen auch zur Fläche – auf dem Rasen, nicht auf Wegen, am
## Bach oder in Beeten.
var garden: GardenArea

@onready var furniture_root: Node3D = $Furniture
## Die Wände, die in Abschnitten gestrichen werden können (inkl. der schrägen Eingangswand; draußen keine).
@onready var _walls: Array[PaintableWall] = _existing_walls()
## Boden und Decke, die in Abschnitten gestaltet werden können (draußen keine).
@onready var _grids := _existing_grids()
## Fenster- und Türlaibung: bekommen die Farbe des Wandabschnitts, in dem sie liegen. Die Aussparungen
## (CSG) baut seit Etappe 6c die Fassade passend zur Form (RoomOpenings) – darum werden sie jedes Mal
## gesucht. CSG-Wand → Farbwand.
## Nachrutschen nach dem Laden (_settle_on_supports): so weit darf die Fläche entfernt sein, ab so viel wird verschoben.
const SETTLE_RANGE := 0.4
const SETTLE_MIN := 0.004

const REVEAL_WALLS := {"Structure/WallFront": "Walls/Front", "Structure/WallLeft": "Walls/Left",
	"Structure/WallDiagonal": "Walls/Diagonal"}
## Hier darf man etwas aufhängen (Wandbilder, Lichtschalter …).
@onready var _hang_walls: Array[Node] = _existing_nodes(["Structure/WallLeft", "Structure/WallRight", "Structure/WallBack",
	"Structure/WallFront", "Structure/WallDiagonal"])
## Hier darf man etwas an die Tür hängen (z. B. einen Türkranz).
@onready var _hang_doors: Array[Node] = _existing_nodes(["Door/Hinge/DoorLeaf"])
## Hier darf man etwas an die Decke hängen (z. B. Deckenlampen).
@onready var _hang_ceilings: Array[Node] = _existing_nodes(["Structure/Ceiling"])

## Wohin etwas gehängt werden kann (gleiche Werte wie FurnitureData.placement).
enum HangKind { NONE = 0, WALL = 4, DOOR = 8, CEILING = 16 }

## Draußen (seit „Draußen gestalten“): feste Ablageflächen außerhalb des Streifens, die der Draußen-Raum auch annimmt (Seiten
## der Eingangstreppe, EntranceSteps) – dort darf nur stehen, was ganz auf die Fläche passt.
const OUTDOOR_SURFACE_GROUP := &"outdoor_build_surfaces"
## Kollisionen, durch die der Gestaltungsmodus beim Aufstellen auf solchen Flächen hindurchschaut (die Lauf-Rampe der Treppe).
const PASS_THROUGH_GROUP := &"build_pass_through"

## Bücher, die in diesem Raum frei herumliegen (auf Tischen, dem Boden …), siehe LooseBooks.
var loose_books: LooseBooks

var _next_uid: int = 1
## Mass der abgeschrägten vorderen linken Ecke (aus GameConfig.corner_cut); die Ecke bleibt frei.
var _corner_cut: float = 0.0
## Wo Unverzichtbares (z. B. das Tablet) ursprünglich steht – falls es in einem Spielstand
## fehlt, kommt es dorthin zurück. id -> { "support_id": …, "transform": … }
var _essential_spots: Dictionary = {}


func _ready() -> void:
	loose_books = LooseBooks.new()
	loose_books.name = "LooseBooks"
	add_child(loose_books)
	if outdoor:
		_ready_outdoor()
		return
	if home:
		_ready_home()
		return
	_corner_cut = GameConfig.corner_cut
	_apply_room_height(GameConfig.room_height)
	if with_back_room:
		var back := BackRoom.new()
		back.name = "BackRoom"
		add_child(back)
		back.build(self)
		extra_build_areas.append(BackRoom.back_area())
		add_to_group(Lending.ROOM_GROUP)  # der Laden (für Besucher und Ausleihe)
	if with_conservatory:
		conservatory = Conservatory.new()
		conservatory.name = "Conservatory"
		add_child(conservatory)
		conservatory.build(self)
	if with_back_room:
		# Nachts gehen zufällig Fenster aus (storybook.gdshaderinc window_glow) – nie im Laden selbst
		var lit := build_area.merge(BackRoom.back_area()).grow(0.5)
		var corner_a := to_global(Vector3(lit.position.x, -0.2, lit.position.y))
		var corner_b := to_global(Vector3(lit.end.x, GameConfig.room_height + 0.4, lit.end.y))
		RenderingServer.global_shader_parameter_set(&"library_area_min", corner_a.min(corner_b))
		RenderingServer.global_shader_parameter_set(&"library_area_max", corner_a.max(corner_b))
		# Innenraum ohne Rand (seit der großen Überarbeitung): hier färbt sich im Herbst kein Laub (Zimmerpflanzen)
		var inner := build_area.merge(BackRoom.back_area())
		var inner_a := to_global(Vector3(inner.position.x, -0.2, inner.position.y))
		var inner_b := to_global(Vector3(inner.end.x, GameConfig.room_height + 0.4, inner.end.y))
		RenderingServer.global_shader_parameter_set(&"season_inside_min", inner_a.min(inner_b))
		RenderingServer.global_shader_parameter_set(&"season_inside_max", inner_a.max(inner_b))
		# … ohne die abgeschnittene Ecke mit der Tür (seit Schritt 2 des Winters): Treppenabsatz davor ist draußen (Schnee, Regen)
		var cut := _corner_cut - StreetLayout.WALL * sqrt(2.0)  # Außenkante der schrägen Wand
		var corner := Vector3(build_area.position.x, 0.0, build_area.position.y)
		RenderingServer.global_shader_parameter_set(&"season_inside_cut", Room.cut_plane(to_global(corner + Vector3(cut, 0.0, 0.0)),
			to_global(corner + Vector3(0.0, 0.0, cut)), to_global(corner)))
		RenderingServer.global_shader_parameter_set(&"season_ground_y", StreetLayout.ground_y())
		# Schilder „Geöffnet/Geschlossen“ außen und innen an der Ladentür
		for door: Node in find_children("*", "Door", true, false):
			OpenSign.attach(door as Door)
			break
	add_to_group(SaveManager.PERSIST_GROUP)
	for item in get_placed_furniture():
		_assign_uid(item)
	_remember_essential_spots()
	var back_room := get_node_or_null("BackRoom") as BackRoom
	if back_room:
		back_room.remember_workshop()
	_paint_everything(default_wall_id)
	_paint_everything(default_floor_id)
	_paint_everything(default_ceiling_id)
	layout_changed.connect(SaveManager.request_save)


## Zuhause: Möbel, Wandfarben, Boden und Spielstand – ohne die Bauteile und Einstellungen des Ladens.
func _ready_home() -> void:
	add_to_group(SaveManager.PERSIST_GROUP)
	add_to_group(HOME_GROUP)
	for item in get_placed_furniture():
		_assign_uid(item)
	_paint_everything(default_wall_id)
	_paint_everything(default_floor_id)
	layout_changed.connect(SaveManager.request_save)


## Draußen: nur Möbel und Spielstand; Hindernisse und Sitzplätze für Passanten folgen den Möbeln.
func _ready_outdoor() -> void:
	add_to_group(SaveManager.PERSIST_GROUP)
	# zweiter Streifen: in der Gasse an der Seitenwand der Bücherei (seit der Testrunde nach 8d)
	if GameConfig.outdoor_alley_strip.has_area():
		extra_build_areas.append(GameConfig.outdoor_alley_strip)
	# gedrehte Flächen, z. B. die Veranda des Holzhäuschens (der Garten ist schon bereit: er steht vorher im Baum)
	for node in get_tree().get_nodes_in_group(OUTDOOR_AREA_GROUP):
		var area := node as Node3D
		var size: Vector2 = area.get_meta("size", Vector2.ZERO)
		if area and size != Vector2.ZERO:
			extra_build_frames.append({"xform": global_transform.affine_inverse() * area.global_transform,
				"rect": Rect2(-size / 2.0, size)})
	garden = get_tree().get_first_node_in_group(GardenArea.GROUP) as GardenArea
	if garden:
		garden.attach_room(self)   # Wege im Garten um die Möbel herum
	for item in get_placed_furniture():
		_assign_uid(item)
	layout_changed.connect(SaveManager.request_save)
	layout_changed.connect(_queue_street_update)


## Vorhandene Wände (draußen gibt es keine).
func _existing_walls() -> Array[PaintableWall]:
	var result: Array[PaintableWall] = []
	for path in ["Walls/Left", "Walls/Right", "Walls/Back", "Walls/Front", "Walls/Diagonal"]:
		var wall := get_node_or_null(path) as PaintableWall
		if wall:
			result.append(wall)
	return result


## Vorhandene Boden- und Deckenbeläge (draußen keine).
func _existing_grids() -> Dictionary:
	var result := {}
	for pair: Array in [[SurfaceData.Kind.FLOOR, "FloorCovering"], [SurfaceData.Kind.CEILING, "CeilingCovering"]]:
		var grid := get_node_or_null(String(pair[1])) as PaintableGrid
		if grid:
			result[pair[0]] = grid
	return result


func _existing_nodes(paths: Array) -> Array[Node]:
	var result: Array[Node] = []
	for path: String in paths:
		var node := get_node_or_null(path)
		if node:
			result.append(node)
	return result


# --- Draußen: Hindernisse und Sitzplätze für Passanten ---

var _street_update_queued := false


func _queue_street_update() -> void:
	if _street_update_queued:
		return
	_street_update_queued = true
	_update_street.call_deferred()


## Jedes Möbelstück auf dem Boden bekommt Kreise (StreetObstacle), die seine Grundfläche abdecken: Passanten, Besucher und
## Katzen gehen außen herum. Danach liest das Straßenleben Hindernisse und Sitzplätze neu ein.
func _update_street() -> void:
	_street_update_queued = false
	if not is_inside_tree():
		return
	for item in get_placed_furniture():
		for old in item.get_children():
			if old is StreetObstacle and String(old.name).begins_with("OutdoorObstacle"):
				item.remove_child(old)
				old.queue_free()
		# nur was auf dem Gehweg steht (nicht auf Möbeln und nicht auf den Stufen der Treppe)
		if item.support_uid > 0 or item.data == null or item.global_position.y > floor_height + 0.05:
			continue
		var size := item.data.get_footprint_size()
		var long_side := maxf(size.x, size.y)
		var short_side := maxf(minf(size.x, size.y), 0.2)
		var count := maxi(1, ceili(long_side / short_side))
		var along := Vector3.RIGHT if size.x >= size.y else Vector3.BACK
		for k in count:
			var obstacle := StreetObstacle.new()
			obstacle.name = "OutdoorObstacle%d" % k
			obstacle.radius = short_side * 0.6 + 0.05
			var t := 0.0 if count == 1 else (float(k) / (count - 1) - 0.5) * (long_side - short_side)
			obstacle.position = along * t
			item.add_child(obstacle)
	var life := get_tree().get_first_node_in_group(StreetLife.GROUP)
	if life and life.has_method("refresh_static_obstacles"):
		life.refresh_static_obstacles()
		life.refresh_seats()


## Passt Wände, Decke und Deckenbelag an die Raumhöhe an.
## (Die Wandabschnitte zum Streichen lesen die Höhe selbst, siehe PaintableWall.)
func _apply_room_height(height: float) -> void:
	# Die Außenwände reichen bis zur Oberkante der Deckenplatte: So deckt die Hauswand außen
	# auch die Kante der Decke ab und läuft glatt bis zum Obergeschoss durch.
	var wall_height := height + ($Structure/Ceiling/Slab as CSGBox3D).size.y
	for wall: CSGBox3D in [$Structure/WallRight, $Structure/WallBack]:
		wall.size.y = wall_height
		wall.position.y = wall_height / 2.0
	# Die Wände an der Schräge sind hochgezogene Grundrisse (Gehrung an den Ecken): Ihre
	# Höhe ist die Tiefe des Hochziehens, der Fuß liegt schon auf dem Boden.
	for wall: CSGPolygon3D in [$Structure/WallFront/Wall, $Structure/WallLeft/Wall,
			$Structure/WallDiagonal/Wall]:
		wall.depth = wall_height
	# Die Decke ist ein CSG-Container (abgeschrägte Ecke): sein Ursprung liegt an der Unterkante.
	($Structure/Ceiling as Node3D).position.y = height
	($CeilingCovering as Node3D).position.y = height
	_build_trim(height)


## Stuckleiste rund um die Decke (seit Etappe 6j, RoomTrim): folgt dem Grundriss mit der abgeschrägten Ecke.
func _build_trim(height: float) -> void:
	var old := $Structure.get_node_or_null("Cornice")
	if old:
		$Structure.remove_child(old)
		old.queue_free()
	var area := build_area
	var cut := GameConfig.corner_cut
	var outline := PackedVector2Array([
		Vector2(area.position.x, area.position.y + cut), Vector2(area.position.x + cut, area.position.y),
		Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)])
	$Structure.add_child(RoomTrim.build_cornice(outline, height))


# --- Möbel ---

## Alle Möbel, die gerade im Raum stehen.
func get_placed_furniture() -> Array[PlacedFurniture]:
	var result: Array[PlacedFurniture] = []
	for child in furniture_root.get_children():
		if child is PlacedFurniture:
			result.append(child)
	return result


## Wie viele Möbel mit dieser id stehen gerade im Raum? variant = null: alle Farben zusammen,
## sonst nur diese Farbe.
func count_placed(id: String, variant: Variant = null) -> int:
	var count := 0
	for item in get_placed_furniture():
		if item.data and item.data.get_id() == id and (variant == null or item.variant == item.data.resolve_variant(variant)):
			count += 1
	return count


## Stellt ein neues Möbelstück in den Raum (Transform = Position und Drehung in der Welt),
## in der Farbvariante variant (leer = Standardfarbe).
func add_furniture(data: FurnitureData, world_transform: Transform3D, support: PlacedFurniture,
		variant: String = "") -> PlacedFurniture:
	var item := PlacedFurniture.new()
	item.data = data
	item.variant = data.resolve_variant(variant)
	item.name = data.get_id().to_pascal_case()
	furniture_root.add_child(item, true)
	item.global_transform = world_transform
	item.support_uid = support.uid if support else 0
	_assign_uid(item)
	layout_changed.emit()
	return item


## Verschiebt ein Möbelstück. Was darauf steht (z. B. eine Vase auf dem Tisch) und Bücher,
## die darauf liegen, wandern mit.
func move_furniture(item: PlacedFurniture, world_transform: Transform3D, support: PlacedFurniture) -> void:
	var old_inverse := item.global_transform.affine_inverse()
	var dependents := get_dependents(item)
	for dependent in dependents:
		var relative := old_inverse * dependent.global_transform
		dependent.global_transform = world_transform * relative
	loose_books.move_with(get_uids(item, dependents), world_transform * old_inverse)
	item.global_transform = world_transform
	item.support_uid = support.uid if support else 0
	layout_changed.emit()


## Entfernt ein Möbelstück samt allem, was darauf steht.
## Inhalte (z. B. die Bücher eines Regals) und Bücher, die darauf liegen, gehen dabei ins Lager.
func remove_furniture(item: PlacedFurniture) -> void:
	var dependents := get_dependents(item)
	var books := loose_books.release_on(get_uids(item, dependents))
	BookStock.store_books(books)
	var shown := {}
	for book in books:
		var genre := book.get_genre()
		if genre and not shown.has(genre):
			shown[genre] = true
			StorageIndicator.add_item(self, genre)
	for dependent in dependents:
		dependent.release_contents()
		_free_furniture(dependent)
	item.release_contents()
	_free_furniture(item)
	layout_changed.emit()


## Die Nummern eines Möbelstücks und aller Dinge darauf (für die ausgelegten Bücher).
func get_uids(item: PlacedFurniture, dependents: Array[PlacedFurniture]) -> Array[int]:
	var uids: Array[int] = [item.uid]
	for dependent in dependents:
		uids.append(dependent.uid)
	return uids


## Alles, was (auch indirekt) auf diesem Möbelstück steht.
func get_dependents(item: PlacedFurniture) -> Array[PlacedFurniture]:
	var result: Array[PlacedFurniture] = []
	var all_items := get_placed_furniture()
	var to_check: Array[PlacedFurniture] = [item]
	while not to_check.is_empty():
		var current: PlacedFurniture = to_check.pop_back()
		for other in all_items:
			if other != item and other.support_uid == current.uid and not result.has(other):
				result.append(other)
				to_check.append(other)
	return result


## Unverzichtbares (FurnitureData.is_essential, z. B. das Tablet mit dem Shop) darf nie
## verloren gehen. Fehlt es im Raum und im Inventar (etwa bei einem Spielstand von vor dem
## Shop), wird es wieder an seinen Platz gestellt – oder ins Inventar gelegt, falls das
## Möbelstück fehlt, auf dem es stand. Wird nach dem Laden des Spielstands aufgerufen.
func ensure_essentials() -> void:
	for data in Catalog.get_all_furniture():
		var id := data.get_id()
		if not data.is_essential or count_placed(id) > 0 or Inventory.get_total_count(id) > 0:
			continue
		var spot: Dictionary = _essential_spots.get(id, {})
		var support := _find_placed(str(spot.get("support_id", "")))
		if spot.is_empty() or (not str(spot.support_id).is_empty() and support == null):
			Inventory.add_furniture(id)
			continue
		var world: Transform3D = spot.transform
		if support:
			world = support.global_transform * world
		add_furniture(data, world, support)


## Seit dem Nachtest von Etappe 8 steht das Tablet weiter rechts auf der Theke (Platz für die Bedien-Ansicht, Kartenleser daneben):
## Steht es in einem älteren Spielstand noch genau am alten Standardplatz, rückt es an den neuen (sonst hat man es selbst gestellt).
const OLD_TABLET_SPOT := Vector3(-0.5, 0.85, -0.07)
## Platz und Blickrichtung des Tablets im Raum der Theke, bevor es zur Bedien-Ansicht hin gedreht und etwas nach links gerückt
## wurde (nach Etappe 8b: gerade nach hinten)
const PREV_TABLET_SPOT := Vector3(-0.62, 0.85, -0.08)
const PREV_TABLET_FACING := Vector3(0.0, 0.0, -1.0)

func _migrate_tablet_spot() -> void:
	var spot := essential_spot("tablet")
	if spot.is_empty() or str(spot.support_id).is_empty():
		return
	for item in get_placed_furniture():
		if item.data == null or item.data.get_id() != "tablet" or item.support_uid <= 0:
			continue
		for support in get_placed_furniture():
			if support.uid != item.support_uid or support.data == null or support.data.get_id() != str(spot.support_id):
				continue
			var relative := support.global_transform.affine_inverse() * item.global_transform
			var prev_spot := relative.origin.distance_to(PREV_TABLET_SPOT) < 0.03 \
				and relative.basis.z.normalized().distance_to(PREV_TABLET_FACING) < 0.05
			# alter Platz (vor dem Nachtest von Etappe 8) oder der Platz danach (gerade, noch nicht zur Bedien-Ansicht gedreht)
			if relative.origin.distance_to(OLD_TABLET_SPOT) < 0.03 or prev_spot:
				move_furniture(item, support.global_transform * (spot.transform as Transform3D), support)


## Theke 50 cm weiter vorn (seit dem Nachtest der Überarbeitung: dahinter war kaum Platz). Ältere Spielstände: steht sie noch
## genau am alten Platz und ist vorn frei, rückt sie samt allem, was darauf steht oder liegt, an den neuen.
const OLD_COUNTER_SPOT := Vector3(1.7, 0.0, 2.7)


func _migrate_counter_spot() -> void:
	var spot := essential_spot("counter_register")
	var counter := _find_placed("counter_register")
	if spot.is_empty() or counter == null:
		return
	var target: Transform3D = spot.transform
	if counter.global_position.distance_to(to_global(OLD_COUNTER_SPOT)) > 0.03 \
			or counter.global_basis.z.distance_to(target.basis.z) > 0.05:
		return
	# Ist am neuen Platz etwas anderes im Weg (z. B. ein Regal)? Dann bleibt sie, wo sie ist.
	var shape := BoxShape3D.new()
	var size := counter.data.get_footprint_size()
	shape.size = Vector3(size.x - 0.06, 0.8, size.y - 0.06)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(target.basis.orthonormalized(), target.origin + Vector3.UP * 0.45)
	query.collision_mask = FurnitureUtils.FURNITURE_LAYER_BIT
	var skip := [counter] + get_dependents(counter)
	for hit in get_world_3d().direct_space_state.intersect_shape(query, 8):
		var item := FurnitureUtils.find_placed_furniture(hit.collider as Node)
		if item and not skip.has(item):
			return
	move_furniture(counter, target, null)


## Platz eines unverzichtbaren Möbelstücks aus der Szene ({support_id, transform}; leer = keiner).
func essential_spot(id: String) -> Dictionary:
	return _essential_spots.get(id, {})


func _remember_essential_spots() -> void:
	for item in get_placed_furniture():
		if item.data == null or not item.data.is_essential:
			continue
		var support: PlacedFurniture = null
		for other in get_placed_furniture():
			if other.uid == item.support_uid and item.support_uid > 0:
				support = other
		if support:
			_essential_spots[item.data.get_id()] = {"support_id": support.data.get_id(),
				"transform": support.global_transform.affine_inverse() * item.global_transform}
		else:
			_essential_spots[item.data.get_id()] = {"support_id": "", "transform": item.global_transform}


## Das erste Möbelstück mit dieser id im Raum (oder null).
func _find_placed(id: String) -> PlacedFurniture:
	for item in get_placed_furniture():
		if item.data and item.data.get_id() == id:
			return item
	return null


## Alle Lichtquellen im Raum, die der Lichtschalter schaltet: elektrische Lampen –
## und Kerzen/Laternen nur, wenn GameConfig.light_switch_includes_flames an ist.
func get_switchable_lights() -> Array[LightSource]:
	var lights: Array[LightSource] = []
	for item in get_placed_furniture():
		var source := item.get_model() as LightSource
		if source and (source.is_electric() or GameConfig.light_switch_includes_flames):
			lights.append(source)
	return lights


## Liegt dieser Punkt (in Weltkoordinaten) innerhalb der Raumfläche? Die abgeschrägte vordere
## linke Ecke (schräge Eingangswand) zählt nicht dazu – dort lässt sich nichts aufstellen.
## Weitere Wände zum Aufhängen (z. B. die des Hinterzimmers).
func add_hang_walls(walls: Array[Node]) -> void:
	_hang_walls.append_array(walls)


## Fläche, auf der Besucher im Laden gehen (Raster der Wege): der Laden und der Glasanbau (ohne Hinterzimmer).
func visitor_area() -> Rect2:
	return build_area.merge(conservatory.bounds()) if _conservatory_open() else build_area


## Dürfen Besucher hier gehen? Fläche zum Einrichten (ohne Hinterzimmer – das prüft LibraryVisits) oder ein Durchgang.
func is_walkable(world_position: Vector3) -> bool:
	if is_inside_build_area(world_position):
		return true
	if _conservatory_open():
		var local := to_local(world_position)
		return conservatory.passage_rect().has_point(Vector2(local.x, local.z))
	return false


## Höhe des Bodens an dieser Stelle über floor_height (der Glasanbau liegt tiefer als der Laden, dazwischen Stufen); sonst 0.
func floor_offset(world_position: Vector3) -> float:
	return conservatory.floor_offset(to_local(world_position)) if conservatory else 0.0


func is_inside_build_area(world_position: Vector3) -> bool:
	var local := to_local(world_position)
	if _conservatory_open() and conservatory.has_build_point(Vector2(local.x, local.z)):
		return true
	if outdoor and not is_outdoor_place_open(world_position):
		return false
	for extra in extra_build_areas:
		if extra.has_point(Vector2(local.x, local.z)):
			return true
	if in_build_frame(world_position):
		return true
	if garden and garden.has_build_point(world_position):
		return true
	if not build_area.has_point(Vector2(local.x, local.z)):
		return false
	# Abgeschnittene Ecke: der Dreiecks-Bereich an der Ecke mit den kleinsten x/z bleibt frei.
	var along_x := local.x - build_area.position.x
	var along_z := local.z - build_area.position.y
	return along_x + along_z >= _corner_cut


## Ist der Glasanbau da und schon hergerichtet (Story, Expansions)?
func _conservatory_open() -> bool:
	return conservatory != null and Expansions.is_done("conservatory")


## Draußen: Gehört diese Stelle schon zur Bücherei (Story, Expansions)? Garten, Veranda des Häuschens, Platz vor der Tür.
func is_outdoor_place_open(world_position: Vector3) -> bool:
	if in_build_frame(world_position):
		return Expansions.is_done("cottage")
	if garden and garden.on_lawn(world_position):
		return Expansions.is_done("garden")
	return Expansions.is_done("terrace")


## Liegt der Punkt auf einer der gedrehten Flächen (extra_build_frames, z. B. der Veranda des Holzhäuschens)?
func in_build_frame(world_position: Vector3) -> bool:
	var local := to_local(world_position)
	for frame in extra_build_frames:
		var in_frame := (frame.xform as Transform3D).affine_inverse() * local
		if (frame.rect as Rect2).has_point(Vector2(in_frame.x, in_frame.z)) and absf(in_frame.y) < 0.6:
			return true
	return false


## Warum hier nichts stehen darf (der Punkt liegt außerhalb der Fläche): im Garten ein genauer Grund (Weg, Bach, Beet …).
func build_refusal(world_position: Vector3) -> String:
	if outdoor and not is_outdoor_place_open(world_position):
		return "Dieser Platz gehört noch nicht zur Bücherei."
	var reason := garden.refusal(world_position) if garden else ""
	if not reason.is_empty():
		return reason
	if outdoor:
		return "Draußen nur vor der Bücherei und im Garten." if garden else "Draußen nur direkt am Haus der Bücherei."
	return "Das muss im Raum stehen."


## Rasen des Gartens als Rechtecke (x/z dieses Raums) – fürs Raster im Gestaltungsmodus; leer ohne Garten.
func garden_grid_rects() -> Array[Rect2]:
	var result: Array[Rect2] = []
	if garden == null:
		return result
	for rect in garden.grid_rects():
		var a := to_local(garden.to_global(Vector3(rect.position.x, 0.0, rect.position.y)))
		result.append(Rect2(Vector2(a.x, a.z), rect.size))
	return result


## Nimmt dieser Raum eine feste Ablagefläche außerhalb seiner Fläche an (draußen: die Seiten der Treppe)?
func accepts_surface(surface: Object) -> bool:
	return outdoor and surface is Node and (surface as Node).is_in_group(OUTDOOR_SURFACE_GROUP) and Expansions.is_done("terrace")


## Ist der getroffene Kollisionskörper eine Wand, die Tür oder die Decke dieses Raums?
func get_hang_kind(collider: Object) -> HangKind:
	if _hang_walls.has(collider):
		return HangKind.WALL
	if _hang_doors.has(collider):
		return HangKind.DOOR
	if _hang_ceilings.has(collider):
		return HangKind.CEILING
	return HangKind.NONE


## Anteil jedes Stils im Raum (siehe StyleTags.calculate_shares).
## Stilneutrale Dinge (ohne Stil-Merkmal) zählen nicht mit.
func get_style_shares() -> Dictionary:
	var style_lists: Array = []
	for item in get_placed_furniture():
		if item.data:
			style_lists.append(item.data.style_ids)
	# Wandfarben, Böden und Decken: jede verwendete Oberfläche mit Stil zählt einmal
	for id in _get_used_surface_ids():
		var surface := Catalog.get_surface(id)
		if surface:
			style_lists.append(surface.style_ids)
	return StyleTags.calculate_shares(style_lists)


## Alle Oberflächen (ids), die gerade irgendwo im Raum zu sehen sind.
func _get_used_surface_ids() -> Array[String]:
	var ids: Array[String] = []
	var all_ids: Array[String] = []
	for wall in _walls:
		all_ids.append_array(wall.segment_ids)
	for grid: PaintableGrid in _grids.values():
		all_ids.append_array(grid.cell_ids)
	for id in all_ids:
		if not id.is_empty() and not ids.has(id):
			ids.append(id)
	return ids


# --- Wände und Boden ---

## Welcher Wandabschnitt liegt an diesem Punkt? Ergebnis: { "wall": PaintableWall,
## "index": Nummer } – oder leer, wenn der Punkt auf keiner streichbaren Wand liegt.
func find_wall_segment(world_point: Vector3) -> Dictionary:
	for wall in _walls:
		var index := wall.get_segment_at(world_point)
		if index >= 0:
			return {"wall": wall, "index": index}
	return {}


## Welcher Boden- bzw. Deckenabschnitt liegt an diesem Punkt? (-1 = keiner)
func find_grid_cell(kind: SurfaceData.Kind, world_point: Vector3) -> int:
	if not _grids.has(kind):
		return -1
	return (_grids[kind] as PaintableGrid).get_cell_at(world_point)


## Welcher Belag liegt in diesem Boden- bzw. Deckenabschnitt? ("" = keiner)
func grid_cell_surface(kind: SurfaceData.Kind, index: int) -> String:
	if not _grids.has(kind):
		return ""
	var grid := _grids[kind] as PaintableGrid
	return grid.cell_ids[index] if index >= 0 and index < grid.cell_ids.size() else ""


## Streicht einen Wandabschnitt.
func paint_wall_segment(wall: PaintableWall, index: int, surface: SurfaceData) -> void:
	wall.paint_segment(index, surface)
	_update_reveals()
	layout_changed.emit()


## Streicht eine ganze Wand.
func paint_wall(wall: PaintableWall, surface: SurfaceData) -> void:
	for index in wall.get_segment_count():
		wall.paint_segment(index, surface)
	_update_reveals()
	layout_changed.emit()


## Gestaltet einen Boden- bzw. Deckenabschnitt (je nach Art der Oberfläche).
func paint_grid_cell(index: int, surface: SurfaceData) -> void:
	if not _grids.has(surface.kind):
		return  # kein solcher Belag in diesem Raum (das Häuschen hat keine flache Decke)
	(_grids[surface.kind] as PaintableGrid).paint_cells([index], surface)
	layout_changed.emit()


## Füllwerkzeug für Boden und Decke: füllt alle zusammenhängenden Abschnitte mit
## demselben Belag wie der angeklickte (siehe PaintableGrid.get_connected_cells).
func fill_grid(start_index: int, surface: SurfaceData) -> void:
	if not _grids.has(surface.kind):
		return  # kein solcher Belag in diesem Raum (das Häuschen hat keine flache Decke)
	var grid := _grids[surface.kind] as PaintableGrid
	grid.paint_cells(grid.get_connected_cells(start_index), surface)
	layout_changed.emit()


## Gestaltet den ganzen Boden bzw. die ganze Decke.
func paint_grid(surface: SurfaceData) -> void:
	if not _grids.has(surface.kind):
		return  # kein solcher Belag in diesem Raum (das Häuschen hat keine flache Decke)
	(_grids[surface.kind] as PaintableGrid).paint_all(surface)
	layout_changed.emit()


## Streicht alle Wände bzw. gestaltet den ganzen Boden / die ganze Decke.
func _paint_everything(id: String) -> void:
	var surface := Catalog.get_surface(id)
	if surface == null:
		if not id.is_empty():
			push_warning("Raum: Oberfläche '%s' nicht im Katalog gefunden." % id)
		return
	if surface.kind == SurfaceData.Kind.WALL:
		for wall in _walls:
			for index in wall.get_segment_count():
				wall.paint_segment(index, surface)
		_update_reveals()
	elif _grids.has(surface.kind):
		(_grids[surface.kind] as PaintableGrid).paint_all(surface)


## Fenster- und Türlaibung in der Farbe des Abschnitts streichen, in dem sie liegen.
func _update_reveals() -> void:
	for combiner_path: String in REVEAL_WALLS:
		var combiner := get_node_or_null(combiner_path)
		var wall := get_node_or_null(String(REVEAL_WALLS[combiner_path])) as PaintableWall
		if combiner == null or wall == null or wall.segment_ids.is_empty():
			continue
		for child in combiner.get_children():
			var reveal := child as CSGPrimitive3D
			if reveal == null or reveal.operation != CSGShape3D.OPERATION_SUBTRACTION:
				continue
			var x := wall.to_local(reveal.global_position).x
			var surface := Catalog.get_surface(wall.segment_ids[wall.get_segment_index_at_x(x)])
			if surface:
				reveal.material = surface.material


# --- Speichern und Laden ---

func get_save_data() -> Dictionary:
	var furniture := []
	for item in get_placed_furniture():
		if item.data == null:
			continue
		var entry := {
			"uid": item.uid,
			"id": item.data.get_id(),
			"variant": item.variant,
			"position": [item.position.x, item.position.y, item.position.z],
			"rotation_y": item.rotation.y,
			"support_uid": item.support_uid,
		}
		# Was darin ist (z. B. Genre und Bücher eines Regals)
		var contents := item.get_contents_data()
		if not contents.is_empty():
			entry["contents"] = contents
		furniture.append(entry)
	if outdoor:
		return {"furniture": furniture, "loose_books": loose_books.get_save_data()}
	var walls := {}
	for wall in _walls:
		walls[wall.name] = wall.segment_ids.duplicate()
	var result := {"walls": walls, "furniture": furniture, "loose_books": loose_books.get_save_data()}
	if get_node_or_null("BackRoom"):
		result["workshop"] = true   # Herrn Quasts Werkstatt ist da (BackRoom.add_workshop nur bei älteren Spielständen)
	# Boden und Decke, soweit vorhanden (das Holzhäuschen hat keine flache Decke, nur das schräge Dach)
	if _grids.has(SurfaceData.Kind.FLOOR):
		result["floor"] = _grid_save_data(_grids[SurfaceData.Kind.FLOOR])
	if _grids.has(SurfaceData.Kind.CEILING):
		result["ceiling"] = _grid_save_data(_grids[SurfaceData.Kind.CEILING])
	return result


func load_save_data(save_data: Dictionary) -> void:
	# Möbel aus der Szene entfernen und durch die gespeicherten ersetzen
	for item in get_placed_furniture():
		_free_furniture(item)
	_next_uid = 1

	var entries = save_data.get("furniture", [])
	if entries is Array:
		for entry in entries:
			if entry is Dictionary:
				_load_furniture_entry(entry)

	# Ausgelegte Bücher (ältere Spielstände haben keine)
	loose_books.load_save_data(save_data.get("loose_books", []))
	if outdoor:
		_settle_on_supports()
		if garden:
			garden.clear_buildings()   # was jetzt im größeren Glasanbau oder vor seiner Tür stünde, kommt ins Lager
		layout_changed.emit()
		return
	_load_walls(save_data)
	if _grids.has(SurfaceData.Kind.FLOOR):
		_load_grid(save_data.get("floor"), _grids[SurfaceData.Kind.FLOOR], default_floor_id)
	if _grids.has(SurfaceData.Kind.CEILING):
		_load_grid(save_data.get("ceiling"), _grids[SurfaceData.Kind.CEILING], default_ceiling_id)
	# Was im Raum zu sehen ist, gehört mir (wichtig für Spielstände von vor dem Inventar)
	for id in _get_used_surface_ids():
		Inventory.add_surface(id)
	_settle_on_supports()
	_migrate_tablet_spot()
	_migrate_counter_spot()
	var back := get_node_or_null("BackRoom") as BackRoom
	if back:
		back.migrate_old_area()
		if not save_data.get("workshop", false):
			back.add_workshop()
		back.clear_doorway()
	if conservatory:
		conservatory.clear_doorways()
	layout_changed.emit()


## Nach dem Laden: Was auf einem Möbelstück steht oder liegt, rutscht auf dessen Ablagefläche nach, falls sie sich verschoben
## hat (seit Testrunde 7b sind die Sitzmöbel niedriger – Kissen, Decken und Bücher darauf schwebten sonst in der Luft). Erst
## die Träger, dann was darauf steht; was auf dem Verschobenen steht, wandert mit.
func _settle_on_supports() -> void:
	var by_uid := {}
	for item in get_placed_furniture():
		by_uid[item.uid] = item
	var done := {}
	for item in get_placed_furniture():
		_settle_item(item, by_uid, done)
	for item in get_placed_furniture():
		var support := item
		loose_books.settle_on(item.uid, func(at: Vector3, bottom: float) -> float:
			return _surface_top_near(support, at, bottom))


func _settle_item(item: PlacedFurniture, by_uid: Dictionary, done: Dictionary) -> void:
	if done.has(item.uid):
		return
	done[item.uid] = true
	var support: PlacedFurniture = by_uid.get(item.support_uid)
	if support == null or support == item or item.data == null or item.data.is_hanging():
		return
	_settle_item(support, by_uid, done)
	var top := _surface_top_near(support, item.global_position, item.global_position.y)
	if is_nan(top) or absf(top - item.global_position.y) < SETTLE_MIN:
		return
	var shift := Transform3D(Basis(), Vector3(0, top - item.global_position.y, 0))
	var dependents := get_dependents(item)
	for dependent in dependents:
		dependent.global_transform = shift * dependent.global_transform
	loose_books.move_with(get_uids(item, dependents), shift)
	item.global_transform = shift * item.global_transform


## Oberkante der Ablagefläche eines Möbelstücks unter dem Punkt at, die near_y am nächsten liegt (höchstens SETTLE_RANGE
## entfernt), sonst NAN.
func _surface_top_near(support: PlacedFurniture, at: Vector3, near_y: float) -> float:
	var best := NAN
	for node in support.find_children("*", "PlacementSurface", true, false):
		var surface := node as PlacementSurface
		var top := surface.get_surface_height()
		if absf(top - near_y) > SETTLE_RANGE or (not is_nan(best) and absf(top - near_y) >= absf(best - near_y)):
			continue
		for child in surface.get_children():
			var shape_node := child as CollisionShape3D
			if shape_node == null or not shape_node.shape is BoxShape3D:
				continue
			var local := shape_node.global_transform.affine_inverse() * at
			var half := (shape_node.shape as BoxShape3D).size / 2.0
			if absf(local.x) <= half.x + 0.03 and absf(local.z) <= half.z + 0.03:
				best = top
				break
	return best


func _load_walls(save_data: Dictionary) -> void:
	_paint_everything(default_wall_id)
	var walls = save_data.get("walls")
	if walls is Dictionary:
		for wall in _walls:
			var ids = walls.get(wall.name)
			if ids is Array:
				for index in mini(ids.size(), wall.get_segment_count()):
					var surface := Catalog.get_surface(str(ids[index]))
					if surface:
						wall.paint_segment(index, surface)
	elif save_data.get("wall") is String:
		_paint_everything(save_data["wall"])  # Spielstand aus Etappe 2
	_update_reveals()


func _grid_save_data(grid: PaintableGrid) -> Dictionary:
	return {"columns": grid.columns, "rows": grid.rows, "cells": _compress(grid.cell_ids)}


func _load_grid(grid_data, grid: PaintableGrid, default_id: String) -> void:
	_paint_everything(default_id)
	if grid_data is Dictionary:
		var cells := _decompress(grid_data.get("cells", []))
		var old_columns := int(grid_data.get("columns", 0))
		var old_rows := int(grid_data.get("rows", 0))
		if old_columns > 0 and cells.size() == old_columns * old_rows:
			# Klappt auch, wenn sich die Abschnittsgröße seit dem Speichern geändert hat
			grid.load_resized(cells, old_columns, old_rows)
	elif grid_data is String:
		_paint_everything(grid_data)  # Spielstand aus Etappe 2


## Fasst gleiche Felder hintereinander zusammen: ["a","a","b"] -> [["a", 2], ["b", 1]].
## So bleibt die Speicherdatei klein.
func _compress(ids: Array[String]) -> Array:
	var result := []
	for id in ids:
		if not result.is_empty() and result.back()[0] == id:
			result.back()[1] += 1
		else:
			result.append([id, 1])
	return result


func _decompress(runs: Array) -> Array[String]:
	var result: Array[String] = []
	for run in runs:
		if run is Array and run.size() == 2:
			for i in int(run[1]):
				result.append(str(run[0]))
	return result


func _load_furniture_entry(entry: Dictionary) -> void:
	var id := str(entry.get("id", ""))
	var data := Catalog.get_furniture(id)
	if data == null and id == ReturnBox.LEGACY_FURNITURE_ID:
		_migrate_legacy_return_box(entry)
		return
	if data == null:
		push_warning("Spielstand: Möbel '%s' gibt es nicht mehr – wird übersprungen." % id)
		return
	var item := PlacedFurniture.new()
	item.data = data
	# Farbe (ältere Spielstände haben keine: dann die Standardfarbe)
	item.variant = data.resolve_variant(str(entry.get("variant", "")))
	item.name = id.to_pascal_case()
	var position_values = entry.get("position", [0, 0, 0])
	if position_values is Array and position_values.size() == 3:
		item.position = Vector3(position_values[0], position_values[1], position_values[2])
	item.rotation.y = float(entry.get("rotation_y", 0.0))
	# Dinge an der Decke wandern mit, falls sich die Raumhöhe geändert hat
	if data.placement == FurnitureData.PLACE_CEILING:
		item.position.y = GameConfig.room_height - 0.002
	item.uid = int(entry.get("uid", 0))
	item.support_uid = int(entry.get("support_uid", 0))
	furniture_root.add_child(item, true)
	_assign_uid(item)
	if entry.get("contents") is Dictionary:
		item.load_contents_data(entry["contents"])


## Alter Spielstand (vor Etappe 3l): Ein aufgestellter Rückgabekasten wird nicht mehr
## aufgebaut – seine Bücher wandern in den festen Kasten in der Wand (was nicht passt, ins Lager).
func _migrate_legacy_return_box(entry: Dictionary) -> void:
	var contents = entry.get("contents")
	var old_books := Book.list_from_save_data(contents.get("books") if contents is Dictionary else null)
	var box := ReturnBox.find(get_tree())
	if box:
		box.receive_legacy_books(old_books)
	else:
		BookStock.store_books(old_books)


func _assign_uid(item: PlacedFurniture) -> void:
	if item.uid <= 0:
		item.uid = _next_uid
	_next_uid = maxi(_next_uid, item.uid + 1)


func _free_furniture(item: PlacedFurniture) -> void:
	furniture_root.remove_child(item)
	item.queue_free()


## Schnitt für die Innenraum-Kästen der Jahreszeiten (season.gdshaderinc): Kante von a nach b (Welt), outside liegt draußen.
## Liefert (Richtung nach außen x, z, Abstand der Kante) – drinnen ist, wo dot(xz, Richtung) <= Abstand.
static func cut_plane(a: Vector3, b: Vector3, outside: Vector3) -> Vector3:
	var edge := Vector2(b.x - a.x, b.z - a.z)
	var normal := Vector2(-edge.y, edge.x).normalized()
	if normal.dot(Vector2(outside.x - a.x, outside.z - a.z)) < 0.0:
		normal = -normal
	return Vector3(normal.x, normal.y, normal.dot(Vector2(a.x, a.z)))
