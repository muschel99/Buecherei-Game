class_name AlleyGate
extends Node3D
## Torbogen mit Gartentor in der Gasse zwischen Bücherei und Pub – der Eingang in den Garten (seit Zettel 04b der Oase, Wunsch der
## Entwicklerin). Modell: assets/models/world/alley_gate.glb (tools/blender/build_storybook_alley_gate.py) – Pfeiler und Mauer aus
## Backstein, Rundbogen aus Sandstein, darunter zwei Flügel aus Schmiedeeisen, die in den Garten aufgehen, darüber ein festes
## Oberlicht-Gitter. Gebaut von Alley; Lage: StreetLayout.alley_gate_origin().
##
## E öffnet und schließt das Tor. Zum Start steht es offen (die Flügel stehen quer in den Garten, 1,96 m bleiben frei). Hat die
## Spielfigur es zugemacht, geht es für Spaziergänger, Katzen und Gäste auf, die näher als GameConfig.alley_gate_reach davor oder
## dahinter gehen (wer dort sitzt, zählt nicht), und danach wieder zu – aber nie, solange jemand im Weg der Flügel oder gleich
## davor steht (dann wartet auch das Zumachen mit E, bis alle durch sind) oder die Spielfigur im Schwenkbereich. Gespeichert wird
## nichts (draußen).
## Ursprung: Mitte der Öffnung auf dem Boden an der Vorderseite der Pfeiler (zur Gasse), +z = in den Garten (wie das Modell).
## Das Tor rechnet im Takt des Straßenlebens (StreetLife.step ruft step() auf, auch beim Vorspulen im Prüfwerkzeug; die Flügel
## zeigt der MotionSmoother weich); ohne laufendes Straßenleben rechnet es selbst im Physik-Takt.

const GROUP := &"alley_gate"

const MODEL := preload("res://assets/models/world/alley_gate.glb")
## Maße wie im Bau-Script: halbe lichte Breite, Breite eines Pfeilers, Tiefe, Höhe mit Abdeckung, Scheitel außen am Bogen
const HALF := 0.98
const PIER := 0.42
const DEPTH := 0.42
const TOP := 3.67
const CROWN := 3.29
## Flügel: Unter- und Oberkante (Mitte), Dicke der Kollision, Öffnungswinkel
const LEAF_BOTTOM := 0.05
const LEAF_TOP := 1.95
const LEAF_THICKNESS := 0.05
const OPEN_ANGLE := 90.0

## Was die Spielfigur zuletzt wollte (E): offen oder zu
var wanted_open := true
## So oft ist das Tor schon von allein für jemanden aufgegangen (für street_life_check)
var auto_opens := 0
## Auf- und Zugehen mitschreiben (street_life_check --gate_log)
static var debug := false
var _time := 0.0
var _why := ""
var _open := true
var _hinges: Array[Node3D] = []
var _leaf_bodies: Array[StaticBody3D] = []
var _hinge_z := 0.36
var _interactable: Interactable
## Wie weit die Flügel offen sind (0 = zu, 1 = ganz offen)
var _amount := 1.0
## Sekunden, die das Tor nach dem letzten Durchgang noch offen bleibt
var _hold := 0.0
var _life: StreetLife
var _player: Node3D
## Wo jeder beim letzten Physik-Schritt war (Instanz-Id → Lage): Wer sich bewegt, geht; wer stillsteht, sitzt oder wartet
var _last_pos := {}


