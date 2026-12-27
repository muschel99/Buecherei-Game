extends Node
## Prüfwerkzeug für die Schnee-Karte (seit dem Winter 22.12.2026, SnowMap): lädt die Hauptszene im Winter, wartet, bis die Karte
## aufgenommen ist, und vergleicht ihre Höhen an vielen Stellen mit einem Strahl von oben (Physik: oberste feste Fläche). Dazu
## speichert es die Karten als Bilder nach screenshots/snow_*.png (Höhe grau, Reichweiten farbig, Spuren rot/grün).
## Braucht einen Bildschirm (Software-Vulkan):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-method forward_plus --audio-driver Dummy \
##     res://scenes/tools/snow_probe.tscn
## Angaben nach "--": --points=<n> (Zahl der Stichproben, Standard 400), --frames=<n> (so lange höchstens warten, Standard 300), --pixels=<n>
## (Breite der Karte in Bildpunkten statt GameConfig.snow_map_pixels – zum schnellen Prüfen)

var _args := {}


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		var parts := arg.trim_prefix("--").split("=", true, 1)
		_args[parts[0]] = parts[1] if parts.size() > 1 else ""
	_run.call_deferred()


func _run() -> void:
	if _args.has("pixels"):
		GameConfig.snow_map_pixels = int(_args.pixels)
	Season.call("_set_season", "winter", true)
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(main)
	var snow := main.get_node("Outside/SnowMap") as SnowMap
	var waited := 0
	while not snow.get("_baked") and waited < int(_args.get("frames", "300")):
		await get_tree().process_frame
		waited += 1
		if waited % 10 == 0:
			print("  … Bild %d (%.0f s)" % [waited, Time.get_ticks_msec() / 1000.0])
	if not snow.get("_baked"):
		print("SNOW PROBE: keine Karte nach %d Bildern" % waited)
		get_tree().quit(1)
		return
	print("SNOW PROBE: Karte nach %d Bildern fertig" % waited)
	var heights: Image = (SnowMap._height_texture as ImageTexture).get_image()
	var trails: Image = (SnowMap._trail_texture as ImageTexture).get_image()
	print("Höhenkarte %s Format %d, Spuren %s Format %d" % [heights.get_size(), heights.get_format(), trails.get_size(),
		trails.get_format()])
	_compare(main, heights)
	_save(heights, trails)
	get_tree().quit()


## Stichproben: Höhe der Karte (r) gegen einen Strahl von oben (oberste feste Fläche der Physik).
func _compare(main: Node, heights: Image) -> void:
	var area := GameConfig.snow_map_area
	var span := GameConfig.snow_map_heights
	var space := (main as Node3D).get_world_3d().direct_space_state
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var count := int(_args.get("points", "400"))
	var close := 0
	var hits := 0
	var worst: Array = []
	for i in count:
		var p := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
		var query := PhysicsRayQueryParameters3D.create(Vector3(p.x, span.x + span.y, p.y), Vector3(p.x, span.x, p.y), 1)
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			continue
		hits += 1
		var px := Vector2i(clampi(int((p.x - area.position.x) / area.size.x * heights.get_width()), 0, heights.get_width() - 1),
			clampi(int((p.y - area.position.y) / area.size.y * heights.get_height()), 0, heights.get_height() - 1))
		var top := span.x + heights.get_pixelv(px).r * span.y
		var diff := top - float((hit.position as Vector3).y)
		if absf(diff) < 0.15:
			close += 1
		else:
			worst.append([absf(diff), p, top, (hit.position as Vector3).y, str((hit.collider as Node).get_path())])
	worst.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	print("Stichproben mit Treffer: %d, davon Karte = Physik (±15 cm): %d" % [hits, close])
	for w: Array in worst.slice(0, 12):
		print("  bei %s: Karte %.2f m, Physik %.2f m  (%s)" % [w[1], w[2], w[3], w[4]])


func _save(heights: Image, trails: Image) -> void:
	var out := ProjectSettings.globalize_path("res://screenshots")
	DirAccess.make_dir_recursive_absolute(out)
	var gray := Image.create(heights.get_width(), heights.get_height(), false, Image.FORMAT_RGB8)
	var reach := Image.create(heights.get_width(), heights.get_height(), false, Image.FORMAT_RGB8)
	var span := GameConfig.snow_map_heights.y
	for y in heights.get_height():
		for x in heights.get_width():
			var c := heights.get_pixel(x, y)
			gray.set_pixel(x, y, Color(c.r, c.r, c.r))
			# rot: oberste Fläche liegt mehr als 0,3 m über der niedrigsten im kurzen Umkreis, gelb: im weiten Umkreis
			reach.set_pixel(x, y, Color(clampf((c.r - c.g) * span / 0.3, 0.0, 1.0), clampf((c.r - c.b) * span / 0.3, 0.0, 1.0), c.r))
	gray.save_png(out.path_join("snow_heights.png"))
	reach.save_png(out.path_join("snow_reach.png"))
	var trail_rgb := Image.create(trails.get_width(), trails.get_height(), false, Image.FORMAT_RGB8)
	for y in trails.get_height():
		for x in trails.get_width():
			var t := trails.get_pixel(x, y)
			trail_rgb.set_pixel(x, y, Color(t.r, t.g, 0.0))
	trail_rgb.save_png(out.path_join("snow_trails.png"))
	print("Bilder: %s/snow_heights.png, snow_reach.png, snow_trails.png" % out)
