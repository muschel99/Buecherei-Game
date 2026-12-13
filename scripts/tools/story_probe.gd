extends Node
## Prüfwerkzeug: die ganze Geschichte „Das Buch der Torgasse“ durchspielen, ohne Bilder. Jeder Besuch kommt (wie mit Testtaste
## F1), geht zur Spielfigur, das Gespräch klickt sich von selbst durch (immer die erste bzw. --answer=<n>-te Antwort), danach wird
## geschaut, ob alles ankam. Am Ende stehen Seiten, Genres, Geschenke und wie lange jeder Besuch gebraucht hat.
##   godot --headless --path . res://scenes/tools/story_probe.tscn -- [--from=<kennung>] [--until=<kennung>] [--answer=1]
##       [--player=garden|shop|street] [--real] [--log]   (--real: ohne F1, die Bedingungen werden erfüllt: Bücher, Tage, Bauarbeiten)
## Mit Bildern (screenshots/story_probe/<kennung>.png, langsam): xvfb-run -a -s "-screen 0 960x540x24" godot --path . --resolution
##   960x540 --audio-driver Dummy res://scenes/tools/story_probe.tscn -- --shots --from=nebel --until=nebel

const MAX_WAIT := 400.0
const OUT := "res://screenshots/story_probe/"

var _options := {}
var _main: Node
var _player: Player
var _life: StreetLife
var _time := 0.0
var _errors := 0
var _shot_of: Conversation
var _busy := false


func _ready() -> void:
	SaveManager.saving_enabled = false
	SaveManager.loading_enabled = false
	for arg in OS.get_cmdline_user_args():
		var parts := arg.trim_prefix("--").split("=")
		_options[parts[0]] = parts[1] if parts.size() > 1 else "1"
	Engine.time_scale = float(_options.get("speed", "4"))
	Engine.max_physics_steps_per_frame = 32
	Expansions.start_new_game()
	Story.start_new_game()
	Tutorial.intro_done = true
	Tutorial.list_index = 99
	Lending.set_open(false)
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(_main)
	await _wait(3.0)
	_player = get_tree().get_first_node_in_group(&"player") as Player
	_life = get_tree().get_first_node_in_group(StreetLife.GROUP) as StreetLife
	await _run()
	get_tree().quit(1 if _errors > 0 else 0)


func _process(delta: float) -> void:
	_time += delta
	var talk := Conversation.current
	# Notizzettel am Morgen zuklappen (solange er offen ist, spricht niemand die Spielfigur an)
	if talk == null and MenuStack.has_open():
		MenuStack.close_top()
	if talk == null or not is_instance_valid(talk) or talk._ending or _busy:
		return
	if _options.has("shots") and talk != _shot_of:
		_shot_of = talk
		_shoot(talk)
		return
	if talk._waiting_answer:
		var answers: Array = (talk._steps[talk._index] as Dictionary).answers
		talk._choose(answers[mini(int(_options.get("answer", "1")) - 1, answers.size() - 1)])
	elif talk._typing:
		talk._shown = 9999.0
	else:
		talk._next()


## Bild vom Gespräch (die Kamera hat sich dann schon zur Figur gedreht), beim Lichterfest noch eins von oben.
func _shoot(talk: Conversation) -> void:
	_busy = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	Engine.time_scale = 1.0
	for i in 14:
		await get_tree().process_frame
	talk._shown = 9999.0
	for i in 6:
		await get_tree().process_frame
	var id := String(Story.next_chapter().get("id", "ende"))
	await _save(id)
	if id == "lichterfest":
		talk.layer = -10
		var camera := Camera3D.new()
		add_child(camera)
		var festival := _main.get_node("StoryVisits/StoryFestival") as StoryFestival
		var center := _life.to_global(Vector3(festival._center.x, 0.5, festival._center.y))
		for view: Array in [["oben", Vector3(4.6, 3.0, 3.4)], ["nah", Vector3(-3.4, 1.5, 3.4)]]:
			camera.global_position = center + (view[1] as Vector3)
			camera.look_at(center)
			camera.current = true
			for i in 5:
				await get_tree().process_frame
			await _save("lichterfest_" + String(view[0]))
		camera.queue_free()
	Engine.time_scale = float(_options.get("speed", "4"))
	_busy = false


