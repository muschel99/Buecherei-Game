class_name PaperPanel
extends PanelContainer
## Papierzettel als Hintergrund eines Panels (seit der Design-Runde „22 Verbesserungen“: Filter im Gestaltungsmodus,
## Meldungen oben rechts). Gezeichnet mit StorybookUI.paper, oben ein Streifen Klebeband; den Abstand zum Inhalt gibt die
## Stylebox „panel“ (StyleBoxEmpty mit Rändern). Schrift darauf in StorybookUI.INK.

## Rundung der Ecken (Pixel)
@export var corner_radius: float = 6.0
## Form des Rands: gleiche Zahl = gleicher Zettel
@export var paper_seed: int = 3
## Wie hoch der Zettel liegt (Schattenweite)
@export var lift: float = 3.0
## Klebeband oben (Farbe, Alpha 0 = keins)
@export var tape_color: Color = Color(0.86, 0.72, 0.52, 0.72)
## Papierfarbe
@export var tint: Color = StorybookUI.PAPER


func _ready() -> void:
	resized.connect(queue_redraw)


func _draw() -> void:
	StorybookUI.paper(self, Rect2(Vector2.ZERO, size), corner_radius, paper_seed, lift, tint)
	if tape_color.a > 0.0:
		var tilt := deg_to_rad(-3.0 if paper_seed % 2 == 0 else 2.5)
		StorybookUI.tape(self, Vector2(size.x * 0.5, 2.0), Vector2(minf(74.0, size.x * 0.4), 18.0), tilt, tape_color)
