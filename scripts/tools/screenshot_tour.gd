extends Node
## Testbilder aus festen Blickwinkeln (seit Etappe 4f) – für die Selbstkontrolle von Claude.
## Lädt die Hauptszene, stellt eine eigene Kamera nacheinander an die Blickpunkte aus
## ScreenshotViews und speichert je ein Bild. Danach beendet sich das Spiel von selbst.
##
## Starten (am einfachsten über tools/screenshots.sh, das auch den unsichtbaren Bildschirm
## startet):
##   godot --path . res://scenes/tools/screenshot_tour.tscn -- --set=street_end
## Angaben nach "--":
##   --set=<name>       Gruppe von Blickpunkten aus ScreenshotViews (Standard: overview)
##   --only=<a,b>       nur diese Blickpunkte der Gruppe
##   --cam=x,y,z:tx,ty,tz  zusätzlicher freier Blickpunkt (Kamera : Zielpunkt), Name "cam"
##   --cams=a@x,y,z:tx,ty,tz;b@…  mehrere freie Blickpunkte mit Namen (seit Etappe 6f)
##   --facades=v1=k:v,k:v|v2=k:v  mehrere Fassaden nacheinander, je Variante alle Blickpunkte (Name im Dateinamen)
##   --out=<ordner>     Ordner für die Bilder (Standard: screenshots/ im Projekt)
##   --tag=<wort>       Zusatz im Dateinamen, z. B. "vorher" -> street_end-bound_road-vorher.png
##   --fov=<grad>       Bildwinkel (Standard: wie die Spielfigur)
##   --hud              Oberfläche (HUD) mit aufnehmen
##   --scene=res://…    andere Szene statt der Hauptszene laden (z. B. ein einzelnes Haus)
##   --list             nur die Gruppen und Blickpunkte auflisten
##   --simulate=<sek>   Straßenleben vor den Bildern so viele Sekunden vorspulen (seit Etappe 5a)
##   --visitors=<n>     Bücherei-Besucher (Regale/Sessel werden aufgestellt), --at_counter = anhalten, sobald jemand an der
##                      Theke wartet (seit Testrunde 7b)
##   --seed=<zahl>      Zufall des Straßenlebens festlegen (gleiche Bilder bei jedem Lauf)
##   --deliver=<n>      eine Testlieferung mit n Kartons bestellen (sofort fällig, Lieferwagen)
##   --focus=<abstand>  statt der Blickpunkte: Nahaufnahme des Passanten, der dem Ziel des ersten
##                      Blickpunkts am nächsten ist (aus so vielen Metern, schräg von vorn)
##   --focus_vehicle    dasselbe für das nächste Fahrzeug (Fahrrad, Auto, Lieferwagen)
##   --focus_cat, --focus_bird  dasselbe für die nächste Katze bzw. den nächsten sitzenden Vogel (seit Etappe 6g);
##                      --cats = Katzen kommen gleich und oft (--enter=<0..1>), --door_open = Ladentür offen
##                      (--garden_door_open = Gartentür des Glasanbaus offen, --gate_closed = Gartentor in der Gasse zu),
##                      --bird_area=ground|birdhouse|lamp|perch = Vögel nur dorthin, --no_animals = ohne Tiere
##   --focus_cross      dasselbe für einen Passanten, der gerade über die Straße geht
##   --focus_fish       dasselbe für den nächsten Fisch im Bach (bleibt für die Bilder stehen)
##   --focus_dragonfly  dasselbe für die nächste fliegende Libelle (bleibt stehen; seit der Design-Runde, mit --season=summer
##                      und --weather=sunny, --simulate=<s>, damit schon welche fliegen)
##   --season=<name>    Jahreszeit fest einstellen: summer oder autumn (seit der Design-Runde; Standard: wie eingestellt)
##   --stats            je Bild die Zeichenaufrufe und Objekte ausgeben (Leistung)
##   --quality=<0|1|2>  Grafikstufe Niedrig/Mittel/Hoch (am Ende wird die alte Stufe zurückgestellt)
##   --no_street_life   ohne Straßenleben (zum Vergleich)
##   --time=<stunde>    Uhrzeit (z. B. 7.5 = 7:30; Standard 16.5), die Uhr steht dann still
##   --weather=<wetter> Wetter fest einstellen: sunny, cloudy, rainy, rainbow, fog, snowy (Schneefall; wie die Testtaste F12;
##                      Standard: wie gewürfelt)
##   --flock=geese|small  einen Vogelschwarm genau über den ersten Blickpunkt schicken (SkyFlocks, seit der Design-Runde)
##   --chalk=a,b@x,z    diese Kreidebilder auf die freien Plätze nahe (x, z) legen (ChalkDrawings, seit der Design-Runde)
##   --ui=pause[:Seite] Pausenmenü (Buch) mit dieser Seite, z. B. --ui=pause:Grafik
##   --ui=build|shop    Gestaltungsmodus bzw. Theken-Tablet mit „Nest & Nook“ öffnen (seit Etappe 6,
##                      zeigt die Oberfläche mit; --tab=<nr> wählt die Kategorie, Standard 0);
##   --ui=app:<id>      Theken-Tablet mit einer anderen App öffnen, z. B. app:facade; --page=<id> wählt
##                      in der App „Fassade“ einen Reiter (ground, upper, awning, plants, letterbox,
##                      counter), --draft=k:v,k:v legt dort einen Entwurf an (wie --facade, dazu
##                      counter:…, slot:…)
##   --facade=k:v,k:v   Fassade vorher so bauen (FacadeDesign, z. B. ground:stone_grey,window:bay)
##   --ui=launch:<id>   App mit der Öffnen-Animation starten; --seconds=<s> = Bild nach so vielen
##                      Sekunden (z. B. 0.15 = Kachel wächst, 0.8 = Begrüßung)
##   --ui_frames=<n>    so viele Bilder nach dem Öffnen warten (Standard 90; mehr, damit alle Vorschaubilder fotografiert sind)
##   --ui=build_filter  Gestaltungsmodus mit offenem Filter; --ui=build_hold: erstes Möbel der
##                      Kategorie in der Hand (Blaupause). Im Gestaltungsmodus folgt die Kamera der
##                      Spielfigur dem Blickpunkt (Hervorheben und Blaupause zielen mit ihr)
##   --notice=<text>    eine Meldung (Notice, Papierzettel) zeigen und stehen lassen (mit --hud, seit der Design-Runde)
##   --give             zum Testen von jedem Möbelstück 1–3 Stück (in allen Farben) ins Inventar
##   --spots            Plätze der Tiere aus data/animals/spots.json als kleine Kugeln zeigen (seit Etappe 6g:
##                      rot = Dach, gelb = Gesims, blau = unten, grün = Katze, weiß = Vogelhäuschen; seit 6h
##                      türkis = dünne Kante, pink = Rand von Kasten/Topf, dunkelgrün = Efeu)
##   --garden           ein paar Draußen-Sachen in den großen Garten stellen (GardenStaging, seit Zettel 04 der Oase)
##   --indoor           ohne Straße draußen (Häuser, Pflanzen, Passanten) – schnell, für Bilder vom Laden
## Die Spielfigur bleibt stehen, wo sie ist; gespeichert wird nichts.

