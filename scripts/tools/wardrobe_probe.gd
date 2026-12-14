extends Node3D
## Kleiderschrank zum Anschauen (seit Schritt 1 von .scratch/outfits): jedes Stück aus data/clothes/ an allen sechs
## Figuren, eine Reihe je Stück (von vorn nach hinten), sonst nur Unterwäsche. Stücke nur für Frauen oder nur für
## Männer stehen nur an diesen Figuren. Szene scenes/tools/wardrobe_probe.tscn öffnen und F6 drücken.
## Testbilder: tools/screenshots.sh --scene=res://scenes/tools/wardrobe_probe.tscn "--cams=…"
## Optionen (nach --): --pieces=tshirt,hair_bob (nur diese Stücke), --shape=-1|0|1 (dünn/mittel/dick), --turn=180 (von hinten),
## --row_depth=6 (Abstand der Reihen in Metern – für Testbilder einer Reihe ohne andere Figuren davor),
## --outfit=blouse_puff,dungarees,… (statt der Reihen: eine Figur mit all diesen Stücken, von vorn, links, hinten, rechts;
## dazu --figure=0…5 wie ChibiCharacter.Figure),
## --looks=violetta,captain (seit der Story: Hauptfiguren aus data/characters, je von vorn und schräg von der Seite; all = alle),
## --pattern=<id aus data/patterns> (Muster auf allen Ober- und Unterteilen; debug = Prüfmuster: Felder, Nähte, Relief;
## all = mit --outfit eine Figur je Muster-Vorlage nebeneinander, von vorn, mit Namen)

const CHARACTER := preload("res://scenes/characters/chibi_character.tscn")
var _pattern: ClothPattern = null
const SPACING := 0.85
const ROW_DEPTH := 1.3   # Abstand der Reihen (Standard)

## Farben für --outfit (Violettas Gärtner-Outfit), sonst die Farbe des Platzes
const OUTFIT_COLORS := {
	"blouse_puff": Color(0.93, 0.88, 0.76), "dungarees": Color(0.56, 0.64, 0.50), "boots_lace": Color(0.50, 0.32, 0.18),
	"hair_braids": Color(0.30, 0.19, 0.12), "hat_sun": Color(0.82, 0.46, 0.20),
	"blouse_collar": Color(0.95, 0.93, 0.88), "turtleneck": Color(0.45, 0.17, 0.17),
	"skirt_pleated": Color(0.42, 0.20, 0.18), "skirt_midi": Color(0.55, 0.38, 0.22), "trousers_wide": Color(0.30, 0.38, 0.52),
	"shoes_loafer": Color(0.36, 0.16, 0.12), "shoes_mary_jane": Color(0.13, 0.12, 0.12), "boots_chelsea": Color(0.42, 0.27, 0.16),
	"cardigan": Color(0.66, 0.47, 0.32), "blazer": Color(0.16, 0.34, 0.32),
}
## Farben zum Anschauen je Platz am Körper (Frisur, Oberteil, Unterteil, Schuhe, Hut, Jacke)
const COLORS: Array[Color] = [Color(0.36, 0.23, 0.14), Color(0.86, 0.80, 0.62), Color(0.30, 0.34, 0.46),
	Color(0.38, 0.25, 0.16), Color(0.80, 0.45, 0.20), Color(0.66, 0.47, 0.32), Color(0.35, 0.22, 0.12), Color(0.92, 0.90, 0.86),
	Color(0.72, 0.30, 0.22)]


func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			args[a.substr(2, a.find("=") - 2)] = a.substr(a.find("=") + 1)
	# "--pieces" statt "--only": --only gehört schon dem Testbild-Werkzeug (screenshot_tour)
	if args.has("looks"):
		_show_looks(String(args.looks).split(",", false))
		return
	if args.get("pattern", "") == "all":
		_show_patterns(String(args.get("outfit", "sweater,skirt")).split(",", false), int(args.get("figure", "1")),
			float(args.get("turn", "0")))
		return
	if args.has("pattern"):
		var pid := StringName(args.pattern)
		if pid == &"debug":
			_pattern = ClothPattern.new()
			_pattern.kind = 99 as ClothPattern.Kind
		else:
			_pattern = ClothPattern.preset(pid)
			if _pattern == null:
				push_warning("Kleiderschrank-Probe: Muster '%s' fehlt in data/patterns/." % pid)
	if args.has("outfit"):
		_show_outfit(String(args.outfit).split(",", false), int(args.get("figure", "1")), float(args.get("shape", "0")))
		return
	var only: PackedStringArray = String(args.get("pieces", "")).split(",", false)
	var row_depth := float(args.get("row_depth", str(ROW_DEPTH)))
	var shape := float(args.get("shape", "0"))
	var turn := deg_to_rad(float(args.get("turn", "0")))
	var row := 0
	for data in Wardrobe.items():
		if not only.is_empty() and not only.has(String(data.id)):
			continue
		for i in ChibiCharacter.Figure.size():
			var female := i <= ChibiCharacter.Figure.FEMALE_TALL
			if (female and not data.female) or (not female and not data.male):
				continue
			var c: ChibiCharacter = CHARACTER.instantiate()
			c.figure = i as ChibiCharacter.Figure
			c.body_shape = shape
			c.rotation.y = turn
			c.position = Vector3((i - 2.5) * SPACING, 0.0, -row * row_depth)
			add_child(c)
			_wear(c, data)
		var label := Label3D.new()
		label.text = data.display_name
		label.font_size = 48
		label.pixel_size = 0.004
		label.position = Vector3(-3.0 * SPACING - 0.2, 0.3, -row * row_depth)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		add_child(label)
		row += 1


