extends Node
## Prüfwerkzeug: der Story-Anfang (StoryIntro) von selbst durchgespielt. Die Spielfigur läuft der Maklerin mit etwas Abstand auf
## ihrer Spur hinterher, die Gespräche klicken sich weiter; am Ende muss sie draußen unterwegs und die Einführung zu Ende sein.
##   godot --headless --path . res://scenes/tools/intro_probe.tscn [-- --log]   (--log: wo sind die beiden gerade?)
## Mit Bildern von jedem Satz (screenshots/intro_probe/<station>_<n>.png, langsam): xvfb-run -a -s "-screen 0 1280x720x24" godot
##   --path . --resolution 1280x720 --audio-driver Dummy res://scenes/tools/intro_probe.tscn -- --shots [--only=eingang]
## --from=eingang: gleich bei dieser Station anfangen (spart beim Bildermachen den langen Weg)

const OUT := "res://screenshots/intro_probe/"
const MAX_WAIT := 400.0
const BEHIND := 1.9

var _options := {}
var _main: Node
var _player: Player
var _life: StreetLife
var _intro: StoryIntro
var _trail: Array[Vector3] = []
var _time := 0.0
var _busy := false
var _shot_line := ""
var _in_way := 0.0
var _jumped := false


func _ready() -> void:
	SaveManager.saving_enabled = false
	SaveManager.loading_enabled = false
	for arg in OS.get_cmdline_user_args():
		var parts := arg.trim_prefix("--").split("=")
		_options[parts[0]] = parts[1] if parts.size() > 1 else "1"
	Engine.time_scale = 3.0
	Engine.max_physics_steps_per_frame = 32
	Expansions.start_new_game()
	Story.start_new_game()
	Tutorial.intro_done = false
	Lending.set_open(false)
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(_main)
	_player = get_tree().get_first_node_in_group(&"player") as Player
	_life = get_tree().get_first_node_in_group(StreetLife.GROUP) as StreetLife
	_intro = _main.get_node("StoryIntro") as StoryIntro
	RenderingServer.render_loop_enabled = false  # gezeichnet wird nur für die Bilder (sonst dauert es ewig)


func _process(delta: float) -> void:
	_time += delta
	if _time > MAX_WAIT:
		print("FEHLER: nicht fertig geworden, Stationen: %s" % [_intro._done if is_instance_valid(_intro) else []])
		get_tree().quit(1)
		return
	var talk := Conversation.current
	if talk and is_instance_valid(talk):
		if talk._ending or _busy:
			return
		var station: String = StoryIntro.STATIONS[_intro._talk_index]
		var line := "%s_%d" % [station, talk._index + 1]
		if line != _shot_line:
			_shot_line = line
			if _options.has("shots") and (not _options.has("only") or _options.only == station):
				_shoot(talk, line)
				return
			print("%6.1f s  %-16s Spielfigur %s, Maklerin %s" % [_time, line, _flat(_player.global_position), _flat(_intro._agent.global_position)])
		if talk._typing:
			talk._shown = 9999.0
		elif _options.has("shots") or talk._shown > 0.0:
			talk._next()
		return
	if not is_instance_valid(_intro) or Tutorial.intro_done:
		if not _busy:
			_busy = true
			_finish()
		return
	if _options.has("from") and _intro._agent and not _jumped:
		_jump_to(StoryIntro.STATIONS.find(_options.from))
		return
	_follow(delta)
	if _options.has("log") and int(_time * 2.0) != int((_time - delta) * 2.0) and _intro._agent:
		print("   %.1f s  Maklerin %s  %s  Spielfigur %s" % [_time, _flat(_intro._agent.global_position), _intro._agent.get_action_type(), _flat(_player.global_position)])


## --from: beide stehen schon drinnen, kurz vor der gewünschten Station.
func _jump_to(index: int) -> void:
	_jumped = true
	for i in index:
		_intro._done[i] = true
	var target: Vector3 = _intro._station_point(StoryIntro.STATIONS[index])
	var start := _life.library.free_spot(target.lerp(_intro._room.global_position, 0.3))
	var steps: Array[Dictionary] = []
	steps.assign(_intro._inside_steps(index))
	_intro._agent.begin(_life.to_local2(start), steps, Vector2.DOWN, _life.library.shop_floor())
	_intro._went_inside(_intro._agent)
	_player.global_position = start + Vector3(0.6, 0.03, 0.9)
	_trail.clear()


## Auf der Spur der Maklerin hinterher; steht die Spielfigur ihr ein paar Sekunden im Weg, tritt sie hinter sie.
func _follow(delta: float) -> void:
	var agent := _intro._agent
	if agent == null:
		return
	var at := agent.global_position
	var apart := Vector3(at.x - _player.global_position.x, 0.0, at.z - _player.global_position.z)
	_in_way = _in_way + delta if apart.length() < 1.0 else 0.0
	if _in_way > 8.0:
		_player.global_position = at + apart.normalized() * 1.1 + Vector3.UP * 0.03
		_trail.clear()
		_in_way = 0.0
		print("   %.1f s  Spielfigur macht Platz" % _time)
	if _trail.is_empty() or _trail[-1].distance_to(at) > 0.1:
		_trail.append(at)
	var way := 0.0
	for i in range(_trail.size() - 1, 0, -1):
		way += _trail[i].distance_to(_trail[i - 1])
		if way > BEHIND:
			if _intro._done[0]:
				_player.global_position = _trail[i - 1] + Vector3.UP * 0.03
			return


func _shoot(talk: Conversation, line: String) -> void:
	_busy = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	Engine.time_scale = 1.0
	talk._shown = 9999.0
	await get_tree().create_timer(1.6).timeout
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + line + ".png"))
	print("Bild: %s" % line)
	RenderingServer.render_loop_enabled = false
	Engine.time_scale = 3.0
	_busy = false


func _finish() -> void:
	print("%6.1f s  Einführung zu Ende, Schlüssel noch im Bild: %s" % [_time, KeyMoment.current != null])
	var agent := get_tree().get_nodes_in_group(LibraryVisits.VISITOR_GROUP)
	print("Warten, bis sie draußen ist …")
	for i in 40:
		await get_tree().create_timer(1.0).timeout
		if not is_instance_valid(_intro):
			print("%6.1f s  Maklerin unterwegs nach Hause – alles gut (%d Gäste)" % [_time, agent.size()])
			get_tree().quit(0)
			return
	print("FEHLER: Sie kommt nicht hinaus: %s" % [_intro._agent.get_action()])
	get_tree().quit(1)


func _flat(p: Vector3) -> String:
	return "(%.2f | %.2f)" % [p.x, p.z]
