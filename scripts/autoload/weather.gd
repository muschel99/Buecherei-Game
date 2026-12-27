extends Node
## Wetter (seit dem Auftrag „20 Verbesserungen“ vom 09.12.2026, Autoload „Weather“). Jeder Tag hat sein Wetter – sonnig, heiter,
## wolkig, Schauer oder Regentag, dazu manchmal Wind oder Morgennebel. Gewürfelt wird aus der Nummer des Tages
## (GameConfig.weather_seed): Derselbe Tag hat immer dasselbe Wetter, darum muss nichts gespeichert werden. Wahrscheinlichkeiten
## und alle Stärken stehen in GameConfig (Abschnitt „Wetter“). Einstellung „Wetter“: wechselnd oder immer schön.
##
## Werte für andere Scripts (alle 0–1, weich): cover (Wolkendecke), rain (Regen gerade), wet (Nässe am Boden – trocknet langsam),
## fog (Morgennebel), wind, rainbow (seit der Design-Runde: Regenbogen nach manchen Schauern, sobald der Regen nachlässt;
## DayCycle zeigt ihn nur bei passendem Sonnenstand). Dazu kind (Wetter des Tages: "sunny", "fair", "cloudy", "showers", "rainy").
## Globale Shader-Werte: weather_wet, weather_rain (Pfützen, nasse Steine, Tropfen an den Scheiben), weather_wind (Markisen,
## Pflanzen draußen und Wimpel schwingen stärker), seit dem Winter weather_snow und weather_frost (Schnee glitzert mehr).
## Winter (seit dem 22.12.2026, .scratch/winter): statt Regen leichter Schneefall („snow_showers“) und Schneetage („snowy“) – snow
## (0–1, Flocken: Snowfall) statt rain; klare Tage sind Frosttage (frost 0–1: morgens und nachts, taut in der Sonne). Der liegende
## Schnee (Season) ändert sich mit dem Wetter nicht. Neue Wetterarten nur hinten an KINDS anhängen (Lending speichert die Nummer).
## Signale: changed(kind) bei neuem Tageswetter, rain_changed(raining) wenn Regen einsetzt oder aufhört, snow_changed(snowing) bei
## Schneefall.
## Testtaste F12 (DebugKeys): Wetter durchschalten (wie gewürfelt → sonnig → wolkig → Regen → Regenbogen → Nebel und Wind; im
## Winter wie gewürfelt → sonnig → wolkig → Nebel und Wind → Schneefall).

signal changed(kind: String)
signal rain_changed(raining: bool)
signal snow_changed(snowing: bool)

const KINDS: Array[String] = ["sunny", "fair", "cloudy", "showers", "rainy", "snow_showers", "snowy"]
## Wetterarten mit Schneefall statt Regen
const SNOW_KINDS: Array[String] = ["snow_showers", "snowy"]
## Namen für Menschen (Zettel, Tipps)
const NAMES := {"sunny": "sonnig", "fair": "heiter", "cloudy": "wolkig", "showers": "Schauer", "rainy": "Regen",
	"snow_showers": "leichter Schneefall", "snowy": "Schneetag"}
## Testtaste: so wird durchgeschaltet ("" = wie gewürfelt). Im Winter ohne Regen und Regenbogen (gibt es da nicht), sonst ohne
## Schneefall (test_steps()).
const TEST_STEPS: Array[String] = ["", "sunny", "cloudy", "rainy", "rainbow", "fog", "snowy"]
## Ab so viel Regen gilt es als „es regnet“ (Schirme, Passanten, Tiere).
const RAINING := 0.15
## Ab so viel Schneefall gilt es als „es schneit“ (Passanten, Tiere, Gespräche).
const SNOWING := 0.12

var kind: String = "fair"
var cover := 0.4
var rain := 0.0
var wet := 0.0
var fog := 0.0
var wind := 0.2
var rainbow := 0.0
var snow := 0.0
var frost := 0.0
## Testtaste (DebugKeys): "" = wie gewürfelt
var test_override := ""

