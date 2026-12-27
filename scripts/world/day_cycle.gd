class_name DayCycle
extends Node
## Licht und Himmel über den Tag (seit Etappe 7): Sonne und Mond wandern mit der Uhr (GameClock), Farben von Licht, Himmel
## und Wolken folgen einer Tabelle von Stützpunkten (GameConfig.day_light_keys, dazwischen weich gemischt). Nachts übernimmt
## dasselbe Licht (Knoten "Sun") die Rolle des Mondes – nie zwei Schattenlichter gleichzeitig. Gemalter Himmel:
## assets/shaders/storybook_sky.gdshader (Wolken ziehen mit GameConfig.sky_cloud_wind). Laternen: abends an, morgens aus.
## Das Tageslicht durch die Fenster der Bücherei wird mit dem Tageslicht schwächer.
## Wetter (seit dem Auftrag „20 Verbesserungen“, Autoload Weather): Wolkendecke und Regenwolken im Himmel, bei Bedeckung
## schwächere Sonne, mehr Umgebungslicht, grauerer Himmel und dichterer Dunst; Morgennebel; Wind schiebt die Wolken schneller;
## an trüben Nachmittagen gehen Laternen und Fensterlicht früher an. Später: Jahreszeiten (Sonnenbahn).

const SKY_SHADER := preload("res://assets/shaders/storybook_sky.gdshader")
## Diese Werte werden zwischen den Stützpunkten gemischt.
const KEYS := ["sun_color", "sun_energy", "moon_color", "moon_energy", "ambient_color", "ambient_energy", "sky_top",
	"sky_horizon", "fill_color", "fill_energy", "exposure", "cloud_lit", "cloud_shade", "stars", "window_light"]

## Wie dunkel es gerade ist (0 = Tag … 1 = Nacht; derselbe Wert wie der Shader-Wert night_glow). Für Scripts, die ihn brauchen
## (ShopGlow) – den Shader-Wert bei der Grafikkarte abzufragen bremst das Spiel (Godot: nur im Editor benutzen).
static var night := 0.0

var main: Node3D
var sun: DirectionalLight3D
var sky_fill: DirectionalLight3D
var environment: Environment
var _sky_material: ShaderMaterial
var _cloud_offset := Vector2.ZERO
var _lanterns_lit := -1
## Wie die Laternen gerade geschaltet sind (1 an, 0 aus, -1 noch nie) – für Lichter, die mit ihnen gehen (LightSource.follows_dusk,
## seit der Design-Runde „22 Verbesserungen“: Lichterkette draußen)
static var dusk_lit := -1
var _gloomy_lanterns := false
var _sky_reflect := Color(-1, -1, -1)
var _night_cover := 0.0
var _player: Node3D


func setup(main_node: Node3D, sun_light: DirectionalLight3D, fill_light: DirectionalLight3D, env: Environment) -> void:
	main = main_node
	# neue Spielszene (z. B. nach dem Hauptmenü): Laternen gelten wieder als noch nie geschaltet
	dusk_lit = -1
	sun = sun_light
	sky_fill = fill_light
	environment = env
	_sky_material = ShaderMaterial.new()
	_sky_material.shader = SKY_SHADER
	_sky_material.set_shader_parameter("star_color", GameConfig.star_color)
	_sky_material.set_shader_parameter("star_brightness", GameConfig.star_brightness)
	_sky_material.set_shader_parameter("shooting_period", GameConfig.shooting_star_period)
	_sky_material.set_shader_parameter("shooting_chance", GameConfig.shooting_star_chance)
	_sky_material.set_shader_parameter("cloud_puff", GameConfig.sky_cloud_puff)
	_sky_material.set_shader_parameter("cloud_rim", GameConfig.sky_cloud_rim)
	_sky_material.set_shader_parameter("milky_way", GameConfig.sky_milky_way)
	_sky_material.set_shader_parameter("moon_halo", GameConfig.sky_moon_halo)
	RenderingServer.global_shader_parameter_set(&"night_glow_boost", GameConfig.night_glow_boost)
	var sky := Sky.new()
	sky.sky_material = _sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	environment.sky = sky
	environment.background_mode = Environment.BG_SKY
	_cloud_offset = Vector2(randf() * 50.0, randf() * 50.0)
	apply(0.0)


