class_name CatLife
extends Node3D
## Katzen auf der Straße (seit Etappe 6g, verfeinert in 6h). Entsteht beim Start des Straßenlebens als Kind von
## StreetLife ("Outside/StreetLife/Cats") und wird von StreetLife.step mitbewegt.
##
## Jede Katze hat ihr eigenes Aussehen (GameConfig.cat_looks). Ab und zu (cat_interval) kommt eine vorbei – nur von
## den verdeckten Straßenenden her und nur dorthin zurück (verschwindet erst, wenn niemand hinschaut). Unterwegs:
## - läuft frei: mal an der Hauswand, mal mitten auf dem Gehweg, in Bögen; bleibt stehen und schnuppert,
## - setzt sich auf Bänke, Stühle, Fensterbänke und Stufen (ausgemessen: nur, was an der Hauswand hängt), putzt
##   sich, streckt sich, schläft eingerollt; springt immer vorwärts hinauf und herunter (vorher umdrehen),
## - schaut durchs Schaufenster der Bücherei (Kopf hoch),
## - kommt bei offener Tür herein: Stufen hinaufhüpfen, Weg zwischen den Möbeln, in ein Katzenkörbchen (bevorzugt),
##   sonst auf einen Sessel/ein Sofa, sonst auf einen Teppich; schnurrt, geht irgendwann wieder. Ist die Tür zu,
##   wartet sie seitlich unter dem Einwurf (draußen) bzw. neben der Tür (drinnen) – nie im Schwenkbereich,
## - spielt mit Spielzeug (Maus, Wollknäuel, Federbüschel, Ball): anstupsen, hinterher, draufspringen, tragen;
##   lässt es manchmal an einer Hauswand oder Laterne liegen – eine andere Katze findet es später,
## - lauert Vögeln am Boden auf (geduckt, anschleichen, Sprung) – die Vögel fliegen immer rechtzeitig weg,
## - spielt mit einer zweiten Katze Fangen.
## Über die Straße: am Bordstein warten, bis kein Fahrzeug kommt, hinunter auf die Fahrbahn, hinüber, hinauf.

const SPOTS_FILE := "res://data/animals/spots.json"
## Spielzeuge: Szene je Art
const TOYS := {"mouse": "res://assets/models/animals/cat_toy.glb", "yarn": "res://assets/models/animals/toy_yarn.glb",
	"feather": "res://assets/models/animals/toy_feather.glb", "ball": "res://assets/models/animals/toy_ball.glb"}
## Raster für Wege in der Bücherei (m) und was dort im Weg ist (world, furniture)
const GRID_CELL := 0.15
const FURNITURE_MASK := 1 | 8
## Abstand der Wege zur Hauswand und zu festen Hindernissen (m)
const WALL_GAP := 0.1
const STATIC_GAP := 0.24
## Zwischen Deko und Hauswand darf die Katze hindurch, wenn so viel Platz bleibt (m bis zum Rand des Hindernisses)
const DECO_GAP := 0.14
## Weicher Gang an der Hauswand: Nischen und Rücksprünge in diesem Umkreis (m) zählen nicht
const WALL_SMOOTH := 1.6
## Gartenmauern: Höhe der Mauerkrone über dem Gehweg (m), mindestens so lang (m)
const WALL_MIN_H := 0.55
const WALL_MAX_H := 0.78
const WALL_MIN_LENGTH := 1.4
## Sitzen auf einer Kante (Animation sit_ledge): so weit vor der Hinterkante sitzt die Mitte der Katze (der Schwanz
## hängt dahinter hinunter), so weit reichen die Vorderpfoten nach vorn – junge bzw. große Katze, Größe 1 (gemessen)
const TAIL_EDGE := 0.155
const TAIL_EDGE_ADULT := 0.195
const PAWS := 0.05
const PAWS_ADULT := 0.08
const BLOCK_AHEAD := 0.55
## So weit vor der Kante landet eine Katze beim Sprung von einer Mauer (m ab der Mauerkante)
const JUMP_CLEAR := 0.5
## Eine Bank (Sitzplatz) so nah (m) vor der Stelle unter einer Fensterbank: erst auf die Bank, dann hinauf
const SILL_SEAT_REACH := 0.75
const BLOCK_SIDE := 0.22
## Abstand (m) zwischen zwei Katzen: Warteplätze an der Tür, und so nah aneinander ruhen sie nie (steckten sonst ineinander)
const CAT_GAP := 0.5
const CAT_REST_GAP := 0.34
## Gruppe der Katzenkörbchen-Plätze (Marker „CatSpot“ in Möbeln) und Unterkategorie der Körbchen
const CAT_SPOT_GROUP := "cat_spots"
## Abstand zu Möbeln im Garten (m, seit Zettel 04 der Oase)
const GARDEN_FURNITURE_GAP := 0.2

var street: StreetLife
## Zähler für das Prüfwerkzeug
var visible_spawns := 0
var visible_exits := 0
var visits := 0
var entered := 0
var hunts := 0
var plays := 0
var meetings := 0
var wall_walks := 0
var rubs := 0

var _outside: Node3D
var _rng := RandomNumberGenerator.new()
var _pool: Array[StreetCat] = []
var _cats: Array[StreetCat] = []
var _timer := 0.0
var _scan := 0.0
## Fensterbänke und Stufen für Katzen: { pos (Welt), out, taken }
var _sills: Array[Dictionary] = []
var _door: Door
var _room: Room
## Spielzeug: alle Knoten, liegende ({ node, pos }), Besitzerin je Spielzeug
var _toys: Array[Node3D] = []
var _toy_tweens := {}
var _hunted := {}
## Gartenmauern (seit Etappe 6h): { a, b (Welt, Mitte der Krone, Enden), out (zur Straße), s_a, s_b, side, taken }
var _walls: Array[Dictionary] = []
## Gegenstände, an denen genug Platz zum Reiben ist (beim Start ausgemessen, siehe _rub_samples)
var _rub_spots: Array[Dictionary] = []
## Begegnungen zweier Katzen: "id_id" -> Zeit bis zur nächsten möglichen
var _met := {}
## Prüfwerkzeug: so oft auf eine Fensterbank gesprungen; Spielzeug geworfen, Katze hinterher
var sill_sits := 0
var throws := 0
var chases := 0
## Gartenhof der Baumgasse (seit der Nachbesserung 3 von 6h): Abstecher dorthin, Jagden dort
var garden_visits := 0
## Katzen, die gerade weitergeschickt werden (resume)
var _resuming := {}
## Warteplätze an der Ladentür: Katze → Platz (gilt, solange sie dort wartet oder dorthin unterwegs ist; _wait_spot)
var _door_waits := {}
## Prüfwerkzeug: über eine Bank aufs Fensterbrett gesprungen
var bench_hops := 0
var court_hunts := 0
## Lage von Gasse und Hof (unter "Outside", x/z), siehe _setup_garden; leer = Gasse ohne Garten
## Prüfwerkzeug: so oft auf ein Gartenmöbel gesprungen (seit Zettel 04 der Oase)
var garden_furniture_sits := 0
var _garden := {}


func setup(life: StreetLife) -> void:
	street = life
	_outside = life.get_parent() as Node3D
	_rng.randomize()
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(SPOTS_FILE)) if FileAccess.file_exists(SPOTS_FILE) else null
	if data is Dictionary:
		# Fensterbänke und Gartenmauern (seit der Nachbesserung von 6h direkt gemessen, siehe bake_animal_spots)
		var sills: Array = data.get("sills", [])
		for p: Dictionary in sills:
			_sills.append({"pos": _outside.to_global(Vector3(p.pos[0], p.pos[1], p.pos[2])),
				"out": Vector3(p.out[0], 0.0, p.out[1]).normalized(), "depth": float(p.get("depth", 0.12)),
				"length": float(p.get("length", 0.4)), "taken": null})
		if sills.is_empty():
			for p: Dictionary in data.get("perches", []):
				if p.get("cat", false):
					_sills.append({"pos": _outside.to_global(Vector3(p.pos[0], p.pos[1], p.pos[2])),
						"out": Vector3(p.out[0], 0.0, p.out[1]).normalized(), "depth": 0.15, "length": 0.4, "taken": null})
		var walls: Array = data.get("walls", [])
		if walls.is_empty():
			_collect_walls(data.get("perches", []))
		for w: Dictionary in walls:
			_add_measured_wall(w)
	for o in street.get_static_obstacles():
		var lage := street.centerline.project(o.pos)
		if float(o.radius) > 0.5 or absf(lage.y) < GameConfig.street_width / 2.0 + 0.3:
			continue
		var samples := _rub_samples(o, 1 if lage.y > 0.0 else -1)
		var best := 0
		var run := 0
		for k in 48:
			run = run + 1 if samples.ok[k % 24] else 0
			best = maxi(best, run)
		if best >= 6:
			_rub_spots.append(o)
	_door = get_tree().get_first_node_in_group("doors") as Door
	_room = _outside.get_parent().get_node_or_null("GroundFloorRoom") as Room
	_setup_garden()
	_build_pool()
	_build_toys()
	_place_start_toys()
	_timer = _rng.randf_range(GameConfig.cat_first_delay.x, GameConfig.cat_first_delay.y)


## Zum Start liegen ein paar Spielzeuge auf dem Gehweg in der Nähe der Bücherei (zum Aufheben und Werfen, seit der
## Nachbesserung von 6h) – an der Hauswand, nicht auf der Fahrbahn.
func _place_start_toys() -> void:
	var entrance_s := street.centerline.project(StreetPaths.library_entrance()).x
	for k in GameConfig.toy_start_count:
		var toy := _free_toy()
		if toy == null:
			return
		var side := 1 if k % 2 == 0 else -1
		var spot := _side_point(side, entrance_s + _rng.randf_range(-7.0, 7.0), 0.15)
		toy.visible = true
		toy.global_transform = Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), spot + Vector3.UP * 0.015)
		toy.set_meta("loose", true)
		toy.set_meta("left_by", null)


## Gartenmauern aus den ausgemessenen Plätzen: niedrige Plätze (Art "low") in Kronenhöhe je Haus, entlang der
## Hausfront sortiert und an Lücken (Gartenpforte) geteilt; jede Strecke wird zu einem Weg auf der Mitte der Krone.
func _collect_walls(perches: Array) -> void:
	var by_house := {}
	for p: Dictionary in perches:
		var h := float(p.pos[1])
		if p.get("kind", "") != "low" or h < WALL_MIN_H or h > WALL_MAX_H:
			continue
		var key := String(p.get("house", ""))
		if not by_house.has(key):
			by_house[key] = []
		(by_house[key] as Array).append(p)
	for key: String in by_house:
		var list: Array = by_house[key]
		if list.size() < 6:
			continue
		var out := Vector2(list[0].out[0], list[0].out[1]).normalized()
		var along := Vector2(-out.y, out.x)
		var items: Array = []
		for p: Dictionary in list:
			var q := Vector2(p.pos[0], p.pos[2])
			items.append([q.dot(along), q.dot(out), float(p.pos[1])])
		items.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
		var start := 0
		for i in range(1, items.size() + 1):
			if i == items.size() or float(items[i][0]) - float(items[i - 1][0]) > 0.6:
				_add_wall(items.slice(start, i), along, out)
				start = i


func _add_wall(items: Array, along: Vector2, out: Vector2) -> void:
	if items.size() < 4:
		return
	var u0 := float(items[0][0]) + 0.12
	var u1 := float(items[-1][0]) - 0.12
	var vs: Array = items.map(func(x: Array) -> float: return x[1])
	var hs: Array = items.map(func(x: Array) -> float: return x[2])
	var v: float = (float(vs.min()) + float(vs.max())) / 2.0
	if u1 - u0 < WALL_MIN_LENGTH or float(vs.max()) - float(vs.min()) > 0.3 or float(hs.max()) - float(hs.min()) > 0.04:
		return
	var h: float = hs.reduce(func(acc: float, x: float) -> float: return acc + x, 0.0) / hs.size()
	var ends: Array[Vector3] = []
	var lages: Array[Vector2] = []
	for u: float in [u0, u1]:
		var q: Vector2 = along * u + out * v
		ends.append(_outside.to_global(Vector3(q.x, h, q.y)))
		lages.append(street.centerline.project(q))
	_walls.append({"a": ends[0], "b": ends[1], "out": Vector3(out.x, 0.0, out.y), "s_a": lages[0].x, "s_b": lages[1].x,
		"side": 1 if lages[0].y > 0.0 else -1, "taken": null})


## Gartenmauer aus der Messung (a, b = Mittellinie der Krone, Höhe über dem Gehweg; out = zur Straße).
func _add_measured_wall(w: Dictionary) -> void:
	var a := Vector3(w.a[0], w.a[1], w.a[2])
	var b := Vector3(w.b[0], w.b[1], w.b[2])
	var la := street.centerline.project(Vector2(a.x, a.z))
	var lb := street.centerline.project(Vector2(b.x, b.z))
	_walls.append({"a": _outside.to_global(a), "b": _outside.to_global(b), "out": Vector3(w.out[0], 0.0, w.out[1]).normalized(),
		"s_a": la.x, "s_b": lb.x, "side": 1 if la.y > 0.0 else -1, "width": float(w.get("width", 0.3)), "taken": null})


## Metadaten lesen, die fehlen dürfen (set_meta(…, null) löscht sie – dann gilt null).
static func _meta(obj: Object, key: String) -> Variant:
	return obj.get_meta(key) if obj.has_meta(key) else null


## Höhe des Gehwegs (Welt-y).
func street_level_y() -> float:
	return _outside.global_position.y


## Ist die Spielfigur gerade in der Bücherei? (Schnurren drinnen nur dann hörbar)
func player_inside() -> bool:
	var player := street.get_player()
	return player != null and _room != null and _room.is_inside_build_area(player.global_position)


## Die Gartenmauern (für das Prüfwerkzeug und Testbilder).
func get_walls() -> Array[Dictionary]:
	return _walls


func seed_random(value: int) -> void:
	_rng.seed = value


func get_cats() -> Array[StreetCat]:
	return _cats


func _build_pool() -> void:
	var scene := load(GameConfig.cat_scene) as PackedScene
	var adult_scene := load(GameConfig.cat_adult_scene) as PackedScene
	if scene == null:
		return
	for i in GameConfig.cat_looks.size():
		var big := bool(GameConfig.cat_looks[i].get("adult", false)) and adult_scene != null
		var cat := (adult_scene if big else scene).instantiate() as StreetCat
		cat.name = "Cat%d" % (i + 1)
		cat.life = self
		cat.look = i
		add_child(cat)
		var look: Dictionary = GameConfig.cat_looks[i]
		# je Katze eigene Material-Kopien (Kennung cat_<n>): das Fell malt auch Augen und Blinzeln dieser Katze
		var fur := "Katze Fell groß" if big else "Katze Fell"
		cat.apply_look("cat_%d" % i, {fur: look.fur},
			{fur: {"tabby": float(look.get("tabby", 0.0)), "tabby_color": look.get("tabby_color", Color.WHITE),
				"second_color": look.fur2, "third_color": look.get("back", look.fur), "mask_from": float(look.get("patches", 0.55)),
				"mask_soft": 0.3, "eye_color": look.eye}})
		cat.scale = Vector3.ONE * float(look.get("size", 1.0))
		cat.radius = (0.2 if big else 0.2) * cat.scale.x  # große Katzen sind größer gesetzt (size)
		cat.finished.connect(_on_finished)
		_pool.append(cat)


func _build_toys() -> void:
	for kind in TOYS:
		var scene := load(TOYS[kind]) as PackedScene
		if scene == null:
			continue
		var toy := scene.instantiate() as Node3D
		toy.name = "Toy_" + kind
		toy.set_meta("kind", kind)
		toy.set_meta("loose", false)
		add_child(toy)
		toy.visible = false
		_toys.append(toy)
		# zum Aufheben für die Spielfigur (seit der Nachbesserung von 6h; nur, wenn es frei liegt)
		var pick := Interactable.new()
		pick.name = "Interactable"
		pick.prompt_text = "Nehmen"
		pick.is_enabled = false
		var shape := CollisionShape3D.new()
		var sphere := SphereShape3D.new()
		sphere.radius = 0.13
		shape.shape = sphere
		shape.position = Vector3(0.0, 0.05, 0.0)
		pick.add_child(shape)
		toy.add_child(pick)
		pick.interacted.connect(func(who: Node) -> void: _player_takes(toy, who))


# --- Ablauf ---