const MAIN_SCENE := "res://scenes/main.tscn"
## So viele Bilder warten, bis alles aufgebaut ist (Atlas, Häuser, Schatten).
const WARMUP_FRAMES := 40
## So viele Bilder je Blickpunkt warten (Schatten und Kantenglättung beruhigen sich).
const SETTLE_FRAMES := 12

var _args := {}
var _focus_wait := false
var _camera: Camera3D
var _old_quality: Variant = null


func _ready() -> void:
	_args = _parse_args()
	SaveManager.saving_enabled = false
	if _args.has("no_animals"):
		GameConfig.animals_enabled = false
	if _args.has("no_homes"):
		# Vergleich (Leistung): ohne Anwohner und Gäste, Verkäufer bleiben
		GameConfig.resident_count = 0
		GameConfig.pub_guest_count = 0
	if _args.has("no_street_life"):
		GameConfig.street_life_enabled = false
	if _args.has("quality"):
		_old_quality = Settings.get_value("graphics/quality")
		Settings.set_value("graphics/quality", int(_args.quality))
	if _args.has("paint"):
		# Bildstil für diese Bilder (0 = Weich, 1 = Klar, 2 = Aquarell; ImageStyle); bleibt danach so eingestellt
		Settings.set_value(ImageStyle.SETTING, int(_args.paint))
	if _args.has("list"):
		for set_name in ScreenshotViews.all_sets():
			print("%s: %s" % [set_name, ", ".join(ScreenshotViews.get_set(set_name).keys())])
		get_tree().quit()
		return
	# --locked: Erweiterungen gesperrt wie in einem neuen Spiel, --works: dazu überall die Handwerker
	if _args.has("locked") or _args.has("works"):
		Expansions.start_new_game()
		if _args.has("works"):
			for data in Expansions.all():
				Expansions._states[data.id] = Expansions.State.BUILDING
	var main: Node = (load(String(_args.get("scene", MAIN_SCENE))) as PackedScene).instantiate()
	if _args.has("indoor"):
		_strip_outside(main)
	add_child(main)
	_freeze_player(main)
	# Uhrzeit (seit Etappe 7): fest für wiederholbare Bilder, Standard 16:30 (Licht wie in Etappe 6j); --time=7.5 = 7:30
	GameClock.load_save_data({"day": 1, "minute": float(_args.get("time", 16.5)) * 60.0})
	GameClock.running = false
	if _args.has("weather"):
		Weather.test_override = String(_args.weather)
		Weather.settle()
	if _args.has("season"):
		Season.call("_set_season", String(_args.season), true)
	# Zufall des Straßenlebens festlegen, bevor es die ersten Passanten verteilt
	var life := main.get_node_or_null("Outside/StreetLife") as StreetLife
	if life and _args.has("seed"):
		life.seed_random(int(_args.seed))
	if _args.has("spots"):
		_show_spots(main)
	_camera = Camera3D.new()
	_camera.name = "TourCamera"
	_camera.fov = float(_args.get("fov", Player.fitted_fov(get_viewport().get_visible_rect().size)))
	_camera.near = 0.03
	_camera.far = 400.0
	main.add_child(_camera)
	_camera.make_current()
	if not _args.has("hud") and not _args.has("ui"):
		_hide_interface(get_tree().root)
	_run.call_deferred()