func _process(delta: float) -> void:
	if sun:
		apply(delta)


## Alles auf die aktuelle Uhrzeit stellen (delta: Wolken ziehen weiter).
func apply(delta: float) -> void:
	var hour := GameClock.minute_of_day() / 60.0
	var v := _values_at(hour)
	_apply_weather(v)
	_apply_winter(v)
	# Sonne: Bahn von Sonnenaufgang (links, vom Laden aus gesehen) über Mittag bis Sonnenuntergang (rechts)
	var sun_up := GameConfig.sky_sunrise
	var sun_down := GameConfig.sky_sunset
	var day_t := (hour - sun_up) / (sun_down - sun_up)
	# im Winter steht die Sonne tiefer
	var sun_el := sin(clampf(day_t, 0.0, 1.0) * PI) * GameConfig.sky_sun_max_elevation \
		* lerpf(1.0, GameConfig.winter_sun_elevation, Season.winter)
	if day_t < 0.0 or day_t > 1.0:
		sun_el = -10.0
	var sun_az := lerpf(GameConfig.sky_sun_azimuth_range.x, GameConfig.sky_sun_azimuth_range.y, clampf(day_t, 0.0, 1.0))
	# Mond: in der Nacht in einem flacheren Bogen über den Himmel
	var night_len := 24.0 - (sun_down - sun_up)
	var night_t := fposmod(hour - sun_down, 24.0) / night_len
	var moon_el := sin(clampf(night_t, 0.0, 1.0) * PI) * GameConfig.sky_moon_max_elevation
	if night_t > 1.0:
		moon_el = -10.0
	var moon_az := lerpf(GameConfig.sky_sun_azimuth_range.x * 0.7, GameConfig.sky_sun_azimuth_range.y * 0.7, clampf(night_t, 0.0, 1.0))
	var to_sun := _direction(sun_el, sun_az)
	var to_moon := _direction(moon_el, moon_az)
	# Ein Licht für beide: tags die Sonne, nachts der Mond (am Horizont jeweils auf fast 0 – kein Sprung)
	var sun_strength := smoothstep(0.0, 9.0, sun_el)
	var moon_strength := smoothstep(0.0, 9.0, moon_el)
	# Sonnenglitzer auf dem Bach (seit der Design-Runde „22 Verbesserungen“, stream_water.gdshader): Richtung zur Sonne und
	# Stärke – nachts, bei Regen, Schneefall, Nebel und dichten Wolken keins
	var glint := sun_strength * smoothstep(2.0, 14.0, sun_el)
	if GameConfig.weather_enabled:
		glint *= (1.0 - clampf((Weather.rain + Weather.snow) * 3.0, 0.0, 1.0)) * (1.0 - smoothstep(0.55, 0.95, Weather.cover)) \
			* (1.0 - clampf(Weather.fog * 1.5, 0.0, 1.0))
	RenderingServer.global_shader_parameter_set(&"sun_glint", Vector4(to_sun.x, to_sun.y, to_sun.z, glint * GameConfig.stream_glint))
	if sun_el > 0.0:
		_point_light(to_sun)
		sun.light_color = v.sun_color
		sun.light_energy = float(v.sun_energy) * sun_strength
	else:
		_point_light(to_moon)
		sun.light_color = v.moon_color
		sun.light_energy = float(v.moon_energy) * moon_strength
	sun.visible = sun.light_energy > 0.005
	environment.ambient_light_color = v.ambient_color
	environment.ambient_light_energy = v.ambient_energy
	environment.tonemap_exposure = v.exposure
	sky_fill.light_color = v.fill_color
	sky_fill.light_energy = v.fill_energy
	_update_haze(v, delta)
	# Himmel
	var gust := clampf((Weather.wind - 0.2) / 0.8, 0.0, 1.0)
	_cloud_offset += GameConfig.sky_cloud_wind * delta * lerpf(1.0, GameConfig.weather_wind_cloud_speed, gust)
	var m := _sky_material
	m.set_shader_parameter("top_color", v.sky_top)
	m.set_shader_parameter("horizon_color", v.sky_horizon)
	m.set_shader_parameter("ground_color", (v.sky_horizon as Color).darkened(0.6))
	# Spiegelbild des Himmels in Pfützen (seit dem Wetter): Farbe am Horizont, mit der Belichtung – nachts dunkel
	var reflect := (v.sky_horizon as Color).lerp(v.sky_top, 0.3) * clampf(float(v.ambient_energy), 0.05, 1.2)
	if not reflect.is_equal_approx(_sky_reflect):
		_sky_reflect = reflect
		RenderingServer.global_shader_parameter_set(&"sky_reflect_color", reflect)
	m.set_shader_parameter("curve", GameConfig.light_sky_curve)
	m.set_shader_parameter("sun_dir", to_sun)
	m.set_shader_parameter("sun_color", v.sun_color)
	m.set_shader_parameter("sun_visible", smoothstep(-3.0, 2.0, sun_el))
	m.set_shader_parameter("moon_dir", to_moon)
	m.set_shader_parameter("moon_visible", smoothstep(-2.0, 3.0, moon_el))
	m.set_shader_parameter("stars", v.stars)
	m.set_shader_parameter("cloud_cover", Weather.cover if GameConfig.weather_enabled else GameConfig.sky_cloud_cover)
	# Schneewolken sind heller als Regenwolken (GameConfig.weather_snow_darkness)
	m.set_shader_parameter("cloud_darkness", maxf(maxf(Weather.rain * GameConfig.weather_rain_darkness,
		Weather.snow * GameConfig.weather_snow_darkness), 0.3 * smoothstep(0.6, 1.0, Weather.cover)))
	m.set_shader_parameter("cloud_offset", _cloud_offset)
	# Regenbogen nach manchen Schauern (Weather.rainbow), nur wenn die Sonne über dem Horizont steht
	var bow := Weather.rainbow if GameConfig.weather_enabled else 0.0
	m.set_shader_parameter("rainbow", bow * smoothstep(1.0, 6.0, sun_el) * GameConfig.sky_rainbow_strength)
	m.set_shader_parameter("cloud_lit", v.cloud_lit)
	m.set_shader_parameter("cloud_shade", v.cloud_shade)
	# Laternen: abends an, morgens aus – an trüben Nachmittagen schon früher (mit etwas Abstand, damit sie nicht flackern)
	var gloom := Weather.gloom()
	if _gloomy_lanterns:
		_gloomy_lanterns = gloom > 0.45 and hour >= 15.0
	else:
		_gloomy_lanterns = gloom > 0.6 and hour >= 15.5
	# im Winter wird es früher dunkel: Laternen gehen früher an
	var on_hour := GameConfig.lanterns_on_hour - GameConfig.winter_lanterns_earlier * Season.winter
	var lit := 1 if GameClock.is_between(on_hour, GameConfig.lanterns_off_hour) or _gloomy_lanterns else 0
	if lit != _lanterns_lit:
		# nacheinander (wie ein Laternenanzünder), nur beim allerersten Mal alle sofort
		var wave := _lanterns_lit != -1
		_lanterns_lit = lit
		if main.has_method("set_street_lanterns"):
			main.call("set_street_lanterns", lit == 1, wave)
		dusk_lit = lit
		for node: Node in get_tree().get_nodes_in_group(LightSource.DUSK_GROUP):
			(node as LightSource).set_on(lit == 1)
	_update_window_light(float(v.window_light))
	# Nacht (seit Testrunde 7b): Licht nur in manchen Fenstern, Tusche des Malfilters nachtblau
	var dark := clampf(1.0 - float(v.window_light), 0.0, 1.0)
	# trüber Nachmittag: in Läden und Häusern geht schon Licht an
	if hour >= 14.0:
		dark = maxf(dark, 0.45 * gloom * smoothstep(14.0, 16.0, hour))
	night = dark
	RenderingServer.global_shader_parameter_set(&"night_glow", dark)
	RenderingServer.global_shader_parameter_set(&"window_lit_share", _lit_share(hour))
	if main.has_method("set_paint_night"):
		main.call("set_paint_night", dark)


