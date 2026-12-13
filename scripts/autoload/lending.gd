extends Node
## Ausleihe der Bücherei (seit Etappe 7, Autoload "Lending"): Schild an der Tür (geöffnet/geschlossen), Leseausweise,
## verliehene Bücher (kommen nach GameConfig.loan_days Tagen über den Rückgabekasten zurück – ist er voll, auf die Theke),
## Gebühren (Wallet.earn) und die Zahlen des Tages (für den Notizzettel um 6 Uhr und die App „Statistik“).
## Wie viele Besucher heute kommen, plant Lending morgens (Tickets über den Tag verteilt); LibraryVisits fragt beim
## Vorbeigehen eines Passanten mit want_visitor(), ob jetzt jemand hereinkommt.
##
## Im Code: Lending.is_open, Lending.set_open(true), Lending.lend(bücher, neu), Lending.today, Lending.history.

signal open_changed(open: bool)
## Die Zahlen des Tages haben sich geändert (Besucher, Ausleihen, Rückgaben, Einnahmen).
signal stats_changed
## Ein Tag ist abgeschlossen (Zahlen des Vortags, für den Notizzettel).
signal day_closed(stats: Dictionary)

const ROOM_GROUP := &"library_room"

var save_key: String = "lending"
## Schild an der Tür: geöffnet (Besucher kommen) oder geschlossen
var is_open: bool = true
## So viele Leseausweise gibt es schon
var cards: int = 0
## Ausweise mit Stempelkarte (seit Etappe 8): Kennung → {"name", "stamps" (0 bis stamp_card_size-1), "visits", "full" (volle
## Karten), "friendship"}. Neue Leser bekommen einen neuen Ausweis, wiederkommende einen vorhandenen.
var readers: Dictionary = {}
## Verliehen: [{books: Array[Book], day: int, minute: float}] – zurück ab diesem Tag und dieser Uhrzeit
var loans: Array[Dictionary] = []
## Zahlen des laufenden Tages: day, visitors, borrowed, returned, cards, income, nothing_found, to_counter
var today: Dictionary = {}
## Abgeschlossene Tage (neueste zuletzt), höchstens HISTORY_DAYS
var history: Array[Dictionary] = []
const HISTORY_DAYS := 60
## Bis zu welchem Tag der Notizzettel schon gezeigt wurde (MorningNote)
var note_shown_day: int = 0

## Heute geplante Besuche (Spielminuten des Tages, aufsteigend) und wie viele gerade da sind
var _tickets: Array[float] = []
var _planned_day := -1
var _inside: Array[Object] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	add_to_group(SaveManager.PERSIST_GROUP)
	add_to_group(&"stat_sources")
	today = _empty_day(GameClock.day)
	GameClock.minute_passed.connect(_on_minute)
	GameClock.day_started.connect(_on_day_started)


# --- Schild ---

func set_open(open: bool) -> void:
	if open == is_open:
		return
	is_open = open
	open_changed.emit(open)
	SaveManager.request_save()


## Kommen gerade Besucher? (Schild auf „Geöffnet“ und Öffnungszeit)
## Besucher kurz anhalten (z. B. während die Maklerin das Haus übergibt) – nicht gespeichert.
var hold_visitors := false


func accepts_visitors() -> bool:
	return is_open and not hold_visitors and GameClock.is_between(GameConfig.library_open_from_hour, GameConfig.library_open_until_hour)


# --- Besuche planen ---

## Soll der Passant, der gerade vor der Bücherei vorbeikommt, hereinkommen? (Ticket fällig, Platz frei)
func want_visitor() -> bool:
	if not accepts_visitors():
		return false
	_plan_day()
	var now := GameClock.minute_of_day()
	# verfallene Tickets (lange niemand vorbeigekommen, z. B. während geschlossen war) weg
	while not _tickets.is_empty() and now - _tickets[0] > GameConfig.visitor_ticket_expiry_hours * 60.0:
		_tickets.pop_front()
	if _tickets.is_empty() or _tickets[0] > now:
		return false
	return visitors_inside() < max_at_once()


## Prüfwerkzeug: so viele Besuche jetzt gleich fällig.
func debug_add_visits(count: int) -> void:
	_plan_day()
	var now := GameClock.minute_of_day()
	for i in count:
		_tickets.push_front(now)


## Ein Besucher kommt herein (Ticket verbraucht, zählt mit).
func visitor_entered(who: Object) -> void:
	if not _tickets.is_empty():
		_tickets.pop_front()
	if not _inside.has(who):
		_inside.append(who)
	_count("visitors")


func visitor_left(who: Object) -> void:
	_inside.erase(who)


func visitors_inside() -> int:
	_inside = _inside.filter(func(o: Object) -> bool: return is_instance_valid(o))
	return _inside.size()


