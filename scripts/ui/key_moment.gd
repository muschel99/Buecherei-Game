class_name KeyMoment
extends CanvasLayer
## Der große Augenblick im Story-Anfang (Wunsch der Entwicklerin: „Schlüssel bekommen mit schönem Geräusch und großem Schlüssel auf
## dem Bildschirm“): Das Bild wird ringsum sanft dunkler, der Schlüssel der Bücherei schwebt an seinem Samtband von oben herein,
## pendelt aus und dreht sich langsam im Licht, dahinter ein warmer Schein und ein paar goldene Funken. Dazu klingt ui/key_get.
## Ein Klick weiter (nächster Satz im Gespräch) steckt ihn ein: Er sinkt nach unten weg. Modell: assets/models/objects/
## library_key.glb (tools/blender/build_storybook_key.py, Ursprung oben am Band), Größe und Pendeln: GameConfig.key_moment_*.
##
## KeyMoment.show_key(irgendein_knoten) zeigt ihn, KeyMoment.dismiss() nimmt ihn wieder weg.

const MODEL := "res://assets/models/objects/library_key.glb"
## Länge des Modells vom Band oben bis zur Spitze (m) und der sichtbare Ausschnitt (Breite zu Höhe)
const MODEL_LENGTH := 0.202
const VIEW_ASPECT := 1.25
const GLOW := Color(1.0, 0.82, 0.48)
const SHADE := Color(0.10, 0.06, 0.03)
const IN_TIME := 0.75
const OUT_TIME := 0.55

static var current: KeyMoment

var _root: Control
var _halo: Halo
var _picture: TextureRect
var _pivot: Node3D
var _time := 0.0
var _leaving := false


static func show_key(sender: Node) -> void:
	if (current and is_instance_valid(current)) or not ResourceLoader.exists(MODEL):
		return
	current = KeyMoment.new()
	sender.get_tree().root.add_child(current)


static func dismiss() -> void:
	if current and is_instance_valid(current):
		current._leave()


func _ready() -> void:
	layer = 55  # unter der Sprechblase (60), über allem anderen
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	Audio.play("ui/key_get", -3.0)
	_root.modulate.a = 0.0
	var drop := _picture.position.y
	_picture.position.y = drop - _picture.size.y
	var tween := create_tween().set_parallel()
	tween.tween_property(_root, "modulate:a", 1.0, 0.35)
	tween.tween_property(_picture, "position:y", drop, IN_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_halo, "strength", 1.0, 0.9).set_delay(0.25)


func _exit_tree() -> void:
	if current == self:
		current = null


func _process(delta: float) -> void:
	_time += delta
	if _pivot == null:
		return
	# pendelt aus (anfangs weit, dann nur noch ein Hauch) und dreht sich dabei langsam hin und her
	var swing := deg_to_rad(GameConfig.key_moment_swing) * (exp(-_time * 0.9) + 0.14)
	_pivot.rotation.z = sin(_time * 2.6) * swing
	_pivot.rotation.y = sin(_time * 0.9 + 0.4) * 0.42


## Einstecken: sinkt nach unten weg, der Schein verlischt.
func _leave() -> void:
	if _leaving:
		return
	_leaving = true
	current = null
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_property(_picture, "position:y", _picture.position.y + _root.size.y * 0.55, OUT_TIME)
	tween.tween_property(_picture, "scale", Vector2.ONE * 0.45, OUT_TIME)
	tween.tween_property(_root, "modulate:a", 0.0, OUT_TIME)
	tween.chain().tween_callback(queue_free)


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var screen := get_viewport().get_visible_rect().size
	_halo = Halo.new()
	_halo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_halo)
	var height := screen.y * GameConfig.key_moment_height
	_picture = TextureRect.new()
	_picture.size = Vector2(height * VIEW_ASPECT, height)
	_picture.position = Vector2((screen.x - _picture.size.x) / 2.0, 0.0)
	_picture.pivot_offset = _picture.size / 2.0
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_picture)
	_halo.center = Vector2(screen.x / 2.0, height * 0.58)
	_halo.radius = height * 0.62
	var view := _make_view(height)
	_root.add_child(view)
	_picture.texture = view.get_texture()