## Dunst in der Ferne (seit der Überarbeitung): in der Farbe des Horizonts (mit etwas Sonnenlicht), drinnen fast keiner.
func _update_haze(v: Dictionary, delta: float) -> void:
	if not environment.fog_enabled:
		return
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Node3D
	var inside := _player != null and _player.global_position.y > -0.25
	# bei Schneefall sieht man nicht so weit
	var weather := 1.0 + GameConfig.weather_haze_boost * smoothstep(0.5, 1.0, Weather.cover) \
		+ GameConfig.weather_fog_haze_boost * Weather.fog + GameConfig.weather_snow_haze_boost * Weather.snow
	var target := GameConfig.haze_density * weather * (GameConfig.haze_inside_share if inside else 1.0)
	if delta <= 0.0:
		environment.fog_density = target
	else:
		environment.fog_density = move_toward(environment.fog_density, target,
			GameConfig.haze_density * GameConfig.haze_blend_speed * delta)
	environment.fog_light_color = (v.sky_horizon as Color).lerp(v.sun_color, 0.25)


## Wetter in die Werte der Tabelle mischen: Bei Bedeckung schwächere Sonne (auch der Mond), mehr Umgebungslicht, grauerer
## Himmel und Wolken, weniger Tageslicht durch die Fenster der Bücherei; etwas mehr Belichtung, damit es gemütlich bleibt.
func _apply_weather(v: Dictionary) -> void:
	if not GameConfig.weather_enabled:
		return
	var overcast := smoothstep(0.45, 1.0, Weather.cover)
	var grey := GameConfig.weather_sky_grey * overcast + 0.25 * Weather.fog
	v.sun_energy = float(v.sun_energy) * (1.0 - GameConfig.weather_sun_dim * overcast)
	v.moon_energy = float(v.moon_energy) * (1.0 - 0.6 * overcast)
	v.fill_energy = float(v.fill_energy) * (1.0 + 0.3 * overcast)
	v.ambient_energy = float(v.ambient_energy) * (1.0 + GameConfig.weather_ambient_boost * overcast)
	v.exposure = float(v.exposure) * (1.0 + 0.12 * overcast)
	for key: String in ["sky_top", "sky_horizon", "ambient_color", "cloud_lit"]:
		v[key] = _toward_grey(v[key], grey)
	v.cloud_shade = _toward_grey(v.cloud_shade, grey * 0.6)
	v.window_light = float(v.window_light) * (1.0 - 0.3 * overcast)
	v.stars = float(v.stars) * (1.0 - overcast)


