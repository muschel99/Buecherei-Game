class_name StreetLife
extends Node3D
## Leben auf der Straße (seit Etappe 5a): Passanten, Fahrräder, Autos und der Lieferwagen.
## Knoten "Outside/StreetLife" in der Hauptszene (liegt wie alles unter "Outside" auf
## Gehweg-Höhe). Alle Werte in GameConfig (Abschnitt „Leben auf der Straße“).
##
## Grundregel: Niemand erscheint oder verschwindet sichtbar.
## - Erscheinen und Verschwinden nur an festen Orten außerhalb der Reichweite der Spielfigur
##   (Gruppe Street.TRAFFIC_GROUP: hinter der runden Kurve am geraden Ende, hinter dem Torhaus,
##   an der Tür hinter den Steinbögen der kleinen Gasse gegenüber). Auch beim Start stehen
##   Passanten nur dort (auf den Stücken hinter den unsichtbaren Grenzen).
## - Unsichtbare Grenzen verdecken nichts (Metadaten "see_through").
## - Zusätzlich wird jedes Mal geprüft, ob der Ort gerade im Blickfeld der Kamera liegt
##   (is_visible_spot: im Bild – mit Rand – und nicht von Häusern verdeckt). Wenn ja, wartet das
##   Erscheinen bzw. die Figur geht noch ein Stück weiter (oder wartet am Tor).
## Häuser verdecken die Sicht über ihre Kollision (Ebene "world") oder, wo man nicht hinkommt,
## über einen unsichtbaren Sichtblocker (Ebene "sight_blocker", siehe HouseFacade).
##
## Passanten gehen die Gehwege entlang (StreetPaths, StreetRoute), überqueren manchmal die
## Straße, schauen in Schaufenster (Modegeschäft, Pub, Bücherei: Knoten "WindowSpots" und
## GameConfig.passerby_window_house_types), kommen aus der kleinen Gasse gegenüber oder gehen
## hinein und setzen sich manchmal im Garten am Ende der Gasse neben der Bücherei auf die Bank
## (Sitzplätze der Gruppe SEAT_GROUP, siehe Alley).
## Für den nächsten Schritt (Besucher): Kommt ein Passant an der Bücherei vorbei, ruft er
## passing(passant, "library") – hier kann er später entscheiden, hineinzugehen
## (Signal passing_library, Ort vor der Treppe: StreetPaths.library_entrance()).
##
## Leistung: Alle Figuren entstehen beim Start (Vorrat) und werden nur ein- und ausgeblendet –
## kein Zuckeln beim Erscheinen. Schatten nur in der Nähe (GameConfig.graphics_presets,
## "street_shadow_distance"), weit weg vereinfacht (street_detail_distance).
## Gespeichert wird hier nichts.

## Ein Passant kommt an einem besonderen Ort vorbei (gerade nur "library": vor der Bücherei).
signal passing_library(passerby: Passerby)
## Jemand erscheint bzw. verschwindet (für das Prüfwerkzeug): Passant oder Fahrzeug, Ort (x, z).
signal appeared(who: Node3D, spot: Vector2)
signal vanished(who: Node3D, spot: Vector2)

const GROUP := "street_life"
const OBSTACLE_GROUP := "street_obstacles"
## Sitzplätze für Passanten (SeatPoint mit Metadaten "approach" und "face", siehe Alley).
const SEAT_GROUP := "street_seats"
## So weit (Meter) von den unsichtbaren Grenzen entfernt beginnen die Stücke, auf denen beim
## Start schon Passanten stehen dürfen.
const HIDDEN_MARGIN := 3.0
## So viel Platz (Meter) braucht man beim Überqueren mindestens zu Laternen und Kübeln.
const CROSSING_ROOM := 0.65
## Halbe Breite des Wegs in den Garten (schmal: man geht dicht an der Bank vorbei).
const GARDEN_HALF_WIDTH := 0.3
## … und zwischen Gartenmöbeln (seit Zettel 04 der Oase; das Wegenetz hält schon Abstand)
const GARDEN_FURNITURE_HALF_WIDTH := 0.12
## Abstand der Wege zu Schaufenstern von festen Hindernissen (Körpermitte, m)
const WINDOW_CLEARANCE := 0.45
## Spielfigur: Radius (wie ihre Kollision) und Abstand, den Passanten mindestens halten.
const PLAYER_RADIUS := 0.3
const PLAYER_GAP := 0.03
## Radius eines Kartonstapels vor der Tür (für Passanten).
const BOX_RADIUS := 0.4
## Ebenen, die die Sicht verdecken: world (1) und sight_blocker (8).
const SIGHT_MASK := 1 | 128
## Radius beim Ausmessen der Gehwege (Passant + etwas Luft zur Wand).
const FIT_RADIUS := 0.36
## So viele Figuren mehr im Vorrat, als gleichzeitig unterwegs sind (mehr Abwechslung).
const EXTRA_LOOKS := 4
## Zu zweit unterwegs: so nah dürfen sich die beiden kommen (m, Mitte zu Mitte)
const PAIR_MIN_GAP := 0.24
## So nah kommen sich die Mitten zweier Passanten, die sich an einer Engstelle aneinander vorbeidrücken (seit 6j)
const SQUEEZE_GAP := 0.32

## Spielfigur (für Ausweichen und Bremsen). Die Sichtprüfung nimmt immer die aktive Kamera.
@export var player_path: NodePath

## Gemeinsame Wege (einmal berechnet)
var centerline: StreetRoute
var sidewalks := {}  # Seite (1, -1) -> StreetRoute
var crossing_route: StreetRoute
var road_route: StreetRoute

var _rng := RandomNumberGenerator.new()
var _player: Node3D
var _walkers: Array[Passerby] = []
var _vehicles: Array[StreetVehicle] = []
var _idle_bikes: Array[StreetVehicle] = []
var _idle_cars: Array[StreetVehicle] = []
var _bike_timer := 0.0
var _car_timer := 0.0
var _van: DeliveryVan
var _van_manager: DeliveryManager
var _idle_walkers: Array[Passerby] = []
var _walker_timer := 0.0
## Orte zum Erscheinen: { "kind", "place" ("east", "west", "alley", "opposite_alley"), "pos", "side" }
var _places: Array[Dictionary] = []
## Schaufenster: { "pos", "face", "s", "side" }
var _windows: Array[Dictionary] = []
var _static_obstacles: Array[Dictionary] = []
var _obstacles: Array[Dictionary] = []
var _library_s := 0.0
var _garden_s := 0.0
var _hidden := Vector2.ZERO  # s bis zur Grenze am geraden Ende, s ab der Grenze im Torbogen
var _seats: Array[SeatPoint] = []
## Sitzplätze an der Straße (StreetSeat): { "seat", "pos", "approach", "face", "height", "front", "s", "side" }
var _street_seats: Array[Dictionary] = []
var _crossing := Vector2.ZERO
var _lod_timer := 0.0
## Weiche Zwischenschritte fürs Bild (seit der Überarbeitung, siehe MotionSmoother)
var _smoother := MotionSmoother.new()
var _started := false
## Tiere (seit Etappe 6g): Vögel und Katzen, beim Start angelegt (GameConfig.animals_enabled)
var birds: BirdLife
var cats: CatLife
## Stau-Wächter (seit dem zweiten Nachtest der Überarbeitung): wer feststeckt, dem geht jemand aus dem Weg
var unblock: StreetUnblock
## Anwohner, Türen und Läden (seit Etappe 6i), beim Start angelegt
var homes: StreetHomes
## Besucher der Bücherei (seit Etappe 7)
var library: LibraryVisits


func _ready() -> void:
	add_to_group(GROUP)
	_rng.randomize()
	_player = get_node_or_null(player_path) as Node3D
	centerline = StreetPaths.centerline()
	sidewalks[1] = StreetPaths.sidewalk_route(1)
	sidewalks[-1] = StreetPaths.sidewalk_route(-1)
	crossing_route = StreetPaths.crossing_route()
	road_route = StreetPaths.road_route()
	_crossing = StreetPaths.crossing_range()
	_library_s = centerline.project(StreetPaths.library_entrance()).x
	_garden_s = centerline.project(StreetPaths.library_alley_points()[2]).x
	_hidden = StreetPaths.bound_s()
	# Orte, Schaufenster und Hindernisse erst, wenn alle Nachbarn (Straße, Häuser) fertig sind
	_start.call_deferred()


func _start() -> void:
	_build_pool()
	_build_vehicle_pool()
	for side in [1, -1]:
		_fit_band_to_houses(sidewalks[side], side)
	_collect_places()
	_collect_windows()
	_collect_static_obstacles()
	refresh_seats()
	# noch einmal, wenn die ganze Szene bereit ist (Sitzplätze an der Bücherei entstehen mit der Fassade)
	call_deferred("refresh_seats")
	unblock = StreetUnblock.new(self)
	homes = StreetHomes.new()
	homes.name = "Homes"
	add_child(homes)
	homes.setup(self, _seed + 37 if _seed >= 0 else -1)
	# Besucher der Bücherei (seit Etappe 7)
	library = LibraryVisits.new()
	library.name = "Library"
	add_child(library)
	library.setup(self, _seed + 53 if _seed >= 0 else -1)
	_started = true
	if GameConfig.animals_enabled:
		_start_animals.call_deferred()
	if GameConfig.street_life_enabled:
		_fill_street()


## Vögel und Katzen (seit Etappe 6g) – nach den Sitzplätzen, damit Katzen sie kennen.
func _start_animals() -> void:
	birds = BirdLife.new()
	birds.name = "Birds"
	add_child(birds)
	birds.setup(self)
	cats = CatLife.new()
	cats.name = "Cats"
	add_child(cats)
	cats.setup(self)
	if _seed >= 0:
		birds.seed_random(_seed + 11)
		cats.seed_random(_seed + 23)


## Zufall festlegen (Prüfwerkzeug, Testbilder): gleiche Zahl = gleicher Ablauf.
func seed_random(value: int) -> void:
	_rng.seed = value
	_seed = value


var _seed := -1


## Gleiche Mittellinie (Gehwege, Fahrbahn, Überqueren)? Dann ist lat der Abstand zur Straßenmitte.
func is_centerline(route: StreetRoute) -> bool:
	return route == centerline or route == sidewalks.get(1) or route == sidewalks.get(-1) \
		or route == crossing_route or route == road_route


## Wie belebt die Straße gerade ist (1 = normal). Später kann das von der Tageszeit abhängen
## (Etappe 7): dann hier die Uhrzeit einrechnen – Anzahl und Abstände richten sich danach.
func activity() -> float:
	return maxf(0.0, GameConfig.street_activity * time_activity() * weather_activity())


## Bei Regen und dichtem Schneefall sind weniger Leute unterwegs (seit dem Wetter): 1 = wie immer …
## GameConfig.rain_street_activity bei starkem Regen (snow_street_activity bei dichtem Schneefall).
static func weather_activity() -> float:
	if not GameConfig.weather_enabled:
		return 1.0
	return lerpf(1.0, GameConfig.rain_street_activity, clampf(Weather.rain * 1.4, 0.0, 1.0)) \
		* lerpf(1.0, GameConfig.snow_street_activity, clampf(Weather.snow * 1.4, 0.0, 1.0))


## Nasse Bänke (seit dem Wetter): Nach Regen setzt sich niemand draußen hin, bis es wieder trocken ist. Im Winter liegt Schnee
## auf allen Bänken draußen (seit dem Winter) – dann setzt sich auch niemand.
static func seats_wet() -> bool:
	if Season.winter * GameConfig.snow_cover_winter > 0.5:
		return true
	return GameConfig.weather_enabled and (Weather.wet > GameConfig.rain_wet_seats or Weather.is_raining())


## Wie belebt die Straße zur jetzigen Uhrzeit ist (seit Etappe 7, Kurve GameConfig.street_activity_by_hour: je Stunde ein
## Wert, dazwischen gemischt) – nachts fast leer, nachmittags am meisten.
static func time_activity() -> float:
	var curve: Array[float] = GameConfig.street_activity_by_hour
	if curve.size() < 24 or not GameConfig.day_cycle_enabled:
		return 1.0
	var h := GameClock.minute_of_day() / 60.0
	var i := int(h) % 24
	return lerpf(curve[i], curve[(i + 1) % 24], h - floorf(h))


func _physics_process(delta: float) -> void:
	if not _started or not GameConfig.street_life_enabled:
		return
	_smoother.restore()  # echte Lage zurück, bevor gerechnet wird
	step(delta)
	if GameConfig.smooth_motion:
		_smoother.capture(_smoothed_nodes())


## Weiche Bewegung zwischen den Physik-Schritten (MotionSmoother): in jedem Bild zeigen.
func _process(_delta: float) -> void:
	if _started and GameConfig.smooth_motion:
		_smoother.apply(Engine.get_physics_interpolation_fraction())


