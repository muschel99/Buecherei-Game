class_name StoryMirror
extends Node3D
## Der alte Spiegel aus Herrn Quasts Werkstatt (Möbel mirror_covered). Anfangs hängt ein Tuch darüber. Erst wenn Käpt’n Ole die
## zweite Postkarte gebracht hat („Das Tuch darf ab“), zeigt er E „Aufdecken“: Das Tuch rutscht herunter und hängt zusammengelegt
## über dem unteren Steg; am Rahmen stehen Bleistiftstriche mit Namen – alle Kinder der Straße (E „Lesen“ zeigt sie groß).
## Der Stand steht in Story.events („spiegel“). Modell-Teile: cloth (Tuch), cloth_down (zusammengelegt), pencil (Striche).

const EVENT := "spiegel"
## Diese Seite muss man haben, bevor man das Tuch abnehmen darf
const PERMIT_PAGE := "postkarte_2"
const FONT := preload("res://assets/ui/fonts/PatrickHand-Regular.woff2")
const PENCIL := Color(0.86, 0.85, 0.81)
## Striche von unten nach oben: Höhe am Rahmen (m; dieselben wie MIRROR_MARKS in furniture_workshop.py) und Name
const MARKS := [[0.42, "Bruno, 5"], [0.5, "Violetta, 6"], [0.57, "Amber, 6"], [0.65, "Hilde, 7"], [0.76, "Amber, 8"], [0.85, "Bruno, 9"],
	[0.93, "Hilde, 9"], [1.02, "Violetta, 10"]]
## Rechte Leiste des Rahmens: Mitte (x) und Vorderseite (z)
const BAR_X := 0.2275
const BAR_FRONT := 0.0163

var _cloth: Node3D
var _cloth_down: Node3D
var _pencil: Node3D
var _names: Node3D
var _moving := false

@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	_cloth = _part("cloth")
	_cloth_down = _part("cloth_down")
	_pencil = _part("pencil")
	_names = Node3D.new()
	_names.name = "Names"
	add_child(_names)
	for mark: Array in MARKS:
		var label := Label3D.new()
		label.text = String(mark[1])
		label.font = FONT
		label.font_size = 48
		label.pixel_size = 0.00016
		label.modulate = PENCIL
		label.outline_size = 0
		label.shaded = true
		label.double_sided = false
		label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		label.position = Vector3(BAR_X, float(mark[0]) + 0.0075, BAR_FRONT)
		_names.add_child(label)
	Story.changed.connect(_show_state)
	_show_state()


func _part(part_name: String) -> Node3D:
	return $Model.find_child(part_name, true, false) as Node3D


func _show_state() -> void:
	if _moving:
		return
	var open := Story.events.has(EVENT)
	for node in [_cloth]:
		if node:
			node.visible = not open
	for node in [_cloth_down, _pencil, _names]:
		if node:
			node.visible = open
	# vorher ist das Tuch tabu (kein Hinweis unter der Bildmitte)
	var allowed := open or Story.pages.has(PERMIT_PAGE)
	_interactable.is_enabled = allowed
	_interactable.prompt_text = "Lesen" if open else "Aufdecken"


func _on_interactable_interacted(interactor: Node) -> void:
	if _moving:
		return
	if Story.events.has(EVENT):
		StoryBookView.open(interactor as Node3D, "_striche")
		return
	if not Story.pages.has(PERMIT_PAGE) or _cloth == null:
		return
	_moving = true
	Audio.play("furniture/pick", -4.0, Audio.vary(0.05))
	var tween := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(_cloth, "position:z", 0.05, 0.25)
	tween.tween_property(_cloth, "position:y", -0.62, 0.55)
	tween.parallel().tween_property(_cloth, "scale:y", 0.55, 0.55)
	tween.tween_callback(_uncovered)


func _uncovered() -> void:
	_moving = false
	_cloth.position = Vector3.ZERO
	_cloth.scale = Vector3.ONE
	Story.report(EVENT)
	_show_state()