func step(delta: float) -> void:
	for cat in _cats.duplicate():
		cat.step(delta)
	_step_flights(delta)
	_timer -= delta
	if _timer <= 0.0:
		_timer = _rng.randf_range(GameConfig.cat_interval.x, GameConfig.cat_interval.y)
		if StreetHomes.is_quiet_time():
			_timer *= GameConfig.cat_night_interval_factor  # nachts nur ab und zu eine Katze
		if GameConfig.weather_enabled and (Weather.is_raining() or Weather.is_snowing()):
			_timer *= GameConfig.cat_rain_interval_factor  # bei Regen und Schneefall bleiben die meisten Katzen drinnen
		_spawn()
	_scan -= delta
	if _scan <= 0.0:
		_scan = 0.4
		_look_around()
		_update_toy_pickups()


func _spawn() -> void:
	if _cats.size() >= GameConfig.cat_count or _pool.is_empty():
		return
	# Manchmal kommt eine Katze aus der Gasse neben der Bücherei (seit Etappe 6j; vorher nur über die Straßenenden)
	if _rng.randf() < GameConfig.cat_alley_start_chance and _spawn_from_alley():
		return
	var start := _pick_end({})
	if start.is_empty():
		_timer = 3.0
		return
	var pair := _cats.is_empty() and _pool.size() >= 2 and GameConfig.cat_count >= 2 and _rng.randf() < GameConfig.cat_play_chance * 0.6
	var leader := _take_cat()
	var exit := _pick_end(start)
	if exit.is_empty():
		exit = start
	var actions: Array[Dictionary] = []
	var from := _side_point(start.side, start.s)
	actions.append(_walk([_ground(start.pos), from]))
	if pair:
		# Fangen: die erste rennt ein Stück, wartet geduckt, rennt weiter; die zweite rennt hinterher
		var dir := signf(exit.s - start.s) if exit.s != start.s else 1.0
		var s1: float = start.s + dir * _rng.randf_range(5.0, 7.0)
		var s2: float = s1 + dir * _rng.randf_range(4.0, 6.0)
		actions.append(_walk_along(start.side, start.s, s1, GameConfig.cat_run_speed, true))
		actions.append({"type": "anim", "anim": "crouch", "time": _rng.randf_range(1.0, 1.8)})
		actions.append(_walk_along(start.side, s1, s2, GameConfig.cat_run_speed, true))
		actions.append({"type": "anim", "anim": "groom", "time": _rng.randf_range(3.0, 5.0)})
		actions.append_array(_visit(start.side, s2, exit))
	else:
		actions.append_array(_visit(start.side, start.s, exit))
	var toy := _free_toy()
	if toy and _rng.randf() < GameConfig.cat_toy_chance:
		leader.give_toy(toy)
	leader.set_meta("plays", 0)
	leader.begin(_ground(start.pos), from - _ground(start.pos), actions)
	visits += 1
	if is_visible_point(leader.global_position + Vector3.UP * 0.2):
		visible_spawns += 1
	if pair:
		var chaser := _take_cat()
		var follow: Array[Dictionary] = [{"type": "anim", "anim": "idle", "time": 0.9},
			{"type": "follow", "cat": leader, "time": _rng.randf_range(9.0, 13.0), "distance": 0.65},
			{"type": "anim", "anim": "sit", "time": _rng.randf_range(2.0, 3.5)},
			{"type": "call", "callable": _continue_visit}]
		chaser.set_meta("plays", 0)
		chaser.begin(_ground(start.pos), from - _ground(start.pos), follow)
		visits += 1


## Eine Katze kommt hinten aus der Gasse (wo auch Passanten erscheinen: außer Sicht und weit weg von der Spielfigur), läuft
## durch die Gasse auf den Platz und macht dann ihren Besuch wie sonst. false = geht gerade nicht.
func _spawn_from_alley() -> bool:
	if _garden.is_empty() or not Expansions.is_done("garden"):
		return false
	var alley := StreetPaths.library_alley_points()
	if street.is_visible_spot(alley[0], 0.4, 0.3) or street.player_pos().distance_to(alley[0]) < GameConfig.passerby_spawn_player_distance:
		return false
	var plaza := alley[2]
	var s := street.centerline.project(plaza).x
	var exit := _pick_end({"s": s})
	if exit.is_empty():
		return false
	var cat := _take_cat()
	var start := _ground(alley[0])
	var actions: Array[Dictionary] = [_walk(_alley_way_out(start))]
	actions.append_array(_visit(1, s, exit))
	cat.set_meta("plays", 0)
	cat.begin(start, _ground(alley[1]) - start, actions)
	visits += 1
	if is_visible_point(cat.global_position + Vector3.UP * 0.2):
		visible_spawns += 1
	return true


func _take_cat() -> StreetCat:
	var cat: StreetCat = _pool.pop_at(_rng.randi() % _pool.size())
	_cats.append(cat)
	return cat


func _on_finished(cat: StreetCat) -> void:
	if not cat in _cats:
		return
	if is_visible_point(cat.global_position + Vector3.UP * 0.2):
		visible_exits += 1
	_release_claims(cat)
	var toy := cat.take_toy_away()
	if toy:
		_store_toy(toy)
	cat.reset()
	_cats.erase(cat)
	_pool.append(cat)


## Jemand versperrt den Weg: draußen in einem kleinen Bogen zur Straße hin außen herum; klappt das nicht
## (oder ist auch der Bogen versperrt), umkehren zum nächsten verdeckten Ende. Drinnen weiter warten.
func blocked(cat: StreetCat, dir: Vector3) -> void:
	# Stau-Wächter (seit dem zweiten Nachtest der Überarbeitung): steht ein Passant oder eine Katze direkt davor, tritt der
	# Passant beiseite oder die Katze schlüpft vorbei – sie wartet nur kurz, statt umzukehren
	var who := blocker_ahead(cat, dir)
	if who != null and street.unblock and street.unblock.cat_blocked(cat, who, dir):
		return
	# Auf dem Weg zum Warteplatz an der Tür steht jemand (seit Etappe 6j: z. B. jemand auf dem Stuhl neben der Treppe –
	# vorher blieb die Katze dort stehen und die nächste dahinter auf der Treppe auch): gleich hier auf die Tür warten
	var queued := cat.get_actions()
	if cat.get_action_type() == "walk" and not queued.is_empty() and String(queued[0].get("type", "")) == "wait_door":
		var door := StreetLayout.door_center()
		var face := Vector3(door.x, cat.global_position.y, door.z) - cat.global_position
		var waiting: Dictionary = queued[0].duplicate()
		waiting.face = face if face.length() > 0.05 else waiting.get("face", Vector3.FORWARD)
		var after: Array[Dictionary] = []
		after.assign(queued.slice(1))
		if not after.is_empty() and String(after[0].get("type", "")) == "walk":
			var pts: PackedVector3Array = after[0].get("points", PackedVector3Array())
			if pts.size() > 0:
				pts[0] = cat.global_position
				after[0] = after[0].duplicate()
				after[0].points = pts
		var actions: Array[Dictionary] = [waiting]
		actions.append_array(after)
		cat.replace_actions(actions)
		return
	if cat.inside:
		# drinnen kein Platz für Umwege: zwei Katzen auf demselben Weg warteten sonst ewig aufeinander (seit dem Test nach
		# Etappe 8b, vor dem Sessel) – nach kurzem Warten schlüpfen sie aneinander vorbei
		cat._action["pass_cats"] = true
		return
	# Auf der Treppe (seit Etappe 6j): oben wartet jemand an der Tür – hinsetzen, kurz warten, dann weiter (statt im Laufen
	# stehen zu bleiben; außen herum geht es auf der Treppe nicht)
	if on_stairs(cat.global_position) and cat.get_action_type() == "walk":
		var again: Dictionary = cat._action.duplicate()
		var pts: PackedVector3Array = again.get("points", PackedVector3Array())
		if pts.size() > 0:
			# vom jetzigen Platz aus weiter (schon gelaufene Punkte fallen weg)
			var left := PackedVector3Array([cat.global_position])
			left.append_array(pts.slice(clampi(cat._index, 1, pts.size())))
			again.points = left
		var retry: Array[Dictionary] = [{"type": "anim", "anim": "sit", "time": _rng.randf_range(2.5, 4.0)}, again]
		retry.append_array(cat.get_actions())
		cat.replace_actions(retry)
		return
	if not bool(cat._action.get("detour", false)) and not in_alley(cat.global_position):
		var local := _outside.to_local(cat.global_position)
		var lage := street.centerline.project(Vector2(local.x, local.z))
		var side := 1.0 if lage.y > 0.0 else -1.0
		var normal := street.centerline.normal_at(lage.x)
		var away := Vector3(normal.x, 0.0, normal.y) * -side
		var p1 := cat.global_position + away * 0.75 + dir * 0.35
		var p2 := p1 + dir * 1.4
		var p3 := cat.global_position + dir * 2.2
		var ok := true
		for p in [p1, p2]:
			var l := _outside.to_local(p)
			var lat := street.centerline.project(Vector2(l.x, l.z)).y
			if absf(lat) < GameConfig.street_width / 2.0 + 0.35 or not street.clear_of_static(Vector2(l.x, l.z), STATIC_GAP):
				ok = false
		if ok:
			var rest := cat.get_actions().duplicate()
			var walk := cat._action.duplicate()
			var path := PackedVector3Array([cat.global_position, p1, p2, p3])
			var actions: Array[Dictionary] = [{"type": "walk", "points": path, "speed": GameConfig.cat_walk_speed, "detour": true}]
			var pts: PackedVector3Array = walk.get("points", PackedVector3Array())
			if not pts.is_empty():
				var best := 0
				for i in pts.size():
					if pts[i].distance_to(p3) < pts[best].distance_to(p3):
						best = i
				var tail := PackedVector3Array([p3])
				tail.append_array(pts.slice(best + 1))
				walk.points = tail
				actions.append(walk)
			actions.append_array(rest)
			cat.replace_actions(actions)
			return
	_release_claims(cat)
	_continue_visit(cat, true, dir)


## Die Schritte einer Katze sind aus, ohne dass sie an einem Straßenende ist: von hier aus weiter (false = geht nicht, dann
## endet der Besuch).
func resume(cat: StreetCat) -> bool:
	if _resuming.has(cat):
		return false
	_resuming[cat] = true
	_continue_visit(cat)
	_resuming.erase(cat)
	return cat.get_action_type() != "" or not cat.get_actions().is_empty()


## Vom jetzigen Ort aus weiter: vielleicht noch ein Halt, dann zu einem verdeckten Ende.
## blocked_dir: Dorthin ging es nicht weiter (jemand stand im Weg) – dann erst ein Stück zurück, weg von der Person
## (nicht seitlich zur Wand: dort steht oft gerade der, der vor dem Schaufenster wartet), dann umkehren.
func _continue_visit(cat: StreetCat, turn_back: bool = false, blocked_dir: Vector3 = Vector3.ZERO) -> void:
	# drinnen erst durch die Tür und die Treppe hinunter, von der Treppe erst hinunter (nie quer durch die Stufen)
	if cat.inside or on_stairs(cat.global_position):
		cat.replace_actions(_way_down(cat))
		return
	var start := cat.global_position
	var actions: Array[Dictionary] = []
	if blocked_dir != Vector3.ZERO:
		var back := _step_back(cat, blocked_dir)
		if back != start:
			actions.append(_walk([start, back]))
			start = back
	if in_alley(start):
		# erst durch die Gasse zurück auf den Platz davor (nie quer durch Mauern)
		var out := _alley_way_out(start)
		actions.append(_walk(out))
		start = out[-1]
		blocked_dir = Vector3.ZERO
	var local := _outside.to_local(start)
	var lage := street.centerline.project(Vector2(local.x, local.z))
	var side := 1 if lage.y > 0.0 else -1
	var here := {"s": lage.x}
	var exit := _pick_end(here, blocked_dir if blocked_dir != Vector3.ZERO else (cat.global_basis.z if turn_back else Vector3.ZERO))
	if exit.is_empty():
		exit = _pick_end({})
	if exit.is_empty():
		return
	if blocked_dir == Vector3.ZERO:
		actions.append(_walk([start, _side_point(side, lage.x)]))
	actions.append_array(_visit(side, lage.x, exit, not turn_back))
	cat.replace_actions(actions)


## Ein Stück zurück, weg von dem, der im Weg steht (auf dem Gehweg, frei von Laternen und Kübeln); sonst bleibt die
## Katze, wo sie ist.
func _step_back(cat: StreetCat, blocked_dir: Vector3) -> Vector3:
	var flat := Vector3(blocked_dir.x, 0.0, blocked_dir.z).normalized()
	for dist in [0.8, 0.5]:
		var p := cat.global_position - flat * float(dist)
		var l := _outside.to_local(p)
		var lat := street.centerline.project(Vector2(l.x, l.z)).y
		if absf(lat) < GameConfig.street_width / 2.0 + 0.35 or not street.clear_of_static(Vector2(l.x, l.z), STATIC_GAP):
			continue
		return p
	return cat.global_position


## Fensterbank und Sitz wieder frei.
func _release_claims(cat: StreetCat) -> void:
	for sill in _sills:
		if sill.taken == cat:
			sill.taken = null
	for w in _walls:
		if w.taken == cat:
			w.taken = null
	cat._release_seat()
	for spot in get_tree().get_nodes_in_group(CAT_SPOT_GROUP):
		if _meta(spot, "occupant") == cat:
			spot.set_meta("occupant", null)


## Alle 0,4 s: Vögel am Boden in der Nähe (jagen) oder liegendes Spielzeug (spielen)?
func _look_around() -> void:
	_try_meet()
	for cat in _cats:
		if cat.inside or cat.get_action_type() != "walk" or cat.hunting or cat._action.get("run", false) \
				or cat._action.get("detour", false) or not cat.on_street_level():
			continue
		if _try_hunt(cat):
			continue
		if _try_leg_rub(cat):
			continue
		# in der Gasse und im Hof nicht spielen (das Spielzeug rollte sonst in Beete, Bank und Mauern)
		if not in_alley(cat.global_position):
			_try_toy(cat)


## An den Beinen eines Passanten reiben (seit der Nachbesserung von 6h): steht jemand in der Nähe (Pause, Schaufenster,
## Plaudern, Grüßen) und bleibt noch eine Weile, geht die Katze hin, streicht schnurrend im Bogen um seine Beine und
## setzt sich vor ihn – er schaut hinunter, freut sich und streichelt sie (mit Einkaufstasche nur anschauen).
var _leg_rub_wait := {}


func _try_leg_rub(cat: StreetCat) -> bool:
	var now := Time.get_ticks_msec() / 1000.0
	if float(_leg_rub_wait.get(cat.get_instance_id(), 0.0)) > now or not cat.on_street_level():
		return false
	for walker in street.get_walkers():
		if not walker.active or walker.scripted or walker.get_action_type() != "stand" or walker.stand_time_left() < 4.0 \
				or walker.get_action().has("approach"):
			continue
		var w := walker.global_position
		var d := w - cat.global_position
		if absf(d.y) > 0.15:
			continue
		d.y = 0.0
		if d.length() > GameConfig.cat_leg_rub_distance or d.length() < 0.35:
			continue
		_leg_rub_wait[cat.get_instance_id()] = now + GameConfig.cat_leg_rub_cooldown
		if _rng.randf() > GameConfig.cat_leg_rub_chance:
			return false
		# Bogen um die Beine: von der Seite der Katze aus gut eine halbe Runde (Passant rechts von der Katze = rub_r)
		var r := (0.2 if cat.adult else 0.17) * cat.scale.x + 0.06
		var a0 := atan2(-d.z, -d.x)
		var turn := 1.0 if _rng.randf() < 0.5 else -1.0
		var arc := PackedVector3Array()
		for k in 9:
			var th := a0 + turn * PI * 1.15 * k / 8.0
			arc.append(Vector3(w.x + cos(th) * r, cat.global_position.y, w.z + sin(th) * r))
		var face := w - arc[arc.size() - 1]
		face.y = 0.0
		var sit_at := w - face.normalized() * ((0.3 if cat.adult else 0.26) * cat.scale.x + 0.1)
		sit_at.y = cat.global_position.y
		var a: Array[Dictionary] = []
		a.append(_walk([cat.global_position, arc[0]]))
		a.append({"type": "call", "callable": func(c: StreetCat) -> void:
			rubs += 1
			walker.hold_for_cat(c, 12.0)})
		a.append({"type": "purr_on"})
		a.append({"type": "walk", "points": arc, "speed": GameConfig.cat_rub_speed, "anim": "rub_r" if turn > 0.0 else "rub",
			"ignore": walker})
		a.append({"type": "purr_off"})
		a.append({"type": "walk", "points": PackedVector3Array([arc[arc.size() - 1], sit_at]), "speed": GameConfig.cat_walk_speed,
			"ignore": walker})
		a.append({"type": "anim", "anim": "sit", "time": 7.0, "face": w - sit_at})
		a.append({"type": "call", "callable": func(c: StreetCat) -> void: walker.pet_from_rub(c)})
		a.append({"type": "anim", "anim": "sit", "time": 2.0})
		a.append({"type": "call", "callable": _continue_visit})
		cat.insert_actions(a)
		return true
	return false


