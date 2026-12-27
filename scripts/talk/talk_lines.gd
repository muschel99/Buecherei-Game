class_name TalkLines
extends RefCounted
## Sätze für Gespräche (seit Etappe 8) aus data/talk/talk.txt (Aufbau steht oben in der Datei). Abschnitte gruss, wieder,
## plaudern, drinnen, frage, vertraut, tschuess …; Zeilen mit @morgen/@mittag/@abend/@nacht gelten nur zu dieser Tageszeit; bei
## „frage“ folgen Antworten (> Antwort | Satz); „ // “ teilt einen Satz in mehrere Sprechblasen (bubbles). Gelesen wird einmal
## beim ersten Gespräch. Zuletzt Gesagtes kommt eine Weile nicht wieder (pick, RECENT_SHARE).

const PATH := "res://data/talk/talk.txt"
const TIMES := {"morgen": Vector2(5, 11), "mittag": Vector2(11, 17), "abend": Vector2(17, 22), "nacht": Vector2(22, 5)}
## Wetter-Merkmale (seit dem Wetter): ein Satz mit @sonne, @wolken, @regen, @nass, @nebel, @wind oder @trocken gilt nur bei diesem
## Wetter (mehrere Merkmale: alle müssen passen). Gibt es passende Wetter-Sätze, kommt oft einer davon (WEATHER_SHARE) –
## außer bei „trocken“: das schließt nur Regen aus und macht einen Satz nicht zum Wetter-Satz.
## „sonne“ gilt nur bei Tag, „klar“ (klarer Himmel) zu jeder Stunde, z. B. für die Sterne.
## Seit dem Winter dazu: schnee (es schneit gerade), frost (frostig kalt), winter (Jahreszeit Winter) und ohne_schnee (alles außer
## Winter – für Sätze über Blumen, Bänke und warme Sonne). trocken und ohne_schnee werden nicht bevorzugt (passen fast immer).
const WEATHERS := ["sonne", "klar", "wolken", "regen", "nass", "nebel", "wind", "trocken", "regenbogen", "schnee", "frost", "winter",
	"ohne_schnee"]
const NOT_PREFERRED := ["trocken", "ohne_schnee"]
const WEATHER_SHARE := 0.45

static var _sections: Dictionary = {}  # Abschnitt → Array[{text, time, answers: Array[{text, reply}]}]
## Wie Gäste nach einem Genre fragen (data/talk/genre_wishes.txt): Genre → PackedStringArray („einen spannenden Krimi“ …)
const WISHES_PATH := "res://data/talk/genre_wishes.txt"
static var _wishes: Dictionary = {}


static func _load() -> void:
	if not _sections.is_empty():
		return
	var file := FileAccess.open(PATH, FileAccess.READ)
	if file == null:
		return
	var current := ""
	while not file.eof_reached():
		var line := file.get_line().strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue
		if line.begins_with("=="):
			current = line.trim_prefix("==").strip_edges()
			_sections[current] = []
			continue
		if current.is_empty():
			continue
		var entries: Array = _sections[current]
		if line.begins_with(">"):
			if entries.is_empty():
				continue
			var parts := line.trim_prefix(">").split("|", true, 1)
			(entries.back().answers as Array).append({"text": parts[0].strip_edges(),
				"reply": parts[1].strip_edges() if parts.size() > 1 else ""})
			continue
		# Merkmale vorn: Tageszeit (@morgen …) und Wetter (@regen …), auch mehrere hintereinander
		var time := ""
		var weather: Array[String] = []
		while line.begins_with("@"):
			var space := line.find(" ")
			var tag := line.substr(1, space - 1) if space > 0 else line.substr(1)
			line = line.substr(space + 1).strip_edges() if space > 0 else ""
			if WEATHERS.has(tag):
				weather.append(tag)
			else:
				time = tag
		entries.append({"text": line, "time": time, "weather": weather, "answers": []})


## Ein zufälliger Eintrag aus dem Abschnitt, der zur Uhrzeit passt (leer, wenn es keinen gibt).
## Was ein Gast sucht, als Wendung für {wunsch} (z. B. „einen spannenden Krimi“); fehlt das Genre in der Datei: „etwas aus dem
## Bereich Krimi“.
static func genre_wish(genre: GenreData, rng: RandomNumberGenerator) -> String:
	if _wishes.is_empty():
		var file := FileAccess.open(WISHES_PATH, FileAccess.READ)
		while file and not file.eof_reached():
			var line := file.get_line().strip_edges()
			if line.is_empty() or line.begins_with("#") or not line.contains("|"):
				continue
			var parts := line.split("|", true, 1)
			var options := PackedStringArray()
			for option in parts[1].split(";", false):
				if not option.strip_edges().is_empty():
					options.append(option.strip_edges())
			_wishes[parts[0].strip_edges()] = options
	var list: PackedStringArray = _wishes.get(genre.get_id(), PackedStringArray())
	if list.is_empty():
		return "etwas aus dem Bereich %s" % genre.display_name
	return list[rng.randi() % list.size()]


