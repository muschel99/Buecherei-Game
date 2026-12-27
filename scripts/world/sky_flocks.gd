class_name SkyFlocks
extends Node3D
## Vogelschwärme hoch am Himmel (seit der Design-Runde): Ab und zu zieht ein Schwarm über die Stadt – im Herbst meist Zugvögel
## (Gänse) in V-Form mit langsamem Flügelschlag, sonst ein lockerer Schwarm kleiner Vögel, die schnell schlagen und mal gleiten.
## Nur am Tag, nicht bei Regen oder Nebel. Ein Schwarm fliegt weit draußen los und verschwindet weit draußen wieder (aus der
## Ferne werden die Vögel kleiner, bis sie nicht mehr zu sehen sind – niemand erscheint sichtbar). Alle Vögel sind ein
## MultiMesh (ein Zeichenaufruf), der Flügelschlag kommt aus dem Shader (assets/shaders/sky_bird.gdshader).
## Werte: GameConfig, Abschnitt „Vogelschwärme“. Liegt unter „Outside“ (main.gd).

const MAX_BIRDS := 32
## Weg eines Schwarms: so weit vor und hinter der Kamera beginnt und endet er (m); ab fade_begin werden die Vögel kleiner,
## ab fade_end sind sie weg.
const PATH_HALF := 380.0
const FADE_BEGIN := 220.0
const FADE_END := 320.0

var _multimesh: MultiMesh
var _instance: MultiMeshInstance3D
var _rng := RandomNumberGenerator.new()
var _wait := 0.0
var _active := false
var _geese := false
var _origin := Vector3.ZERO
var _direction := Vector3.FORWARD
var _travelled := 0.0
var _speed := 12.0
var _scale := 1.0
## Für Testbilder: der Schwarm bleibt stehen (die Flügel schlagen weiter)
var _hold := false
## Lage jedes Vogels im Schwarm (m, vor = -z) und sein eigenes Wackeln (Phase)
var _offsets: Array[Vector3] = []
var _phases: Array[float] = []


func _ready() -> void:
	_rng.randomize()
	_multimesh = MultiMesh.new()
	_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_multimesh.use_custom_data = true
	_multimesh.mesh = _bird_mesh()
	_multimesh.instance_count = MAX_BIRDS
	_multimesh.visible_instance_count = 0
	_instance = MultiMeshInstance3D.new()
	_instance.name = "Birds"
	_instance.multimesh = _multimesh
	_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = load("res://assets/shaders/sky_bird.gdshader")
	_instance.material_override = material
	# Die Vögel fliegen weit weg: die Grenzen des MultiMesh dürfen nie dazu führen, dass er ausgeblendet wird
	_instance.custom_aabb = AABB(Vector3(-1000, -50, -1000), Vector3(2000, 300, 2000))
	add_child(_instance)
	_wait = _rng.randf_range(GameConfig.sky_flock_first_wait.x, GameConfig.sky_flock_first_wait.y)


func _process(delta: float) -> void:
	if not _active:
		_wait -= delta
		if _wait <= 0.0:
			_wait = _rng.randf_range(GameConfig.sky_flock_interval.x, GameConfig.sky_flock_interval.y)
			if _good_weather():
				var share := GameConfig.sky_flock_geese_share_autumn if Season.is_autumn() else GameConfig.sky_flock_geese_share
				_start(_rng.randf() < share)
		return
	if not _hold:
		_travelled += _speed * delta
	if _travelled > PATH_HALF * 2.0:
		_active = false
		_multimesh.visible_instance_count = 0
		return
	_update_birds()


## Am Tag, ohne Regen, Schneefall und Nebel.
func _good_weather() -> bool:
	if not GameClock.is_between(GameConfig.sky_flock_hours.x, GameConfig.sky_flock_hours.y):
		return false
	if GameConfig.weather_enabled and (Weather.rain > 0.2 or Weather.snow > 0.2 or Weather.fog > 0.4):
		return false
	return get_viewport().get_camera_3d() != null


## Sofort einen Schwarm losschicken (für Testbilder: --flock im Bildwerkzeug). progress: wie weit er schon geflogen ist
## (0 = ganz am Anfang, 0,5 = genau über der Kamera); hold: dort stehen bleiben.
func start_flock(geese: bool, progress: float = 0.0, hold: bool = false) -> void:
	if get_viewport().get_camera_3d() == null:
		return
	_start(geese)
	_hold = hold
	_travelled = PATH_HALF * 2.0 * clampf(progress, 0.0, 1.0)
	_update_birds()


