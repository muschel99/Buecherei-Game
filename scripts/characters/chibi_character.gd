@tool
class_name ChibiCharacter
extends Node3D
## Chibi-Figur (seit Etappe 5c): einer der sechs Grundkörper (Frau/Mann, klein/mittel/groß) aus
## assets/models/characters/chibi/, gebaut von tools/blender/build_chibi.py.
##
## Körperform: body_shape von -1 (dünn) über 0 (mittel) bis 1 (dick) – Formregler im Modell.
## Gesicht: gezeichnet (Shader chibi_face.gdshader). Ausdruck, Blickrichtung, Blinzeln und
## Sprechen sind Eigenschaften dieses Knotens und lassen sich mit einem AnimationPlayer
## animieren (z. B. Spur "mood" oder "look"). Mit eyes_override/mouth_override kann eine
## Animation einzelne Teile des Gesichts unabhängig vom Ausdruck setzen (-1 = vom Ausdruck).
## Kleidung und Frisur (seit Schritt 1 „Kleiderschrank“ von .scratch/outfits): jedes Stück ist eine eigene Datei
## (Datenblätter in data/clothes/, Klasse Wardrobe). top, bottom, shoes und hair wählen aus; die Figur lädt nur, was sie
## trägt, und hängt es als Knoten "Cloth_…" bzw. "Hair_…" an ihr Skelett. Die Farben sind Instanz-Werte.
## Haar-Physik (seit dem 11.12.2026): Hat die Frisur Feder-Knochen (lange Haare, Zöpfe, Pferdeschwänze), kommen deren Knochen
## zum Skelett dazu, und ein ChibiHairPhysics-Knoten lässt sie schwingen (nicht im Editor).

enum Figure { FEMALE_SMALL, FEMALE_MEDIUM, FEMALE_TALL, MALE_SMALL, MALE_MEDIUM, MALE_TALL }
const FIGURE_FILES: Array[String] = [
	"res://assets/models/characters/chibi/female_small.glb",
	"res://assets/models/characters/chibi/female_medium.glb",
	"res://assets/models/characters/chibi/female_tall.glb",
	"res://assets/models/characters/chibi/male_small.glb",
	"res://assets/models/characters/chibi/male_medium.glb",
	"res://assets/models/characters/chibi/male_tall.glb",
]

# Felder der Atlanten – Reihenfolge wie in tools/blender/chibi_face.py
const EYE_FRAMES: Array[String] = ["open", "half", "closed", "happy", "wide", "sad", "angry", "soft", "annoyed",
	"squeeze", "cry", "teary"]
const IRIS_FRAMES: Array[String] = ["normal", "heart", "sparkle", "spiral", "small", "star"]
const BROW_FRAMES: Array[String] = ["neutral", "raised", "worried", "angry", "sad", "flat", "focused", "relaxed"]
const MOUTH_FRAMES: Array[String] = ["smile", "smile_wide", "open_smile", "laugh", "o", "O", "flat", "frown",
	"cat", "wavy", "sad_open", "smirk", "talk_a", "talk_e", "talk_o", "pout", "grin", "bleh", "shout", "triangle"]

## Augenformen: Frauen süß / elegant / lebhaft, Männer sanft / cool / fröhlich.
enum EyeShape { SHAPE_1, SHAPE_2, SHAPE_3 }

## Kleidung und Frisuren (Namen der Knoten im Modell: "Cloth_" bzw. "Hair_" + Name).
enum Top { NONE, TSHIRT, SWEATER }
enum Bottom { NONE, TROUSERS, SKIRT }
enum Hair { NONE, BOB, BUN, PIGTAILS, SHORT }
const TOP_NAMES: Array[String] = ["", "tshirt", "sweater"]
const BOTTOM_NAMES: Array[String] = ["", "trousers", "skirt"]
const HAIR_NAMES: Array[String] = ["", "bob", "bun", "pigtails", "short"]

enum Mood { NEUTRAL, HAPPY, LAUGH, CONTENT, GRIN, EXCITED, LOVE, STARSTRUCK, WINK, CHEEKY, SURPRISED,
	SHOCKED, SAD, TEARY, CRYING, ANGRY, FURIOUS, ANNOYED, SMUG, WORRIED, EMBARRASSED, SHY, THINKING,
	SLEEPY, ASLEEP, DIZZY }
