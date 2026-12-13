extends Node
## Autoload „Story“: die Geschichte „Das Buch der Torgasse“ (Auftrag der Entwicklerin vom 11.12.2026). Ein Besuch nach dem anderen
## (data/story/chapters.txt – Texte, Bedingungen, Belohnungen; dort steht auch, wie die Datei aufgebaut ist). Hier steht nur der
## Stand: welche Besuche schon waren, welche Seiten im Buch sind, was für den nächsten Besuch noch fehlt (missing) und der
## Merkzettel dazu (note_list, TodoNote zeigt ihn nach den Tutorial-Zetteln). Die Figuren schickt StoryVisits los (scripts/story/).
##
## Neues Spiel: start_new_game(). Ältere Spielstände ohne diesen Eintrag haben keine Geschichte (active = false), dort ist alles
## offen. Testtaste F1 (DebugKeys) ruft den nächsten Besuch sofort – auch in einem alten Spielstand (dann beginnt sie von vorn).

## Stand geändert (Besuch fertig, Seite dazu, Zähler) – Merkzettel und Buch zeigen sich neu
signal changed
## Ein Besuch ist zu Ende erzählt (Kennung)
signal chapter_done(id: String)

const CHAPTERS_PATH := "res://data/story/chapters.txt"
const PAGES_PATH := "res://data/story/pages.txt"
const LOOKS := "res://data/characters/%s.tres"

var save_key: String = "story"
## Läuft die Geschichte in diesem Spielstand?
var active := false
## Kennungen der Besuche, die schon waren
var done: Dictionary = {}
## Seiten im Buch der Torgasse, in der Reihenfolge, in der man sie bekommen hat
var pages: Array[String] = []
## Seiten, die man noch nicht gelesen hat (das Buch schlägt sie zuerst auf)
var unread: Array[String] = []
## Was sonst passiert ist (z. B. "spiegel" = Tuch abgenommen)
var events: Dictionary = {}
## Tag des letzten Besuchs, seitdem verliehene Bücher, alles zusammen seit Beginn (für die letzte Seite)
var last_day := 0
var lent_since := 0
var lent_total := 0
var guests_total := 0
var finished_day := 0
## Kommt gerade jemand? (StoryVisits; nicht gespeichert – nach dem Laden kommt der Besuch einfach noch einmal)
var visiting := false
## Testtaste F1: der nächste Besuch kommt ohne Bedingungen
var force_next := false

var _chapters: Array[Dictionary] = []
var _page_texts: Array[Dictionary] = []
var _note_key := ""


func _ready() -> void:
	add_to_group(SaveManager.PERSIST_GROUP)
	_chapters = load_chapters()
	_page_texts = load_pages()
	GameClock.hour_changed.connect(_on_hour_changed)
	GameClock.day_started.connect(_on_day_started)
	Expansions.changed.connect(_on_expansion_changed)


## Neues Spiel: die Geschichte beginnt von vorn (nach SaveManager.reset_to_start).
func start_new_game() -> void:
	active = true
	done = {}
	pages = []
	unread = []
	events = {}
	last_day = 0
	lent_since = 0
	lent_total = 0
	guests_total = 0
	finished_day = 0
	visiting = false
	force_next = false
	changed.emit()


# --- Besuche ---

func chapters() -> Array[Dictionary]:
	return _chapters


## Der nächste Besuch ({} = die Geschichte ist zu Ende erzählt oder läuft hier nicht).
func next_chapter() -> Dictionary:
	if not active:
		return {}
	for chapter in _chapters:
		if not done.has(chapter.id):
			return chapter
	return {}


func is_finished() -> bool:
	return active and next_chapter().is_empty()


## Darf der nächste Besuch jetzt losgehen?
func is_due() -> bool:
	if visiting or next_chapter().is_empty() or not Tutorial.intro_done:
		return false
	return force_next or (not Tutorial.is_tracking() and missing(next_chapter()).is_empty())


