class_name Snowfall
extends Node3D
## Schneeflocken draußen (seit dem Winter, Schritt 2 in .scratch/winter; Autoload Weather): fallen rund um die Kamera
## (GameConfig.snowfall_*), so dicht wie Weather.snow, langsam und bei Wind schräg; jede trudelt sacht (snow_flake.gdshader).
## Anders als der Regen entstehen die Flocken überall im Raum um die Kamera (nicht nur oben) und leben nur ein paar Sekunden mit
## weichem Ein- und Ausblenden – so ist auch beim Gehen immer Schnee in der Luft, obwohl die Flocken so langsam fallen.
## Sie enden auf dem Höhenfeld der fallenden Blätter (AutumnLeaves: Boden, Dächer, Markisen, Fensterbänke – also nie in der
## Bücherei oder unter einem Dach). Der liegende Schnee ändert sich dadurch nicht (Season). main.gd legt den Knoten unter Outside an.
## Setzt der Schnee ein oder springt die Kamera weit (Schlafen, Laden, Testbilder), werden die Flocken sofort neu im Raum verteilt
## (restart mit preprocess) – sonst fehlte dort ein paar Sekunden lang der Schnee.

const FLAKE_SHADER := preload("res://assets/shaders/snow_flake.gdshader")
## So lange lebt eine Flocke (s)
const LIFETIME := 6.0
## So weit unter der Kamera beginnt der Raum der Flocken (m)
const BELOW := 1.5

var _flakes: GPUParticles3D
var _flake_material: ShaderMaterial
var _process_material: ParticleProcessMaterial
var _leaves: AutumnLeaves
var _ratio := -1.0
var _last_camera := Vector3.INF


func _ready() -> void:
	if GameConfig.snowfall_count <= 0:
		return
	_build()
	_leaves = get_parent().get_node_or_null("AutumnLeaves") as AutumnLeaves


func _build() -> void:
	var r := GameConfig.snowfall_radius
	var h := GameConfig.snowfall_height
	_flakes = GPUParticles3D.new()
	_flakes.name = "Flakes"
	_flakes.amount = GameConfig.snowfall_count
	_flakes.lifetime = LIFETIME
	_flakes.preprocess = LIFETIME
	_flakes.local_coords = false
	_flakes.collision_base_size = 0.01
	_flakes.randomness = 1.0
	_flakes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_process_material = ParticleProcessMaterial.new()
	_process_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	_process_material.emission_box_extents = Vector3(r, (h + BELOW) * 0.5, r)
	_process_material.direction = Vector3.DOWN
	_process_material.spread = 14.0
	_process_material.initial_velocity_min = GameConfig.snowfall_speed * 0.75
	_process_material.initial_velocity_max = GameConfig.snowfall_speed * 1.25
	_process_material.gravity = Vector3.ZERO
	_process_material.scale_min = GameConfig.snowfall_size.x
	_process_material.scale_max = GameConfig.snowfall_size.y
	# Zufallswinkel: der Shader nimmt ihn als eigene Phase jeder Flocke fürs Trudeln
	_process_material.angle_min = 0.0
	_process_material.angle_max = 360.0
	_process_material.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	_flakes.process_material = _process_material
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	_flake_material = ShaderMaterial.new()
	_flake_material.shader = FLAKE_SHADER
	_flake_material.set_shader_parameter("swirl", GameConfig.snowfall_swirl.x)
	_flake_material.set_shader_parameter("swirl_speed", TAU / maxf(GameConfig.snowfall_swirl.y, 0.1))
	quad.material = _flake_material
	_flakes.draw_pass_1 = quad
	_flakes.visibility_aabb = AABB(Vector3(-r - 8.0, -30.0, -r - 8.0), Vector3(2.0 * r + 16.0, 60.0, 2.0 * r + 16.0))
	add_child(_flakes)
	# Mitte des Raums der Flocken: von BELOW unter bis h über der Kamera
	_flakes.position = Vector3(0.0, (h - BELOW) * 0.5, 0.0)
	_apply(0.0)


func _process(_delta: float) -> void:
	if _flakes == null:
		return
	var camera := get_viewport().get_camera_3d()
	if camera:
		global_position = camera.global_position
		# weit gesprungen: Flocken gleich rund um die neue Stelle verteilen
		if _flakes.emitting and camera.global_position.distance_to(_last_camera) > GameConfig.snowfall_radius * 0.5:
			_flakes.restart()
		_last_camera = camera.global_position
	var amount := Weather.snow if GameConfig.weather_enabled else 0.0
	if absf(amount - _ratio) > 0.01 or (amount == 0.0 and _ratio != 0.0):
		_apply(amount)
	if _ratio <= 0.0:
		return
	# Wind: Flocken treiben schräg (aus derselben Richtung wie der Wolkenzug)
	var wind := GameConfig.sky_cloud_wind.normalized() * GameConfig.snowfall_wind_slant * Weather.wind
	var fall := Vector3(wind.x, -GameConfig.snowfall_speed, wind.y)
	_process_material.direction = fall.normalized()
	_process_material.initial_velocity_min = fall.length() * 0.75
	_process_material.initial_velocity_max = fall.length() * 1.25
	# nachts dunkler (ungeschattet gemalt) – etwas heller als Regen, Schnee wirft das Laternenlicht zurück
	_flake_material.set_shader_parameter("brightness", lerpf(1.0, 0.4, DayCycle.night))


func _apply(amount: float) -> void:
	var was_on := _flakes.emitting
	_ratio = amount
	var on := amount > 0.01
	_flakes.amount_ratio = clampf(amount, 0.0, 1.0)
	_flakes.emitting = on
	_flakes.visible = on
	if on and not was_on:
		_flakes.restart()
	# Die Flocken brauchen das Höhenfeld der Blätter (auch ohne Laub)
	if _leaves:
		_leaves.ground_needed_by_snow = on