var _plan: Dictionary = {}
var _plan_day := -1
var _raining := false
var _snowing := false
var _pushed_wet := -1.0
var _pushed_rain := -1.0
var _pushed_wind := -1.0
var _pushed_snow := -1.0
var _pushed_frost := -1.0
## Regenrauschen (ambience/rain, sobald es eine Aufnahme gibt): lauter mit dem Regen, drinnen gedämpft (DayCycle-Regel:
## Kamera unter -0,25 m = Keller, sonst wie draußen – die Bücherei dämpft der Bus „Ambience“ nicht; darum leiser)
var _rain_player: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameClock.day_started.connect(_on_day_started)
	GameClock.woke_up.connect(_on_woke_up)
	Settings.setting_changed.connect(_on_setting_changed)
	settle()


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	# Spielminuten seit dem letzten Bild (die Uhr läuft je nach Einstellung „Tageslänge“)
	var minutes := delta * GameClock.MINUTES_PER_DAY / (GameClock.day_length_minutes() * 60.0)
	if not GameClock.running:
		minutes = delta * 2.0
	_step(GameClock.minute_of_day(), minutes)
	_push()
	_update_rain_sound(delta)


## Wetter des Tages (gewürfelt; der erste Tag ist heiter).
func kind_for_day(day: int) -> String:
	return String(_plan_for(day).kind)


## Alles sofort auf die Uhrzeit stellen (beim Start, nach dem Schlafen, nach dem Laden, nach der Testtaste): Nässe der letzten
## Stunden nachrechnen, statt sie langsam ansteigen zu lassen.
func settle() -> void:
	_plan_day = -1
	var now := GameClock.minute_of_day()
	var plan := _plan_for(GameClock.day)
	kind = String(plan.kind)
	var targets := _targets(now)
	cover = targets.cover
	fog = targets.fog
	wind = targets.wind
	rain = targets.rain
	snow = targets.snow
	frost = targets.frost
	rainbow = _rainbow_target(now)
	wet = 0.0
	var t := now - 240.0
	while t < now:
		var sample := _targets(maxf(t, 0.0))
		_wet_step(sample.rain, 5.0)
		t += 5.0
	_raining = rain > RAINING
	_snowing = snow > SNOWING
	_push(true)


## Regnet es gerade (genug für Schirme)?
func is_raining() -> bool:
	return rain > RAINING


## Schneit es gerade?
func is_snowing() -> bool:
	return snow > SNOWING


## Wie trüb es ist (0 = klar, 1 = dunkle Regenwolken) – für Laternen und Schaufenster.
func gloom() -> float:
	return clampf(smoothstep(0.55, 0.95, cover) * 0.6 + rain * 0.5 + snow * 0.25, 0.0, 1.0)


## Symbol für das Wetter jetzt: "sun", "sun_cloud", "cloud", "rain", "snow", "fog" (nachts "moon" statt Sonne).
func symbol() -> String:
	if rain > RAINING:
		return "rain"
	if snow > SNOWING:
		return "snow"
	if fog > 0.5:
		return "fog"
	if cover > 0.7:
		return "cloud"
	var night := GameClock.is_between(GameConfig.sky_sunset, GameConfig.sky_sunrise)
	if cover > 0.33:
		return "moon_cloud" if night else "sun_cloud"
	return "moon" if night else "sun"