## Was für einen Besuch noch fehlt: [{"id", "text"}] (leer = er kann kommen). Reihenfolge = wie auf dem Merkzettel.
func missing(chapter: Dictionary) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var project := String(chapter.get("done", ""))
	if not project.is_empty() and not Expansions.is_done(project):
		var data := Expansions.find(project)
		match Expansions.state(project):
			Expansions.State.OFFERED:
				list.append({"id": "order_" + project, "text": "„%s“ beauftragen: Tablet, „Lindemann & Co.“" % data.display_name})
			Expansions.State.BUILDING:
				list.append({"id": "build_" + project, "text": "Die Handwerker über Nacht arbeiten lassen"})
	var event := String(chapter.get("event", ""))
	if not event.is_empty() and not events.has(event):
		list.append({"id": "event_" + event, "text": String(chapter.event_text)})
	var lend := int(chapter.get("lend", 0))
	if lend > 0 and lent_since < lend:
		list.append({"id": "lend", "text": "%d Bücher verleihen (%d von %d)" % [lend, lent_since, lend]})
	if not list.is_empty():
		return list
	# erst wenn alles andere erledigt ist: auf den Tag und die Uhrzeit warten
	var first_day := maxi(int(chapter.get("day", 0)), last_day + int(chapter.get("pause", 0)))
	if GameClock.day < first_day:
		list.append({"id": "wait_day", "text": "Einen neuen Tag beginnen"})
	elif not GameClock.is_between(float(chapter.from_hour), float(chapter.until_hour)):
		var evening := float(chapter.from_hour) >= 17.0
		if float(GameClock.hour()) >= float(chapter.until_hour):
			list.append({"id": "wait_day", "text": "Einen neuen Tag beginnen"})
		else:
			list.append({"id": "wait_hour", "text": "Ab %d Uhr %s" % [int(chapter.from_hour),
				"im Garten sein" if chapter.place == "garten" else ("noch da sein" if evening else "da sein")]})
	return list


## Der Besuch ist zu Ende erzählt: Belohnungen verteilen, nächster Besuch.
func complete(id: String) -> void:
	var chapter := find_chapter(id)
	if chapter.is_empty() or done.has(id):
		return
	done[id] = true
	last_day = GameClock.day
	lent_since = 0
	force_next = false
	for project: String in chapter.offers:
		Expansions.offer(project)
		Notice.post(self, "Neu im Tablet: Lindemann & Co.")
	_give_rewards(chapter.rewards)
	var next := next_chapter()
	if next.is_empty():
		finished_day = GameClock.day
	elif not String(next.done).is_empty() and Expansions.state(String(next.done)) == Expansions.State.LOCKED:
		Expansions.offer(String(next.done))  # Reihenfolge in der Datei geändert: nie steckenbleiben
	chapter_done.emit(id)
	_changed()


func find_chapter(id: String) -> Dictionary:
	for chapter in _chapters:
		if chapter.id == id:
			return chapter
	return {}


## Aussehen und Name einer Hauptfigur (data/characters/<figur>.tres).
func look_of(who: String) -> CharacterLook:
	var path := LOOKS % who
	return load(path) as CharacterLook if ResourceLoader.exists(path) else null


func name_of(who: String) -> String:
	var look := look_of(who)
	return look.display_name if look else who.capitalize()


## Testtaste F1: Der nächste Besuch kommt sofort. Liefert den Namen der Figur ("" = keiner mehr übrig oder gerade jemand da).
func force_visit() -> String:
	if not active:
		start_new_game()
	if visiting or next_chapter().is_empty():
		return ""
	# alles erledigen, worauf dieser Besuch warten würde
	var chapter := next_chapter()
	for project: String in [String(chapter.done), "garden" if chapter.place == "garten" else ""]:
		if not project.is_empty():
			Expansions.finish(project)
	if not String(chapter.event).is_empty():
		report(String(chapter.event))
	if chapter.place == "garten" and not GameClock.is_between(float(chapter.from_hour), float(chapter.until_hour)):
		GameClock.advance(fposmod(float(chapter.from_hour) * 60.0 + 30.0 - GameClock.minute_of_day(), GameClock.MINUTES_PER_DAY))
	force_next = true
	return name_of(String(chapter.who))


func _give_rewards(rewards: Array) -> void:
	var genres: Array[String] = []
	var gifts: Array[String] = []
	var facade := 0
	for reward: Dictionary in rewards:
		var value := String(reward.value)
		match String(reward.kind):
			"seite":
				add_page(value)
			"genre":
				if not BookStock.is_genre_unlocked(value):
					BookStock.unlock_genre(value)
					genres.append(Catalog.get_genre(value).display_name)
			"fassade":
				facade += FacadeDesign.unlock_group(value)
			"geschenk":
				var data := Catalog.get_furniture(value)
				if data:
					Inventory.add_furniture(value)
					gifts.append(data.display_name)
			"taler":
				Wallet.earn(int(value), "Geschenk")
	if not genres.is_empty():
		Notice.post(self, "Neue Bücher: %s" % ", ".join(genres))
	if facade > 0:
		Notice.post(self, "Neue Ideen für die Fassade")
	if not gifts.is_empty():
		Notice.post(self, "Im Lager: %s" % ", ".join(gifts))


