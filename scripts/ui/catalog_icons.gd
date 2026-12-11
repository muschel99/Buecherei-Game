class_name CatalogIcons
extends RefCounted
## Gezeichnete Symbole für Kategorien und Unterkategorien (Filter in Shop und Gestaltungsmodus).
##
## Jedes Symbol ist eine kleine Strichzeichnung auf einem 24er-Raster (wie die Symbole der
## Tablet-Knöpfe). Schlüssel: Unterkategorie-ids aus FurnitureData.SUBCATEGORIES (z. B.
## "armchair"), Kategorien als "cat_<name>" (siehe category_key), Oberflächen "surf_wall",
## "surf_floor", "surf_ceiling" sowie "all" (alles) und "neutral" (stilneutral).
## Unbekannte Schlüssel zeigen den ersten Buchstaben – eine neue Unterkategorie funktioniert also
## sofort, ein eigenes Symbol kann man hier nachträglich ergänzen (Funktion in draw()).

const CATEGORY_KEYS := {
	FurnitureData.Category.SHELF: "cat_shelf",
	FurnitureData.Category.SEATING: "cat_seating",
	FurnitureData.Category.TABLE: "cat_table",
	FurnitureData.Category.COUNTER: "cat_counter",
	FurnitureData.Category.LIGHTING: "cat_lighting",
	FurnitureData.Category.DECO: "cat_deco",
	FurnitureData.Category.DIVIDER: "cat_divider",
	FurnitureData.Category.OUTDOOR: "cat_outdoor",
}

const SURFACE_KEYS := {
	SurfaceData.Kind.WALL: "surf_wall",
	SurfaceData.Kind.FLOOR: "surf_floor",
	SurfaceData.Kind.CEILING: "surf_ceiling",
}


static func category_key(category: FurnitureData.Category) -> String:
	return CATEGORY_KEYS.get(category, "all")


static func surface_key(kind: SurfaceData.Kind) -> String:
	return SURFACE_KEYS.get(kind, "all")


