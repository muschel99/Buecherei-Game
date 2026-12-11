class_name HudSign
extends PanelContainer
## Schildchen oben links mit Geld, Uhr und Wetter (seit der Design-Runde „22 Verbesserungen“): ein kleines Holzbrett, das
## an zwei Schnüren vom oberen Bildrand hängt (StorybookUI). Es schaukelt ganz leise; kommt Geld dazu oder geht welches
## weg, schwingt es kurz (bump). Inhalt bleibt die HBox aus hud.tscn (Münze, Betrag, Uhrzeit, Wettersymbol).
## Auch die Stilanzeige im Gestaltungsmodus hängt an so einem Schild (style_meter.tscn, schwingt, wenn sich der Stil ändert).

## Leises Schaukeln (Grad) und wie lange ein Schwung braucht (Sekunden)
const SWAY_DEGREES := 0.35
const SWAY_PERIOD := 5.0
const BUMP_DEGREES := 2.4
const BUMP_DAMPING := 2.2

## Versatz im Schaukeln (Sekunden), damit zwei Schilder nicht im Gleichtakt schwingen
@export var sway_phase: float = 0.0
## Maserung des Bretts (gleiche Zahl = gleiches Brett)
@export var grain_seed: int = 41

var _time := 0.0
var _bump := 0.0


func _ready() -> void:
	_time = sway_phase
	resized.connect(_on_resized)
	_on_resized()


func _on_resized() -> void:
	# gedreht wird um den Punkt am oberen Bildrand zwischen den Schnüren
	pivot_offset = Vector2(size.x / 2.0, -position.y)
	queue_redraw()


## Kurz schwingen lassen (Geld kam dazu oder ging weg).
func bump(strength: float = 1.0) -> void:
	_bump = BUMP_DEGREES * strength


func _process(delta: float) -> void:
	_time += delta
	_bump = move_toward(_bump, 0.0, absf(_bump) * BUMP_DAMPING * delta + 0.02 * delta)
	rotation_degrees = sin(_time * TAU / SWAY_PERIOD) * SWAY_DEGREES + sin(_time * 7.0) * _bump


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	# Schnüre vom Bildrand zu den Nägeln oben am Brett
	var left := Vector2(minf(18.0, size.x * 0.2), 7.0)
	var right := Vector2(size.x - left.x, 7.0)
	StorybookUI.rope(self, Vector2(left.x - 3.0, -position.y - 4.0), left)
	StorybookUI.rope(self, Vector2(right.x + 3.0, -position.y - 4.0), right)
	StorybookUI.wood_board(self, rect, 9.0, grain_seed, false)
	StorybookUI.nail(self, left, 2.8)
	StorybookUI.nail(self, right, 2.8)