## Wetter eines Tages in Worten für den Morgenzettel, z. B. „Schauer am Nachmittag“, „sonnig, windig“ oder im Winter „leichter
## Schneefall am Nachmittag“, „klar und frostig“.
func forecast(day: int) -> String:
	var plan := _plan_for(day)
	var text := String(NAMES.get(plan.kind, ""))
	if plan.kind in ["showers", "rainy", "snow_showers"] and not plan.spans.is_empty():
		var hours: Array = []
		for span: Vector4 in plan.spans:
			hours.append(span.x / 60.0)
		hours.sort()  # Tageszeiten der Reihe nach: „morgens und abends“
		text = _rain_words(String(plan.kind), hours)
	if plan.kind in ["sunny", "fair"] and float(GameConfig.weather_frost.get(plan.kind, 0.0)) >= 0.7 and Season.current == "winter":
		text = ("klar" if plan.kind == "sunny" else "heiter") + " und frostig"
	if plan.fog:
		text += ", morgens Nebel"
	if plan.windy:
		text += ", windig"
	return text


func _rain_words(rain_kind: String, hours: Array) -> String:
	var parts: Array[String] = []
	for h: float in hours:
		var part := "morgens" if h < 11.0 else ("mittags" if h < 14.0 else ("nachmittags" if h < 18.0 else "abends"))
		if not parts.has(part):
			parts.append(part)
	if rain_kind == "rainy":
		return "Regentag"
	var word := "leichter Schneefall" if rain_kind == "snow_showers" else "Schauer"
	if parts.size() >= 3:
		return "immer wieder " + word
	return word + " " + " und ".join(parts)


# --- Plan des Tages -------------------------------------------------------------------------------------------------------

func _plan_for(day: int) -> Dictionary:
	if day == _plan_day and not _plan.is_empty():
		return _plan
	var plan := _make_plan(day)
	if day == GameClock.day:
		_plan = plan
		_plan_day = day
	return plan