## Zwei Katzen begegnen sich (draußen auf demselben Gehweg, beide gerade unterwegs): aufeinander zu, Nase an Nase
## schnuppern, eine miaut – dann spielen sie Fangen, setzen sich zusammen oder gehen weiter.
func _try_meet() -> void:
	for key in _met.keys():
		_met[key] = float(_met[key]) - 0.4
		if float(_met[key]) <= 0.0:
			_met.erase(key)
	for i in _cats.size():
		for j in range(i + 1, _cats.size()):
			var a: StreetCat = _cats[i]
			var b: StreetCat = _cats[j]
			if not (_free_to_meet(a) and _free_to_meet(b)):
				continue
			var key := "%d_%d" % [a.get_instance_id(), b.get_instance_id()]
			if _met.has(key):
				continue
			var d := b.global_position - a.global_position
			d.y = 0.0
			if d.length() > GameConfig.cat_meet_distance or absf(b.global_position.y - a.global_position.y) > 0.1:
				continue
			var la := _outside.to_local(a.global_position)
			var lb := _outside.to_local(b.global_position)
			var side_a := signf(street.centerline.project(Vector2(la.x, la.z)).y)
			if side_a != signf(street.centerline.project(Vector2(lb.x, lb.z)).y):
				continue
			_met[key] = GameConfig.cat_meet_cooldown
			_meet(a, b, d.normalized())
			return


func _free_to_meet(cat: StreetCat) -> bool:
	if not (cat.active and not cat.inside and cat.on_ground() and not cat.hunting and not cat.has_toy()):
		return false
	if in_alley(cat.global_position):
		return false
	# nie vor der Treppe der Bücherei (seit Testrunde 7b: dort versperrten zwei Katzen den Eingang)
	var near_door := _outside.to_local(cat.global_position)
	if Vector2(near_door.x, near_door.z).distance_to(StreetPaths.library_entrance()) < GameConfig.cat_meet_entrance_gap:
		return false
	if absf(cat.global_position.y - _outside.global_position.y) > 0.05 or cat._action.get("road", false):
		return false
	var type := cat.get_action_type()
	if type == "walk":
		return not cat._action.get("run", false) and not cat._action.get("detour", false) and not cat._action.has("anim")
	# eine sitzt oder schnuppert gerade, die andere kommt vorbei
	return type == "anim" and String(cat._action.get("anim", "")) in ["sit", "sniff", "groom", "idle"] and cat.posture != "lie"


func _meet(a: StreetCat, b: StreetCat, d: Vector3) -> void:
	_release_claims(a)
	_release_claims(b)
	var m := (a.global_position + b.global_position) / 2.0
	# Nase an Nase: jede so weit von der Mitte, wie ihre Nase vor ihr ist (große Katzen weiter)
	var pa := _ground_at(m - d * (a.nose_reach() + 0.02))
	var pb := _ground_at(m + d * (b.nose_reach() + 0.02))
	var sniff := _rng.randf_range(1.8, 3.0)
	var plan_a: Array[Dictionary] = [_walk([a.global_position, pa], 0.35), {"type": "turn", "face": d},
		{"type": "anim", "anim": "sniff", "time": sniff, "chatter": true}]
	var plan_b: Array[Dictionary] = [_walk([b.global_position, pb], 0.35), {"type": "turn", "face": -d},
		{"type": "anim", "anim": "sniff", "time": sniff, "chatter": true}]
	var greeter := a if _rng.randf() < 0.5 else b
	(plan_a if greeter == a else plan_b).append({"type": "call", "callable": func(c: StreetCat) -> void: c.meow()})
	var what := _rng.randf()
	if what < 0.45:
		# Fangen: eine rennt ein Stück davon, die andere hinterher (wie beim Auftauchen zu zweit)
		var runner := a if _rng.randf() < 0.5 else b
		var chaser := b if runner == a else a
		var l := _outside.to_local(runner.global_position)
		var lage := street.centerline.project(Vector2(l.x, l.z))
		var side := 1 if lage.y > 0.0 else -1
		var away := signf(street.centerline.direction_at(lage.x).dot(Vector2(d.x, d.z) * (1.0 if runner == b else -1.0)))
		if away == 0.0:
			away = 1.0
		var run_to := lage.x + away * _rng.randf_range(4.0, 7.0)
		var p_run := plan_a if runner == a else plan_b
		var p_chase := plan_b if runner == a else plan_a
		p_run.append({"type": "anim", "anim": "crouch", "time": 0.5})
		p_run.append(_walk_along(side, lage.x, run_to, GameConfig.cat_run_speed, true))
		p_run.append({"type": "anim", "anim": "sit", "time": _rng.randf_range(1.5, 3.0)})
		p_chase.append({"type": "anim", "anim": "crouch", "time": 0.8})
		p_chase.append({"type": "follow", "cat": runner, "time": _rng.randf_range(3.5, 5.0), "distance": 0.45})
		p_chase.append({"type": "anim", "anim": "sit", "time": _rng.randf_range(1.0, 2.5)})
	elif what < 0.8:
		# zusammen sitzen, eine putzt sich
		var face := _outside.to_global(Vector3.ZERO).direction_to(m)
		var lm := _outside.to_local(m)
		var nrm := street.centerline.normal_at(street.centerline.project(Vector2(lm.x, lm.z)).x)
		var to_street := -Vector3(nrm.x, 0.0, nrm.y) * signf(street.centerline.project(Vector2(lm.x, lm.z)).y)
		if to_street.length() < 0.5:
			to_street = face
		var t := _rng.randf_range(5.0, 10.0)
		for p in [plan_a, plan_b]:
			p.append({"type": "turn", "face": to_street.rotated(Vector3.UP, _rng.randf_range(-0.4, 0.4))})
			p.append({"type": "anim", "anim": "sit", "time": t * _rng.randf_range(0.6, 1.0)})
		plan_a.append({"type": "anim", "anim": "groom", "time": _rng.randf_range(2.0, 4.0)})
	for p in [plan_a, plan_b]:
		p.append({"type": "call", "callable": _continue_visit})
	a.replace_actions(plan_a)
	b.replace_actions(plan_b)
	meetings += 1


# --- Besuch planen ---

## Ein verdecktes Straßenende (Ort zum Erscheinen/Verschwinden der Passanten): { pos (x, z), s, side, place }.
func _pick_end(from: Dictionary, away: Vector3 = Vector3.ZERO) -> Dictionary:
	var options: Array[Dictionary] = []
	for place in street.get_places():
		if place.kind != "walker" or not place.place in ["east", "west"]:
			continue
		if from.is_empty() and street.is_visible_spot(place.pos, 0.4, 0.3):
			continue
		var s := street.centerline.project(place.pos).x
		options.append({"pos": place.pos, "s": s, "side": place.side, "place": place.place})
	if options.is_empty():
		return {}
	if from.is_empty():
		return options[_rng.randi() % options.size()]
	options.shuffle()
	if away != Vector3.ZERO:
		var ahead := street.centerline.direction_at(from.s)
		var going := signf(Vector2(away.x, away.z).dot(ahead))
		for o in options:
			if signf(o.s - from.s) == -going:
				return o
	var best: Dictionary = options[0]
	for o in options:
		if absf(o.s - from.s) > absf(best.s - from.s):
			best = o
	return best


## Halt-Punkte zwischen s0 und dem Ende, dann zum Ende und verschwinden.
func _visit(side: int, s0: float, exit: Dictionary, stops: bool = true) -> Array[Dictionary]:
	var dir := signf(exit.s - s0) if absf(exit.s - s0) > 0.1 else 1.0
	var plan: Array[Dictionary] = []
	if stops:
		var lo := minf(s0, exit.s)
		var hi := maxf(s0, exit.s)
		var used_seat := false
		# Wetter (seit dem Auftrag „20 Verbesserungen“): bei Regen und auf nassen Bänken kein Sitzen draußen, keine Mauern,
		# kein Garten – dafür will die Katze viel lieber ins Trockene, in die Bücherei
		var wet := StreetLife.seats_wet()
		var raining := GameConfig.weather_enabled and (Weather.is_raining() or Weather.is_snowing())
		if _rng.randf() < GameConfig.cat_seat_chance and not wet:
			var seats: Array[Dictionary] = []
			for e in street.get_street_seats():
				if e.s > lo + 1.0 and e.s < hi - 1.0 and (e.seat as SeatPoint).is_free():
					seats.append(e)
			if not seats.is_empty():
				var e: Dictionary = seats[_rng.randi() % seats.size()]
				plan.append({"kind": "seat", "s": e.s, "side": e.side, "entry": e})
				used_seat = true
		if not used_seat and _rng.randf() < GameConfig.cat_sill_chance:
			var free: Array[Dictionary] = []
			for sill in _sills:
				var l := _outside.to_local(sill.pos)
				var lage := street.centerline.project(Vector2(l.x, l.z))
				if sill.taken == null and lage.x > lo + 1.0 and lage.x < hi - 1.0:
					# Steht etwas davor? Eine Bank: erst darauf, dann aufs Fensterbrett. Anderes (Kübel, Tisch): nicht hier.
					var below: Vector3 = _ground_at(sill.pos + (sill.out as Vector3) * 0.45)
					var seat_below := _seat_near(below)
					var lb := _outside.to_local(below)
					if seat_below.is_empty() and not street.clear_of_static(Vector2(lb.x, lb.z), 0.18):
						continue
					free.append({"kind": "sill", "s": lage.x, "side": 1 if lage.y > 0.0 else -1, "sill": sill, "via_seat": seat_below})
			if not free.is_empty():
				plan.append(free[_rng.randi() % free.size()])
		var window := street.get_node_or_null("WindowSpots/LibraryFront") as Node3D
		var entrance := StreetPaths.library_entrance()
		var entrance_s := street.centerline.project(entrance).x
		var enter_chance := minf(1.0, GameConfig.cat_enter_chance * (GameConfig.cat_rain_enter_factor if raining else 1.0))
		if _door and _room and _rng.randf() < enter_chance and entrance_s > lo and entrance_s < hi:
			plan.append({"kind": "door", "s": entrance_s, "side": 1})
		elif window and _rng.randf() < GameConfig.cat_window_chance:
			var w := _outside.to_local(window.global_position)
			var ws := street.centerline.project(Vector2(w.x, w.z)).x
			if ws > lo and ws < hi:
				plan.append({"kind": "window", "s": ws, "side": 1, "node": window})
		if _rng.randf() < GameConfig.cat_wall_chance and not raining:
			# Gartenmauer: hinauf, oben entlang (in Laufrichtung), am anderen Ende herunter
			var walls: Array[Dictionary] = []
			for w in _walls:
				if w.taken == null and minf(w.s_a, w.s_b) > lo + 0.5 and maxf(w.s_a, w.s_b) < hi - 0.5:
					walls.append(w)
			if not walls.is_empty():
				var w: Dictionary = walls[_rng.randi() % walls.size()]
				var forward := (float(w.s_b) - float(w.s_a)) * dir > 0.0
				plan.append({"kind": "wall", "s": w.s_a if forward else w.s_b, "s_end": w.s_b if forward else w.s_a,
					"side": w.side, "wall": w, "from_a": forward})
		if not _garden.is_empty() and Expansions.is_done("garden"):
			# Abstecher in den Gartenhof der Baumgasse (öfter, wenn dort Vögel picken)
			var birds_there := street.birds != null and street.birds.court_birds() > 0
			var chance := GameConfig.cat_garden_birds_chance if birds_there else GameConfig.cat_garden_chance
			var gs := float(_garden.s)
			if _rng.randf() < chance and gs > lo + 0.5 and gs < hi - 0.5 and not raining:
				plan.append({"kind": "garden", "s": gs, "side": 1})
		if _rng.randf() < GameConfig.cat_rub_chance:
			# an einer Laterne, einem Kübel oder einer Bank reiben
			var rubs: Array[Dictionary] = []
			for o in _rub_spots:
				var lage := street.centerline.project(o.pos)
				if lage.x > lo + 1.0 and lage.x < hi - 1.0:
					rubs.append({"kind": "rub", "s": lage.x, "side": 1 if lage.y > 0.0 else -1, "obstacle": o})
			if StreetCat.debug:
				print("[Katzen] Reiben: %d Kandidaten (Platz an %d von %d Gegenständen)" % [rubs.size(), _rub_spots.size(),
					street.get_static_obstacles().size()])
			if not rubs.is_empty():
				plan.append(rubs[_rng.randi() % rubs.size()])
		if _rng.randf() < 0.5:
			plan.append({"kind": "pause", "s": s0 + dir * _rng.randf_range(3.0, 9.0), "side": side})
		if plan.is_empty():
			plan.append({"kind": "pause", "s": s0 + dir * _rng.randf_range(4.0, 9.0), "side": side})
		plan.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a.s - b.s) * dir < 0.0)
		# nichts zwischen Anfang und Ende einer Mauer einplanen (die Katze ist dann oben)
		for w in plan.filter(func(x: Dictionary) -> bool: return x.kind == "wall"):
			plan.assign(plan.filter(func(x: Dictionary) -> bool:
				return x == w or (x.s - w.s) * dir <= 0.0 or (x.s - w.s_end) * dir >= 0.0))
	var actions: Array[Dictionary] = []
	var cur_side := side
	var cur_s := s0
	for stop in plan:
		if stop.side != cur_side:
			actions.append_array(_leg(cur_side, cur_s, stop.s))
			actions.append_array(_cross(cur_side, stop.s))
			cur_side = stop.side
			cur_s = stop.s
		actions.append_array(_leg(cur_side, cur_s, stop.s))
		cur_s = stop.s
		actions.append_array(_stop_actions(stop, _side_point(cur_side, cur_s)))
		cur_s = float(stop.get("s_end", stop.s))
		if _rng.randf() < 0.3:
			actions.append(_pause())
	if exit.side != cur_side:
		var cross_s: float = cur_s + (exit.s - cur_s) * 0.3
		actions.append(_walk_along(cur_side, cur_s, cross_s))
		actions.append_array(_cross(cur_side, cross_s))
		cur_side = exit.side
		cur_s = cross_s
	actions.append_array(_leg(cur_side, cur_s, exit.s))
	actions.append(_walk([_side_point(cur_side, exit.s), _ground(exit.pos)]))
	actions.append({"type": "leave"})
	return actions


## Kurze Pause: schnuppern, sitzen, putzen oder strecken.
func _pause() -> Dictionary:
	if _rng.randf() < GameConfig.cat_roll_chance:
		return {"type": "anim", "anim": "roll", "time": 0.0}     # hinlegen, auf den Rücken rollen, wälzen
	var roll := _rng.randf()
	if roll < 0.35:
		return {"type": "anim", "anim": "sniff", "time": _rng.randf_range(1.5, 3.5)}
	if roll < 0.6:
		return {"type": "anim", "anim": "sit", "time": _rng.randf_range(2.0, 5.0)}
	if roll < 0.85:
		return {"type": "anim", "anim": "groom", "time": _rng.randf_range(3.0, 6.0)}
	return {"type": "anim", "anim": "stretch", "time": 0.0}


