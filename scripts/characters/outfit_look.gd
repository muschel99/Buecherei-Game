class_name OutfitLook
extends Resource
## Ein stimmiger Look für Passanten (seit der Design-Runde „22 Verbesserungen“, Schritt 4f und 8 von .scratch/outfits):
## welche Stücke aus data/clothes/ zusammenpassen und aus welchen Farben und Mustern sie gewürfelt werden.
## Datenblätter in data/looks/<id>.tres – ein neuer Look ist ein neues Datenblatt, kein Code.
## ChibiPasserbyModel.randomize_look wählt je Passant einen Look (pick: Gewicht für Frauen und Männer mal Jahreszeit) und
## würfelt daraus das Outfit (roll). Gleiche Zufallszahlen = gleiches Outfit (Stammgäste behalten ihres).
##
## Regeln beim Würfeln (gelten für jeden Look):
## - nur Stücke, die es für die Figur gibt (ClothingData.female/male); je Platz am Körper höchstens eins
## - not_with in beide Richtungen (z. B. nie die Strickjacke über Pullover, Puffärmel-Bluse oder Latzhose)
## - was nur Hauptfiguren tragen (ClothingData.only_main_characters: Violettas Latzhose und Strohhut …), zieht niemand sonst an
## - only_with: Hüte und Mützen nur über Frisuren, die darunter passen. Hat der Look kein passendes Stück, kommt eins aus dem
##   ganzen Kleiderschrank (bei Frisur, Ober-, Unterteil und Schuhen; Jacke und Hut bleiben dann weg)
## - Oberteil, Unterteil und Jacke nie in derselben Farbe; jedes Muster nur einmal und höchstens ein lautes (Karo, Streifen,
##   Blümchen, Flicken) – Strick, Cord und Jeans passen zu allem
## - bei Regen (raining): Stiefel öfter (ClothingData.rain_proof, GameConfig.passerby_rain_boot_factor), nichts, was nur für
##   trockenes Wetter ist (ClothingData.fair_weather)
## Gibt es keine Datenblätter, würfeln Passanten wie früher aus den Farblisten in GameConfig.

const FOLDER := "res://data/looks/"
## Laute Muster: höchstens eins je Outfit (sonst wird es unruhig)
const LOUD_KINDS: Array[int] = [ClothPattern.Kind.STRIPES, ClothPattern.Kind.TARTAN, ClothPattern.Kind.FLOWERS,
	ClothPattern.Kind.PATCHWORK]

@export var id: StringName = &""
@export var display_name := ""
## Wie oft Frauen bzw. Männer diesen Look tragen (Gewicht, 0 = nie)
@export var weight_female := 1.0
@export var weight_male := 1.0
## Faktor je Jahreszeit (Season.current: "summer", "autumn" …); fehlt sie, gilt 1
@export var season_weights: Dictionary[String, float] = {}

@export_group("Stücke")
## Stücke je Platz am Körper: id aus data/clothes/ → Gewicht. Was es für die Figur nicht gibt, fällt weg.
@export var hair: Dictionary[StringName, float] = {}
@export var tops: Dictionary[StringName, float] = {}
@export var bottoms: Dictionary[StringName, float] = {}
@export var shoes: Dictionary[StringName, float] = {}
## Jacke (Strickjacke): so oft (0–1) und welche
@export_range(0.0, 1.0) var jacket_share := 0.0
@export var jackets: Dictionary[StringName, float] = {}
## Kopfbedeckung: so oft (0–1) und welche (nur über Frisuren, die darunter passen – über Dutt und Schleifen bleibt sie weg)
@export_range(0.0, 1.0) var hat_share := 0.0
@export var hats: Dictionary[StringName, float] = {}

@export_group("Farben und Muster")
## Farben je Platz (die Haarfarbe kommt aus GameConfig.chibi_hair_colors)
@export var top_colors: Array[Color] = []
@export var bottom_colors: Array[Color] = []
@export var shoe_colors: Array[Color] = []
@export var jacket_colors: Array[Color] = []
@export var hat_colors: Array[Color] = []
## So oft (0–1) bekommen Oberteil, Unterteil und Jacke je ein Muster – eins dieser Vorlagen (data/patterns/), sofern es auch im
## Datenblatt des Stücks steht
@export_range(0.0, 1.0) var pattern_share := 0.3
@export var pattern_ids: Array[StringName] = []

