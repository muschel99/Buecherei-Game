extends TabletApp
## App „Lindemann & Co.“ auf dem Theken-Tablet (seit der Story „Das Buch der Torgasse“): Frau Lindemanns Vorhaben für das Haus –
## der Platz vor der Tür, der Garten, der Glasanbau, das Holzhäuschen. Jedes ist ein Blatt mit Tuschebild, ihrer Notiz in
## Handschrift, was man davon hat, ihrer Messung und dem Preis; „In Auftrag geben“ bezahlt es, über Nacht wird gebaut
## (Expansions.order). Was Frau Lindemann noch nicht angeboten hat, steht nur als „Akte“ ganz unten.
## Neue Erweiterung = Datenblatt data/expansions/<id>.tres (und ihr Bild in TorgasseDrawing.FOR_EXPANSION).

const NOTE_FONT := preload("res://assets/ui/fonts/Caveat-Bold.woff2")
const PICTURE_SIZE := Vector2(250.0, 168.0)

var _list: VBoxContainer
var _scroll: ScrollContainer


func _ready() -> void:
	_scroll = ScrollContainer.new()
	_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 34)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 20)
	_scroll.add_child(margin)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 18)
	margin.add_child(_list)
	Expansions.changed.connect(_on_expansion_changed)


func app_opened() -> void:
	_scroll.scroll_vertical = 0


func _on_expansion_changed(_id: String) -> void:
	request_refresh()


func refresh() -> void:
	clear(_list)
	# erst, was man jetzt beauftragen kann, dann die Baustellen, dann Fertiges
	var hidden := 0
	for wanted: int in [Expansions.State.OFFERED, Expansions.State.BUILDING, Expansions.State.DONE]:
		for data in Expansions.all():
			if Expansions.state(data.id) == wanted:
				_list.add_child(_make_sheet(data, wanted))
	for data in Expansions.all():
		if Expansions.state(data.id) == Expansions.State.LOCKED:
			hidden += 1
	if hidden > 0:
		_list.add_child(_make_files(hidden))


## Ein Blatt: links das Bild, in der Mitte Notiz und Vorteile, rechts Preis und Knopf (oder der Stempel).
func _make_sheet(data: ExpansionData, state: int) -> Control:
	var panel := make_panel(18.0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	panel.add_child(row)
	var picture := TorgasseDrawing.new()
	picture.picture = String(TorgasseDrawing.FOR_EXPANSION.get(data.id, ""))
	picture.custom_minimum_size = PICTURE_SIZE
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(picture)
	var middle := VBoxContainer.new()
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	middle.add_theme_constant_override("separation", 7)
	row.add_child(middle)
	middle.add_child(make_title(data.display_name, 25))
	var note := _wrapped(data.description, 21, style.text)
	note.add_theme_font_override("font", NOTE_FONT)
	middle.add_child(note)
	for benefit in data.benefits.split("\n", false):
		middle.add_child(_make_benefit(benefit.strip_edges()))
	middle.add_child(_wrapped("Gemessen: %s" % data.measured, 14, style.muted))
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 210.0
	side.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_theme_constant_override("separation", 10)
	row.add_child(side)
	match state:
		Expansions.State.OFFERED:
			_add_order(side, data)
		Expansions.State.BUILDING:
			side.add_child(_centered(make_title("Beauftragt", 21, style.second.darkened(0.15))))
			side.add_child(_centered(_wrapped("Die Handwerker kommen heute Nacht.", 16, style.muted)))
		_:
			var stamp := Stamp.new()
			stamp.color = style.accent
			stamp.font = style.get_title_font()
			stamp.custom_minimum_size = Vector2(200, 96)
			side.add_child(stamp)
	return panel


func _add_order(side: VBoxContainer, data: ExpansionData) -> void:
	side.add_child(_centered(make_title(Wallet.format(data.price), 27, style.text)))
	var problem := Expansions.order_problem(data.id)
	var button := make_primary_button("Beauftragen", _order.bind(data.id))
	button.disabled = not problem.is_empty()
	side.add_child(button)
	if not problem.is_empty():
		side.add_child(_centered(_wrapped(problem, 15, style.muted)))


func _order(id: String) -> void:
	if Expansions.order(id):
		Audio.play("ui/stamp", -6.0, Audio.vary(0.04))
		request_refresh()


## Was Frau Lindemann noch in ihrer Mappe hat.
func _make_files(count: int) -> Control:
	var text := "In Frau Lindemanns Mappe liegt noch eine Akte." if count == 1 else \
		"In Frau Lindemanns Mappe liegen noch %d Akten." % count
	var label := _centered(_wrapped(text + " Sie meldet sich.", 17, style.muted))
	label.custom_minimum_size.y = 54.0
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label


func _make_benefit(text: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var bullet := Bullet.new()
	bullet.color = style.second
	bullet.custom_minimum_size = Vector2(14, 20)
	row.add_child(bullet)
	row.add_child(_wrapped(text, 16, style.text))
	return row


func _wrapped(text: String, font_size: int, color: Color) -> Label:
	var label := make_label(text, font_size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label


func _centered(label: Label) -> Label:
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


## Herzchen vor jedem Vorteil.
class Bullet extends Control:
	var color := Color.WHITE

	func _draw() -> void:
		SoftShapes.heart(self, Vector2(size.x / 2.0, 11.0), 5.0, color)


## Schräger Stempel „Fertig“.
class Stamp extends Control:
	var color := Color.WHITE
	var font: Font

	func _draw() -> void:
		draw_set_transform(size / 2.0, deg_to_rad(-8.0))
		var rect := Rect2(-78, -27, 156, 54)
		draw_polyline(SoftShapes.closed(SoftShapes.rounded_all(rect, 10.0, 0.8, 3)), Color(color, 0.75), 3.0, true)
		draw_polyline(SoftShapes.closed(SoftShapes.rounded_all(rect.grow(-6.0), 7.0, 0.6, 4)), Color(color, 0.55), 1.4, true)
		draw_string(font if font else ThemeDB.fallback_font, Vector2(-78, 10), "FERTIG", HORIZONTAL_ALIGNMENT_CENTER, 156, 27, Color(color, 0.85))
