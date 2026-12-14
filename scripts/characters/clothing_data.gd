class_name ClothingData
extends Resource
## Ein Kleidungsstück oder eine Frisur der Chibi-Figuren (seit Schritt 1 „Kleiderschrank“ von .scratch/outfits).
## Datenblatt in data/clothes/<id>.tres, Modell in assets/models/characters/chibi/clothes/<id>.glb (gebaut von
## tools/blender/build_chibi_clothes.py: darin für jede der sechs Figuren ein Netz "<id>_<figur>").
## Neues Stück = neues Datenblatt + Eintrag im Bau-Script, kein Code. Wer was trägt: ChibiCharacter (wear, outfit).

## Wo am Körper (eine Figur trägt je Platz höchstens ein Stück). Neue Plätze immer hinten anhängen (die Zahlen stehen in
## den Datenblättern). JACKET (seit Schritt 4e): Strick und Jacken über dem Oberteil (Strickjacke).
## FACE, BEARD, NECK (seit der Story): Brille, Bart, Schal oder Maßband – Erkennungszeichen der Hauptfiguren (data/characters),
## Passanten tragen sie nicht.
enum Slot { HAIR, TOP, BOTTOM, SHOES, HAT, JACKET, FACE, BEARD, NECK }
## Was unter dem Stück auf die Beine gemalt wird (Haut-Shader, "lower_cloth_color"):
## NONE = nichts Besonderes, SHORTS = Unterhose in der Farbe des Stücks (unter dem Rock wie ein Hosenrock),
## LONG = ganze Beine in der Farbe des Stücks (lange Hose: so drückt nirgends Haut durch den Stoff).
enum Legs { NONE, SHORTS, LONG }

## Kennung (= Dateiname ohne .tres und Name der .glb).
@export var id: StringName
## Name für Menschen (deutsch).
@export var display_name: String = ""
@export var slot: Slot = Slot.TOP
## Modell mit dem Stück für alle sechs Figuren (wird erst geladen, wenn jemand das Stück trägt).
@export_file("*.glb") var model_path: String = ""
## Für Frauen, für Männer.
@export var female := true
@export var male := true
@export var legs: Legs = Legs.NONE
## Oberteil mit kurzen Ärmeln: Die Haut darunter hat die Farbe des Stoffs nur bis zum Ärmelende (ChibiCharacter).
@export var short_sleeves := false
## Schuhe: unten eine Sohle in GameConfig.chibi_sole_color.
@export var sole := false
## Eigene Farbe der Sohle (Deckkraft 0 = GameConfig.chibi_sole_color), z. B. dunkel bei Stiefeln.
@export var sole_color := Color(0, 0, 0, 0)
## Eigene Höhe der Sohle in m (0 = GameConfig.chibi_sole_height), z. B. dicker bei Stiefeln.
@export var sole_height := 0.0
## Nie vereinfachen (der Saum wird im Shader genau an der Schnittlinie abgeschnitten – vereinfachte Netze in der Ferne
## hätten einen zackigen Saum).
@export var keep_detail := true
## Muster-Vorlagen (ids aus data/patterns), die zu diesem Stück passen – Passanten tragen manchmal eins davon
## (GameConfig.passerby_pattern_share). Leer = Passanten tragen es immer einfarbig. Anziehen lässt sich jedes Muster.
@export var patterns: Array[StringName] = []
## Jacke mit langen Ärmeln (seit Schritt 4e): Die Ärmel des Oberteils darunter blendet der Shader aus (chibi_cloth.gdshader,
## hide_sleeves) – Puffärmel und Bündchen drückten sonst durch die Ärmel der Jacke.
@export var hides_top_sleeves := false
## Hose, die über dem Oberteil liegt (Latzhose) – sonst hängt jedes Oberteil über den Bund von Hose und Rock (layer).
@export var over_top := false
## Stücke, mit denen es sich nicht verträgt (würden durchstoßen, z. B. Strickjacke über Latzhose) – Passanten ziehen das nie
## zusammen an.
@export var not_with: Array[StringName] = []
## Nur zusammen mit einem dieser Stücke (seit den Looks der Passanten, OutfitLook): z. B. Latzhose nur mit Stiefeln (unter dem
## Umschlag sähe man sonst Bein in Hosenfarbe), Hüte und Mützen nur über Frisuren, die darunter passen. Leer = mit allem.
@export var only_with: Array[StringName] = []
## Wetterfest (Stiefel): Bei Regen ziehen Passanten von der Straße so etwas öfter an (GameConfig.passerby_rain_boot_factor).
@export var rain_proof := false
## Nur bei trockenem Wetter (Sonnenhut): Bei Regen bleibt es zu Hause.
@export var fair_weather := false
## Nur Hauptfiguren tragen es (data/characters), Passanten und Besucher nie (seit der Testrunde „Story“): Violettas Latzhose und
## Strohhut, Oles Schiffermütze, Brunos Bäckermütze – daran erkennt man sie.
@export var only_main_characters := false
## Frisuren mit Haar-Physik (seit dem 11.12.2026: lange Haare, Zöpfe, Pferdeschwänze – ChibiHairPhysics): so straff schwingt
## diese Frisur (1 = wie GameConfig.chibi_hair_spring_hz; mehr = steifer und schneller zurück, weniger = lockerer).
@export var hair_stiffness := 1.0


## Lage von innen nach außen (seit der Testrunde „Story“, „Kleidungen Überschneidungen“): Wo sich zwei Stücke in einer Haltung
## berühren oder ein wenig durchstoßen, zeichnet der Shader das äußere (ChibiCharacter, GameConfig.chibi_layer_gap).
func layer() -> int:
	match slot:
		Slot.SHOES:
			return 0   # der Schaft der Stiefel steckt im Hosenbein
		Slot.BOTTOM:
			return 3 if over_top else 1
		Slot.TOP:
			return 2
		Slot.JACKET:
			return 4
	return 5   # Schal, Maßband, Hut, Brille, Bart


## Name des Netzes in der .glb für eine Figur ("female_small" …).
func mesh_name(figure_name: String) -> String:
	return "%s_%s" % [id, figure_name]


## Name des Knotens an der Figur ("Hair_bob", "Hat_sun", "Cloth_tshirt" – so suchen ihn andere Scripts, z. B. die
## Kopfhöhe in ChibiPasserbyModel.head_metrics).
func node_name() -> String:
	if slot == Slot.HAIR:
		return "Hair_" + String(id).trim_prefix("hair_")
	if slot == Slot.HAT:
		return "Hat_" + String(id).trim_prefix("hat_")
	return "Cloth_" + String(id)
