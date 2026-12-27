class_name Dragonflies
extends Node3D
## Libellen über dem Bach (seit der Design-Runde „22 Verbesserungen“): An warmen, sonnigen Sommertagen schwirren ein paar Libellen
## über dem Wasser – sie stehen in der Luft, schießen ruckartig ein Stück weiter, drehen sich in die Flugrichtung und setzen sich
## ab und zu auf ein Seerosenblatt (WaterLilies.PAD_GROUP). Im Herbst nur wenige (GameConfig.dragonfly_autumn_count). Wird es
## Abend, regnet es oder wird es trüb, fliegen sie hoch davon. Sie tauchen nur auf und verschwinden nur dort, wo die Kamera gerade nicht hinsieht. Bewegung im Bild-Takt, keine Physik.
## Werte in GameConfig.dragonfly_*. Modell: assets/models/world/dragonfly.glb (tools/blender/build_storybook_pond.py: Nase -Z, die
## Flügel jeder Seite ein eigenes Netz, schwirren um die Körperachse). Lage in Koordinaten unter „Outside“ (wie die Gasse).

const MODEL := preload("res://assets/models/world/dragonfly.glb")
## Für Prüfwerkzeuge (screenshot_tour --focus_dragonfly)
const GROUP := &"dragonflies"
## So weit von Brücke und Gartenmauern bleiben die Flugziele (und der Weg dorthin) weg (m); so weit fliegt eine Libelle höchstens
## auf einmal (m, sie bleibt in ihrem Revier)
const BRIDGE_MARGIN := 1.8
const WALL_MARGIN := 1.0
const MAX_HOP := 3.5

enum State { AWAY, HOVER, DART, REST, LEAVE }


class Fly:
	var node: Node3D
	var wings: Array[Node3D] = []
	var state := State.AWAY
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var t := 0.0
	var duration := 1.0
	var timer := 0.0
	var phase := 0.0
	var yaw := 0.0


var _flies: Array[Fly] = []
var _line := PackedVector2Array()
var _rng := RandomNumberGenerator.new()
var _time := 0.0


func _ready() -> void:
	add_to_group(GROUP)
	_rng.seed = 777
	_line = StreetLayout.backyard_stream_line()
	for i in GameConfig.dragonfly_count:
		var fly := Fly.new()
		fly.node = MODEL.instantiate() as Node3D
		fly.node.name = "Dragonfly%d" % (i + 1)
		fly.node.visible = false
		add_child(fly.node)
		for mesh in fly.node.find_children("*", "MeshInstance3D", true, false):
			var mesh_instance := mesh as MeshInstance3D
			mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if mesh_instance.name.contains("Flügel"):
				fly.wings.append(mesh_instance)
		fly.phase = _rng.randf_range(0.0, TAU)
		# nicht alle auf einmal
		fly.timer = _rng.randf_range(1.0, 12.0)
		_flies.append(fly)


func _process(delta: float) -> void:
	_time += delta
	var active := _weather_fits()
	var allowed := GameConfig.dragonfly_autumn_count if Season.is_autumn() else GameConfig.dragonfly_count
	if Season.is_winter():
		allowed = 0  # im Winter keine Libellen
	for i in _flies.size():
		_step(_flies[i], delta, active and i < allowed)


## Sonne oder heiter, kein Regen, tagsüber zwischen GameConfig.dragonfly_hours?
func _weather_fits() -> bool:
	if GameConfig.weather_enabled and (Weather.is_raining() or not (Weather.kind in ["sunny", "fair"])):
		return false
	var hour := GameClock.minute_of_day() / 60.0
	return hour >= GameConfig.dragonfly_hours.x and hour < GameConfig.dragonfly_hours.y


func _step(fly: Fly, delta: float, active: bool) -> void:
	match fly.state:
		State.AWAY:
			if not active:
				return
			fly.timer -= delta
			if fly.timer > 0.0:
				return
			# kommt nur dort herein, wo die Kamera nicht hinsieht
			var start := _random_target()
			if _seen(start):
				fly.timer = 0.5
				return
			fly.node.position = start
			fly.node.visible = true
			_hover(fly)
		State.HOVER:
			fly.timer -= delta
			var wobble := Vector3(sin(_time * 3.1 + fly.phase), sin(_time * 4.3 + fly.phase * 2.0) * 1.3,
				cos(_time * 2.7 + fly.phase)) * 0.008
			fly.node.position = fly.from + wobble
			if fly.timer <= 0.0:
				if not active:
					_leave(fly)
				elif _rng.randf() < GameConfig.dragonfly_rest_chance and _dart_to_pad(fly):
					pass
				else:
					_dart(fly, _random_target(fly.node.position))
		State.DART, State.LEAVE:
			fly.t += delta / fly.duration
			var k := smoothstep(0.0, 1.0, clampf(fly.t, 0.0, 1.0))
			# leichter Bogen nach oben unterwegs
			fly.node.position = fly.from.lerp(fly.to, k) + Vector3.UP * sin(k * PI) * 0.06
			if fly.t >= 1.0:
				if fly.state == State.LEAVE:
					if _seen(fly.node.position):
						# noch im Bild: weiter weg fliegen
						_leave(fly)
					else:
						fly.node.visible = false
						fly.state = State.AWAY
						fly.timer = _rng.randf_range(4.0, 15.0)
				elif _resting_target(fly):
					fly.state = State.REST
					fly.timer = _rng.randf_range(3.0, 9.0)
				else:
					_hover(fly)
		State.REST:
			fly.timer -= delta
			if fly.timer <= 0.0 or not active:
				fly.from = fly.node.position + Vector3.UP * 0.25
				_dart(fly, fly.from)
	_buzz(fly)