## Ein Satz, der zuletzt gesagt wurde, kommt so lange nicht wieder, bis dieser Anteil des Abschnitts dran war (seit dem
## Test nach 8b: „nicht mehrmals hintereinander dasselbe Gespräch“).
const RECENT_SHARE := 0.75
static var _recent: Dictionary = {}  # Abschnitt → Array[String] (zuletzt gesagte Sätze, der neueste hinten)


static func pick(section: String, hour: float, rng: RandomNumberGenerator) -> Dictionary:
	_load()
	var fitting: Array = []
	var weather_fitting: Array = []
	for entry: Dictionary in _sections.get(section, []):
		var time: String = entry.time
		if not (time.is_empty() or _in_time(time, hour)):
			continue
		var tags: Array = entry.get("weather", [])
		var weather_ok := true
		for tag: String in tags:
			weather_ok = weather_ok and _weather_now(tag)
		if not weather_ok:
			continue
		fitting.append(entry)
		for tag: String in tags:
			if not NOT_PREFERRED.has(tag):
				weather_fitting.append(entry)
				break
	if fitting.is_empty():
		return {}
	# zuletzt Gesagtes auslassen (die letzten RECENT_SHARE der passenden Sätze) – zuerst, damit auch ein einzelner
	# Wetter-Satz nicht gleich wiederkommt
	var recent: Array = _recent.get(section, [])
	var skip := recent.slice(maxi(0, recent.size() - floori(fitting.size() * RECENT_SHARE)))
	var fresh := fitting.filter(func(entry: Dictionary) -> bool: return not skip.has(entry.text))
	var pool := fresh if not fresh.is_empty() else fitting
	# Passt ein Satz zum Wetter, kommt er öfter dran (sonst gingen die wenigen Wetter-Sätze unter)
	var fresh_weather := pool.filter(func(entry: Dictionary) -> bool: return weather_fitting.has(entry))
	if not fresh_weather.is_empty() and rng.randf() < WEATHER_SHARE:
		pool = fresh_weather
	var chosen: Dictionary = pool[rng.randi() % pool.size()]
	recent.erase(chosen.text)
	recent.append(chosen.text)
	if recent.size() > 80:
		recent.pop_front()
	_recent[section] = recent
	return chosen


## Gibt es diesen Abschnitt (mit mindestens einem Satz)?
static func has_section(section: String) -> bool:
	_load()
	return not (_sections.get(section, []) as Array).is_empty()


## Ein Satz kann eine kleine Geschichte über mehrere Sprechblasen sein: „Satz eins // Satz zwei“.
static func bubbles(text: String) -> PackedStringArray:
	var parts := PackedStringArray()
	for part in text.split("//", false):
		if not part.strip_edges().is_empty():
			parts.append(part.strip_edges())
	return parts


## Passt das Wetter-Merkmal zum Wetter gerade?
static func _weather_now(tag: String) -> bool:
	# Jahreszeit (gilt auch ohne Wetter)
	if tag == "winter":
		return Season.is_winter()
	if tag == "ohne_schnee":
		return not Season.is_winter()
	if not GameConfig.weather_enabled:
		return tag in ["klar", "trocken"] or (tag == "sonne" and GameClock.is_between(GameConfig.sky_sunrise, GameConfig.sky_sunset))
	var falling := Weather.is_raining() or Weather.is_snowing()
	match tag:
		"sonne":
			return _weather_now("klar") and GameClock.is_between(GameConfig.sky_sunrise, GameConfig.sky_sunset)
		"klar":
			return not falling and Weather.cover < 0.55 and Weather.fog < 0.4
		"wolken":
			return not falling and Weather.cover >= 0.7
		"regen":
			return Weather.is_raining()
		"nass":
			return not Weather.is_raining() and Weather.wet > 0.35
		"nebel":
			return Weather.fog > 0.4
		"wind":
			return Weather.wind > 0.7 and not Weather.is_raining()
		"trocken":
			return not falling
		"schnee":
			return Weather.is_snowing()
		"frost":
			return Weather.frost > 0.45
		"regenbogen":
			return Weather.rainbow > 0.5 and GameClock.is_between(GameConfig.sky_sunrise, GameConfig.sky_sunset)
	return true


static func _in_time(time: String, hour: float) -> bool:
	var span: Vector2 = TIMES.get(time, Vector2(0, 24))
	if span.x <= span.y:
		return hour >= span.x and hour < span.y
	return hour >= span.x or hour < span.y
