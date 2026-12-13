class_name StoryBookView
extends CanvasLayer
## Das aufgeschlagene „Buch der Torgasse“ (E „Lesen“ am Buch auf der Werkbank, StoryBook): links ein kleines Tuschebild
## (TorgasseDrawing), rechts die Geschichte in Handschrift. Ganz vorn die Titelseite. Wo eine Seite fehlt, ist kein Papier: Man
## sieht den roten Einband dahinter und im Falz die ausgerissenen Reste, auf dem Rot steht „Hier fehlt Seite …“ (Wunsch der
## Entwicklerin). Blättern mit den Pfeilen neben dem Buch, Esc schließt. Texte: data/story/pages.txt.
## Einzelblatt (z. B. die Striche am Spiegel, "_striche"): StoryBookView.open(spielfigur, kennung) – ohne Blättern.

const BOOK := Vector2(1180.0, 700.0)
const LEATHER := Color(0.42, 0.14, 0.14)
const LEATHER_DARK := Color(0.3, 0.09, 0.1)
const PAPER := Color(0.975, 0.945, 0.87)
const PAPER_SHADE := Color(0.86, 0.79, 0.66)
const INK := Color(0.3, 0.21, 0.17)
const INK_SOFT := Color(0.52, 0.41, 0.33)
const GOLD := Color(0.78, 0.6, 0.28)
## Innenseite des Einbands (wo Seiten fehlen) und die helle Schrift darauf
const LINING := Color(0.56, 0.17, 0.17)
const CHALK := Color(0.97, 0.88, 0.74)
const SCRIPT_FONT := preload("res://assets/ui/fonts/GreatVibes-Regular.woff2")
const TITLE_FONT := preload("res://assets/ui/fonts/Caveat-Bold.woff2")
const HAND_FONT := preload("res://assets/ui/fonts/PatrickHand-Regular.woff2")
const TURN_TIME := 0.3

static var current: StoryBookView

var _player: Node3D
var _single := ""
var _page := 0  # 0 = Titelseite, danach die Seiten in der Reihenfolge der Datei
var _pages: Array[Dictionary] = []
var _shade: ColorRect
var _spread: Spread
var _left: Control
var _right: VBoxContainer
var _drawing: TorgasseDrawing
var _prev: TabletIconButton
var _next: TabletIconButton
var _dots: Dots
var _tween: Tween
var _closing := false


static func open(player: Node3D, single: String = "") -> void:
	if current and is_instance_valid(current):
		return
	var view := StoryBookView.new()
	view._player = player
	view._single = single
	player.get_tree().root.add_child(view)
	current = view


func _ready() -> void:
	layer = 40
	_pages = Story.all_pages()
	MenuStack.open(self)
	if _player:
		_player.set("movement_enabled", false)
		_player.set("interaction_enabled", false)
		_player.set("look_locked", true)
	_build()
	if not Story.unread.is_empty():
		_page = _index_of(Story.unread[0])
	_show_page()
	Audio.play("books/page", -5.0, Audio.vary(0.05))
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_spread.scale = Vector2.ONE * 0.92
	_spread.modulate.a = 0.0
	_shade.modulate.a = 0.0
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_spread, "scale", Vector2.ONE, 0.35)
	tween.tween_property(_spread, "modulate:a", 1.0, 0.2)
	tween.tween_property(_shade, "modulate:a", 1.0, 0.25)


func _exit_tree() -> void:
	MenuStack.close(self)
	if current == self:
		current = null


func restore_mouse_mode() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close_from_escape() -> void:
	if _closing:
		return
	_closing = true
	MenuStack.close(self)
	if _player and is_instance_valid(_player):
		_player.set("movement_enabled", true)
		_player.set("interaction_enabled", true)
		_player.set("look_locked", false)
	MenuStack.restore_mouse_mode()
	Audio.play("books/page", -9.0, 0.9)
	var tween := create_tween().set_parallel()
	tween.tween_property(_spread, "modulate:a", 0.0, 0.18)
	tween.tween_property(_shade, "modulate:a", 0.0, 0.18)
	tween.chain().tween_callback(queue_free)