## Ausdruck = [Auge links, Auge rechts, Iris, Augenbrauen, Mund, Wangenröte, Irisgröße, Rotstriche]
## (wie EXPRESSIONS in chibi_face.py)
const MOODS := {
	Mood.NEUTRAL: ["open", "open", "normal", "neutral", "smile", 0.55, 1.0, 0.0],
	Mood.HAPPY: ["soft", "soft", "normal", "relaxed", "open_smile", 0.5, 1.0, 0.0],
	Mood.LAUGH: ["happy", "happy", "normal", "raised", "laugh", 0.7, 1.0, 0.0],
	Mood.CONTENT: ["happy", "happy", "normal", "relaxed", "smile_wide", 0.6, 1.0, 0.0],
	Mood.GRIN: ["soft", "soft", "normal", "raised", "grin", 0.5, 1.0, 0.0],
	Mood.EXCITED: ["open", "open", "sparkle", "raised", "open_smile", 0.6, 1.05, 0.0],
	Mood.LOVE: ["open", "open", "heart", "raised", "cat", 0.9, 1.05, 0.0],
	Mood.STARSTRUCK: ["wide", "wide", "star", "raised", "O", 0.6, 1.0, 0.0],
	Mood.WINK: ["open", "happy", "normal", "raised", "grin", 0.5, 1.0, 0.0],
	Mood.CHEEKY: ["happy", "open", "normal", "raised", "bleh", 0.5, 1.0, 0.0],
	Mood.SURPRISED: ["wide", "wide", "normal", "raised", "O", 0.2, 0.8, 0.0],
	Mood.SHOCKED: ["wide", "wide", "small", "raised", "triangle", 0.1, 1.0, 0.0],
	Mood.SAD: ["sad", "sad", "normal", "worried", "frown", 0.1, 1.0, 0.0],
	Mood.TEARY: ["teary", "teary", "sparkle", "worried", "wavy", 0.4, 1.0, 0.0],
	Mood.CRYING: ["cry", "cry", "normal", "worried", "sad_open", 0.4, 1.0, 0.0],
	Mood.ANGRY: ["angry", "angry", "normal", "angry", "flat", 0.3, 0.95, 0.0],
	Mood.FURIOUS: ["squeeze", "squeeze", "normal", "angry", "shout", 0.6, 1.0, 0.0],
	Mood.ANNOYED: ["annoyed", "annoyed", "normal", "flat", "flat", 0.1, 1.0, 0.0],
	Mood.SMUG: ["annoyed", "annoyed", "normal", "focused", "smirk", 0.2, 1.0, 0.0],
	Mood.WORRIED: ["open", "open", "normal", "worried", "wavy", 0.3, 0.9, 0.0],
	Mood.EMBARRASSED: ["soft", "soft", "normal", "worried", "wavy", 0.9, 1.0, 1.0],
	Mood.SHY: ["open", "open", "normal", "sad", "pout", 0.8, 1.0, 1.0],
	Mood.THINKING: ["open", "half", "normal", "focused", "pout", 0.2, 1.0, 0.0],
	Mood.SLEEPY: ["half", "half", "normal", "relaxed", "o", 0.2, 1.0, 0.0],
	Mood.ASLEEP: ["closed", "closed", "normal", "relaxed", "o", 0.3, 1.0, 0.0],
	Mood.DIZZY: ["open", "open", "spiral", "worried", "wavy", 0.2, 1.0, 0.0],
}
## Bei diesen Augen wird geblinzelt (bei geschlossenen/lachenden nicht).
const BLINKING_EYES: Array[String] = ["open", "wide", "sad", "angry", "soft", "annoyed", "teary", "half"]
const TALK_MOUTHS: Array[String] = ["talk_a", "talk_e", "talk_o", "smile", "talk_a", "flat"]
## Beim locker Hängenlassen übernimmt das Schlüsselbein so viele Grad (wenig – sonst hängen die
## Schultern), der Ellbogen ist leicht gebeugt.
const SHOULDER_SHARE := 6.0
const ELBOW_RELAX := 12.0
## Dicke Figuren lassen die Arme so viel Grad weniger tief hängen (sonst liegen sie am Bauch).
const FAT_RELAX_LESS := 8.0
## So weit auf den Arm hinaus hat die Haut unter einem Oberteil dessen Farbe (Wert d im Haut-Shader: 0,988 hinter der Schulter,
## 1,988 am Handgelenk): unter langen Ärmeln bis hinter den Ellbogen, unter kurzen 4 bis 7 cm hinter das Schultergelenk (das
## T-Shirt reicht 7,5 cm weit) – bei kräftigen Figuren sah man in der Achsel sonst Haut durch eine Falte. Nie genau 1.
const SLEEVE_LONG := 1.5
const SLEEVE_SHORT := 0.95

const SKIN_SHADER := preload("res://assets/shaders/chibi_skin.gdshader")
const FACE_SHADER := preload("res://assets/shaders/chibi_face.gdshader")
const CLOTH_SHADER := preload("res://assets/shaders/chibi_cloth.gdshader")
const HAIR_SHADER := preload("res://assets/shaders/chibi_hair.gdshader")
const FACE_DIR := "res://assets/textures/characters/chibi_face/"
## Namen der Figuren in den Kleidungs-Dateien (Reihenfolge wie Figure)
const FIGURE_NAMES: Array[String] = ["female_small", "female_medium", "female_tall", "male_small", "male_medium",
	"male_tall"]

@export var figure: Figure = Figure.FEMALE_MEDIUM:
	set(value):
		figure = value
		_rebuild()
## -1 = dünn, 0 = mittel, 1 = dick (Zwischenwerte gehen auch).
@export_range(-1.0, 1.0, 0.01) var body_shape: float = 0.0:
	set(value):
		body_shape = value
		_apply_shape()
		_apply_pose()
@export var skin_color: Color = Color(0.95, 0.80, 0.68):
	set(value):
		skin_color = value
		_apply_colors()
## Farbe der aufgemalten Unterwäsche.
@export var cloth_color: Color = Color(0.90, 0.89, 0.87):
	set(value):
		cloth_color = value
		_apply_colors()
@export var iris_color: Color = Color(0.42, 0.28, 0.20):
	set(value):
		iris_color = value
		_apply_colors()
## Farbe der Augenbrauen (später passend zu den Haaren).
@export var brow_color: Color = Color(0.30, 0.22, 0.18):
	set(value):
		brow_color = value
		_apply_colors()

