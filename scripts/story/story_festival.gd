class_name StoryFestival
extends Node
## Das Lichterfest im Garten – der letzte Besuch der Geschichte (data/story/chapters.txt, ort: garten): Herr Quast und alle aus der
## Straße stehen abends mit Laternen im Kreis auf der Wiese. Niemand erscheint sichtbar: Sieht man den Garten gerade nicht, stehen
## sie schon da; ist man schon dort, kommen sie nacheinander von der Straße durch die Gasse. Um den Kreis stehen Windlichter in
## der Wiese. Herr Quast kommt als Letzter und erzählt, sobald alle stehen und man bei ihm ist; mit allen anderen kann man reden (E, Sätze in data/story/festival.txt). Nach GameConfig.festival_until_hour oder nach dem
## Schlafen gehen sie nach Hause, sobald keiner hinsieht. Verpasst man das Fest, ist es am nächsten Abend wieder.
## Angelegt von StoryVisits, räumt sich selbst weg.

const LINES_PATH := "res://data/story/festival.txt"
const GROUND_LIGHT := "res://scenes/furniture/out_lantern_candle.tscn"

var _life: StreetLife
var _player: Player
var _chapter: Dictionary = {}
var _garden: GardenArea
var _center := Vector2.INF
## Gäste: [{"who", "look", "spot", "face", "walker", "timer", "light"}] – der erste ist der Gastgeber (Herr Quast)
var _guests: Array[Dictionary] = []
var _lines: Dictionary = {}
## Windlichter: Plätze, an denen noch eins fehlt, und die schon stehen
var _light_spots: Array[Vector2] = []
var _lights: Array[Node3D] = []
## So lange läuft das Fest schon (Sekunden) – Herr Quast wartet nicht ewig auf Nachzügler
var _since_start := 0.0
var _check := 0.0
var _talk: Conversation
var _told := false
var _ending := false
var _rng := RandomNumberGenerator.new()


func setup(life: StreetLife, player: Player, chapter: Dictionary) -> void:
	_life = life
	_player = player
	_chapter = chapter


func _ready() -> void:
	_rng.randomize()
	_lines = load_lines()
	GameClock.woke_up.connect(_on_woke_up)


func _exit_tree() -> void:
	Story.set_visiting(false)


func _physics_process(delta: float) -> void:
	if _center == Vector2.INF:
		_find_place()
		return
	_check -= delta
	_since_start += delta
	if _check <= 0.0:
		_check = 0.7
		if _ending:
			_clean_up()
			return
		if GameClock.minute_of_day() / 60.0 >= GameConfig.festival_until_hour and _talk == null:
			_go_home()
			return
		_place_lights()
		_invite_next()
	if not _told and _talk == null:
		_try_talk()


# --- Platz im Garten ---

## Die freieste Stelle der Wiese suchen (Kreis der Gäste und Platz für die Spielfigur), möglichst nah am großen Baum.
func _find_place() -> void:
	_garden = get_tree().get_first_node_in_group(GardenArea.GROUP) as GardenArea
	if _garden == null or not _garden.nav_ready():
		return
	var best := -INF
	for rect in _garden.grid_rects():
		var p := rect.position
		while p.y < rect.end.y:
			p.x = rect.position.x
			while p.x < rect.end.x:
				var score := _score(p)
				if score > best and not _life.garden_walk(p).is_empty():
					best = score
					_center = p
				p.x += 0.6
			p.y += 0.6
	if _center == Vector2.INF:
		# kein Platz im Garten (alles zugestellt): Herr Quast kommt dann eben in die Bücherei
		_chapter.place = ""
		queue_free()
		return
	_plan_guests()


func _score(p: Vector2) -> float:
	var free := 0.0
	for radius: float in [0.0, 0.8, GameConfig.festival_radius * 0.6, GameConfig.festival_radius, GameConfig.festival_radius + 0.5]:
		for k in 12:
			if _garden.is_walkable(p + Vector2.from_angle(TAU * k / 12.0) * radius):
				free += 1.0
	return free - p.distance_to(GameConfig.backyard_tree) * 0.15


