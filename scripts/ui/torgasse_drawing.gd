class_name TorgasseDrawing
extends Control
## Kleine Bilder im „Buch der Torgasse“ und in der App „Lindemann & Co.“: mit Tinte gezeichnet (leicht wackelige Linien) und mit
## ein paar Farbklecksen wie Aquarell hinterlegt. Alles gezeichnet, keine Bilddateien. picture = eines der Wörter unten (data/story/
## pages.txt, vierte Angabe). Gezeichnet wird in einem Feld von 200 × 120, das sich an die Größe des Controls anpasst.

const FIELD := Vector2(200.0, 120.0)
const INK := Color(0.33, 0.24, 0.19)
const GREEN := Color(0.55, 0.68, 0.42, 0.55)
const LEAF := Color(0.42, 0.58, 0.36, 0.6)
const YELLOW := Color(0.98, 0.82, 0.42, 0.6)
const ROSE := Color(0.9, 0.55, 0.55, 0.55)
const BLUE := Color(0.5, 0.68, 0.8, 0.5)
const WOOD := Color(0.72, 0.52, 0.34, 0.5)
const STONE := Color(0.66, 0.62, 0.58, 0.45)
const NIGHT := Color(0.3, 0.36, 0.55, 0.45)

## Welches Bild zu welcher Erweiterung gehört (App „Lindemann & Co.“)
const FOR_EXPANSION := {"terrace": "bank", "garden": "garten", "conservatory": "glashaus", "cottage": "haeuschen"}

@export var picture := "":
	set(value):
		picture = value
		queue_redraw()

var _rng := RandomNumberGenerator.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	var k := minf(size.x / FIELD.x, size.y / FIELD.y)
	draw_set_transform((size - FIELD * k) / 2.0, 0.0, Vector2.ONE * k)
	_rng.seed = hash(picture)
	match picture:
		"bank":
			_bench()
		"gasse":
			_alley()
		"garten":
			_garden()
		"glashaus":
			_conservatory()
		"glas":
			_jar()
		"haeuschen":
			_cottage()
		"spiegel":
			_mirror()
		"laternen":
			_lanterns()
		"feder":
			_quill()
		"postkarte_meer":
			_sea()
		"postkarte_tuch":
			_cloth()


# --- Pinsel und Feder ---

## Farbklecks: weiche, unregelmäßige Fläche, in zwei blassen Lagen (wie Aquarell).
func _wash(center: Vector2, radius: Vector2, color: Color) -> void:
	for layer in 2:
		var points := PackedVector2Array()
		var grow := 1.0 - 0.16 * layer
		for i in 26:
			var a := TAU * i / 26.0
			points.append(center + Vector2(cos(a) * radius.x, sin(a) * radius.y) * grow * _rng.randf_range(0.93, 1.06))
		draw_colored_polygon(points, Color(color, color.a * 0.55))


func _fill(points: Array, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points), color)


## Tintenlinie durch Punkte, etwas wackelig; width in Feld-Punkten.
func _ink(points: Array, width: float = 1.5, color: Color = INK) -> void:
	var line := PackedVector2Array()
	for i in points.size() - 1:
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		var steps := maxi(1, int(a.distance_to(b) / 7.0))
		for j in steps:
			line.append(a.lerp(b, float(j) / steps) + Vector2(_rng.randf_range(-0.35, 0.35), _rng.randf_range(-0.35, 0.35)))
	line.append(points[points.size() - 1])
	draw_polyline(line, color, width, true)


func _box(rect: Rect2, width: float = 1.5) -> void:
	_ink([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y), rect.position], width)


func _circle(center: Vector2, radius: Vector2, width: float = 1.5, from: float = 0.0, to: float = TAU) -> void:
	var points: Array = []
	for i in 25:
		var a := lerpf(from, to, i / 24.0)
		points.append(center + Vector2(cos(a) * radius.x, sin(a) * radius.y))
	draw_polyline(PackedVector2Array(points), INK, width, true)


func _grass(x0: float, x1: float, y: float) -> void:
	var x := x0
	while x < x1:
		_ink([Vector2(x, y), Vector2(x + _rng.randf_range(-2.0, 2.0), y - _rng.randf_range(3.0, 6.0))], 1.0, Color(LEAF, 0.95))
		x += _rng.randf_range(4.0, 9.0)


func _flower(p: Vector2, color: Color, height: float = 9.0) -> void:
	_ink([p, p + Vector2(0.6, -height)], 1.0, Color(LEAF, 1.0))
	SoftShapes.flower(self, p + Vector2(0.6, -height), 3.2, Color(color, 0.9), Color(0.98, 0.86, 0.5))