## Alles, was sich bewegt: Passanten (auch drinnen), Fahrzeuge, Vögel, Katzen, die Flügel des Gartentors in der Gasse.
func _smoothed_nodes() -> Array:
	var nodes: Array = []
	nodes.append_array(_walkers)
	nodes.append_array(_vehicles)
	if homes:
		nodes.append_array(homes.indoor)
	if birds:
		nodes.append_array(birds.get_birds())
	if cats:
		nodes.append_array(cats.get_cats())
	for gate in get_tree().get_nodes_in_group(AlleyGate.GROUP):
		nodes.append_array((gate as AlleyGate).moving_nodes())   # Flügel des Gartentors (seit Zettel 04b der Oase)
	return nodes


## Ein Schritt für alle (auch vom Prüfwerkzeug aufgerufen, um Zeit vorzuspulen).
func step(delta: float) -> void:
	_collect_obstacles()
	for walker in _walkers:
		walker.step(delta)
	if homes:
		homes.step(delta)
	if library:
		library.step(delta)
	_update_chats(delta)
	_update_street_waves(delta)
	_update_pets(delta)
	for vehicle in _vehicles.duplicate():
		vehicle.step(delta)
	if birds:
		birds.step(delta)
	if cats:
		cats.step(delta)
	if unblock:
		unblock.step(delta)
	# Gartentor in der Gasse (seit Zettel 04b der Oase): geht im selben Takt auf, in dem die Leute gehen (auch beim Vorspulen)
	for gate in get_tree().get_nodes_in_group(AlleyGate.GROUP):
		(gate as AlleyGate).step(delta)
	_spawn_walkers(delta)
	_spawn_vehicles(delta)
	_lod_timer -= delta
	if _lod_timer <= 0.0:
		_lod_timer = 0.3
		_update_detail()


# --- Plaudern (seit Etappe 6c) ---

var _chats: Array[ChatSession] = []
## Zähler fürs Prüfwerkzeug (seit Etappe 6h)
var stat_chats := 0
var stat_handshakes := 0
var stat_seat_chats := 0
var stat_pets := 0
var stat_pairs := 0
var stat_hugs := 0
var stat_together := 0
var stat_waves := 0
## … und wie oft jemand zu einem Gartenmöbel ging (seit Zettel 04 der Oase)
var stat_garden_furniture := 0
var _chat_tried := {}
var _chat_scan := 0.0
var _chat_forget := 60.0


## Laufende Plaudereien weiterführen; ab und zu prüfen, ob sich zwei auf dem Gehweg begegnen.
func _update_chats(delta: float) -> void:
	for session in _chats.duplicate():
		if not session.update(delta):
			_chats.erase(session)
	_chat_forget -= delta
	if _chat_forget <= 0.0:
		_chat_forget = 60.0
		_chat_tried.clear()
	_chat_scan -= delta
	if _chat_scan > 0.0:
		return
	_chat_scan = 0.4
	for i in _walkers.size():
		var w1 := _walkers[i]
		if not _can_chat(w1):
			continue
		for j in range(i + 1, _walkers.size()):
			var w2 := _walkers[j]
			if w1.side != w2.side or not _can_chat(w2):
				continue
			var d := w2.pos - w1.pos
			var dist := d.length()
			if dist > GameConfig.passerby_chat_distance or dist < 0.9:
				continue
			# einander entgegen
			if w1.velocity2.dot(d) <= 0.05 or w2.velocity2.dot(-d) <= 0.05:
				continue
			var key := Vector2i(mini(w1.get_instance_id(), w2.get_instance_id()) % 1000003, maxi(w1.get_instance_id(), w2.get_instance_id()) % 1000003)
			if _chat_tried.has(key):
				continue
			_chat_tried[key] = true
			if _rng.randf() > GameConfig.passerby_chat_chance:
				continue
			# nicht im Gedränge stehen bleiben (vor Schaufenstern, an Engstellen)
			if _walkers_near((w1.pos + w2.pos) / 2.0, 2.0, [w1, w2]) > 1:
				continue
			var time := _rng.randf_range(GameConfig.passerby_chat_time.x, GameConfig.passerby_chat_time.y)
			var session := ChatSession.new(w1, w2, time)
			# Seit Etappe 6h: aufeinander zu – zum Händeschütteln so nah, dass sich die rechten Hände treffen
			# (leicht versetzt), sonst bis zum Abstand fürs Reden
			var u := d / dist
			var left := Vector2(u.y, -u.x)
			var gap := u * minf(dist, GameConfig.passerby_chat_gap)
			session.handshake = not w1.carries_bag() and not w2.carries_bag() \
				and absf(w1.handshake_height() - w2.handshake_height()) < GameConfig.passerby_handshake_height_diff \
				and _rng.randf() < GameConfig.passerby_handshake_chance
			if session.handshake:
				var h1 := w1.handshake_hand()
				var h2 := w2.handshake_hand()
				gap = u * (h1.y + h2.y) + left * (h1.x + h2.x)
			var mid := (w1.pos + w2.pos) / 2.0
			# Seit Etappe 6i: Bekannte umarmen sich manchmal (stehen dafür nebeneinander, der eine links vom anderen)
			session.hug = not session.handshake and not w1.carries_bag() and not w2.carries_bag() and _rng.randf() < GameConfig.passerby_hug_chance
			session.walk_after = w1.companion == null and w2.companion == null and _rng.randf() < GameConfig.passerby_walk_together_chance
			if session.hug:
				var between := left * GameConfig.passerby_hug_gap / 2.0
				var same_way := Vector2(-left.y, left.x)  # beide schauen in dieselbe Richtung, w2 links von w1
				w1.start_chat(session, same_way, time, keep_on_sidewalk(w1.side, mid - between))
				w2.start_chat(session, same_way, time, keep_on_sidewalk(w2.side, mid + between))
				stat_hugs += 1
			else:
				w1.start_chat(session, u, time, keep_on_sidewalk(w1.side, mid - gap / 2.0))
				w2.start_chat(session, -u, time, keep_on_sidewalk(w2.side, mid + gap / 2.0))
			_chats.append(session)
			stat_chats += 1
			stat_handshakes += 1 if session.handshake else 0
			break
	_seat_chats()


## Nach dem Plaudern ein Stück zusammen weiter (seit Etappe 6i): b geht denselben Weg wie a, neben ihm, und sie erzählen weiter.
func walk_together(a: Passerby, b: Passerby) -> void:
	if not a.active or not b.active or a.side != b.side or a.companion != null or b.companion != null:
		return
	if not a.can_walk_on_with_someone():
		return
	b.adopt_plan_of(a)
	a.companion = b
	b.companion = a
	b.follows = true
	var session := ChatSession.new(a, b, 100000.0)
	session.walking = true
	a.join_walking_chat(session)
	b.join_walking_chat(session)
	_chats.append(session)
	stat_together += 1


## Winken über die Straße (seit Etappe 6i): zwei, die auf verschiedenen Gehwegen fast auf gleicher Höhe gehen, winken sich manchmal zu.
func _update_street_waves(delta: float) -> void:
	_wave_scan -= delta
	if _wave_scan > 0.0:
		return
	_wave_scan = 1.2
	for i in _walkers.size():
		var w1 := _walkers[i]
		if not _can_chat(w1) or w1.carries_bag():
			continue
		for j in range(i + 1, _walkers.size()):
			var w2 := _walkers[j]
			if w1.side == w2.side or not _can_chat(w2) or w2.carries_bag():
				continue
			if absf(centerline.project(w1.pos).x - centerline.project(w2.pos).x) > GameConfig.passerby_street_wave_distance:
				continue
			var key := Vector2i(mini(w1.get_instance_id(), w2.get_instance_id()) % 1000003, maxi(w1.get_instance_id(), w2.get_instance_id()) % 1000003)
			if _chat_tried.has(key):
				continue
			_chat_tried[key] = true
			if _rng.randf() > GameConfig.passerby_street_wave_chance:
				continue
			w1.wave_across(w2)
			w2.wave_across(w1)
			stat_waves += 1
			return


var _wave_scan := 2.0


## Wie viele andere Passanten sind höchstens radius Meter von point entfernt?
func _walkers_near(point: Vector2, radius: float, skip: Array) -> int:
	var count := 0
	for walker in _walkers:
		if not skip.has(walker) and walker.pos.distance_to(point) < radius:
			count += 1
	return count


## Ist es um den Passanten herum eng (jemand ganz nah)?
func crowded_near(walker: Passerby, radius: float) -> bool:
	return _walkers_near(walker.pos, radius, [walker]) > 0


## Das nächste Fahrzeug, das auf die Stelle des Passanten zukommt (zum Nachschauen beim Warten am Bordstein), sonst null.
func vehicle_coming(walker: Passerby) -> StreetVehicle:
	var s := centerline.project(walker.pos).x
	var best: StreetVehicle = null
	var best_d := 25.0
	for vehicle in _vehicles:
		if not vehicle.active:
			continue
		var ahead := (s - vehicle.get_s()) * vehicle.direction
		if ahead > -vehicle.length and ahead < best_d:
			best_d = ahead
			best = vehicle
	return best


## Punkt innerhalb des erlaubten Streifens des Gehwegs (nie Richtung Fahrbahn oder Hauswand hinaus).
func keep_on_sidewalk(side: int, point: Vector2) -> Vector2:
	var route: StreetRoute = sidewalks[side]
	var on := route.project(point)
	var band := route.band_at(on.x)
	return route.point_at(on.x, clampf(on.y, band.x, band.y))


## Zwei sitzen nebeneinander (Bank, Stühle am Pub): manchmal plaudern sie (seit Etappe 6h).
func _seat_chats() -> void:
	var sitters: Array[Passerby] = []
	sitters.append_array(_walkers)
	if homes:
		sitters.append_array(homes.indoor)
	for i in sitters.size():
		var w1 := sitters[i]
		if not w1.is_sitting() or w1.chat != null or w1.chat_cooldown > 0.0 or w1.in_library:
			continue  # (in der Bücherei wird gelesen, nicht geplaudert)
		for j in range(i + 1, sitters.size()):
			var w2 := sitters[j]
			if not w2.is_sitting() or w2.chat != null or w2.chat_cooldown > 0.0 or w2.in_library or w1.pos.distance_to(w2.pos) > 1.4:
				continue
			var key := Vector2i(mini(w1.get_instance_id(), w2.get_instance_id()) % 1000003, maxi(w1.get_instance_id(), w2.get_instance_id()) % 1000003)
			if _chat_tried.has(key):
				continue
			_chat_tried[key] = true
			if _rng.randf() > GameConfig.passerby_seat_chat_chance:
				continue
			var time := _rng.randf_range(GameConfig.passerby_chat_time.x, GameConfig.passerby_chat_time.y) * 1.5
			var session := ChatSession.new(w1, w2, time)
			session.seated = true
			w1.start_seat_chat(session, time)
			w2.start_seat_chat(session, time)
			_chats.append(session)
			stat_seat_chats += 1
			return


# --- Katzen streicheln (seit Etappe 6h) ---

var _pet_scan := 0.0
var _pet_tried := {}
var _pet_forget := 120.0


## Ruht eine Katze auf dem Gehweg nah vor jemandem, bleibt er manchmal stehen und streichelt sie.
func _update_pets(delta: float) -> void:
	_pet_forget -= delta
	if _pet_forget <= 0.0:
		_pet_forget = 120.0
		_pet_tried.clear()
	_pet_scan -= delta
	if _pet_scan > 0.0 or cats == null:
		return
	_pet_scan = 0.5
	for cat in cats.get_cats():
		if not cat.is_resting() or _pet_claimed(cat):
			continue
		var cat_pos := _to_local2(cat.global_position)
		for walker in _walkers:
			if not _can_pet(walker):
				continue
			var d := cat_pos - walker.pos
			var dist := d.length()
			if dist > GameConfig.passerby_pet_reach or dist < 0.4 or walker.velocity2.length() < 0.2:
				continue
			# vor einem und auf demselben Gehweg (nicht auf der Fahrbahn)
			if walker.velocity2.normalized().dot(d / dist) < 0.3:
				continue
			var route: StreetRoute = sidewalks[walker.side]
			var on := route.project(cat_pos)
			var band := route.band_at(on.x)
			if on.y < band.x - 0.35 or on.y > band.y + 0.35:
				continue
			var key := Vector2i(walker.get_instance_id() % 1000003, cat.get_instance_id() % 1000003)
			if _pet_tried.has(key):
				continue
			_pet_tried[key] = true
			if _rng.randf() > GameConfig.passerby_pet_chance:
				continue
			# große Katze (sitzt oder steht): hinknien; kleine oder liegende: bücken
			var kneel := cat.adult and cat.posture != "lie"
			if walker.start_pet(cat, kneel):
				cat.wait_for(8.0)
				stat_pets += 1
				break


