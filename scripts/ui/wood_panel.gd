class_name WoodPanel
extends PanelContainer
## Holzbrett als Hintergrund eines Panels (seit der Design-Runde „22 Verbesserungen“, z. B. die Leiste im Gestaltungsmodus).
## Gezeichnet mit StorybookUI.wood_board; den Abstand zum Inhalt gibt die Stylebox „panel“ (StyleBoxEmpty mit Rändern).

## Rundung der Ecken (Pixel)
@export var corner_radius: float = 12.0
## Maserung: gleiche Zahl = gleiches Brett
@export var grain_seed: int = 7
## Messingnägel in den Ecken
@export var nails: bool = true


func _ready() -> void:
	resized.connect(queue_redraw)


func _draw() -> void:
	StorybookUI.wood_board(self, Rect2(Vector2.ZERO, size), corner_radius, grain_seed, nails)