## Reiben: ein Bogen dicht um das Hindernis (Laterne, Kübel, Bank) – die Katze drückt die Flanke daran, Kopf voran.
## Rundherum geprüft (24 Stellen): nur auf dem Gehweg (bis an den Bordstein, nie auf die Fahrbahn, nicht in die Wand),
## frei von anderen Hindernissen (überlappende Kreise gehören zum selben Gegenstand). Beginnt an der freien Stelle
## nächst der Katze und läuft in die Richtung mit mehr Platz. Liefert {points, anim} („rub“ = Gegenstand links,
## „rub_r“ = rechts) oder ein leeres Dictionary.
func _rub_arc(o: Dictionary, back: Vector3, side: int) -> Dictionary:
	var samples := _rub_samples(o, side)
	var pts: Array = samples.points
	var ok: Array = samples.ok
	const N := 24
	var start := -1
	for k in N:
		if ok[k] and (start < 0 or pts[k].distance_to(back) < pts[start].distance_to(back)):
			start = k
	if start < 0:
		return {}
	var want := _rng.randi_range(6, 13)
	var down := PackedVector3Array()
	var up := PackedVector3Array()
	for step in want:
		var k := posmod(start - step, N)
		if not ok[k]:
			break
		down.append(pts[k])
	for step in want:
		var k := posmod(start + step, N)
		if not ok[k]:
			break
		up.append(pts[k])
	# abnehmender Winkel = Gegenstand links (siehe animal_cat_anim.anim_rub), zunehmender = rechts
	if down.size() >= up.size():
		return {"points": down, "anim": "rub"} if down.size() >= 4 else {}
	return {"points": up, "anim": "rub_r"} if up.size() >= 4 else {}


## 24 Stellen rund um ein Hindernis (Abstand zum Rand 0,11 m): {points, ok} – ok = auf dem Gehweg (bis an den
## Bordstein, nicht in die Wand) und frei von anderen Gegenständen (überlappende Kreise = derselbe Gegenstand).
func _rub_samples(o: Dictionary, side: int) -> Dictionary:
	var c := _ground(o.pos)
	var r := float(o.radius) + 0.11
	var band := _route(side).band_at(street.centerline.project(o.pos).x)
	var lat_lo := band.x - 0.4 if side > 0 else band.x - 0.04
	var lat_hi := band.y + 0.04 if side > 0 else band.y + 0.4
	var others: Array[Dictionary] = []
	for other in street.get_static_obstacles():
		if other != o and (other.pos as Vector2).distance_to(o.pos) > float(other.radius) + float(o.radius):
			others.append(other)
	var pts: Array[Vector3] = []
	var ok: Array[bool] = []
	for k in 24:
		var th := TAU * float(k) / 24.0
		var p := c + Vector3(cos(th), 0.0, sin(th)) * r
		var l := _outside.to_local(p)
		var lat := street.centerline.project(Vector2(l.x, l.z)).y
		var free := absf(lat) > GameConfig.street_width / 2.0 + 0.18 and lat > lat_lo and lat < lat_hi
		for other in others:
			if Vector2(l.x, l.z).distance_to(other.pos) < float(other.radius) + 0.09:
				free = false
		pts.append(_ground_at(p))
		ok.append(free)
	return {"points": pts, "ok": ok}


## Mauer belegen (immer nur eine Katze oben).
func _claim_wall(cat: StreetCat, w: Dictionary) -> bool:
	if w.taken != null and w.taken != cat:
		return false
	w.taken = cat
	return true


## Hinauf auf einen Platz und wieder herunter: vorher zur Landestelle drehen, dann vorwärts springen.
func _jump_on(a: Array[Dictionary], ground: Vector3, top: Vector3) -> void:
	a.append({"type": "turn", "face": top - ground})
	a.append({"type": "jump", "to": top})


func _jump_off(a: Array[Dictionary], top: Vector3, ground: Vector3) -> void:
	a.append({"type": "turn", "face": ground - top})
	a.append({"type": "jump", "to": ground})


## Auf einer Kante sitzen (Gartenmauer, Fensterbank): Ist sie tief genug, sitzt die Katze quer mit dem Hinterteil an
## der Kante und lässt den Schwanz hinunter baumeln (sit_ledge) – inward = Blick nach innen (Garten, Fenster), sonst
## zur Straße. Ist sie zu schmal (große Katze, Fensterbank), sitzt sie längs und dreht den Kopf dorthin. center =
## Mitte der Kante, out = zur Straße, depth = Tiefe; speed < 0: kein Zurechtrücken.
func _ledge_sit(cat: StreetCat, center: Vector3, out: Vector3, depth: float, inward: bool, time: float, speed: float) -> Array[Dictionary]:
	var a: Array[Dictionary] = []
	var face := -out if inward else out
	var s := cat.scale.x
	var tail := (TAIL_EDGE_ADULT if cat.adult else TAIL_EDGE) * s
	var paws := (PAWS_ADULT if cat.adult else PAWS) * s
	var pitch := 12.0 if inward else 3.0
	if tail + paws > depth + 0.04:
		var along := out.cross(Vector3.UP).normalized() * (1.0 if _rng.randf() < 0.5 else -1.0)
		var yaw := rad_to_deg(atan2(face.dot(Vector3.UP.cross(along)), face.dot(along)))
		a.append({"type": "turn", "face": along})
		a.append({"type": "anim", "anim": "sit", "time": time, "look": Vector2(clampf(yaw, -80.0, 80.0), pitch), "chatter": inward})
		return a
	var spot := center - face * (depth / 2.0) + face * tail
	var moved := speed > 0.0 and spot.distance_to(center) > 0.03
	if moved:
		a.append(_walk([center, spot], speed))
	a.append({"type": "turn", "face": face})
	a.append({"type": "anim", "anim": "sit_ledge", "time": time, "look": Vector2(_rng.randf_range(-20.0, 20.0), pitch), "chatter": inward})
	if moved:
		a.append(_walk([spot, center], speed))
	return a


## Schritte für einen Halt; beginnt und endet am Punkt back auf dem Gehweg.
func _stop_actions(stop: Dictionary, back: Vector3) -> Array[Dictionary]:
	var a: Array[Dictionary] = []
	var rest := _rng.randf_range(GameConfig.cat_rest_time.x, GameConfig.cat_rest_time.y)
	match String(stop.kind):
		"wall":
			var w: Dictionary = stop.wall
			var p0: Vector3 = w.a if stop.from_a else w.b
			var p1: Vector3 = w.b if stop.from_a else w.a
			var out: Vector3 = w.out
			var ground0 := _ground_at(p0 + out * 0.45)
			# weit genug von der Mauer landen: das Hinterteil muss beim Absprung frei bleiben
			var ground1 := _ground_at(p1 + out * (float(w.get("width", 0.3)) / 2.0 + JUMP_CLEAR))
			a.append(_walk([back, ground0]))
			a.append({"type": "claim", "callable": func(cat: StreetCat) -> bool:
				var ok := _claim_wall(cat, w)
				if ok:
					wall_walks += 1
				return ok})
			_jump_on(a, ground0, p0)
			a.append({"type": "turn", "face": p1 - p0})
			var mid := p0.lerp(p1, _rng.randf_range(0.35, 0.65))
			a.append(_walk([p0, mid], GameConfig.cat_wall_speed))
			var what := _rng.randf()
			var width := float(w.get("width", 0.3))
			if what < 0.7:
				# auf der Kante sitzen, der Schwanz baumelt: mal in den Garten schauen, mal zur Straße
				var inward := _rng.randf() < 0.5
				var sit_time := _rng.randf_range(7.0, 16.0)
				a.append({"type": "call", "callable": func(cat: StreetCat) -> void:
					cat.insert_actions(_ledge_sit(cat, mid, out, width, inward, sit_time, GameConfig.cat_wall_speed))})
			elif what < 0.85:
				a.append({"type": "anim", "anim": "lie", "time": rest * 0.5})     # in der Sonne auf der Mauer
			elif what < 0.85:
				a.append({"type": "anim", "anim": "groom", "time": _rng.randf_range(3.0, 5.0)})
			a.append({"type": "turn", "face": p1 - mid})
			a.append(_walk([mid, p1], GameConfig.cat_wall_speed))
			_jump_off(a, p1, ground1)
			a.append({"type": "call", "callable": func(_c: StreetCat) -> void: w.taken = null})
			a.append({"type": "claim_end"})
			var s_end := float(stop.s_end)
			a.append(_walk([ground1, _side_point(int(stop.side), s_end)]))
		"rub":
			var rub := _rub_arc(stop.obstacle, back, int(stop.side))
			if StreetCat.debug:
				print("[Katzen] Reiben an %s (r %.2f): %s" % [stop.obstacle.pos, float(stop.obstacle.radius),
					"Bogen mit %d Punkten" % (rub.points as PackedVector3Array).size() if not rub.is_empty() else "kein Platz"])
			if not rub.is_empty():
				var arc: PackedVector3Array = rub.points
				a.append(_walk([back, arc[0]]))
				a.append({"type": "purr_on"})
				a.append({"type": "call", "callable": func(_c: StreetCat) -> void: rubs += 1})
				a.append({"type": "walk", "points": arc, "speed": GameConfig.cat_rub_speed, "anim": rub.anim})
				a.append({"type": "purr_off"})
				a.append(_walk([arc[-1], _side_point(int(stop.side), float(stop.s))]))
		"seat":
			var e: Dictionary = stop.entry
			var seat: SeatPoint = e.seat
			var approach := _ground(e.approach)
			var face := Vector3(e.face.x, 0.0, e.face.y)
			a.append(_walk([back, approach]))
			a.append({"type": "claim", "callable": func(cat: StreetCat) -> bool: return _claim_seat(cat, seat)})
			# Spielzeug vorher vor den Sitz auf den Boden legen (oben schwebte es sonst vor ihr in der Luft)
			a.append({"type": "turn", "face": -face})
			a.append({"type": "toy_drop"})
			_jump_on(a, approach, seat.global_position)
			a.append({"type": "rest_on", "node": seat})
			a.append({"type": "turn", "face": face})
			a.append({"type": "anim", "anim": "sit", "time": _rng.randf_range(3.0, 6.0)})
			a.append({"type": "anim", "anim": "groom", "time": _rng.randf_range(4.0, 7.0)})
			# auf einer Bank zum Liegen längs drehen (sonst ragt sie in die Lehne)
			var along := _bench_along(seat)
			if along != Vector3.ZERO:
				a.append({"type": "turn", "face": along})
			a.append({"type": "anim", "anim": "lie" if _rng.randf() < 0.4 else "sleep", "time": rest})
			a.append({"type": "anim", "anim": "sit", "time": 1.5})
			a.append({"type": "rest_off"})
			_jump_off(a, seat.global_position, approach + face * 0.1)
			a.append({"type": "toy_take"})
			a.append({"type": "release_seat"})
			a.append({"type": "claim_end"})
			a.append(_walk([approach + face * 0.1, back]))
		"sill":
			var sill: Dictionary = stop.sill
			var out: Vector3 = sill.out
			var front: Vector3 = _ground_at(sill.pos + out * 0.45)
			# Bank davor: erst auf die Bank, dann aufs Fensterbrett (und auf dem gleichen Weg zurück)
			var via: Dictionary = stop.get("via_seat", {})
			var seat_top := Vector3.INF
			if not via.is_empty():
				front = _ground(via.approach)
				seat_top = (via.seat as SeatPoint).global_position
			a.append(_walk([back, front]))
			var claim_seat: SeatPoint = via.seat if not via.is_empty() else null
			a.append({"type": "claim", "callable": func(cat: StreetCat) -> bool:
				if claim_seat != null and not claim_seat.is_free():
					return false
				if not _claim_sill(cat, sill):
					return false
				if claim_seat != null:
					_claim_seat(cat, claim_seat)
					bench_hops += 1
				return true})
			a.append({"type": "turn", "face": out})
			a.append({"type": "toy_drop"})
			if seat_top != Vector3.INF:
				_jump_on(a, front, seat_top)
				a.append({"type": "anim", "anim": "idle", "time": 0.35})
				_jump_on(a, seat_top, sill.pos)
			else:
				_jump_on(a, front, sill.pos)
			# durchs Fenster hineinschauen oder die Straße beobachten (seit der Nachbesserung von 6h; auf schmalen
			# Fensterbänken längs sitzend, den Kopf zur Seite gedreht)
			var depth := float(sill.get("depth", 0.15))
			var inward := _rng.randf() < 0.55
			var sit_time := _rng.randf_range(8.0, 18.0)
			a.append({"type": "call", "callable": func(cat: StreetCat) -> void:
				cat.insert_actions(_ledge_sit(cat, sill.pos, out, depth, inward, sit_time, -1.0))})
			if _rng.randf() < 0.4:
				a.append({"type": "anim", "anim": "groom", "time": _rng.randf_range(3.0, 6.0)})
			if float(sill.get("length", 0.4)) > 0.6 and _rng.randf() < 0.4:
				a.append({"type": "anim", "anim": "lie", "time": rest * 0.5})
			var landing := front + out * 0.15
			if seat_top != Vector3.INF:
				_jump_off(a, sill.pos, seat_top)
				a.append({"type": "anim", "anim": "idle", "time": 0.3})
				_jump_off(a, seat_top, landing)
				a.append({"type": "release_seat"})
			else:
				_jump_off(a, sill.pos, landing)
			a.append({"type": "toy_take"})
			a.append({"type": "call", "callable": func(cat: StreetCat) -> void: _release_claims(cat)})
			a.append({"type": "claim_end"})
			a.append(_walk([landing, back]))
		"window":
			var node: Node3D = stop.node
			var face := -node.global_basis.z
			face.y = 0.0
			var spot := _ground_at(node.global_position + face.normalized() * 0.3)
			a.append(_walk([back, spot]))
			a.append({"type": "turn", "face": face})
			a.append({"type": "anim", "anim": "sit", "time": _rng.randf_range(10.0, 20.0), "face": face, "look_up": true, "chatter": true})
			if _rng.randf() < 0.5:
				a.append({"type": "anim", "anim": "groom", "time": _rng.randf_range(3.0, 5.0), "face": face})
			a.append(_walk([spot, back]))
		"door":
			var entrance := _ground(StreetPaths.library_entrance())
			a.append(_walk([back, entrance]))
			a.append({"type": "turn", "face": -StreetLayout.door_outward()})
			a.append({"type": "call", "callable": func(cat: StreetCat) -> void: _door_choice(cat)})
			a.append(_walk([entrance, back]))
		"pause":
			a.append(_pause())
		"garden":
			a.append_array(_garden_actions(back))
	return a


## Sitzplatz einer Bank nah an einer Stelle am Boden (Eintrag von get_street_seats) oder leer.
func _seat_near(ground: Vector3) -> Dictionary:
	var l := _outside.to_local(ground)
	var spot := Vector2(l.x, l.z)
	var best := {}
	var best_d := SILL_SEAT_REACH
	for e: Dictionary in street.get_street_seats():
		var d := (e.pos as Vector2).distance_to(spot)
		if d < best_d and (e.seat as SeatPoint).is_free():
			best_d = d
			best = e
	return best


func _claim_sill(cat: StreetCat, sill: Dictionary) -> bool:
	if sill.taken != null and sill.taken != cat:
		return false
	sill_sits += 1
	sill.taken = cat
	return true


func _claim_seat(cat: StreetCat, seat: SeatPoint) -> bool:
	if not is_instance_valid(seat) or not seat.is_free():
		return false
	seat.occupant = cat
	cat.seat = seat
	return true


func _claim_basket(cat: StreetCat, spot: Node3D) -> bool:
	if not is_instance_valid(spot) or _meta(spot, "occupant") not in [null, cat]:
		return false
	spot.set_meta("occupant", cat)
	return true


## Bank (mehrere Sitzplätze nebeneinander): Richtung längs der Bank (zufällig links/rechts), sonst null.
func _bench_along(seat: SeatPoint) -> Vector3:
	var parent := seat.get_parent()
	var count := 0
	for child in parent.get_children():
		if child is SeatPoint:
			count += 1
	if count < 2:
		return Vector3.ZERO
	var along := seat.global_basis.x
	along.y = 0.0
	return along.normalized() * (1.0 if _rng.randf() < 0.5 else -1.0)


## Vor der Treppe der Bücherei: hinaufhüpfen; Tür offen → hinein; zu → seitlich unter dem Einwurf warten
## (außerhalb des Schwenkbereichs), dann hinein; sonst nach einer Weile wieder hinunter.
func _door_choice(cat: StreetCat) -> void:
	var inside := _inside_target(cat)
	if inside.is_empty():
		return
	entered += 1
	cat.insert_actions(_inside_actions(cat, inside))


# --- Wege draußen ---

func _route(side: int) -> StreetRoute:
	return street.sidewalks[side]


