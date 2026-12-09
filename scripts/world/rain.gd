class_name Rain
extends Node3D
## Regentropfen draußen (seit dem Wetter, Autoload Weather): fallen rund um die Kamera (GameConfig.rain_*), so dicht wie
## Weather.rain, bei Wind etwas schräg. Sie enden auf dem Höhenfeld der fallenden Blätter (AutumnLeaves: Boden, Dächer,
## Markisen, Fensterbänke, Treppe – also nie in der Bücherei oder unter einem Dach) und machen dort einen kleinen Spritzer.
## main.gd legt den Knoten unter Outside an.

const DROP_SHADER := preload("res://assets/shaders/rain_drop.gdshader")
const SPLASH_SHADER := preload("res://assets/shaders/rain_splash.gdshader")

var _drops: GPUParticles3D
var _splashes: GPUParticles3D
var _drop_material: ShaderMaterial
var _splash_material: ShaderMaterial
var _process_material: ParticleProcessMaterial
var _leaves: AutumnLeaves
var _ratio := -1.0


func _ready() -> void:
	if GameConfig.rain_count <= 0:
		return
	_build()
	_leaves = get_parent().get_node_or_null("AutumnLeaves") as AutumnLeaves


func _build() -> void:
	var r := GameConfig.rain_radius
	_splashes = GPUParticles3D.new()
	_splashes.name = "Splashes"
	_splashes.amount = maxi(GameConfig.rain_splash_count, 1)
	_splashes.lifetime = 0.28
	_splashes.local_coords = false
	_splashes.emitting = false
	_splashes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var splash_process := ParticleProcessMaterial.new()
	splash_process.gravity = Vector3.ZERO
	splash_process.direction = Vector3.UP
	splash_process.spread = 0.0
	splash_process.initial_velocity_min = 0.0
	splash_process.initial_velocity_max = 0.0
	splash_process.scale_min = 0.7
	splash_process.scale_max = 1.3
	_splashes.process_material = splash_process
	var ring := PlaneMesh.new()
	ring.size = Vector2(0.11, 0.11)
	_splash_material = ShaderMaterial.new()
	_splash_material.shader = SPLASH_SHADER
	ring.material = _splash_material
	_splashes.draw_pass_1 = ring
	_splashes.visibility_aabb = AABB(Vector3(-r - 8.0, -30.0, -r - 8.0), Vector3(2.0 * r + 16.0, 60.0, 2.0 * r + 16.0))
	add_child(_splashes)

	_drops = GPUParticles3D.new()
	_drops.name = "Drops"
	_drops.amount = GameConfig.rain_count
	var fall := GameConfig.rain_height + 6.0
	_drops.lifetime = fall / GameConfig.rain_speed
	_drops.preprocess = _drops.lifetime
	_drops.local_coords = false
	_drops.collision_base_size = 0.02
	_drops.randomness = 1.0
	_drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drops.sub_emitter = NodePath("../Splashes")
	_process_material = ParticleProcessMaterial.new()
	_process_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	_process_material.emission_box_extents = Vector3(r, 0.5, r)
	_process_material.direction = Vector3.DOWN
	_process_material.spread = 2.0
	_process_material.initial_velocity_min = GameConfig.rain_speed * 0.9
	_process_material.initial_velocity_max = GameConfig.rain_speed * 1.1
	_process_material.gravity = Vector3.ZERO
	_process_material.particle_flag_align_y = true
	_process_material.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	_process_material.sub_emitter_mode = ParticleProcessMaterial.SUB_EMITTER_AT_COLLISION
	_process_material.sub_emitter_amount_at_collision = 1
	_drops.process_material = _process_material
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	_drop_material = ShaderMaterial.new()
	_drop_material.shader = DROP_SHADER
	quad.material = _drop_material
	_drops.draw_pass_1 = quad
	_drops.visibility_aabb = AABB(Vector3(-r - 8.0, -30.0, -r - 8.0), Vector3(2.0 * r + 16.0, 60.0, 2.0 * r + 16.0))
	add_child(_drops)
	_drops.position = Vector3(0.0, GameConfig.rain_height, 0.0)
	_apply(0.0)


func _process(_delta: float) -> void:
	if _drops == null:
		return
	var camera := get_viewport().get_camera_3d()
	if camera:
		var at := camera.global_position
		global_position = Vector3(at.x, at.y, at.z)
	var amount := Weather.rain if GameConfig.weather_enabled else 0.0
	if absf(amount - _ratio) > 0.01 or (amount == 0.0 and _ratio != 0.0):
		_apply(amount)
	# Wind: Tropfen fallen etwas schräg (immer aus derselben Richtung wie der Wolkenzug)
	var wind := GameConfig.sky_cloud_wind.normalized() * GameConfig.rain_wind_slant * Weather.wind
	_process_material.direction = Vector3(wind.x, -GameConfig.rain_speed, wind.y).normalized()
	# nachts dunkler (ungeschattet gemalt)
	var light := lerpf(1.0, 0.32, DayCycle.night)
	_drop_material.set_shader_parameter("brightness", light)
	_splash_material.set_shader_parameter("brightness", light)


func _apply(amount: float) -> void:
	_ratio = amount
	var on := amount > 0.01
	_drops.amount_ratio = clampf(amount, 0.0, 1.0)
	_drops.emitting = on
	_drops.visible = on
	_splashes.emitting = false
	_splashes.visible = on
	# Die Tropfen brauchen das Höhenfeld der Blätter (auch im Sommer)
	if _leaves:
		_leaves.ground_needed_by_rain = on
