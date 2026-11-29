class_name Fireflies
extends Node3D
## Glühwürmchen nachts im Garten (seit dem Feinschliff am Garten, Wunsch der Entwicklerin: „nachts möchte ich dort einzelne
## Glühwürmchenschwärme haben“): kleine Schwärme an den Plätzen aus GameConfig.fireflies_swarms (Mitte x/z unter „Outside“,
## Halbmesser). Jedes Glühwürmchen ist ein weiches Lichtpünktchen (assets/shaders/firefly.gdshader), das um seinen Platz schwirrt
## und im eigenen Takt aufglimmt – ein MultiMesh je Schwarm, alles Bewegen rechnet der Shader. Sie erscheinen in der Dämmerung
## sanft (DayCycle.night über GameConfig.fireflies_from) und verlöschen morgens; je Schwarm ein schwaches Licht, das Gras und
## Blätter darunter ein wenig erhellt.

const SHADER := preload("res://assets/shaders/firefly.gdshader")
## Licht je Schwarm: Farbe, Stärke (bei voller Nacht), Reichweite (m)
const LIGHT_COLOR := Color(0.85, 1.0, 0.5)
const LIGHT_ENERGY := 0.07
const LIGHT_RANGE := 1.6

var _material: ShaderMaterial
var _lights: Array[OmniLight3D] = []
var _shown := -1.0


func _ready() -> void:
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = _material
	var rng := RandomNumberGenerator.new()
	rng.seed = 4711
	var k := 0
	for swarm in GameConfig.fireflies_swarms:
		var radius := swarm.z
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = quad
		mm.instance_count = GameConfig.fireflies_per_swarm
		for i in mm.instance_count:
			var a := rng.randf() * TAU
			var r := sqrt(rng.randf()) * radius
			var h := rng.randf_range(GameConfig.fireflies_height.x, GameConfig.fireflies_height.y)
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(cos(a) * r, h, sin(a) * r)))
		var node := MultiMeshInstance3D.new()
		node.name = "Swarm%d" % k
		node.multimesh = mm
		node.position = Vector3(swarm.x, 0.0, swarm.y)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Die Glühwürmchen schwirren über ihre Plätze hinaus (Shader): größerer Kasten fürs Ausblenden außerhalb des Bilds
		node.custom_aabb = AABB(Vector3(-radius - 1.0, -0.5, -radius - 1.0), Vector3(2.0 * radius + 2.0, GameConfig.fireflies_height.y + 1.5,
			2.0 * radius + 2.0))
		add_child(node)
		var light := OmniLight3D.new()
		light.name = "Glow%d" % k
		light.position = Vector3(swarm.x, (GameConfig.fireflies_height.x + GameConfig.fireflies_height.y) / 2.0, swarm.y)
		light.light_color = LIGHT_COLOR
		light.omni_range = LIGHT_RANGE
		light.shadow_enabled = false
		light.light_energy = 0.0
		add_child(light)
		_lights.append(light)
		k += 1
	_update()


func _process(_delta: float) -> void:
	_update()


func _update() -> void:
	var amount := smoothstep(GameConfig.fireflies_from, 1.0, DayCycle.night)
	if absf(amount - _shown) < 0.004:
		return
	_shown = amount
	visible = amount > 0.001
	_material.set_shader_parameter("visible_amount", amount)
	for light in _lights:
		light.light_energy = LIGHT_ENERGY * amount