func _make_plan(day: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([GameConfig.weather_seed, day])
	var season := Season.current
	var plan := {"kind": "fair", "spans": [], "windy": false, "fog": false, "snow": false}
	var chances: Dictionary = GameConfig.weather_chances.get(season, GameConfig.weather_chances.values()[0])
	var roll := rng.randf()
	for k: String in KINDS:
		roll -= float(chances.get(k, 0.0))
		if roll <= 0.0:
			plan.kind = k
			break
	plan.windy = rng.randf() < float(GameConfig.weather_wind_chance.get(season, 0.2))
	plan.fog = rng.randf() < float(GameConfig.weather_fog_chance.get(season, 0.1))
	var spans: Array[Vector4] = []   # Beginn (Minute), Ende (Minute), Stärke, frei
	if plan.kind == "showers":
		for i in rng.randi_range(GameConfig.weather_showers.x, GameConfig.weather_showers.y):
			var start := rng.randf_range(GameConfig.weather_shower_hours.x, GameConfig.weather_shower_hours.y) * 60.0
			var length := rng.randf_range(GameConfig.weather_shower_minutes.x, GameConfig.weather_shower_minutes.y)
			spans.append(Vector4(start, start + length,
				rng.randf_range(GameConfig.weather_shower_strength.x, GameConfig.weather_shower_strength.y), 0.0))
	elif plan.kind == "rainy":
		for span: Vector4 in GameConfig.weather_rainy_spans:
			var start := rng.randf_range(span.x, span.y) * 60.0
			var length := rng.randf_range(span.z, span.w) * 60.0
			spans.append(Vector4(start, minf(start + length, 23.5 * 60.0),
				rng.randf_range(GameConfig.weather_rainy_strength.x, GameConfig.weather_rainy_strength.y), 0.0))
	elif plan.kind == "snow_showers":
		for i in rng.randi_range(GameConfig.weather_snow_showers.x, GameConfig.weather_snow_showers.y):
			var start := rng.randf_range(GameConfig.weather_snow_shower_hours.x, GameConfig.weather_snow_shower_hours.y) * 60.0
			var length := rng.randf_range(GameConfig.weather_snow_shower_minutes.x, GameConfig.weather_snow_shower_minutes.y)
			spans.append(Vector4(start, start + length,
				rng.randf_range(GameConfig.weather_snow_shower_strength.x, GameConfig.weather_snow_shower_strength.y), 0.0))
	elif plan.kind == "snowy":
		for span: Vector4 in GameConfig.weather_snowy_spans:
			var start := rng.randf_range(span.x, span.y) * 60.0
			var length := rng.randf_range(span.z, span.w) * 60.0
			spans.append(Vector4(start, minf(start + length, 23.5 * 60.0),
				rng.randf_range(GameConfig.weather_snowy_strength.x, GameConfig.weather_snowy_strength.y), 0.0))
	plan.spans = spans
	# Erster Tag (Tutorial): heiter, kein Regen, kein Nebel. Einstellung „immer schön“: nie Regen, nie Nebel.
	if day <= 1 or not _changing():
		plan.kind = "sunny" if plan.kind == "sunny" else "fair"
		plan.spans = []
		plan.fog = false
		plan.windy = false
	_apply_test(plan)
	# Schnee fällt statt Regen (Frost, Wolken und Spuren richten sich danach)
	plan.snow = plan.kind in SNOW_KINDS
	return plan


## Testtaste: Wetter fest einstellen.
func _apply_test(plan: Dictionary) -> void:
	match test_override:
		"sunny":
			plan.merge({"kind": "sunny", "spans": [], "fog": false, "windy": false}, true)
		"cloudy":
			plan.merge({"kind": "cloudy", "spans": [], "fog": false, "windy": false}, true)
		"rainy":
			plan.merge({"kind": "rainy", "spans": [Vector4(0.0, 1440.0, 0.9, 0.0)], "fog": false, "windy": true}, true)
		"rainbow":
			# ein Schauer, der vor einer knappen halben Stunde aufgehört hat – die Wolken reißen schon auf (4. Wert 1 = sicher
			# mit Regenbogen)
			var now := GameClock.minute_of_day()
			plan.merge({"kind": "showers", "spans": [Vector4(now - 70.0, now - 28.0, 0.6, 1.0)], "fog": false,
				"windy": false}, true)
		"fog":
			plan.merge({"kind": "cloudy", "spans": [], "fog": true, "windy": true}, true)
		"snowy":
			plan.merge({"kind": "snowy", "spans": [Vector4(0.0, 1440.0, 0.85, 0.0)], "fog": false, "windy": false}, true)


## Regenbogen (0–1) zur Minute des Tages: nach einem Schauer mit Regenbogen (Zufall je Schauer, GameConfig.weather_rainbow_chance)
## ab dem Nachlassen des Regens, nach weather_rainbow_minutes wieder weg.
func _rainbow_target(minute: float) -> float:
	var plan := _plan_for(GameClock.day)
	var best := 0.0
	if plan.get("snow", false):
		return 0.0  # nach Schneefall kein Regenbogen
	for i in plan.spans.size():
		var span: Vector4 = plan.spans[i]
		var roll := float(absi(hash([GameConfig.weather_seed, GameClock.day, i, "rainbow"])) % 1000) / 1000.0
		if span.w < 0.5 and roll >= GameConfig.weather_rainbow_chance:
			continue
		var since := minute - span.y  # Minuten seit dem Ende (negativ: es regnet noch)
		if since < -GameConfig.weather_rain_ramp * 0.5:
			continue
		best = maxf(best, 1.0 - smoothstep(GameConfig.weather_rainbow_minutes.x, GameConfig.weather_rainbow_minutes.y, since))
	return best


func _changing() -> bool:
	return GameConfig.weather_enabled and int(Settings.get_value("gameplay/weather")) == 0


## Zielwerte zur Minute des Tages (ohne Glätten außer den Rampen des Regens).
func _targets(minute: float) -> Dictionary:
	var plan := _plan_for(GameClock.day)
	var snowing: bool = plan.get("snow", false)
	var ramp := maxf(GameConfig.weather_snow_ramp if snowing else GameConfig.weather_rain_ramp, 1.0)
	var r := 0.0
	for span: Vector4 in plan.spans:
		var up := clampf((minute - span.x) / ramp, 0.0, 1.0)
		var down := clampf((span.y - minute) / ramp, 0.0, 1.0)
		r = maxf(r, span.z * smoothstep(0.0, 1.0, minf(up, down)))
	var near_rain := 0.0
	for span: Vector4 in plan.spans:
		# Wolken ziehen schon eine Weile vorher zu und bleiben danach noch
		var before := clampf(1.0 - (span.x - minute) / 50.0, 0.0, 1.0)
		var after := clampf(1.0 - (minute - span.y) / 40.0, 0.0, 1.0)
		near_rain = maxf(near_rain, minf(before, after))
	var base := float(GameConfig.weather_cover.get(plan.kind, 0.4))
	var c := lerpf(base, GameConfig.weather_cover_snow if snowing else GameConfig.weather_cover_rain, near_rain)
	var h := minute / 60.0
	var f := 0.0
	if plan.fog and test_override == "fog":
		f = 1.0  # Testtaste F12: Nebel zu jeder Stunde (sonst sähe man ihn nachmittags nie)
	elif plan.fog:
		f = 1.0 - smoothstep(GameConfig.weather_fog_hours.x, GameConfig.weather_fog_hours.y, h)
		f *= smoothstep(3.0, 5.0, h)
	var w := 1.0 if plan.windy else (0.45 if plan.kind == "rainy" or plan.kind == "snowy" else 0.2)
	return {"cover": c, "rain": 0.0 if snowing else r, "snow": r if snowing else 0.0, "fog": f, "wind": w,
		"frost": _frost_target(plan, h, c, f)}


## Frost (0–1) zur Stunde h: nur im Winter; nachts und morgens am stärksten, in der Sonne taut er (an trüben Tagen nur halb), ab
## dem Abend friert es wieder.
func _frost_target(plan: Dictionary, h: float, c: float, f: float) -> float:
	if Season.winter <= 0.001:
		return 0.0
	var base := maxf(float(GameConfig.weather_frost.get(plan.kind, 0.3)), GameConfig.weather_frost_fog * f)
	var clear := 1.0 - smoothstep(0.5, 0.9, c)
	var thaw := smoothstep(GameConfig.weather_frost_thaw_hours.x, GameConfig.weather_frost_thaw_hours.y, h) * lerpf(0.5, 1.0, clear)
	var night := smoothstep(GameConfig.weather_frost_return_hours.x, GameConfig.weather_frost_return_hours.y, h)
	return base * maxf(1.0 - thaw, night) * Season.winter


func _step(minute: float, minutes: float) -> void:
	var t := _targets(minute)
	cover = move_toward(cover, t.cover, minutes / maxf(GameConfig.weather_cover_minutes, 1.0))
	rain = t.rain
	snow = t.snow
	frost = move_toward(frost, t.frost, minutes / 20.0)
	fog = move_toward(fog, t.fog, minutes / 30.0)
	wind = move_toward(wind, t.wind, minutes / 40.0)
	rainbow = move_toward(rainbow, _rainbow_target(minute), minutes / maxf(GameConfig.weather_rainbow_fade_minutes, 1.0))
	_wet_step(rain, minutes)
	var raining := rain > RAINING
	if raining != _raining:
		_raining = raining
		rain_changed.emit(raining)
	var snowing := snow > SNOWING
	if snowing != _snowing:
		_snowing = snowing
		snow_changed.emit(snowing)
	_update_music()


func _wet_step(r: float, minutes: float) -> void:
	if r > 0.02:
		wet = move_toward(wet, 1.0, minutes * r / maxf(GameConfig.weather_wet_minutes, 1.0))
	else:
		wet = move_toward(wet, 0.0, minutes / maxf(GameConfig.weather_dry_minutes, 1.0))


func _push(force: bool = false) -> void:
	if force or absf(wet - _pushed_wet) > 0.002:
		_pushed_wet = wet
		RenderingServer.global_shader_parameter_set(&"weather_wet", wet)
	if force or absf(rain - _pushed_rain) > 0.002:
		_pushed_rain = rain
		RenderingServer.global_shader_parameter_set(&"weather_rain", rain)
	if force or absf(wind - _pushed_wind) > 0.005:
		_pushed_wind = wind
		RenderingServer.global_shader_parameter_set(&"weather_wind", wind)
	if force or absf(snow - _pushed_snow) > 0.002:
		_pushed_snow = snow
		RenderingServer.global_shader_parameter_set(&"weather_snow", snow)
	if force or absf(frost - _pushed_frost) > 0.005:
		_pushed_frost = frost
		RenderingServer.global_shader_parameter_set(&"weather_frost", frost)


func _update_rain_sound(delta: float) -> void:
	if _rain_player == null:
		if rain <= 0.01 or not Audio.has_sound("ambience/rain"):
			return
		_rain_player = AudioStreamPlayer.new()
		_rain_player.name = "RainSound"
		_rain_player.stream = Audio._looped(Audio.stream("ambience/rain"))
		_rain_player.bus = "Ambience"
		_rain_player.volume_db = -60.0
		add_child(_rain_player)
		_rain_player.play()
	var want := linear_to_db(maxf(rain, 0.0001)) + GameConfig.rain_sound_volume_db
	_rain_player.volume_db = move_toward(_rain_player.volume_db, maxf(want, -60.0), delta * 20.0)


## Musik bei Regen aus music/rain, im Winter aus music/winter (ist ein Ordner leer, spielt Audio weiter die Tagesmusik).
func _update_music() -> void:
	var mood := Audio.get_music_mood()
	if mood != "day" and mood != "rain" and mood != "winter":
		return
	var calm := "winter" if Season.is_winter() and Audio.has_music("winter") else "day"
	var want := "rain" if rain > 0.3 and Audio.has_music("rain") else calm
	if want != mood and (want != "rain" or rain > 0.45):
		Audio.set_music_mood(want)


func _on_day_started(_day: int) -> void:
	_plan_day = -1
	var plan := _plan_for(GameClock.day)
	kind = String(plan.kind)
	changed.emit(kind)


func _on_woke_up() -> void:
	settle()
	changed.emit(kind)


func _on_setting_changed(key: String, _value: Variant) -> void:
	if key == "gameplay/weather" or key == "gameplay/season":
		# Testwetter, das es in der neuen Jahreszeit nicht gibt (Schneefall im Sommer, Regen im Winter), wieder auf „wie gewürfelt“
		if not test_steps().has(test_override):
			test_override = ""
		_plan_day = -1
		settle()
		changed.emit(kind)


## Wetter der Testtaste zur Jahreszeit: im Winter wie gewürfelt → sonnig → wolkig → Nebel → Schneefall, sonst wie bisher ohne
## Schneefall.
func test_steps() -> Array[String]:
	var skip: Array = ["rainy", "rainbow"] if Season.is_winter() else ["snowy"]
	var result: Array[String] = []
	for step in TEST_STEPS:
		if not skip.has(step):
			result.append(step)
	return result


## Testtaste: nächste Wetter-Einstellung. Liefert den Namen für die Meldung.
func next_test_step() -> String:
	var steps := test_steps()
	var i := steps.find(test_override)
	test_override = steps[(i + 1) % steps.size()]
	_plan_day = -1
	settle()
	changed.emit(kind)
	return {"": "wie gewürfelt (%s)" % NAMES.get(kind, kind), "sunny": "sonnig", "cloudy": "wolkig", "rainy": "Regen",
		"rainbow": "Regenbogen nach dem Schauer", "fog": "Nebel und Wind", "snowy": "Schneefall"}[test_override]