# --- Zähler und Ereignisse ---

## Etwas ist passiert, worauf ein Besuch wartet (z. B. "spiegel").
func report(event: String) -> void:
	if events.has(event):
		return
	events[event] = true
	_changed()


## Verliehene Bücher und Gäste mitzählen (Lending._count).
func count(key: String, amount: int) -> void:
	if not active or is_finished():
		return
	match key:
		"borrowed":
			lent_since += amount
			lent_total += amount
		"visitors":
			guests_total += amount
		_:
			return
	_changed()


# --- Das Buch der Torgasse ---

func add_page(id: String) -> void:
	if pages.has(id) or page_text(id).is_empty():
		return
	pages.append(id)
	unread.append(id)
	Notice.post(self, "Neue Seite im Buch der Torgasse")
	_changed()


## Alle Seiten zeigen (Testtaste F11).
func unlock_all_pages() -> void:
	for page in all_pages():
		if not pages.has(page.id):
			pages.append(page.id)
	_changed()


## Eine Seite wurde aufgeschlagen.
func mark_read(id: String) -> void:
	if unread.has(id):
		unread.erase(id)
		_changed()


## Wie viele Seiten das Buch einmal hat.
func page_count() -> int:
	return all_pages().size()


## Alle Seiten, die ins Buch gehören (Kennungen mit „_“ am Anfang sind Einzelblätter, z. B. die Striche am Spiegel).
func all_pages() -> Array[Dictionary]:
	return _page_texts.filter(func(page: Dictionary) -> bool: return not String(page.id).begins_with("_"))


## Eine Seite mit ihren Absätzen; {tage}, {buecher}, {gaeste} sind durch die eigenen Zahlen ersetzt.
func page_text(id: String) -> Dictionary:
	for page in _page_texts:
		if page.id == id:
			var filled := page.duplicate(true)
			var numbers := {"tage": finished_day if finished_day > 0 else GameClock.day, "buecher": lent_total, "gaeste": guests_total}
			for i in (filled.paragraphs as Array).size():
				filled.paragraphs[i] = String(filled.paragraphs[i]).format(numbers)
			return filled
	return {}


# --- Merkzettel ---

## Der Merkzettel zur Geschichte ({} = keiner): {"title", "tasks": [{"id", "text", "action", "done"}]}. Erledigtes fällt weg,
## sobald alles erledigt ist, kommt der Besuch.
func note_list() -> Dictionary:
	var chapter := next_chapter()
	if chapter.is_empty() or not Tutorial.intro_done or Tutorial.is_tracking():
		return {}
	var tasks: Array = []
	if visiting:
		tasks.append({"id": "meet", "text": "Im Garten vorbeischauen" if chapter.place == "garten"
			else "Mit %s reden" % name_of(String(chapter.who)), "action": ""})
	else:
		for entry in missing(chapter):
			tasks.append({"id": entry.id, "text": entry.text, "action": ""})
		if tasks.is_empty():
			tasks.append({"id": "arriving", "text": "Gleich kommt jemand vorbei", "action": ""})
	if not unread.is_empty():
		tasks.append({"id": "read", "text": "Neue Seite lesen: im Buch auf der Werkbank", "action": ""})
	return {"title": String(chapter.title), "tasks": tasks}


func set_visiting(on: bool) -> void:
	if visiting == on:
		return
	visiting = on
	_refresh_note()


## Nur melden, wenn sich auf dem Zettel wirklich etwas geändert hat.
func _refresh_note() -> void:
	var key := str(note_list())
	if key == _note_key:
		return
	_note_key = key
	changed.emit()


func _changed() -> void:
	_note_key = str(note_list())
	changed.emit()
	SaveManager.request_save()


func _on_hour_changed(_hour: int) -> void:
	_refresh_note()


func _on_day_started(_day: int) -> void:
	_refresh_note()


func _on_expansion_changed(_id: String) -> void:
	_refresh_note()


# --- Speichern ---

func get_save_data() -> Dictionary:
	return {"active": active, "done": done.keys(), "pages": pages.duplicate(), "unread": unread.duplicate(), "events": events.keys(), "last_day": last_day,
		"lent_since": lent_since, "lent_total": lent_total, "guests_total": guests_total, "finished_day": finished_day}


