extends Node
## Autoload „Expansions“ (seit der Story „Das Buch der Torgasse“): der Stand der Erweiterungen – Platz vor der Tür, Garten,
## Glasanbau, Holzhäuschen (Datenblätter data/expansions/, ExpansionData). Bei einem neuen Spiel ist alles gesperrt; Frau Lindemann
## bietet nach und nach etwas an (offer, aus data/story/chapters.txt), man gibt es in der Tablet-App „Lindemann & Co.“ in Auftrag
## (order: kostet Taler), über Nacht arbeiten die Handwerker und am Morgen ist es fertig. ExpansionSites baut danach die Sperren in
## der Welt ab; Katalog, Gestaltungsmodus, Gäste, Spaziergänger und Katzen fragen hier nach (is_done, outdoor_open).
##
## Ältere Spielstände (ohne diesen Eintrag) und Prüfwerkzeuge: alles offen. Testtaste F11: unlock_all (wird gespeichert).

## Der Stand einer Erweiterung hat sich geändert (id)
signal changed(id: String)

enum State { LOCKED, OFFERED, BUILDING, DONE }

const FOLDER := "res://data/expansions/"
const NAMES: Array[String] = ["locked", "offered", "building", "done"]

var save_key: String = "expansions"
var _all: Array[ExpansionData] = []
var _states: Dictionary = {}  # id -> State (fehlt = fertig)
var _ready_day: Dictionary = {}  # id -> Tag, an dem sie morgens fertig ist


func _ready() -> void:
	for file_name in ResourceLoader.list_directory(FOLDER):
		if file_name.ends_with(".tres") or file_name.ends_with(".res"):
			var data := load(FOLDER + file_name) as ExpansionData
			if data:
				_all.append(data)
	_all.sort_custom(func(a: ExpansionData, b: ExpansionData) -> bool: return a.order < b.order)
	add_to_group(SaveManager.PERSIST_GROUP)
	GameClock.morning.connect(_on_morning)


func all() -> Array[ExpansionData]:
	return _all


func find(id: String) -> ExpansionData:
	for data in _all:
		if data.id == id:
			return data
	return null


func state(id: String) -> State:
	return int(_states.get(id, State.DONE)) as State


func is_done(id: String) -> bool:
	return state(id) == State.DONE


## Darf man draußen überhaupt etwas aufstellen (vor der Tür oder im Garten)? Vorher gibt es die Abteilung „Draußen“ nicht.
func outdoor_open() -> bool:
	return is_done("terrace") or is_done("garden")


## Neues Spiel: alles gesperrt (nach SaveManager.reset_to_start).
func start_new_game() -> void:
	_ready_day.clear()
	for data in _all:
		_states[data.id] = State.LOCKED


## Frau Lindemann bietet eine Erweiterung an: Sie steht ab jetzt in der App.
func offer(id: String) -> void:
	if state(id) != State.LOCKED:
		return
	_states[id] = State.OFFERED
	_changed(id)


## Warum man sie gerade nicht in Auftrag geben kann (leer = geht).
func order_problem(id: String) -> String:
	var data := find(id)
	if data == null or state(id) != State.OFFERED:
		return "Noch nicht im Angebot"
	if not data.requires.is_empty() and not is_done(data.requires):
		return "Erst: %s" % find(data.requires).display_name
	if not Wallet.can_afford(data.price):
		return "Noch %s sparen" % Wallet.format(data.price - Wallet.money)
	return ""


## In Auftrag geben: bezahlen, die Handwerker kommen in der Nacht (GameConfig.expansion_build_nights).
func order(id: String) -> bool:
	if not order_problem(id).is_empty():
		return false
	var data := find(id)
	if not Wallet.spend(data.price, data.display_name):
		return false
	_states[id] = State.BUILDING
	# vor 6 Uhr beauftragt: die Nacht ist schon fast um – trotzdem noch an diesem Morgen fertig
	var nights := GameConfig.expansion_build_nights
	_ready_day[id] = GameClock.day + (nights - 1 if GameClock.hour() < GameConfig.clock_morning_hour else nights)
	_changed(id)
	return true


func finish(id: String) -> void:
	if is_done(id):
		return
	_states[id] = State.DONE
	_ready_day.erase(id)
	_changed(id)


## Testtaste F11: alles fertig.
func unlock_all() -> void:
	for data in _all:
		finish(data.id)


func _on_morning(day: int) -> void:
	for data in _all:
		if state(data.id) == State.BUILDING and int(_ready_day.get(data.id, 0)) <= day:
			finish(data.id)
			Notice.post(self, "Fertig: %s" % data.display_name)


func _changed(id: String) -> void:
	changed.emit(id)
	SaveManager.request_save()


func get_save_data() -> Dictionary:
	var states := {}
	for data in _all:
		states[data.id] = NAMES[state(data.id)]
	return {"states": states, "ready_day": _ready_day.duplicate()}


func load_save_data(data: Dictionary) -> void:
	_states.clear()
	_ready_day.clear()
	var states: Variant = data.get("states", {})
	if states is Dictionary:
		for id: Variant in states:
			_states[str(id)] = maxi(0, NAMES.find(str(states[id])))
	var days: Variant = data.get("ready_day", {})
	if days is Dictionary:
		for id: Variant in days:
			_ready_day[str(id)] = int(days[id])