## Winterlicht (seit dem Winter, Season.winter): Sonne, Himmel und Umgebungslicht kühler und klarer, mehr Umgebungslicht (der
## Schnee wirft Licht zurück), etwas weniger Belichtung (sonst strahlt der Schnee zu hell). Werte: GameConfig.winter_*.
func _apply_winter(v: Dictionary) -> void:
	var w := Season.winter
	if w <= 0.0:
		return
	var cool := GameConfig.winter_cool * w
	v.sun_color = _cooler(v.sun_color, cool)
	v.moon_color = _cooler(v.moon_color, cool * 0.5)
	v.fill_color = _cooler(v.fill_color, cool)
	v.ambient_color = _cooler(v.ambient_color, cool)
	v.sky_top = _cooler(v.sky_top, cool * 0.6)
	v.sky_horizon = _cooler(v.sky_horizon, cool * 0.8)
	v.cloud_lit = _cooler(v.cloud_lit, cool * 0.5)
	v.ambient_energy = float(v.ambient_energy) * (1.0 + GameConfig.winter_ambient_boost * w)
	v.exposure = float(v.exposure) * lerpf(1.0, GameConfig.winter_exposure, w)


## Farbe kühler: weniger Rot und Gelb, etwas mehr Blau – gleich hell.
func _cooler(color: Color, amount: float) -> Color:
	var lum := maxf(color.get_luminance(), 0.0001)
	var cool := Color(color.r * 0.86, color.g * 0.97, color.b * 1.12)
	cool = cool * (lum / maxf(cool.get_luminance(), 0.0001))
	return color.lerp(Color(cool.r, cool.g, cool.b, color.a), clampf(amount, 0.0, 1.0))