func _ready() -> void:
	add_to_group(GROUP)
	var model := MODEL.instantiate() as Node3D
	model.name = "Model"
	add_child(model)
	for side: float in [-1.0, 1.0]:
		var spot := model.find_child("GameSpot_gate_hinge_" + ("L" if side < 0.0 else "R"), true, false) as Node3D
		if spot == null:
			push_warning("AlleyGate: Drehpunkt fehlt im Modell")
			continue
		_hinge_z = spot.position.z
		var extras: Dictionary = spot.get_meta("extras", {})
		var pivot := Node3D.new()
		pivot.name = "HingeLeft" if side < 0.0 else "HingeRight"
		pivot.position = spot.position
		add_child(pivot)
		# die Teile des Flügels (Knoten „GateLeafL …“ bzw. „GateLeafR …“) drehen sich um die Achse
		var prefix := "GateLeafL" if side < 0.0 else "GateLeafR"
		for node in model.get_children():
			if node is MeshInstance3D and String(node.name).begins_with(prefix):
				(node as Node3D).reparent(pivot, true)
		# Kollision des Flügels (Gitter: der Blick geht hindurch)
		var width := float(extras.get("width", HALF - 0.03))
		var body := StaticBody3D.new()
		body.name = "Body"
		body.set_meta("see_through", true)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(width, LEAF_TOP - LEAF_BOTTOM, LEAF_THICKNESS)
		shape.shape = box
		shape.position = Vector3(-side * width / 2.0, (LEAF_TOP + LEAF_BOTTOM) / 2.0, 0.0)
		body.add_child(shape)
		pivot.add_child(body)
		_hinges.append(pivot)
		_leaf_bodies.append(body)
	_show_amount()
	_build_walls()
	_interactable = Interactable.new()
	_interactable.name = "Interactable"
	var area_shape := CollisionShape3D.new()
	var area_box := BoxShape3D.new()
	area_box.size = Vector3(HALF * 2.0, 2.0, DEPTH)
	area_shape.shape = area_box
	area_shape.position = Vector3(0.0, 1.0, DEPTH / 2.0)
	_interactable.add_child(area_shape)
	add_child(_interactable)
	_interactable.interacted.connect(_on_interacted)
	_update_prompt()


## Kollision: beide Pfeiler und die Mauer über dem Bogen (Bogen und Oberlicht bleiben frei – durch das Gitter sieht man hindurch,
## hinaufreichen kann niemand).
func _build_walls() -> void:
	var body := StaticBody3D.new()
	body.name = "Walls"
	add_child(body)
	for box: AABB in [AABB(Vector3(-HALF - PIER, 0.0, 0.0), Vector3(PIER, TOP, DEPTH)),
			AABB(Vector3(HALF, 0.0, 0.0), Vector3(PIER, TOP, DEPTH)),
			AABB(Vector3(-HALF, CROWN, 0.0), Vector3(HALF * 2.0, TOP - CROWN, DEPTH))]:
		var shape := CollisionShape3D.new()
		var cube := BoxShape3D.new()
		cube.size = box.size
		shape.shape = cube
		shape.position = box.get_center()
		body.add_child(shape)


## Story: Der Torbogen liegt noch in Trümmern (ExpansionSites stellt die Sperre dorthin) – das Tor ist nicht da.
var blocked := false


func set_blocked(on: bool) -> void:
	blocked = on
	visible = not on
	_interactable.is_enabled = not on
	_interactable.prompt_text = "" if on else ("Schließen" if _open else "Öffnen")
	for body: Node in [get_node_or_null("Walls"), _interactable] + _leaf_bodies:
		if body:
			for shape: CollisionShape3D in body.find_children("*", "CollisionShape3D", true, false):
				shape.set_deferred("disabled", on)


func is_open() -> bool:
	return _open


## Für street_life_check --gate_log
func debug_state() -> String:
	return "t=%.1f %s, offen %.2f, gewollt %s" % [_time, "auf" if _open else "zu", _amount, "auf" if wanted_open else "zu"]


## Die Flügel (für den MotionSmoother des Straßenlebens)
func moving_nodes() -> Array[Node3D]:
	return _hinges


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_life):
		_life = get_tree().get_first_node_in_group(StreetLife.GROUP) as StreetLife
	if _life == null or not GameConfig.street_life_enabled:
		step(delta)   # sonst ruft StreetLife step() auf


## Ein Schritt: Flügel weiterschwingen; ist das Tor zu, für alle aufgehen, die hindurchwollen, und danach wieder zu.
func step(delta: float) -> void:
	if blocked:
		return
	_time += delta
	var target := 1.0 if _open else 0.0
	if _amount != target:
		_amount = move_toward(_amount, target, delta / maxf(0.05, GameConfig.alley_gate_swing_time))
		_show_amount()
	if wanted_open:
		return   # steht offen – nichts weiter zu tun
	_hold = maxf(0.0, _hold - delta)
	if _someone_near(delta):
		_hold = GameConfig.alley_gate_hold_time
		if not _open:
			auto_opens += 1
			_swing(true)
	elif _open and _hold <= 0.0 and not _player_in_swing():
		_swing(false)


func _on_interacted(_who: Node) -> void:
	set_wanted_open(not _open)


