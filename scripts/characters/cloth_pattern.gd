@tool
class_name ClothPattern
extends Resource
## Muster im Stoff (seit Schritt 3 von .scratch/outfits). Gezeichnet im Shader (assets/shaders/chibi_cloth.gdshader) auf den
## Muster-Koordinaten der Kleidung (tools/blender/chibi_pattern_uv.py: zugeschnitten wie echte Kleidung, die Muster kleben
## am Stoff). Vorlagen in data/patterns/<id>.tres; an der Figur im Inspektor unter Kleidung → Patterns (Stück → Muster).
## Die Farben sind frei: color_a und color_b je Muster (siehe Kind), die Grundfarbe ist die Farbe des Stücks im Outfit –
## außer base_color hat Deckkraft (dann gehört die Grundfarbe zum Muster, z. B. bei Karos).

## Art des Musters (die Zahl steht im Shader: pattern_kind – neue Arten immer hinten anhängen)
## STRIPES: Querstreifen (color_a, dünne Linie color_b, wenn Deckkraft)
## TARTAN: Karo mit breiten Bändern (color_a), feinen Linien (color_b) und dunklen Doppelstreifen, Köperbindung
## CORDUROY: Cord – feine Rippen der Länge nach (color_a = Glanz auf den Rippen)
## DENIM: Jeans – Köper schräg (color_a = helle Querfäden), Ziernähte an Nähten und Säumen (color_b)
## RIB: Rippenstrick (color_a = Glanz)
## CABLE: Zopfstrick mit Rippen an den Säumen (color_a = Glanz)
## FLOWERS: Streublümchen (color_a = Blüten, color_b = Mitte)
## PATCHWORK: Flicken in Grundfarbe, color_a, color_b und Abstufungen, mit kleinen Mustern und Stichen
enum Kind { NONE, STRIPES, TARTAN, CORDUROY, DENIM, RIB, CABLE, FLOWERS, PATCHWORK }

@export var id: StringName = &""
@export var display_name := ""
# Jede Änderung meldet sich (changed) – Figuren, die das Muster tragen, zeigen sie im Editor sofort.
@export var kind: Kind = Kind.STRIPES:
	set(value):
		kind = value
		emit_changed()
@export var color_a := Color(0.25, 0.30, 0.45):
	set(value):
		color_a = value
		emit_changed()
@export var color_b := Color(0.75, 0.35, 0.25, 0.0):
	set(value):
		color_b = value
		emit_changed()
## Grundfarbe des Stoffs (Deckkraft 0 = Farbe des Stücks aus dem Outfit)
@export var base_color := Color(0, 0, 0, 0):
	set(value):
		base_color = value
		emit_changed()
## Größe des Musters (1 = normal, 2 = doppelt so groß)
@export_range(0.3, 3.0, 0.05) var scale := 1.0:
	set(value):
		scale = value
		emit_changed()

const FOLDER := "res://data/patterns/"

static var _presets := {}
static var _loaded := false


## Vorlage zu einer id (null, wenn es sie nicht gibt).
static func preset(preset_id: StringName) -> ClothPattern:
	if not _loaded:
		_loaded = true
		# list_directory funktioniert auch im fertig exportierten Spiel
		for file_name in ResourceLoader.list_directory(FOLDER):
			if file_name.ends_with(".tres") or file_name.ends_with(".res"):
				var p := load(FOLDER + file_name) as ClothPattern
				if p:
					_presets[p.id] = p
	return _presets.get(preset_id)