@export_group("Kleidung")
## Was die Figur trägt (seit Schritt 1 „Kleiderschrank“ von .scratch/outfits): id eines Stücks aus data/clothes/ →
## Farbe. Je Platz am Körper (ClothingData.Slot) höchstens ein Stück – stehen zwei für denselben Platz darin, gilt das
## letzte. Im Code lieber wear(), take_off() und worn() benutzen (das Wörterbuch nie direkt ändern).
@export var outfit: Dictionary[StringName, Color] = {}:
	set(value):
		outfit = value
		_apply_outfit()
## Muster im Stoff (seit Schritt 3 von .scratch/outfits): id eines getragenen Stücks → Muster (ClothPattern; Vorlagen in
## data/patterns/ hierher ziehen oder „Neues ClothPattern“ mit eigenen Farben). Stücke ohne Eintrag sind einfarbig.
@export var patterns: Dictionary[StringName, ClothPattern] = {}:
	set(value):
		# Änderungen an einem Muster (Farben im Inspektor) gleich zeigen
		for p: ClothPattern in patterns.values():
			if p and p.changed.is_connected(_apply_outfit):
				p.changed.disconnect(_apply_outfit)
		patterns = value
		for p: ClothPattern in patterns.values():
			if p and not p.changed.is_connected(_apply_outfit):
				p.changed.connect(_apply_outfit)
		_apply_outfit()

## Abkürzungen für die Grundstücke (wie vor dem Kleiderschrank, z. B. für Passanten): setzen = an- oder ausziehen.
## Trägt die Figur auf dem Platz ein anderes Stück, liefern sie NONE bzw. false.
var top: Top:
	get:
		return maxi(TOP_NAMES.find(String(worn(ClothingData.Slot.TOP))), 0) as Top
	set(value):
		_set_basic(ClothingData.Slot.TOP, TOP_NAMES[value])
var bottom: Bottom:
	get:
		return maxi(BOTTOM_NAMES.find(String(worn(ClothingData.Slot.BOTTOM))), 0) as Bottom
	set(value):
		_set_basic(ClothingData.Slot.BOTTOM, BOTTOM_NAMES[value])
var shoes: bool:
	get:
		return worn(ClothingData.Slot.SHOES) != &""
	set(value):
		if value != shoes:
			_set_basic(ClothingData.Slot.SHOES, "shoes" if value else "")
var hair: Hair:
	get:
		return maxi(HAIR_NAMES.find(String(worn(ClothingData.Slot.HAIR)).trim_prefix("hair_")), 0) as Hair
	set(value):
		_set_basic(ClothingData.Slot.HAIR, "hair_" + HAIR_NAMES[value] if value != Hair.NONE else "")
## Farbe des Stücks auf dem Platz; ohne Stück merkt sie sich die Farbe fürs nächste Anziehen.
var top_color: Color:
	get:
		return _slot_color(ClothingData.Slot.TOP)
	set(value):
		_set_slot_color(ClothingData.Slot.TOP, value)
var bottom_color: Color:
	get:
		return _slot_color(ClothingData.Slot.BOTTOM)
	set(value):
		_set_slot_color(ClothingData.Slot.BOTTOM, value)
var shoe_color: Color:
	get:
		return _slot_color(ClothingData.Slot.SHOES)
	set(value):
		_set_slot_color(ClothingData.Slot.SHOES, value)
var hair_color: Color:
	get:
		return _slot_color(ClothingData.Slot.HAIR)
	set(value):
		_set_slot_color(ClothingData.Slot.HAIR, value)

@export_group("Gesicht")
## Augenform (1–3, je Geschlecht verschieden).
@export var eye_shape: EyeShape = EyeShape.SHAPE_1:
	set(value):
		eye_shape = value
		_apply_face()
@export var mood: Mood = Mood.NEUTRAL:
	set(value):
		mood = value
		_apply_face()
## Blickrichtung der Augen (-1..1 je Achse; x = zur linken Gesichtsseite der Figur).
@export var look: Vector2 = Vector2.ZERO:
	set(value):
		look = value
		if _body:
			_body.set_instance_shader_parameter("look", look)
## Augen unabhängig vom Ausdruck (-1 = vom Ausdruck, sonst Nummer in EYE_FRAMES).
@export_range(-1, 11) var eyes_override: int = -1:
	set(value):
		eyes_override = value
		_apply_face()
## Mund unabhängig vom Ausdruck (-1 = vom Ausdruck, sonst Nummer in MOUTH_FRAMES).
@export_range(-1, 19) var mouth_override: int = -1:
	set(value):
		mouth_override = value
		_apply_face()
## Gebaut sind die Figuren in T-Pose (Arme waagerecht, für Mixamo). Ohne Animation lässt die
## Figur die Arme um so viele Grad locker hängen (0 = T-Pose).
@export_range(0.0, 85.0) var relaxed_arms: float = 57.0:
	set(value):
		relaxed_arms = value
		_apply_pose()
@export var auto_blink: bool = true
@export var talking: bool = false
## Haar-Physik: drinnen weht kein Wind (Passerby setzt das in der Bücherei), im Auto auch kein Fahrtwind (VehicleModel).
var hair_indoors := false:
	set(value):
		hair_indoors = value
		if _hair_physics:
			_hair_physics.indoors = value
var hair_in_vehicle := false:
	set(value):
		hair_in_vehicle = value
		if _hair_physics:
			_hair_physics.in_vehicle = value