func _can_pet(walker: Passerby) -> bool:
	if not walker.active or walker.scripted or walker.chat != null or walker.pet_cooldown > 0.0 or walker.on_road \
			or walker.carries_bag():
		return false
	var action := walker.get_action()
	return String(action.get("type", "")) == "walk" and not action.get("visit", false) and not action.has("alley") \
		and not action.has("half") and sidewalks.values().has(action.get("route"))


## Geht schon jemand zu dieser Katze?
func _pet_claimed(cat: StreetCat) -> bool:
	for walker in _walkers:
		if walker.get_action_type() == "pet" and walker.get_action().get("cat") == cat:
			return true
	return false


## Darf man hier stehen, um eine Katze zu streicheln? Auf dem eigenen Gehweg (im Streifen), nicht auf der
## Fahrbahn, nicht an Laterne, Kübel oder Bank.
func pet_spot_ok(walker: Passerby, spot: Vector2) -> bool:
	var own := walker.radius * walker.scale.x
	if absf(centerline.project(spot).y) - own < GameConfig.street_width / 2.0 + 0.05:
		return false
	var route: StreetRoute = sidewalks[walker.side]
	var on := route.project(spot)
	var band := route.band_at(on.x)
	if on.y < band.x - 0.05 or on.y > band.y + 0.05:
		return false
	for obstacle in _static_obstacles:
		if spot.distance_to(obstacle.pos) < own + float(obstacle.radius) - 0.03:
			return false
	return true


func _can_chat(walker: Passerby) -> bool:
	if not walker.active or walker.scripted or walker.chat != null or walker.chat_cooldown > 0.0 or walker.on_road or walker.ignore_agent != null \
			or walker.body_on_road():
		return false
	var action := walker.get_action()
	return String(action.get("type", "")) == "walk" and not action.get("visit", false) and not action.has("alley") \
		and not action.has("half") and sidewalks.values().has(action.get("route"))


# --- Vorrat ---

func _build_pool() -> void:
	var scenes: Array[PackedScene] = []
	for path in GameConfig.passerby_scenes:
		var scene := load(path) as PackedScene
		if scene:
			scenes.append(scene)
	if scenes.is_empty():
		return
	var folder := Node3D.new()
	folder.name = "Passersby"
	add_child(folder)
	# Ein paar mehr Figuren als gleichzeitig unterwegs sind: so kommt nicht gleich dieselbe wieder
	for i in maxi(0, GameConfig.passerby_count) + EXTRA_LOOKS:
		var walker := scenes[i % scenes.size()].instantiate() as Passerby
		walker.name = "Passerby%d" % (i + 1)
		walker.life = self
		folder.add_child(walker)
		walker.finished.connect(_on_walker_finished)
		walker.randomize_look(_rng)
		_idle_walkers.append(walker)


## Fahrräder und Autos: ein kleiner Vorrat, beim Start gebaut.
func _build_vehicle_pool() -> void:
	var folder := Node3D.new()
	folder.name = "Vehicles"
	add_child(folder)
	var car_list: Array[String] = GameConfig.car_scenes if not GameConfig.car_scenes.is_empty() else [GameConfig.car_scene]
	for item in [[[GameConfig.bike_scene], 2, _idle_bikes, "Cyclist"], [car_list, GameConfig.car_count, _idle_cars, "Car"]]:
		var scenes: Array = item[0]
		for i in maxi(0, item[1]):
			# Mehrere Szenen (verschiedene Autos): der Reihe nach
			var scene := load(scenes[i % scenes.size()]) as PackedScene
			if scene == null:
				continue
			var vehicle := scene.instantiate() as StreetVehicle
			vehicle.name = "%s%d" % [item[3], i + 1]
			vehicle.life = self
			folder.add_child(vehicle)
			vehicle.finished.connect(_on_vehicle_finished.bind(item[2]))
			(item[2] as Array).append(vehicle)
	var van_scene := load(GameConfig.delivery_van_scene) as PackedScene
	if van_scene:
		_van = van_scene.instantiate() as DeliveryVan
		_van.name = "DeliveryVan"
		_van.life = self
		folder.add_child(_van)
		_van.randomize_look(_rng, GameConfig.delivery_van_color)
		_van.finished.connect(_on_van_finished)
	_bike_timer = _rng.randf_range(3.0, GameConfig.bike_interval.x)
	_car_timer = _rng.randf_range(8.0, GameConfig.car_interval.x)


func _on_vehicle_finished(vehicle: StreetVehicle, pool: Array) -> void:
	vanished.emit(vehicle, vehicle.pos)
	vehicle.set_active(false)
	_vehicles.erase(vehicle)
	pool.append(vehicle)


func _on_van_finished(van: StreetVehicle) -> void:
	vanished.emit(van, van.pos)
	van.set_active(false)
	_vehicles.erase(van)


func _on_walker_finished(walker: Passerby) -> void:
	release_seat(walker)
	vanished.emit(walker, walker.pos)
	walker.set_active(false)
	_walkers.erase(walker)
	if walker.resident.is_empty():
		_idle_walkers.append(walker)
	else:
		homes.resident_finished(walker)


## Ein Anwohner geht los (StreetHomes): er zählt mit, aber nicht zur Menge der Passanten.
func resident_goes_out(walker: Passerby) -> void:
	if not _walkers.has(walker):
		_walkers.append(walker)
	appeared.emit(walker, walker.pos)


## Bereich der Straße (s von, bis), den man erreichen und sehen kann (zwischen den beiden Grenzen).
func walkable_span() -> Vector2:
	return Vector2(minf(_hidden.x, _hidden.y), maxf(_hidden.x, _hidden.y))


## Steht jemand (Spielfigur, Passant) so dicht vor einer Tür, dass man sie jetzt nicht öffnen sollte?
func door_blocked(front: Vector2) -> bool:
	return player_pos().distance_to(front) < 0.7 or _walkers_near(front, 0.6, []) > 0


## Liegt ein Punkt im Bildausschnitt (ohne Prüfung, ob etwas davor ist)?
func in_view_point(point: Vector3) -> bool:
	var camera := get_viewport().get_camera_3d()
	return camera != null and _in_view(camera, point)


func spot_crowded(spot: Vector2) -> bool:
	return _crowded(spot)


# --- Orte ---

## Orte zum Erscheinen und Verschwinden aus der Gruppe Street.TRAFFIC_GROUP.
func _collect_places() -> void:
	_places.clear()
	for marker: Node3D in get_tree().get_nodes_in_group(Street.TRAFFIC_GROUP):
		var local := _to_local2(marker.global_position)
		var place := String(marker.get_meta("place", ""))
		var entry := {"kind": String(marker.get_meta("kind", "")), "place": place, "pos": local, "side": 0}
		if place in ["east", "west"]:
			entry.side = 1 if centerline.project(local).y > 0.0 else -1
		elif place == "alley":
			entry.side = 1
		elif place == "opposite_alley":
			entry.side = -1
		_places.append(entry)


## Schaufenster: feste Punkte unter "WindowSpots" (Blickrichtung -Z des Punkts) und alle Häuser
## der Typen GameConfig.passerby_window_house_types (vor der Mitte der Hausfront).
func _collect_windows() -> void:
	_windows.clear()
	var spots := get_node_or_null("WindowSpots")
	if spots:
		for marker: Node3D in spots.get_children():
			var face := -marker.global_basis.z
			_add_window(_to_local2(marker.global_position), Vector2(face.x, face.z).normalized(), 0.0)
	var houses := get_node_or_null("../Houses")
	if houses == null:
		return
	for house: Node in houses.find_children("*", "HouseFacade", true, false):
		var type := (house as Node3D).scene_file_path.get_file().get_basename()
		if not type in GameConfig.passerby_window_house_types:
			continue
		var node := house as Node3D
		var front := node.global_basis.z
		var out := Vector2(front.x, front.z).normalized()
		var spread := maxf(0.0, float(house.get("width")) / 2.0 - 1.1)
		_add_window(_to_local2(node.global_position) + out * 0.75, -out, spread)


## Sitzplatz an der Straße: Lage, Blickrichtung und Anlaufstelle unter "Outside" (x/z), Stelle auf
## der Mittellinie und Straßenseite (wie bei den Schaufenstern).
func _add_street_seat(seat: StreetSeat) -> void:
	var forward := seat.global_basis.z
	var approach := _to_local2(seat.to_global(seat.approach))
	var lage := centerline.project(approach)
	_street_seats.append({"seat": seat, "pos": _to_local2(seat.global_position),
		"approach": approach, "face": Vector2(forward.x, forward.z).normalized(),
		"height": to_local(seat.global_position).y, "front": seat.front,
		"s": lage.x, "side": 1 if lage.y > 0.0 else -1})


func _add_window(spot: Vector2, face: Vector2, spread: float) -> void:
	var lage := centerline.project(spot)
	_windows.append({"pos": spot, "face": face, "s": lage.x, "side": 1 if lage.y > 0.0 else -1,
		"spread": spread})


## Freie Stelle zum Überqueren nahe s (für Passanten, die gerade losgehen wollen).
func clear_crossing_s(s: float, start_lat: float = NAN) -> float:
	var free := _clear_crossing(s, s - 8.0, s + 8.0, start_lat, true)
	return free


## Überquerungsstelle, an der kein festes Hindernis (Laterne, Kübel) im Weg steht (seit
## Etappe 4g): vom Gehweg (Lage start_lat bzw. Mitte des Gehwegs) bis an den Bordstein und
## drüben vom Bordstein bis auf den Gehweg. Bei Bedarf ein Stück verschoben. Gibt es keine
## freie Stelle: NAN – oder mit best_effort die Stelle mit dem meisten Platz.
func _clear_crossing(cross_s: float, a: float, b: float, start_lat: float = NAN, best_effort: bool = false) -> float:
	var best := cross_s
	var best_room := -INF
	for attempt in 21:
		var test := cross_s + (0.0 if attempt == 0 else (float((attempt + 1) / 2) * 0.8 * (1.0 if attempt % 2 == 1 else -1.0)))
		if test < a or test > b:
			continue
		var room := INF
		for side in [1, -1]:
			var curb := crossing_route.point_at(test, (GameConfig.street_width / 2.0 + Passerby.CURB_WAIT) * float(side))
			# Wo man auf dem Gehweg geht: beim Planen mitten auf dem Gehweg, beim Überqueren die
			# eigene Lage (Startseite) bzw. dicht am Bordstein (drüben)
			var from := _lane_point(side, test, 0.5 if is_nan(start_lat) else 0.0)
			if not is_nan(start_lat) and signf(start_lat) == float(side):
				from = crossing_route.point_at(test, start_lat)
			for obstacle in _static_obstacles:
				var near := Geometry2D.get_closest_point_to_segment(obstacle.pos, from, curb)
				room = minf(room, near.distance_to(obstacle.pos) - float(obstacle.radius))
		if room >= CROSSING_ROOM:
			return test
		if room > best_room:
			best_room = room
			best = test
	return best if best_effort else NAN


## Platz vor einem Schaufenster, dessen Hin- und Rückweg nicht durch feste Hindernisse
## (Kübel, Stufen …) führt (seit Etappe 4g); Vector2.INF, wenn keiner frei ist.
func _free_window_spot(spot: Dictionary, side: int, cursor: float, dir: int, comfort: float) -> Vector2:
	for attempt in 8:
		var at: Vector2 = spot.pos + Vector2(-spot.face.y, spot.face.x) * _rng.randf_range(-1.0, 1.0) * float(spot.spread)
		var lane_before := _ahead(centerline.project(at).x - dir * 1.2, cursor, dir)
		var from := _lane_point(side, lane_before, comfort)
		var to := _lane_point(side, lane_before + dir * 2.4, comfort)
		if _clear_of_static(from, at) and _clear_of_static(at, to):
			return at
	return Vector2.INF


func _clear_of_static(a: Vector2, b: Vector2) -> bool:
	for obstacle in _static_obstacles:
		var closest := Geometry2D.get_closest_point_to_segment(obstacle.pos, a, b)
		if closest.distance_to(obstacle.pos) < float(obstacle.radius) + WINDOW_CLEARANCE:
			return false
	return true


## Feste Hindernisse neu einlesen (z. B. nachdem die Deko vor der Bücherei umgebaut wurde, seit Etappe 6c).
func refresh_static_obstacles() -> void:
	_collect_static_obstacles()


## Sitzplätze neu einsammeln (seit Etappe 6d: z. B. wenn die Bücherei eine Bank oder einen Stuhl bekommt
## oder ihn abgibt) – Plätze, auf denen gerade jemand sitzt oder zu denen jemand geht, bleiben belegt.
func refresh_seats() -> void:
	_seats.clear()
	_street_seats.clear()
	for seat: SeatPoint in get_tree().get_nodes_in_group(SEAT_GROUP):
		if seat.is_queued_for_deletion():
			continue
		_seats.append(seat)
		if seat is StreetSeat:
			_add_street_seat(seat as StreetSeat)