func _save(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + file + ".png"))
	print("Bild: ", file)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _run() -> void:
	var skipping := _options.has("from")
	for chapter in Story.chapters():
		if skipping and chapter.id == _options.from:
			skipping = false
		if skipping:
			Story.complete(chapter.id)
			for id: String in chapter.offers:
				Expansions.finish(id)
			continue
		await _visit(chapter)
		if chapter.id == _options.get("until", ""):
			break
	print("Seiten: %d von %d – %s" % [Story.pages.size(), Story.page_count(), ", ".join(Story.pages)])
	print("Genres frei: %d von %d" % [BookStock.get_unlocked_genres().size(), Catalog.get_all_genres().size()])
	var locked: Array[String] = []
	for options: Dictionary in Catalog._facade.values():
		for option: FacadeOption in options.values():
			if not FacadeDesign.is_unlocked(option):
				locked.append(option.category + "/" + option.id)
	print("Fassade noch gesperrt: %s" % [", ".join(locked)])
	print("Geschichte zu Ende: %s, Fehler: %d" % [Story.is_finished(), _errors])


func _visit(chapter: Dictionary) -> void:
	var start := _time
	if _options.has("real"):
		_fulfil(chapter)
	else:
		Story.force_visit()
	if chapter.place == "garten":
		_go_to_garden()
	while not Story.done.has(chapter.id) and _time - start < MAX_WAIT:
		await _wait(0.5)
		if _options.has("log") and int(_time) % 10 == 0:
			_status()
			await _wait(1.0)
	if Story.done.has(chapter.id):
		print("%-18s %5.1f s   %s" % [chapter.id, _time - start, "Zettel danach: %s" % str(Story.note_list())])
	else:
		_errors += 1
		var visits := _main.get_node("StoryVisits") as StoryVisits
		print("%-18s KAM NICHT AN: fällig %s, Figur %s, fehlt %s" % [chapter.id, Story.is_due(),
			visits._agent.get_action() if visits._agent else null, Story.missing(chapter)])
		print("Abbruch: Die nächsten Besuche bauen auf diesem auf.")
		get_tree().quit(1)
		await _wait(10.0)


## --log: wo ist die Figur gerade?
func _status() -> void:
	var visits := _main.get_node("StoryVisits") as StoryVisits
	var agent := visits._agent
	print("   %5.1f s: %s, Spielfigur %s" % [_time, "%s %s bei %s, redet %s" % [agent.custom_name, agent.get_action_type(),
		agent.pos, agent.talking] if agent else "niemand unterwegs", _life.player_pos()])


## Bedingungen wie im Spiel erfüllen.
func _fulfil(chapter: Dictionary) -> void:
	for entry in Story.missing(chapter):
		var id := String(entry.id)
		if id.begins_with("order_"):
			Wallet.earn(1000, "Probe")
			if not Expansions.order(id.trim_prefix("order_")):
				_errors += 1
				print("Auftrag ging nicht: %s" % Expansions.order_problem(id.trim_prefix("order_")))
	if not String(chapter.event).is_empty():
		Story.report(chapter.event)
	Story.count("borrowed", int(chapter.lend))
	# schlafen, bis Tag und Uhrzeit passen (höchstens drei Nächte)
	for i in 4:
		GameClock.sleep_until(int(chapter.from_hour) + 1)
		if Story.missing(chapter).is_empty():
			break
	for entry in Story.missing(chapter):
		print("   fehlt noch: %s" % entry.text)


func _go_to_garden() -> void:
	if _options.get("player", "") == "shop":
		return
	_player.global_position = _life.to_global(Vector3(GameConfig.backyard_open_lawn.get_center().x, 0.05, GameConfig.backyard_open_lawn.get_center().y))
	await _wait(1.0)
	while is_inside_tree() and Story.visiting == false and not Story.is_finished():
		await _wait(0.5)
	var festival := _main.get_node("StoryVisits").get_node_or_null("StoryFestival") as StoryFestival
	if festival:
		var c := festival._center
		_player.global_position = _life.to_global(Vector3(c.x, 0.05, c.y)) + Vector3(0.0, 0.0, 1.2)
		print("   Lichterfest bei %s, Spielfigur daneben" % c)
		while is_instance_valid(festival) and not festival._told and Conversation.current == null:
			await _wait(0.5)
		if is_instance_valid(festival):
			print("   Beim Erzählen da: %d von %d Gästen, %d Windlichter" % [festival._guests.filter(
				func(guest: Dictionary) -> bool: return guest.walker != null).size(), festival._guests.size(), festival._lights.size()])
