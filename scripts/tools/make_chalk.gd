extends Node
## Kreidebilder für den Gehweg zeichnen (seit der Design-Runde „22 Verbesserungen“): Himmel und Hölle, Sonne, Blumen, Haus,
## Katze, Regenbogen, Herzen und Sterne, Schnecke. Jedes Bild wird mit Kreidestrichen (leicht zittrig, körnig) in ein
## durchsichtiges Bild gezeichnet und als assets/textures/chalk/<name>.png gespeichert. Im Spiel legt ChalkDrawings sie auf
## die Gehwege (scripts/world/chalk_drawings.gd, Größen in GameConfig.chalk_drawings).
##
## Vorhandene Bilder werden NIE überschrieben (es könnten eigene Zeichnungen der Entwicklerin sein) – nur mit --reset.
## Starten (braucht Grafik, also mit xvfb-run):
##   xvfb-run -a godot --path . res://scenes/tools/make_chalk.tscn [-- --reset] [-- --only=sun,cat]

const OUT_DIR := "res://assets/textures/chalk/"
## Bildpunkte je Meter
const PX_PER_M := 300.0
## Kreidefarben (Pastell, wie Straßenkreide)
const WHITE := Color(0.97, 0.96, 0.92)
const PINK := Color(0.98, 0.62, 0.72)
const YELLOW := Color(1.0, 0.88, 0.42)
const BLUE := Color(0.55, 0.78, 0.98)
const GREEN := Color(0.56, 0.86, 0.52)
const LILAC := Color(0.78, 0.64, 0.95)
const ORANGE := Color(1.0, 0.7, 0.42)

var _args := {}


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		var parts := arg.trim_prefix("--").split("=", true, 1)
		_args[parts[0]] = parts[1] if parts.size() > 1 else ""
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var only: PackedStringArray = String(_args.get("only", "")).split(",", false)
	for drawing_name: String in GameConfig.chalk_drawings:
		if not only.is_empty() and not only.has(drawing_name):
			continue
		var path := OUT_DIR + drawing_name + ".png"
		if FileAccess.file_exists(path) and not _args.has("reset"):
			print("bleibt (schon vorhanden): ", path)
			continue
		var size_m: Vector2 = GameConfig.chalk_drawings[drawing_name]
		var image := await _render(drawing_name, size_m)
		image.save_png(ProjectSettings.globalize_path(path))
		print("gezeichnet: ", path, " ", image.get_size())
	get_tree().quit()


func _render(drawing_name: String, size_m: Vector2) -> Image:
	var viewport := SubViewport.new()
	viewport.size = Vector2i((size_m * PX_PER_M).round())
	viewport.transparent_bg = true
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(viewport)
	var canvas := ChalkCanvas.new()
	canvas.drawing = drawing_name
	canvas.size_m = size_m
	canvas.size = Vector2(viewport.size)
	var material := ShaderMaterial.new()
	material.shader = load("res://assets/shaders/chalk_grain.gdshader")
	canvas.material = material
	viewport.add_child(canvas)
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	viewport.queue_free()
	# Das Zeichnen auf durchsichtigem Grund mischt die Farbe mit Schwarz (halb durchsichtige Ränder würden dunkel) – zurückrechnen
	image.convert(Image.FORMAT_RGBA8)
	for y in image.get_height():
		for x in image.get_width():
			var c := image.get_pixel(x, y)
			if c.a > 0.004 and c.a < 0.999:
				image.set_pixel(x, y, Color(minf(c.r / c.a, 1.0), minf(c.g / c.a, 1.0), minf(c.b / c.a, 1.0), c.a))
	return image