var _model: Node3D
var _body: MeshInstance3D
var _skeleton: Skeleton3D
## Farben je Platz am Körper fürs nächste Anziehen (top_color usw., solange dort nichts getragen wird)
var _slot_colors := {
	ClothingData.Slot.HAIR: Color(0.36, 0.23, 0.14),
	ClothingData.Slot.TOP: Color(0.86, 0.80, 0.62),
	ClothingData.Slot.BOTTOM: Color(0.30, 0.34, 0.46),
	ClothingData.Slot.SHOES: Color(0.38, 0.25, 0.16),
	ClothingData.Slot.HAT: Color(0.80, 0.45, 0.20),
	ClothingData.Slot.JACKET: Color(0.66, 0.47, 0.32),
	ClothingData.Slot.FACE: Color(0.35, 0.22, 0.12),
	ClothingData.Slot.BEARD: Color(0.92, 0.90, 0.86),
	ClothingData.Slot.NECK: Color(0.72, 0.30, 0.22),
}
## Getragene Kleidungsstücke und Frisur: Knotenname ("Cloth_tshirt", "Hair_bob" …) → MeshInstance3D
var _pieces := {}
var _shape_modifier: ChibiShapeModifier
## So weit rückt die Haut unter der Kleidung beim Zeichnen nach hinten (_apply_layers)
var _skin_back := 0.0
## Haar-Physik der getragenen Frisur (null = Frisur ohne Feder-Knochen)
var _hair_physics: ChibiHairPhysics
var _blink_wait := 2.0
var _blink_t := -1.0
var _talk_t := 0.0
var _talk_mouth := ""

static var _materials := {}


func _ready() -> void:
	_rebuild()


func is_female() -> bool:
	return figure <= Figure.FEMALE_TALL


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _model:
		_model.queue_free()
		_model = null
	_body = null
	_pieces.clear()
	_hair_physics = null
	var scene := load(FIGURE_FILES[figure]) as PackedScene
	if scene == null:
		return
	_model = scene.instantiate()
	_model.name = "Model"
	add_child(_model)
	_skeleton = _model.find_child("Skeleton3D", true, false) as Skeleton3D
	_add_shape_modifier()
	for mesh_instance in _model.find_children("*", "MeshInstance3D", true, false):
		var mi := mesh_instance as MeshInstance3D
		var is_body := false
		for i in mi.mesh.get_surface_count():
			var mat_name := mi.mesh.surface_get_material(i).resource_name if mi.mesh.surface_get_material(i) else ""
			if mat_name.begins_with("face"):
				mi.set_surface_override_material(i, _material("face"))
				is_body = true
			elif mat_name.begins_with("skin"):
				mi.set_surface_override_material(i, _material("skin"))
				is_body = true
			elif mat_name.begins_with("cloth"):
				mi.set_surface_override_material(i, _material("cloth"))
			elif mat_name.begins_with("hair"):
				mi.set_surface_override_material(i, _material("hair"))
		if is_body:
			_body = mi
		elif mi.name.begins_with("Cloth_") or mi.name.begins_with("Hair_"):
			# ältere Figur-Dateien hatten die Kleidung noch eingebaut – die kommt jetzt aus dem Kleiderschrank
			mi.get_parent().remove_child(mi)
			mi.queue_free()
	_apply_shape()
	_apply_colors()
	_apply_face()
	_apply_outfit()
	_apply_pose()


## Kleidung aus outfit anziehen, alles andere ablegen; Farben setzen.
func _apply_outfit() -> void:
	if _model == null or _skeleton == null:
		return
	_dress(outfit)
	_apply_cloth_colors()
	_update_hair_physics()


## Ein Stück anziehen (ersetzt, was auf demselben Platz am Körper getragen wird); pattern = Muster im Stoff (null =
## einfarbig).
func wear(id: StringName, color: Color, pattern: ClothPattern = null) -> void:
	var data := Wardrobe.item(id)
	if data == null:
		push_warning("ChibiCharacter: Kleidungsstück '%s' fehlt in data/clothes/." % id)
		return
	var next: Dictionary[StringName, Color] = {}
	for other: StringName in outfit:
		var other_data := Wardrobe.item(other)
		if other != id and (other_data == null or other_data.slot != data.slot):
			next[other] = outfit[other]
	next[id] = color
	_slot_colors[data.slot] = color
	var next_patterns: Dictionary[StringName, ClothPattern] = {}
	for other: StringName in patterns:
		if next.has(other) and other != id:
			next_patterns[other] = patterns[other]
	if pattern:
		next_patterns[id] = pattern
	patterns = next_patterns
	outfit = next


## Ausziehen, was auf diesem Platz am Körper getragen wird.
func take_off(slot: ClothingData.Slot) -> void:
	var id := worn(slot)
	if id == &"":
		return
	if patterns.has(id):
		var rest: Dictionary[StringName, ClothPattern] = patterns.duplicate()
		rest.erase(id)
		patterns = rest
	var next: Dictionary[StringName, Color] = outfit.duplicate()
	next.erase(id)
	outfit = next


## Alles ausziehen – vor einem ganz neuen Aussehen mit anderem Körper: Sonst trüge er kurz noch die alten Sachen, die es für ihn
## vielleicht gar nicht gibt (Kurzhaar nur für Männer, Bob nur für Frauen). Die gemerkten Farben je Platz bleiben.
func undress() -> void:
	var plain: Dictionary[StringName, ClothPattern] = {}
	var nothing: Dictionary[StringName, Color] = {}
	patterns = plain
	outfit = nothing


