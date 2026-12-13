class_name Door
extends Node3D
## Eine Tür, die sich mit E öffnen und schließen lässt.
##
## Aufbau der Szene: Der Knoten "Hinge" (Scharnier) liegt an der Drehachse der Tür.
## Alles, was mitschwingen soll (Türblatt, Klinken, Interactable), hängt darunter.
## Die Tür öffnet sich nach innen (in den Raum). Winkel und Dauer: GameConfig.
##
## Dinge, die an der Tür hängen (z. B. ein Türkranz), schwingen mit. Dafür wird nur ihr
## Modell bewegt – ihre gespeicherte Position bleibt die bei geschlossener Tür.
## Eine offene Tür bleibt auch im Gestaltungsmodus offen (man kommt weiter durch); solange sie
## offen ist, hängt man dort nichts auf und nimmt nichts ab (siehe is_swinging).

## Tiere (seit Etappe 6h): Knoten dieser Gruppe halten sich nie im Schwenkbereich auf – und solange doch einer
## darin ist (z. B. eine Katze geht gerade durch die Tür), schließt die Tür erst, wenn er draußen ist.
const KEEPOUT_GROUP := "door_keepout"
## Schwenkbereich: Radius um das Scharnier (Breite des Türblatts + etwas Luft)
const SWING_RADIUS := 1.12

## Teile des einfachen Türblatts der Szene (weichen einem Türblatt-Modell, set_leaf).
const BUILTIN_LEAF_PARTS: Array[String] = ["DoorLeaf", "LeafGlass", "LeafMuntinV", "LeafMuntinH", "Knob", "KnobOutside"]

## Öffnungsrichtung: 1 = Klinkenseite schwingt nach +Z (in den Raum), -1 = nach -Z.
@export var open_direction: float = 1.0
## Ladenglocke über der Tür (Bücherei); das Holzhäuschen im Garten hat keine.
@export var bell: bool = true

@onready var _hinge: Node3D = $Hinge
@onready var _leaf: Node3D = $Hinge/DoorLeaf
@onready var _interactable: Interactable = $Hinge/Interactable

var is_open: bool = false

var _closed_hinge: Transform3D
var _tween: Tween
## Schließen gewünscht, aber jemand ist im Schwenkbereich: sobald er draußen ist
var _close_pending := false
var _hung_items: Array[PlacedFurniture] = []


func _ready() -> void:
	add_to_group("doors")
	_closed_hinge = _hinge.transform
	_interactable.interacted.connect(_on_interacted)
	_update_prompt()


func _on_interacted(_interactor: Node) -> void:
	if not locked:
		set_open(not is_open)


## Zugenagelt (Story: das Holzhäuschen, bevor es hergerichtet ist) – E tut nichts und steht auch nicht da.
var locked := false


func set_locked(on: bool) -> void:
	locked = on
	_interactable.is_enabled = not on
	_update_prompt()


## Liegt ein Punkt (Welt) im Schwenkbereich der Tür (Viertelkreis um das Scharnier auf der Seite, zu der sie
## aufgeht)?
func in_swing(point: Vector3) -> bool:
	# in Koordinaten des geschlossenen Scharniers (z = Richtung, in die die Tür aufgeht)
	var local := (global_transform * _closed_hinge).affine_inverse() * point
	if absf(local.y) > 2.4:
		return false
	if Vector2(local.x, local.z).length() > SWING_RADIUS:
		return false
	return local.z * open_direction > -0.05


## Ist gerade ein Tier im Schwenkbereich?
func swing_blocked() -> bool:
	for node in get_tree().get_nodes_in_group(KEEPOUT_GROUP):
		var n := node as Node3D
		if n and n.is_visible_in_tree() and in_swing(n.global_position):
			return true
	return false


func _process(_delta: float) -> void:
	if _close_pending and not swing_blocked():
		_close_pending = false
		set_open(false)


## Öffnet oder schließt die Tür (sanft). Schließen wartet, solange ein Tier im Schwenkbereich ist.
func set_open(open: bool) -> void:
	if not open and is_open and swing_blocked():
		_close_pending = true
		return
	_close_pending = false
	if open == is_open:
		return
	is_open = open
	if open:
		_hung_items = _find_hung_items()
	if _tween:
		_tween.kill()
	var target := deg_to_rad(GameConfig.door_open_angle * open_direction) if open else 0.0
	# Geräusche (Audio-System; fehlt die Datei, bleibt es still): Tür auf/zu, dazu die Ladenglocke über der
	# Tür – wie in echt bimmelt sie bei jeder Bewegung, beim Schließen etwas leiser
	Audio.play_at("doors/door_open" if open else "doors/door_close", _hinge.global_position, -2.0, Audio.vary(0.05))
	if bell:
		Audio.play_at("doors/shop_bell", _hinge.global_position + Vector3.UP * 1.9, -3.0 if open else -7.0, Audio.vary(0.04))
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_method(_set_angle, _hinge.rotation.y, target, GameConfig.door_open_time)
	_update_prompt()


## Schließt die Tür sofort (z. B. beim Öffnen des Gestaltungsmodus).
func close_instantly() -> void:
	if _tween:
		_tween.kill()
	is_open = false
	_set_angle(0.0)
	_update_prompt()


