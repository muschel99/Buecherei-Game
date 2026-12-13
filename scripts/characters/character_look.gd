@tool
class_name CharacterLook
extends Resource
## Festes Aussehen einer Hauptfigur (seit Schritt 2 von .scratch/outfits: Violetta im Blumenladen).
## Datenblätter in data/characters/<id>.tres. Neue Hauptfigur = neues Datenblatt, kein Code.
## Wer es trägt: ChibiPasserbyModel.apply_look (Körper, Gesicht, Kleidung), Passerby.apply_look (Name, Größe).
## shop: Steht hier ein Teil des Laden-Modells (z. B. "flower_shop"), arbeitet die Figur dort als Verkäuferin
## (StreetHomes._add_shop) – statt einer zufälligen Figur.

const FOLDER := "res://data/characters/"

@export var id: StringName = &""
## Name in der Sprechblase
@export var display_name := ""
@export var figure: ChibiCharacter.Figure = ChibiCharacter.Figure.FEMALE_MEDIUM
## -1 dünn … 0 normal … 1 kräftig
@export_range(-1.0, 1.0, 0.05) var body_shape := 0.0
@export var skin_color := Color(0.95, 0.80, 0.68)
@export var iris_color := Color(0.42, 0.28, 0.20)
@export var eye_shape: ChibiCharacter.EyeShape = ChibiCharacter.EyeShape.SHAPE_1
@export var brow_color := Color(0.25, 0.16, 0.10)
## Was sie trägt: id aus data/clothes → Farbe (wie ChibiCharacter.outfit)
@export var outfit: Dictionary[StringName, Color] = {}
## Muster im Stoff: id eines Stücks aus outfit → Muster (wie ChibiCharacter.patterns; Vorlagen aus data/patterns/)
@export var patterns: Dictionary[StringName, ClothPattern] = {}
## Größe (1 = wie gebaut; Passanten würfeln zwischen GameConfig.passerby_height_range)
@export_range(0.8, 1.2, 0.01) var size := 1.0
## Laden, in dem sie arbeitet (Teil des Modell-Pfads, z. B. "flower_shop"); leer = keiner
@export var shop := ""

## Ist die Figur eine Frau (Grundfiguren 0–2)?
func is_female() -> bool:
	return int(figure) < 3


static var _looks: Array[CharacterLook] = []
static var _loaded := false


## Alle Hauptfiguren aus data/characters/.
static func all() -> Array[CharacterLook]:
	if not _loaded:
		_loaded = true
		# list_directory funktioniert auch im fertig exportierten Spiel
		for file_name in ResourceLoader.list_directory(FOLDER):
			if file_name.ends_with(".tres") or file_name.ends_with(".res"):
				var look := load(FOLDER + file_name) as CharacterLook
				if look:
					_looks.append(look)
	return _looks


## Die Hauptfigur, die in einem Laden arbeitet (model_path: Pfad des Laden-Modells), sonst null.
static func for_shop(model_path: String) -> CharacterLook:
	for look in all():
		if not look.shop.is_empty() and model_path.contains(look.shop):
			return look
	return null