## id des Stücks auf diesem Platz am Körper (leer = nichts).
func worn(slot: ClothingData.Slot) -> StringName:
	var found := &""
	for id: StringName in outfit:
		var data := Wardrobe.item(id)
		if data and data.slot == slot:
			found = id   # das letzte gilt (wie in _dress)
	return found


## Trägt die Figur einen Rock (ein Stück mit der Form „sit“ fürs Sitzen)?
func wears_skirt() -> bool:
	for node_name: String in _pieces:
		var mi: MeshInstance3D = _pieces[node_name]
		if mi.find_blend_shape_by_name("sit") >= 0:
			return true
	return false


## Grundstück auf einem Platz an- (id) oder ausziehen (leer), in der gemerkten Farbe des Platzes.
func _set_basic(slot: ClothingData.Slot, id: String) -> void:
	if id == "":
		take_off(slot)
	elif worn(slot) != StringName(id):
		wear(StringName(id), _slot_colors[slot])


func _slot_color(slot: ClothingData.Slot) -> Color:
	var id := worn(slot)
	return outfit[id] if id != &"" else _slot_colors[slot]


func _set_slot_color(slot: ClothingData.Slot, color: Color) -> void:
	_slot_colors[slot] = color
	var id := worn(slot)
	if id == &"" or outfit[id] == color:
		return
	var next: Dictionary[StringName, Color] = outfit.duplicate()
	next[id] = color
	outfit = next


## Genau diese Stücke tragen (id → Farbe): fehlende aus dem Kleiderschrank anhängen, übrige ablegen.
func _dress(wanted: Dictionary) -> void:
	# je Platz am Körper gilt das letzte Stück
	var by_slot := {}
	for id: StringName in wanted:
		var data := Wardrobe.item(id)
		if data == null:
			push_warning("ChibiCharacter: Kleidungsstück '%s' fehlt in data/clothes/." % id)
			continue
		by_slot[data.slot] = data
	var keep := {}
	for slot: int in by_slot:
		var data: ClothingData = by_slot[slot]
		var id := data.id
		var node_name := data.node_name()
		var mi: MeshInstance3D = _pieces.get(node_name)
		if mi == null:
			mi = _attach_piece(data)
			if mi == null:
				continue
		keep[node_name] = true
		var pattern: ClothPattern = patterns.get(id)
		mi.set_instance_shader_parameter("base_color", _fabric_color(id, wanted[id]))
		if mi.name.begins_with("Cloth_"):
			mi.set_instance_shader_parameter("pattern_kind", int(pattern.kind) if pattern else 0)
			if pattern:
				mi.set_instance_shader_parameter("pattern_color_a", pattern.color_a)
				mi.set_instance_shader_parameter("pattern_color_b", pattern.color_b)
				mi.set_instance_shader_parameter("pattern_scale", pattern.scale)
		if data.sole:
			mi.set_instance_shader_parameter("sole_color",
				data.sole_color if data.sole_color.a > 0.0 else GameConfig.chibi_sole_color)
			mi.set_instance_shader_parameter("sole_height",
				data.sole_height if data.sole_height > 0.0 else GameConfig.chibi_sole_height)
	for node_name: String in _pieces.keys():
		if keep.has(node_name):
			continue
		var old: MeshInstance3D = _pieces[node_name]
		_pieces.erase(node_name)
		old.get_parent().remove_child(old)
		old.queue_free()
	# unter Hut und Mütze liegt das Haar flacher am Kopf (Formregler „hat“ der Frisuren, chibi_hair.under_hat)
	if by_slot.has(ClothingData.Slot.HAIR):
		var hair_piece: MeshInstance3D = _pieces.get((by_slot[ClothingData.Slot.HAIR] as ClothingData).node_name())
		if hair_piece:
			_set_blend(hair_piece, "hat", 1.0 if by_slot.has(ClothingData.Slot.HAT) else 0.0)
	_apply_layers(by_slot)
	# unter einer Jacke mit langen Ärmeln die Ärmel des Oberteils ausblenden (seit Schritt 4e)
	if by_slot.has(ClothingData.Slot.TOP):
		var top_piece: MeshInstance3D = _pieces.get((by_slot[ClothingData.Slot.TOP] as ClothingData).node_name())
		if top_piece:
			top_piece.set_instance_shader_parameter("hide_sleeves", 1.0 if _jacket_hides_sleeves() else 0.0)