## Plätze der Tiere als kleine farbige Kugeln (Prüfung der ausgemessenen Plätze).
func _show_spots(main: Node) -> void:
	var outside := main.get_node_or_null("Outside") as Node3D
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/animals/spots.json"))
	if outside == null or not data is Dictionary:
		return
	var colors := {"roof": Color(0.9, 0.2, 0.2), "ledge": Color(0.95, 0.85, 0.2), "low": Color(0.2, 0.4, 0.95),
		"rim": Color(0.95, 0.3, 0.9), "ivy": Color(0.1, 0.45, 0.15)}
	var sphere := SphereMesh.new()
	sphere.radius = 0.035
	sphere.height = 0.07
	var entries: Array = data.perches.duplicate()
	if not (data.birdhouse as Dictionary).is_empty():
		entries.append({"pos": data.birdhouse.pos, "kind": "birdhouse"})
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = sphere
	mm.instance_count = entries.size()
	for i in entries.size():
		var e: Dictionary = entries[i]
		var size := 4.0 if e.kind == "birdhouse" else 1.0
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size),
			Vector3(e.pos[0], e.pos[1] + 0.035, e.pos[2])))
		var color: Color = Color.WHITE if e.kind == "birdhouse" else (Color(0.2, 0.9, 0.3) if e.get("cat", false) else colors.get(e.kind, Color.GRAY))
		if e.get("edge", "") != "" and e.kind != "rim":
			color = Color(0.2, 0.9, 0.95)   # dünne Kante (Geländer, Fensterladen, Stange)
		mm.set_instance_color(i, color)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = mm
	instance.material_override = material
	outside.add_child.call_deferred(instance)