## Wie „voll“ ist die Bücherei (0–1): Bücher in den Regalen und Sitzplätze.
func fullness() -> float:
	var books := 0
	for shelf in get_tree().get_nodes_in_group(BookStock.SHELF_GROUP):
		if shelf is BookShelf:
			books += (shelf as BookShelf).get_books().size()
	var seats := 0
	var room := find_room()
	if room:
		for seating: Node in room.find_children("*", "Seating", true, false):
			seats += (seating as Seating).get_seats().size()
	var b := clampf(float(books) / GameConfig.visitors_books_for_full, 0.0, 1.0)
	var s := clampf(float(seats) / GameConfig.visitors_seats_for_full, 0.0, 1.0)
	return b * 0.7 + s * 0.3


func max_at_once() -> int:
	return int(round(lerpf(GameConfig.visitors_at_once_start, GameConfig.visitors_at_once_full, fullness())))


## Besuche des Tages über die Öffnungszeit verteilen (einmal am Tag; nach dem Laden nur noch für die restliche Zeit).
func _plan_day() -> void:
	if _planned_day == GameClock.day:
		return
	_planned_day = GameClock.day
	_tickets.clear()
	var start := GameConfig.visitors_per_day_start
	var count := int(round(lerpf(_rng.randi_range(start.x, start.y), GameConfig.visitors_per_day_full, fullness())))
	var from := GameConfig.library_open_from_hour * 60.0
	var to := GameConfig.library_open_until_hour * 60.0 - 20.0
	var now := GameClock.minute_of_day()
	for i in count:
		var t := _rng.randf_range(from, to)
		if t >= now - 10.0:
			_tickets.append(t)
	_tickets.sort()


# --- Ausleihe ---

## Ein Besucher ist an der Theke gestempelt: Bücher sind verliehen, Gebühren gehen ins Portemonnaie. Liefert die Einnahme.
func lend(books: Array[Book], new_card: bool, extra_days: int = 0) -> int:
	var income := books.size() * GameConfig.book_lend_fee
	if new_card:
		cards += 1
		income += GameConfig.library_card_fee
		_count("cards")
	if not books.is_empty():
		var days := _rng.randi_range(GameConfig.loan_days.x, GameConfig.loan_days.y) + extra_days
		loans.append({"books": books.duplicate(), "day": GameClock.day + days, "minute": _rng.randf_range(0.0, 1439.0)})
		_count("borrowed", books.size())
	if income > 0:
		Wallet.earn(income, "Ausleihe")
		_count("income", income)
	SaveManager.request_save()
	return income


## Neuer Ausweis mit leerer Stempelkarte; liefert die Kennung. name leer = ausgedachter Name (passend zu female). look = Zufallszahl
## des Aussehens der Person (seit dem Nachtest von Etappe 8: kommt sie wieder, sieht sie genauso aus), female 1/0 (-1 = zufällig).
func new_reader(reader_name: String = "", look: int = 0, female: int = -1) -> String:
	var id := "r%d" % (readers.size() + 1)
	while readers.has(id):
		id += "x"
	if female < 0:
		female = 1 if _rng.randf() < 0.5 else 0
	if reader_name.is_empty():
		reader_name = PersonNames.random_name(female == 1, _rng)
	readers[id] = {"name": reader_name, "stamps": 0, "visits": 0, "full": 0, "friendship": 0,
		"look": look if look != 0 else _rng.randi(), "female": female}
	return id


## Ein vorhandener Ausweis eines Gasts, der wiederkommt (kein Stammgast, nicht gerade unterwegs) – oder leer. Alte Ausweise ohne
## gemerktes Aussehen bekommen eines (Frau/Mann nach dem Vornamen).
func known_reader(busy: Dictionary) -> String:
	var ids := readers.keys().filter(func(id: String) -> bool: return not id.begins_with("stamm_") and not busy.has(id))
	if ids.is_empty():
		return ""
	var id: String = ids[_rng.randi() % ids.size()]
	var info: Dictionary = readers[id]
	if not info.has("look"):
		info.look = hash(str(info.get("name", id)))
		var g: int = PersonNames.gender_of(str(info.get("name", "")))
		info.female = g if g >= 0 else (1 if _rng.randf() < 0.5 else 0)
	return id


## Ausweis mit fester Kennung (Stammgäste); legt ihn an, wenn es ihn noch nicht gibt. Liefert true, wenn er neu ist.
func ensure_reader(id: String, reader_name: String) -> bool:
	if readers.has(id):
		return false
	readers[id] = {"name": reader_name, "stamps": 0, "visits": 0, "full": 0, "friendship": 0}
	return true


