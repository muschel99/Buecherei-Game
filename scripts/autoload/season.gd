extends Node
## Jahreszeiten (seit der großen Überarbeitung; Autoload „Season“): Sommer (Aussehen wie bisher), Herbst (Wunsch der
## Entwicklerin: „cozy Herbst“) und seit dem 22.12.2026 Winter (`.scratch/winter/`: dicke Schneedecke, kahle Bäume). Frühling
## kommt später dazu (neuen Eintrag hinten an NAMES und an die Einstellung „gameplay/season“ anhängen, dann hier und in den
## Shadern umsetzen).
##
## Was die Jahreszeit ändert:
## - globaler Shader-Wert `season_autumn` (0 = kein Herbst … 1 = Herbst): Laub draußen färbt sich gold/orange/rot
##   (storybook.gdshaderinc `autumn_leaf`; nur grüne Blätter, nie im Laden), weich überblendet beim Umschalten
## - fallende Blätter und Laub am Boden (AutumnLeaves unter Outside) – nur im Herbst
## - globale Shader-Werte `season_winter` (0 … 1 = Winter) und `snow_cover` (wie viel Schnee liegt, GameConfig.snow_cover_winter):
##   Schnee auf allem, was draußen oben liegt (snow.gdshaderinc, Schnee-Höhenkarte SnowMap), Laubbäume kahl, Blumen ruhen
## - Winterlicht (DayCycle liest `winter`)
## Andere Scripts: `Season.autumn`, `Season.winter` (0–1, weich), `Season.current` ("summer"/"autumn"/"winter"), Signal `changed`.

signal changed(season: String)

## Reihenfolge wie in der Einstellung „Jahreszeit“.
const NAMES: Array[String] = ["summer", "autumn", "winter"]

var current: String = "autumn"
## 0 = kein Herbst, 1 = Herbst (gleitet beim Umschalten in GameConfig.season_blend_time Sekunden)
var autumn: float = 1.0
## 0 = kein Winter, 1 = Winter (gleitet genauso)
var winter: float = 0.0
var _target_autumn := 1.0
var _target_winter := 0.0
## Bis die Schnee-Karte fertig ist (SnowMap), liegt noch kein Schnee – sonst läge er kurz auch unter Dächern (0 … 1, gleitet)
var _snow_gate := 1.0
var _snow_gate_target := 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Settings.setting_changed.connect(_on_setting_changed)
	_push_snow_look()
	_set_season(_season_from_settings(), true)


## Aussehen des Schnees für die Shader (snow.gdshaderinc) aus GameConfig – gilt auch im Hauptmenü
func _push_snow_look() -> void:
	RenderingServer.global_shader_parameter_set(&"snow_color", GameConfig.snow_color)
	RenderingServer.global_shader_parameter_set(&"snow_slope", GameConfig.snow_slope)
	RenderingServer.global_shader_parameter_set(&"snow_sparkle", GameConfig.snow_sparkle)
	RenderingServer.global_shader_parameter_set(&"snow_trodden", GameConfig.snow_trodden)
	RenderingServer.global_shader_parameter_set(&"snow_reach", GameConfig.snow_reach)
	RenderingServer.global_shader_parameter_set(&"snow_map_heights", GameConfig.snow_map_heights)


func is_autumn() -> bool:
	return current == "autumn"


func is_winter() -> bool:
	return current == "winter"


## Wie viel Schnee gerade liegt (0–1). Bis es Schneefall gibt, liegt im Winter immer die volle Decke.
func snow_cover() -> float:
	return winter * GameConfig.snow_cover_winter * _snow_gate


## Schnee zurückhalten, bis die Schnee-Karte aufgenommen ist (SnowMap) …
func hold_snow() -> void:
	_snow_gate = 0.0
	_snow_gate_target = 0.0
	_push()


## … und dann sanft erscheinen lassen.
func release_snow() -> void:
	_snow_gate_target = 1.0


func _season_from_settings() -> String:
	var index := int(Settings.get_value("gameplay/season"))
	return NAMES[clampi(index, 0, NAMES.size() - 1)]


func _on_setting_changed(key: String, _value: Variant) -> void:
	if key == "gameplay/season":
		_set_season(_season_from_settings(), false)


func _set_season(season: String, instant: bool) -> void:
	current = season
	_target_autumn = 1.0 if season == "autumn" else 0.0
	_target_winter = 1.0 if season == "winter" else 0.0
	if instant:
		autumn = _target_autumn
		winter = _target_winter
	_push()
	changed.emit(current)


func _process(delta: float) -> void:
	if is_equal_approx(autumn, _target_autumn) and is_equal_approx(winter, _target_winter) \
			and is_equal_approx(_snow_gate, _snow_gate_target):
		return
	var step := delta / maxf(GameConfig.season_blend_time, 0.01)
	autumn = move_toward(autumn, _target_autumn, step)
	winter = move_toward(winter, _target_winter, step)
	_snow_gate = move_toward(_snow_gate, _snow_gate_target, delta * 2.5)
	_push()


func _push() -> void:
	RenderingServer.global_shader_parameter_set(&"season_autumn", autumn)
	RenderingServer.global_shader_parameter_set(&"season_winter", winter)
	RenderingServer.global_shader_parameter_set(&"snow_cover", snow_cover())
