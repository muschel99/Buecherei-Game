class_name StorybookUI
extends RefCounted
## Holz und Papier für die Oberfläche (seit der Design-Runde „22 Verbesserungen“): Gestaltungsmodus-Leiste (Holzbrett mit
## Papierkarten), Schildchen mit Geld, Uhr und Wetter (hängt an zwei Schnüren) und Meldungen als kleine Zettel.
## Alles statisch in _draw(): StorybookUI.wood_board(self, …). Gleiche seed = gleiche Maserung (kein Flimmern beim Neuzeichnen).
## Farben wie der Notizzettel am Morgen (MorningNote.NotePaper) und das Notizbuch-Pausenmenü (SoftShapes).

const WOOD := Color(0.46, 0.30, 0.19)
const WOOD_DARK := Color(0.27, 0.16, 0.09)
const WOOD_LIGHT := Color(0.66, 0.47, 0.30)
const PAPER := Color(0.98, 0.95, 0.87)
const PAPER_SHADE := Color(0.91, 0.86, 0.75)
const INK := Color(0.29, 0.20, 0.13)
const BRASS := Color(0.86, 0.66, 0.32)
const BRASS_DARK := Color(0.55, 0.38, 0.15)
const ROPE := Color(0.78, 0.66, 0.48)
const SHADOW := Color(0.12, 0.07, 0.03, 0.28)


## Holzbrett mit runden Ecken: Schatten, Maserung der Länge nach, helle Kante oben, dunkle unten, Messingnägel in den Ecken
## (nails = false: ohne). alpha = Deckkraft des Ganzen.
static func wood_board(ci: CanvasItem, rect: Rect2, radius: float, seed: int, nails: bool = true, alpha: float = 1.0) -> void:
	var outline := SoftShapes.rounded_all(rect, radius, 0.6, seed)
	ci.draw_colored_polygon(SoftShapes.moved(outline, Vector2(0, 4)), Color(SHADOW, SHADOW.a * alpha))
	ci.draw_colored_polygon(outline, Color(WOOD, alpha))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	# breite Bretter: leicht unterschiedlich getönte Streifen
	var planks := maxi(1, int(rect.size.y / 34.0))
	for i in planks:
		var y0 := rect.position.y + rect.size.y * i / planks
		var y1 := rect.position.y + rect.size.y * (i + 1) / planks
		var tone := rng.randf_range(-0.05, 0.05)
		var band := Color(WOOD.lightened(tone) if tone > 0.0 else WOOD.darkened(-tone), alpha * 0.6)
		_band(ci, rect, radius, y0 + 1.0, y1 - 1.0, band)
		if i > 0:
			_grain_line(ci, rect, radius, y0, Color(WOOD_DARK, 0.55 * alpha), 1.6, rng, 0.0)
	# Maserung: wellige Linien, mal dunkler, mal heller
	var lines := maxi(3, int(rect.size.y / 6.0))
	for i in lines:
		var y := rect.position.y + (i + rng.randf_range(0.2, 0.8)) * rect.size.y / lines
		var dark := rng.randf() < 0.7
		var color := Color(WOOD_DARK if dark else WOOD_LIGHT, rng.randf_range(0.12, 0.26) * alpha)
		_grain_line(ci, rect, radius, y, color, rng.randf_range(0.8, 1.8), rng, rng.randf_range(0.6, 2.2))
	# ein, zwei Astlöcher
	for k in rng.randi_range(0, 2):
		var c := Vector2(rng.randf_range(rect.position.x + radius * 2.0, rect.end.x - radius * 2.0),
			rng.randf_range(rect.position.y + rect.size.y * 0.3, rect.end.y - rect.size.y * 0.3))
		ci.draw_set_transform(c, 0.0, Vector2(2.6, 1.0))
		ci.draw_circle(Vector2.ZERO, 3.2, Color(WOOD_DARK, 0.35 * alpha))
		ci.draw_arc(Vector2.ZERO, 5.0, 0.0, TAU, 20, Color(WOOD_DARK, 0.18 * alpha), 1.0, true)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Kanten: oben hell (Licht), rundum dunkel
	var top := PackedVector2Array()
	for p in outline:
		if p.y < rect.position.y + radius * 0.6:
			top.append(p + Vector2(0, 1.5))
	if top.size() > 1:
		ci.draw_polyline(top, Color(WOOD_LIGHT, 0.55 * alpha), 1.5, true)
	ci.draw_polyline(SoftShapes.closed(outline), Color(WOOD_DARK, 0.8 * alpha), 1.6, true)
	if nails:
		var inset := clampf(radius * 0.75, 6.0, 12.0)
		for corner: Vector2 in [rect.position + Vector2(inset, inset), Vector2(rect.end.x - inset, rect.position.y + inset),
				rect.end - Vector2(inset, inset), Vector2(rect.position.x + inset, rect.end.y - inset)]:
			nail(ci, corner, 2.6, alpha)