func _collect_static_obstacles() -> void:
	_static_obstacles.clear()
	for node: Node3D in get_tree().get_nodes_in_group(OBSTACLE_GROUP):
		_static_obstacles.append({"pos": _to_local2(node.global_position), "radius": float(node.get("radius")),
			"vel": Vector2.ZERO, "kind": "static"})


func _to_local2(global_point: Vector3) -> Vector2:
	var local := to_local(global_point)
	return Vector2(local.x, local.z)


## Lage unter "Outside" (x, z) eines Punkts in der Welt (für Passanten, z. B. Katzen streicheln).
func to_local2(global_point: Vector3) -> Vector2:
	return _to_local2(global_point)


## Passt den Gehweg-Streifen an die Häuser an: An jedem Punkt wird mit der Physik gemessen,
## wie weit man zur Hausseite hin gehen kann, ohne eine Wand, einen Pfeiler oder die Treppe zu
## berühren (Ebenen world und sight_blocker, auch bei eigenen Haus-Modellen). So bleiben
## Passanten auch in Kurven, an Eckhäusern und unter dem Torbogen sauber auf dem Gehweg.
func _fit_band_to_houses(route: StreetRoute, side: int) -> void:
	var space := get_world_3d().direct_space_state
	var capsule := CapsuleShape3D.new()
	capsule.radius = FIT_RADIUS
	capsule.height = 1.25
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.collision_mask = SIGHT_MASK
	for i in route.points.size():
		var inner := route.comfort_low[i] if side > 0 else route.comfort_high[i]
		var outer := route.high[i] if side > 0 else route.low[i]
		var free := inner
		var lat := inner
		while (lat - outer) * side < 0.0:
			lat = minf(lat + 0.08, outer) if side > 0 else maxf(lat - 0.08, outer)
			var p := route.points[i] + route.normals[i] * lat
			query.transform = Transform3D(Basis.IDENTITY, to_global(Vector3(p.x, 0.72, p.y)))
			if _hits_solid(space.intersect_shape(query, 4)):
				break
			free = lat
		if side > 0:
			route.high[i] = free
			route.comfort_high[i] = maxf(minf(route.comfort_high[i], free), route.comfort_low[i])
		else:
			route.low[i] = free
			route.comfort_low[i] = minf(maxf(route.comfort_low[i], free), route.comfort_high[i])


## Trifft eine Abfrage etwas Festes? (Die Grenzen für die Spielfigur und Kartons zählen nicht.)
func _hits_solid(hits: Array[Dictionary]) -> bool:
	for hit in hits:
		var collider := hit.collider as Node
		if collider == null or collider.name == "Bounds" or collider.get_parent() is DeliveryBox:
			continue
		return true
	return false


# --- Hindernisse ---

## Alle unterwegs (für das Prüfwerkzeug).
func get_walkers() -> Array[Passerby]:
	return _walkers


## Alle Fahrzeuge unterwegs (für das Prüfwerkzeug).
func get_vehicles() -> Array[StreetVehicle]:
	return _vehicles


## Alle, denen man ausweichen muss: Passanten, Spielfigur, Kartons, feste Hindernisse
## (Treppe …). Je Eintrag: pos, radius, vel, kind, agent.
func _collect_obstacles() -> void:
	_obstacles.clear()
	for walker in _walkers:
		_obstacles.append({"pos": walker.pos, "radius": walker.radius * walker.scale.x,
			"vel": walker.velocity2, "kind": "walker", "agent": walker})
	if _player:
		var velocity := Vector2.ZERO
		if _player is CharacterBody3D:
			var v := (_player as CharacterBody3D).velocity
			velocity = Vector2(v.x, v.z)
		_obstacles.append({"pos": player_pos(), "radius": PLAYER_RADIUS, "vel": velocity, "kind": "player"})
	for box in _box_positions():
		_obstacles.append({"pos": box, "radius": BOX_RADIUS, "vel": Vector2.ZERO, "kind": "box"})
	_obstacles.append_array(_static_obstacles)
	# Katzen (seit Etappe 6g): Passanten gehen um sie herum (nicht, wenn sie oben auf Bank oder Fensterbank sitzen)
	if cats:
		for cat in cats.get_cats():
			if cat.on_ground():
				_obstacles.append({"pos": _to_local2(cat.global_position), "radius": cat.radius, "vel": cat.velocity2,
					"kind": "cat", "agent": cat})


## Kartonstapel vor der Tür (je Stapel ein Punkt).
func _box_positions() -> Array[Vector2]:
	var result: Array[Vector2] = []
	var manager := get_tree().get_first_node_in_group(DeliveryManager.GROUP) as DeliveryManager
	if manager == null:
		return result
	for spot in manager.get_box_spots():
		result.append(_to_local2(spot))
	return result


## Hindernisse in der Nähe eines Passanten (ohne ihn selbst).
func obstacles_near(walker: Passerby, distance: float) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var limit := distance * distance
	for obstacle in _obstacles:
		if obstacle.get("agent") == walker:
			continue
		if walker.pos.distance_squared_to(obstacle.pos) <= limit:
			result.append(obstacle)
	return result


func player_pos() -> Vector2:
	return _to_local2(_player.global_position) if _player else Vector2(INF, INF)


## Spielfigur (für Tiere: Ausweichen, Auffliegen, Streicheln).
func get_player() -> Node3D:
	return _player


## Liegt ein Punkt (x, z unter "Outside") mindestens radius Meter von allen festen Hindernissen (Laternen,
## Bänke, Kübel, Treppe) entfernt?
func clear_of_static(point: Vector2, radius: float) -> bool:
	for obstacle in _static_obstacles:
		if point.distance_to(obstacle.pos) < float(obstacle.radius) + radius:
			return false
	return true


## Feste Hindernisse (für Tiere): { pos, radius } unter "Outside".
func get_static_obstacles() -> Array[Dictionary]:
	return _static_obstacles


## Sitzplätze an der Straße (für Katzen): { seat, pos, approach, face, height, front, s, side }.
func get_street_seats() -> Array[Dictionary]:
	return _street_seats


## Orte zum Erscheinen und Verschwinden (für Katzen): { kind, place, pos, side }.
func get_places() -> Array[Dictionary]:
	return _places


## Ein Punkt mitten auf dem bequemen Streifen des Gehwegs einer Seite (s = Stelle entlang der Straße).
func lane_point(side: int, s: float, pref: float = 0.5) -> Vector2:
	return _lane_point(side, s, pref)


## Würde der Passant an dieser Stelle jemandem zu nahe kommen (Spielfigur, andere Passanten,
## Kartons, Treppe)? Wegbewegen ist immer erlaubt – so kann sich nie jemand festlaufen.
## Abstand (Mitte zu Mitte), bis zu dem sich Besucher in der Bücherei aneinander vorbeidrücken (seit Testrunde 7b).
const LIBRARY_GAP := 0.42


func blocks_move(walker: Passerby, new_pos: Vector2) -> bool:
	var own := walker.radius * walker.scale.x
	for obstacle in _obstacles:
		if obstacle.get("agent") == walker or (walker.ignore_agent != null and obstacle.get("agent") == walker.ignore_agent):
			continue  # sich selbst und die Katze, die man gerade streicheln will
		if not walker.pass_agents.is_empty() and walker.pass_agents.has(obstacle.get("agent")):
			continue  # Stau-Wächter: an dieser Figur/Katze schlüpft man gerade vorbei (StreetUnblock)
		if walker.ghost_static > 0.0 and obstacle.kind == "static":
			continue  # Sicherheitsnetz: steckte fest, darf hindurch (siehe Passerby.WEDGED_TIME)
		if obstacle.kind == "static" and walker.get_action_type() == "sit":
			continue  # wer sich setzt, geht dicht an Bank, Stuhl und Tisch heran
		if obstacle.kind == "cat" and walker.in_library:
			continue  # Bücherei-Besucher steigen über Katzen auf der Treppe hinweg (die Katzen weichen selbst aus)
		var p: Vector2 = obstacle.pos
		var limit := own + float(obstacle.radius)
		limit += PLAYER_GAP if obstacle.kind == "player" else -0.03
		if walker.companion != null and obstacle.get("agent") == walker.companion and walker.companion.companion == walker:
			# zu zweit unterwegs: sie stimmen sich selbst ab (sonst hielten sie sich gegenseitig auf); nur nie ineinander
			limit = PAIR_MIN_GAP
			if walker.get_action_type() == "sit":
				continue  # beim Hinsetzen nebeneinander und Aufstehen stören sie sich nicht
			if not walker.follows and walker.get_action_type() == "walk" \
					and (walker.companion.pos - walker.pos).dot(walker.wanted_dir()) <= 0.0:
				# der Vordere geht einfach los, der Begleiter ordnet sich ein (sonst hielten sie sich fest) – aber nur, wenn der
				# Begleiter wirklich hinter ihm ist (an der Bücherei-Tür stand er schon vorn in der Tür und wurde überlaufen)
				limit = 0.2
		elif obstacle.kind == "walker" and walker.in_library and (obstacle.agent as Passerby).in_library:
			# In der Bücherei (seit Testrunde 7b): die Wege sind eng – man drückt sich aneinander vorbei, statt sich an der
			# Theke oder zwischen Regalen gegenseitig festzuhalten
			limit = LIBRARY_GAP
		elif obstacle.kind == "walker" and walker.squeeze > 0.0 and (obstacle.agent as Passerby).squeeze > 0.0:
			# Engstelle: beide drücken sich Schulter an Schulter aneinander vorbei (Passerby.squeeze)
			limit = SQUEEZE_GAP
		var new_dist := new_pos.distance_to(p)
		if new_dist < limit and new_dist < walker.pos.distance_to(p) - 0.0005:
			return true
	return false


## Steht an dieser Stelle etwas Festes (Fahrrad vor dem Blumenladen, Bank, Kiste)? Dann stellt sich dort niemand hin.
func _spot_in_solid(spot: Vector2, radius: float = 0.24) -> bool:
	if not is_inside_tree():
		return false
	var query := PhysicsShapeQueryParameters3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = radius
	shape.height = 1.2
	query.shape = shape
	# von 15 cm über dem Gehweg an (auch niedrige Töpfe zählen) bis über Kopfhöhe
	query.transform = Transform3D(Basis.IDENTITY, to_global(Vector3(spot.x, 0.75, spot.y)))
	query.collision_mask = SIGHT_MASK
	for hit in get_world_3d().direct_space_state.intersect_shape(query, 4):
		if hit.collider and (hit.collider as Node).name != "Bounds":
			return true
	return false


## Steckt der Passant gerade an einem festen Hindernis (Laterne, Kübel, Kiste)?
func touches_static(walker: Passerby) -> bool:
	var own := walker.radius * walker.scale.x
	for obstacle in _static_obstacles:
		if walker.pos.distance_to(obstacle.pos) < own + float(obstacle.radius) + 0.05:
			return true
	return false


## Weg von "from" zu einem Platz vor einem Schaufenster. Stehen dort Kartons (Lieferung vor der
## Bücherei) oder etwas anderes, rückt der Platz ein Stück vor (weg vom Fenster).
func window_route(from: Vector2, spot: Vector2, face: Vector2) -> StreetRoute:
	var blockers: Array[Dictionary] = []
	for box in _box_positions():
		blockers.append({"pos": box, "radius": BOX_RADIUS})
	blockers.append_array(_static_obstacles)
	for i in 14:
		var free := true
		for blocker in blockers:
			if spot.distance_to(blocker.pos) < float(blocker.radius) + 0.32:
				free = false
				break
		# Auch der Weg dorthin muss frei sein (seit Etappe 6j: sonst blieb man zwischen zwei Kübeln stecken) – sonst
		# weiter weg vom Fenster stehen bleiben. Der Weg ist so breit, wie neben ihm Platz ist.
		var room := INF
		if free:
			for blocker in blockers:
				var on := Geometry2D.get_closest_point_to_segment(blocker.pos, from, spot)
				room = minf(room, on.distance_to(blocker.pos) - float(blocker.radius))
			free = room >= 0.3 and not _spot_in_solid(spot)
			# auch nicht durch etwas Festes hindurch (das Fahrrad vor dem Blumenladen hat keinen Hindernis-Kreis)
			var steps := int(from.distance_to(spot) / 0.25)
			for k in range(1, steps):
				if free and _spot_in_solid(from.lerp(spot, float(k) / steps), 0.2):
					free = false
		if free:
			return StreetRoute.from_points(PackedVector2Array([from, spot]), clampf(room - 0.29, 0.02, GameConfig.passerby_short_path_half_width))
		spot -= face * 0.1
		if (spot - from).dot(face) < 0.3:
			return null  # der Platz läge schon auf dem eigenen Weg: kein Abstecher
	return null  # zu weit weg vom Fenster: lieber auslassen


