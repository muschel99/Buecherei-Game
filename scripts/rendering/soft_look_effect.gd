@tool
class_name SoftLookEffect
extends CompositorEffect
## Bildstil „Weich“ (Design-Runde, Wunsch der Entwicklerin: statt Aquarell etwas Schöneres): warme, leicht angehobene
## Tiefen, sanfte Wärme, warme dunklere Ecken und feine Körnung wie Fotopapier – ein Rechenschritt auf der Grafikkarte
## (assets/shaders/soft/soft_look.glsl), nach allen festen und durchsichtigen Dingen, vor Belichtung und Leuchten.
## Das weiche Leuchten und die Unschärfe in der Ferne stellt ImageStyle an der Umgebung ein.
## Ein- und ausschalten: ImageStyle (Einstellung „Bildstil“); Werte: GameConfig, Abschnitt „Bildstil Weich“.
## Ohne Grafikkarten-Zugriff (z. B. headless) tut der Filter nichts.

const SHADER := preload("res://assets/shaders/soft/soft_look.glsl")

@export var vignette := 0.35
@export var vignette_start := 0.45
@export var vignette_color := Color(0.62, 0.5, 0.42)
@export var grain := 0.03
@export var lift := 0.02
@export var lift_color := Color(1.0, 0.85, 0.7)
@export var saturation := 1.0
@export var warmth := 0.3

var _rd: RenderingDevice
var _shader := RID()
var _pipeline := RID()


func _init() -> void:
	effect_callback_type = EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	enabled = false
	RenderingServer.call_on_render_thread(_initialize)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _rd and _shader.is_valid():
		_rd.free_rid(_shader)  # die Pipeline gehört zum Shader und geht mit


## Übernimmt die Werte aus GameConfig (Hauptthread; der Render-Thread liest sie).
func apply_config() -> void:
	vignette = GameConfig.soft_vignette
	vignette_start = GameConfig.soft_vignette_start
	vignette_color = GameConfig.soft_vignette_color
	grain = GameConfig.soft_grain
	lift = GameConfig.soft_lift
	lift_color = GameConfig.soft_lift_color
	saturation = GameConfig.soft_saturation
	warmth = GameConfig.soft_warmth


func _initialize() -> void:
	_rd = RenderingServer.get_rendering_device()
	if _rd == null:
		return
	_shader = _rd.shader_create_from_spirv(SHADER.get_spirv())
	_pipeline = _rd.compute_pipeline_create(_shader)


func _render_callback(callback_type: int, render_data: RenderData) -> void:
	if _rd == null or not _pipeline.is_valid() or callback_type != EFFECT_CALLBACK_TYPE_POST_TRANSPARENT:
		return
	var buffers := render_data.get_render_scene_buffers() as RenderSceneBuffersRD
	if buffers == null:
		return
	var size := buffers.get_internal_size()
	if size.x == 0 or size.y == 0:
		return
	var v := vignette_color.srgb_to_linear()
	var l := lift_color.srgb_to_linear()
	var params := PackedFloat32Array([
		size.x, size.y, vignette, vignette_start,
		v.r, v.g, v.b, grain,
		l.r, l.g, l.b, lift,
		float(Time.get_ticks_msec() % 100000) / 1000.0, saturation, warmth, 0.0,
	]).to_byte_array()
	var groups := Vector3i(ceili(size.x / 8.0), ceili(size.y / 8.0), 1)
	for view in buffers.get_view_count():
		var uniform := RDUniform.new()
		uniform.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
		uniform.binding = 0
		uniform.add_id(buffers.get_color_layer(view))
		var uniform_set := UniformSetCacheRD.get_cache(_shader, 0, [uniform])
		var list := _rd.compute_list_begin()
		_rd.compute_list_bind_compute_pipeline(list, _pipeline)
		_rd.compute_list_bind_uniform_set(list, uniform_set, 0)
		_rd.compute_list_set_push_constant(list, params, params.size())
		_rd.compute_list_dispatch(list, groups.x, groups.y, groups.z)
		_rd.compute_list_end()