func _plan_guests() -> void:
	# Zur Seite der Gasse bleibt der Kreis offen: Dort kommt man herein und dort steht Herr Quast
	var way := _life.garden_walk(_center)
	var points: PackedVector2Array = (way[way.size() - 1].route as StreetRoute).points
	var before := points[maxi(0, points.size() - 2)]
	var entry := (before - _center).normalized() if before.distance_to(_center) > 0.1 else Vector2.LEFT
	_add_guest(String(_chapter.who), _center + entry * 0.55, entry)
	var names: Array = _chapter.guests
	for i in names.size():
		var angle := deg_to_rad(lerpf(48.0, 312.0, float(i) / maxf(1.0, names.size() - 1)))
		var out := entry.rotated(angle)
		_add_guest(String(names[i]), _center + out * GameConfig.festival_radius, -out)
	# Windlichter hinter dem Kreis, jeweils zwischen zwei Gästen
	var step := 264.0 / maxf(1.0, names.size() - 1)
	for i in names.size() + 1:
		var spot := _center + entry.rotated(deg_to_rad(48.0 + (i - 0.5) * step)) * (GameConfig.festival_radius + 0.55)
		if _garden.is_walkable(spot):
			_light_spots.append(spot)


func _add_guest(who: String, spot: Vector2, face: Vector2) -> void:
	var look := Story.look_of(who)
	if look == null:
		return
	var free := _garden.nearest_walkable(spot)
	_guests.append({"who": who, "look": look, "spot": free if free != Vector2.INF else spot, "face": face, "walker": null,
		"timer": _rng.randf_range(4.0, 10.0), "light": _guests.size() % 2 == 0 and _guests.size() / 2 < GameConfig.festival_lights})


# --- Windlichter ---

## Aufstellen, wo gerade niemand hinsieht.
func _place_lights() -> void:
	for spot: Vector2 in _light_spots.duplicate():
		if _life.is_visible_spot(spot, 0.5) or _life.player_pos().distance_to(spot) < 1.2:
			continue
		_light_spots.erase(spot)
		var lantern := (load(GROUND_LIGHT) as PackedScene).instantiate() as Node3D
		lantern.get_node("Interactable").free()
		var obstacle := StreetObstacle.new()
		obstacle.radius = 0.2
		obstacle.name = "Obstacle"
		lantern.add_child(obstacle)
		_life.add_child(lantern)
		lantern.position = Vector3(spot.x, 0.0, spot.y)  # Rasen = Höhe 0
		lantern.rotation.y = _rng.randf_range(0.0, TAU)
		_lights.append(lantern)
		_life.refresh_static_obstacles()


## Wegräumen, sobald niemand hinsieht. true = alle weg
func _remove_lights() -> bool:
	for lantern: Node3D in _lights.duplicate():
		if not _life.is_visible_spot(_life.to_local2(lantern.global_position), 0.5):
			_lights.erase(lantern)
			lantern.get_node("Obstacle").remove_from_group(StreetLife.OBSTACLE_GROUP)
			lantern.queue_free()
			_life.refresh_static_obstacles()
	return _lights.is_empty()


# --- Ankommen ---

## Sind alle Gäste da (oder wartet Herr Quast schon lange genug)?
func _everyone_here() -> bool:
	if _since_start > GameConfig.festival_patience:
		return true
	for guest in _guests.slice(1):
		if guest.walker == null or (guest.walker as Passerby).get_action_type() != "wait":
			return false
	return true