## Freundschaft wächst (Gespräch: höchstens einmal am Tag, erfüllter Wunsch: immer). Liefert die neue Stufe.
func add_friendship(id: String, amount: int, once_a_day: String = "") -> int:
	if not readers.has(id):
		return 0
	var info: Dictionary = readers[id]
	if not once_a_day.is_empty():
		if int(info.get(once_a_day, -1)) == GameClock.day:
			return int(info.get("friendship", 0))
		info[once_a_day] = GameClock.day
	info.friendship = mini(int(info.get("friendship", 0)) + amount, GameConfig.friendship_max)
	SaveManager.request_save()
	return int(info.friendship)


func friendship(id: String) -> int:
	return int((readers.get(id, {}) as Dictionary).get("friendship", 0))


## Ein Besucher mehr heute (ein befreundeter Stammgast bringt jemanden mit).
func add_visit_ticket() -> void:
	var at := GameClock.minute_of_day() + _rng.randf_range(10.0, 60.0)
	_tickets.insert(_tickets.bsearch(at), at)


## Ein Stammgast bringt Bücher zurück: die älteste Ausleihe kommt auf die Theke (was nicht passt, ins Lager).
func return_oldest_to_counter() -> int:
	if loans.is_empty():
		return 0
	var loan: Dictionary = loans.pop_front()
	var books: Array[Book] = []
	books.assign(loan.books)
	BookStock.store_books(_put_on_counter(books))
	_count("returned", books.size())
	SaveManager.request_save()
	return books.size()


func reader_info(id: String) -> Dictionary:
	return readers.get(id, {})


## Ausweis eingelesen: ein Stempel auf die Karte. Liefert true, wenn die Karte damit voll ist (Bonus für den Gast:
## Lesezeichen und länger Zeit) – dann beginnt eine neue Karte.
func add_stamp(id: String) -> bool:
	if not readers.has(id):
		return false
	var info: Dictionary = readers[id]
	info.visits = int(info.get("visits", 0)) + 1
	info.stamps = int(info.get("stamps", 0)) + 1
	var full: bool = int(info.stamps) >= GameConfig.stamp_card_size
	if full:
		info.stamps = 0
		info.full = int(info.get("full", 0)) + 1
		_count("bonus")
	SaveManager.request_save()
	return full


## Ist dieser Besucher neu (noch kein Ausweis)? Je mehr Ausweise es gibt, desto seltener.
func roll_new_reader() -> bool:
	var share := maxf(GameConfig.library_new_share_min, 1.0 - float(cards) / GameConfig.library_regulars)
	return _rng.randf() < share


## Jemand ist ohne Buch gegangen (nichts Passendes gefunden).
func nothing_found() -> void:
	_count("nothing_found")


## Zahl der verliehenen Bücher (alle Ausleihen).
func books_on_loan() -> int:
	var n := 0
	for loan in loans:
		n += (loan.books as Array).size()
	return n


# --- Rückgabe ---

func _on_minute(_minute: int) -> void:
	_return_due()


func _return_due() -> void:
	if loans.is_empty():
		return
	var day := GameClock.day
	var now := GameClock.minute_of_day()
	var due: Array[Book] = []
	var keep: Array[Dictionary] = []
	for loan in loans:
		if int(loan.day) < day or (int(loan.day) == day and float(loan.minute) <= now):
			for book: Book in loan.books:
				due.append(book)
		else:
			keep.append(loan)
	if due.is_empty():
		return
	var box := ReturnBox.find(get_tree())
	if box == null:
		return  # (noch) keine Bücherei geladen – später noch einmal
	loans = keep
	var rest := box.add_books(due)
	if not rest.is_empty():
		rest = _put_on_counter(rest)
		if _last_counter_count > 0:
			_count("to_counter", _last_counter_count)
	if not rest.is_empty():
		# Kein Platz mehr (Theke voll): ins Lager
		BookStock.store_books(rest)
	_count("returned", due.size())
	SaveManager.request_save()


var _last_counter_count := 0


## Rückgaben, die nicht mehr in den Kasten passen, landen auf der Theke (flach gestapelt). Liefert, was nicht passt.
func _put_on_counter(books: Array[Book]) -> Array[Book]:
	_last_counter_count = 0
	var room := find_room()
	var counter := get_tree().get_first_node_in_group(&"counters") as Node3D
	if room == null or counter == null or room.loose_books == null:
		return books
	var rest: Array[Book] = []
	for i in books.size():
		var book := books[i]
		# links auf der Platte (rechts steht die Kasse), zwei kleine Stapel
		var local := Vector3(-0.72 + 0.26 * float(i % 2), 1.6, 0.05)
		var from := counter.global_transform * local
		var plan := room.loose_books.find_spot(from, Vector3.DOWN, book, _rng.randf_range(-8.0, 8.0))
		if plan.is_empty() or not plan.get("ok", false):
			rest.append(book)
			continue
		room.loose_books.place(book, plan.transform, plan.support_uid, plan.pose)
		_last_counter_count += 1
	return rest