## Wie weit jede Kleidungslage beim Zeichnen nach hinten rückt, damit in keiner Haltung die innere durch die äußere sticht
## (chibi_layers.gdshaderinc): je Lage darüber GameConfig.chibi_layer_gap. by_slot: Platz am Körper → ClothingData.
func _apply_layers(by_slot: Dictionary) -> void:
	var gap := GameConfig.chibi_layer_gap
	var order: Array[ClothingData] = []
	for slot: ClothingData.Slot in [ClothingData.Slot.JACKET, ClothingData.Slot.TOP, ClothingData.Slot.BOTTOM]:
		if by_slot.has(slot):
			order.append(by_slot[slot])
	order.sort_custom(_outer_first)
	var back := {}   # Platz am Körper → so weit nach hinten (m)
	for i in order.size():
		back[order[i].slot] = gap * i
	var bottom: ClothingData = by_slot.get(ClothingData.Slot.BOTTOM)
	var torso := float(back.get(ClothingData.Slot.TOP, 0.0)) + gap
	var legs := float(back.get(ClothingData.Slot.BOTTOM, 0.0)) + gap
	# der Schaft der Schuhe steckt in langen Hosen; unter einem Rock berühren sich die beiden nicht
	if bottom and bottom.legs == ClothingData.Legs.LONG:
		back[ClothingData.Slot.SHOES] = legs
		legs += gap
	# Schal und Maßband liegen auf allem
	back[ClothingData.Slot.NECK] = -0.75 * gap
	for slot: int in by_slot:
		var mi: MeshInstance3D = _pieces.get((by_slot[slot] as ClothingData).node_name())
		if mi and mi.name.begins_with("Cloth_"):
			mi.set_instance_shader_parameter("layer_back", float(back.get(slot, 0.0)))
	# die Haut darunter noch weiter (gepackt in cloth_color.a, siehe chibi_skin.gdshader: ganze mm am Rumpf, Rest = Beine)
	_skin_back = roundf(torso * 1000.0) + clampf(legs * 10.0, 0.0, 0.99) if not order.is_empty() else 0.0


static func _outer_first(a: ClothingData, b: ClothingData) -> bool:
	return a.layer() > b.layer()


## Ein Stück aus dem Kleiderschrank an das Skelett hängen (Netz und Skin teilen sich alle Figuren gleicher Größe).
func _attach_piece(data: ClothingData) -> MeshInstance3D:
	var found := Wardrobe.mesh_for(data, FIGURE_NAMES[figure])
	if found.is_empty():
		return null
	# Frisur mit Feder-Knochen: die Knochen ihrer Ketten erst ans Skelett (der Skin sucht sie beim Anhängen nach Namen)
	if found.size() > 2:
		_add_hair_bones((found[2] as Dictionary).get("bones", []))
	var mi := MeshInstance3D.new()
	mi.name = data.node_name()
	mi.mesh = found[0]
	mi.skin = found[1]
	for i in mi.mesh.get_surface_count():
		var mat := mi.mesh.surface_get_material(i)
		var mat_name := mat.resource_name if mat else ""
		mi.set_surface_override_material(i, _material("hair" if mat_name.begins_with("hair") else "cloth"))
	if data.keep_detail:
		# Kleidung nie vereinfachen (seit Etappe 6j): der Saum wird im Shader genau an der Schnittlinie
		# abgeschnitten – vereinfachte Netze in der Ferne hätten wieder einen zackigen Saum
		mi.lod_bias = 100.0
	if _body:
		mi.cast_shadow = _body.cast_shadow
		mi.layers = _body.layers
	_skeleton.add_child(mi)
	mi.skeleton = NodePath("..")
	_pieces[String(mi.name)] = mi
	_set_blend(mi, "thin", maxf(-body_shape, 0.0))
	_set_blend(mi, "fat", maxf(body_shape, 0.0))
	return mi


## Knochen der Ketten einer Frisur ans Skelett (bones aus Wardrobe.mesh_for: [Name, Eltern, Ruhelage]). Knochen lassen sich
## nicht wieder entfernen – eine andere Frisur nutzt vorhandene mit neuer Ruhelage, übrige bleiben ohne Gewichte stehen.
func _add_hair_bones(bones: Array) -> void:
	if _skeleton == null:
		return
	for entry: Array in bones:
		if _skeleton.find_bone(entry[0]) < 0:
			_skeleton.add_bone(entry[0])
	for entry: Array in bones:
		var bone := _skeleton.find_bone(entry[0])
		_skeleton.set_bone_parent(bone, _skeleton.find_bone(entry[1]))
		_skeleton.set_bone_rest(bone, entry[2])
		_skeleton.reset_bone_pose(bone)


## Haar-Physik zur getragenen Frisur anlegen, erneuern oder entfernen.
func _update_hair_physics() -> void:
	if _skeleton == null:
		return
	var data := Wardrobe.item(worn(ClothingData.Slot.HAIR))
	var rig := {}
	if data:
		var found := Wardrobe.mesh_for(data, FIGURE_NAMES[figure])
		if found.size() > 2:
			rig = found[2]
	if rig.is_empty() or Engine.is_editor_hint() or not GameConfig.chibi_hair_physics:
		if _hair_physics:
			_hair_physics.get_parent().remove_child(_hair_physics)
			_hair_physics.queue_free()
			_hair_physics = null
		return
	if _hair_physics and _hair_physics.rig == rig:
		_hair_physics.stiffness_scale = data.hair_stiffness
		return
	if _hair_physics:
		_hair_physics.get_parent().remove_child(_hair_physics)
		_hair_physics.queue_free()
	_hair_physics = ChibiHairPhysics.new()
	_hair_physics.name = "HairPhysics"
	_hair_physics.indoors = hair_indoors
	_hair_physics.in_vehicle = hair_in_vehicle
	_skeleton.add_child(_hair_physics)
	_hair_physics.setup(rig, body_shape, data.hair_stiffness)