## Zeichenfläche: Maße in Metern (0,0 = oben links, y nach unten = auf dem Gehweg „von dir weg“).
class ChalkCanvas extends Control:
	var drawing := ""
	var size_m := Vector2.ONE
	var _rng := RandomNumberGenerator.new()

	func _draw() -> void:
		_rng.seed = hash(drawing)
		match drawing:
			"hopscotch": _hopscotch()
			"sun": _sun()
			"flowers": _flowers()
			"house": _house()
			"cat": _cat()
			"rainbow": _rainbow()
			"hearts": _hearts()
			"snail": _snail()

	# --- Kreidestriche ---

	func _px(p: Vector2) -> Vector2:
		return p * PX_PER_M

	## Ein Kreidestrich durch die Punkte (Meter): fein unterteilt und leicht zittrig, wie mit der Hand gezogen.
	func stroke(points: PackedVector2Array, color: Color, width: float = 0.035, closed: bool = false) -> void:
		var pts := points.duplicate()
		if closed and pts.size() > 2:
			pts.append(pts[0])
		var fine := PackedVector2Array()
		var phase := _rng.randf() * 100.0
		var travelled := 0.0
		for i in pts.size() - 1:
			var a := pts[i]
			var b := pts[i + 1]
			var steps := maxi(1, int(a.distance_to(b) / 0.03))
			var normal := (b - a).orthogonal().normalized()
			for s in steps:
				var t := float(s) / steps
				var p := a.lerp(b, t)
				travelled += a.distance_to(b) / steps
				var wobble := sin(travelled * 9.0 + phase) * 0.006 + sin(travelled * 23.0 + phase * 1.7) * 0.003
				fine.append(_px(p + normal * wobble))
		fine.append(_px(pts[pts.size() - 1]))
		var w := width * PX_PER_M * _rng.randf_range(0.9, 1.1)
		draw_polyline(fine, color, w, true)
		# runde Enden
		draw_circle(fine[0], w * 0.48, color)
		draw_circle(fine[fine.size() - 1], w * 0.48, color)

	func circle_points(center: Vector2, radius: Vector2, from_angle: float = 0.0, to_angle: float = TAU, count: int = 40) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for i in count + 1:
			var a := lerpf(from_angle, to_angle, float(i) / count)
			pts.append(center + Vector2(cos(a), sin(a)) * radius)
		return pts

	## Fläche ausmalen (Kreide quer schraffiert, nicht ganz deckend)
	func fill_circle(center: Vector2, radius: float, color: Color) -> void:
		var faded := Color(color, 0.55)
		var r := radius
		var y := -r + 0.015
		while y < r:
			var half := sqrt(maxf(r * r - y * y, 0.0))
			stroke(PackedVector2Array([center + Vector2(-half, y + 0.01), center + Vector2(half, y - 0.01)]), faded, 0.03)
			y += 0.028

	func text(word: String, center: Vector2, height: float, color: Color) -> void:
		var font: Font = load("res://assets/ui/fonts/Fredoka-SemiBold.woff2") if ResourceLoader.exists("res://assets/ui/fonts/Fredoka-SemiBold.woff2") else ThemeDB.fallback_font
		var font_size := int(height * PX_PER_M)
		var width := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var pos := _px(center) + Vector2(-width / 2.0, font_size * 0.35)
		draw_string(font, pos, word, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

	# --- Bilder ---

	## Himmel und Hölle: von unten 1, 2, 3|4, 5, 6|7, 8, oben der Halbkreis „HIMMEL“.
	func _hopscotch() -> void:
		var w := size_m.x
		var cell := 0.42
		var cx := w / 2.0
		var bottom := size_m.y - 0.06
		var rows := [[1], [2], [3, 4], [5], [6, 7], [8]]
		var y := bottom
		for row: Array in rows:
			var top := y - cell
			if row.size() == 1:
				stroke(PackedVector2Array([Vector2(cx - cell / 2, y), Vector2(cx - cell / 2, top), Vector2(cx + cell / 2, top),
					Vector2(cx + cell / 2, y)]), WHITE)
				text(str(row[0]), Vector2(cx, top + cell / 2), cell * 0.55, PINK)
			else:
				stroke(PackedVector2Array([Vector2(cx - cell, y), Vector2(cx - cell, top), Vector2(cx + cell, top),
					Vector2(cx + cell, y)]), WHITE)
				stroke(PackedVector2Array([Vector2(cx, y), Vector2(cx, top)]), WHITE)
				text(str(row[0]), Vector2(cx - cell / 2, top + cell / 2), cell * 0.55, BLUE)
				text(str(row[1]), Vector2(cx + cell / 2, top + cell / 2), cell * 0.55, YELLOW)
			stroke(PackedVector2Array([Vector2(cx - cell * (1.0 if row.size() == 2 else 0.5), y),
				Vector2(cx + cell * (1.0 if row.size() == 2 else 0.5), y)]), WHITE)
			y = top
		# Himmel: Halbkreis über dem obersten Feld
		stroke(circle_points(Vector2(cx, y), Vector2(cell * 1.05, cell * 0.95), PI, TAU), WHITE)
		text("HIMMEL", Vector2(cx, y - cell * 0.4), cell * 0.3, LILAC)

	func _sun() -> void:
		var c := size_m / 2.0
		var r := 0.24
		fill_circle(c, r, YELLOW)
		stroke(circle_points(c, Vector2(r, r)), ORANGE, 0.035, true)
		for i in 12:
			var a := TAU * i / 12.0 + 0.1
			var dir := Vector2(cos(a), sin(a))
			var long := 0.14 if i % 2 == 0 else 0.09
			stroke(PackedVector2Array([c + dir * (r + 0.05), c + dir * (r + 0.05 + long)]), YELLOW, 0.035)
		# Gesicht
		draw_circle(_px(c + Vector2(-0.08, -0.06)), 0.022 * PX_PER_M, ORANGE)
		draw_circle(_px(c + Vector2(0.08, -0.06)), 0.022 * PX_PER_M, ORANGE)
		stroke(circle_points(c + Vector2(0, -0.01), Vector2(0.12, 0.1), 0.35, PI - 0.35, 16), ORANGE, 0.028)

	func _flowers() -> void:
		var ground := size_m.y - 0.1
		stroke(PackedVector2Array([Vector2(0.05, ground), Vector2(0.4, ground - 0.02), Vector2(0.8, ground + 0.01),
			Vector2(size_m.x - 0.05, ground - 0.01)]), GREEN, 0.03)
		var colors := [PINK, BLUE, YELLOW]
		var xs := [0.25, 0.62, 0.98]
		var heights := [0.48, 0.62, 0.44]
		for i in 3:
			var base := Vector2(xs[i], ground)
			var head := base + Vector2(_rng.randf_range(-0.05, 0.05), -heights[i])
			stroke(PackedVector2Array([base, base.lerp(head, 0.5) + Vector2(0.03, 0), head]), GREEN, 0.03)
			# zwei Blätter
			for side: float in [-1.0, 1.0]:
				var at := base.lerp(head, 0.35 + 0.15 * (side + 1.0) / 2.0)
				var tip := at + Vector2(side * 0.12, -0.06)
				stroke(PackedVector2Array([at, at.lerp(tip, 0.5) + Vector2(0, -0.04), tip, at.lerp(tip, 0.5) + Vector2(0, 0.02), at]), GREEN, 0.026)
			# Blüte: fünf Blätter um die Mitte
			for k in 5:
				var a := TAU * k / 5.0 - PI / 2.0
				var pc := head + Vector2(cos(a), sin(a)) * 0.075
				stroke(circle_points(pc, Vector2(0.055, 0.055), 0.0, TAU, 16), colors[i], 0.03, true)
			draw_circle(_px(head), 0.035 * PX_PER_M, YELLOW if colors[i] != YELLOW else ORANGE)

	func _house() -> void:
		var left := 0.18
		var right := 0.72
		var bottom := size_m.y - 0.08
		var wall_top := bottom - 0.45
		stroke(PackedVector2Array([Vector2(left, bottom), Vector2(left, wall_top), Vector2(right, wall_top), Vector2(right, bottom),
			Vector2(left, bottom)]), WHITE)
		stroke(PackedVector2Array([Vector2(left - 0.06, wall_top), Vector2((left + right) / 2, wall_top - 0.3), Vector2(right + 0.06, wall_top),
			Vector2(left - 0.06, wall_top)]), PINK)
		# Tür und Fenster
		stroke(PackedVector2Array([Vector2(0.4, bottom), Vector2(0.4, bottom - 0.22), Vector2(0.52, bottom - 0.22), Vector2(0.52, bottom)]), YELLOW, 0.03)
		var window := Rect2(Vector2(0.25, wall_top + 0.08), Vector2(0.12, 0.11))
		stroke(PackedVector2Array([window.position, window.position + Vector2(window.size.x, 0), window.end,
			window.position + Vector2(0, window.size.y)]), BLUE, 0.028, true)
		stroke(PackedVector2Array([window.position + Vector2(window.size.x / 2, 0), window.position + Vector2(window.size.x / 2, window.size.y)]), BLUE, 0.022)
		# Schornstein mit Rauchkringel
		var chimney := Vector2(0.6, wall_top - 0.12)
		stroke(PackedVector2Array([chimney, chimney + Vector2(0, -0.12), chimney + Vector2(0.07, -0.12), chimney + Vector2(0.07, -0.05)]), WHITE, 0.028)
		var smoke := PackedVector2Array()
		for i in 30:
			var t := i / 29.0
			smoke.append(chimney + Vector2(0.035 + sin(t * 9.0) * 0.04 + t * 0.12, -0.16 - t * 0.2))
		stroke(smoke, WHITE, 0.024)
		# Baum daneben
		var trunk := Vector2(0.88, bottom)
		stroke(PackedVector2Array([trunk, trunk + Vector2(0, -0.22)]), ORANGE, 0.035)
		fill_circle(trunk + Vector2(0, -0.32), 0.11, GREEN)
		stroke(circle_points(trunk + Vector2(0, -0.32), Vector2(0.12, 0.12)), GREEN, 0.03, true)

	func _cat() -> void:
		var c := Vector2(size_m.x * 0.45, size_m.y * 0.58)
		# Körper und Kopf
		stroke(circle_points(c + Vector2(0, 0.08), Vector2(0.2, 0.22)), ORANGE, 0.035, true)
		var head := c + Vector2(0, -0.22)
		stroke(circle_points(head, Vector2(0.13, 0.12)), ORANGE, 0.035, true)
		# Ohren
		for side: float in [-1.0, 1.0]:
			stroke(PackedVector2Array([head + Vector2(side * 0.11, -0.05), head + Vector2(side * 0.12, -0.2), head + Vector2(side * 0.03, -0.11)]), ORANGE, 0.03)
			draw_circle(_px(head + Vector2(side * 0.05, -0.01)), 0.018 * PX_PER_M, BLUE)
			for k in 2:
				var y := 0.03 + k * 0.03
				stroke(PackedVector2Array([head + Vector2(side * 0.05, y), head + Vector2(side * 0.2, y - 0.02 + k * 0.03)]), WHITE, 0.012)
		draw_circle(_px(head + Vector2(0, 0.035)), 0.016 * PX_PER_M, PINK)
		# Schwanz als Kringel
		var tail := PackedVector2Array()
		for i in 24:
			var t := i / 23.0
			tail.append(c + Vector2(0.18 + t * 0.2, 0.22 - sin(t * PI) * 0.18 - t * 0.12))
		stroke(tail, ORANGE, 0.032)

	func _rainbow() -> void:
		var c := Vector2(size_m.x / 2.0, size_m.y - 0.12)
		var colors := [PINK, ORANGE, YELLOW, GREEN, BLUE, LILAC]
		for i in colors.size():
			var r := 0.56 - i * 0.055
			stroke(circle_points(c, Vector2(r, r * 0.95), PI + 0.05, TAU - 0.05, 36), colors[i], 0.045)
		# Wolken an den Enden
		for side: float in [-1.0, 1.0]:
			var cloud := c + Vector2(side * 0.5, -0.02)
			for k in 3:
				stroke(circle_points(cloud + Vector2((k - 1) * 0.07, -0.02 * (1 - absf(k - 1))), Vector2(0.06, 0.05), PI * 0.9, TAU + 0.15, 14), WHITE, 0.03)

	func _hearts() -> void:
		var colors := [PINK, LILAC, YELLOW, BLUE, PINK, WHITE]
		var placed: Array[Vector2] = []
		for i in 7:
			# Platz suchen, der nicht auf einem anderen Zeichen liegt
			var p := Vector2.ZERO
			for attempt in 40:
				p = Vector2(_rng.randf_range(0.13, size_m.x - 0.13), _rng.randf_range(0.13, size_m.y - 0.13))
				var free := true
				for other in placed:
					if p.distance_to(other) < 0.27:
						free = false
				if free:
					break
			placed.append(p)
			var s := _rng.randf_range(0.06, 0.11)
			if i % 2 == 0:
				# Herz
				var pts := PackedVector2Array()
				for k in 33:
					var t := TAU * k / 32.0
					var x := 16.0 * pow(sin(t), 3.0)
					var y := 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)
					pts.append(p + Vector2(x, -y) * s / 16.0)
				stroke(pts, colors[i % colors.size()], 0.03, true)
			else:
				# Stern
				var pts := PackedVector2Array()
				for k in 10:
					var a := -PI / 2.0 + TAU * k / 10.0
					var r := s if k % 2 == 0 else s * 0.45
					pts.append(p + Vector2(cos(a), sin(a)) * r)
				stroke(pts, colors[i % colors.size()], 0.026, true)

	func _snail() -> void:
		var shell := Vector2(size_m.x * 0.5, size_m.y * 0.45)
		var spiral := PackedVector2Array()
		for i in 60:
			var t := i / 59.0
			var a := t * TAU * 2.6
			var r := 0.02 + t * 0.17
			spiral.append(shell + Vector2(cos(a), sin(a)) * r)
		stroke(spiral, LILAC, 0.032)
		var foot := shell + Vector2(-0.3, 0.17)
		stroke(PackedVector2Array([foot, foot + Vector2(0.2, 0.02), shell + Vector2(0.2, 0.18), shell + Vector2(0.27, 0.14)]), GREEN, 0.032)
		stroke(PackedVector2Array([foot, foot + Vector2(-0.04, -0.07), foot + Vector2(0.02, -0.1)]), GREEN, 0.03)
		for k in 2:
			var base := foot + Vector2(-0.02 + k * 0.04, -0.09)
			var tip := base + Vector2(-0.05 + k * 0.06, -0.12)
			stroke(PackedVector2Array([base, tip]), GREEN, 0.02)
			draw_circle(_px(tip), 0.018 * PX_PER_M, GREEN)