# --- Tage ---

func _on_day_started(day: int) -> void:
	# Mitternacht: der Vortag ist abgeschlossen – mit seinem Wetter (Nummer in Weather.KINDS + 1, 0 = unbekannt; als
	# Zahl, weil beim Laden alle Werte Zahlen sind), so zeigen alte Zettel das Wetter, das wirklich war
	var done := today.duplicate()
	done.weather = Weather.KINDS.find(Weather.kind_for_day(int(done.day))) + 1
	history.append(done)
	while history.size() > HISTORY_DAYS:
		history.pop_front()
	today = _empty_day(day)
	day_closed.emit(done)
	stats_changed.emit()


func _empty_day(day: int) -> Dictionary:
	return {"day": day, "visitors": 0, "borrowed": 0, "returned": 0, "cards": 0, "income": 0, "nothing_found": 0, "to_counter": 0, "bonus": 0,
		"weather": 0}


func _count(key: String, amount: int = 1) -> void:
	if int(today.get("day", 0)) != GameClock.day:
		today = _empty_day(GameClock.day)
	today[key] = int(today.get(key, 0)) + amount
	Story.count(key, amount)  # die Geschichte wartet manchmal auf verliehene Bücher
	stats_changed.emit()


## Werte für die App „Statistik“ (Kacheln).
func get_stats() -> Array:
	return [
		{"label": "Besucher heute", "value": int(today.get("visitors", 0)), "order": 60},
		{"label": "Heute ausgeliehen", "value": int(today.get("borrowed", 0)), "order": 61},
		{"label": "Gerade verliehen", "value": books_on_loan(), "note": "Bücher", "order": 62},
		{"label": "Leseausweise", "value": cards, "order": 63},
		{"label": "Einnahmen heute", "value": Wallet.format(int(today.get("income", 0))), "order": 64},
	]


## Der Raum der Bücherei (Erdgeschoss).
func find_room() -> Room:
	return get_tree().get_first_node_in_group(ROOM_GROUP) as Room


# --- Speichern und Laden ---

func get_save_data() -> Dictionary:
	var saved_loans := []
	for loan in loans:
		saved_loans.append({"books": Book.list_to_save_data(loan.books), "day": loan.day, "minute": loan.minute})
	# Bücher, die Besucher gerade in der Hand haben: nach dem Laden gleich im Rückgabekasten (Besucher werden nicht gespeichert)
	for node in get_tree().get_nodes_in_group(&"library_visits"):
		var held: Array[Book] = node.call("held_books")
		if not held.is_empty():
			saved_loans.append({"books": Book.list_to_save_data(held), "day": 0, "minute": 0.0})
	return {"open": is_open, "cards": cards, "loans": saved_loans, "today": today, "history": history,
		"note_shown": note_shown_day, "readers": readers}


func load_save_data(data: Dictionary) -> void:
	is_open = bool(data.get("open", true))
	cards = int(data.get("cards", 0))
	note_shown_day = int(data.get("note_shown", 0))
	readers.clear()
	var saved_readers: Variant = data.get("readers", {})
	if saved_readers is Dictionary:
		for id: String in saved_readers:
			var entry: Variant = saved_readers[id]
			if entry is Dictionary:
				readers[id] = {"name": str(entry.get("name", "")), "stamps": int(entry.get("stamps", 0)),
					"visits": int(entry.get("visits", 0)), "full": int(entry.get("full", 0)),
					"friendship": int(entry.get("friendship", 0)), "last_day": int(entry.get("last_day", -1)),
					"talk_day": int(entry.get("talk_day", -1))}
				# Aussehen der Person (seit dem Nachtest von Etappe 8; ältere Ausweise bekommen es in known_reader)
				if entry.has("look"):
					readers[id].look = int(entry.look)
					readers[id].female = int(entry.get("female", -1))
	loans.clear()
	for entry: Variant in data.get("loans", []):
		if entry is Dictionary:
			var books := Book.list_from_save_data(entry.get("books", []))
			if not books.is_empty():
				loans.append({"books": books, "day": int(entry.get("day", 0)), "minute": float(entry.get("minute", 0.0))})
	var saved_today: Variant = data.get("today", {})
	today = _empty_day(GameClock.day)
	if saved_today is Dictionary:
		for key: String in today:
			today[key] = int((saved_today as Dictionary).get(key, today[key]))
	history.clear()
	for entry: Variant in data.get("history", []):
		if entry is Dictionary:
			var day_stats := _empty_day(0)
			for key: String in day_stats:
				day_stats[key] = int((entry as Dictionary).get(key, 0))
			history.append(day_stats)
	_planned_day = -1
	open_changed.emit(is_open)
	stats_changed.emit()