func _set_angle(angle: float) -> void:
	_hinge.transform = _closed_hinge.rotated_local(Vector3.UP, angle)
	# Was an der Tür hängt, schwingt mit
	var swing := global_transform * _hinge.transform * (global_transform * _closed_hinge).affine_inverse()
	for item in _hung_items:
		var model := item.get_model() if is_instance_valid(item) else null
		if model:
			model.transform = item.global_transform.affine_inverse() * swing * item.global_transform
	if is_zero_approx(angle):
		for item in _hung_items:
			if is_instance_valid(item) and item.get_model():
				item.get_model().transform = Transform3D.IDENTITY
		_hung_items.clear()


## Hängt dieses Möbelstück gerade an der offenen Tür (schwingt mit)? Auch, solange die Tür
## noch zugeht – erst wenn sie ganz zu ist, hängt es wieder still.
func is_swinging(item: PlacedFurniture) -> bool:
	return _hung_items.has(item)


## Ist die Tür offen oder noch in Bewegung (nicht ganz zu)?
func is_ajar() -> bool:
	return is_open or not is_zero_approx(_hinge.rotation.y)


## Wie weit ist die Tür offen (0 = zu, 1 = ganz offen)?
func open_amount() -> float:
	return clampf(absf(_hinge.rotation.y) / deg_to_rad(maxf(GameConfig.door_open_angle, 1.0)), 0.0, 1.0)


## Scharnier (für Dinge, die mit dem Türblatt schwingen, z. B. das Schild „Geöffnet“).
func get_hinge() -> Node3D:
	return _hinge


## Gehört dieser Körper zum Türblatt?
func is_leaf(collider: Object) -> bool:
	return collider == _leaf


## Türblatt aus der Fassade (seit Etappe 6b, LibraryFacade): ein eigenes Modell statt des einfachen
## Blatts (Scharnier-Koordinaten: Drehachse bei x = 0, Blatt nach -x, draußen -z), Fläche
## „facade_door“ in der Türfarbe. Die Kollision (DoorLeaf) bleibt – nur ihre Optik wird ausgeblendet.
## Leerer Pfad = das einfache Blatt der Szene.
func set_leaf(path: String, color: Color, weather: float = 0.0) -> void:
	var hinge := get_node("Hinge") as Node3D
	var old := hinge.get_node_or_null("LeafModel")
	if old:
		hinge.remove_child(old)
		old.queue_free()
	var builtin := path.is_empty() or not ResourceLoader.exists(path)
	for part in BUILTIN_LEAF_PARTS:
		var node := hinge.get_node_or_null(part) as Node3D
		if node:
			node.visible = builtin
	# Das Loch der einfachen Scheibe in der Kollision des Türblatts nur beim einfachen Blatt – mit einem
	# Modell ist die Kollision ganz (sonst fällt der Blick durch die Scheibe und ein Türkranz springt hin und her)
	var hole := hinge.get_node_or_null("DoorLeaf/WindowHole") as CSGBox3D
	if hole:
		if not hole.has_meta("full_size"):
			hole.set_meta("full_size", hole.size)
		hole.size = hole.get_meta("full_size") if builtin else Vector3.ZERO
	if builtin:
		return
	hinge.add_child(make_leaf_model(path, color, weather))


## Ein Türblatt-Modell in der Türfarbe (Fläche „facade_door“, weather = verwittert) – auch für die
## Vorschau der App „Fassade“.
static func make_leaf_model(path: String, color: Color, weather: float = 0.0) -> Node3D:
	var model := (load(path) as PackedScene).instantiate() as Node3D
	model.name = "LeafModel"
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		for i in mesh_instance.mesh.get_surface_count():
			var material := mesh_instance.mesh.surface_get_material(i)
			if material and material.resource_name == "facade_door":
				# innen (im Raum, z > 0 im Scharnier) blättert keine Farbe ab
				mesh_instance.set_surface_override_material(i, LibraryFacade.paint_material(material, color, weather,
					Vector4(0.0, 0.0, 1.0, 0.0)))
	return model


func _update_prompt() -> void:
	_interactable.prompt_text = "" if locked else ("Schließen" if is_open else "Öffnen")


## Alle Möbel, die bei geschlossener Tür am Türblatt hängen.
func _find_hung_items() -> Array[PlacedFurniture]:
	var result: Array[PlacedFurniture] = []
	var room := get_parent() as Room
	if room == null:
		return result
	var leaf_shape := _leaf as CSGBox3D
	var closed_leaf := global_transform * _closed_hinge * _leaf.transform
	var half: Vector3 = leaf_shape.size / 2.0 if leaf_shape else Vector3(0.5, 1.1, 0.03)
	for item in room.get_placed_furniture():
		if item.data == null or not item.data.allows(FurnitureData.PLACE_DOOR):
			continue
		var local := closed_leaf.affine_inverse() * item.global_position
		if absf(local.x) <= half.x + 0.02 and absf(local.y) <= half.y + 0.02 and absf(local.z) <= half.z + 0.03:
			result.append(item)
	return result