## Tor auf- oder zumachen wie mit E (zu: geht für Spaziergänger, Katzen und Gäste weiter von allein auf); instant = ohne
## Schwingen und ohne Ton (Prüf- und Bildwerkzeuge).
func set_wanted_open(open: bool, instant := false) -> void:
	wanted_open = open
	_hold = 0.0
	_last_pos.clear()   # (alte Lagen von vorhin: sonst zählt im ersten Schritt jeder als gehend)
	if not open and _anyone_in_way():
		return   # geht zu, sobald alle durch sind (step)
	_swing(open, instant)


## Will gerade jemand hindurch? Wer vor oder hinter dem Tor (in der Breite der Gasse) geht, oder wer im Weg der Flügel steht.
func _someone_near(delta: float) -> bool:
	var reach := GameConfig.alley_gate_reach
	var seen := {}
	var found := false
	for person in _people():
		var id := person.get_instance_id()
		var pos := person.global_position
		var moving := _last_pos.has(id) and pos.distance_to(_last_pos[id]) > 0.15 * delta   # schneller als 15 cm/s
		seen[id] = pos
		if _in_way(pos) or (moving and _near(pos, reach)):
			found = true   # (weiterzählen: alle Lagen merken)
			if debug:
				_why = "%s bei %s%s" % [person.name, to_local(pos).snapped(Vector3.ONE * 0.01), " geht" if moving else " steht"]
	_last_pos = seen
	return found


func _anyone_in_way() -> bool:
	for person in _people():
		if _in_way(person.global_position):
			return true
	return false


## Spaziergänger, Katzen und Gäste der Bücherei
func _people() -> Array[Node3D]:
	var out: Array[Node3D] = []
	if not is_instance_valid(_life):
		_life = get_tree().get_first_node_in_group(StreetLife.GROUP) as StreetLife
	if _life:
		for walker in _life.get_walkers():
			if is_instance_valid(walker):
				out.append(walker)
	for node in get_tree().get_nodes_in_group(Door.KEEPOUT_GROUP):
		if node is Node3D and not out.has(node):
			out.append(node as Node3D)
	return out


func _near(point: Vector3, reach: float) -> bool:
	var local := to_local(point)
	return absf(local.x) < HALF + 0.6 and local.z > -reach and local.z < DEPTH + reach and absf(local.y) < 2.0


## Steht diese Stelle in der Öffnung, dort, wo die Flügel schwingen, oder gleich davor? (Wer dort kurz stehen bleibt und dann
## weitergeht, wäre schneller am Tor, als es aufgehen kann.)
func _in_way(point: Vector3) -> bool:
	var local := to_local(point)
	return absf(local.x) < HALF + 0.35 and local.z > -1.2 and local.z < _hinge_z + HALF + 0.6 and absf(local.y) < 2.0


## Steht die Spielfigur dort, wo die Flügel schwingen (hinter dem Tor im Garten)?
func _player_in_swing() -> bool:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Node3D
	if _player == null:
		return false
	var local := to_local(_player.global_position)
	return absf(local.x) < HALF + 0.3 and local.z > _hinge_z - 0.35 and local.z < _hinge_z + HALF + 0.35


## Auf- oder zugehen lassen (die Flügel schwingen in step()); instant = sofort und ohne Ton.
func _swing(open: bool, instant := false) -> void:
	if open == _open:
		return
	_open = open
	if debug:
		print("  Gartentor t=%.1f %s (offen %.2f)%s" % [_time, "geht auf" if open else "geht zu", _amount, (": " + _why) if open else ""])
	_update_prompt()
	if instant:
		_amount = 1.0 if open else 0.0
		_show_amount()
		return
	Audio.play_at("doors/door_open" if open else "doors/door_close", to_global(Vector3(0.0, 1.2, _hinge_z)),
		GameConfig.house_door_volume_db, Audio.vary(0.06))


## Flügel nach _amount drehen, weich an- und auslaufend. In den Garten (+z): der rechte Flügel dreht sich nach rechts herum, der
## linke nach links.
func _show_amount() -> void:
	var eased := smoothstep(0.0, 1.0, _amount)
	for hinge in _hinges:
		hinge.rotation.y = signf(hinge.position.x) * deg_to_rad(OPEN_ANGLE) * eased
	# die Physik erfährt neue Lagen sonst erst beim nächsten Bild (beim Vorspulen im Prüfwerkzeug viele Schritte später)
	for body in _leaf_bodies:
		body.force_update_transform()


func _update_prompt() -> void:
	if _interactable:
		_interactable.prompt_text = "Schließen" if _open else "Öffnen"