## Kleine Bühne für den Schlüssel: eigenes Licht, durchsichtiger Hintergrund.
func _make_view(height: float) -> SubViewport:
	var view := SubViewport.new()
	view.own_world_3d = true
	view.transparent_bg = true
	# in echten Bildpunkten des Fensters (die Oberfläche rechnet mit 900 Zeilen)
	var factor := get_viewport().get_final_transform().get_scale().y * 1.0
	view.size = Vector2i(Vector2(height * VIEW_ASPECT, height) * clampf(factor, 0.5, 2.0))
	Settings.match_preview_quality(view, true)  # ohne TAA: der Hintergrund ist durchsichtig
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0, 0, 0, 0)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(1.0, 0.9, 0.78)
	environment.ambient_light_energy = 0.7
	# warmer Raum, der sich im Messing spiegelt
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(1.0, 0.86, 0.62)
	sky_material.sky_horizon_color = Color(0.95, 0.74, 0.5)
	sky_material.ground_horizon_color = Color(0.5, 0.33, 0.2)
	sky_material.ground_bottom_color = Color(0.2, 0.12, 0.08)
	var sky := Sky.new()
	sky.sky_material = sky_material
	environment.sky = sky
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	# wie im Spiel (scenes/main.tscn): Glanzlichter werden hell statt gelbgrün
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	environment.tonemap_exposure = 1.3
	var world := WorldEnvironment.new()
	world.environment = environment
	view.add_child(world)
	for light: Array in [[Vector3(-38.0, -32.0, 0.0), Color(1.0, 0.92, 0.8), 1.7, true], [Vector3(-12.0, 48.0, 0.0), Color(1.0, 0.82, 0.66), 0.6, false],
			[Vector3(-25.0, 165.0, 0.0), Color(0.85, 0.9, 1.0), 0.5, false]]:
		var lamp := DirectionalLight3D.new()
		lamp.rotation_degrees = light[0]
		lamp.light_color = light[1]
		lamp.light_energy = light[2]
		lamp.shadow_enabled = light[3]
		lamp.directional_shadow_max_distance = 3.0
		view.add_child(lamp)
	_pivot = Node3D.new()
	view.add_child(_pivot)
	_pivot.add_child((load(MODEL) as PackedScene).instantiate())
	# Das Band kommt von oben ins Bild (nur das untere Stück davon), unter der Spitze bleibt etwas Luft
	var camera := Camera3D.new()
	camera.fov = 22.0
	camera.near = 0.05
	camera.far = 5.0
	var shown := MODEL_LENGTH * 0.88
	var middle := -MODEL_LENGTH * 1.04 + shown / 2.0
	camera.position = Vector3(0.006, middle, shown / 2.0 / tan(deg_to_rad(camera.fov / 2.0)))
	view.add_child(camera)
	return view


## Hintergrund: ringsum dunkler, in der Mitte ein warmer Schein mit weichen, langsam wandernden Strahlen und goldenen Funken.
class Halo extends Control:
	var center := Vector2.ZERO
	var radius := 300.0
	var strength := 0.0
	var _t := 0.0
	var _sparks: Array[Dictionary] = []
	var _glow: GradientTexture2D
	var _hide: GradientTexture2D

	## Weicher runder Verlauf (innen → außen).
	static func _disc(offsets: PackedFloat32Array, colors: PackedColorArray) -> GradientTexture2D:
		var gradient := Gradient.new()
		gradient.offsets = offsets
		gradient.colors = colors
		var disc := GradientTexture2D.new()
		disc.gradient = gradient
		disc.fill = GradientTexture2D.FILL_RADIAL
		disc.fill_from = Vector2(0.5, 0.5)
		disc.fill_to = Vector2(0.5, 0.0)
		disc.width = 256
		disc.height = 256
		return disc

	func _ready() -> void:
		_glow = _disc(PackedFloat32Array([0.0, 0.35, 0.7, 1.0]),
			PackedColorArray([Color(GLOW, 0.75), Color(GLOW, 0.32), Color(GLOW, 0.07), Color(GLOW, 0.0)]))
		_hide = _disc(PackedFloat32Array([0.0, 0.45, 1.0]), PackedColorArray([Color(SHADE, 0.88), Color(SHADE, 0.72), Color(SHADE, 0.0)]))
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		for i in 26:
			_sparks.append({"a": rng.randf() * TAU, "r": rng.randf_range(0.35, 1.15), "speed": rng.randf_range(0.04, 0.12),
				"phase": rng.randf() * TAU, "size": rng.randf_range(2.0, 5.0)})

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(SHADE, 0.62))
		# direkt hinter dem Schlüssel noch einmal dunkler: Das Gesicht der Maklerin schaute sonst durch das Herz
		var dark := radius * 1.25
		draw_texture_rect(_hide, Rect2(center - Vector2(dark, dark), Vector2(dark, dark) * 2.0), false)
		# Strahlen: schmale, weiche Keile, die sich ganz langsam drehen
		for i in 14:
			var a := TAU * i / 14.0 + _t * 0.06 + sin(i * 2.4) * 0.12
			var wide := 0.055 + 0.035 * sin(i * 1.7 + _t * 0.5)
			var far := radius * (1.5 + 0.25 * sin(i * 3.1))
			var points := PackedVector2Array([center, center + Vector2.from_angle(a - wide) * far, center + Vector2.from_angle(a + wide) * far])
			draw_polygon(points, PackedColorArray([Color(GLOW, 0.20 * strength), Color(GLOW, 0.0), Color(GLOW, 0.0)]))
		var r := radius * 1.35 * (1.0 + 0.02 * sin(_t * 1.3))
		draw_texture_rect(_glow, Rect2(center - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1, 1, 1, 0.85 * strength))
		for spark: Dictionary in _sparks:
			var life := fmod(_t * float(spark.speed) * 2.0 + float(spark.phase), 1.0)
			var at := center + Vector2.from_angle(float(spark.a) + _t * float(spark.speed)) * radius * float(spark.r) - Vector2(0, life * radius * 0.22)
			var shine := sin(life * PI) * strength * (0.65 + 0.35 * sin(_t * 5.0 + float(spark.phase)))
			var s := float(spark.size)
			draw_circle(at, s * 2.2, Color(GLOW, 0.14 * shine), true, -1.0, true)
			draw_circle(at, s * 0.7, Color(1.0, 0.95, 0.78, 0.95 * shine), true, -1.0, true)
