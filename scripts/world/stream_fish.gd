class_name StreamFish
extends Node3D
## Kleiner Fisch im Bach des Gartens (seit dem Feinschliff am Garten, Wunsch der Entwicklerin: „vielleicht auch mal ein kleiner
## Fisch, der drin schwimmt“). Er schwimmt unter dem Wasserspiegel gemächlich ein Stück den Bach hinauf oder hinab, hält an und
## steht eine Weile in der Strömung (Kopf bachaufwärts, der Schwanz wedelt langsam), dann geht es weiter. Ab und zu schwimmt er
## in einen der Tunnel und kommt nach einer Weile wieder heraus (im Dunkel des Tunnels erscheint und verschwindet er unbemerkt).
## Modell: assets/models/world/stream_fish.glb (tools/blender/build_storybook_backyard.py, Nase = -Z); die Schwanzflosse wedelt
## um ihren Ansatz. Werte in GameConfig.stream_fish_*. Lage in Koordinaten unter „Outside“ (wie die Gasse).

const MODEL := preload("res://assets/models/world/stream_fish.glb")
## Alle Fische (für Prüfwerkzeuge)
const GROUP := "stream_fish"
## Schwanzansatz im Modell (m hinter der Mitte)
const TAIL_BASE := 0.06
## So weit vor den Gartenmauern drehen die Fische um (m), so weit seitlich von der Mitte des Bachs bleiben sie (m)
const WALL_MARGIN := 0.5
const LANE := 0.28

## Farbe des Körpers (je Fisch)
var body_color: Color = Color(0.95, 0.56, 0.22)
var random_seed: int = 1

var _line := PackedVector2Array()
var _cum := PackedFloat32Array()
var _s_min := 0.0
var _s_max := 0.0
var _s := 0.0
var _lat := 0.0
var _target_s := 0.0
var _target_lat := 0.0
var _speed := 0.3
var _pause := 0.0
var _away := 0.0
var _into_tunnel := false
var _phase := 0.0
var _yaw := 0.0
var _model: Node3D
var _tail: Node3D
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group(GROUP)
	_rng.seed = random_seed
	_line = StreetLayout.backyard_stream_line()
	_cum.resize(_line.size())
	_cum[0] = 0.0
	for i in range(1, _line.size()):
		_cum[i] = _cum[i - 1] + _line[i - 1].distance_to(_line[i])
	# Gartenteil des Bachs: zwischen den Mauern
	var left := GameConfig.backyard_left_x - WALL_MARGIN
	var right := StreetLayout.backyard_right_x() + WALL_MARGIN
	_s_min = _cum[_cum.size() - 1]
	_s_max = 0.0
	for i in _line.size():
		if _line[i].x < left and _line[i].x > right:
			_s_min = minf(_s_min, _cum[i])
			_s_max = maxf(_s_max, _cum[i])
	_model = MODEL.instantiate() as Node3D
	_model.name = "Model"
	add_child(_model)
	_setup_model()
	_s = _rng.randf_range(_s_min, _s_max)
	_lat = _rng.randf_range(-LANE, LANE)
	_choose_target()
	_place(0.0)


## Farbe einstellen, Schwanzflosse an einen Drehpunkt hängen
func _setup_model() -> void:
	for node in _model.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mesh_instance.name.contains("Körper"):
			var material := mesh_instance.mesh.surface_get_material(0)
			if material is ShaderMaterial:
				var own := (material as ShaderMaterial).duplicate() as ShaderMaterial
				own.set_shader_parameter("base_color", body_color)
				mesh_instance.material_override = own
		elif mesh_instance.name.contains("Schwanz"):
			var pivot := Node3D.new()
			pivot.name = "TailPivot"
			pivot.position = Vector3(0.0, 0.0, TAIL_BASE)
			mesh_instance.get_parent().add_child(pivot)
			mesh_instance.reparent(pivot, false)
			mesh_instance.position = Vector3(0.0, 0.0, -TAIL_BASE)
			_tail = pivot