static var _all: Array[OutfitLook] = []
static var _loaded := false


## Alle Looks aus data/looks/ (nach id sortiert).
static func all() -> Array[OutfitLook]:
	if not _loaded:
		_loaded = true
		# list_directory funktioniert auch im fertig exportierten Spiel
		for file_name in ResourceLoader.list_directory(FOLDER):
			if file_name.ends_with(".tres") or file_name.ends_with(".res"):
				var look := load(FOLDER + file_name) as OutfitLook
				if look:
					_all.append(look)
		_all.sort_custom(_by_id)
	return _all


static func _by_id(a: OutfitLook, b: OutfitLook) -> bool:
	return String(a.id) < String(b.id)


## Wählt einen Look für eine Frau oder einen Mann (Gewicht mal Jahreszeit); null, wenn es keinen gibt.
static func pick(rng: RandomNumberGenerator, female: bool, season: String) -> OutfitLook:
	var looks := all()
	var total := 0.0
	for look in looks:
		total += look.weight_for(female, season)
	var r := rng.randf() * total
	var last: OutfitLook = null
	for look in looks:
		var w := look.weight_for(female, season)
		if w <= 0.0:
			continue
		last = look
		r -= w
		if r < 0.0:
			return look
	return last


func weight_for(female: bool, season: String) -> float:
	return (weight_female if female else weight_male) * float(season_weights.get(season, 1.0))


## Würfelt ein Outfit: {"outfit": Dictionary[StringName, Color], "patterns": Dictionary[StringName, ClothPattern]}.
## hair_color = Haarfarbe der Figur; raining = es regnet und die Figur zieht sich fürs Wetter an.
func roll(rng: RandomNumberGenerator, female: bool, hair_color: Color, raining: bool) -> Dictionary:
	var chosen: Array[ClothingData] = []
	# Reihenfolge: Frisur, Unterteil, Schuhe, Oberteil, dann (nur manchmal) Jacke und Hut – so greifen die Regeln „nur mit“
	# (Hut → Frisur) immer auf etwas schon Gewähltes oder noch Freies
	var hair_piece := _choose(rng, ClothingData.Slot.HAIR, hair, female, chosen, raining, true)
	var bottom := _choose(rng, ClothingData.Slot.BOTTOM, bottoms, female, chosen, raining, true)
	var shoe := _choose(rng, ClothingData.Slot.SHOES, shoes, female, chosen, raining, true)
	var top := _choose(rng, ClothingData.Slot.TOP, tops, female, chosen, raining, true)
	var jacket: ClothingData = null
	if rng.randf() < jacket_share:
		jacket = _choose(rng, ClothingData.Slot.JACKET, jackets, female, chosen, raining, false)
	var hat: ClothingData = null
	if rng.randf() < hat_share:
		hat = _choose(rng, ClothingData.Slot.HAT, hats, female, chosen, raining, false)

	# Farben: Oberteil, Unterteil und Jacke nie gleich
	var top_color := _color(rng, top_colors, [])
	var bottom_color := _color(rng, bottom_colors, [top_color])
	var shoe_color := _color(rng, shoe_colors, [])
	var jacket_color := _color(rng, jacket_colors, [top_color, bottom_color])
	var hat_color := _color(rng, hat_colors, [])
	var outfit: Dictionary[StringName, Color] = {}
	if hair_piece:
		outfit[hair_piece.id] = hair_color
	if bottom:
		outfit[bottom.id] = bottom_color
	if shoe:
		outfit[shoe.id] = shoe_color
	if top:
		outfit[top.id] = top_color
	if jacket:
		outfit[jacket.id] = jacket_color
	if hat:
		outfit[hat.id] = hat_color

	# Muster: je Stück einmal würfeln (immer gleich viele Zufallszahlen), jedes Muster nur einmal, höchstens ein lautes
	var picked: Dictionary[StringName, ClothPattern] = {}
	var loud := false
	for piece: ClothingData in [top, bottom, jacket]:
		var chance := rng.randf()
		var which := rng.randi()
		if piece == null or chance >= pattern_share:
			continue
		var options: Array[ClothPattern] = []
		for pattern_id in pattern_ids:
			if not piece.patterns.has(pattern_id):
				continue
			var preset := ClothPattern.preset(pattern_id)
			if preset == null or picked.values().has(preset) or (loud and LOUD_KINDS.has(int(preset.kind))):
				continue
			options.append(preset)
		if options.is_empty():
			continue
		var pattern := options[which % options.size()]
		picked[piece.id] = pattern
		loud = loud or LOUD_KINDS.has(int(pattern.kind))
	return {"outfit": outfit, "patterns": picked}