## Zeichnet das Symbol key in das Quadrat rect (Strichstärke passt sich der Größe an).
static func draw(canvas: CanvasItem, key: String, rect: Rect2, color: Color) -> void:
	var p := _Pen.new(canvas, rect, color)
	match key:
		"all":
			for x in [5.0, 13.0]:
				for y in [5.0, 13.0]:
					p.rect(x, y, 6, 6)
		"neutral":
			p.circle(12, 12, 6.5)
		"cat_shelf", "bookshelf":
			p.rect(5, 3, 14, 18)
			p.line(5, 9, 19, 9)
			p.line(5, 15, 19, 15)
			for x in [8.0, 10.0, 12.5]:
				p.line(x, 9, x, 5.5 if x != 10.0 else 6.5)
			p.line(15.5, 15, 17, 11)
			for x in [8.0, 10.0]:
				p.line(x, 15, x, 11.5)
		"deco_shelf":
			p.rect(5, 3, 14, 18)
			p.line(5, 9, 19, 9)
			p.line(5, 15, 19, 15)
			p.circle(10, 7, 1.6)
			p.poly([[14, 9], [15.5, 5.5], [17, 9]])
			p.circle(12, 13, 1.8)
		"wall_shelf":
			p.line(3, 13, 21, 13)
			p.poly([[6, 13], [6, 17], [9, 13]])
			p.poly([[18, 13], [18, 17], [15, 13]])
			p.rect(7, 7, 2.5, 6)
			p.rect(10, 8, 2.5, 5)
			p.circle(16, 11, 1.8)
		"display_case":
			p.rect(6, 3, 12, 18)
			p.line(6, 12, 18, 12)
			p.line(9, 5.5, 11, 3.5)
			p.line(9, 9, 14, 4)
			p.line(9, 18, 13, 14)
		"cabinet":
			p.rect(4, 5, 16, 13)
			p.line(12, 5, 12, 18)
			p.circle(10.5, 11.5, 0.8, true)
			p.circle(13.5, 11.5, 0.8, true)
			p.line(6, 18, 6, 20.5)
			p.line(18, 18, 18, 20.5)
		"cat_seating", "armchair":
			p.poly([[7, 12], [7, 6], [9, 4], [15, 4], [17, 6], [17, 12]])
			p.rect(4, 11, 3, 6)
			p.rect(17, 11, 3, 6)
			p.line(7, 14, 17, 14)
			p.line(5.5, 17, 5.5, 20)
			p.line(18.5, 17, 18.5, 20)
		"sofa":
			p.poly([[5, 12], [5, 7], [19, 7], [19, 12]])
			p.line(12, 7, 12, 14)
			p.rect(2, 11, 3, 6)
			p.rect(19, 11, 3, 6)
			p.line(5, 14, 19, 14)
			p.line(3.5, 17, 3.5, 19.5)
			p.line(20.5, 17, 20.5, 19.5)
		"chair":
			p.line(8, 3, 8, 20)
			p.line(8, 12, 17, 12)
			p.line(17, 12, 17, 20)
			p.line(8, 6, 11, 6)
		"stool":
			p.ellipse(12, 7, 7, 2.5)
			p.line(7, 8.5, 5.5, 20)
			p.line(17, 8.5, 18.5, 20)
			p.line(12, 9.5, 12, 20)
			p.line(7, 15, 17, 15)
		"cat_table", "side_table":
			p.ellipse(12, 7, 7.5, 2.5)
			p.line(12, 9.5, 12, 18)
			p.line(8, 20, 12, 18)
			p.line(16, 20, 12, 18)
		"coffee_table":
			p.line(3, 12, 21, 12)
			p.line(4, 14, 20, 14)
			p.line(5, 14, 5, 18)
			p.line(19, 14, 19, 18)
		"desk":
			p.line(3, 8, 21, 8)
			p.line(4, 8, 4, 20)
			p.rect(13, 8, 7, 12)
			p.line(13, 14, 20, 14)
			p.circle(16.5, 11, 0.8, true)
			p.circle(16.5, 17, 0.8, true)
		"dining_table":
			p.line(2, 9, 22, 9)
			p.line(3, 11, 21, 11)
			p.line(4.5, 11, 4.5, 20)
			p.line(19.5, 11, 19.5, 20)
		"cat_counter":
			p.line(3, 9, 21, 9)
			p.rect(4, 9, 16, 11)
			p.line(4, 13, 20, 13)
			p.rect(14, 4, 5, 5)
		"cat_lighting", "table_lamp":
			p.poly([[8, 4], [16, 4], [18.5, 11], [5.5, 11]], true)
			p.line(12, 11, 12, 18)
			p.ellipse(12, 19, 4.5, 1.5)
		"floor_lamp":
			p.poly([[9, 2.5], [15, 2.5], [17, 8], [7, 8]], true)
			p.line(12, 8, 12, 20)
			p.ellipse(12, 20.5, 4, 1.2)
		"ceiling_lamp":
			p.line(12, 2, 12, 9)
			p.arc(12, 15, 6, PI, TAU)
			p.line(6, 15, 18, 15)
			p.circle(12, 17.5, 1.5)
		"wall_lamp":
			p.line(4, 4, 4, 20)
			p.line(4, 14, 10, 14)
			p.line(10, 14, 12, 9)
			p.poly([[9.5, 4], [15.5, 4], [17.5, 10], [7.5, 10]], true)
		"fairy_lights":
			# Lichterkette: zwei Bögen zwischen drei Haken, kleine Birnchen daran
			p.poly([[3, 5], [6, 9.5], [10, 11.5], [12, 5]])
			p.poly([[12, 5], [15, 11.5], [19, 9.5], [21, 5]])
			for bulb: Vector2 in [Vector2(6, 9.5), Vector2(10, 11.5), Vector2(15, 11.5), Vector2(19, 9.5)]:
				p.poly([[bulb.x, bulb.y], [bulb.x + 1.6, bulb.y + 3], [bulb.x, bulb.y + 4.6], [bulb.x - 1.6, bulb.y + 3]], true)
			p.circle(3, 5, 1)
			p.circle(12, 5, 1)
			p.circle(21, 5, 1)
		"candle":
			p.rect(9, 11, 6, 9)
			p.line(12, 11, 12, 9)
			p.poly([[12, 3], [14.5, 7.5], [12, 9], [9.5, 7.5]], true)
		"fireplace":
			# Kamin: Sims, zwei Wangen, Öffnung mit Flamme
			p.line(3, 6, 21, 6)
			p.rect(5, 6, 14, 14)
			p.rect(9, 11, 6, 9)
			p.poly([[12, 13], [14, 17], [12, 19], [10, 17]], true)
		"switch":
			p.rect(6, 4, 12, 16)
			p.rect(10, 7, 4, 7)
			p.line(10, 10.5, 14, 10.5)
		# Draußen (seit „Draußen gestalten“): Sonne über einem Busch im Topf
		"cat_outdoor":
			p.circle(17.5, 6, 3)
			p.line(17.5, 1, 17.5, 1.8)
			p.line(22.5, 6, 21.7, 6)
			p.line(21, 2.5, 20.4, 3.1)
			p.poly([[5, 15], [15, 15], [13.8, 21], [6.2, 21]], true)
			p.circle(10, 11, 4.5)
		"outdoor_seat":
			# Parkbank: Lehne, Sitz, Beine
			p.line(4, 7, 20, 7)
			p.line(4, 10, 20, 10)
			p.line(3, 14, 21, 14)
			p.line(5, 7, 5, 20)
			p.line(19, 7, 19, 20)
		"outdoor_table":
			# Bistrotisch mit Fuß
			p.ellipse(12, 8, 7.5, 2.5)
			p.line(12, 10.5, 12, 19)
			p.line(8, 20, 16, 20)
		"outdoor_plant":
			p.poly([[6, 14], [18, 14], [16.5, 21], [7.5, 21]], true)
			p.circle(12, 9, 5)
			p.circle(8, 11, 2.5)
			p.circle(16, 11, 2.5)
		"outdoor_sign":
			# Kreidetafel-Aufsteller (von der Seite ein A)
			p.poly([[7, 21], [10, 3], [14, 3], [17, 21]])
			p.rect(9.5, 6, 5, 7)
			p.line(8, 16, 16, 16)
		"outdoor_shelf":
			# Bücherwagen mit Rollen
			p.rect(4, 6, 16, 11)
			p.line(4, 11.5, 20, 11.5)
			for x in [7.0, 9.0, 11.5, 14.0]:
				p.line(x, 11.5, x, 8)
			p.circle(7, 19.5, 1.6)
			p.circle(17, 19.5, 1.6)
		"outdoor_light":
			# Laterne mit Ring
			p.circle(12, 3.5, 1.5)
			p.poly([[8, 7], [16, 7], [12, 5]], true)
			p.rect(8.5, 7, 7, 10)
			p.line(8, 17, 16, 17)
			p.poly([[12, 10], [13.3, 12.5], [12, 14], [10.7, 12.5]], true)
		"outdoor_deco":
			# kleines Herz an einem Stab (Gartenstecker)
			p.poly([[12, 13], [7, 8], [7.5, 4.5], [10.5, 4], [12, 6], [13.5, 4], [16.5, 4.5], [17, 8]], true)
			p.line(12, 13, 12, 21)
		"cat_deco", "plant":
			p.poly([[7, 14], [17, 14], [15.5, 21], [8.5, 21]], true)
			p.leaf(12, 14, 12, 3.5, 2.6)
			p.leaf(12, 14, 6, 6.5, 2.4)
			p.leaf(12, 14, 18, 6.5, 2.4)
		"vase":
			p.poly([[9, 21], [8, 15], [10, 11], [10, 9], [14, 9], [14, 11], [16, 15], [15, 21]], true)
			p.line(12, 9, 11, 4)
			p.line(12, 9, 14, 5)
			p.circle(10.5, 3.5, 1.4)
			p.circle(14.8, 4.2, 1.4)
		"tableware":
			p.poly([[5, 11], [5, 16], [7, 19], [13, 19], [15, 16], [15, 11]], true)
			p.arc(17, 14, 2.5, -PI / 2, PI / 2)
			p.ellipse(10, 20.5, 7, 1)
			p.line(8, 8, 9, 5)
			p.line(11, 8, 12, 5)
		"rug":
			p.rect(5, 7, 14, 10)
			p.rect(7.5, 9.5, 9, 5)
			for y in [8.0, 10.5, 13.0, 15.5]:
				p.line(2.5, y, 5, y)
				p.line(19, y, 21.5, y)
		"picture":
			p.rect(3.5, 5, 17, 14)
			p.poly([[5.5, 17], [10, 11], [13, 14], [15.5, 11.5], [18.5, 17]])
			p.circle(16, 8.5, 1.5)
		"figure":
			p.circle(12, 6.5, 3.2)
			p.arc(12, 16, 6, PI, TAU)
			p.line(6, 16, 18, 16)
			p.rect(8, 16, 8, 4.5)
		"textile":
			p.poly([[5, 6], [12, 7.5], [19, 6], [17.5, 12], [19, 18], [12, 16.5], [5, 18], [6.5, 12]], true)
			p.circle(12, 12, 1.2, true)
		"storage":
			p.poly([[4, 10], [20, 10], [18, 20], [6, 20]], true)
			p.line(5, 13.5, 19, 13.5)
			p.line(5.5, 17, 18.5, 17)
			p.arc(12, 10, 5, PI, TAU)
		"books":
			p.rect(4, 15, 16, 4)
			p.rect(6, 11, 13, 4)
			p.rect(5, 7, 12, 4)
		"pet":
			# Körbchen mit zwei Katzenohren darüber
			p.poly([[3, 13], [21, 13], [19, 20], [5, 20]], true)
			p.arc(12, 13, 9, PI, TAU)
			p.poly([[8, 9], [9.5, 4.5], [11, 8]], true)
			p.poly([[13, 8], [14.5, 4.5], [16, 9]], true)
		"bookend":
			p.poly([[5, 4], [5, 20], [11, 20]])
			p.poly([[9, 19], [14, 6], [17.5, 7.5], [12.5, 20.5]], true)
		"cat_divider":
			p.poly([[3, 6], [8.5, 4], [8.5, 20], [3, 18]], true)
			p.poly([[8.5, 4], [15.5, 6], [15.5, 18], [8.5, 20]], true)
			p.poly([[15.5, 6], [21, 4], [21, 20], [15.5, 18]], true)
		"surf_wall":
			p.rect(4, 4, 13, 6)
			p.line(17, 7, 20, 7)
			p.line(20, 7, 20, 12)
			p.line(20, 12, 12, 12)
			p.line(12, 12, 12, 15)
			p.rect(10.5, 15, 3, 6)
		"surf_floor":
			p.poly([[7, 7], [17, 7], [21, 18], [3, 18]], true)
			p.line(10.3, 7, 9, 18)
			p.line(13.6, 7, 15, 18)
			p.line(5, 12.5, 19, 12.5)
		"surf_ceiling":
			p.poly([[3, 5], [21, 5], [17, 13], [7, 13]], true)
			p.line(9, 5, 10, 13)
			p.line(15, 5, 14, 13)
			p.line(12, 13, 12, 16)
			p.arc(12, 19.5, 3.2, PI, TAU)
			p.line(8.8, 19.5, 15.2, 19.5)
		# Reiter der App „Fassade“ (seit Etappe 6b)
		"fac_ground":
			p.rect(3, 6, 18, 15)
			p.line(3, 10, 21, 10)
			p.rect(5.5, 12.5, 6, 5.5)
			p.rect(14, 12.5, 4.5, 8.5)
		"fac_upper":
			p.rect(6.5, 3.5, 11, 15)
			p.line(12, 3.5, 12, 18.5)
			p.line(6.5, 11, 17.5, 11)
			p.line(4.5, 20.5, 19.5, 20.5)
		"fac_awning":
			p.line(4, 6, 20, 6)
			p.poly([[4, 6], [2.5, 14], [21.5, 14], [20, 6]])
			for x in [4.875, 9.625, 14.375, 19.125]:
				p.arc(x, 14, 2.375, 0.0, PI)
			p.line(9, 6, 8.2, 14)
			p.line(15, 6, 15.8, 14)
		"fac_plants":
			p.rect(4, 15, 16, 5.5)
			p.circle(8, 10.5, 2.3)
			p.circle(12, 7.5, 2.3)
			p.circle(16, 10.5, 2.3)
			p.line(12, 9.8, 12, 15)
			p.line(8, 12.8, 9.5, 15)
			p.line(16, 12.8, 14.5, 15)
		"fac_wall":
			for row in 4:
				var y := 5.0 + row * 3.6
				p.line(3, y, 21, y)
				var off := 0.0 if row % 2 == 0 else 3.0
				for x in [6.0, 12.0, 18.0]:
					p.line(x + off - 3.0, y, x + off - 3.0, y + 3.6)
			p.line(3, 19.4, 21, 19.4)
		"fac_door":
			p.poly([[7, 21], [7, 9], [8, 6], [12, 4.5], [16, 6], [17, 9], [17, 21]])
			p.line(4, 21, 20, 21)
			p.circle(14.5, 13.5, 0.9, true)
		"fac_conservatory":
			# Glasanbau: Walmdach mit Spitze, Wand mit Pfosten und Oberlicht-Bögen
			p.poly([[3, 11], [8, 6], [16, 6], [21, 11]], true)
			p.line(12, 6, 12, 3)
			p.rect(4, 11, 16, 10)
			p.line(4, 14, 20, 14)
			for x in [9.33, 14.67]:
				p.line(x, 11, x, 21)
			for x in [6.67, 12.0, 17.33]:
				p.arc(x, 14, 2.0, PI, TAU)
		"fac_slot":
			p.rect(4, 5, 16, 14)
			p.rect(7.5, 9, 9, 2.6)
			p.line(8.5, 15, 15.5, 15)
		_:
			# Unbekannt: der erste Buchstabe in einem Kreis
			p.circle(12, 12, 8)
			var font := ThemeDB.fallback_font
			var size := int(rect.size.y * 0.45)
			var letter := key.substr(0, 1).to_upper()
			var width := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			canvas.draw_string(font, rect.get_center() + Vector2(-width / 2.0, size * 0.36), letter,
				HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


## Kleiner Zeichenstift: rechnet Raster-Koordinaten (0–24) in das Ziel-Quadrat um.
class _Pen:
	var canvas: CanvasItem
	var origin: Vector2
	var unit: float
	var color: Color
	var width: float

	func _init(target: CanvasItem, rect: Rect2, line_color: Color) -> void:
		canvas = target
		var side := minf(rect.size.x, rect.size.y)
		origin = rect.position + (rect.size - Vector2(side, side)) / 2.0
		unit = side / 24.0
		color = line_color
		width = maxf(1.2, unit * 1.5)

	func at(x: float, y: float) -> Vector2:
		return origin + Vector2(x, y) * unit

	func line(x0: float, y0: float, x1: float, y1: float) -> void:
		canvas.draw_line(at(x0, y0), at(x1, y1), color, width, true)

	func rect(x: float, y: float, w: float, h: float) -> void:
		poly([[x, y], [x + w, y], [x + w, y + h], [x, y + h]], true)

	func poly(points: Array, closed: bool = false) -> void:
		var line_points := PackedVector2Array()
		for point in points:
			line_points.append(at(point[0], point[1]))
		if closed:
			line_points.append(line_points[0])
		canvas.draw_polyline(line_points, color, width, true)

	func circle(x: float, y: float, r: float, filled: bool = false) -> void:
		if filled:
			canvas.draw_circle(at(x, y), r * unit, color)
		else:
			canvas.draw_arc(at(x, y), r * unit, 0.0, TAU, 32, color, width, true)

	func arc(x: float, y: float, r: float, from: float, to: float) -> void:
		canvas.draw_arc(at(x, y), r * unit, from, to, 20, color, width, true)

	func ellipse(x: float, y: float, rx: float, ry: float) -> void:
		var points := PackedVector2Array()
		for i in 25:
			var a := TAU * i / 24.0
			points.append(at(x + cos(a) * rx, y + sin(a) * ry))
		canvas.draw_polyline(points, color, width, true)

	## Ein Blatt vom Stiel (x0, y0) bis zur Spitze (x1, y1), Breite w.
	func leaf(x0: float, y0: float, x1: float, y1: float, w: float) -> void:
		var a := Vector2(x0, y0)
		var b := Vector2(x1, y1)
		var side := (b - a).orthogonal().normalized() * w
		var points := PackedVector2Array()
		for i in 13:
			var t := i / 12.0
			var bulge := sin(t * PI)
			var q := a.lerp(b, t) + side * bulge
			points.append(at(q.x, q.y))
		for i in range(11, -1, -1):
			var t := i / 12.0
			var bulge := sin(t * PI)
			var q := a.lerp(b, t) - side * bulge
			points.append(at(q.x, q.y))
		canvas.draw_polyline(points, color, width, true)
