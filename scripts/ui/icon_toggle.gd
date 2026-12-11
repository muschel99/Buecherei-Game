class_name IconToggle
extends Button
## Runder Symbol-Knopf zum An- und Abwählen (Filter und Kategorien in Shop und Gestaltungsmodus).
##
## Zeigt ein gezeichnetes Symbol (CatalogIcons, Schlüssel icon_key), ein eigenes Bild (texture)
## oder einen Farbpunkt (dot_color, z. B. für Stile). Der Name steht nur im Tooltip –
## auf dem Bildschirm bleibt es bei einem Symbol.

const LINE_COLOR := Color(1.0, 0.94, 0.84, 0.88)
const ACTIVE_COLOR := Color(0.96, 0.78, 0.48)
const EMPTY_ALPHA := 0.38

## Farben der Striche (Standard: hell auf dunklem Grund; apply_style für Apps mit eigenem Look, apply_storybook für Holz
## und Papier): line_color sonst, hover_color unter der Maus, active_color gewählt
var line_color := LINE_COLOR
var active_color := ACTIVE_COLOR
var hover_color := ACTIVE_COLOR
## Schlüssel des gezeichneten Symbols (siehe CatalogIcons).
var icon_key: String = "":
	set(value):
		icon_key = value
		queue_redraw()
## Eigenes Bild statt Zeichnung (z. B. das Symbol eines Stils).
var texture: Texture2D:
	set(value):
		texture = value
		queue_redraw()
## Farbpunkt statt Symbol (Alpha 0 = keiner). Mit dot_ring = hohler Ring.
var dot_color: Color = Color(0, 0, 0, 0):
	set(value):
		dot_color = value
		queue_redraw()
var dot_ring: bool = false
## Mehrere kleine Farbpunkte (z. B. „Alle Stile“).
var dot_colors: Array[Color] = []
## Gibt es hier gerade nichts? Dann leicht ausgegraut (bleibt anklickbar).
var is_empty: bool = false:
	set(value):
		is_empty = value
		modulate.a = EMPTY_ALPHA if value else 1.0


func _init(side: float = 40.0) -> void:
	# Kategorie/Filter wechseln: leises Tab-Geräusch (Audio-System, ui/tab)
	pressed.connect(func() -> void: Audio.play("ui/tab", -6.0, Audio.vary(0.04)))
	TabletSounds.own_sound(self)
	toggle_mode = true
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	custom_minimum_size = Vector2(side, side)
	text = ""
	_apply_boxes(Color(1.0, 0.95, 0.85), Color(0.45, 0.31, 0.2, 1.0), int(side / 2.0))
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	toggled.connect(func(_on: bool) -> void: queue_redraw())


## Im Look einer Tablet-App (seit Etappe 6b): Striche, Fläche und Rahmen in ihren Farben.
func apply_style(style: TabletAppStyle) -> void:
	line_color = style.text
	active_color = style.accent
	hover_color = style.accent
	_apply_boxes(style.text, style.panel.lerp(style.accent, 0.3), int(custom_minimum_size.x / 2.0))
	queue_redraw()


## Bilderbuch-Look (seit der Design-Runde „22 Verbesserungen“): on_paper = auf einem Papierzettel (Tinte), sonst auf Holz
## (helle Striche, in eine kleine Mulde gesetzt). Gewählt: ein Papierplättchen mit Tinten-Symbol und Messingring.
func apply_storybook(on_paper: bool) -> void:
	var radius := int(custom_minimum_size.x / 2.0)
	if on_paper:
		line_color = Color(StorybookUI.INK, 0.8)
		hover_color = StorybookUI.BRASS_DARK
		active_color = StorybookUI.INK
	else:
		line_color = Color(StorybookUI.PAPER, 0.92)
		hover_color = Color(1.0, 0.86, 0.6)
		active_color = StorybookUI.INK
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		var box := StyleBoxFlat.new()
		box.set_corner_radius_all(radius)
		box.anti_aliasing = true
		match state:
			"normal":
				box.bg_color = Color(StorybookUI.INK, 0.05) if on_paper else Color(0.1, 0.05, 0.02, 0.16)
			"hover":
				box.bg_color = Color(StorybookUI.BRASS, 0.16) if on_paper else Color(StorybookUI.PAPER, 0.14)
			"pressed", "hover_pressed":
				box.bg_color = Color(0.93, 0.82, 0.6, 0.9) if on_paper else StorybookUI.PAPER
				box.border_color = StorybookUI.BRASS_DARK if on_paper else StorybookUI.BRASS
				box.set_border_width_all(2)
				box.shadow_color = Color(0.1, 0.05, 0.02, 0.0 if on_paper else 0.3)
				box.shadow_size = 0 if on_paper else 3
				box.shadow_offset = Vector2(0, 1.5)
			_:
				box.bg_color = Color(0, 0, 0, 0)
		add_theme_stylebox_override(state, box)
	queue_redraw()


## Runde Flächen: zart im Ton der Striche, gewählt kräftig mit Rahmen in der Akzentfarbe.
func _apply_boxes(base: Color, chosen: Color, radius: int) -> void:
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		var box := StyleBoxFlat.new()
		box.set_corner_radius_all(radius)
		box.anti_aliasing = true
		match state:
			"normal":
				box.bg_color = Color(base, 0.06)
			"hover":
				box.bg_color = Color(base, 0.16)
			"pressed", "hover_pressed":
				box.bg_color = chosen
				box.border_color = active_color
				box.set_border_width_all(2)
			_:
				box.bg_color = Color(0, 0, 0, 0)
		add_theme_stylebox_override(state, box)


func _draw() -> void:
	var inner := Rect2(Vector2.ONE * size.x * 0.2, size * 0.6)
	var color := active_color if button_pressed else (hover_color if is_hovered() else line_color)
	if texture:
		draw_texture_rect(texture, inner, false)
	elif not dot_colors.is_empty():
		var n := dot_colors.size()
		for i in n:
			var angle := -PI / 2.0 + TAU * i / n
			var center := size / 2.0 + Vector2(cos(angle), sin(angle)) * size.x * 0.15
			draw_circle(center, size.x * 0.11, dot_colors[i])
	elif dot_color.a > 0.0:
		if dot_ring:
			draw_arc(size / 2.0, size.x * 0.2, 0.0, TAU, 32, dot_color, maxf(1.5, size.x * 0.05), true)
		else:
			draw_circle(size / 2.0, size.x * 0.2, dot_color)
			draw_arc(size / 2.0, size.x * 0.2, 0.0, TAU, 32, color.darkened(0.2), 1.0, true)
	else:
		CatalogIcons.draw(self, icon_key, inner, color)