## Papierkarte: weicher Schatten (lift = wie hoch sie liegt), leicht welliger Rand, oben etwas heller. tint = Papierfarbe.
static func paper(ci: CanvasItem, rect: Rect2, radius: float, seed: int, lift: float = 2.0, tint: Color = PAPER,
		alpha: float = 1.0) -> PackedVector2Array:
	var outline := SoftShapes.rounded_all(rect, radius, 0.7, seed)
	if lift > 0.0:
		ci.draw_colored_polygon(SoftShapes.moved(outline, Vector2(lift * 0.3, lift * 1.2)), Color(SHADOW, 0.22 * alpha))
		ci.draw_colored_polygon(SoftShapes.moved(outline, Vector2(0, lift * 0.5)), Color(SHADOW, 0.18 * alpha))
	var colors := PackedColorArray()
	for p in outline:
		var t := clampf((p.y - rect.position.y) / maxf(rect.size.y, 1.0), 0.0, 1.0)
		colors.append(Color(tint.lerp(tint * PAPER_SHADE / PAPER, t * 0.6), alpha))
	ci.draw_polygon(outline, colors)
	ci.draw_polyline(SoftShapes.closed(outline), Color(INK, 0.16 * alpha), 1.0, true)
	return outline


## Messingnagel (Kopf mit Glanzpunkt).
static func nail(ci: CanvasItem, center: Vector2, radius: float = 3.0, alpha: float = 1.0) -> void:
	ci.draw_circle(center + Vector2(0.6, 1.0), radius, Color(0, 0, 0, 0.25 * alpha))
	ci.draw_circle(center, radius, Color(BRASS, alpha))
	ci.draw_arc(center, radius, 0.0, TAU, 16, Color(BRASS_DARK, alpha), 1.0, true)
	ci.draw_circle(center - Vector2(radius, radius) * 0.3, radius * 0.35, Color(1, 0.95, 0.8, 0.8 * alpha))


## Schnur von a nach b (gedreht: zwei Töne).
static func rope(ci: CanvasItem, a: Vector2, b: Vector2, width: float = 2.2) -> void:
	ci.draw_line(a + Vector2(1, 1), b + Vector2(1, 1), Color(0, 0, 0, 0.18), width, true)
	ci.draw_line(a, b, ROPE, width, true)
	var step := (b - a).normalized() * 4.0
	var count := int((b - a).length() / 4.0)
	var across := Vector2(-step.y, step.x).normalized() * width * 0.35
	for i in count:
		var p := a + step * (i + 0.5)
		ci.draw_line(p - across, p + across + step * 0.4, Color(ROPE.darkened(0.3), 0.6), 1.0, true)


## Klebestreifen (Washi-Tape): halbdurchsichtiger Streifen mit gezackten Enden, gedreht um angle (Bogenmaß).
static func tape(ci: CanvasItem, center: Vector2, tape_size: Vector2, angle: float, color: Color) -> void:
	var half := tape_size / 2.0
	var pts := PackedVector2Array()
	var teeth := 4
	for i in teeth + 1:
		pts.append(Vector2(-half.x + (2.0 if i % 2 else 0.0), -half.y + tape_size.y * i / teeth))
	for i in teeth + 1:
		pts.append(Vector2(half.x - (2.0 if i % 2 else 0.0), half.y - tape_size.y * i / teeth))
	var rot := Transform2D(angle, center)
	var placed := PackedVector2Array()
	for p in pts:
		placed.append(rot * p)
	ci.draw_colored_polygon(placed, color)


## Streifen eines Bretts zwischen y0 und y1 (innerhalb der runden Ecken).
static func _band(ci: CanvasItem, rect: Rect2, radius: float, y0: float, y1: float, color: Color) -> void:
	var pts := PackedVector2Array()
	var steps := 6
	for i in steps + 1:
		var y := lerpf(y0, y1, float(i) / steps)
		pts.append(Vector2(rect.position.x + _inset(rect, radius, y), y))
	for i in steps + 1:
		var y := lerpf(y1, y0, float(i) / steps)
		pts.append(Vector2(rect.end.x - _inset(rect, radius, y), y))
	ci.draw_colored_polygon(pts, color)


## Eine wellige Linie quer über das Brett in Höhe y (innerhalb der runden Ecken).
static func _grain_line(ci: CanvasItem, rect: Rect2, radius: float, y: float, color: Color, width: float,
		rng: RandomNumberGenerator, amplitude: float) -> void:
	var x0 := rect.position.x + _inset(rect, radius, y) + 1.0
	var x1 := rect.end.x - _inset(rect, radius, y) - 1.0
	if x1 - x0 < 4.0:
		return
	var freq := rng.randf_range(0.008, 0.02)
	var phase := rng.randf() * TAU
	var pts := PackedVector2Array()
	var x := x0
	while x < x1:
		pts.append(Vector2(x, y + sin(x * freq + phase) * amplitude + sin(x * freq * 2.7 + phase) * amplitude * 0.3))
		x += 14.0
	pts.append(Vector2(x1, y + sin(x1 * freq + phase) * amplitude))
	ci.draw_polyline(pts, color, width, true)


## Wie weit die runde Ecke in Höhe y vom Rand nach innen reicht.
static func _inset(rect: Rect2, radius: float, y: float) -> float:
	var dy := minf(y - rect.position.y, rect.end.y - y)
	if dy >= radius:
		return 0.0
	var d := radius - maxf(dy, 0.0)
	return radius - sqrt(maxf(radius * radius - d * d, 0.0))
