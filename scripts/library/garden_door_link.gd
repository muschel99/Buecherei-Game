class_name GardenDoorLink
extends HouseDoor
## Die Gartentür des Glasanbaus (ConservatoryDoors) für Bücherei-Gäste (seit Zettel 04 der Oase): Wer zum Lesen in den Garten
## hinaus- oder wieder hereingeht, meldet sich an wie an einer Haustür der Straße (request/release); die Tür geht auf und – wenn die
## Gäste sie geöffnet haben – hinterher wieder zu, aber nie, solange die Spielfigur im Schwenkbereich steht. Hat die Spielfigur sie
## geöffnet, bleibt sie offen. Wer gerade hindurchgeht, hat Vorrang (die anderen warten daneben, HouseDoor.busy_for). Bewegt wird
## sie in LibraryVisits.step.

var doors: ConservatoryDoors
var player: Node3D
var _opened_by_us := false
## Wie lange die Tür schon offen steht (Sekunden; im Prüfwerkzeug läuft die Zeit schneller als die Tür-Animation)
var _open_time := 0.0


func _init(the_doors: ConservatoryDoors = null, the_player: Node3D = null) -> void:
	doors = the_doors
	player = the_player


func center() -> Vector3:
	return doors.global_position if doors else global_position


func is_closed() -> bool:
	return doors == null or doors.open_amount() <= 0.001


func is_open() -> bool:
	return doors != null and doors.is_open and (doors.open_amount() >= 0.92 or _open_time > GameConfig.door_open_time)


func is_in_use() -> bool:
	return not _users.is_empty() or (_opened_by_us and not is_closed())


func step(delta: float) -> void:
	if doors == null:
		return
	_hold = maxf(0.0, _hold - delta)
	_open_time = _open_time + delta if doors.is_open else 0.0
	if not doors.is_open and _users.is_empty():
		_opened_by_us = false   # (die Spielfigur hat sie zugemacht – öffnet sie sie wieder, bleibt sie offen)
	if not _users.is_empty():
		if not doors.is_open:
			doors.set_open(true)
			_opened_by_us = true
	elif _hold <= 0.0 and _opened_by_us:
		if doors.is_open and is_instance_valid(player) and doors.in_swing(player.global_position):
			return  # die Flügel würden die Spielfigur streifen: offen lassen, bis sie weg ist
		_opened_by_us = false
		if doors.is_open:
			doors.set_open(false)