## Ist die Fahrbahn an der Stelle dieses Passanten frei zum Überqueren? Kein Fahrzeug darf in
## den nächsten Sekunden vorbeikommen (stehende Fahrzeuge dicht daneben zählen auch).
func road_clear_for(walker: Passerby, seconds: float = 5.0) -> bool:
	var s := centerline.project(walker.pos, walker.get_route_s() - 3.0, walker.get_route_s() + 3.0).x
	for vehicle in _vehicles:
		var ahead := (s - vehicle.get_s()) * vehicle.direction
		var reach := vehicle.length / 2.0 + 1.5
		# Ein stehendes Fahrzeug hält nur auf, wenn es direkt davor steht
		var coming := maxf(6.0, vehicle.speed * seconds) if vehicle.speed > 0.3 else 0.0
		if ahead > -reach and ahead < reach + coming:
			return false
	return true


## Alles, wofür ein Fahrzeug bremsen oder ausweichen muss: Passanten, Spielfigur, andere
## Fahrzeuge. Je Eintrag: pos, radius (halbe Breite), reach (halbe Länge in Fahrtrichtung),
## speed (Tempo in meine Richtung), kind.
func road_obstacles(vehicle: StreetVehicle) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var limit := (StreetVehicle.LOOK_AHEAD + 6.0) * (StreetVehicle.LOOK_AHEAD + 6.0)
	var half := GameConfig.street_width / 2.0
	for walker in _walkers:
		# Wer am Rand ist (Körper nah an oder etwas auf der Fahrbahn), zählt mit; on_road = wirklich auf der Fahrbahn
		# (seit Etappe 6f: nur dafür halten oder weichen Fahrzeuge aus – an Leuten am Bordstein fahren sie nur
		# langsam vorbei, statt zu zittern und stehen zu bleiben)
		if walker.body_on_road() and walker.pos.distance_squared_to(vehicle.pos) < limit:
			result.append({"pos": walker.pos, "radius": walker.radius * walker.scale.x, "reach": 0.3,
				"speed": 0.0, "kind": "walker", "on_road": walker.center_on_road()})
	if _player and player_pos().distance_squared_to(vehicle.pos) < limit:
		var lat := centerline.project(player_pos(), vehicle.get_s() - 30.0, vehicle.get_s() + 30.0).y
		if absf(lat) - PLAYER_RADIUS < half + 0.3:
			result.append({"pos": player_pos(), "radius": PLAYER_RADIUS, "reach": 0.3, "speed": 0.0, "kind": "player",
				"on_road": absf(lat) - PLAYER_RADIUS < half - GameConfig.road_person_margin})
	# Katzen auf der Fahrbahn (seit Etappe 6g): Autos und Fahrräder bremsen für sie
	if cats:
		for cat in cats.get_cats():
			var cat_pos := _to_local2(cat.global_position)
			# auch mitten im Sprung vom Bordstein (nur nicht oben auf Mauern, Bänken, Fensterbänken)
			var low := to_local(cat.global_position).y < 0.3 and not cat.inside
			if low and cat_pos.distance_squared_to(vehicle.pos) < limit:
				var cat_lat := centerline.project(cat_pos, vehicle.get_s() - 30.0, vehicle.get_s() + 30.0).y
				# auf der Fahrbahn; Art "cat": früh und sanft bremsen und warten, aber nie hupen oder klingeln; am Rand
				# (Gehweg nah am Bordstein, seit der Nachbesserung von 6h – Katzen laufen ohne zu warten los): langsamer.
				# Halten nur, wenn sie wirklich hinüber will oder mitten auf der Fahrbahn ist (seit dem Straßen-Patt nach 8b:
				# eine am Bordstein wartende Katze ragte 6 cm über die Kante, Fahrzeug und Katze warteten aufeinander)
				if absf(cat_lat) < half or cat.crossing_road():
					result.append({"pos": cat_pos, "radius": cat.radius, "reach": 0.3, "speed": 0.0, "kind": "cat",
						"on_road": true})
				elif absf(cat_lat) - cat.radius < half + GameConfig.vehicle_cat_near_distance:
					result.append({"pos": cat_pos, "radius": cat.radius, "reach": 0.3, "speed": 0.0, "kind": "cat_near",
						"on_road": false})
	for other in _vehicles:
		if other == vehicle or other.pos.distance_squared_to(vehicle.pos) > limit:
			continue
		var same := other.direction == vehicle.direction
		result.append({"pos": other.pos, "radius": other.width / 2.0, "reach": other.length / 2.0,
			"speed": other.speed if same else 0.0, "kind": "vehicle" if same else "vehicle_oncoming"})
	return result


## Steht die Spielfigur auf der Fahrbahn (oder ragt hinein)? (Prüfwerkzeug.)
func player_on_road() -> bool:
	return absf(centerline.project(player_pos()).y) - PLAYER_RADIUS < GameConfig.street_width / 2.0 + 0.3


## Ist eine Spur (lat) über "distance" Meter vor diesem Fahrzeug frei von anderen Fahrzeugen?
## (Fahrräder prüfen das, bevor sie zur Straßenmitte hin ausweichen.)
func lane_free(vehicle: StreetVehicle, lat: float, distance: float) -> bool:
	for other in _vehicles:
		if other == vehicle:
			continue
		var ahead := (other.get_s() - vehicle.get_s()) * vehicle.direction
		if ahead < -other.length or ahead > distance + 25.0:
			continue
		if absf(other.get_lat() - lat) < (other.width + vehicle.width) / 2.0 + 0.3:
			return false
	return true


## Ein Passant kommt an einem Ort vorbei (für den nächsten Schritt: Besucher).
func passing(walker: Passerby, place: String) -> void:
	if place == "library":
		passing_library.emit(walker)


# --- Sichtprüfung ---

## Liegt ein Ort (x, z unter "Outside", Höhe height über dem Boden, Breite ±radius) gerade im
## Blickfeld der Kamera? Im Bild (mit Rand GameConfig.street_view_margin) und nicht verdeckt.
func is_visible_spot(spot: Vector2, height: float = 1.8, radius: float = 0.4) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	var samples: Array[Vector3] = []
	for h in [0.15, height * 0.5, height]:
		samples.append(to_global(Vector3(spot.x, h, spot.y)))
	var side := camera.global_basis.x * radius
	samples.append(to_global(Vector3(spot.x, height * 0.5, spot.y)) + side)
	samples.append(to_global(Vector3(spot.x, height * 0.5, spot.y)) - side)
	for point in samples:
		if _in_view(camera, point) and _line_of_sight(camera.global_position, point):
			return true
	return false


## Liegt ein Punkt (Welt) gerade im Blickfeld (im Bild mit Rand und nicht von Häusern verdeckt)? Für
## Tiere (Vögel in der Luft, Katzen): wie is_visible_spot, aber für genau einen Punkt.
func is_visible_point(point: Vector3) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	return _in_view(camera, point) and _line_of_sight(camera.global_position, point)


func _in_view(camera: Camera3D, point: Vector3) -> bool:
	var local := camera.global_transform.affine_inverse() * point
	if local.z > -camera.near:
		return false
	var margin := deg_to_rad(GameConfig.street_view_margin)
	var size := get_viewport().get_visible_rect().size
	var aspect := size.x / maxf(1.0, size.y)
	var half_v := deg_to_rad(camera.fov) / 2.0
	var half_h := atan(tan(half_v) * aspect)
	var depth := -local.z
	return absf(local.y) <= tan(minf(half_v + margin, 1.5)) * depth \
		and absf(local.x) <= tan(minf(half_h + margin, 1.5)) * depth