## Den nächsten Gast herholen: ungesehen gleich an seinen Platz, sonst von der Straße her zu Fuß.
func _invite_next() -> void:
	# der Gastgeber zuletzt
	for guest: Dictionary in _guests.slice(1) + _guests.slice(0, 1):
		if guest.walker != null:
			continue
		if guest == _guests[0] and not _all_invited():
			return
		var look: CharacterLook = guest.look
		var spot: Vector2 = guest.spot
		if not _life.homes.lend_vendor(look.display_name):
			continue
		var wait := {"type": "wait", "anim": &"idle", "until": _is_over, "every": _stand_around.bind(guest)}
		var start := spot
		var face: Vector2 = guest.face
		var actions: Array = [wait]
		if _life.is_visible_spot(spot) or _life.player_pos().distance_to(spot) < 3.5:
			var from := StoryPlaces.street_start(_life, StreetPaths.library_alley_points()[2])
			if from.is_empty():
				return
			start = from.pos
			face = from.face
			actions = _life.garden_walk(spot)
			actions.append(wait)
		actions.append({"type": "leave", "gate": true, "face": guest.face})
		var walker := _life.launch_scripted(start, face, actions, 0.0, hash(look.display_name), 1 if look.is_female() else 0,
			look.display_name)
		if walker == null:
			return  # gerade keine Figur frei
		walker.apply_look(look)
		walker.set_prop(&"lantern")
		var lantern := walker.get_prop_node() as HandLantern
		if lantern:
			lantern.with_light = bool(guest.light)
		walker.finished.connect(_on_guest_gone, CONNECT_ONE_SHOT)
		if guest != _guests[0] or _told:
			walker.story_lines = _lines.get(guest.who, [])
		guest.walker = walker
		if guest == _guests[0] and not _told:
			Story.set_visiting(true)
			Notice.post(self, "Im Garten leuchten Laternen")
		return  # einer nach dem anderen


## Sind alle anderen schon unterwegs oder da? (Nach einer Weile kommt Herr Quast auch so.)
func _all_invited() -> bool:
	return _since_start > GameConfig.festival_patience * 0.5 or _guests.slice(1).all(func(guest: Dictionary) -> bool:
		return guest.walker != null)


## In den Kreis schauen, ist die Spielfigur nah, zu ihr; ab und zu eine kleine Geste.
func _stand_around(walker: Passerby, delta: float, guest: Dictionary) -> void:
	var d := _life.player_pos() - walker.pos
	var host: bool = guest == _guests[0]
	walker.get_action()["face"] = d.normalized() if d.length() > 0.05 and d.length() < (6.0 if host else 2.2) else guest.face
	guest.timer = float(guest.timer) - delta
	if float(guest.timer) <= 0.0 and not walker.talking:
		guest.timer = _rng.randf_range(7.0, 16.0)
		walker.play_idle_clip(ChibiPasserbyModel._weighted(_rng, GameConfig.shop_vendor_clips, &"look_around"))


func _is_over(_walker: Passerby) -> bool:
	return _ending


# --- Erzählen ---

func _try_talk() -> void:
	var host: Passerby = _guests[0].walker if not _guests.is_empty() else null
	if host == null or host.get_action_type() != "wait" or Conversation.current != null or MenuStack.has_open() \
			or not _everyone_here():
		return
	if not StoryPlaces.can_meet(host, _player, GameConfig.story_talk_distance):
		return
	_talk = Conversation.begin(host, _player, StoryPlaces.talk_steps(_life.library.room, _chapter.lines))
	if _talk:
		_talk.ended.connect(_on_talk_ended)


func _on_talk_ended(_speaker: Node) -> void:
	_talk = null
	_told = true
	var host: Passerby = _guests[0].walker
	if host:
		host.story_lines = _lines.get(_guests[0].who, [])
	Story.set_visiting(false)
	Story.complete(String(_chapter.id))


# --- Nach Hause ---

func _on_woke_up() -> void:
	_go_home()


## Alle gehen, sobald sie gerade niemand sieht (Schritt „leave“).
func _go_home() -> void:
	if _ending:
		return
	_ending = true
	Story.set_visiting(false)


func _on_guest_gone(walker: Passerby) -> void:
	walker.story_lines = []
	walker.set_prop(&"")
	for guest in _guests:
		if guest.walker == walker:
			guest.walker = null


func _clean_up() -> void:
	for guest in _guests:
		if guest.walker != null or not _life.homes.return_vendor((guest.look as CharacterLook).display_name):
			return
	if _remove_lights():
		queue_free()


## Sätze der Gäste: {figur: [{"text"}]}.
static func load_lines() -> Dictionary:
	var lines := {}
	var current := ""
	for raw in FileAccess.get_file_as_string(LINES_PATH).split("\n"):
		var line := raw.strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue
		if line.begins_with("=="):
			current = line.trim_prefix("==").strip_edges()
			lines[current] = []
		elif not current.is_empty():
			(lines[current] as Array).append({"text": line})
	return lines
