extends CanvasLayer
## Stilanzeige: Wie stark ist jeder Stil im Raum vertreten?
##
## Erscheint automatisch oben im Bild, solange der Gestaltungsmodus offen ist.
## Gezählt werden Möbel, Deko und Oberflächen mit Stil-Merkmal (stilneutrale zählen nicht).
## Die Stile kommen aus data/styles/ (StyleTags) – ein neuer Stil erscheint hier von selbst.
## Die Berechnung steckt in Room.get_style_shares(). Der Stil dient nur dem Einrichten.
## Seit der Design-Runde „22 Verbesserungen“ ein hängendes Holzschild (HudSign): Es schwingt kurz, wenn sich der Stil ändert.

## Pfade zu Raum und Gestaltungsmodus (im Inspektor der Hauptszene eingetragen).
@export var room_path: NodePath
@export var build_mode_path: NodePath

@onready var _room: Room = get_node(room_path)
@onready var _build_mode: BuildMode = get_node(build_mode_path)
@onready var _row: HBoxContainer = %Row
@onready var _sign: HudSign = $Panel as HudSign

var _bars := {}  # Stil -> ProgressBar
var _percent_labels := {}  # Stil -> Label


func _ready() -> void:
	hide()
	for style in StyleTags.ids():
		var box := HBoxContainer.new()
		box.add_theme_constant_override("separation", 6)
		var name_label := Label.new()
		name_label.text = StyleTags.get_display_name(style)
		name_label.add_theme_font_size_override("font_size", 14)
		# auf dem Holzschild etwas heller und mit Schatten, damit auch dunkle Stilfarben lesbar bleiben
		name_label.add_theme_color_override("font_color", StyleTags.get_color(style).lightened(0.35))
		name_label.add_theme_color_override("font_shadow_color", Color(0.12, 0.06, 0.02, 0.7))
		name_label.add_theme_constant_override("shadow_offset_y", 1)
		box.add_child(name_label)

		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(70, 8)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.show_percentage = false
		bar.max_value = 100.0
		var fill := StyleBoxFlat.new()
		fill.bg_color = StyleTags.get_color(style)
		fill.set_corner_radius_all(3)
		bar.add_theme_stylebox_override("fill", fill)
		# eingelassene Rinne im Holz
		var groove := StyleBoxFlat.new()
		groove.bg_color = Color(0.1, 0.05, 0.02, 0.45)
		groove.set_corner_radius_all(3)
		bar.add_theme_stylebox_override("background", groove)
		box.add_child(bar)
		_bars[style] = bar

		var percent := Label.new()
		percent.custom_minimum_size = Vector2(40, 0)
		percent.add_theme_font_size_override("font_size", 14)
		percent.add_theme_color_override("font_color", Color(1, 0.96, 0.88, 0.85))
		box.add_child(percent)
		_percent_labels[style] = percent
		_row.add_child(box)

	_room.layout_changed.connect(_refresh)
	_build_mode.active_changed.connect(_on_build_mode_active_changed)
	_refresh()


func _process(_delta: float) -> void:
	# Im Pausenmenü ausblenden
	visible = _build_mode.is_active and not get_tree().paused


func _on_build_mode_active_changed(active: bool) -> void:
	visible = active and not get_tree().paused
	_refresh()


func _refresh() -> void:
	var shares := _room.get_style_shares()
	var changed := false
	for style in StyleTags.ids():
		var percent: float = shares[style] * 100.0
		changed = changed or absf(_bars[style].value - percent) > 0.5
		_bars[style].value = percent
		_percent_labels[style].text = "%d %%" % roundi(percent)
	if changed and visible and _sign:
		_sign.bump(0.6)