func _bird(p: Vector2, s: float = 4.0) -> void:
	_circle(p + Vector2(-s, 0.0), Vector2(s, s * 0.6), 1.2, PI * 1.05, PI * 1.95)
	_circle(p + Vector2(s, 0.0), Vector2(s, s * 0.6), 1.2, PI * 1.05, PI * 1.95)


# --- Bilder ---

## Grüne Bank neben einer Tür, Blumentopf daneben
func _bench() -> void:
	_wash(Vector2(96, 78), Vector2(62, 22), GREEN)
	_wash(Vector2(34, 60), Vector2(18, 40), Color(WOOD, 0.4))
	_box(Rect2(18, 22, 32, 82))
	_box(Rect2(23, 28, 22, 24), 1.1)
	_ink([Vector2(34, 28), Vector2(34, 52)], 1.0)
	draw_circle(Vector2(44, 66), 1.6, INK)
	for y: float in [56.0, 63.0, 70.0]:
		_ink([Vector2(70, y), Vector2(150, y)], 1.7)
	_ink([Vector2(64, 82), Vector2(156, 82)], 2.2)
	_ink([Vector2(64, 86), Vector2(156, 86)], 1.4)
	for x: float in [73.0, 147.0]:
		_ink([Vector2(x, 52), Vector2(x, 104)], 1.8)
	_ink([Vector2(88, 82), Vector2(88, 72), Vector2(106, 70), Vector2(106, 80), Vector2(88, 82)], 1.2)  # liegendes Buch
	_wash(Vector2(172, 94), Vector2(9, 10), ROSE)
	_ink([Vector2(164, 88), Vector2(167, 104), Vector2(177, 104), Vector2(180, 88), Vector2(164, 88)])
	for p: Vector2 in [Vector2(167, 88), Vector2(172, 88), Vector2(177, 88)]:
		_flower(p, ROSE, _rng.randf_range(9.0, 15.0))
	_ink([Vector2(8, 105), Vector2(192, 105)], 1.3)


## Schmale Gasse mit rundem Torbogen, dahinter Grün
func _alley() -> void:
	_wash(Vector2(100, 74), Vector2(24, 30), GREEN)
	_wash(Vector2(100, 52), Vector2(16, 12), YELLOW)
	_wash(Vector2(36, 62), Vector2(34, 46), STONE)
	_wash(Vector2(164, 62), Vector2(34, 46), Color(WOOD, 0.4))
	_ink([Vector2(62, 10), Vector2(62, 108)])
	_ink([Vector2(138, 10), Vector2(138, 108)])
	_circle(Vector2(100, 58), Vector2(27, 27), 1.8, PI, TAU)
	_circle(Vector2(100, 58), Vector2(38, 36), 1.6, PI, TAU)
	for i in 7:
		var a := PI + PI * (i + 0.5) / 7.0
		_ink([Vector2(100, 58) + Vector2(cos(a) * 27, sin(a) * 27), Vector2(100, 58) + Vector2(cos(a) * 38, sin(a) * 36)], 1.1)
	_ink([Vector2(73, 58), Vector2(73, 100)], 1.6)
	_ink([Vector2(127, 58), Vector2(127, 100)], 1.6)
	_ink([Vector2(82, 108), Vector2(92, 78)], 1.2)
	_ink([Vector2(118, 108), Vector2(108, 78)], 1.2)
	for p: Vector2 in [Vector2(90, 102), Vector2(106, 99), Vector2(98, 91), Vector2(103, 84)]:
		_circle(p, Vector2(5, 2.0), 1.0)
	for y: float in [26.0, 44.0, 62.0, 80.0, 96.0]:
		_ink([Vector2(10 + fmod(y, 9.0), y), Vector2(26 + fmod(y, 13.0), y)], 1.0)
		_ink([Vector2(152 + fmod(y, 11.0), y), Vector2(168 + fmod(y, 7.0), y)], 1.0)
	_flower(Vector2(80, 100), YELLOW, 8.0)
	_flower(Vector2(121, 101), ROSE, 10.0)