func _index_of(id: String) -> int:
	for i in _pages.size():
		if _pages[i].id == id:
			return i + 1
	return 0


func _turn(step: int) -> void:
	var target := clampi(_page + step, 0, _pages.size())
	if target == _page or _closing:
		return
	_page = target
	Audio.play("books/page", -6.0, Audio.vary(0.08))
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_spread.content, "modulate:a", 0.0, TURN_TIME / 2.0)
	_tween.tween_callback(_show_page)
	_tween.tween_property(_spread.content, "modulate:a", 1.0, TURN_TIME / 2.0)


# --- Aufbau ---

func _build() -> void:
	_shade = ColorRect.new()
	_shade.color = Color(0.12, 0.07, 0.04, 0.55)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_shade)
	_spread = Spread.new()
	_spread.set_anchors_preset(Control.PRESET_CENTER)
	_spread.offset_left = -BOOK.x / 2.0
	_spread.offset_right = BOOK.x / 2.0
	_spread.offset_top = -BOOK.y / 2.0 - 14.0
	_spread.offset_bottom = BOOK.y / 2.0 - 14.0
	_spread.pivot_offset = BOOK / 2.0
	_spread.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_spread)
	_spread.content = Control.new()
	_spread.content.set_anchors_preset(Control.PRESET_FULL_RECT)
	_spread.content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_spread.add_child(_spread.content)
	_left = Control.new()
	_place(_left, 0.0, 0.5, 70.0, -52.0, 62.0, -62.0)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_place(scroll, 0.5, 1.0, 54.0, -62.0, 58.0, -58.0)
	_right = VBoxContainer.new()
	_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right.add_theme_constant_override("separation", 14)
	scroll.add_child(_right)
	_prev = _arrow(TabletIconButton.Icon.BACK, -BOOK.x / 2.0 - 78.0, -1)
	_next = _arrow(TabletIconButton.Icon.NEXT, BOOK.x / 2.0 + 22.0, 1)
	_dots = Dots.new()
	_dots.anchor_left = 0.5
	_dots.anchor_right = 0.5
	_dots.anchor_top = 0.5
	_dots.anchor_bottom = 0.5
	_dots.offset_left = -260
	_dots.offset_right = 260
	_dots.offset_top = BOOK.y / 2.0 + 10.0
	_dots.offset_bottom = BOOK.y / 2.0 + 34.0
	_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dots)
	for node: Control in [_prev, _next, _dots]:
		node.visible = _single.is_empty()


func _place(node: Control, from: float, to: float, left: float, right: float, top: float, bottom: float) -> void:
	node.anchor_left = from
	node.anchor_right = to
	node.anchor_bottom = 1.0
	node.offset_left = left
	node.offset_right = right
	node.offset_top = top
	node.offset_bottom = bottom
	node.mouse_filter = Control.MOUSE_FILTER_PASS if node is ScrollContainer else Control.MOUSE_FILTER_IGNORE
	_spread.content.add_child(node)


func _arrow(icon: TabletIconButton.Icon, x: float, step: int) -> TabletIconButton:
	var button := TabletIconButton.new()
	button.icon_kind = icon
	button.set_colors(Color(0.97, 0.92, 0.82), Color(0.98, 0.78, 0.5))
	button.anchor_left = 0.5
	button.anchor_right = 0.5
	button.anchor_top = 0.5
	button.anchor_bottom = 0.5
	button.offset_left = x
	button.offset_right = x + 56.0
	button.offset_top = -42.0
	button.offset_bottom = 14.0
	button.pressed.connect(_turn.bind(step))
	add_child(button)
	return button


# --- Seiten ---

func _show_page() -> void:
	for child in _left.get_children() + _right.get_children():
		child.queue_free()
	_prev.disabled = _page <= 0
	_next.disabled = _page >= _pages.size()
	_dots.show_state(_pages, _page)
	_spread.postcard = false
	_spread.missing = false
	if _single.is_empty() and _page == 0:
		_title_page()
	else:
		var id: String = _single if not _single.is_empty() else String(_pages[_page - 1].id)
		if _single.is_empty() and not Story.pages.has(id):
			_missing_page()
		else:
			_story_page(Story.page_text(id))
			Story.mark_read(id)
	_spread.queue_redraw()


