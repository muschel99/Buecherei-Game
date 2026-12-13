class_name StoryBook
extends Node3D
## „Das Buch der Torgasse“ auf Herrn Quasts Werkbank (Möbel torgasse_book, gehört fest zur Bücherei): E „Lesen“ schlägt es auf
## (StoryBookView). Der Titel steht in Gold auf dem Deckel; bei jeder neuen Seite wird es ein klein wenig dicker – das sieht man
## im Buch selbst (Seitenzahl).

const TITLE_FONT := preload("res://assets/ui/fonts/GreatVibes-Regular.woff2")
const GOLD := Color(0.93, 0.76, 0.42)
## Oberkante des Deckels (m, Modell furniture_workshop.build_torgasse_book)
const COVER_TOP := 0.0368


func _ready() -> void:
	for line: Array in [["Das Buch", -0.055, 74], ["der Torgasse", -0.015, 74], ["H. Quast", 0.085, 40]]:
		var label := Label3D.new()
		label.text = String(line[0])
		label.font = TITLE_FONT
		label.font_size = int(line[2])
		label.pixel_size = 0.00036
		label.modulate = GOLD
		label.outline_size = 0
		label.shaded = true
		label.double_sided = false
		label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		label.rotation_degrees.x = -90.0
		label.position = Vector3(0.006, COVER_TOP, float(line[1]))
		add_child(label)


func _on_interactable_interacted(interactor: Node) -> void:
	StoryBookView.open(interactor as Node3D)
