class_name StoryVisits
extends Node
## Die Besuche der Geschichte „Das Buch der Torgasse“ (Auftrag der Entwicklerin vom 11.12.2026): Ist der nächste Besuch fällig
## (Story.is_due), geht die Figur ungesehen irgendwo auf der Straße los (StoryPlaces.street_start), kommt die Straße entlang und in die Bücherei, dort zur Spielfigur
## (oder vor die Theke) und fängt an zu erzählen, sobald man nah genug ist – auch schon draußen auf dem Gehweg. Danach geht sie
## wieder. Kommt man nicht zu ihr, geht sie nach GameConfig.story_visit_wait und kommt später noch einmal.
## Ladenbesitzer (Bruno, Trude, Violetta …) stehen solange nicht hinter ihrer eigenen Theke (StreetHomes.lend_vendor).
## Was gesagt wird: data/story/chapters.txt. Das Lichterfest im Garten (ort: garten) übernimmt StoryFestival.

var _life: StreetLife
var _visits: LibraryVisits
var _player: Player
var _agent: Passerby
var _chapter: Dictionary = {}
var _who := ""
var _delay := 0.0
var _check := 0.0
var _waited := 0.0
var _since_move := 0.0
var _outside := true
var _told := false
var _giving_up := false
var _announced := false
var _talk: Conversation
var _festival: StoryFestival
## Ladenbesitzer, die noch zurück hinter ihre Theke müssen
var _vendors_out: Array[String] = []
## Wer schon fertig erzählt hat und gerade nach Hause geht (Name → Figur)
var _leaving: Dictionary = {}


func _ready() -> void:
	_delay = GameConfig.story_visit_delay


func _exit_tree() -> void:
	Story.set_visiting(false)


func _physics_process(delta: float) -> void:
	if _life == null or _player == null or _visits == null:
		_find_places()
		return
	_check -= delta
	if _check <= 0.0:
		_check = 1.0
		_vendors_out = _vendors_out.filter(func(who: String) -> bool:
			return who == _who or _leaving.has(who) or not _life.homes.return_vendor(who))
	if _agent:
		_follow_visit(delta)
	elif _festival == null and _main_menu_closed() and Story.is_due():
		_delay -= delta * (10.0 if Story.force_next else 1.0)
		if _delay <= 0.0:
			_delay = 1.0  # klappt es nicht (Straßenende im Blick), gleich noch einmal
			_start(Story.next_chapter())


func _find_places() -> void:
	_life = get_tree().get_first_node_in_group(StreetLife.GROUP) as StreetLife
	_player = get_tree().get_first_node_in_group(&"player") as Player
	_visits = _life.library if _life and _life.library and _life.library.is_ready() else null


func _main_menu_closed() -> bool:
	return get_parent().get_node_or_null("TitleScreen") == null


# --- Losgehen ---

func _start(chapter: Dictionary) -> void:
	if chapter.place == "garten":
		_festival = StoryFestival.new()
		_festival.name = "StoryFestival"
		_festival.setup(_life, _player, chapter)
		_festival.tree_exited.connect(func() -> void: _festival = null)
		add_child(_festival)
		return
	var look := Story.look_of(String(chapter.who))
	if look == null:
		push_warning("Story: Figur „%s“ fehlt (data/characters)." % chapter.who)
		Story.complete(String(chapter.id))
		return
	var foot: Vector2 = _visits.entrance_points().foot
	var start := StoryPlaces.street_start(_life, foot)
	if start.is_empty() or _leaving.has(look.display_name) or not _life.homes.lend_vendor(look.display_name):
		return
	if not _vendors_out.has(look.display_name):
		_vendors_out.append(look.display_name)
	_chapter = chapter
	_who = look.display_name
	_told = false
	_giving_up = false
	_announced = false
	_outside = true
	_waited = 0.0
	_talk = null
	var lane: StreetRoute = _life.sidewalks[1]
	var actions: Array = [{"type": "walk", "route": lane, "to": lane.project(foot).x}, _call(_enter)]
	_agent = _life.launch_scripted(start.pos, start.face, actions, 0.0, hash(look.display_name), 1 if look.is_female() else 0,
		look.display_name)
	if _agent == null:
		return  # gerade keine Figur frei
	_agent.apply_look(look)
	_agent.finished.connect(_on_agent_gone, CONNECT_ONE_SHOT)
	Story.set_visiting(true)


func _call(callable: Callable) -> Dictionary:
	return {"type": "call", "callable": callable}


# --- Unterwegs und drinnen (Schritte der Figur) ---

func _enter(walker: Passerby) -> Array:
	_outside = false
	var steps := _visits.enter_actions(walker.pos)
	steps.append(_call(_went_inside))
	steps.append(_call(_approach))
	return steps


func _went_inside(walker: Passerby) -> Array:
	walker.add_to_group(Door.KEEPOUT_GROUP)
	walker.in_library = true
	walker.floor_offset = _visits._visitor_floor_offset  # im Glasanbau liegt der Boden tiefer
	return []