func _title_page() -> void:
	_picture("feder", Vector2(-0.06, 0.2), Vector2(1.06, 0.76))
	_add_text("Das Buch\nder Torgasse", SCRIPT_FONT, 62, INK, HORIZONTAL_ALIGNMENT_CENTER, 70)
	_add_text("gebunden von Heinrich Quast", HAND_FONT, 24, INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	_add_text("„Wer nach mir kommt, soll nicht nur ein Haus bekommen. Sondern Nachbarn.“", TITLE_FONT, 33, INK,
		HORIZONTAL_ALIGNMENT_CENTER, 46)
	var count := 0
	for page in _pages:
		count += 1 if Story.pages.has(page.id) else 0
	_add_text("%d von %d Seiten" % [count, _pages.size()], HAND_FONT, 23, GOLD.darkened(0.15), HORIZONTAL_ALIGNMENT_CENTER, 40)


func _story_page(page: Dictionary) -> void:
	var card := String(page.picture).begins_with("postkarte")
	_spread.postcard = card
	_picture(String(page.picture), Vector2(0.0, 0.14), Vector2(1.0, 0.74))
	var from := Label.new()
	from.text = String(page.from)
	from.add_theme_font_override("font", HAND_FONT)
	from.add_theme_font_size_override("font_size", 23)
	from.add_theme_color_override("font_color", INK_SOFT)
	from.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	from.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	from.anchor_top = 0.82
	from.anchor_right = 1.0
	from.anchor_bottom = 0.95
	_left.add_child(from)
	_add_text(String(page.title), TITLE_FONT, 42, INK, HORIZONTAL_ALIGNMENT_LEFT, 6)
	for paragraph: String in page.paragraphs:
		_add_text(paragraph, HAND_FONT, 26, INK)


func _missing_page() -> void:
	_spread.missing = true
	_spread.tear_seed = _page
	_add_text("Hier fehlt\nSeite %d" % _page, TITLE_FONT, 58, CHALK, HORIZONTAL_ALIGNMENT_CENTER, 178)
	_add_text("Jemand aus der Straße bewahrt sie auf.", HAND_FONT, 25, Color(CHALK, 0.72), HORIZONTAL_ALIGNMENT_CENTER, 4)


func _picture(kind: String, from: Vector2, to: Vector2) -> void:
	_drawing = TorgasseDrawing.new()
	_drawing.picture = kind
	_drawing.anchor_left = from.x
	_drawing.anchor_top = from.y
	_drawing.anchor_right = to.x
	_drawing.anchor_bottom = to.y
	_left.add_child(_drawing)


func _add_text(text: String, font: Font, font_size: int, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT, above: int = 0) -> void:
	if above > 0:
		var gap := Control.new()
		gap.custom_minimum_size.y = above
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_right.add_child(gap)
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("line_spacing", 3)
	label.horizontal_alignment = align
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right.add_child(label)


## Das aufgeschlagene Buch: Ledereinband, zwei Papierseiten mit welligem Rand, Schatten im Falz.
class Spread extends Control:
	var content: Control
	var postcard := false
	var missing := false
	## Jede fehlende Seite ist anders ausgerissen
	var tear_seed := 1

	func _draw() -> void:
		var cover := SoftShapes.rounded_all(Rect2(Vector2.ZERO, size), 18.0, 1.0, 5)
		SoftShapes.shadow(self, cover, Vector2(10, 18), Color(0.05, 0.02, 0.0, 0.12), 6, 5.0)
		draw_colored_polygon(cover, LEATHER)
		draw_polyline(SoftShapes.closed(SoftShapes.rounded_all(Rect2(Vector2(8, 8), size - Vector2(16, 16)), 12.0, 0.6, 9)), LEATHER_DARK, 2.5, true)
		var mid := size.x / 2.0
		if missing:
			_draw_bare_cover(mid)
			return
		# ein paar Blätter darunter, dann die beiden Seiten
		for i in 3:
			var inset := 18.0 + i * 3.0
			draw_colored_polygon(SoftShapes.rounded_all(Rect2(inset, inset + 2.0, size.x - inset * 2.0, size.y - inset * 2.0 - 2.0), 8.0, 0.8, 20 + i),
				PAPER_SHADE.lerp(PAPER, i * 0.3))
		draw_colored_polygon(SoftShapes.rounded_all(Rect2(28, 26, mid - 28, size.y - 54), 8.0, 0.8, 31), PAPER)
		draw_colored_polygon(SoftShapes.rounded_all(Rect2(mid, 26, mid - 28, size.y - 54), 8.0, 0.8, 37), PAPER)
		for i in 16:
			var w := 46.0 * (1.0 - i / 16.0)
			draw_rect(Rect2(mid - w, 27, w * 2.0, size.y - 56), Color(0.45, 0.32, 0.18, 0.016))
		draw_line(Vector2(mid, 26), Vector2(mid, size.y - 28), Color(0.45, 0.32, 0.2, 0.55), 1.6, true)
		if postcard:
			# Postkarte: weißer Rand ums Bild, Briefmarke mit Stempel oben rechts
			draw_set_transform(Vector2(mid * 0.5 + 12.0, size.y * 0.44), deg_to_rad(-1.6))
			var r := Rect2(-mid * 0.44, -size.y * 0.3, mid * 0.88, size.y * 0.6)
			SoftShapes.shadow(self, SoftShapes.rounded_all(r, 5.0), Vector2(3, 5), Color(0.3, 0.2, 0.1, 0.07), 3, 3.0)
			draw_colored_polygon(SoftShapes.rounded_all(r, 5.0), Color(1.0, 0.99, 0.96))
			draw_set_transform(Vector2(size.x - 120.0, 78.0), deg_to_rad(4.0))
			draw_rect(Rect2(-30, -24, 60, 50), Color(0.62, 0.75, 0.82, 0.8))
			draw_rect(Rect2(-30, -24, 60, 50), Color(0.35, 0.45, 0.5, 0.6), false, 1.6)
			for s: float in [-9.0, 9.0]:
				draw_arc(Vector2(s, 2), 9.0, PI * 1.1, PI * 1.9, 12, Color(0.3, 0.24, 0.2, 0.8), 2.0, true)  # Möwe
			for i in 3:
				draw_arc(Vector2(-26, 14), 15.0 + i * 5.0, 0.0, TAU, 30, Color(0.35, 0.24, 0.2, 0.35), 1.3, true)
			draw_set_transform(Vector2.ZERO)


	## Hier fehlt eine Seite: kein Papier, nur der rote Einband von innen – Bezug mit feinen Falten, goldene Zierlinie mit kleinen
	## Ecken, die Fadenheftung im Falz und links und rechts davon die ausgerissenen Papierreste.
	func _draw_bare_cover(mid: float) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 900 + tear_seed
		for side: float in [-1.0, 1.0]:
			var half := Rect2(24.0 if side < 0.0 else mid + 10.0, 24.0, mid - 34.0, size.y - 48.0)
			draw_colored_polygon(SoftShapes.rounded_all(half, 10.0, 0.8, 61 + int(side)), LINING)
			# feine Fasern im Bezugspapier
			for i in 70:
				var p := half.position + Vector2(rng.randf_range(8.0, half.size.x - 40.0), rng.randf_range(8.0, half.size.y - 8.0))
				draw_line(p, p + Vector2(rng.randf_range(14.0, 34.0), rng.randf_range(-3.0, 3.0)),
					Color(0.9, 0.5, 0.42, 0.10) if i % 2 == 0 else Color(0.2, 0.03, 0.04, 0.10), 1.4, true)
			# die äußere untere Ecke ist schon oft geknickt worden: zwei weiche Falten schräg über die Ecke
			var outer := Vector2(half.position.x if side < 0.0 else half.end.x, half.end.y)
			for k in 2:
				var reach := 78.0 + k * 34.0 + rng.randf_range(-8.0, 8.0)
				var crease := PackedVector2Array()
				for step in 13:
					var t := step / 12.0
					var bow := sin(t * PI) * (7.0 + k * 4.0)
					crease.append(outer + Vector2(-side * (reach * t + bow), -(reach * (1.0 - t) + bow)))
				draw_polyline(crease, Color(0.2, 0.03, 0.04, 0.20 - k * 0.07), 2.0, true)
				var light := PackedVector2Array()
				for p in crease:
					light.append(p + Vector2(side * 1.6, 1.6))
				draw_polyline(light, Color(0.95, 0.55, 0.48, 0.14 - k * 0.05), 1.4, true)
			# Zierlinie in mattem Gold
			var frame := half.grow(-20.0)
			draw_polyline(SoftShapes.closed(SoftShapes.rounded_all(frame, 14.0, 0.6, 77)), Color(GOLD, 0.45), 1.8, true)
			for corner: Vector2 in [frame.position, Vector2(frame.end.x, frame.position.y), frame.end, Vector2(frame.position.x, frame.end.y)]:
				var to := (frame.get_center() - corner).sign()
				for k in 3:
					draw_arc(corner + to * 26.0, 8.0 + k * 6.0, 0.0, TAU, 28, Color(GOLD, 0.30 - k * 0.08), 1.4, true)
		# Falz: dunkler Rücken mit Heftfäden
		for i in 14:
			var w := 34.0 * (1.0 - i / 14.0)
			draw_rect(Rect2(mid - w, 24, w * 2.0, size.y - 48), Color(0.12, 0.02, 0.02, 0.055))
		for i in 5:
			var y := 90.0 + (size.y - 180.0) * i / 4.0
			draw_line(Vector2(mid, y - 20.0), Vector2(mid + 1.0, y + 20.0), Color(0.93, 0.87, 0.74, 0.9), 2.4, true)
		# ausgerissene Reste links und rechts vom Falz
		for side: float in [-1.0, 1.0]:
			for layer in 2:
				var torn := PackedVector2Array([Vector2(mid + side * 3.0, 30.0)])
				var reach := rng.randf_range(15.0, 22.0) if layer == 0 else rng.randf_range(8.0, 12.0)
				for i in 44:
					var bite := sin(i * 0.63 + rng.randf() * 1.2) * 4.5 + rng.randf_range(-3.0, 3.0)
					torn.append(Vector2(mid + side * maxf(5.0, reach + bite), 30.0 + (size.y - 62.0) * i / 43.0))
				torn.append(Vector2(mid + side * 3.0, size.y - 32.0))
				var shadow := PackedVector2Array()
				for p in torn:
					shadow.append(p + Vector2(side * 3.0, 4.0))
				draw_colored_polygon(shadow, Color(0.12, 0.02, 0.02, 0.28))
				draw_colored_polygon(torn, PAPER_SHADE.lerp(PAPER, 0.35 + layer * 0.5))
				draw_polyline(torn, Color(0.5, 0.38, 0.25, 0.45), 1.2, true)


## Pünktchen unter dem Buch: voll = Seite da, Ring = fehlt noch; die aufgeschlagene ist größer.
class Dots extends Control:
	var _states: Array[bool] = []
	var _at := 0

	func show_state(all: Array[Dictionary], at: int) -> void:
		_states.clear()
		for page in all:
			_states.append(Story.pages.has(page.id))
		_at = at - 1
		queue_redraw()

	func _draw() -> void:
		var gap := 26.0
		var x := size.x / 2.0 - gap * (_states.size() - 1) / 2.0
		for i in _states.size():
			var p := Vector2(x + gap * i, size.y / 2.0)
			var r := 7.0 if i == _at else 4.5
			if _states[i]:
				draw_circle(p, r, Color(0.98, 0.86, 0.6), true, -1.0, true)
			else:
				draw_arc(p, r, 0.0, TAU, 20, Color(0.98, 0.9, 0.75, 0.6), 1.6, true)