## Großer Baum mit Rundbank, Bach und kleine Brücke
func _garden() -> void:
	_wash(Vector2(62, 38), Vector2(44, 28), LEAF)
	_wash(Vector2(100, 94), Vector2(88, 16), GREEN)
	_wash(Vector2(150, 92), Vector2(30, 9), BLUE)
	_ink([Vector2(56, 60), Vector2(54, 88)], 2.0)
	_ink([Vector2(70, 60), Vector2(72, 88)], 2.0)
	for i in 9:
		var a := TAU * i / 9.0
		_circle(Vector2(62, 38) + Vector2(cos(a) * 34, sin(a) * 19), Vector2(13, 10), 1.3, a - 1.5, a + 1.5)
	_circle(Vector2(63, 86), Vector2(27, 6), 1.7)
	_circle(Vector2(63, 86), Vector2(17, 3.4), 1.2)
	for x: float in [38.0, 52.0, 74.0, 88.0]:
		_ink([Vector2(x, 88), Vector2(x, 97)], 1.5)
	_ink([Vector2(112, 88), Vector2(130, 94), Vector2(146, 90), Vector2(166, 96), Vector2(188, 90)], 1.3)
	_ink([Vector2(116, 98), Vector2(134, 104), Vector2(150, 100), Vector2(170, 106), Vector2(190, 100)], 1.3)
	_circle(Vector2(150, 96), Vector2(20, 13), 1.8, PI, TAU)
	_circle(Vector2(150, 82), Vector2(22, 12), 1.4, PI * 1.08, PI * 1.92)
	for x: float in [136.0, 150.0, 164.0]:
		_ink([Vector2(x, 72), Vector2(x, 85)], 1.2)
	_grass(14, 36, 106)
	_grass(92, 112, 108)
	_flower(Vector2(24, 104), ROSE)
	_flower(Vector2(104, 106), YELLOW)
	_bird(Vector2(128, 24))
	_bird(Vector2(146, 32), 3.0)


## Wintergarten mit Sprossen, innen ein Zitronenbäumchen, oben Sterne
func _conservatory() -> void:
	_wash(Vector2(100, 22), Vector2(86, 20), NIGHT)
	_wash(Vector2(100, 76), Vector2(60, 30), YELLOW)
	_ink([Vector2(36, 54), Vector2(64, 28), Vector2(136, 28), Vector2(164, 54), Vector2(36, 54)], 1.8)
	_box(Rect2(36, 54, 128, 50), 1.8)
	for x: float in [61.0, 87.0, 113.0, 139.0]:
		_ink([Vector2(x, 54), Vector2(x, 104)], 1.2)
		_ink([Vector2(100 + (x - 100) * 0.58, 28), Vector2(x, 54)], 1.1)
	_ink([Vector2(36, 72), Vector2(164, 72)], 1.1)
	_wash(Vector2(100, 78), Vector2(12, 11), LEAF)
	_circle(Vector2(100, 77), Vector2(11, 10), 1.4)
	_ink([Vector2(100, 87), Vector2(100, 96)], 1.6)
	_ink([Vector2(93, 96), Vector2(95, 104), Vector2(105, 104), Vector2(107, 96), Vector2(93, 96)], 1.4)
	draw_circle(Vector2(104, 80), 2.8, Color(YELLOW, 1.0))
	for p: Vector2 in [Vector2(22, 18), Vector2(48, 10), Vector2(82, 16), Vector2(120, 8), Vector2(154, 17), Vector2(182, 12)]:
		SoftShapes.star(self, p, 3.4, Color(0.95, 0.78, 0.4))
	_ink([Vector2(14, 105), Vector2(186, 105)], 1.3)


