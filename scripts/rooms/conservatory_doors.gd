class_name ConservatoryDoors
extends Node3D
## Doppeltür des Glasanbaus in den Garten (Etappe 8d, Zettel 03 der Oase; seit dem Umbau auf der linken schrägen Ecke zur Gasse):
## zwei Glasflügel, die zusammen mit E auf- und zugehen und nach außen in den Garten schwingen (seit der Testrunde nach Zettel 04
## der Oase – innen bleibt mehr Platz; die Drehachsen sitzen dafür an der äußeren Ecke der Türpfosten, so stoßen die Flügel
## nirgends an). Bücherei-Gäste, die im Garten lesen, öffnen sie selbst (GardenDoorLink, seit Zettel 04 der Oase). Die Flügel kommen
## aus assets/models/world/conservatory_door.glb (ein Flügel, Blatt nach -x, Scharnierrollen an der Drehachse; der linke ist
## gespiegelt). Baut sich selbst (Conservatory.build setzt Lage und Drehung): Ursprung in der Mitte der Türöffnung auf der Schwelle
## in der Wandmitte, +z = draußen (Garten), -z = drinnen.

const LEAF := preload("res://assets/models/world/conservatory_door.glb")
const OPEN_ANGLE := 92.0

var is_open := false
## Halbe lichte Breite der Öffnung (m, aus setup) – Bücherei-Gäste gehen mitten hindurch (GardenDoorLink)
var half_width := 0.6
var _hinges: Array[Node3D] = []
## Drehachse vor der Wandmitte (m, nach außen)
var _hinge_z := 0.0
var _interactable: Interactable
var _tween: Tween


## half = halbe lichte Breite der Öffnung, height = lichte Höhe, thickness = Dicke der Flügel; hinge = [Drehachse vor der
## Wandmitte, Abstand des Flügels von der Achse quer, Abstand nach innen] (aus dem Modell, Conservatory.info).
func setup(half: float, height: float, thickness: float, hinge: Array) -> void:
	half_width = half
	_hinge_z = float(hinge[0])
	for side: float in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.name = "HingeLeft" if side < 0.0 else "HingeRight"
		pivot.position = Vector3(side * half_width, 0.0, _hinge_z)
		add_child(pivot)
		pivot.add_child(_leaf(side, hinge))
		# Kollision des Flügels
		var body := StaticBody3D.new()
		body.name = "Body"
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		var leaf_w := half_width - 0.004
		box.size = Vector3(leaf_w, height, thickness)
		shape.shape = box
		shape.position = Vector3(-side * (float(hinge[1]) + leaf_w / 2.0), height / 2.0, -float(hinge[2]))
		body.add_child(shape)
		pivot.add_child(body)
		_hinges.append(pivot)
	_interactable = Interactable.new()
	_interactable.name = "Interactable"
	var area_shape := CollisionShape3D.new()
	var area_box := BoxShape3D.new()
	area_box.size = Vector3(half_width * 2.0, height, 0.25)
	area_shape.shape = area_box
	area_shape.position = Vector3(0.0, height / 2.0, 0.0)
	_interactable.add_child(area_shape)
	add_child(_interactable)
	_interactable.interacted.connect(_on_interacted)
	_update_prompt()


## Nur die beiden Flügel, geschlossen und ohne Kollision (Vorschau in der App „Fassade“) – Lage wie in setup.
static func closed_leaves(half: float, hinge: Array) -> Node3D:
	var root := Node3D.new()
	for side: float in [-1.0, 1.0]:
		var leaf := _leaf(side, hinge)
		leaf.position += Vector3(side * half, 0.0, float(hinge[0]))
		root.add_child(leaf)
	return root


## Ein Flügel, an seine Drehachse gehängt (Ursprung = Achse): das Blatt reicht im Modell nach -x und hat seine Außenseite vorn (+z) –
## rechts passt es so, links gespiegelt (nach +x).
static func _leaf(side: float, hinge: Array) -> Node3D:
	var leaf := LEAF.instantiate() as Node3D
	leaf.name = "Leaf"
	leaf.position = Vector3(-side * float(hinge[1]), 0.0, -float(hinge[2]))
	if side < 0.0:
		leaf.scale = Vector3(-1.0, 1.0, 1.0)
	return leaf


## Wie weit die Flügel offen sind (0 = zu, 1 = ganz offen).
func open_amount() -> float:
	if _hinges.is_empty():
		return 0.0
	return clampf(absf(_hinges[0].rotation.y) / deg_to_rad(OPEN_ANGLE), 0.0, 1.0)


## Steht diese Stelle (Welt) im Schwenkbereich der Flügel (draußen vor der Tür)?
func in_swing(point: Vector3) -> bool:
	var local := to_local(point)
	return local.z > -0.25 and local.z < _hinge_z + half_width + 0.35 and absf(local.x) < half_width + 0.35


func _on_interacted(_who: Node) -> void:
	if not locked:
		set_open(not is_open)


## Zugenagelt (Story: der Glasanbau, bevor er hergerichtet ist) – E tut nichts und steht auch nicht da.
var locked := false


func set_locked(on: bool) -> void:
	locked = on
	_interactable.is_enabled = not on
	_update_prompt()


func set_open(open: bool) -> void:
	if open == is_open:
		return
	is_open = open
	if _tween:
		_tween.kill()
	Audio.play_at("doors/door_open" if open else "doors/door_close", global_position + Vector3.UP, -4.0, Audio.vary(0.05))
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).set_parallel(true)
	# nach außen (+z): der rechte Flügel dreht sich nach rechts herum, der linke nach links
	for hinge in _hinges:
		var side := signf(hinge.position.x)
		_tween.tween_property(hinge, "rotation:y", side * deg_to_rad(OPEN_ANGLE) if open else 0.0, GameConfig.door_open_time)
	_update_prompt()


func _update_prompt() -> void:
	_interactable.prompt_text = "" if locked else ("Schließen" if is_open else "Öffnen")