## Gehweg-Punkt (Welt) an der Stelle s; lat_share 0 = an der Hauswand, 1 = mitten auf dem Gehweg. Hält Abstand zu
## Laternen, Bänken und der Treppe.
func _side_point(side: int, s: float, lat_share: float = 0.0, gap: float = STATIC_GAP) -> Vector3:
	var route := _route(side)
	var band := route.band_at(s)
	var comfort := route.comfort_at(s)
	var wall := band.y + WALL_GAP if side > 0 else band.x - WALL_GAP
	var mid := (comfort.x + comfort.y) / 2.0
	var lat := lerpf(wall, mid, clampf(lat_share, 0.0, 1.0))
	var p := route.point_at(s, lat)
	for i in 14:
		if street.clear_of_static(p, gap):
			break
		lat -= side * 0.1
		p = route.point_at(s, lat)
	return _ground(p)


## Freier Gang: mal an der Wand, mal mitten auf dem Gehweg, in sanften Bögen (Lage folgt einer weichen Welle).
## Seit der Nachbesserung von 6h weich und gerade: Die Linie an der Hauswand ist die äußerste Hausfront im Umkreis
## (Türnischen, Rücksprünge und Lücken zählen nicht – sonst schlug die Katze in jede einen Haken), die Lage wird
## geglättet; nur wo Laterne, Kübel oder Bank im Weg sind, weicht sie aus (auch das weich).
func _walk_along(side: int, s0: float, s1: float, speed: float = -1.0, run: bool = false) -> Dictionary:
	var route := _route(side)
	var n := maxi(1, int(absf(s1 - s0) / 0.4))
	var phase := _rng.randf() * TAU
	var freq := _rng.randf_range(0.12, 0.3)
	var base := _rng.randf_range(0.0, 0.45)
	var ss: Array[float] = []
	var walls: Array[float] = []
	var mids: Array[float] = []
	for i in n + 1:
		var s := lerpf(s0, s1, float(i) / n)
		ss.append(s)
		var band := route.band_at(s)
		walls.append(band.y + WALL_GAP if side > 0 else band.x - WALL_GAP)
		var comfort := route.comfort_at(s)
		mids.append((comfort.x + comfort.y) / 2.0)
	# äußerste Hausfront im Umkreis von ±WALL_SMOOTH Metern (Nischen ignorieren)
	var reach := maxi(1, int(WALL_SMOOTH / 0.4))
	var lats: Array[float] = []
	for i in n + 1:
		var w := walls[i]
		for j in range(maxi(0, i - reach), mini(n, i + reach) + 1):
			w = minf(w, walls[j]) if side > 0 else maxf(w, walls[j])
		var wave := 0.5 + 0.5 * sin(phase + ss[i] * freq * TAU / 4.0)
		var share := clampf(base + wave * 0.5, 0.0, 0.8)
		# Anfang und Ende an der Wand (dort schließen die nächsten Schritte an)
		var edge := clampf(minf(float(i), float(n - i)) / 3.0, 0.0, 1.0)
		lats.append(lerpf(w, mids[i], share * edge))
	lats = _smooth_lats(lats, 2)
	# Laternen, Kübel, Bänke: wo nötig nach außen (weg von der Wand), dann noch einmal weich – aber nie näher an sie
	var need := lats.duplicate()
	for i in n + 1:
		var lat := lats[i]
		for k in 14:
			var q := route.point_at(ss[i], lat)
			if street.clear_of_static(q, DECO_GAP):
				break
			lat -= side * 0.1
		need[i] = lat
	var soft := _smooth_lats(need, 2)
	var points := PackedVector3Array()
	for i in n + 1:
		# weicher Wert, aber mindestens so weit außen wie nötig
		var lat: float = minf(soft[i], need[i]) if side > 0 else maxf(soft[i], need[i])
		points.append(_ground(route.point_at(ss[i], lat)))
	return {"type": "walk", "points": points, "speed": speed if speed > 0.0 else GameConfig.cat_walk_speed, "run": run}


## Gleitender Mittelwert über 5 Punkte (times-mal).
func _smooth_lats(values: Array[float], times: int) -> Array[float]:
	var out := values.duplicate()
	for t in times:
		var copy := out.duplicate()
		for i in out.size():
			var sum := 0.0
			var count := 0
			for j in range(maxi(0, i - 2), mini(out.size() - 1, i + 2) + 1):
				sum += copy[j]
				count += 1
			out[i] = sum / count
	return out


## Ein Stück am Gehweg entlang – manchmal mit einem kurzen Rennen in der Mitte (übermütig, seit Etappe 6h).
func _leg(side: int, s0: float, s1: float) -> Array[Dictionary]:
	var a: Array[Dictionary] = []
	if absf(s1 - s0) > 6.0 and _rng.randf() < GameConfig.cat_run_chance:
		var k0 := lerpf(s0, s1, _rng.randf_range(0.15, 0.4))
		var k1 := k0 + signf(s1 - s0) * _rng.randf_range(2.5, 5.0)
		if absf(k1 - s0) < absf(s1 - s0) - 0.5:
			a.append(_walk_along(side, s0, k0))
			a.append(_walk_along(side, k0, k1, GameConfig.cat_run_speed, true))
			a.append(_walk_along(side, k1, s1))
			return a
	a.append(_walk_along(side, s0, s1))
	return a


func _walk(list: Array, speed: float = -1.0) -> Dictionary:
	var points := PackedVector3Array()
	for p: Vector3 in list:
		points.append(p)
	return {"type": "walk", "points": points, "speed": speed if speed > 0.0 else GameConfig.cat_walk_speed}


## Über die Straße: zur Bordsteinkante, warten bis frei, hinunter auf die Fahrbahn (Fahrbahnhöhe), zügig hinüber,
## am anderen Bordstein hinauf, ein Stück auf den Gehweg.
func _cross(side: int, s: float) -> Array[Dictionary]:
	var half := GameConfig.street_width / 2.0
	var a := _side_point(side, s)
	var curb_a := _lane(s, side * (half + 0.14), 0.0)
	var road_a := _lane(s, side * (half - 0.16), _road_y())
	var road_b := _lane(s, -side * (half - 0.16), _road_y())
	var curb_b := _lane(s, -side * (half + 0.14), 0.0)
	var b := _side_point(-side, s)
	var out: Array[Dictionary] = [_walk([a, curb_a])]
	out.append({"type": "turn", "face": road_a - curb_a})
	# Katzen warten nicht, bis ein Auto vorbei ist (die Autos bremsen früh für sie) – nur wenn eins schon ganz nah ist
	out.append({"type": "wait_road", "face": road_a - curb_a})
	# "crossing" = jetzt wirklich auf dem Weg über die Fahrbahn: nur dafür halten Fahrzeuge an (StreetLife.road_obstacles);
	# für eine Katze, die am Bordstein wartet, fahren sie bloß langsam (sonst warteten beide aufeinander)
	out.append({"type": "jump", "to": road_a, "crossing": true})
	var trot := _rng.randf() < 0.4
	var run := {"type": "walk", "points": PackedVector3Array([road_a, road_b]),
		"speed": GameConfig.cat_walk_speed * 1.5 if trot else GameConfig.cat_run_speed * 0.8, "run": not trot, "road": true,
		"crossing": true}
	out.append(run)
	out.append({"type": "jump", "to": curb_b, "crossing": true})
	out.append(_walk([curb_b, b]))
	return out


func _lane(s: float, lat: float, height: float) -> Vector3:
	var p := street.centerline.point_at(s, lat)
	return _outside.to_global(Vector3(p.x, height, p.y))


## Höhe der Fahrbahn unter "Outside" (Gehweg = 0).
func _road_y() -> float:
	return StreetLayout.road_y() - StreetLayout.ground_y()


func _ground(p: Variant) -> Vector3:
	if p is Vector2:
		return _outside.to_global(Vector3(p.x, 0.0, p.y))
	return p as Vector3


func _ground_at(p: Vector3) -> Vector3:
	return Vector3(p.x, _outside.global_position.y, p.z)


# --- Gartenhof der Baumgasse (seit der Nachbesserung 3 von 6h) ---

## Lage von Gasse und Hof aus StreetLayout (unter "Outside", x/z): die Gasse ist ein gerader Gang zwischen Bücherei und
## Pub, am Ende öffnet sich der Hof zur Seite (Rasen, Beete an Rück- und Seitenwand, Baum mit Rundbank, Trittsteine).
func _setup_garden() -> void:
	var alley := _outside.get_node_or_null("Alley")
	if alley == null or alley.get("model_scene") == null:
		return
	var lx := StreetLayout.HOUSE_LEFT
	var fx := StreetLayout.alley_far_x()
	var end := StreetLayout.alley_end_z()
	var gz := end - GameConfig.alley_garden_depth
	# der Hof reicht seitlich bis über den Baum hinaus (er steht seit dem Lageplan näher am Pub)
	var gx := minf(fx - GameConfig.alley_garden_extra_width, StreetLayout.garden_tree().x - 1.6)
	var points := StreetPaths.library_alley_points()
	_garden = {
		"lx": lx, "fx": fx, "end": end, "gz": gz, "gx": gx, "tree": StreetLayout.garden_tree(),
		"mouth_z": StreetLayout.recess_z(),
		"s": street.centerline.project(points[2]).x,
	}


## Liegt ein Punkt (Welt) in der Gasse neben der Bücherei (hinter ihrer Mündung) oder im Hof?
func in_alley(point: Vector3) -> bool:
	if _garden.is_empty():
		return false
	var l := _outside.to_local(point)
	if l.z < float(_garden.mouth_z) + 0.3 or l.z > float(_garden.end) + 0.3:
		return false
	return l.x <= float(_garden.lx) + 0.1 and (l.x >= float(_garden.fx) - 0.1 or (l.z >= float(_garden.gz) and l.x >= float(_garden.gx)))


## Darf eine Katze hier stehen (x/z unter "Outside")? Gang der Gasse (nicht an den Töpfen der Bücherei) oder Rasen im Hof
## (nicht in den Beeten), nie auf der Rundbank um den Baum.
func _alley_walkable(p: Vector2) -> bool:
	if p.distance_to(_garden.tree) < 1.15:
		return false
	# der Garten ist noch verschüttet (Story): nicht bis an die Trümmer heran
	if p.y > StreetLayout.alley_gate_origin().z - 1.8 and not Expansions.is_done("garden"):
		return false
	# an der Bücherei-Wand steht vielleicht Deko (Streifen in der Gasse) – Katzen laufen daneben
	var lane := p.x >= float(_garden.fx) + 0.25 and p.x <= float(_garden.lx) - 0.25 - GameConfig.outdoor_alley_strip.size.x \
		and p.y >= float(_garden.mouth_z) - 0.5 \
		and p.y <= float(_garden.end) - 0.3
	var yard := p.x >= float(_garden.gx) + 1.0 and p.x <= float(_garden.fx) + 0.3 and p.y >= float(_garden.gz) + 1.0 \
		and p.y <= float(_garden.end) - 0.3
	# große Wiese vor dem Bach (Leben im ganzen Garten)
	var lawn := GameConfig.backyard_open_lawn.grow(0.2).has_point(p)
	# Möbel im Garten (seit Zettel 04 der Oase): außen herum
	return (lane or yard or lawn) and not _garden_furniture_at(p)


## Steht hier (x/z unter „Outside“) ein Möbelstück im Garten (mit etwas Abstand)?
func _garden_furniture_at(p: Vector2) -> bool:
	var garden := _garden_area()
	return garden != null and garden.furniture_at(p, GARDEN_FURNITURE_GAP)


func _garden_area() -> GardenArea:
	return get_tree().get_first_node_in_group(GardenArea.GROUP) as GardenArea


## Ist der gerade Weg von a nach b (Welt) überall begehbar (alle 0,2 m geprüft)?
func _alley_segment_ok(a: Vector3, b: Vector3) -> bool:
	var la := _outside.to_local(a)
	var lb := _outside.to_local(b)
	var n := maxi(1, int(Vector2(lb.x - la.x, lb.z - la.z).length() / 0.2))
	for i in n + 1:
		var q := la.lerp(lb, float(i) / n)
		if not _alley_walkable(Vector2(q.x, q.z)):
			return false
	return true


## Sind alle Stücke des Wegs (Welt-Punkte) begehbar?
func _way_ok(way: Array) -> bool:
	for i in range(1, way.size()):
		if not _alley_segment_ok(way[i - 1], way[i]):
			return false
	return true


## Wegpunkt im Gang der Gasse auf der Höhe z (dort, wo man seitlich in den Hof hinein- bzw. herauskommt).
func _lane_point(z: float) -> Vector3:
	return _ground(Vector2(float(_garden.fx) + 0.55, clampf(z, float(_garden.gz) + 1.3, float(_garden.end) - 0.6)))


func _in_yard(p: Vector3) -> bool:
	return _outside.to_local(p).x < float(_garden.fx) + 0.2


## Weg innerhalb von Gasse und Hof: im Gang gerade, in den Hof hinein und heraus über einen Punkt im Gang auf gleicher Höhe.
func _alley_path(from: Vector3, to: Vector3) -> Array:
	var points := [from]
	if _in_yard(from):
		points.append(_lane_point(_outside.to_local(from).z))
	if _in_yard(to):
		points.append(_lane_point(_outside.to_local(to).z))
	points.append(to)
	return points


## Von einem Punkt in Gasse oder Hof hinaus auf den Platz vor der Gasse.
func _alley_way_out(start: Vector3) -> Array:
	var alley := StreetPaths.library_alley_points()
	var points := _alley_path(start, _ground(alley[1]))
	points.append(_ground(alley[2]))
	return points


## Abstecher in den Hof: durch die Gasse hinein, am Eingang des Hofs sitzen und hinaufschauen (zum Baum), dann ins Gras
## hinter dem Baum, hinten in den Gang oder auf die Rundbank – und wieder hinaus. Picken dort Vögel, jagt sie (beim Gehen,
## _look_around → _try_hunt); danach geht es mit _continue_visit durch die Gasse hinaus.
func _garden_actions(back: Vector3) -> Array[Dictionary]:
	var alley := StreetPaths.library_alley_points()
	var plaza := _ground(alley[2])
	var mouth := _ground(alley[1])
	var fx := float(_garden.fx)
	var lx := float(_garden.lx)
	var gz := float(_garden.gz)
	var end := float(_garden.end)
	var tree: Vector2 = _garden.tree
	var look := _ground(Vector2(alley[1].x + _rng.randf_range(-0.3, 0.3), gz - 2.4))
	var rest := _rng.randf_range(GameConfig.cat_rest_time.x, GameConfig.cat_rest_time.y)
	var a: Array[Dictionary] = []
	a.append({"type": "call", "callable": func(_c: StreetCat) -> void: garden_visits += 1})
	a.append(_walk([back, plaza, mouth, look]))
	var into := _outside.global_basis * Vector3.BACK   # die Gasse läuft nach +z in den Hof
	a.append({"type": "turn", "face": into})
	a.append({"type": "anim", "anim": "sit", "time": _rng.randf_range(3.0, 6.0), "look_up": true})
	var seats: Array[SeatPoint] = []
	for node in get_tree().get_nodes_in_group(StreetLife.SEAT_GROUP):
		var seat := node as SeatPoint
		if seat and not seat is StreetSeat and seat.is_free() and seat.has_meta("approach") and in_alley(seat.global_position):
			seats.append(seat)
	# Bänke und Stühle, die im Garten aufgestellt sind (seit Zettel 04 der Oase): Weg um die Möbel herum
	var garden := _garden_area()
	var look2 := Vector2(_outside.to_local(look).x, _outside.to_local(look).z)
	var furniture_ways := {}
	if garden and garden.nav_ready():
		for seat in garden.garden_seats():
			var approach := garden.seat_approach(seat) if seat.is_free() else Vector2.INF
			var way := garden.find_path(look2, approach) if approach != Vector2.INF else PackedVector2Array()
			if not way.is_empty():
				seats.append(seat)
				furniture_ways[seat] = way
	var roll := _rng.randf()
	if roll < 0.35 and not seats.is_empty():
		# auf die Rundbank unter dem Baum (wie auf eine Bank an der Straße) oder auf ein Gartenmöbel
		var seat: SeatPoint = seats[_rng.randi() % seats.size()]
		if furniture_ways.has(seat):
			garden_furniture_sits += 1
			var way: Array = []
			for p: Vector2 in furniture_ways[seat]:
				way.append(_ground(p))
			var forward := seat.global_basis.z
			var there: Vector3 = way.back()
			a.append(_walk(way))
			a.append_array(_stop_actions({"kind": "seat", "entry": {"seat": seat, "approach": (furniture_ways[seat] as PackedVector2Array)[-1],
				"face": Vector2(forward.x, forward.z).normalized()}}, there))
			way.reverse()
			a.append(_walk(way))
		else:
			var approach: Vector2 = seat.get_meta("approach")
			var lane := _lane_point(approach.y)
			a.append(_walk([look, lane]))
			a.append_array(_stop_actions({"kind": "seat", "entry": {"seat": seat, "approach": approach, "face": seat.get_meta("face")}},
				lane))
			a.append(_walk([lane, look]))
	else:
		var spot: Vector3
		var way: Array = []
		var lawn := GameConfig.backyard_open_lawn
		# eine Stelle, zu der der Weg frei ist (keine Gartenmöbel dazwischen); sonst bleibt sie am Eingang des Hofs
		for attempt in 8:
			if roll < 0.55:
				# ins Gras hinter dem Baum
				spot = _ground(Vector2(_rng.randf_range(float(_garden.gx) + 1.6, fx - 0.7), _rng.randf_range(tree.y + 1.9, end - 0.5)))
			elif roll < 0.8:
				# auf die große Wiese vor dem Bach (von der Gasse aus quer hinüber)
				spot = _ground(Vector2(_rng.randf_range(lawn.position.x + 0.4, lawn.end.x - 0.4),
					_rng.randf_range(lawn.position.y + 0.4, lawn.end.y - 0.4)))
			else:
				spot = _ground(Vector2(_rng.randf_range(fx + 0.6, lx - 0.9), _rng.randf_range(gz + 1.5, end - 0.8)))
			way = _alley_path(look, spot)
			if _way_ok(way):
				break
			way = [look]
		a.append(_walk(way))
		a.append(_pause())
		var what := _rng.randf()
		if what < 0.45:
			a.append({"type": "anim", "anim": "lie", "time": rest * 0.5})     # im Schatten unter dem Baum
		elif what < 0.75:
			a.append({"type": "anim", "anim": "sit", "time": _rng.randf_range(6.0, 12.0), "look_up": true})
		else:
			a.append({"type": "anim", "anim": "groom", "time": _rng.randf_range(4.0, 7.0)})
		way.reverse()
		a.append(_walk(way))
	a.append(_walk([look, mouth, plaza, back]))
	return a