## Zur Spielfigur (wenn man zu ihr gehen kann), sonst vor die Theke; dort warten und hinschauen.
func _approach(walker: Passerby) -> Array:
	if _told or _giving_up:
		return _leave_steps()
	var steps := _visits.go_to_actions(_meeting_point(walker))
	steps.append({"type": "wait", "anim": &"idle", "until": _stop_waiting, "every": _wait_here})
	steps.append(_call(_approach))
	return steps


func _wait_here(walker: Passerby, delta: float) -> void:
	_since_move += delta
	if not _announced:
		_announced = true
		_since_move = 0.0
		if not StoryPlaces.can_meet(walker, _player, 7.0):
			Notice.post(self, "%s ist da" % _who)
	var d := _life.player_pos() - walker.pos
	if d.length() > 0.05 and d.length() < 8.0:
		walker.get_action()["face"] = d.normalized()


func _stop_waiting(walker: Passerby) -> bool:
	if _told or _giving_up:
		return true
	if _since_move < 2.5 or walker.talking:
		return false
	# Spielfigur ist im Laden, aber weiter weg: noch einmal zu ihr gehen
	if _player_spot(walker) != Vector3.INF and walker.pos.distance_to(_life.player_pos()) > GameConfig.story_visit_follow:
		_since_move = 0.0
		return true
	return false


func _meeting_point(walker: Passerby) -> Vector3:
	var near := _player_spot(walker)
	if near != Vector3.INF:
		return near
	var counter := StoryPlaces.counter_of(get_tree())
	if counter:
		return counter.global_position + counter.global_basis.z * 1.5 + counter.global_basis.x * 0.9
	var inside: Vector2 = _visits.entrance_points().inside
	return _life.to_global(Vector3(inside.x, _visits.shop_floor(), inside.y))


## Freier Platz ein Stück vor der Spielfigur, wenn sie dort ist, wo Gäste hingehen können (sonst Vector3.INF).
func _player_spot(walker: Passerby) -> Vector3:
	var here := _life.player_pos()
	var d := walker.pos - here
	var dir := d.normalized() if d.length() > 0.1 else Vector2.RIGHT
	var wanted := here + dir * 1.5
	var free := _visits.free_spot(_life.to_global(Vector3(wanted.x, _visits.shop_floor(), wanted.y)))
	return free if _life.to_local2(free).distance_to(here) < 2.1 and _life.to_local2(free).distance_to(wanted) < 1.2 else Vector3.INF


func _leave_steps() -> Array:
	var steps := _visits.exit_house_actions()
	steps.append(_call(_went_outside))
	steps.append(_call(_walk_away))
	return steps


func _went_outside(walker: Passerby) -> Array:
	walker.remove_from_group(Door.KEEPOUT_GROUP)
	walker.in_library = false
	walker.floor_offset = Callable()
	_outside = true
	return []


## Wieder draußen: ab hier geht sie allein nach Hause, der nächste Besuch darf kommen.
func _walk_away(walker: Passerby) -> Array:
	_let_go(walker)
	return _life.exit_actions(walker.pos)


func _let_go(walker: Passerby) -> void:
	if walker != _agent:
		return
	_leaving[_who] = walker
	_agent = null
	_who = ""
	_delay = GameConfig.story_visit_delay if _told else GameConfig.story_visit_retry
	Story.set_visiting(false)


# --- Reden ---

func _follow_visit(delta: float) -> void:
	if _told or _giving_up or _talk != null:
		return
	_waited += delta
	if _waited > GameConfig.story_visit_wait and _agent.get_action_type() == "wait":
		_giving_up = true
		Story.set_visiting(false)
		return
	if Conversation.current != null or MenuStack.has_open():
		return
	var action := _agent.get_action()
	if not String(action.get("type", "")) in ["walk", "wait"] or action.has("floor_from"):
		return  # an der Tür oder auf der Treppe nicht
	if not StoryPlaces.can_meet(_agent, _player, GameConfig.story_talk_distance * (0.8 if _outside else 1.0)):
		return
	_talk = Conversation.begin(_agent, _player, StoryPlaces.talk_steps(_visits.room, _chapter.lines))
	if _talk:
		_talk.line_started.connect(_on_line)
		_talk.ended.connect(_on_talk_ended)


func _on_line(_index: int, step: Dictionary) -> void:
	if _agent:
		StoryPlaces.gesture(_agent, _life, _player, step)


func _on_talk_ended(_speaker: Node) -> void:
	_talk = null
	_told = true
	Story.set_visiting(false)
	Story.complete(String(_chapter.id))
	if _agent == null:
		return
	var rest: Array[Dictionary] = []
	rest.assign([_call(_walk_away)] if _outside else _leave_steps())
	_agent.replace_actions(rest)


## Die Figur ist am Straßenende verschwunden.
func _on_agent_gone(walker: Passerby) -> void:
	walker.remove_from_group(Door.KEEPOUT_GROUP)
	walker.floor_offset = Callable()
	_let_go(walker)
	for who: String in _leaving.keys():
		if _leaving[who] == walker:
			_leaving.erase(who)
