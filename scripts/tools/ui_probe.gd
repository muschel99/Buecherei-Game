extends Node
## Prüfbilder einzelner Oberflächen ohne die ganze Welt (seit Testrunde 7b): viel schneller als screenshot_tour.
## Start: xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --resolution 1600x900 --audio-driver Dummy
##   res://scenes/tools/ui_probe.tscn -- pause:<Doppelseite> [pause:<…> …] | open:<sek>,… | app:<id> | note
##   (app:<id> = Theken-Tablet mit dieser App, note = Notizzettel am Morgen; seit dem Nachtest von Etappe 8)
##   | todo[:<n>]  (To-do-Zettel am Rand – n = welcher Zettel, ab 0: todo.png, dann eine Aufgabe abgehakt: todo_tick.png)
##   | book[:<n>[:<seiten>]]  (Buch der Torgasse, Seite n (0 = Titel), so viele Seiten schon gesammelt) | sheet:<kennung>  (Einzelblatt)
##   | key  (der große Schlüssel im Story-Anfang: key.png)
##   | story:<n>  (Merkzettel vor dem n-ten Besuch der Geschichte, ab 0) – bei app:plans stehen die Erweiterungen gemischt
## Bilder: screenshots/ui_probe/<name>.png

const OUT := "res://screenshots/ui_probe/"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var back := ColorRect.new()
	back.color = Color(0.42, 0.36, 0.3)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("pause:"):
			var menu := (load("res://scenes/ui/pause_menu.tscn") as PackedScene).instantiate()
			add_child(menu)
			for i in 3:
				await get_tree().process_frame
			menu.call("open_instant", arg.trim_prefix("pause:"))
			for i in 6:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var name_ := arg.replace(":", "_").replace(" ", "_").replace("&", "und")
			get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + name_ + ".png"))
			print("Bild: ", name_)
			menu.queue_free()
			await get_tree().process_frame
		elif arg == "todo" or arg.begins_with("todo:"):
			SaveManager.saving_enabled = false
			var layer := CanvasLayer.new()
			add_child(layer)
			Tutorial.start_new_game()
			Tutorial.finish_intro()
			var list := int(arg.get_slice(":", 1)) if arg.contains(":") else 0
			Tutorial.list_index = list
			var tasks: Array = Tutorial.current_list().get("tasks", [])
			if not tasks.is_empty():
				Tutorial.report(String(tasks[0].id))
			layer.add_child(TodoNote.new())
			for shot in ["todo", "todo_tick"]:
				if shot == "todo_tick" and tasks.size() > 1:
					Tutorial.report(String(tasks[1].id))
				var started := Time.get_ticks_msec()
				while Time.get_ticks_msec() - started < 1600:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + shot + ".png"))
				print("Bild: ", shot)
			layer.queue_free()
		elif arg.begins_with("book") or arg.begins_with("sheet:"):
			SaveManager.saving_enabled = false
			Story.start_new_game()
			var parts := arg.split(":")
			var have := int(parts[2]) if parts.size() > 2 else 4
			for page in Story.all_pages().slice(0, have):
				Story.pages.append(page.id)
			var player := Node3D.new()
			add_child(player)
			StoryBookView.open(player, parts[1] if parts[0] == "sheet" else "")
			if parts[0] == "book" and parts.size() > 1:
				StoryBookView.current._page = int(parts[1])
				StoryBookView.current._show_page()
			await _save_after(0.8, arg.replace(":", "_"))
			StoryBookView.current.close_from_escape()
			await get_tree().create_timer(0.4).timeout
			player.queue_free()
		elif arg == "key":
			KeyMoment.show_key(self)
			var since := Time.get_ticks_msec()
			for i in 12:
				await get_tree().process_frame
			while Time.get_ticks_msec() - since < 4500:
				await get_tree().process_frame
			for i in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "key.png"))
			print("Bild: key")
			KeyMoment.dismiss()
		elif arg.begins_with("story:"):
			SaveManager.saving_enabled = false
			Expansions.start_new_game()
			Story.start_new_game()
			Tutorial.intro_done = true
			Tutorial.list_index = 99
			for chapter in Story.chapters().slice(0, int(arg.get_slice(":", 1))):
				for id: String in chapter.offers:
					Expansions.offer(id)
				Story.done[chapter.id] = true
			var layer := CanvasLayer.new()
			add_child(layer)
			layer.add_child(TodoNote.new())
			await _save_after(1.6, arg.replace(":", "_"))
			layer.queue_free()
		elif arg.begins_with("app:") or arg == "note":
			var node: Node
			if arg == "note":
				node = MorningNote.new()
				add_child(node)
				await get_tree().process_frame
				node.call("show_note", {"day": 1, "visitors": 7, "loans": 5, "books": 9, "cards": 2, "income": 42})
			else:
				# das Tablet hält beim Öffnen die Spielfigur an – hier eine echte, aber unsichtbare
				var player := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Node3D
				player.name = "ProbePlayer"
				player.process_mode = Node.PROCESS_MODE_DISABLED
				add_child(player)
				if arg == "app:loans" and Lending.readers.is_empty():
					# Beispiel-Ausweise (nur im Prüfwerkzeug)
					Lending.readers = {"stamm_1": {"name": "Greta Sommer", "stamps": 7, "visits": 12, "full": 1, "friendship": 7},
						"karte_1": {"name": "Hattie Bramwell", "stamps": 3, "visits": 3, "full": 0, "friendship": 0},
						"karte_2": {"name": "Milo Fenwick", "stamps": 9, "visits": 19, "full": 1, "friendship": 0}}
				if arg == "app:plans":
					SaveManager.saving_enabled = false
					Expansions.start_new_game()
					Expansions.finish("terrace")
					Expansions._states["garden"] = Expansions.State.BUILDING
					Expansions.offer("conservatory")
				node = (load("res://scenes/ui/counter_tablet.tscn") as PackedScene).instantiate()
				node.set("player_path", NodePath("../ProbePlayer"))
				add_child(node)
				await get_tree().process_frame
				node.call("open_tablet")
				node.call("open_app", arg.trim_prefix("app:"))
			for i in 40:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var file := arg.replace(":", "_")
			get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + file + ".png"))
			print("Bild: ", file)
			node.queue_free()
			if has_node("ProbePlayer"):
				get_node("ProbePlayer").queue_free()
			get_tree().paused = false
			await get_tree().process_frame
		elif arg.begins_with("open:"):
			# Aufklapp-Animation: Bilder zu diesen Zeitpunkten (Sekunden), z. B. open:0.2,0.5,0.8
			var menu := (load("res://scenes/ui/pause_menu.tscn") as PackedScene).instantiate()
			add_child(menu)
			for i in 3:
				await get_tree().process_frame
			menu.call("open")
			var started := Time.get_ticks_msec()
			for t_text in arg.trim_prefix("open:").split(","):
				var t := float(t_text)
				while (Time.get_ticks_msec() - started) / 1000.0 < t:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "open_%s.png" % t_text))
				print("Bild: open_", t_text)
			get_tree().paused = false
			menu.queue_free()
	get_tree().quit()


func _save_after(seconds: float, file: String) -> void:
	await get_tree().create_timer(seconds).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + file + ".png"))
	print("Bild: ", file)