# --- Jagd auf Vögel ---

## Vögel am Boden in der Nähe und auf demselben Gehweg? Dann lauern, anschleichen, springen (Vögel fliegen weg).
func _try_hunt(cat: StreetCat) -> bool:
	if street.birds == null:
		return false
	for bird in street.birds.get_birds():
		if not bird.is_on_ground() or bird.flock.is_empty():
			continue
		var flock: Dictionary = bird.flock
		var key := "%d_%d" % [int(flock.get("id", 0)), cat.get_instance_id()]
		if _hunted.has(key):
			continue
		var center: Vector3 = bird.spot.get("center", bird.global_position)
		var d := Vector3(center.x - cat.global_position.x, 0.0, center.z - cat.global_position.z)
		if d.length() > 8.0 or d.length() < 2.6 or absf(center.y - cat.global_position.y) > 0.3:
			continue
		_hunted[key] = true
		if _rng.randf() > GameConfig.cat_hunt_chance:
			continue
		var dir := d.normalized()
		var ground_y := cat.global_position.y
		var a := center - dir * 3.0
		var b := center - dir * 1.3
		var c := center - dir * 0.25
		# nur auf dem Gehweg jagen (nie auf die Fahrbahn)
		var on_road := false
		for p: Vector3 in [a, b, c]:
			var l := _outside.to_local(p)
			if absf(street.centerline.project(Vector2(l.x, l.z)).y) < GameConfig.street_width / 2.0 + 0.25:
				on_road = true
		if on_road:
			continue
		a.y = ground_y
		b.y = ground_y
		c.y = ground_y
		# in der Gasse und im Hof: nur, wenn der ganze Weg frei ist (Mauern, Beete, Rundbank um den Baum)
		var court := in_alley(cat.global_position) or in_alley(center)
		if court and not (_alley_segment_ok(cat.global_position, a) and _alley_segment_ok(a, b) and _alley_segment_ok(b, c)):
			continue
		var actions: Array[Dictionary] = []
		if cat.has_toy():
			actions.append({"type": "toy_drop"})
		# schon auf dem Weg zum Lauerplatz auf der Jagd: geduckt und leise, die Vögel bleiben sitzen (erst beim Sprung weg)
		actions.append({"type": "hunting", "value": true})
		actions.append(_walk([cat.global_position, a]))
		actions.append({"type": "turn", "face": dir})
		# Lauern, Anschleichen und Sprung merken sich ihren Schwarm: Sind die Vögel weg, bricht die Katze ab (kein
		# Sprung ins Leere) und schaut ihnen nach (siehe prey_gone, StreetCat._abort_hunt)
		actions.append({"type": "anim", "anim": "crouch", "time": _rng.randf_range(2.0, 3.5), "hunt": true, "prey": flock,
			"prey_at": center})
		actions.append({"type": "walk", "points": PackedVector3Array([a, b]), "speed": GameConfig.cat_stalk_speed, "stalk": true,
			"prey": flock, "prey_at": center})
		actions.append({"type": "anim", "anim": "crouch", "time": _rng.randf_range(0.6, 1.4), "hunt": true, "prey": flock,
			"prey_at": center})
		actions.append({"type": "pounce", "to": c, "hunt": true, "prey": flock, "prey_at": center})
		actions.append({"type": "hunting", "value": false})
		actions.append({"type": "anim", "anim": "sit", "time": 2.5, "look_up": true})
		actions.append({"type": "anim", "anim": "groom", "time": _rng.randf_range(2.5, 4.0)})
		actions.append({"type": "toy_take"})
		actions.append({"type": "call", "callable": _continue_visit})
		cat.replace_actions(actions)
		hunts += 1
		if court:
			court_hunts += 1
		return true
	return false


## Sind die Vögel, auf die eine Katze lauert, schon weg (keiner mehr am Boden nahe der Stelle)?
func prey_gone(action: Dictionary) -> bool:
	var flock: Dictionary = action.get("prey", {})
	if flock.is_empty():
		return false
	var at: Vector3 = action.get("prey_at", Vector3.ZERO)
	for b in flock.get("birds", []):
		var bird := b as StreetBird
		if is_instance_valid(bird) and bird.is_on_ground() and bird.global_position.distance_to(at) < 3.0:
			return false
	return true


# --- Spielzeug ---

func _free_toy() -> Node3D:
	var free := _toys.filter(func(t: Node3D) -> bool: return not t.visible)
	return free[_rng.randi() % free.size()] if not free.is_empty() else null


func _store_toy(toy: Node3D) -> void:
	if toy.get_parent() != self:
		if toy.get_parent():
			toy.get_parent().remove_child(toy)
		add_child(toy)
	toy.visible = false
	toy.set_meta("loose", false)


## Spielzeug ablegen (aus dem Maul): liegt dann frei in der Welt (auch für andere Katzen).
func drop_toy(_cat: StreetCat, toy: Node3D, at: Vector3) -> void:
	toy.set_meta("left_by", _cat)
	if toy.get_parent() != self:
		if toy.get_parent():
			toy.get_parent().remove_child(toy)
		add_child(toy)
	toy.visible = true
	# immer auf den Boden: ist die Katze oben (Sessel, Bank, Mauer), fällt es hinunter
	var floor_y := floor_y_room() if _cat.inside else _outside.global_position.y
	var ground := Vector3(at.x, floor_y + 0.015, at.z)
	var mouth := Vector3(at.x, _cat.global_position.y + 0.12 * _cat.scale.y, at.z)
	toy.global_transform = Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), mouth)
	if mouth.y - ground.y > 0.06:
		var fall := PackedVector3Array()
		for k in 9:
			var t := k / 8.0
			fall.append(mouth.lerp(ground, t * t))
		_fly(toy, fall, sqrt(2.0 * (mouth.y - ground.y) / 9.8), func() -> void: toy.set_meta("loose", true))
		toy.set_meta("loose", false)
		return
	toy.global_position = ground
	toy.set_meta("loose", true)


func pick_toy(cat: StreetCat, toy: Node3D) -> void:
	toy.set_meta("left_by", null)
	if _toy_tweens.has(toy):
		(_toy_tweens[toy] as Tween).kill()
		_toy_tweens.erase(toy)
	toy.set_meta("loose", false)
	cat.give_toy(toy)


## Liegendes Spielzeug in der Nähe der Katze (oder null).
func toy_near(cat: StreetCat, reach: float = 0.7) -> Node3D:
	for toy in _toys:
		if toy.visible and toy.get_meta("loose", false) and toy.global_position.distance_to(cat.global_position) < reach:
			return toy
	return null


## Angestupstes Spielzeug rollt (Ball, Wollknäuel) bzw. rutscht (Maus, Federn) ein Stück – nie in Wände, auf die
## Fahrbahn oder in Hindernisse.
func push_toy(toy: Node3D, dir: Vector3, strength: float) -> Vector3:
	dir.y = 0.0
	dir = dir.normalized().rotated(Vector3.UP, _rng.randf_range(-0.5, 0.5))
	var kind := String(toy.get_meta("kind", "mouse"))
	var rolls := kind in ["ball", "yarn"]
	var dist := _rng.randf_range(0.35, 0.9) * strength * (1.6 if rolls else 1.0)
	var start := toy.global_position
	var space := get_world_3d().direct_space_state
	var want := dist
	# an einer Wand: zur Seite (oder zurück) statt in die Wand
	for turn in [0.0, 1.4, -1.4, PI]:
		var d := dir.rotated(Vector3.UP, turn)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(start + Vector3.UP * 0.03, start + Vector3.UP * 0.03 + d * (want + 0.05), 1 | 8))
		dist = want if hit.is_empty() else maxf(0.0, start.distance_to(hit.position) - 0.06)
		if dist > want * 0.5:
			dir = d
			break
	var end := start + dir * dist
	var l := _outside.to_local(end)
	if not toy_inside(toy):
		var lat := street.centerline.project(Vector2(l.x, l.z)).y
		if absf(lat) < GameConfig.street_width / 2.0 + 0.2 or not street.clear_of_static(Vector2(l.x, l.z), 0.1):
			end = start + dir * dist * 0.3
	if _toy_tweens.has(toy):
		(_toy_tweens[toy] as Tween).kill()
	var tween := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var time := 0.45 + dist * 0.6
	tween.tween_property(toy, "global_position", end, time)
	if rolls:
		var axis := Vector3.UP.cross(dir).normalized()
		var turns := dist / 0.045
		var base := toy.global_basis
		tween.parallel().tween_method(func(k: float) -> void:
			if is_instance_valid(toy):
				toy.global_basis = Basis(axis, k * turns) * base, 0.0, 1.0, time)
	_toy_tweens[toy] = tween
	tween.finished.connect(func() -> void:
		if _toy_tweens.get(toy) == tween:
			_toy_tweens.erase(toy))
	return end


## Wohin ein hochgeschubstes Spielzeug fällt (vor der Katze, 0,45–1 m; nie in Wände, auf die Fahrbahn oder in
## Hindernisse), sonst Vector3.INF.
func _toss_landing(cat: StreetCat, toy: Node3D) -> Vector3:
	var dir := cat.global_basis.z
	dir.y = 0.0
	dir = dir.normalized().rotated(Vector3.UP, _rng.randf_range(-0.4, 0.4))
	var start := toy.global_position
	var dist := _rng.randf_range(0.45, 1.0) * cat.scale.x
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(start + Vector3.UP * 0.1,
		start + Vector3.UP * 0.1 + dir * (dist + 0.15), 1 | 8))
	if not hit.is_empty():
		return Vector3.INF
	var end := start + dir * dist
	if not toy_inside(toy):
		var l := _outside.to_local(end)
		if absf(street.centerline.project(Vector2(l.x, l.z)).y) < GameConfig.street_width / 2.0 + 0.2 \
				or not street.clear_of_static(Vector2(l.x, l.z), 0.15):
			return Vector3.INF
	return end


## Hochgeschubstes Spielzeug fliegt in einem kleinen Bogen (dreht sich dabei) und landet bei landing.
func toss_toy(toy: Node3D, landing: Vector3) -> void:
	var start := toy.global_position
	var height := _rng.randf_range(0.3, 0.55)
	var points := PackedVector3Array()
	for k in 21:
		var t := k / 20.0
		points.append(start.lerp(landing, t) + Vector3.UP * (4.0 * height * t * (1.0 - t)))
	_fly(toy, points, 0.6, Callable())


## Flüge von Spielzeug (geworfen, hochgeschubst): im Schritt des Straßenlebens bewegt (so stimmt es auch beim Vorspulen
## im Prüfwerkzeug). Eintrag: toy, points, time, t, spin, base, landed (Callable).
var _flights: Array[Dictionary] = []


func _fly(toy: Node3D, points: PackedVector3Array, time: float, landed: Callable) -> void:
	if _toy_tweens.has(toy):
		(_toy_tweens[toy] as Tween).kill()
		_toy_tweens.erase(toy)
	for f in _flights.duplicate():
		if f.toy == toy:
			_flights.erase(f)
	_flights.append({"toy": toy, "points": points, "time": maxf(time, 0.05), "t": 0.0,
		"spin": Vector3(_rng.randf_range(-1, 1), 0.5, _rng.randf_range(-1, 1)).normalized(),
		"base": Basis(Vector3.UP, _rng.randf() * TAU), "landed": landed})


func _step_flights(delta: float) -> void:
	for f in _flights.duplicate():
		var toy: Node3D = f.toy
		if not is_instance_valid(toy) or toy.get_meta("held", false):
			_flights.erase(f)
			continue
		f.t = float(f.t) + delta
		var k := clampf(float(f.t) / float(f.time), 0.0, 1.0)
		var points: PackedVector3Array = f.points
		var x := k * (points.size() - 1)
		var i := mini(int(x), points.size() - 2)
		toy.global_position = points[i].lerp(points[i + 1], x - i)
		toy.global_basis = Basis(f.spin, k * TAU * 2.0) * (f.base as Basis)
		if k >= 1.0:
			_flights.erase(f)
			toy.global_basis = Basis(Vector3.UP, _rng.randf() * TAU)
			if (f.landed as Callable).is_valid():
				(f.landed as Callable).call()


func is_flying(toy: Node3D) -> bool:
	for f in _flights:
		if f.toy == toy:
			return true
	return false


## Die Spielfigur hebt ein Spielzeug auf: Katzen, die gerade damit spielen, lassen es (und gehen weiter).
func _player_takes(toy: Node3D, who: Node) -> void:
	if not who is Player or is_instance_valid((who as Player).held_toy) or not toy.get_meta("loose", false):
		return
	if _toy_tweens.has(toy):
		(_toy_tweens[toy] as Tween).kill()
		_toy_tweens.erase(toy)
	toy.set_meta("loose", false)
	toy.set_meta("held", true)
	(toy.get_node("Interactable") as Interactable).is_enabled = false
	for cat in _cats:
		if _meta(cat, "playing_toy") == toy and not cat.inside:
			cat.set_meta("playing_toy", null)
			_continue_visit(cat)
	(who as Player).hold_toy(toy)


## Aufheben nur, wenn das Spielzeug frei und ruhig liegt.
func _update_toy_pickups() -> void:
	for toy in _toys:
		var pick := toy.get_node_or_null("Interactable") as Interactable
		if pick:
			pick.is_enabled = toy.visible and toy.get_meta("loose", false) and not toy.get_meta("held", false) \
				and not _toy_tweens.has(toy) and not is_flying(toy)


## Die Spielfigur wirft ein Spielzeug (start, Geschwindigkeit in der Welt): Flugbahn mit Schwerkraft, an Wänden prallt
## es ab, am Boden landet es (Bälle rollen noch ein Stück). Danach rennt eine Katze, die es sieht, hinterher.
func throw_toy(toy: Node3D, start: Vector3, velocity3: Vector3) -> void:
	if toy.get_parent():
		toy.get_parent().remove_child(toy)
	add_child(toy)
	toy.visible = true
	toy.set_meta("held", false)
	toy.set_meta("left_by", null)
	var pick := toy.get_node_or_null("Interactable") as Interactable
	if pick:
		pick.set_collision_layer_value(Interactable.INTERACTABLE_LAYER, true)
	var space := get_world_3d().direct_space_state
	var points := PackedVector3Array([start])
	var p := start
	var v := velocity3
	var dt := 0.03
	for i in 220:
		var np := p + v * dt
		v.y -= 9.8 * dt
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p, np, 1 | 8))
		if not hit.is_empty():
			var n: Vector3 = hit.normal
			if n.y > 0.6:
				points.append(hit.position + n * 0.012)
				break
			np = hit.position + n * 0.04
			v = v.bounce(n) * 0.4
		points.append(np)
		p = np
	# nie unter den Gehweg (kein Boden getroffen, z. B. hinter einer Grenze): auf die letzte Stelle über dem Boden
	var floor_y := floor_y_room() if toy_inside(toy) else _outside.global_position.y
	var last := points[points.size() - 1]
	if last.y < floor_y:
		for i in points.size():
			points[i].y = maxf(points[i].y, floor_y + 0.015)
	_fly(toy, points, points.size() * dt, func() -> void:
		if not is_instance_valid(toy):
			return
		# auf der Treppe bleibt nichts liegen: es kullert die Stufen hinunter
		if on_stairs(toy.global_position):
			_tumble_down(toy)
			return
		toy.set_meta("loose", true)
		var rest := toy.global_position
		if String(toy.get_meta("kind", "")) in ["ball", "yarn"]:
			rest = push_toy(toy, Vector3(velocity3.x, 0.0, velocity3.z), 0.7)
		_toy_landed(toy, rest))
	throws += 1