## Knochen drehen (ab der Ruhelage): turns = [[Knochen, Achse, Grad], …] – Achsen wie die Figur in
## T-Pose (x = linke Seite der Figur, y oben, z vorn). Mehrere Einträge für denselben Knochen
## werden nacheinander angewendet. Knochen, die nicht vorkommen, bleiben, wie sie sind.
func set_bone_turns(turns: Array) -> void:
	if _skeleton == null:
		return
	var per_bone := {}
	for t in turns:
		var bone := _skeleton.find_bone(t[0])
		if bone < 0:
			continue
		var turn := Basis(t[1], deg_to_rad(t[2]))
		per_bone[bone] = turn * per_bone.get(bone, Basis.IDENTITY)
	for bone in per_bone:
		var rest_global := _skeleton.get_bone_global_rest(bone).basis
		var local := Quaternion(rest_global.inverse() * per_bone[bone] * rest_global)
		_skeleton.set_bone_pose_rotation(bone, _skeleton.get_bone_rest(bone).basis.get_rotation_quaternion() * local)


## Drehungen der locker hängenden Arme (für set_bone_turns; Animationen bauen darauf auf).
func relaxed_arm_turns() -> Array:
	var angle := maxf(relaxed_arms - FAT_RELAX_LESS * maxf(body_shape, 0.0), 0.0)
	var share := minf(SHOULDER_SHARE, angle)
	var elbow := ELBOW_RELAX * minf(angle / 30.0, 1.0)
	var out := []
	for side in [["Left", -1.0], ["Right", 1.0]]:
		out.append([side[0] + "Shoulder", Vector3.BACK, share * side[1]])
		out.append([side[0] + "UpperArm", Vector3.BACK, (angle - share) * side[1]])
		out.append([side[0] + "LowerArm", Vector3.UP, elbow * side[1]])
	return out


## Dünn/dick: Arme und Beine samt Gelenken verschieben (Werte aus der Figur, gebaut von
## tools/blender/build_chibi.py; Godot liest sie als Metadaten "extras" am Skelett-Knoten).
func _add_shape_modifier() -> void:
	_shape_modifier = null
	var skeleton := _model.find_child("Skeleton3D", true, false) as Skeleton3D
	if skeleton == null:
		return
	var extras: Dictionary = {}
	for node in [skeleton, skeleton.get_parent()]:
		if node and node.has_meta("extras"):
			extras = node.get_meta("extras")
	var offsets: Dictionary = extras.get("chibi_bone_offsets", {})
	_shape_modifier = ChibiShapeModifier.new()
	_shape_modifier.name = "ShapeModifier"
	for shape in ["fat", "thin"]:
		var table := {}
		var source: Dictionary = offsets.get(shape, {})
		for bone in source:
			var v: Array = source[bone]
			table[bone] = Vector3(v[0], v[1], v[2])
		if shape == "fat":
			_shape_modifier.offsets_fat = table
		else:
			_shape_modifier.offsets_thin = table
	skeleton.add_child(_shape_modifier)


## Arme locker hängen lassen (nur ohne Animation sinnvoll – eine Animation überschreibt das):
## das Schlüsselbein dreht ein kleines Stück mit, der Oberarm den Rest; Ellbogen leicht gebeugt.
func _apply_pose() -> void:
	set_bone_turns(relaxed_arm_turns())


## Gemeinsame Materialien (einmal für alle Figuren; Farben kommen als Instanz-Werte).
static func _material(kind: String) -> ShaderMaterial:
	if _materials.has(kind):
		return _materials[kind]
	var mat := ShaderMaterial.new()
	if kind == "face":
		mat.shader = FACE_SHADER
		mat.set_shader_parameter("eye_lines", load(FACE_DIR + "face_eyes.png"))
		mat.set_shader_parameter("eye_masks", load(FACE_DIR + "face_eye_masks.png"))
		mat.set_shader_parameter("iris_tex", load(FACE_DIR + "face_iris.png"))
		mat.set_shader_parameter("brow_tex", load(FACE_DIR + "face_brows.png"))
		mat.set_shader_parameter("mouth_tex", load(FACE_DIR + "face_mouths.png"))
	elif kind == "cloth":
		mat.shader = CLOTH_SHADER
	elif kind == "hair":
		mat.shader = HAIR_SHADER
	else:
		mat.shader = SKIN_SHADER
	_materials[kind] = mat
	return mat


func _apply_shape() -> void:
	for mi in _all_meshes():
		_set_blend(mi, "thin", maxf(-body_shape, 0.0))
		_set_blend(mi, "fat", maxf(body_shape, 0.0))
	if _shape_modifier:
		_shape_modifier.body_shape = body_shape
	if _hair_physics:
		_hair_physics.set_body_shape(body_shape)


func _set_blend(mi: MeshInstance3D, shape_name: String, value: float) -> void:
	var idx := mi.find_blend_shape_by_name(shape_name)
	if idx >= 0:
		mi.set_blend_shape_value(idx, value)


func _apply_colors() -> void:
	if _body:
		_body.set_instance_shader_parameter("base_color", skin_color)
		_body.set_instance_shader_parameter("iris_color", iris_color)
		_body.set_instance_shader_parameter("brow_color", brow_color)
		_apply_cloth_colors()


## Rock im Sitzen (seit Etappe 6j): 0 = weite Glocke (stehen, gehen), 1 = eng um die Oberschenkel gelegt.
func set_skirt_sit(value: float) -> void:
	for node_name: String in _pieces:
		_set_blend(_pieces[node_name], "sit", clampf(value, 0.0, 1.0))