## In der Luft stehen bleiben (eine Weile)
func _hover(fly: Fly) -> void:
	fly.state = State.HOVER
	fly.from = fly.node.position
	fly.timer = _rng.randf_range(0.6, 2.8)


## Ruckartig zu einem neuen Punkt
func _dart(fly: Fly, target: Vector3) -> void:
	fly.state = State.DART
	fly.from = fly.node.position
	fly.to = target
	fly.t = 0.0
	var speed := _rng.randf_range(GameConfig.dragonfly_speed.x, GameConfig.dragonfly_speed.y)
	fly.duration = maxf(fly.from.distance_to(target) / speed, 0.25)
	_face(fly, target - fly.from)


## Zu einem Seerosenblatt fliegen und sich setzen (false: keins da)
func _dart_to_pad(fly: Fly) -> bool:
	var pads := get_tree().get_nodes_in_group(WaterLilies.PAD_GROUP)
	if pads.is_empty():
		return false
	var pad := pads[_rng.randi() % pads.size()] as Node3D
	var target := to_local(pad.global_position) + Vector3(_rng.randf_range(-0.03, 0.03), 0.012, _rng.randf_range(-0.03, 0.03))
	# nur ein Blatt in der Nähe, und nicht durch die Brücke
	var start := Vector2(fly.node.position.x, fly.node.position.z)
	var end := Vector2(target.x, target.z)
	var bridge := GameConfig.backyard_bridge_center
	if start.distance_to(end) > MAX_HOP or Geometry2D.get_closest_point_to_segment(bridge, start, end).distance_to(bridge) < BRIDGE_MARGIN:
		return false
	_dart(fly, target)
	fly.node.set_meta("rest", true)
	return true


## Ist die Libelle gerade zu einem Seerosenblatt geflogen (dann sitzt sie jetzt)?
func _resting_target(fly: Fly) -> bool:
	if fly.node.get_meta("rest", false):
		fly.node.set_meta("rest", false)
		return true
	return false


## Davonfliegen: hoch und zur Seite, bis sie aus dem Bild ist
func _leave(fly: Fly) -> void:
	var away := fly.node.position + Vector3(_rng.randf_range(-4.0, 4.0), _rng.randf_range(3.0, 5.0), _rng.randf_range(-4.0, 4.0))
	_dart(fly, away)
	fly.state = State.LEAVE


## Flugziel über dem Bach (Gartenteil, nicht an der Brücke). Mit from: nicht weiter als MAX_HOP und der gerade Weg dorthin führt
## nicht durch die Brücke (bleibt sonst, wo sie ist).
func _random_target(from: Variant = null) -> Vector3:
	var level := GameConfig.backyard_water_level
	var bridge := GameConfig.backyard_bridge_center
	for attempt in 30:
		var i := _rng.randi_range(1, _line.size() - 1)
		var p := _line[i - 1].lerp(_line[i], _rng.randf())
		var along := (_line[i] - _line[i - 1]).normalized()
		# über dem Wasser bleiben (am Ufer stehen Steine und Schilf)
		p += Vector2(-along.y, along.x) * _rng.randf_range(-0.42, 0.42)
		if p.distance_to(bridge) < BRIDGE_MARGIN:
			continue
		if p.x > GameConfig.backyard_left_x - WALL_MARGIN or p.x < StreetLayout.backyard_right_x() + WALL_MARGIN:
			continue
		if from is Vector3:
			var start := Vector2((from as Vector3).x, (from as Vector3).z)
			if start.distance_to(p) > MAX_HOP:
				continue
			var closest := Geometry2D.get_closest_point_to_segment(bridge, start, p)
			if closest.distance_to(bridge) < BRIDGE_MARGIN:
				continue
		return Vector3(p.x, level + _rng.randf_range(GameConfig.dragonfly_height.x, GameConfig.dragonfly_height.y), p.y)
	if from is Vector3:
		return (from as Vector3) + Vector3(_rng.randf_range(-0.2, 0.2), 0.0, _rng.randf_range(-0.2, 0.2))
	return Vector3(_line[_line.size() / 2].x, level + 0.5, _line[_line.size() / 2].y)


## In Flugrichtung drehen (Nase = -Z)
func _face(fly: Fly, direction: Vector3) -> void:
	if Vector2(direction.x, direction.z).length() > 0.01:
		fly.yaw = atan2(-direction.x, -direction.z)
	fly.node.rotation = Vector3(0.0, fly.yaw, 0.0)


## Flügel schwirren im Flug (sitzend liegen sie still)
func _buzz(fly: Fly) -> void:
	if not fly.node.visible:
		return
	var flying := fly.state != State.REST
	for i in fly.wings.size():
		var side := -1.0 if fly.wings[i].name.contains("links") else 1.0
		fly.wings[i].rotation.z = side * (0.35 * sin(_time * 55.0 + fly.phase + i) if flying else 0.0)


## Sieht die Kamera diesen Punkt (Lage unter diesem Knoten)?
func _seen(point: Vector3) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	var world := to_global(point)
	return camera.is_position_in_frustum(world) and camera.global_position.distance_to(world) < 60.0