## Neuen Schwarm losschicken: meist ungefähr entlang der Straße (dort sieht man am meisten Himmel), über die Kamera hinweg.
func _start(geese: bool) -> void:
	var camera := get_viewport().get_camera_3d()
	_geese = geese
	_hold = false
	var angle := deg_to_rad(_rng.randf_range(-35.0, 35.0)) + (PI if _rng.randf() < 0.5 else 0.0)
	_direction = Vector3(cos(angle), 0.0, sin(angle))
	var side := Vector3(-_direction.z, 0.0, _direction.x)
	var height := _rng.randf_range(GameConfig.sky_flock_height.x, GameConfig.sky_flock_height.y)
	var center := camera.global_position
	_origin = Vector3(center.x, height, center.z) - _direction * PATH_HALF + side * _rng.randf_range(-25.0, 25.0)
	_travelled = 0.0
	_speed = _rng.randf_range(12.0, 16.0) if _geese else _rng.randf_range(9.0, 12.0)
	_scale = 2.0 if _geese else 0.55
	_offsets.clear()
	_phases.clear()
	var count := _rng.randi_range(7, 13) if _geese else _rng.randi_range(14, MAX_BIRDS)
	for i in count:
		if _geese:
			# V-Form: abwechselnd links und rechts hinter dem Anführer
			var rank := floorf((i + 1) / 2.0)
			var side_sign := 1.0 if i % 2 == 1 else -1.0
			var spacing := 2.4
			_offsets.append(Vector3(side_sign * rank * spacing * 0.75, _rng.randf_range(-0.3, 0.3), rank * spacing)
				+ Vector3(_rng.randf_range(-0.3, 0.3), 0.0, _rng.randf_range(-0.4, 0.4)))
		else:
			_offsets.append(Vector3(_rng.randf_range(-7.0, 7.0), _rng.randf_range(-2.5, 2.5), _rng.randf_range(-9.0, 9.0)))
		_phases.append(_rng.randf())
		# Flügelschlag: Gänse langsam und gleichmäßig, kleine Vögel schnell, manchmal gleitend
		var beats := _rng.randf_range(2.2, 2.8) if _geese else _rng.randf_range(6.0, 9.0)
		var glide := 0.0 if _geese else (1.0 if _rng.randf() < 0.25 else 0.0)
		_multimesh.set_instance_custom_data(i, Color(_phases[i], beats, glide, 0.0))
	_multimesh.visible_instance_count = count
	_active = true
	_update_birds()


func _update_birds() -> void:
	var camera := get_viewport().get_camera_3d()
	var eye := camera.global_position if camera else Vector3.ZERO
	var t := float(Time.get_ticks_msec()) / 1000.0
	var lead := _origin + _direction * _travelled
	var heading := Basis.looking_at(_direction, Vector3.UP)
	for i in _offsets.size():
		var wobble := Vector3(sin(t * 0.7 + _phases[i] * 9.0), sin(t * 1.1 + _phases[i] * 5.0) * 0.6,
			sin(t * 0.5 + _phases[i] * 3.0)) * (0.25 if _geese else 1.2)
		var pos := lead + heading * (_offsets[i] + wobble)
		var fade := 1.0 - smoothstep(FADE_BEGIN, FADE_END, pos.distance_to(eye))
		var s := _scale * maxf(fade, 0.001)
		_multimesh.set_instance_transform(i, Transform3D(heading.scaled(Vector3(s, s, s)), pos))


## Kleine Vogel-Silhouette (vorn = -z): Körper als geschlossene Raute, dazu zwei dünne Flügel (beide Seiten sichtbar).
static func _bird_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nose := Vector3(0, 0, -0.3)
	var tail := Vector3(0, 0, 0.32)
	var left := Vector3(-0.05, 0, 0)
	var right := Vector3(0.05, 0, 0)
	var top := Vector3(0, 0.04, 0)
	var bottom := Vector3(0, -0.04, 0)
	for tri: Array in [[nose, top, left], [nose, right, top], [nose, left, bottom], [nose, bottom, right],
			[tail, left, top], [tail, top, right], [tail, bottom, left], [tail, right, bottom]]:
		for v: Vector3 in tri:
			st.add_vertex(v)
	# Flügel: an der Körpermitte, hinten etwas breiter, Spitzen leicht nach hinten
	for side: float in [-1.0, 1.0]:
		var root_front := Vector3(side * 0.04, 0.0, -0.08)
		var root_back := Vector3(side * 0.04, 0.0, 0.1)
		var tip := Vector3(side * 0.62, 0.0, 0.12)
		var mid := Vector3(side * 0.34, 0.0, -0.04)
		for tri: Array in [[root_front, mid, root_back], [mid, tip, root_back]]:
			for v: Vector3 in tri:
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()