## Freie Sicht von a nach b? Häuser (Ebene world und sight_blocker) verdecken, Glas nicht
## (Körper mit Metadaten "see_through").
func _line_of_sight(from: Vector3, to: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	var exclude: Array[RID] = []
	for i in 6:
		var query := PhysicsRayQueryParameters3D.create(from, to, StreetLife.SIGHT_MASK, exclude)
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			return true
		var collider := hit.collider as Object
		if collider and collider.has_meta("see_through"):
			exclude.append(hit.rid)
			continue
		return false
	return true



# --- Passanten planen ---

func _spawn_walkers(delta: float) -> void:
	var wanted := roundi(GameConfig.passerby_count * activity())
	var outside := homes.residents_outside() if homes else 0
	if _walkers.size() - outside >= wanted or _idle_walkers.is_empty():
		_walker_timer = minf(_walker_timer, GameConfig.passerby_spawn_interval.y)
		return
	_walker_timer -= delta
	if _walker_timer > 0.0:
		return
	if _start_walker():
		_walker_timer = _rng.randf_range(GameConfig.passerby_spawn_interval.x, GameConfig.passerby_spawn_interval.y) \
			/ maxf(0.2, activity())
	else:
		_walker_timer = 0.7  # alle Orte gerade im Blick: kurz warten


## Zum Start ist die Straße schon belebt: Passanten mitten auf dem Weg – aber nur dort, wo man
## gerade nicht hinsieht.
func _fill_street() -> void:
	var wanted := roundi(GameConfig.passerby_count * activity() * 0.7)
	for i in wanted * 6:
		if _walkers.size() >= wanted or _idle_walkers.is_empty():
			break
		var plan := _plan_walker(_pick_street_end())
		if plan.is_empty():
			continue
		# Eine Stelle auf dem ersten Stück Gehweg – aber nur hinter der unsichtbaren Grenze
		# (dort, wo die Spielfigur nicht hinkommt)
		var first: Dictionary = plan.actions[0]
		if first.type != "walk" or not is_centerline(first.route):
			continue
		var route: StreetRoute = first.route
		var start_s := centerline.project(plan.start).x
		var to_s := float(first.to)
		var hidden_end := _hidden.x - HIDDEN_MARGIN if to_s > start_s else _hidden.y + HIDDEN_MARGIN
		var span := Vector2(start_s, to_s if (to_s - hidden_end) * (to_s - start_s) < 0.0 else hidden_end)
		if (span.y - span.x) * signf(to_s - start_s) < 2.0:
			continue
		var s := lerpf(span.x, span.y, _rng.randf_range(0.15, 0.95))
		var comfort := route.comfort_at(s)
		var spot := route.point_at(s, lerpf(comfort.x, comfort.y, plan.comfort))
		if is_visible_spot(spot) or _crowded(spot):
			continue
		plan.start = spot
		_launch(plan)


## Neuer Passant an einem Ort außer Sicht.
func _start_walker() -> bool:
	var options: Array[Dictionary] = []
	var alleys := _places.filter(func(p: Dictionary) -> bool: return p.kind == "walker" and p.place.ends_with("alley"))
	if not alleys.is_empty() and _rng.randf() < GameConfig.passerby_alley_chance:
		options.append(alleys[_rng.randi() % alleys.size()])
	options.append(_pick_street_end())
	options.append(_pick_street_end())
	for start in options:
		if start.is_empty() or is_visible_spot(start.pos) or _crowded(start.pos) \
				or player_pos().distance_to(start.pos) < GameConfig.passerby_spawn_player_distance:
			continue
		var plan := _plan_walker(start)
		if not plan.is_empty():
			# manchmal zu zweit (seit der Nachbesserung von 6h): nur auf einfachen Wegen (ohne Schaufenster, Bank,
			# Gasse), ohne Pausen; der zweite startet ein Stück dahinter
			var pair := _idle_walkers.size() >= 2 and _rng.randf() < GameConfig.passerby_pair_chance and _pairable(plan)
			var behind := Vector2.INF
			if pair:
				var first: Dictionary = plan.actions[0]
				var route: StreetRoute = first.route
				var at := route.project(plan.start)
				var back := route.point_at(at.x - signf(float(first.to) - at.x) * 0.9, at.y)
				if is_visible_spot(back) or _crowded(back):
					pair = false
				else:
					behind = back
					var kept: Array = (plan.actions as Array).filter(func(a: Dictionary) -> bool: return a.type != "stand")
					plan.actions = kept
					for a: Dictionary in plan.actions:
						if a.type == "sit" and a.seat != null and _neighbor_seat(a.seat).is_empty():
							_without_bench(plan)
							break
			var leader := _launch(plan)
			if pair and leader:
				_launch_companion(leader, plan, behind)
			return true
	return false


## Kann man diesen Weg zu zweit gehen? (nur gehen, überqueren, Pausen, verschwinden – keine Gasse, kein Schaufenster,
## keine Bank)
func _pairable(plan: Dictionary) -> bool:
	if (plan.actions as Array).is_empty() or String(plan.actions[0].type) != "walk" or not is_centerline(plan.actions[0].route):
		return false
	var sits := (plan.actions as Array).any(func(a: Dictionary) -> bool: return a.type == "sit")
	for a: Dictionary in plan.actions:
		if not String(a.type) in ["walk", "cross", "leave", "stand", "sit"] or a.get("visit", false) or a.has("half") \
				or a.has("alley") or (a.get("from_here", false) and not sits):
			return false
	return true


## Zu zweit auf die Bank (seit Etappe 6i): braucht zwei freie Plätze nebeneinander. Liefert den Platz neben dem ersten oder leer.
func _neighbor_seat(seat: SeatPoint) -> Dictionary:
	for entry in _street_seats:
		if entry.seat == seat:
			for other in _street_seats:
				if other != entry and is_instance_valid(other.seat) and (other.seat as SeatPoint).is_free() \
						and (other.pos as Vector2).distance_to(entry.pos) < 1.3:
					return other
	return {}


## Nimmt den Besuch einer Bank aus dem Plan (kein zweiter Platz frei).
func _without_bench(plan: Dictionary) -> void:
	var kept: Array = (plan.actions as Array).filter(func(a: Dictionary) -> bool: return a.type != "sit" and not a.get("from_here", false))
	plan.actions = kept


## Der Begleiter: dieselben Schritte, dasselbe Tempo, folgt dem ersten (neben ihm, wo Platz ist), und beide plaudern
## im Gehen (ChatSession mit walking).
func _launch_companion(leader: Passerby, plan: Dictionary, start: Vector2) -> void:
	var follower: Passerby = _idle_walkers.pop_at(_rng.randi() % _idle_walkers.size())
	follower.restyle(_rng)
	var speed := minf(leader.speed_pref, plan.speed * follower.speed_factor())
	leader.speed_pref = speed
	follower.speed_pref = speed
	follower.comfort_pref = plan.comfort
	follower.side = plan.side
	_walkers.append(follower)
	var actions: Array[Dictionary] = []
	for a: Dictionary in plan.actions:
		var copy := a.duplicate()
		if copy.type == "sit":
			var there := _neighbor_seat(a.seat)
			if there.is_empty():
				continue
			copy.seat = there.seat
			copy.spot = there.pos
			copy.face = there.face
			copy.height = there.height
			(there.seat as SeatPoint).occupant = follower
		actions.append(copy)
	follower.begin(start, actions, plan.face)
	follower.set_shadows(0)
	leader.companion = follower
	follower.companion = leader
	follower.follows = true
	appeared.emit(follower, follower.pos)
	var session := ChatSession.new(leader, follower, 100000.0)
	session.walking = true
	leader.join_walking_chat(session)
	follower.join_walking_chat(session)
	_chats.append(session)
	stat_pairs += 1


func _pick_street_end() -> Dictionary:
	var ends := _places.filter(func(p: Dictionary) -> bool: return p.kind == "walker" and p.place in ["east", "west"])
	return ends[_rng.randi() % ends.size()] if not ends.is_empty() else {}


## Steht dort schon jemand?
func _crowded(spot: Vector2) -> bool:
	for walker in _walkers:
		if walker.pos.distance_to(spot) < 1.2:
			return true
	return player_pos().distance_to(spot) < 1.5


func _launch(plan: Dictionary) -> Passerby:
	var started := HitchLog.begin()
	var walker: Passerby = _idle_walkers.pop_at(_rng.randi() % _idle_walkers.size())
	# Gangart und Tasche bei jedem Losgehen neu (seit der Nachbesserung von 6h). Wer mit Tasche auf eine Bank will, stellt
	# sie im Sitzen neben sich ab (seit Etappe 6j, ChibiPasserbyModel._update_bag)
	walker.restyle(_rng)
	walker.set_prop(&"")  # z. B. Bücher aus der Bücherei vom letzten Weg
	walker.custom_name = ""
	walker.scripted = false
	walker.story_lines = []
	# Weg an der Bücherei vorbei: vielleicht ein Stammgast (seit Etappe 8; Aussehen wechselt nur hier, noch ungesehen)
	var passes_library: bool = (plan.actions as Array).any(func(a: Dictionary) -> bool: return a.get("passing", "") == "library")
	if library and passes_library:
		library.assign_regular(walker)
	elif not walker.regular_id.is_empty() or not walker.reader_id.is_empty():
		_forget_regular(walker)
	# Wer im Pub Platz nehmen will, kommt ohne Einkaufstasche (die hinge sonst an der Hand am Tisch)
	if (plan.actions as Array).any(func(a: Dictionary) -> bool: return a.has("pub_seat")):
		walker.give_bag(false)
	# Tempo passend zur Gangart (schlendern und mit Tasche langsamer); bei Regen eiliger, bei Schneefall etwas
	var hurry := GameConfig.rain_hurry if Weather.is_raining() else (GameConfig.snow_hurry if Weather.is_snowing() else 0.0)
	walker.speed_pref = plan.speed * walker.speed_factor() * (1.0 + hurry)
	walker.comfort_pref = plan.comfort
	walker.side = plan.side
	_walkers.append(walker)
	var actions: Array[Dictionary] = []
	actions.assign(plan.actions)
	for action in actions:
		if action.type == "sit" and action.seat != null:
			(action.seat as SeatPoint).occupant = walker  # Platz freihalten, bis er dort sitzt
	walker.begin(plan.start, actions, plan.face)
	walker.set_shadows(0)
	appeared.emit(walker, walker.pos)
	HitchLog.end(started, "Passant losgeschickt")
	return walker


## Eine Figur aus der Geschichte losschicken (seit dem Story-Anfang: die Maklerin): fester Name, festes Aussehen (seed, Frau 1 /
## Mann 0), eigene Schritte (Lagen wie bei allen Passanten: x/z unter StreetLife, floor = Höhe des Bodens). null = keine frei.
func launch_scripted(start: Vector2, face: Vector2, actions: Array, start_floor: float, seed: int, female: int,
		who: String) -> Passerby:
	if _idle_walkers.is_empty():
		return null
	var walker: Passerby = _idle_walkers.pop_back()
	walker.set_prop(&"")
	var look := RandomNumberGenerator.new()
	look.seed = seed
	walker.randomize_look(look, female)
	walker.give_bag(false)
	walker.regular_id = ""
	walker.reader_id = ""
	walker.look_seed = seed
	walker.custom_name = who
	walker.scripted = true
	walker.story_lines = []
	walker.speed_pref = GameConfig.story_walk_speed
	walker.comfort_pref = 0.5
	walker.side = 1
	_walkers.append(walker)
	var typed: Array[Dictionary] = []
	typed.assign(actions)
	walker.begin(start, typed, face, start_floor)
	walker.set_shadows(0)
	appeared.emit(walker, walker.pos)
	return walker


## Von hier auf dem Gehweg der Bücherei-Seite zum näheren Straßenende und hinaus (Schritte für launch_scripted).
func exit_actions(from: Vector2) -> Array:
	var route: StreetRoute = sidewalks[1]
	var length := centerline.length()
	var s := centerline.project(from).x
	var end_s := -0.5 if s < length / 2.0 else length + 0.5
	return [{"type": "walk", "route": route, "to": end_s}, {"type": "leave", "gate": false}]


## War der Passant ein Stammgast oder bekannter Gast, geht er jetzt als Unbekannter los (neues Aussehen, nichts gemerkt).
func _forget_regular(walker: Passerby) -> void:
	walker.regular_id = ""
	walker.reader_id = ""
	walker.look_seed = 0
	walker.randomize_look(_rng)


## Plant den ganzen Weg eines Passanten vom Ort "start" aus. Ergebnis: { "start", "face",
## "side", "speed", "comfort", "actions" } oder leer.
func _plan_walker(start: Dictionary) -> Dictionary:
	if start.is_empty():
		return {}
	var length := centerline.length()
	var from_alley: bool = start.place.ends_with("alley")
	var start_side: int = start.side
	var actions: Array[Dictionary] = []
	var s0 := 0.0
	var dir := 1
	var alley_points := PackedVector2Array()
	# Ziel: das andere Straßenende oder (manchmal) eine Gasse
	var end_place := ""
	var alleys := _places.filter(func(p: Dictionary) -> bool:
		return p.kind == "walker" and p.place.ends_with("alley") and p.place != start.place)
	if not alleys.is_empty() and _rng.randf() < GameConfig.passerby_alley_chance:
		end_place = alleys[_rng.randi() % alleys.size()].place
	if from_alley:
		alley_points = _alley_points(start.place)
		s0 = centerline.project(alley_points[alley_points.size() - 1]).x
	else:
		s0 = 0.0 if start.place == "east" else length
	# Richtung: zum Ziel hin
	var end_s := 0.0
	var end_side := start_side
	if end_place != "":
		var points := _alley_points(end_place)
		end_s = centerline.project(points[points.size() - 1]).x
		end_side = 1 if end_place == "alley" else -1
	else:
		if from_alley:
			end_s = -0.5 if _rng.randf() < 0.5 else length + 0.5
		else:
			end_s = length + 0.5 if s0 < length / 2.0 else -0.5
		end_side = start_side
		if _rng.randf() < GameConfig.passerby_cross_chance:
			end_side = -start_side
	if absf(end_s - s0) < 3.0:
		return {}
	dir = 1 if end_s > s0 else -1
	# Überqueren nötig? Irgendwo im sichtbaren Mittelstück zwischen Start und Ziel
	var cross_s := NAN
	if end_side != start_side:
		var a := maxf(_crossing.x, minf(s0, end_s) + 2.0)
		var b := minf(_crossing.y, maxf(s0, end_s) - 2.0)
		if b - a > 1.0:
			for attempt in 4:
				cross_s = _clear_crossing(_rng.randf_range(a, b), a, b, NAN)
				if not is_nan(cross_s):
					break
			if is_nan(cross_s):
				# Nirgends frei (Laternen, Kübel): auf dieser Seite bleiben bzw. nicht in die Gasse
				if end_place == "":
					end_side = start_side
				else:
					return {}
		elif end_place == "":
			end_side = start_side
		else:
			return {}
	# Schaufenster auf dem Weg (auf der Seite, auf der man dort gerade geht)
	var window := {}
	if _rng.randf() < GameConfig.passerby_window_chance:
		var choices: Array[Dictionary] = []
		for spot in _windows:
			var along: float = (float(spot.s) - s0) * dir
			var until: float = (end_s - s0) * dir
			if along < 2.0 or along > until - 2.0:
				continue
			var side_there := start_side
			if not is_nan(cross_s) and (float(spot.s) - cross_s) * dir > 0.0:
				side_there = end_side
			if side_there == int(spot.side):
				choices.append(spot)
		if not choices.is_empty():
			window = choices[_rng.randi() % choices.size()]

	# Laden besuchen (seit Etappe 6i): hineingehen, stöbern, an die Theke, mit Tüte wieder heraus
	var shop := {}
	# bei Regen gehen mehr Leute in einen Laden oder ins Pub (ins Trockene), bei Schneefall ins Warme
	if homes and _rng.randf() < GameConfig.shop_visit_chance * (1.0 + GameConfig.rain_shop_boost * Weather.rain
			+ GameConfig.snow_shop_boost * Weather.snow):
		shop = homes.pick_shop(s0, end_s, dir, start_side, cross_s, end_side)

	# Bank oder Stuhl an der Straße auf dem Weg (auf der Seite, auf der man dort gerade geht)
	var street_seat := {}
	if _rng.randf() < GameConfig.passerby_seat_chance and not seats_wet():
		var seats: Array[Dictionary] = []
		for entry in _street_seats:
			var along: float = (float(entry.s) - s0) * dir
			var until: float = (end_s - s0) * dir
			if not is_instance_valid(entry.seat) or along < 2.0 or along > until - 2.0 or not (entry.seat as SeatPoint).is_free():
				continue
			var side_there := start_side
			if not is_nan(cross_s) and (float(entry.s) - cross_s) * dir > 0.0:
				side_there = end_side
			if side_there == int(entry.side):
				seats.append(entry)
		if not seats.is_empty():
			street_seat = seats[_rng.randi() % seats.size()]
			# Seit Etappe 6h: gern neben jemanden, der schon dort sitzt (dann wird manchmal geplaudert)
			var beside := seats.filter(func(entry: Dictionary) -> bool: return _seat_taken_near(entry))
			if not beside.is_empty() and _rng.randf() < GameConfig.passerby_join_seat_chance:
				street_seat = beside[_rng.randi() % beside.size()]

	# Garten am Ende der Gasse neben der Bücherei: manchmal hinein und auf die Bank setzen
	var garden_seat: SeatPoint = null
	if Expansions.is_done("garden") and (_garden_s - s0) * dir > 3.0 and (end_s - _garden_s) * dir > 3.0 \
			and _rng.randf() < GameConfig.passerby_garden_chance and not seats_wet():
		garden_seat = _free_seat()

	var comfort := _rng.randf_range(0.2, 0.8)
	var speed := _rng.randf_range(GameConfig.passerby_speed_range.x, GameConfig.passerby_speed_range.y)
	var side := start_side
	# 1. aus der Gasse auf den Gehweg
	var start_pos: Vector2 = start.pos
	var face := Vector2.ZERO
	if from_alley:
		var points := alley_points.duplicate()
		points[0] = start_pos
		points.append(_free_lane_point(side, s0 + dir * 1.5, comfort))
		var route := StreetPaths.alley_route(points, _alley_half(start.place))
		actions.append({"type": "walk", "route": route, "to": route.length(), "alley": "out"})
		face = (points[1] - points[0]).normalized()
		s0 += dir * 1.5
	else:
		start_pos = _lane_point(side, s0, comfort)
		face = centerline.direction_at(s0) * float(dir)
	# 2. Ereignisse unterwegs, der Reihe nach
	var events: Array[Dictionary] = []
	if not is_nan(cross_s):
		events.append({"s": cross_s, "type": "cross"})
	if not window.is_empty():
		events.append({"s": float(window.s), "type": "window", "spot": window})
	if not street_seat.is_empty():
		events.append({"s": float(street_seat.s), "type": "seat", "entry": street_seat})
	if not shop.is_empty():
		events.append({"s": float(shop.s), "type": "shop", "shop": shop})
	if (_library_s - s0) * dir > 0.0 and (end_s - _library_s) * dir > 0.0:
		events.append({"s": _library_s, "type": "library"})
	if garden_seat:
		events.append({"s": _garden_s, "type": "garden", "seat": garden_seat})
	# kleine Pause unterwegs: umschauen, strecken oder auf die Uhr schauen (seit Etappe 6c)
	if _rng.randf() < GameConfig.passerby_pause_chance:
		var span := (end_s - s0) * dir
		if span > 8.0:
			events.append({"s": s0 + dir * _rng.randf_range(3.0, span - 3.0), "type": "pause"})
	events.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a.s - s0) * dir < (b.s - s0) * dir)
	# Nie rückwärts: jedes Stück Gehweg endet frühestens dort, wo das vorige aufgehört hat
	var cursor := s0
	for event in events:
		match String(event.type):
			"cross":
				cursor = _ahead(event.s, cursor, dir)
				actions.append({"type": "walk", "route": sidewalks[side], "to": cursor})
				side = -side
				actions.append({"type": "cross", "to_side": side, "look_time": _rng.randf_range(1.0, 2.2)})
			"window":
				if side != int(event.spot.side):
					continue
				var spot: Dictionary = event.spot
				var at := _free_window_spot(spot, side, cursor, dir, comfort)
				if at == Vector2.INF:
					continue
				var lane_before := _ahead(centerline.project(at).x - dir * 1.2, cursor, dir)
				actions.append({"type": "walk", "route": sidewalks[side], "to": lane_before})
				cursor = lane_before + dir * 2.4
				var there := StreetRoute.from_points(PackedVector2Array([_lane_point(side, lane_before, comfort), at]), 0.35)
				# Der Weg zum Fenster wird erst beim Losgehen festgelegt (Kartons könnten davor stehen)
				actions.append({"type": "walk", "route": there, "to": there.length(), "visit": true, "spot": at, "face": spot.face})
				actions.append({"type": "stand", "face": spot.face, "anim": &"browse", "visit": true,
					"time": _rng.randf_range(GameConfig.passerby_window_time.x, GameConfig.passerby_window_time.y)})
				var back := StreetRoute.from_points(PackedVector2Array([at, _lane_point(side, lane_before + dir * 2.4, comfort)]), 0.35)
				actions.append({"type": "walk", "route": back, "to": back.length(), "from_here": true})
			"seat":
				var entry: Dictionary = event.entry
				if side != int(entry.side):
					continue
				var lane_before := _ahead(float(entry.s) - dir * 1.2, cursor, dir)
				actions.append({"type": "walk", "route": sidewalks[side], "to": lane_before})
				cursor = lane_before + dir * 2.4
				# hin zur Anlaufstelle (vom Gehweg aus, wo man gerade steht), setzen, zurück auf den Gehweg
				var there := StreetRoute.from_points(PackedVector2Array([_free_lane_point(side, lane_before, comfort), entry.approach]), 0.35)
				actions.append({"type": "walk", "route": there, "to": there.length(), "from_here": true})
				var sit := {"type": "sit", "seat": entry.seat, "spot": entry.pos, "face": entry.face, "height": entry.height,
					"time": _rng.randf_range(GameConfig.passerby_seat_time.x, GameConfig.passerby_seat_time.y)}
				if float(entry.front) >= 0.0:
					sit.front = entry.front
				actions.append(sit)
				var back := StreetRoute.from_points(PackedVector2Array([entry.approach, _free_lane_point(side, cursor, comfort)]), 0.35)
				actions.append({"type": "walk", "route": back, "to": back.length(), "from_here": true})
			"shop":
				if side != int(event.shop.side):
					continue
				var lane_before := _ahead(float(event.s) - dir * 1.2, cursor, dir)
				actions.append({"type": "walk", "route": sidewalks[side], "to": lane_before})
				cursor = lane_before + dir * 2.4
				actions.append_array(homes.shop_visit_actions(event.shop, _free_lane_point(side, lane_before, comfort),
					_free_lane_point(side, cursor, comfort)))
			"pause":
				if (event.s - cursor) * dir < 1.0:
					continue
				cursor = _ahead(event.s, cursor, dir)
				actions.append({"type": "walk", "route": sidewalks[side], "to": cursor})
				# Seit Etappe 6h: eine Animation (umschauen, strecken, gähnen, seufzen, auf die Uhr schauen)
				var pause := ChibiPasserbyModel._weighted(_rng, GameConfig.passerby_pause_clips, &"look_around")
				actions.append({"type": "stand", "anim": &"idle", "pause": pause,
					"time": _rng.randf_range(GameConfig.passerby_pause_time.x, GameConfig.passerby_pause_time.y)})
			"library":
				if side == 1 and (event.s - cursor) * dir > 0.0:
					cursor = event.s
					actions.append({"type": "walk", "route": sidewalks[side], "to": cursor, "passing": "library"})
					# Seit Etappe 7: vielleicht hinein (entscheidet die Bücherei erst hier – Öffnungszeit, Schild, Platz)
					var rejoin := _free_lane_point(side, cursor + dir * 1.5, comfort)
					actions.append({"type": "call", "callable": func(w: Passerby) -> Array:
						return library.offer_visit(w, rejoin) if library else []})
			"garden":
				var join_s: float = event.s - dir * 1.5
				if side != 1 or (join_s - cursor) * dir < 0.0:
					continue
				actions.append({"type": "walk", "route": sidewalks[side], "to": join_s})
				cursor = event.s + dir * 1.5
				actions.append_array(_garden_actions(event.seat, _free_lane_point(side, join_s, comfort),
					_free_lane_point(side, cursor, comfort)))
	# 3. bis zum Ziel
	if end_place != "":
		var points := _alley_points(end_place)
		points.reverse()
		var join := _free_lane_point(side, end_s - dir * 1.5, comfort)
		actions.append({"type": "walk", "route": sidewalks[side], "to": end_s - dir * 1.5})
		var full := PackedVector2Array([join])
		full.append_array(points)
		var route := StreetPaths.alley_route(full, _alley_half(end_place))
		actions.append({"type": "walk", "route": route, "to": route.length(), "alley": "in", "half": _alley_half(end_place)})
		var last := full[full.size() - 1]
		var before := full[full.size() - 2]
		actions.append({"type": "leave", "gate": true, "face": (last - before).normalized()})
	else:
		actions.append({"type": "walk", "route": sidewalks[side], "to": end_s})
		actions.append({"type": "leave", "gate": false})
	return {"start": start_pos, "face": face, "side": start_side, "speed": speed, "comfort": comfort, "actions": actions}