## Hauptfiguren nebeneinander, je zweimal: von vorn und halb von der Seite; darunter der Name.
func _show_looks(ids: PackedStringArray) -> void:
	var looks: Array[CharacterLook] = []
	for look in CharacterLook.all():
		if "all" in ids or String(look.id) in ids:
			looks.append(look)
	for i in looks.size():
		var look := looks[i]
		for k in 2:
			var c: ChibiCharacter = CHARACTER.instantiate()
			c.figure = look.figure
			c.body_shape = look.body_shape
			c.skin_color = look.skin_color
			c.iris_color = look.iris_color
			c.eye_shape = look.eye_shape
			c.brow_color = look.brow_color
			c.patterns = look.patterns.duplicate()
			c.rotation.y = deg_to_rad(8.0 if k == 0 else -65.0)
			c.position = Vector3((i - (looks.size() - 1) / 2.0) * SPACING, 0.0, -1.3 * k)
			c.position.y = 0.55 * k
			add_child(c)
			c.outfit = look.outfit.duplicate()
		var label := Label3D.new()
		label.text = look.display_name
		label.font_size = 32
		label.pixel_size = 0.002
		label.position = Vector3((i - (looks.size() - 1) / 2.0) * SPACING, 0.05, 0.4)
		add_child(label)


## Genau dieses eine Stück anziehen (frei aus dem Kleiderschrank – so geht es auch mit neuen Stücken).
func _wear(c: ChibiCharacter, data: ClothingData) -> void:
	c.wear(data.id, COLORS[data.slot], _pattern_for(data))


## Muster aus --pattern für Ober- und Unterteile (sonst keins).
func _pattern_for(data: ClothingData) -> ClothPattern:
	if data.slot in [ClothingData.Slot.TOP, ClothingData.Slot.BOTTOM, ClothingData.Slot.JACKET]:
		return _pattern
	return null


## Eine Figur mit einem ganzen Outfit, viermal nebeneinander (gedreht um 0, 90, 180, 270 Grad).
func _show_outfit(ids: PackedStringArray, figure: int, shape: float) -> void:
	for i in 4:
		var c: ChibiCharacter = CHARACTER.instantiate()
		c.figure = figure as ChibiCharacter.Figure
		c.body_shape = shape
		c.rotation.y = deg_to_rad(90.0 * i)
		c.position = Vector3((i - 1.5) * SPACING * 1.4, 0.0, 0.0)
		add_child(c)
		for id in ids:
			var data := Wardrobe.item(StringName(id))
			if data:
				c.wear(data.id, COLORS[data.slot] if not OUTFIT_COLORS.has(id) else OUTFIT_COLORS[id], _pattern_for(data))


## Eine Figur je Muster-Vorlage (data/patterns) in einer Reihe, alle mit denselben Stücken (Muster auf Ober- und
## Unterteilen), Name darunter.
func _show_patterns(ids: PackedStringArray, figure: int, turn_deg: float) -> void:
	var presets: Array[ClothPattern] = []
	for file_name in ResourceLoader.list_directory(ClothPattern.FOLDER):
		if file_name.ends_with(".tres"):
			presets.append(load(ClothPattern.FOLDER + file_name) as ClothPattern)
	for i in presets.size():
		var c: ChibiCharacter = CHARACTER.instantiate()
		c.figure = figure as ChibiCharacter.Figure
		c.rotation.y = deg_to_rad(turn_deg)
		c.position = Vector3((i - (presets.size() - 1) / 2.0) * SPACING, 0.0, 0.0)
		add_child(c)
		_pattern = presets[i]
		for id in ids:
			var data := Wardrobe.item(StringName(id))
			if data:
				c.wear(data.id, COLORS[data.slot] if not OUTFIT_COLORS.has(id) else OUTFIT_COLORS[id], _pattern_for(data))
		var label := Label3D.new()
		label.text = presets[i].display_name
		label.font_size = 32
		label.pixel_size = 0.0025
		label.position = Vector3(c.position.x, 0.08, 0.35)
		add_child(label)