func _run() -> void:
	await _wait_frames(WARMUP_FRAMES)
	await _prepare_street_life()
	if _args.has("give"):
		_give_everything()
	if _args.has("chalk"):
		var chalk := get_tree().root.find_child("ChalkDrawings", true, false) as ChalkDrawings
		var chalk_parts := String(_args.chalk).split("@")
		if chalk and chalk_parts.size() == 2:
			var near := chalk_parts[1].split(",")
			chalk.show_for_test(chalk_parts[0].split(",", false), Vector2(float(near[0]), float(near[1])))
	if _args.has("facade"):
		var wish := FacadeDesign.config.duplicate()
		for pair in String(_args.facade).split(",", false):
			var kv := pair.split(":")
			if kv.size() == 2:
				wish[kv[0]] = kv[1]
		FacadeDesign.apply(wish)
		await _wait_frames(10)
	if _args.has("ui"):
		await _open_ui(String(_args.ui), int(_args.get("tab", 0)))
	if _args.has("notice"):
		GameConfig.notice_time = 3600.0  # bleibt für die Bilder stehen
		Notice.post(self, String(_args.notice))
		await _wait_frames(8)
	var out_dir := String(_args.get("out", ProjectSettings.globalize_path("res://screenshots")))
	DirAccess.make_dir_recursive_absolute(out_dir)
	# Godot soll die Bilder im Projekt nicht importieren
	if not FileAccess.file_exists(out_dir.path_join(".gdignore")):
		FileAccess.open(out_dir.path_join(".gdignore"), FileAccess.WRITE)
	var views := _collect_views()
	if _args.has("focus"):
		views = _focus_views(views)
	if _args.has("shop_view"):
		views = _shop_views(String(_args.shop_view))
	if _args.has("facades"):
		# mehrere Fassaden nacheinander (seit Etappe 6f): je Variante alle Blickpunkte, Name als Zusatz
		var base := FacadeDesign.config.duplicate()
		for variant in String(_args.facades).split("|", false):
			var variant_name := variant.get_slice("=", 0)
			var wish := base.duplicate()
			for pair in variant.get_slice("=", 1).split(",", false):
				var kv := pair.split(":")
				if kv.size() == 2:
					wish[kv[0]] = kv[1]
			FacadeDesign.apply(wish)
			await _wait_frames(10)
			await _capture(views, out_dir, variant_name)
	else:
		await _capture(views, out_dir, "")
	if _old_quality != null:
		Settings.set_value("graphics/quality", _old_quality)
	get_tree().quit()