## Liegt ein Punkt (Welt) auf der Eingangstreppe der Bücherei (Podest oder Stufen, oberhalb des Gehwegs)?
func on_stairs(point: Vector3) -> bool:
	if point.y < _outside.global_position.y + 0.04 or (_room and _room.is_inside_build_area(point)):
		return false
	var door := StreetLayout.door_center()
	var out := StreetLayout.door_outward()
	var l := _outside.to_local(point)
	var d := Vector3(l.x - door.x, 0.0, l.z - door.z)
	var depth := GameConfig.entrance_podium_depth + GameConfig.entrance_step_count * GameConfig.entrance_step_depth
	return d.dot(out) > -0.1 and d.dot(out) < depth + 0.1 and absf(d.dot(out.cross(Vector3.UP))) < StreetLayout.diagonal_width() / 2.0 + 0.1


## Spielzeug kullert von der Treppe auf den Gehweg davor (in kleinen Hüpfern von Stufe zu Stufe).
func _tumble_down(toy: Node3D) -> void:
	var out := StreetLayout.door_outward()
	var depth := GameConfig.entrance_podium_depth + GameConfig.entrance_step_count * GameConfig.entrance_step_depth
	var door := _ground(Vector2(StreetLayout.door_center().x, StreetLayout.door_center().z))
	var start := toy.global_position
	var side := out.cross(Vector3.UP)
	var end := door + out * (depth + _rng.randf_range(0.35, 0.8)) + side * (start - door).dot(side)
	end.y = _outside.global_position.y + 0.015
	var points := PackedVector3Array()
	for k in 25:
		var t := k / 24.0
		var p := start.lerp(end, t)
		p.y = lerpf(start.y, end.y, t) + absf(sin(t * PI * 3.0)) * 0.07 * (1.0 - t)
		points.append(p)
	_fly(toy, points, 0.8, func() -> void:
		if is_instance_valid(toy):
			toy.set_meta("loose", true)
			_toy_landed(toy, toy.global_position))


## Von drinnen oder von der Treppe hinunter auf den Gehweg, danach weiter wie immer.
func _way_down(cat: StreetCat) -> Array[Dictionary]:
	var door := StreetLayout.door_center()
	var out := StreetLayout.door_outward()
	var room_y := floor_y_room()
	var door_point := Vector3(door.x, room_y, door.z)
	var door_in := door_point - out * 0.6
	var a: Array[Dictionary] = []
	if cat.inside:
		var way: Array = [cat.global_position]
		var route := _find_path(_room_grid(), cat.global_position, door_in)
		way.append_array(route)
		if route.is_empty():
			way.append(door_in)
		a.append(_walk(way))
		a.append({"type": "call", "callable": func(c: StreetCat) -> void:
			c.insert_actions(_door_leave(door_point, out, door_in, _wait_spot(true, c)))})
		a.append({"type": "inside", "value": false})
	else:
		a.append(_walk([cat.global_position, _podium_point(door_point, out)]))
	a.append_array(_stairs(door_point, out, room_y, false, cat.adult))
	a.append({"type": "call", "callable": _continue_visit})
	return a


## Gelandetes Spielzeug: die nächste Katze, die es sehen kann (frei, auf dem Boden, gleiche Höhe), rennt hin,
## springt drauf und spielt damit.
func _toy_landed(toy: Node3D, rest: Vector3) -> void:
	var best: StreetCat = null
	var best_d := GameConfig.cat_chase_distance
	var space := get_world_3d().direct_space_state
	for cat in _cats:
		if not cat.active or cat.has_toy() or cat._rest_on != null or not cat.on_ground():
			continue
		if cat.get_action_type() in ["jump", "pounce", "leave", "wait_door"] or _meta(cat, "playing_toy") != null:
			continue
		# nur auf derselben Ebene hinterher (nicht von der Treppe hinunter oder hinauf – dort liefe sie durch die Stufen)
		if not (cat.inside or cat.on_street_level()):
			continue
		var d := rest - cat.global_position
		if absf(d.y) > 0.15:
			continue
		d.y = 0.0
		if d.length() > best_d:
			continue
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(cat.global_position + Vector3.UP * 0.2,
			rest + Vector3.UP * 0.05, 1 | 8))
		if not hit.is_empty():
			continue
		best = cat
		best_d = d.length()
	if best == null or _rng.randf() > GameConfig.cat_chase_chance:
		return
	_release_claims(best)
	var to := rest - best.global_position
	to.y = 0.0
	var dir := to.normalized()
	var a: Array[Dictionary] = [{"type": "turn", "face": to}, {"type": "anim", "anim": "crouch", "time": _rng.randf_range(0.35, 0.7)}]
	if to.length() > 0.9:
		var stop := rest - dir * 0.45
		stop.y = best.global_position.y
		var run := _walk([best.global_position, stop], GameConfig.cat_run_speed)
		run["run"] = true
		a.append(run)
	var catch := rest - dir * 0.1
	catch.y = best.global_position.y
	a.append({"type": "pounce", "to": catch})
	a.append_array(_play_actions(best, toy, _rng.randi_range(2, 4)))
	best.replace_actions(a)
	chases += 1


func toy_inside(toy: Node3D) -> bool:
	return _room != null and _room.is_inside_build_area(toy.global_position) and absf(toy.global_position.y - floor_y_room()) < 0.6


func floor_y_room() -> float:
	return _room.global_position.y + _room.floor_height if _room else 0.0


## Spielen: anstupsen, hinterher, draufspringen – ein paar Runden, dann mitnehmen oder liegen lassen.
func _play_actions(cat: StreetCat, toy: Node3D, rounds: int) -> Array[Dictionary]:
	var a: Array[Dictionary] = []
	a.append({"type": "call", "callable": func(c: StreetCat) -> void: c.set_meta("playing_toy", toy)})
	a.append({"type": "call", "callable": func(c: StreetCat) -> void: _play_round(c, toy, rounds)})
	return a


func _play_round(cat: StreetCat, toy: Node3D, rounds: int) -> void:
	if not is_instance_valid(toy) or not toy.visible or toy.get_meta("held", false):
		return
	var a: Array[Dictionary] = []
	var to_toy := toy.global_position - cat.global_position
	to_toy.y = 0.0
	if to_toy.length() > 0.32:
		# hinterher (rennen, wenn es weit gerollt ist)
		var stop := toy.global_position - to_toy.normalized() * 0.24
		stop.y = cat.global_position.y
		if to_toy.length() > 0.9 and _rng.randf() < 0.5:
			a.append({"type": "turn", "face": to_toy})
			a.append({"type": "anim", "anim": "crouch", "time": _rng.randf_range(0.7, 1.5), "chatter": true})
			var land := toy.global_position - to_toy.normalized() * 0.12
			land.y = cat.global_position.y
			a.append({"type": "pounce", "to": land})
		else:
			a.append(_walk([cat.global_position, stop], GameConfig.cat_run_speed * 0.7 if to_toy.length() > 0.8 else -1.0))
	# manchmal hochschubsen und hinterherspringen (fangen), sonst anstupsen
	var land := _toss_landing(cat, toy) if _rng.randf() < GameConfig.cat_toy_toss_chance else Vector3.INF
	if land != Vector3.INF:
		a.append({"type": "bat", "toy": toy, "strength": 1.0, "toss": land})
		var away := land - cat.global_position
		away.y = 0.0
		a.append({"type": "turn", "face": away})
		a.append({"type": "anim", "anim": "crouch", "time": 0.3})
		var catch := land - away.normalized() * 0.1
		catch.y = cat.global_position.y
		a.append({"type": "pounce", "to": catch})
	else:
		a.append({"type": "bat", "toy": toy, "strength": _rng.randf_range(0.5, 1.1)})
	if rounds > 1:
		a.append({"type": "call", "callable": func(c: StreetCat) -> void: _play_round(c, toy, rounds - 1)})
	else:
		a.append({"type": "call", "callable": func(c: StreetCat) -> void: _end_play(c, toy)})
	cat.insert_actions(a)


func _end_play(cat: StreetCat, toy: Node3D) -> void:
	cat.set_meta("playing_toy", null)
	if not is_instance_valid(toy) or not toy.visible or toy.get_meta("held", false):
		return
	var a: Array[Dictionary] = []
	if _rng.randf() < 0.55:
		# mitnehmen
		var stop := toy.global_position
		stop.y = cat.global_position.y
		a.append(_walk([cat.global_position, stop + (cat.global_position - stop).normalized() * 0.18]))
		a.append({"type": "toy_take", "toy": toy})
	else:
		a.append({"type": "anim", "anim": "sit", "time": _rng.randf_range(1.5, 3.0)})
		a.append({"type": "anim", "anim": "groom", "time": _rng.randf_range(2.0, 4.0)})
	if not cat.inside:
		a.append({"type": "call", "callable": _continue_visit})
	cat.insert_actions(a)


## Liegendes Spielzeug in Sicht? Hingehen, schnuppern, spielen. Trägt die Katze selbst etwas, lässt sie es manchmal
## an einer Hauswand oder Laterne liegen.
func _try_toy(cat: StreetCat) -> void:
	if cat.has_toy():
		# Wahrscheinlichkeit je Minute → je Blick (alle 0,4 s)
		if _rng.randf() < GameConfig.cat_toy_leave_chance * 0.4 / 60.0:
			_leave_toy(cat)
		return
	if int(cat.get_meta("plays", 0)) >= 2:
		return   # höchstens zweimal je Besuch spielen
	for toy in _toys:
		if not toy.visible or not toy.get_meta("loose", false) or toy_inside(toy):
			continue
		if _meta(toy, "left_by") == cat:
			continue   # das eigene, gerade liegen gelassene Spielzeug nicht gleich wieder holen
		var d := toy.global_position - cat.global_position
		d.y = 0.0
		if d.length() > 3.5 or d.length() < 0.2 or absf(toy.global_position.y - cat.global_position.y) > 0.3:
			continue
		var stop := toy.global_position - d.normalized() * 0.24
		stop.y = cat.global_position.y
		var a: Array[Dictionary] = [_walk([cat.global_position, stop])]
		a.append({"type": "turn", "face": d})
		a.append({"type": "anim", "anim": "sniff", "time": _rng.randf_range(1.2, 2.5)})
		a.append_array(_play_actions(cat, toy, _rng.randi_range(2, 4)))
		cat.replace_actions(a)
		cat.set_meta("plays", int(cat.get_meta("plays", 0)) + 1)
		plays += 1
		return


## Spielzeug an der Hauswand oder am Fuß einer Laterne liegen lassen (bleibt dort, bis eine Katze es findet).
func _leave_toy(cat: StreetCat) -> void:
	var local := _outside.to_local(cat.global_position)
	var lage := street.centerline.project(Vector2(local.x, local.z))
	var side := 1 if lage.y > 0.0 else -1
	var spot := _side_point(side, lage.x + cat.global_basis.z.dot(Vector3(1, 0, 0)) * 0.5, 0.0)
	var a: Array[Dictionary] = [_walk([cat.global_position, spot])]
	a.append({"type": "toy_drop"})
	a.append({"type": "anim", "anim": "sniff", "time": 1.5})
	a.append({"type": "call", "callable": _continue_visit})
	cat.replace_actions(a)


# --- In der Bücherei ---

## Hinein (Stufen hinaufhüpfen, an der Tür warten, wenn sie zu ist), ins Körbchen bzw. auf Sessel/Sofa/Teppich,
## schlafen und schnurren, wieder hinaus (drinnen neben der Tür warten, wenn sie zu ist), Stufen hinab.
func _inside_actions(cat: StreetCat, target: Dictionary) -> Array[Dictionary]:
	var door := StreetLayout.door_center()
	var out := StreetLayout.door_outward()
	var room_y := floor_y_room()
	var door_point := Vector3(door.x, room_y, door.z)
	var door_in := door_point - out * 0.6
	var grid := _room_grid()
	var path := _find_path(grid, door_in, target.front)
	if path.is_empty():
		return []
	var a: Array[Dictionary] = []
	a.append_array(_stairs(door_point, out, room_y, true, cat.adult))
	var podium := _podium_point(door_point, out)
	# erst oben entscheiden: Tür offen → geradewegs hinein; zu → seitlich unter dem Einwurf warten (seit der Nachbesserung
	# von 6h – vorher ging sie immer erst zur Seite: ein Haken nach rechts vor der offenen Tür)
	a.append({"type": "call", "callable": func(c: StreetCat) -> void:
		_go_to_door(c, door_point, out, podium)})
	a.append({"type": "inside", "value": true})
	var walk_in: Array = [door_point + out * 0.15]
	walk_in.append_array(_threshold(door_point, out, true))
	walk_in.append(door_in)
	walk_in.append_array(path)
	a.append(_walk(walk_in))
	var rest := _rng.randf_range(GameConfig.cat_inside_time.x, GameConfig.cat_inside_time.y)
	var top: Vector3 = target.top
	var face: Vector3 = target.face
	a.append({"type": "claim", "callable": target.claim})
	_jump_on(a, target.front, top)
	if target.has("node"):
		a.append({"type": "rest_on", "node": target.node})
	a.append({"type": "turn", "face": face})
	a.append({"type": "toy_drop"})
	a.append({"type": "anim", "anim": "lie", "time": _rng.randf_range(4.0, 8.0)})
	a.append({"type": "purr_on"})
	a.append({"type": "anim", "anim": "sleep", "time": rest})
	a.append({"type": "purr_off"})
	a.append({"type": "anim", "anim": "sit", "time": 2.0})
	a.append({"type": "toy_take"})
	a.append({"type": "rest_off"})
	_jump_off(a, top, target.front)
	a.append({"type": "release_seat"})
	a.append({"type": "call", "callable": func(c: StreetCat) -> void: _release_claims(c)})
	a.append({"type": "claim_end"})
	var walk_out: Array = path.duplicate()
	walk_out.reverse()
	a.append(_walk(walk_out))
	a.append({"type": "call", "callable": func(c: StreetCat) -> void:
		c.insert_actions(_door_leave(door_point, out, door_in, _wait_spot(true, c)))})
	a.append({"type": "inside", "value": false})
	a.append_array(_stairs(door_point, out, room_y, false, cat.adult))
	return a


## Oben auf dem Podest: zur Tür – oder wieder hinunter, wenn sie zu ist und auf beiden Warteplätzen schon eine Katze sitzt.
func _go_to_door(cat: StreetCat, door_point: Vector3, out: Vector3, podium: Vector3) -> void:
	var spot := _wait_spot(false, cat)
	if spot == Vector3.INF and not door_open():
		cat.replace_actions(_way_down(cat))
		return
	cat.insert_actions(_door_approach(door_point, out, podium, spot))


## Zur Tür (draußen, vom Podest aus): offen → direkt hin; zu → am Warteplatz warten, dann hin.
func _door_approach(door_point: Vector3, out: Vector3, podium: Vector3, wait_out: Vector3) -> Array[Dictionary]:
	var a: Array[Dictionary] = []
	var at_door := door_point + out * 0.15
	if door_open():
		a.append(_walk([podium, at_door]))
	else:
		a.append(_walk([podium, wait_out]))
		a.append({"type": "wait_door", "face": door_point - wait_out})
		a.append(_walk([wait_out, at_door]))
	return a