## Farben, die der Körper unter der Kleidung bekommt.
func _apply_cloth_colors() -> void:
	if _body:
		_body.set_instance_shader_parameter("cloth_color", Color(cloth_color, _skin_back))
		_body.set_instance_shader_parameter("lower_cloth_color", _lower_cloth_color())
		_body.set_instance_shader_parameter("upper_cloth_color", _upper_cloth_color())


## Grundfarbe, die man am Stück sieht: die aus dem Outfit – außer sein Muster bringt eine eigene mit (z. B. Karo, Jeans).
func _fabric_color(id: StringName, color: Color) -> Color:
	var pattern: ClothPattern = patterns.get(id)
	return pattern.base_color if pattern and pattern.base_color.a > 0.0 else color


## Unter einem Oberteil haben Rumpf und Achseln dessen Farbe: Bei kräftigen Figuren drückte in der Achsel Haut durch den Stoff.
## Die Deckkraft sagt dem Haut-Shader, wie weit auf den Arm hinaus (1 = kein Oberteil). Unter einer Jacke mit langen Ärmeln
## (Strickjacke, Blazer) bis hinter den Ellbogen, auch über einem T-Shirt.
func _upper_cloth_color() -> Color:
	var id := worn(ClothingData.Slot.TOP)
	var data := Wardrobe.item(id) if id != &"" else null
	if data == null:
		return Color(cloth_color, 1.0)
	var long := not data.short_sleeves or _jacket_hides_sleeves()
	return Color(_fabric_color(id, top_color), SLEEVE_LONG if long else SLEEVE_SHORT)


## Trägt die Figur eine Jacke, unter der die Ärmel des Oberteils verschwinden (Strickjacke)?
func _jacket_hides_sleeves() -> bool:
	var id := worn(ClothingData.Slot.JACKET)
	var data := Wardrobe.item(id) if id != &"" else null
	return data != null and data.hides_top_sleeves


## Unterhose: unter Rock und Hose in deren Farbe (etwas dunkler, unter dem Rock wie ein Hosenrock) –
## beim Sitzen sieht man unter dem Rock nur Stoff im Schatten, und wo die Wäsche in der Hüftbeuge
## durch die Hose drückt, fällt sie nicht auf.
func _lower_cloth_color() -> Color:
	var id := worn(ClothingData.Slot.BOTTOM)
	var data := Wardrobe.item(id) if id != &"" else null
	if data == null or data.legs == ClothingData.Legs.NONE:
		return cloth_color
	var color := _fabric_color(id, bottom_color)
	if data.legs == ClothingData.Legs.LONG and shoes:
		# lange Hose: die Beine darunter ganz in ihrer Farbe (Deckkraft 0 = Zeichen für den Haut-Shader)
		return Color(color.r, color.g, color.b, 0.0)
	return color.darkened(GameConfig.chibi_skort_darken)


func _apply_face() -> void:
	if _body == null:
		return
	var e: Array = MOODS[mood]
	var eyes: Array[String] = [e[0], e[1]]
	for i in 2:
		if eyes_override >= 0:
			eyes[i] = EYE_FRAMES[eyes_override]
		if _blink_t >= 0.0 and eyes[i] in BLINKING_EYES:
			# Blinzeln: halb – zu – halb
			var t := _blink_t / GameConfig.chibi_blink_time
			eyes[i] = "closed" if t > 0.3 and t < 0.7 else "half"
	var mouth: String = e[4]
	if talking and _talk_mouth != "":
		mouth = _talk_mouth
	if mouth_override >= 0:
		mouth = MOUTH_FRAMES[mouth_override]
	_body.set_instance_shader_parameter("eye_set", (0 if is_female() else 3) + int(eye_shape))
	_body.set_instance_shader_parameter("eye_frame", EYE_FRAMES.find(eyes[0]))
	_body.set_instance_shader_parameter("eye_frame_r", EYE_FRAMES.find(eyes[1]))
	_body.set_instance_shader_parameter("iris_frame", IRIS_FRAMES.find(e[2]))
	_body.set_instance_shader_parameter("brow_frame", BROW_FRAMES.find(e[3]))
	_body.set_instance_shader_parameter("mouth_frame", MOUTH_FRAMES.find(mouth))
	_body.set_instance_shader_parameter("blush", e[5])
	_body.set_instance_shader_parameter("iris_scale", e[6])
	_body.set_instance_shader_parameter("blush_lines", e[7])
	_body.set_instance_shader_parameter("look", look)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var changed := false
	if auto_blink:
		if _blink_t >= 0.0:
			_blink_t += delta
			if _blink_t > GameConfig.chibi_blink_time:
				_blink_t = -1.0
				_blink_wait = randf_range(GameConfig.chibi_blink_interval.x, GameConfig.chibi_blink_interval.y)
			changed = true
		else:
			_blink_wait -= delta
			if _blink_wait <= 0.0:
				_blink_t = 0.0
				changed = true
	if talking:
		_talk_t -= delta
		if _talk_t <= 0.0:
			_talk_t = GameConfig.chibi_talk_frame_time * randf_range(0.7, 1.4)
			_talk_mouth = TALK_MOUTHS[randi() % TALK_MOUTHS.size()]
			changed = true
	elif _talk_mouth != "":
		_talk_mouth = ""
		changed = true
	if changed:
		_apply_face()


## Körper und alle Kleidungsstücke (für die Formregler dünn/dick).
func _all_meshes() -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if _body:
		out.append(_body)
	for piece_name in _pieces:
		out.append(_pieces[piece_name])
	return out