func _process(delta: float) -> void:
	if _away > 0.0:
		_away -= delta
		if _away <= 0.0:
			_come_back()
		return
	var moving := _pause <= 0.0
	if moving:
		var ds := _target_s - _s
		var dl := _target_lat - _lat
		var dist := sqrt(ds * ds + dl * dl)
		# sanft anfahren und abbremsen
		var step := minf(dist, _speed * delta * clampf(dist / 0.4, 0.25, 1.0))
		if dist > 0.001:
			_s += ds / dist * step
			_lat += dl / dist * step
		if dist < 0.02:
			if _into_tunnel:
				_go_away()
				return
			_pause = _rng.randf_range(GameConfig.stream_fish_pause.x, GameConfig.stream_fish_pause.y)
	else:
		_pause -= delta
		# steht in der Strömung: treibt kaum merklich
		_s -= 0.02 * delta
		if _pause <= 0.0:
			_choose_target()
	_phase += delta * (11.0 if moving else 3.5)
	_place(delta)


## Lage und Blickrichtung aus dem Weg entlang des Bachs
func _place(delta: float) -> void:
	var p := _point_at(_s)
	var along := _dir_at(_s)
	var side := Vector2(-along.y, along.x)
	var at := p + side * _lat
	var y := GameConfig.backyard_water_level - GameConfig.stream_fish_depth + 0.008 * sin(_phase * 0.31)
	position = Vector3(at.x, y, at.y)
	# Blick: beim Schwimmen in Richtung des Ziels, beim Stehen bachaufwärts (gegen die Strömung)
	var look := along * signf(_target_s - _s) if _pause <= 0.0 and absf(_target_s - _s) > 0.05 else -along
	var want := atan2(-look.x, -look.y)
	_yaw = want if delta == 0.0 else lerp_angle(_yaw, want, clampf(delta * 3.0, 0.0, 1.0))
	rotation = Vector3(0.0, _yaw, 0.0)
	var swing := sin(_phase)
	if _tail:
		_tail.rotation.y = swing * (0.42 if _pause <= 0.0 else 0.22)
	_model.rotation.y = -swing * 0.07


func _choose_target() -> void:
	_into_tunnel = _rng.randf() < GameConfig.stream_fish_tunnel_chance
	if _into_tunnel:
		# in den nächsten Tunnel (Anfang oder Ende des Bachs)
		var to_start := _s - _cum[0]
		var to_end := _cum[_cum.size() - 1] - _s
		_target_s = _cum[0] + 0.4 if to_start < to_end else _cum[_cum.size() - 1] - 0.4
	else:
		var reach := _rng.randf_range(0.8, 4.0) * (1.0 if _rng.randf() < 0.5 else -1.0)
		_target_s = clampf(_s + reach, _s_min, _s_max)
	_target_lat = _rng.randf_range(-LANE, LANE)
	_speed = _rng.randf_range(GameConfig.stream_fish_speed.x, GameConfig.stream_fish_speed.y)


## Im Tunnel: eine Weile weg (unsichtbar)
func _go_away() -> void:
	_away = _rng.randf_range(GameConfig.stream_fish_away.x, GameConfig.stream_fish_away.y)
	_into_tunnel = false
	visible = false


## Kommt aus einem der Tunnel wieder heraus (beginnt im Dunkeln)
func _come_back() -> void:
	var from_start := _rng.randf() < 0.5
	_s = _cum[0] + 0.4 if from_start else _cum[_cum.size() - 1] - 0.4
	_lat = _rng.randf_range(-LANE, LANE)
	_target_s = _rng.randf_range(_s_min, _s_max)
	_target_lat = _rng.randf_range(-LANE, LANE)
	_speed = _rng.randf_range(GameConfig.stream_fish_speed.x, GameConfig.stream_fish_speed.y)
	_pause = 0.0
	visible = true
	_place(0.0)


func _segment(s: float) -> int:
	for i in range(1, _cum.size()):
		if _cum[i] >= s:
			return i - 1
	return _cum.size() - 2


func _point_at(s: float) -> Vector2:
	s = clampf(s, 0.0, _cum[_cum.size() - 1])
	var i := _segment(s)
	var seg := _cum[i + 1] - _cum[i]
	return _line[i].lerp(_line[i + 1], (s - _cum[i]) / maxf(seg, 0.0001))


func _dir_at(s: float) -> Vector2:
	var i := _segment(clampf(s, 0.0, _cum[_cum.size() - 1]))
	return (_line[i + 1] - _line[i]).normalized()