## Hinaus (drinnen, vom letzten Punkt des Wegs): offen → direkt über die Schwelle; zu → neben der Tür warten.
func _door_leave(door_point: Vector3, out: Vector3, door_in: Vector3, wait_in: Vector3) -> Array[Dictionary]:
	var a: Array[Dictionary] = []
	var walk_back: Array = [door_in]
	if not door_open():
		a.append(_walk([door_in, wait_in]))
		a.append({"type": "wait_door", "face": door_point - wait_in})
		walk_back = [wait_in, door_in]
	walk_back.append_array(_threshold(door_point, out, false))
	walk_back.append(door_point + out * 0.15)
	a.append(_walk(walk_back))
	return a


## Über die Türschwelle (der untere Rahmen der Türöffnung, FacadeLayout.CASING hoch, von 0,23 m innen bis 0,07 m
## außen vor der Wand): hinauf, darüber, hinunter – nie hindurch.
func _threshold(door_point: Vector3, out: Vector3, going_in: bool) -> Array:
	var top := Vector3.UP * (FacadeLayout.CASING + 0.006)
	var pts := [door_point + out * 0.115, door_point + out * 0.075 + top, door_point - out * 0.235 + top,
		door_point - out * 0.275]
	if not going_in:
		pts.reverse()
	return pts


func _podium_point(door_point: Vector3, out: Vector3) -> Vector3:
	return door_point + out * (GameConfig.entrance_podium_depth * 0.55)


## Warteplatz an der Tür: draußen auf dem Podest seitlich unter dem Einwurf, drinnen neben der Tür – immer
## außerhalb des Schwenkbereichs der Tür (die Tür geht nach innen auf). Jede Katze bekommt ihren eigenen (seit der Testrunde
## „Story“: vorher warteten zwei auf demselben Platz und saßen ineinander); draußen INF, wenn alle besetzt sind.
func _wait_spot(inside_room: bool, cat: StreetCat) -> Vector3:
	var door := StreetLayout.door_center()
	var out := StreetLayout.door_outward()
	var room_y := floor_y_room()
	var door_point := Vector3(door.x, room_y, door.z)
	var along := Vector3.UP.cross(out).normalized()
	var box := ReturnBox.find(get_tree())
	var side := 1.0
	if box:
		side = signf((box.global_position - door_point).dot(along))
		if side == 0.0:
			side = 1.0
	var candidates: Array[Vector3] = []
	if inside_room:
		for s in [side, -side]:
			for reach in [0.95, 1.2, 1.45]:
				candidates.append(door_point + along * s * reach - out * 0.35)
	else:
		for s in [side, -side]:
			for reach in [0.7, 0.55, 0.85]:
				candidates.append(door_point + along * s * reach + out * 0.3)
	for p in candidates:
		if _door and _door.in_swing(p + Vector3.UP * 0.1):
			continue
		if inside_room and _room and not _room.is_inside_build_area(p):
			continue
		if _wait_spot_taken(p, cat):
			continue
		_door_waits[cat] = p
		return p
	# drinnen geht es nicht anders hinaus: dann eben an den ersten Platz (hinsetzen wird sie sich dort nicht, rest_place_taken)
	return candidates[0] if inside_room else Vector3.INF


## Wartet auf diesem Platz schon eine andere Katze (oder ist dorthin unterwegs), oder ruht dort gerade eine?
func _wait_spot_taken(spot: Vector3, cat: StreetCat) -> bool:
	for other in _cats:
		if other == cat:
			continue
		var waits := other.get_action_type() == "wait_door"
		for action in other.get_actions():
			waits = waits or String(action.get("type", "")) == "wait_door"
		var claimed: Vector3 = _door_waits.get(other, Vector3.INF)
		if waits and claimed.distance_to(spot) < CAT_GAP:
			return true
		if other.get_action_type() != "walk" and other.global_position.distance_to(spot) < CAT_GAP:
			return true
	return false


## Sitzt oder liegt genau hier schon eine andere Katze? Dann ruht diese nicht auch noch hier (StreetCat._start_anim), sonst
## steckten sie ineinander. Zwei, die sich begrüßen, stehen Nase an Nase weiter auseinander.
func rest_place_taken(cat: StreetCat) -> bool:
	for other in _cats:
		if other == cat or not other.active or other.get_action_type() in ["walk", "jump", "pounce", "follow", "turn"]:
			continue
		var d := other.global_position - cat.global_position
		if absf(d.y) < 0.3 and Vector2(d.x, d.z).length() < CAT_REST_GAP * maxf(cat.scale.x, other.scale.x):
			return true
	return false


## Treppe der Bücherei: an jeder Stufe hinaufhüpfen bzw. vorwärts hinuntersteigen.
func _stairs(door_point: Vector3, out: Vector3, room_y: float, up: bool, climb: bool = false) -> Array[Dictionary]:
	var count := GameConfig.entrance_step_count
	var tread := GameConfig.entrance_step_depth
	var rise := GameConfig.shop_floor_rise / float(count + 1)
	var podium := GameConfig.entrance_podium_depth
	var ground := room_y - GameConfig.shop_floor_rise
	var steps: Array = []    # [Punkt vor der Kante (unten), Punkt nach der Kante (oben)]
	for k in count + 1:
		var edge := podium + (count - k) * tread
		var below := ground + k * rise
		steps.append([door_point + out * (edge + 0.12) + Vector3.UP * (below - room_y),
			door_point + out * (edge - 0.1) + Vector3.UP * (below + rise - room_y)])
	var a: Array[Dictionary] = []
	var entrance := _ground(StreetPaths.library_entrance())
	if climb:
		# Große Katzen steigen Stufe für Stufe (ohne Hüpfen; seit der Nachbesserung von 6h mit eigener Bewegung
		# stairs_up/stairs_down: Körper geneigt, Vorderbeine hinauf hoch angehoben, hinunter tief nach vorn): gerade die
		# Treppe entlang, die Mitte auf der Linie über den Stufenkanten
		var bottom: Vector3 = steps[0][0]
		var top: Vector3 = steps[steps.size() - 1][1]
		var foot := bottom + out * 0.25
		foot.y = bottom.y
		var landing := _podium_point(door_point, out)
		if up:
			a.append(_walk([entrance, foot]))
			a.append({"type": "turn", "face": -out})
			var climb_walk := _walk([foot, bottom, top], GameConfig.cat_stair_speed)
			climb_walk["anim"] = "stairs_up"
			a.append(climb_walk)
			a.append(_walk([top, landing]))
		else:
			a.append(_walk([landing, top]))
			a.append({"type": "turn", "face": out})
			var down_walk := _walk([top, bottom, foot], GameConfig.cat_stair_speed)
			down_walk["anim"] = "stairs_down"
			a.append(down_walk)
		return a
	if up:
		var last := entrance
		for st: Array in steps:
			a.append(_walk([last, st[0]]))
			a.append({"type": "turn", "face": -out})
			a.append({"type": "jump", "to": st[1]})
			last = st[1]
		a.append(_walk([last, _podium_point(door_point, out)]))
	else:
		var last := _podium_point(door_point, out)
		for i in range(steps.size() - 1, -1, -1):
			var st: Array = steps[i]
			a.append(_walk([last, st[1]]))
			a.append({"type": "turn", "face": out})
			a.append({"type": "jump", "to": st[0]})
			last = st[0]
		a.append(_walk([last, entrance]))
	return a


## Ziel in der Bücherei: ein freies Katzenkörbchen (bevorzugt), sonst ein freier Sitz eines Sessels oder Sofas,
## sonst die Mitte eines Teppichs. { top (Liegeplatz), front (Boden davor), face, claim, node }.
func _inside_target(cat: StreetCat = null) -> Dictionary:
	if _room == null or _door == null:
		return {}
	var room_y := floor_y_room()
	# Körbchen sind für die jungen Katzen gebaut – die großen nehmen Sessel, Sofa oder Teppich
	var baskets: Array[Node] = []
	if cat == null or not cat.adult:
		baskets = get_tree().get_nodes_in_group(CAT_SPOT_GROUP)
	for spot: Node3D in baskets:
		if not spot.is_inside_tree() or _meta(spot, "occupant") != null or not _room.is_ancestor_of(spot):
			continue
		var fwd := spot.global_basis.z
		fwd.y = 0.0
		fwd = fwd.normalized()
		var front := Vector3(spot.global_position.x, room_y, spot.global_position.z) + fwd * 0.42
		return {"top": spot.global_position, "front": front, "face": -fwd.rotated(Vector3.UP, _rng.randf_range(-0.8, 0.8)),
			"node": spot, "claim": func(c: StreetCat) -> bool: return _claim_basket(c, spot)}
	var seats: Array[SeatPoint] = []
	var rugs: Array[PlacedFurniture] = []
	for item in _room.get_placed_furniture():
		if item.data == null:
			continue
		var sub := String(item.data.subcategory)
		if sub in ["armchair", "sofa"]:
			for seating: Seating in item.find_children("*", "Seating", true, false):
				seats.append_array(seating.get_free_seats())
		elif sub == "rug":
			rugs.append(item)
	seats.shuffle()
	for seat in seats:
		var forward := seat.global_basis.z
		forward.y = 0.0
		forward = forward.normalized()
		var front := Vector3(seat.global_position.x, room_y, seat.global_position.z) + forward * 0.5
		return {"top": seat.global_position, "front": front, "face": forward, "node": seat,
			"claim": func(c: StreetCat) -> bool: return _claim_seat(c, seat)}
	if not rugs.is_empty():
		var rug: PlacedFurniture = rugs[_rng.randi() % rugs.size()]
		var a := _rng.randf() * TAU
		var p := Vector3(rug.global_position.x, room_y, rug.global_position.z)
		return {"top": p, "front": p + Vector3(sin(a), 0.0, cos(a)) * 0.3, "face": Vector3(sin(a), 0.0, cos(a)),
			"claim": func(c: StreetCat) -> bool: return not rest_place_taken(c)}
	return {}


## Raster der Bücherei: frei = dort passt eine Katze zwischen Möbeln und Wänden hindurch.
func _room_grid() -> Dictionary:
	var area := _room.build_area
	var nx := int(ceil(area.size.x / GRID_CELL))
	var nz := int(ceil(area.size.y / GRID_CELL))
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(0, 0, nx, nz)
	grid.cell_size = Vector2.ONE
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var space := get_world_3d().direct_space_state
	var shape := CylinderShape3D.new()
	shape.radius = 0.13
	shape.height = 0.26
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = FURNITURE_MASK
	for i in nx:
		for j in nz:
			var p := _cell_pos(Vector2i(i, j))
			query.transform = Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.17)
			if not _room.is_inside_build_area(p) or not space.intersect_shape(query, 1).is_empty():
				grid.set_point_solid(Vector2i(i, j), true)
	return {"grid": grid, "nx": nx, "nz": nz}


func _cell_pos(cell: Vector2i) -> Vector3:
	var area := _room.build_area
	var local := Vector3(area.position.x + (cell.x + 0.5) * GRID_CELL, _room.floor_height, area.position.y + (cell.y + 0.5) * GRID_CELL)
	return _room.to_global(local)


func _cell_of(p: Vector3, grid: Dictionary) -> Vector2i:
	var local := _room.to_local(p)
	var area := _room.build_area
	return Vector2i(clampi(int((local.x - area.position.x) / GRID_CELL), 0, grid.nx - 1),
		clampi(int((local.z - area.position.y) / GRID_CELL), 0, grid.nz - 1))


## Nächste freie Zelle (bis 4 Zellen Umkreis).
func _free_cell(cell: Vector2i, grid: Dictionary) -> Vector2i:
	var astar: AStarGrid2D = grid.grid
	if not astar.is_point_solid(cell):
		return cell
	for r in range(1, 5):
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var c := cell + Vector2i(dx, dz)
				if astar.is_in_boundsv(c) and not astar.is_point_solid(c):
					return c
	return Vector2i(-1, -1)


func _find_path(grid: Dictionary, from: Vector3, to: Vector3) -> Array:
	var astar: AStarGrid2D = grid.grid
	var a := _free_cell(_cell_of(from, grid), grid)
	var b := _free_cell(_cell_of(to, grid), grid)
	if a.x < 0 or b.x < 0:
		return []
	var cells := astar.get_id_path(a, b)
	if cells.is_empty():
		return []
	var result: Array = []
	for i in cells.size():
		# nur jede zweite Zelle (weniger Zickzack)
		if i == cells.size() - 1 or i % 2 == 0:
			result.append(_cell_pos(cells[i]))
	result.append(to)
	return result


# --- Hilfen für die Katzen ---

func door_open() -> bool:
	return _door != null and _door.is_open


func floor_y(cat: StreetCat) -> float:
	if cat.inside and _room:
		return floor_y_room()
	return _outside.global_position.y


func is_visible_point(point: Vector3) -> bool:
	return street.is_visible_point(point)


## Steht jemand direkt vor der Katze (Spielfigur, Passant, andere Katze)?
func blocked_ahead(cat: StreetCat, dir: Vector3) -> bool:
	return blocker_ahead(cat, dir) != null


## Wer steht direkt vor der Katze (Spielfigur, Passant, Katze) – oder null.
func blocker_ahead(cat: StreetCat, dir: Vector3) -> Node3D:
	var p := cat.global_position
	var others: Array = []
	var player := street.get_player()
	if player:
		others.append([player.global_position, StreetLife.PLAYER_RADIUS, player])
	if not cat.inside:
		for walker in street.get_walkers():
			if walker != cat._action.get("ignore") and not cat.pass_agents.has(walker):
				others.append([walker.global_position, walker.radius * walker.scale.x, walker])
	if not cat._action.get("pass_cats", false):
		for other in _cats:
			if other != cat and other.on_ground() and other.inside == cat.inside and not cat.pass_agents.has(other):
				others.append([other.global_position, other.radius, other])
	for o: Array in others:
		var q: Vector3 = o[0]
		var d := Vector3(q.x - p.x, 0.0, q.z - p.z)
		if absf(q.y - p.y) > 1.2:
			continue
		var along := d.dot(dir)
		if along <= 0.05 or along > BLOCK_AHEAD + float(o[1]):
			continue
		if (d - dir * along).length() < BLOCK_SIDE + float(o[1]):
			return o[2]
	return null


## Ruhende Katze geht für jemanden ein Stück beiseite (Stau-Wächter): aufstehen, zur Stelle spot (Straßen-Ebene, 2D), dort
## kurz sitzen, dann weiter wie vorher (dieselbe Ruhe an der neuen Stelle). false = geht hier nicht (Treppe, Mauer …).
func make_way(cat: StreetCat, spot: Vector2, _for_agent: Node3D) -> bool:
	if not cat.is_resting() or cat.inside or on_stairs(cat.global_position):
		return false
	var target := street.to_global(Vector3(spot.x, 0.0, spot.y))
	target.y = cat.global_position.y
	var current: Dictionary = cat._action.duplicate()
	var actions: Array[Dictionary] = [
		{"type": "walk", "points": PackedVector3Array([cat.global_position, target]), "speed": GameConfig.cat_walk_speed},
		{"type": "anim", "anim": "sit", "time": _rng.randf_range(1.5, 3.0)}]
	actions.append(current)
	actions.append_array(cat.get_actions())
	cat.replace_actions(actions)
	return true


## Fahrbahn frei zum Überqueren (kein Fahrzeug in der Nähe oder im Kommen)?
func road_clear(pos: Vector3) -> bool:
	var local := _outside.to_local(pos)
	var s := street.centerline.project(Vector2(local.x, local.z)).x
	for vehicle in street.get_vehicles():
		var ahead := (s - vehicle.get_s()) * vehicle.direction
		# ein stehendes Fahrzeug hält nur auf, wenn es genau auf dem Weg hinüber steht – davor läuft sie einfach über die
		# Straße wie echte Katzen auch (es wartet ja schon); sonst warteten Katze und Fahrrad ewig aufeinander
		if vehicle.speed < 0.3:
			if absf(ahead) < vehicle.length / 2.0 + 0.6:
				return false
			continue
		# ein fahrendes: so weit weg, dass es vor ihr sanft anhalten kann (es bremst erst, wenn sie losläuft – am
		# Bordstein fährt es nur langsam); Bremsweg wie in StreetVehicle._wanted_speed für Katzen
		var brake := GameConfig.bike_brake if vehicle.is_bike else StreetVehicle.BRAKE * 0.5
		var need := vehicle.length / 2.0 + StreetVehicle.STOP_GAP + 1.0 + vehicle.speed * vehicle.speed / (2.0 * brake) \
			+ vehicle.speed * 0.5
		if ahead > -vehicle.length - 1.0 and ahead < maxf(need, GameConfig.cat_road_wait_gap + vehicle.speed * 0.8):
			return false
	return true