## Ein Stück für einen Platz am Körper (gewichtet), das zur Figur und zu allem schon Gewählten passt; wird angehängt an chosen.
## fallback: Hat der Look nichts Passendes, aus dem ganzen Kleiderschrank wählen (sonst bleibt der Platz leer).
func _choose(rng: RandomNumberGenerator, slot: ClothingData.Slot, wishes: Dictionary[StringName, float], female: bool,
		chosen: Array[ClothingData], raining: bool, fallback: bool) -> ClothingData:
	var options: Array[ClothingData] = []
	var weights: Array[float] = []
	for piece_id: StringName in wishes:
		var data := Wardrobe.item(piece_id)
		if data and data.slot == slot and _fits(data, female, chosen, raining):
			options.append(data)
			weights.append(float(wishes[piece_id]) * _weather_factor(data, raining))
	if options.is_empty() and fallback:
		for data in Wardrobe.items(slot):
			if _fits(data, female, chosen, raining):
				options.append(data)
				weights.append(_weather_factor(data, raining))
	var total := 0.0
	for w in weights:
		total += w
	var r := rng.randf() * total
	if options.is_empty() or total <= 0.0:
		return null
	for i in options.size():
		r -= weights[i]
		if r < 0.0:
			chosen.append(options[i])
			return options[i]
	chosen.append(options[-1])
	return options[-1]


## Passt das Stück zur Figur, zum Wetter und zu allem schon Gewählten (not_with, only_with)?
static func _fits(data: ClothingData, female: bool, chosen: Array[ClothingData], raining: bool) -> bool:
	if not (data.female if female else data.male) or data.only_main_characters:
		return false
	if raining and data.fair_weather:
		return false
	for other in chosen:
		if other.not_with.has(data.id) or data.not_with.has(other.id):
			return false
		# „nur mit“ des schon Gewählten: Steht dort etwas für diesen Platz, muss es eins davon sein
		if not other.only_with.is_empty() and _names_slot(other.only_with, data.slot) and not other.only_with.has(data.id):
			return false
		# „nur mit“ dieses Stücks: Ist der Platz schon belegt, muss das Gewählte passen
		if not data.only_with.is_empty() and _names_slot(data.only_with, other.slot) and not data.only_with.has(other.id):
			return false
	return true


## Steht in der Liste ein Stück für diesen Platz am Körper?
static func _names_slot(ids: Array[StringName], slot: ClothingData.Slot) -> bool:
	for piece_id in ids:
		var data := Wardrobe.item(piece_id)
		if data and data.slot == slot:
			return true
	return false


static func _weather_factor(data: ClothingData, raining: bool) -> float:
	return GameConfig.passerby_rain_boot_factor if raining and data.rain_proof else 1.0


## Eine Farbe aus der Liste, möglichst keine aus avoid (ohne Liste: neutrales Creme).
static func _color(rng: RandomNumberGenerator, colors: Array[Color], avoid: Array[Color]) -> Color:
	var start := rng.randi()
	if colors.is_empty():
		return Color(0.9, 0.88, 0.84)
	for k in colors.size():
		var color := colors[(start + k) % colors.size()]
		if not avoid.has(color):
			return color
	return colors[start % colors.size()]