## Marmeladenglas voller Wörter
func _jar() -> void:
	_wash(Vector2(100, 70), Vector2(34, 36), Color(ROSE, 0.35))
	_ink([Vector2(74, 34), Vector2(70, 42), Vector2(70, 100), Vector2(76, 108), Vector2(124, 108), Vector2(130, 100), Vector2(130, 42),
		Vector2(126, 34)], 1.9)
	_box(Rect2(72, 22, 56, 12), 1.9)
	_fill([Vector2(73, 23), Vector2(127, 23), Vector2(127, 33), Vector2(73, 33)], Color(ROSE, 0.5))
	var font := preload("res://assets/ui/fonts/PatrickHand-Regular.woff2")
	var words := [["Seitenduft", Vector2(77, 98), -8.0], ["Flimmerglück", Vector2(74, 80), 6.0], ["oho", Vector2(104, 66), -14.0],
		["Dienstagstorte", Vector2(72, 60), -4.0]]
	var base := get_transform_for_draw()
	for word: Array in words:
		draw_set_transform_matrix(base * Transform2D(deg_to_rad(float(word[2])), word[1]))
		draw_string(font, Vector2.ZERO, String(word[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, INK)
	draw_set_transform_matrix(base)
	_ink([Vector2(144, 52), Vector2(156, 44)], 1.2)
	draw_string(font, Vector2(150, 40), "neu!", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, INK)
	SoftShapes.star(self, Vector2(52, 42), 4.0, Color(0.95, 0.78, 0.4))
	SoftShapes.star(self, Vector2(44, 78), 3.0, Color(0.95, 0.78, 0.4))


## Das Feld auf die Größe des Controls bringen (auch nach gedrehten Teilen wieder nötig).
func get_transform_for_draw() -> Transform2D:
	var k := minf(size.x / FIELD.x, size.y / FIELD.y)
	return Transform2D(0.0, Vector2.ONE * k, 0.0, (size - FIELD * k) / 2.0)


## Holzhäuschen mit schiefem Dach, Licht im Fenster, Veranda
func _cottage() -> void:
	_wash(Vector2(100, 46), Vector2(62, 22), Color(ROSE, 0.4))
	_wash(Vector2(100, 80), Vector2(48, 24), WOOD)
	_ink([Vector2(40, 56), Vector2(96, 18), Vector2(164, 60)], 2.2)
	_ink([Vector2(46, 60), Vector2(97, 25), Vector2(158, 64)], 1.2)
	_ink([Vector2(54, 56), Vector2(54, 104)], 1.7)
	_ink([Vector2(148, 58), Vector2(148, 104)], 1.7)
	for y: float in [66.0, 76.0, 86.0, 96.0]:
		_ink([Vector2(56, y), Vector2(70, y)], 0.9)
		_ink([Vector2(134, y), Vector2(146, y)], 0.9)
	_box(Rect2(88, 66, 20, 38), 1.6)
	draw_circle(Vector2(104, 86), 1.4, INK)
	for x: float in [72.0, 118.0]:
		_fill([Vector2(x, 68), Vector2(x + 13, 68), Vector2(x + 13, 84), Vector2(x, 84)], Color(YELLOW, 0.95))
		_box(Rect2(x, 68, 13, 16), 1.3)
		_ink([Vector2(x + 6.5, 68), Vector2(x + 6.5, 84)], 1.0)
	_box(Rect2(122, 22, 10, 18), 1.5)
	_ink([Vector2(127, 20), Vector2(131, 14), Vector2(126, 8), Vector2(131, 2)], 1.2, Color(INK, 0.5))
	_ink([Vector2(30, 105), Vector2(172, 105)], 1.6)
	_grass(14, 32, 106)
	_grass(172, 190, 106)
	_flower(Vector2(40, 104), ROSE)
	_flower(Vector2(162, 104), YELLOW)


## Standspiegel mit Bleistiftstrichen am Rahmen
func _mirror() -> void:
	_wash(Vector2(88, 58), Vector2(26, 42), BLUE)
	_box(Rect2(60, 12, 56, 92), 2.0)
	_box(Rect2(67, 19, 42, 78), 1.3)
	_ink([Vector2(52, 108), Vector2(60, 100)], 1.8)
	_ink([Vector2(124, 108), Vector2(116, 100)], 1.8)
	_ink([Vector2(76, 84), Vector2(96, 34)], 1.0, Color(1, 1, 1, 0.8))
	_ink([Vector2(84, 88), Vector2(100, 46)], 1.0, Color(1, 1, 1, 0.8))
	var font := preload("res://assets/ui/fonts/PatrickHand-Regular.woff2")
	var marks := [["Bruno, 5", 92.0], ["Violetta, 6", 80.0], ["Amber, 6", 70.0], ["Hilde, 7", 59.0], ["Bruno, 9", 44.0], ["Hilde, 9", 31.0]]
	for mark: Array in marks:
		var y := float(mark[1])
		_ink([Vector2(111, y), Vector2(124, y)], 1.4)
		draw_string(font, Vector2(127, y + 3.0), String(mark[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, INK)
	SoftShapes.heart(self, Vector2(168, 56), 4.0, Color(0.84, 0.47, 0.47, 0.9))


## Viele Laternen im Dunkeln
func _lanterns() -> void:
	_wash(Vector2(100, 52), Vector2(92, 46), NIGHT)
	var places := [Vector2(34, 74), Vector2(62, 60), Vector2(92, 78), Vector2(122, 58), Vector2(150, 76), Vector2(174, 62)]
	for p: Vector2 in places:
		_wash(p + Vector2(0, 6), Vector2(17, 17), YELLOW)
		_circle(p + Vector2(0, -7), Vector2(5, 6), 1.2, PI, TAU)
		_ink([p + Vector2(-6, -6), p + Vector2(6, -6)], 1.8)
		_box(Rect2(p + Vector2(-5, -5), Vector2(10, 16)), 1.4)
		_ink([p + Vector2(-7, 12), p + Vector2(7, 12)], 1.8)
		_fill([p + Vector2(0, -2), p + Vector2(2.6, 4), p + Vector2(0, 8), p + Vector2(-2.6, 4)], Color(0.98, 0.7, 0.3, 0.95))
	for p: Vector2 in [Vector2(24, 20), Vector2(70, 14), Vector2(112, 22), Vector2(150, 12), Vector2(182, 26)]:
		SoftShapes.star(self, p, 3.0, Color(0.98, 0.88, 0.6))
	_grass(16, 186, 110)


## Schreibfeder und Tintenfass
func _quill() -> void:
	_wash(Vector2(120, 46), Vector2(30, 34), BLUE)
	_ink([Vector2(84, 104), Vector2(104, 70), Vector2(140, 14)], 1.6)
	_ink([Vector2(102, 72), Vector2(98, 50), Vector2(116, 24), Vector2(141, 12), Vector2(142, 34), Vector2(128, 58), Vector2(102, 72)], 1.6)
	for i in 5:
		var p := Vector2(104, 70).lerp(Vector2(138, 18), 0.12 + i * 0.17)
		_ink([p, p + Vector2(-9, -5)], 0.9)
		_ink([p, p + Vector2(9, 3)], 0.9)
	_wash(Vector2(48, 92), Vector2(16, 12), NIGHT)
	_box(Rect2(34, 80, 28, 24), 1.7)
	_box(Rect2(41, 72, 14, 8), 1.5)
	_ink([Vector2(80, 106), Vector2(100, 108), Vector2(124, 104), Vector2(160, 107)], 1.3, Color(INK, 0.6))


## Meer mit Leuchtturm und Möwen (Postkarte)
func _sea() -> void:
	_wash(Vector2(100, 34), Vector2(92, 26), YELLOW)
	_wash(Vector2(100, 88), Vector2(94, 24), BLUE)
	_ink([Vector2(142, 78), Vector2(147, 26), Vector2(163, 26), Vector2(168, 78)], 1.8)
	_fill([Vector2(145.5, 42), Vector2(164.5, 42), Vector2(165.5, 54), Vector2(144.5, 54)], Color(0.82, 0.35, 0.32, 0.7))
	_box(Rect2(148, 16, 14, 10), 1.5)
	_ink([Vector2(146, 16), Vector2(155, 8), Vector2(164, 16)], 1.6)
	_ink([Vector2(126, 80), Vector2(142, 74), Vector2(172, 76), Vector2(190, 84)], 1.6)
	for y: float in [84.0, 93.0, 102.0]:
		var line: Array = []
		for i in 15:
			line.append(Vector2(14 + i * 12.5, y + sin(i * 1.6 + y) * 2.0))
		_ink(line, 1.1)
	_ink([Vector2(46, 82), Vector2(52, 90), Vector2(80, 90), Vector2(86, 82), Vector2(46, 82)], 1.6)
	_ink([Vector2(66, 82), Vector2(66, 52), Vector2(84, 78), Vector2(66, 78)], 1.4)
	for p: Vector2 in [Vector2(36, 28), Vector2(64, 18), Vector2(102, 32), Vector2(120, 16)]:
		_bird(p, 4.5)


## Verhängter Spiegel, das Tuch rutscht herunter (Postkarte)
func _cloth() -> void:
	_wash(Vector2(104, 60), Vector2(34, 42), Color(0.92, 0.84, 0.66, 0.6))
	_ink([Vector2(74, 104), Vector2(74, 20), Vector2(126, 20), Vector2(126, 104)], 1.8)
	_circle(Vector2(100, 20), Vector2(20, 9), 1.6, PI, TAU)
	_ink([Vector2(68, 24), Vector2(86, 32), Vector2(104, 26), Vector2(122, 40), Vector2(134, 34), Vector2(138, 78), Vector2(130, 92),
		Vector2(120, 84), Vector2(108, 96), Vector2(96, 86), Vector2(82, 96), Vector2(70, 86), Vector2(68, 24)], 1.7)
	for x: float in [82.0, 98.0, 114.0]:
		_ink([Vector2(x, 34), Vector2(x - 3, 58), Vector2(x + 2, 84)], 1.0)
	_ink([Vector2(60, 108), Vector2(140, 108)], 1.4)
	SoftShapes.star(self, Vector2(48, 34), 3.6, Color(0.95, 0.78, 0.4))
	SoftShapes.star(self, Vector2(156, 52), 3.0, Color(0.95, 0.78, 0.4))
	_bird(Vector2(166, 22), 3.6)