## In den Garten am Ende der Gasse, auf die Bank setzen, zurück auf den Gehweg: von "join"
## (auf dem Gehweg vor der Gasse) bis "rejoin" (ein Stück weiter in Laufrichtung). Seit Zettel 04 der Oase auch auf Bänke und
## Stühle, die im Garten aufgestellt sind: der Weg dorthin führt um alle Möbel herum (GardenArea.find_path).
func _garden_actions(seat: SeatPoint, join: Vector2, rejoin: Vector2) -> Array[Dictionary]:
	var alley := StreetPaths.library_alley_points()
	var inside := PackedVector2Array()
	var face := Vector2.ZERO
	var half := GARDEN_HALF_WIDTH
	if seat.has_meta("approach"):
		# Rundbank am Baum: die Gasse hinauf, quer hinüber
		var approach: Vector2 = seat.get_meta("approach")
		inside = PackedVector2Array([Vector2(alley[1].x, approach.y), approach])
		face = seat.get_meta("face")
	else:
		inside = garden_seat_way(seat)
		if inside.is_empty():
			return []
		stat_garden_furniture += 1
		var forward := seat.global_basis.z
		face = Vector2(forward.x, forward.z).normalized()
		half = GARDEN_FURNITURE_HALF_WIDTH   # zwischen Möbeln: schmal
	var points_in := PackedVector2Array([join, alley[2], alley[1]])
	points_in.append_array(inside)
	var points_out := inside.duplicate()
	points_out.reverse()
	points_out.append_array(PackedVector2Array([alley[1], alley[2], rejoin]))
	# Schmaler Streifen: im Garten geht man dicht an der Bank vorbei
	var way_in := StreetPaths.alley_route(points_in, half)
	var way_out := StreetPaths.alley_route(points_out, half)
	var sit_time := _rng.randf_range(GameConfig.passerby_garden_time.x, GameConfig.passerby_garden_time.y)
	var actions: Array[Dictionary] = [
		{"type": "walk", "route": way_in, "to": way_in.length(), "alley": "garden_in", "half": half},
		{"type": "sit", "seat": seat, "spot": _to_local2(seat.global_position), "face": face, "time": sit_time,
			"height": to_local(seat.global_position).y},
		{"type": "walk", "route": way_out, "to": way_out.length(), "alley": "garden_out", "half": half},
	]
	return actions


## Weg im Garten vom Ende der Gasse bis vor einen Sitzplatz auf einem Gartenmöbel (x/z unter „Outside“), leer = keiner.
func garden_seat_way(seat: SeatPoint) -> PackedVector2Array:
	var garden := _garden_area()
	if garden == null or not garden.nav_ready():
		return PackedVector2Array()
	var approach := garden.seat_approach(seat)
	if approach == Vector2.INF:
		return PackedVector2Array()
	var entry := Vector2(StreetPaths.library_alley_points()[1].x, _garden_entry_z())
	return garden.find_path(entry, approach)


## Wo man aus der Gasse auf den Rasen des Gartens kommt (z, hinter dem Pub).
func _garden_entry_z() -> float:
	var first: String = GameConfig.alley_house_types[0] if not GameConfig.alley_house_types.is_empty() else ""
	return StreetLayout.recess_z() + (HouseTypes.depth_of(first) if first != "" else 0.0) + 0.5


func _garden_area() -> GardenArea:
	return get_tree().get_first_node_in_group(GardenArea.GROUP) as GardenArea


## Weg vom Gehweg der Bücherei durch die Gasse bis zu einem Punkt im Garten (Geschichte: Lichterfest); leer = keiner.
func garden_walk(target: Vector2) -> Array[Dictionary]:
	var garden := _garden_area()
	if garden == null or not garden.nav_ready():
		return []
	var alley := StreetPaths.library_alley_points()
	var inside := garden.find_path(Vector2(alley[1].x, _garden_entry_z()), target)
	if inside.is_empty():
		return []
	var join_s := centerline.project(alley[2]).x
	var points := PackedVector2Array([_free_lane_point(1, join_s, 0.5), alley[2], alley[1]])
	points.append_array(inside)
	var way := StreetPaths.alley_route(points, GARDEN_FURNITURE_HALF_WIDTH)
	return [{"type": "walk", "route": sidewalks[1], "to": join_s},
		{"type": "walk", "route": way, "to": way.length(), "alley": "garden_in", "half": GARDEN_FURNITURE_HALF_WIDTH}]


## Sitzt (oder setzt sich gleich) jemand auf einem Platz direkt daneben?
func _seat_taken_near(entry: Dictionary) -> bool:
	for other in _street_seats:
		if other != entry and is_instance_valid(other.seat) and not (other.seat as SeatPoint).is_free() \
				and (other.pos as Vector2).distance_to(entry.pos) < 1.3:
			return true
	return false