## Farbe zum Regengrau hin mischen (gleich hell bleiben – nachts bleibt der Himmel dunkel).
func _toward_grey(color: Color, amount: float) -> Color:
	var target := GameConfig.weather_sky_grey_color
	var lum := maxf(target.get_luminance(), 0.01)
	target = Color(target.r, target.g, target.b) * (color.get_luminance() / lum)
	return color.lerp(target, clampf(amount, 0.0, 1.0))


## Anteil der Häuser/Stockwerke mit Licht im Fenster (GameConfig.window_lit_share_by_hour, zwischen den Stunden gemischt).
func _lit_share(hour: float) -> float:
	var table: Array[float] = GameConfig.window_lit_share_by_hour
	var h0 := int(floor(hour)) % 24
	return lerpf(table[h0], table[(h0 + 1) % 24], hour - floor(hour))


## Licht so drehen, dass es aus Richtung "to" einfällt.
func _point_light(to: Vector3) -> void:
	sun.basis = Basis.looking_at(-to, Vector3.UP if absf(to.y) < 0.99 else Vector3.FORWARD)


## Richtung zum Himmelskörper: Höhe über dem Horizont und Richtung in Grad (0 = hinter den Häusern gegenüber der Bücherei,
## positiv = nach rechts vom Laden aus gesehen; wie GameConfig.sun_azimuth).
func _direction(elevation: float, azimuth: float) -> Vector3:
	var el := deg_to_rad(maxf(elevation, -10.0))
	var az := deg_to_rad(azimuth)
	return Vector3(cos(el) * sin(az), sin(el), -cos(el) * cos(az)).normalized()


## Werte der Tabelle zur Uhrzeit (Stützpunkte nach Stunde, über Mitternacht weiter).
func _values_at(hour: float) -> Dictionary:
	var table: Array[Dictionary] = GameConfig.day_light_keys
	var count := table.size()
	# letzter Stützpunkt bis zur Uhrzeit (vor dem ersten: der letzte des Vortags) und der nächste danach
	var bi := count - 1
	for i in count:
		if float(table[i].hour) <= hour:
			bi = i
	var before: Dictionary = table[bi]
	var after: Dictionary = table[(bi + 1) % count]
	var h0 := float(before.hour)
	var h1 := float(after.hour)
	if h1 <= h0:
		h1 += 24.0
	var h := hour if hour >= h0 else hour + 24.0
	var t := smoothstep(0.0, 1.0, clampf((h - h0) / maxf(h1 - h0, 0.001), 0.0, 1.0))
	var out := {}
	for key: String in KEYS:
		var a: Variant = before.get(key)
		var b: Variant = after.get(key)
		if a is Color:
			out[key] = (a as Color).lerp(b, t)
		else:
			out[key] = lerpf(float(a), float(b), t)
	return out


## Tageslicht durch die Fenster der Bücherei mit der Helligkeit draußen.
func _update_window_light(factor: float) -> void:
	for node: Node in get_tree().get_nodes_in_group(RoomOpenings.DAYLIGHT_GROUP):
		var light := node as Light3D
		if light == null:
			continue
		if not light.has_meta("base_energy"):
			light.set_meta("base_energy", light.light_energy)
		light.light_energy = float(light.get_meta("base_energy")) * factor
		light.visible = factor > 0.02
