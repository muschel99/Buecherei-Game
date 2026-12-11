class_name Notice
extends CanvasLayer
## Kleine, dezente Hinweise oben im Bild, z. B. "Deine Lieferung ist da".
##
## Ein Hinweis blendet sanft ein, bleibt ein paar Sekunden (GameConfig.notice_time) und
## blendet wieder aus. Kommen mehrere kurz hintereinander, erscheinen sie nacheinander.
## Von überall aus aufrufen: Notice.post(self, "Text").
## Seit der Design-Runde „22 Verbesserungen“ ein kleiner Papierzettel mit Klebeband (PaperPanel, Handschrift): Er flattert von
## oben herein, jeder etwas schief, und hebt sich zum Ausblenden wieder ein Stück.

const GROUP := "notice"
const FADE_TIME := 0.35
## So weit fällt der Zettel beim Erscheinen (Pixel) und so schief hängt er höchstens (Grad)
const DROP := 16.0
const MAX_TILT := 2.2

@onready var _panel: PanelContainer = $Panel
@onready var _label: Label = %Label

var _queue: Array[String] = []
var _is_showing := false
var _rest_y := 0.0
var _tilt_rng := RandomNumberGenerator.new()


## Zeigt einen Hinweis (sender = irgendein Knoten im Spiel).
static func post(sender: Node, text: String) -> void:
	sender.get_tree().call_group(GROUP, "show_message", text)


func _ready() -> void:
	add_to_group(GROUP)
	_panel.modulate.a = 0.0
	_rest_y = _panel.offset_top
	_panel.resized.connect(_on_panel_resized)
	_tilt_rng.randomize()


## Drehpunkt in der Mitte des Zettels (die Größe hängt vom Text ab)
func _on_panel_resized() -> void:
	_panel.pivot_offset = _panel.size / 2.0


func _process(_delta: float) -> void:
	# Im Pausenmenü ausblenden
	visible = not get_tree().paused


func show_message(text: String) -> void:
	_queue.append(text)
	if not _is_showing:
		_show_next()


func _show_next() -> void:
	if _queue.is_empty():
		_is_showing = false
		return
	_is_showing = true
	_label.text = _queue.pop_front()
	# jeder Zettel ein anderes Stück Papier, etwas schief angeklebt
	(_panel as PaperPanel).paper_seed = _tilt_rng.randi() % 1000
	_panel.queue_redraw()
	var tilt := deg_to_rad(_tilt_rng.randf_range(-MAX_TILT, MAX_TILT))
	_panel.rotation = tilt - deg_to_rad(4.0) * signf(tilt + 0.001)
	_set_drop(1.0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_panel, "modulate:a", 1.0, FADE_TIME)
	tween.parallel().tween_method(_set_drop, 1.0, 0.0, FADE_TIME * 1.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_panel, "rotation", tilt, FADE_TIME * 2.0).set_trans(Tween.TRANS_ELASTIC) \
		.set_ease(Tween.EASE_OUT)
	tween.tween_interval(GameConfig.notice_time)
	tween.tween_property(_panel, "modulate:a", 0.0, FADE_TIME)
	tween.parallel().tween_method(_set_drop, 0.0, 0.6, FADE_TIME)
	tween.tween_callback(_show_next)


## Lage beim Herein- und Herausflattern: 1 = DROP Pixel weiter oben, 0 = an seinem Platz
## (die Höhe ergibt sich aus dem Text: der Zettel wächst von offset_top nach unten)
func _set_drop(amount: float) -> void:
	_panel.offset_top = _rest_y - DROP * amount
	_panel.offset_bottom = _panel.offset_top