## Nimmt alle Blickpunkte auf (suffix = zusätzlicher Teil des Dateinamens, z. B. die Fassaden-Variante).
func _capture(views: Dictionary, out_dir: String, suffix: String) -> void:
	for view_name in views:
		var view: Dictionary = views[view_name]
		_camera.global_position = view.pos
		_camera.look_at(view.target, Vector3.UP)
		_camera.fov = float(view.get("fov", _camera.fov))
		_aim_player_camera()
		_refresh_indoor_figures()
		if _args.has("flock"):
			# Vogelschwarm genau über diesem Blickpunkt, bleibt für das Bild stehen
			var flocks := get_tree().root.find_child("SkyFlocks", true, false) as SkyFlocks
			if flocks:
				flocks.start_flock(String(_args.flock) == "geese", 0.5, true)
		await _wait_frames(SETTLE_FRAMES)
		if _args.has("stats"):
			print("Zeichenaufrufe %s: %d, Objekte: %d, Dreiecke: %d" % [view_name,
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		var image := get_viewport().get_texture().get_image()
		var file := "%s-%s" % [_args.get("set", "free"), view_name]
		if not suffix.is_empty():
			file += "-" + suffix
		if _args.has("tag"):
			file += "-" + String(_args.tag)
		var path := out_dir.path_join(file + ".png")
		image.save_png(path)
		print("Bild gespeichert: ", path, "  (Wetter %s: Wolken %.2f, Regen %.2f, nass %.2f, Nebel %.2f, Wind %.2f)" % [
			Weather.kind, Weather.cover, Weather.rain, Weather.wet, Weather.fog, Weather.wind])


## Nimmt die Straße draußen heraus, bevor die Szene startet (nur der Lieferort bleibt).
func _strip_outside(main: Node) -> void:
	var outside := main.get_node_or_null("Outside")
	if outside == null:
		return
	for child in outside.get_children():
		if child.name != "Deliveries":
			outside.remove_child(child)
			child.free()


## Zum Testen: von jedem Möbelstück 1–3 Stück ins Inventar (jede Farbe einmal).
func _give_everything() -> void:
	var i := 0
	for data in Catalog.get_all_furniture():
		if data.is_fixed:
			continue
		if data.has_variants():
			for variant in data.color_variants:
				Inventory.add_furniture(data.get_id(), 1, variant.id)
		else:
			Inventory.add_furniture(data.get_id(), 1 + i % 3)
		i += 1
	for surface in Catalog.get_all_surfaces():
		Inventory.add_surface(surface.get_id())


## Öffnet den Gestaltungsmodus ("build"), das Theken-Tablet mit „Nest & Nook“ ("shop") oder mit
## einer anderen App ("app:<id>") und wartet, bis die Vorschaubilder fotografiert sind.
func _open_ui(which: String, tab: int) -> void:
	if which.begins_with("build"):
		var build_mode := get_tree().root.find_child("BuildMode", true, false) as BuildMode
		build_mode.set_active(true)
		var build_ui := get_tree().root.find_child("BuildUI", true, false)
		build_ui.call("_choose_tab", tab)
		if which == "build_filter":
			build_mode.set_filter_open(true)
		elif which == "build_hold":
			build_ui.call("_step_item", 1)
	elif which.begins_with("pause"):
		# Pausenmenü als Buch (seit Etappe 7), ohne das Spiel anzuhalten; pause:<Seite>, z. B. pause:Grafik
		var menu := get_tree().root.find_child("PauseMenu", true, false)
		menu.call("open_instant", which.get_slice(":", 1) if which.contains(":") else "Start")
	elif which == "note" or which == "app:stats":
		# Notizzettel (seit Etappe 7) mit Beispielzahlen; bei app:stats stehen sie als alte Zettel in der App
		for d in [1, 2, 3]:
			Lending.history.append({"day": d, "visitors": 6 + d * 3, "borrowed": 4 + d * 2, "returned": d * 2, "cards": 3 - d,
				"income": (4 + d * 2) * 3 + (3 - d) * 15, "nothing_found": d % 2, "to_counter": 1 if d == 3 else 0})
		if which == "note":
			var note := get_tree().root.find_children("*", "MorningNote", true, false)
			var hud_note: Node = note[0] if not note.is_empty() else null
			if hud_note == null:
				for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
					if n is MorningNote:
						hud_note = n
			hud_note.call("show_note", Lending.history[2])
		else:
			var tablet := get_tree().get_first_node_in_group("counter_tablet") as CounterTablet
			tablet.open_tablet()
			tablet.open_app("stats")
	elif which == "shop":
		var tablet := get_tree().get_first_node_in_group("counter_tablet") as CounterTablet
		tablet.open_tablet()
		var app := tablet.open_app("furnishing")
		app.call("_on_category_pressed", tab)
	elif which.begins_with("app:"):
		var tablet := get_tree().get_first_node_in_group("counter_tablet") as CounterTablet
		tablet.open_tablet()
		var app := tablet.open_app(which.trim_prefix("app:"))
		if _args.has("draft"):
			for pair in String(_args.draft).split(",", false):
				FacadeDesign.set_draft_value(pair.get_slice(":", 0), pair.get_slice(":", 1))
		if _args.has("page") and app and app.has_method("show_page"):
			app.show_page(String(_args.page))
	elif which.begins_with("launch:"):
		var tablet := get_tree().get_first_node_in_group("counter_tablet") as CounterTablet
		tablet.open_tablet()
		await _wait_frames(20)
		tablet.launch_app(which.trim_prefix("launch:"))
		await get_tree().create_timer(float(_args.get("seconds", 0.15))).timeout
		# Das Bild genau jetzt (ohne die übliche Wartezeit): Animation anhalten
		var launch := tablet.get_node_or_null("Launch")
		for tween in get_tree().get_processed_tweens():
			tween.pause()
		# --grow=0.5: die Kachel genau so weit gewachsen zeigen (Zwischenschritt)
		if launch and _args.has("grow"):
			launch.grow = float(_args.grow)
			launch.greeting = 0.0
		return
	await _wait_frames(int(_args.get("ui_frames", 90)))


## Im Gestaltungsmodus zielen Hervorheben und Blaupause mit der Kamera der Spielfigur – sie
## bekommt denselben Blick wie die Tour-Kamera (die Spielfigur selbst ist angehalten).
func _aim_player_camera() -> void:
	if not _args.has("ui") or not String(_args.ui).begins_with("build"):
		return
	var player := get_tree().root.find_child("Player", true, false) as Player
	if player and player.camera:
		player.camera.global_transform = _camera.global_transform


## Blickpunkte aus der gewählten Gruppe (+ freier Blickpunkt aus --cam).
func _collect_views() -> Dictionary:
	var views := {}
	if not (_args.has("cam") or _args.has("cams")) or _args.has("set"):
		var all := ScreenshotViews.get_set(String(_args.get("set", "overview")))
		var only: PackedStringArray = String(_args.get("only", "")).split(",", false)
		for view_name in all:
			if only.is_empty() or view_name in only:
				views[view_name] = all[view_name]
	if _args.has("cam"):
		var parts := String(_args.cam).split(":")
		views["cam"] = {"pos": _vec(parts[0]), "target": _vec(parts[1])}
	if _args.has("cams"):
		# mehrere freie Blickpunkte: name@x,y,z:tx,ty,tz;name2@…
		for entry in String(_args.cams).split(";", false):
			var parts := entry.get_slice("@", 1).split(":")
			views[entry.get_slice("@", 0)] = {"pos": _vec(parts[0]), "target": _vec(parts[1])}
	return views


## Nahaufnahmen eines Passanten: von vorn, schräg und von der Seite.
func _focus_views(views: Dictionary) -> Dictionary:
	var life := get_tree().get_first_node_in_group(StreetLife.GROUP) as StreetLife
	if life == null or views.is_empty():
		return views
	var target: Vector3 = views[views.keys()[0]].target
	var best: Node3D = null
	var candidates: Array = life.get_vehicles() if _args.has("focus_vehicle") else life.get_walkers()
	if _args.has("focus_action"):
		# Nur Passanten, die gerade das tun (door, chore, buy …)
		candidates = life.get_walkers().filter(func(w: Passerby) -> bool:
			return w.get_action_type() == String(_args.focus_action) and w._phase >= 1)
	if _args.has("focus_cat") and life.cats:
		candidates = life.cats.get_cats()
	elif _args.has("focus_bird") and life.birds:
		candidates = life.birds.get_birds().filter(func(b: StreetBird) -> bool: return b.state == StreetBird.State.PERCH)
	if _args.has("focus_cross"):
		candidates = life.get_walkers().filter(func(w: Passerby) -> bool: return w.on_road)
	if _args.has("focus_fish"):
		# Fische im Bach (seit dem Feinschliff am Garten): anhalten, damit sie im Bild bleiben
		candidates = get_tree().get_nodes_in_group(StreamFish.GROUP).filter(func(f: Node3D) -> bool: return f.visible)
		for fish: Node in candidates:
			fish.set_process(false)
	if _args.has("focus_dragonfly"):
		# Libellen (seit der Design-Runde): die fliegenden anhalten
		var swarm := get_tree().get_first_node_in_group(Dragonflies.GROUP)
		if swarm:
			swarm.set_process(false)
			candidates = swarm.get_children().filter(func(f: Node3D) -> bool: return f.visible)
	for who: Node3D in candidates:
		if best == null or who.global_position.distance_to(target) < best.global_position.distance_to(target):
			best = who
	if best == null:
		return views
	var distance := float(_args.focus)
	var chest := best.global_position + Vector3.UP * (0.2 if _args.has("focus_cat") else (0.05 if _args.has("focus_bird") or _args.has("focus_fish")
		else (0.0 if _args.has("focus_dragonfly") else 1.2)))
	var forward := best.global_basis.z.normalized()
	var result := {}
	for item in [["front", 0.0], ["half", 0.7], ["side", 1.57], ["back", 3.14]]:
		var dir := forward.rotated(Vector3.UP, float(item[1]))
		result["focus_" + item[0]] = {"pos": chest + dir * distance + Vector3.UP * 0.2, "target": chest}
	print("Nahaufnahme: ", best.name)
	return result


## Figuren in Läden und Häusern blendet StreetHomes je nach Blickrichtung aus: für diesen Blick neu entscheiden.
func _refresh_indoor_figures() -> void:
	var life := get_tree().get_first_node_in_group(StreetLife.GROUP) as StreetLife
	if life and life.homes:
		life.homes.refresh_indoor(0.0001)


## Blicke von draußen durch Tür und Schaufenster in einen Laden (--shop_view=<Name des Hauses>, z. B. Neighbor3).
func _shop_views(house_name: String) -> Dictionary:
	var life := get_tree().get_first_node_in_group(StreetLife.GROUP) as StreetLife
	var result := {}
	for shop: Dictionary in life.homes.shops:
		if String((shop.house as Node).name) != house_name:
			continue
		var door: HouseDoor = shop.door
		var c := door.center()
		var out := door.out_dir
		var side := out.cross(Vector3.UP).normalized()
		var eye := Vector3.UP * 1.45
		result["%s_vorn" % house_name] = {"pos": c + out * 4.2 + eye, "target": c - out * 2.0 + Vector3.UP * 1.0}
		result["%s_links" % house_name] = {"pos": c + out * 3.4 + side * 3.0 + eye, "target": c - out * 2.0 - side * 0.6 + Vector3.UP}
		result["%s_rechts" % house_name] = {"pos": c + out * 3.4 - side * 3.0 + eye, "target": c - out * 2.0 + side * 0.6 + Vector3.UP}
		result["%s_innen" % house_name] = {"pos": c - out * 0.9 + eye, "target": c - out * 4.0 + Vector3.UP}
	var only: PackedStringArray = String(_args.get("shop_only", "")).split(",", false)
	if not only.is_empty():
		for key: String in result.keys():
			if not key.get_slice("_", 1) in only:
				result.erase(key)
	return result


func _vec(text: String) -> Vector3:
	var n := text.split_floats(",")
	return Vector3(n[0], n[1], n[2])


## Straßenleben vorbereiten: Zufall festlegen, Testlieferung, vorspulen (in festen Schritten,
## so schnell der Rechner kann). Die Kamera steht dabei am ersten Blickpunkt.
func _prepare_street_life() -> void:
	if _args.has("gate_closed"):
		# Gartentor in der Gasse zu (seit Zettel 04b der Oase; sonst steht es offen)
		var gate := get_tree().root.find_child("AlleyGate", true, false) as AlleyGate
		if gate:
			gate.set_wanted_open(false, true)
	var life := get_tree().get_first_node_in_group(StreetLife.GROUP) as StreetLife
	if life == null:
		return
	if _args.has("door_open"):
		var door := get_tree().get_first_node_in_group("doors") as Door
		if door:
			door.set_open(true)
	if _args.has("garden_door_open"):
		# Gartentür des Glasanbaus offen (seit der Testrunde nach Zettel 04 der Oase: sie geht nach außen auf)
		var garden_doors := get_tree().root.find_child("GardenDoors", true, false) as ConservatoryDoors
		if garden_doors:
			garden_doors.set_open(true)
	if _args.has("bird_area"):
		# Vögel nur an diese Art Platz schicken (ground, birdhouse, lamp, perch)
		var area := String(_args.bird_area)
		GameConfig.bird_ground_share = 1.0 if area == "ground" else 0.0
		GameConfig.bird_birdhouse_share = 1.0 if area == "birdhouse" else 0.0
		GameConfig.bird_lamp_share = 1.0 if area == "lamp" else 0.0
		GameConfig.bird_stay_time = Vector2(200.0, 300.0)
	if _args.has("cats"):
		GameConfig.cat_interval = Vector2(4.0, 8.0)
		GameConfig.cat_first_delay = Vector2(1.0, 2.0)
		GameConfig.cat_enter_chance = float(_args.get("enter", GameConfig.cat_enter_chance))
	if _args.has("deliver"):
		var manager := get_tree().get_first_node_in_group(DeliveryManager.GROUP) as DeliveryManager
		if manager:
			var contents := [{"kind": "furniture", "id": "armchair_velvet", "count": int(_args.deliver)}]
			manager.place_order(contents, 0.0)
			for i in 3:
				await get_tree().process_frame
	var views := _collect_views()
	if not views.is_empty():
		var first: Dictionary = views[views.keys()[0]]
		_camera.global_position = first.pos
		_camera.look_at(first.target, Vector3.UP)
	if _args.has("garden"):
		# Gartenmöbel aufstellen (seit Zettel 04 der Oase: der Garten gehört zur Bücherei)
		var outdoor := get_tree().root.find_child("OutdoorArea", true, false) as Room
		if outdoor:
			GardenStaging.place(outdoor)
			await get_tree().physics_frame
	var seconds := float(_args.get("simulate", 0.0))
	if _args.has("visitors") and life.library:
		# Bücherei-Besucher (seit Testrunde 7b): Regale und Sessel aufstellen, Regale füllen, Besuche sofort fällig; mit
		# --at_counter hält die Zeit an, sobald jemand an der Theke den Ausweis hochhält
		Lending.set_open(true)
		var room := Lending.find_room()
		for entry: Array in [["bookshelf_country", Vector3(2.7, 0, -1.0), -PI / 2.0], ["bookshelf_min_tall", Vector3(-2.75, 0, 1.6), PI / 2.0],
				["armchair_velvet", Vector3(0.6, 0, 1.0), PI]]:
			var data := Catalog.get_furniture(String(entry[0]))
			if data and room:
				room.add_furniture(data, Transform3D(Basis(Vector3.UP, float(entry[2])), entry[1]), null)
		await get_tree().physics_frame
		for shelf in get_tree().get_nodes_in_group(BookStock.SHELF_GROUP):
			(shelf as BookShelf).set_genre(BookShelf.MIXED)
			(shelf as BookShelf).fill_from_storage()
		Lending.debug_add_visits(int(_args.visitors))
	if _args.has("resident"):
		# Anwohner sollen sofort genau das tun (Testbilder)
		GameConfig.resident_activity_weights = {String(_args.resident): 1.0}
		GameConfig.resident_home_time = Vector2(0.5, 1.5)
		if _args.has("resident_at") and life.homes:
			# den ersten Anwohner in dieses Haus setzen (Testbilder)
			for home: Dictionary in life.homes.homes:
				if String((home.house as Node).name) == String(_args.resident_at):
					life.homes.residents[0].home = home
					life.homes.residents[0].timer = 0.5
	var step := 1.0 / 30.0
	var done := 0.0
	while done < seconds:
		life.step(step)
		done += step
		if _args.has("at_counter") and life.library and life.library._waiting_at_counter() and not _focus_wait:
			_focus_wait = true
			seconds = minf(seconds, done + 2.0)
		# --focus_action: anhalten, sobald jemand diese Tätigkeit wirklich tut
		if _args.has("focus_action") and life.get_walkers().any(func(w: Passerby) -> bool:
				return w.get_action_type() == String(_args.focus_action) and w._phase >= 1):
			if not _focus_wait:
				_focus_wait = true
				seconds = minf(seconds, done + float(_args.get("focus_after", 1.5)))
		# --focus_cross: anhalten, sobald jemand mitten auf der Fahrbahn ist
		if _args.has("focus_cross") and life.get_walkers().any(func(w: Passerby) -> bool:
				return w.on_road and absf(w.get_route().project(w.pos).y) < 1.0):
			break
		# Ab und zu ein Bild lang Luft holen (Physik, Kamera)
		if int(done / step) % 60 == 0:
			await get_tree().physics_frame
	# Während der Aufnahmen steht alles still (gleiche Bilder bei jedem Lauf)
	life.set_physics_process(false)
	await get_tree().process_frame
	for walker in life.get_walkers():
		walker.step(0.0001)
	if _args.has("clip_wait"):
		# Animationen laufen in echter Zeit weiter (--focus_action): kurz warten, bis die Haltung stimmt
		await get_tree().create_timer(float(_args.clip_wait)).timeout


## Spielfigur anhalten und ihre Kamera abgeben (sie bleibt sonst die aktive Kamera).
func _freeze_player(main: Node) -> void:
	var player := main.get_node_or_null("Player")
	if player:
		player.process_mode = Node.PROCESS_MODE_DISABLED


## Alle Oberflächen (HUD, Menüs) ausblenden – nur die Spielwelt soll aufs Bild.
func _hide_interface(root: Node) -> void:
	for child in root.get_children():
		if child is CanvasLayer:
			# Anhalten, sonst blendet sich z. B. das HUD selbst wieder ein
			child.process_mode = Node.PROCESS_MODE_DISABLED
			(child as CanvasLayer).visible = false
		else:
			_hide_interface(child)


func _wait_frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _parse_args() -> Dictionary:
	var result := {}
	for arg in OS.get_cmdline_user_args():
		var clean := arg.trim_prefix("--")
		var eq := clean.find("=")
		if eq == -1:
			result[clean] = true
		else:
			result[clean.substr(0, eq)] = clean.substr(eq + 1)
	return result