func load_save_data(data: Dictionary) -> void:
	active = bool(data.get("active", false))
	done = {}
	for id: Variant in data.get("done", []):
		done[str(id)] = true
	pages = []
	for id: Variant in data.get("pages", []):
		pages.append(str(id))
	unread = []
	for id: Variant in data.get("unread", []):
		unread.append(str(id))
	events = {}
	for id: Variant in data.get("events", []):
		events[str(id)] = true
	last_day = int(data.get("last_day", 0))
	lent_since = int(data.get("lent_since", 0))
	lent_total = int(data.get("lent_total", 0))
	guests_total = int(data.get("guests_total", 0))
	finished_day = int(data.get("finished_day", 0))
	visiting = false
	force_next = false
	_changed()


# --- Texte lesen ---

## Besuche aus data/story/chapters.txt: [{id, who, title, day, pause, from_hour, until_hour, lend, done, event, event_text, place,
## guests, offers, rewards: [{kind, value}], lines: [{text, look, answers?: [{text, reply}]}]}].
static func load_chapters() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var chapter: Dictionary = {}
	for raw in FileAccess.get_file_as_string(CHAPTERS_PATH).split("\n"):
		var line := raw.strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue
		if line.begins_with("=="):
			chapter = {"id": line.trim_prefix("==").strip_edges(), "who": "", "title": "", "day": 0, "pause": 0, "from_hour": 9.0,
				"until_hour": 18.0, "lend": 0, "done": "", "event": "", "event_text": "", "place": "", "guests": [] as Array[String],
				"offers": [] as Array[String], "rewards": [], "lines": []}
			list.append(chapter)
			continue
		if chapter.is_empty():
			continue
		var lines: Array = chapter.lines
		if lines.is_empty() and _read_head(chapter, line):
			continue
		if line.begins_with(">"):
			if not lines.is_empty():
				var parts := line.substr(1).split("|")
				var line_before: Dictionary = lines[lines.size() - 1]
				if not line_before.has("answers"):
					line_before.answers = []
				(line_before.answers as Array).append({"text": parts[0].strip_edges(),
					"reply": parts[1].strip_edges() if parts.size() > 1 else ""})
			continue
		var look := ""
		if line.begins_with("@"):
			var cut := line.find(" ")
			look = line.substr(1, cut - 1) if cut > 0 else line.substr(1)
			line = line.substr(cut + 1).strip_edges() if cut > 0 else ""
		if not line.is_empty():
			lines.append({"text": line, "look": look})
	return list


## Eine Zeile aus dem Kopf eines Besuchs („figur: …“); false = das ist schon ein Satz.
static func _read_head(chapter: Dictionary, line: String) -> bool:
	var cut := line.find(":")
	if cut <= 0:
		return false
	var value := line.substr(cut + 1).strip_edges()
	match line.substr(0, cut).strip_edges():
		"figur":
			chapter.who = value
		"titel":
			chapter.title = value
		"tag":
			chapter.day = int(value)
		"pause":
			chapter.pause = int(value)
		"uhr":
			var hours := value.split("-")
			chapter.from_hour = float(hours[0])
			chapter.until_hour = float(hours[1]) if hours.size() > 1 else 24.0
		"verliehen":
			chapter.lend = int(value)
		"fertig":
			chapter.done = value
		"ereignis":
			var parts := value.split("|")
			chapter.event = parts[0].strip_edges()
			chapter.event_text = parts[1].strip_edges() if parts.size() > 1 else ""
		"ort":
			chapter.place = value
		"gaeste":
			for who in value.split(",", false):
				(chapter.guests as Array[String]).append(who.strip_edges())
		"angebot":
			for id in value.split(",", false):
				(chapter.offers as Array[String]).append(id.strip_edges())
		"belohnung":
			for entry in value.split(",", false):
				var parts := entry.strip_edges().split(" ", false)
				if parts.size() == 2:
					(chapter.rewards as Array).append({"kind": parts[0], "value": parts[1]})
		_:
			return false
	return true


## Seiten des Buchs aus data/story/pages.txt: [{id, title, from, picture, paragraphs}].
static func load_pages() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for raw in FileAccess.get_file_as_string(PAGES_PATH).split("\n"):
		var line := raw.strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue
		if line.begins_with("=="):
			var parts := line.trim_prefix("==").split("|")
			list.append({"id": parts[0].strip_edges(), "title": parts[1].strip_edges() if parts.size() > 1 else "",
				"from": parts[2].strip_edges() if parts.size() > 2 else "",
				"picture": parts[3].strip_edges() if parts.size() > 3 else "", "paragraphs": []})
		elif not list.is_empty():
			(list[list.size() - 1].paragraphs as Array).append(line)
	return list