## Ein freier Sitzplatz im Garten (zufällig) oder null – die Plätze an der Straße plant _plan_walker. Seit Zettel 04 der Oase auch
## Plätze auf Gartenmöbeln, zu denen ein Weg führt.
func _free_seat() -> SeatPoint:
	var free := _seats.filter(func(seat: SeatPoint) -> bool: return is_instance_valid(seat) and seat.is_free() and not seat is StreetSeat)
	var garden := _garden_area()
	if garden and garden.nav_ready():
		for seat in garden.garden_seats():
			if seat.is_free() and not garden_seat_way(seat).is_empty():
				free.append(seat)
	return free[_rng.randi() % free.size()] if not free.is_empty() else null


## Alle Sitzplätze dieser Figur wieder freigeben (umgedreht oder verschwunden) – auch auf Gartenmöbeln.
func release_seat(walker: Passerby) -> void:
	var seats: Array[SeatPoint] = _seats.duplicate()
	var garden := _garden_area()
	if garden:
		seats.append_array(garden.garden_seats())
	for seat_any: Variant in seats:
		if is_instance_valid(seat_any) and (seat_any as SeatPoint).occupant == walker:
			(seat_any as SeatPoint).occupant = null


## Nach dem Aufstehen nur diesen einen Platz freigeben (seit der Testrunde „Story“): Vielleicht ist für später noch ein zweiter
## reserviert – erst die Bank an der Straße oder ein Sessel in der Bücherei, dann eine Bank im Garten. Würden alle frei, setzte
## sich dort jemand anderes hin, und die beiden saßen ineinander. Plätze in der Bücherei gibt LibraryVisits selbst frei.
func leave_seat(walker: Passerby, seat: Variant) -> void:
	if not is_instance_valid(seat) or (seat as SeatPoint).occupant != walker:
		return
	var garden := _garden_area()
	if _seats.has(seat) or (garden and garden.garden_seats().has(seat)):
		(seat as SeatPoint).occupant = null


## Nie rückwärts: "to" frühestens bei "cursor" (in Laufrichtung dir).
func _ahead(to: float, cursor: float, dir: int) -> float:
	return to if (to - cursor) * dir >= 0.0 else cursor


## Die Spielfigur versperrt den Weg schon lange: Der Passant dreht um. Auf dem Gehweg geht er
## zum anderen Straßenende, in einer Gasse zurück zum Tor (wenn er herauskam) bzw. zurück auf
## die Straße und dort zu einem Ende (wenn er hineinwollte). Vor Schaufenstern wartet er weiter.
func turn_around(walker: Passerby) -> void:
	var action := walker.get_action()
	if action.get("type") != "walk":
		return
	var route: StreetRoute = action.route
	var actions: Array[Dictionary] = []
	if is_centerline(route):
		var to_end := -0.5 if walker.get_direction() > 0 else centerline.length() + 0.5
		actions.append({"type": "walk", "route": sidewalks[walker.side], "to": to_end})
		actions.append({"type": "leave", "gate": false})
	elif action.get("alley") == "out":
		actions.append({"type": "walk", "route": route, "to": 0.0})
		actions.append({"type": "leave", "gate": true, "face": (route.points[0] - route.points[1]).normalized()})
	elif action.get("visit", false):
		walker.skip_visit()
		return
	elif not is_centerline(route) and action.get("alley", "") == "":
		walker.skip_action()  # kurzer Weg (z. B. vom Schaufenster zurück): einfach weiter
		return
	elif action.get("alley") == "garden_in":
		# Doch nicht in den Garten: zurück auf den Gehweg und zu einem Ende
		release_seat(walker)
		var to_end := -0.5 if _rng.randf() < 0.5 else centerline.length() + 0.5
		actions.append({"type": "walk", "route": route, "to": 0.0})
		actions.append({"type": "walk", "route": sidewalks[walker.side], "to": to_end})
		actions.append({"type": "leave", "gate": false})
	elif action.get("alley") == "garden_out":
		return  # auf dem Rückweg aus dem Garten: warten, bis der Weg frei ist
	elif action.get("alley") == "in":
		var to_end := -0.5 if _rng.randf() < 0.5 else centerline.length() + 0.5
		actions.append({"type": "walk", "route": route, "to": 0.0})
		actions.append({"type": "walk", "route": sidewalks[walker.side], "to": to_end})
		actions.append({"type": "leave", "gate": false})
	else:
		return
	walker.replace_actions(actions)


## Punkt auf einem Gehweg (bequeme Lage pref zwischen innen und außen).
func _lane_point(side: int, s: float, pref: float) -> Vector2:
	var route: StreetRoute = sidewalks[side]
	var comfort := route.comfort_at(s)
	return route.point_at(s, lerpf(comfort.x, comfort.y, pref))


## Wie _lane_point, aber nie dicht an einem festen Hindernis (Kiste, Kübel, Laterne): Dort
## beginnen oder enden Wege in Gassen – sonst bliebe man direkt daneben stehen.
func _free_lane_point(side: int, s: float, pref: float) -> Vector2:
	for p in [pref, 0.0, 1.0, 0.5, 0.25, 0.75]:
		var point := _lane_point(side, s, p)
		var free := true
		for obstacle in _static_obstacles:
			if point.distance_to(obstacle.pos) < float(obstacle.radius) + 0.45:
				free = false
				break
		if free:
			return point
	return _lane_point(side, s, pref)


## Weg in einer Gasse: vom Tor (Ort zum Erscheinen) bis zur Einmündung.
func _alley_points(place: String) -> PackedVector2Array:
	var points := StreetPaths.library_alley_points() if place == "alley" else StreetPaths.opposite_alley_points()
	for entry in _places:
		if entry.place == place and entry.kind == "walker":
			points[0] = entry.pos
	return points


func _alley_half(place: String) -> float:
	return StreetPaths.library_alley_half_width() if place == "alley" else StreetPaths.opposite_alley_half_width()


# --- Lieferwagen ---

## Gibt es einen Lieferwagen? (Sonst liefert der DeliveryManager wie früher direkt.)
func has_van() -> bool:
	return _van != null or not _started  # vor dem Start: Bestellungen warten auf den Wagen


## Der Lieferwagen soll losfahren (vom DeliveryManager). false = er ist noch unterwegs.
func send_van(manager: DeliveryManager) -> bool:
	if _van == null or _van.active or _van_manager != null:
		return false
	_van_manager = manager
	return true


## Wo gerade jemand steht (Spielfigur, Passanten) – dort stellt der Wagen keinen Karton ab.
func blocking_points() -> Array[Vector3]:
	var points: Array[Vector3] = []
	if _player:
		points.append(_player.global_position)
	for walker in _walkers:
		points.append(walker.global_position)
	return points


## Startet den Lieferwagen am Anfang der Straße, sobald es dort niemand sieht und vor ihm
## niemand fährt.
func _spawn_van() -> void:
	if _van_manager == null or _van.active:
		return
	var start := road_route.point_at(0.0, _van.lane())
	if not _van_way_free() or is_visible_spot(start, 2.2, 2.5):
		return
	_van.start_trip(road_route, _van_stop_s(), _van_stop_lat(), _van_manager)
	_van_manager = null
	_van.set_shadows(false)
	_vehicles.append(_van)
	appeared.emit(_van, _van.pos)


## Darf der Lieferwagen losfahren? (seit Etappe 4g weniger streng als direction_free: Er
## wartet nur, wenn am Start jemand fährt oder er ein langsameres Fahrzeug vor ihm einholen
## würde – vor seinem Halt oder danach bis zum Straßenende. Er überholt nie.)
func _van_way_free() -> bool:
	var speed := GameConfig.delivery_van_speed
	var stop := _van_stop_s()
	var length := road_route.length()
	# Annahme: Am Laden steht er mindestens so lange (Tür, ein paar Kartons)
	var pause := 3.0
	for other in _vehicles:
		if other.direction != 1:
			continue
		var s0 := other.get_s()
		if s0 < 30.0 or other.has_method("is_delivering"):
			return false
		var v := other.cruise_speed
		if v >= speed - 0.01:
			continue
		if s0 * speed / (speed - v) < stop + 2.0:
			return false
		var lead := s0 + v * (stop / speed + pause) - stop
		if stop + lead * speed / (speed - v) < length:
			return false
	return true


## Hier hält der Wagen: Seine Tür steht vor der Mitte der Kartonreihe (Lieferort).
func _van_stop_s() -> float:
	var deliveries := get_tree().get_first_node_in_group(DeliveryManager.GROUP) as DeliveryManager
	var target := Vector2(0.0, StreetLayout.road_center_z())
	if deliveries:
		var along := deliveries.stack_direction.normalized() * GameConfig.delivery_stacks_per_row * DeliveryManager.STACK_SPACING / 2.0
		target = _to_local2(deliveries.global_position + deliveries.global_basis * along)
	return centerline.project(target).x - _van.door_point.z


## Dicht am Bordstein der Bücherei-Seite.
func _van_stop_lat() -> float:
	return GameConfig.street_width / 2.0 - 0.22 - _van.width / 2.0


# --- Fahrräder und Autos ---

func _spawn_vehicles(delta: float) -> void:
	if _van:
		_spawn_van()
	var calm := maxf(0.2, activity())
	_bike_timer -= delta
	if _bike_timer <= 0.0:
		if _idle_bikes.is_empty() or activity() <= 0.0 or not _start_vehicle(_idle_bikes, "bike",
				_rng.randf_range(GameConfig.bike_speed_range.x, GameConfig.bike_speed_range.y)):
			_bike_timer = 1.0
		else:
			_bike_timer = _rng.randf_range(GameConfig.bike_interval.x, GameConfig.bike_interval.y) / calm
	_car_timer -= delta
	if _car_timer <= 0.0:
		if _idle_cars.is_empty() or activity() <= 0.0 or not _start_vehicle(_idle_cars, "car", GameConfig.car_speed):
			_car_timer = 1.0
		else:
			_car_timer = _rng.randf_range(GameConfig.car_interval.x, GameConfig.car_interval.y) / calm


## Ein Fahrzeug an einem Straßenende losschicken – nur, wenn der Ort nicht im Blick ist und es
## dort niemanden einholen würde (in jeder Richtung höchstens ein langsameres Fahrzeug vorn).
func _start_vehicle(pool: Array[StreetVehicle], kind: String, cruise: float) -> bool:
	var starts := _places.filter(func(p: Dictionary) -> bool: return p.kind == kind and p.place in ["east", "west"])
	starts.shuffle()
	for start in starts:
		var dir := 1 if start.place == "east" else -1
		# Wartet der Lieferwagen auf seinen Start, fährt in seiner Richtung niemand Neues los
		if dir == 1 and _van_manager != null:
			continue
		if not direction_free(dir, cruise) or is_visible_spot(start.pos, 1.8, 2.5):
			continue
		var vehicle: StreetVehicle = pool.pop_at(_rng.randi() % pool.size())
		var color: Color = GameConfig.car_colors[_rng.randi() % GameConfig.car_colors.size()] \
			if not GameConfig.car_colors.is_empty() else Color.WHITE
		if kind == "bike":
			color = Color.from_hsv(_rng.randf(), _rng.randf_range(0.3, 0.55), _rng.randf_range(0.45, 0.75))
		vehicle.randomize_look(_rng, color)
		vehicle.begin(road_route, dir, cruise)
		vehicle.set_shadows(false)
		_vehicles.append(vehicle)
		appeared.emit(vehicle, vehicle.pos)
		return true
	return false


## Darf in dieser Richtung ein neues Fahrzeug (mit diesem Tempo) losfahren? Nicht, solange
## vorn eins am Anfang der Strecke steht oder ein langsameres unterwegs ist (das neue würde es
## einholen) – so muss niemand überholen.
func direction_free(dir: int, cruise: float) -> bool:
	var start := 0.0 if dir > 0 else centerline.length()
	for other in _vehicles:
		if other.direction != dir:
			continue
		if absf(other.get_s() - start) < 30.0 or other.cruise_speed < cruise - 0.01 or other.has_method("is_delivering"):
			return false
	return true


# --- Detailstufe und Schatten ---

func _update_detail() -> void:
	var started := HitchLog.begin()
	_update_detail_now()
	HitchLog.end(started, "Detailstufen Straße")


func _update_detail_now() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var preset := Settings.get_graphics_preset()
	var shadow_distance := float(preset.get("street_shadow_distance", 15.0))
	var detail_distance := float(preset.get("street_shadow_detail", 0.0))
	for walker in _walkers:
		var distance := camera.global_position.distance_to(walker.global_position)
		walker.set_shadows(0 if distance >= shadow_distance else (2 if distance < detail_distance else 1))
	for vehicle in _vehicles:
		var distance := camera.global_position.distance_to(vehicle.global_position)
		vehicle.set_shadows(distance < shadow_distance)
