extends Node
## Das Aussehen der Bücher: Schriften, Buchrücken-Atlas und Cover-Bilder.
##
## - Schriften: Für Titel gibt es drei Arten (GenreData.cover_font): mit Serifen (klassisch),
##   ohne Serifen (modern) und verspielt (kräftig, rund). Benutzt werden Schriften, die auf
##   dem PC installiert sind (SystemFont) – nichts wird heruntergeladen. Fehlt eine, nimmt
##   Godot automatisch eine ähnliche.
## - Buchrücken-Atlas: Beim Start werden alle Buchrücken einmal in ein großes Bild gezeichnet
##   (ein Feld je Titel). Alle Regale benutzen dieses eine Bild – so bleiben auch hunderte
##   Bücher leicht für den PC (ein Zeichenaufruf je Regal, siehe BookShelf).
## - Cover-Bilder: request_cover(titel, callback) zeichnet das Cover eines Titels als Bild
##   (z. B. für das Buch in der Hand) und merkt es sich.
## - Cover-Atlas: Ausgelegte Bücher (LooseBooks) zeigen ihr Cover oben. Damit alle in einem
##   Rutsch gezeichnet werden können, kommen ihre Cover in ein gemeinsames Bild
##   (retain_cover / release_cover, get_cover_slot, get_cover_atlas).
## Im Code: BookArt.get_spine_atlas(), BookArt.get_spine_uv(titel), BookArt.get_title_font(titel)

## Wird gesendet, sobald der Buchrücken-Atlas fertig gezeichnet ist.
signal atlas_ready
## Wird gesendet, wenn ein neues Cover im Cover-Atlas angekommen ist.
signal cover_atlas_changed

## Größe eines Feldes im Atlas (Breite, Höhe in Pixeln). Der Buchrücken wird darin im
## passenden Seitenverhältnis gezeichnet (seit dem Nachtest von Etappe 8 größer: die dickeren Bücher bekamen sonst nur
## 40 Bildpunkte Breite – die Titel wurden unscharf und unlesbar).
const CELL := Vector2i(56, 288)
## So breit ist der Atlas höchstens (Pixel).
const ATLAS_WIDTH := 4096
## Größe der Cover-Bilder (Breite in Pixeln; die Höhe ergibt sich aus dem Buch).
const COVER_WIDTH := 256
## So viele Cover-Bilder werden gemerkt.
const COVER_CACHE_SIZE := 48
## Cover-Atlas für ausgelegte Bücher: Felder (Spalten, Zeilen) und Größe eines Feldes (Pixel).
## So viele verschiedene Titel können gleichzeitig ausgelegt ihr Cover zeigen – weitere
## zeigen einen schlichten Einband in ihrer Farbe. (Höchstens 127, siehe book_loose.gdshader.)
const COVER_ATLAS_GRID := Vector2i(16, 7)
const COVER_ATLAS_CELL := Vector2i(96, 192)

## Titelschriften (seit dem Nachtest von Etappe 8 mitgeliefert, assets/ui/fonts, OFL – vorher Systemschriften, die auf jedem
## Rechner anders aussahen): je Art des Genres (GenreData.cover_font) mehrere, jedes Buch bekommt fest eine davon. Keine
## Handschrift (Wunsch der Entwicklerin), nur gut lesbare Schnitte (auch klein auf dem Buchrücken).
const TITLE_FONTS := {
	GenreData.CoverFont.SERIF: ["Lora-SemiBold", "PlayfairDisplay-Bold", "EBGaramond-SemiBold", "LibreBaskerville-Bold", "Alegreya-Bold"],
	GenreData.CoverFont.SANS: ["Nunito-ExtraBold", "Quicksand-Bold", "Comfortaa-Bold", "Fredoka-SemiBold"],
	GenreData.CoverFont.PLAYFUL: ["Fredoka-SemiBold", "Baloo2-Bold", "BreeSerif-Regular", "Comfortaa-Bold", "Quicksand-Bold"],
}
const FONT_DIR := "res://assets/ui/fonts/"

var _fonts := {}  # GenreData.CoverFont -> Array[Font]
var _author_font: Font
var _atlas: ImageTexture
var _atlas_size := Vector2i(ATLAS_WIDTH, CELL.y)
var _is_atlas_ready := false
var _covers := {}  # BookData.id -> Texture2D
var _cover_order: Array[String] = []
var _cover_queue: Array = []  # [BookData, Callable]
var _cover_busy := false
var _cover_viewport: SubViewport
var _cover_view: BookCover
var _cover_atlas: ImageTexture
var _cover_atlas_image: Image
var _cover_slots := {}  # BookData.id -> Feld im Cover-Atlas
var _cover_slot_users := {}  # BookData.id -> wie viele ausgelegte Bücher dieses Cover zeigen
var _cover_slot_ready := {}  # BookData.id -> true, sobald das Cover im Atlas steht
var _free_cover_slots: Array[int] = []
var _cover_atlas_dirty := false


func _ready() -> void:
	for kind: int in TITLE_FONTS:
		var list: Array[Font] = []
		for font_name: String in TITLE_FONTS[kind]:
			list.append(_font_file(font_name))
		_fonts[kind] = list
	_author_font = _font_file("Lora-Italic")
	# Platzhalter, bis der Atlas gezeichnet ist (die Regale zeigen solange einfarbige Rücken)
	var blank := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	blank.fill(Color(0.5, 0.45, 0.4))
	_atlas = ImageTexture.create_from_image(blank)
	_assign_cells()
	var empty := Image.create(SYMBOL_CELL * GenreSymbols.NAMES.size(), SYMBOL_CELL, false, Image.FORMAT_RGBA8)
	_symbol_atlas = ImageTexture.create_from_image(empty)
	_build_atlas.call_deferred()
	_build_symbol_atlas.call_deferred()


# --- Schriften ---

## Die Titelschrift eines Buchs: nach der Art des Genres, fest je Titel eine aus TITLE_FONTS (jedes Buch sieht immer gleich aus).
func get_title_font(book: BookData) -> Font:
	var genre := book.get_genre() if book else null
	var kind: int = genre.cover_font if genre else GenreData.CoverFont.SERIF
	var list: Array = _fonts.get(kind, [])
	if list.is_empty():
		return ThemeDB.fallback_font
	var pick := absi(book.seed / 7 if book else 0) % list.size()
	return list[pick]


## Schrift für Autorennamen (schlicht, kursiv).
func get_author_font() -> Font:
	return _author_font if _author_font else ThemeDB.fallback_font


## Eine mitgelieferte Schrift (assets/ui/fonts/<name>.woff2); fehlende Zeichen kommen aus der Standardschrift.
func _font_file(font_name: String) -> Font:
	var font := load(FONT_DIR + font_name + ".woff2") as FontFile
	if font == null:
		return ThemeDB.fallback_font
	if font.fallbacks.is_empty():
		font.fallbacks = [ThemeDB.fallback_font]
	return font


# --- Buchrücken-Atlas ---

## Das große Bild mit allen Buchrücken (für den Shader der Bücher).
func get_spine_atlas() -> Texture2D:
	return _atlas


func is_atlas_ready() -> bool:
	return _is_atlas_ready


## Wo der Buchrücken eines Titels im Atlas liegt: Color(u, v, Breite, Höhe) – alles von 0 bis 1.
## Breite 0 = (noch) kein Rücken im Atlas.
func get_spine_uv(book: BookData) -> Color:
	if book == null or book.spine_cell < 0 or not _is_atlas_ready:
		return Color(0, 0, 0, 0)
	var area := _spine_area(book)
	return Color(area.position.x / _atlas_size.x, area.position.y / _atlas_size.y,
		area.size.x / _atlas_size.x, area.size.y / _atlas_size.y)


## Jeder Titel bekommt ein Feld im Atlas (auch nachträglich aufgenommene).
func _assign_cells() -> void:
	var index := 0
	for book in Catalog.get_all_books():
		book.spine_cell = index
		index += 1
	var columns := ATLAS_WIDTH / CELL.x
	var rows := maxi(1, ceili(float(index) / columns))
	_atlas_size = Vector2i(ATLAS_WIDTH, rows * CELL.y)


## Pixel-Rechteck des Buchrückens im Atlas: im Feld, im Seitenverhältnis des Buchs.
func _spine_area(book: BookData) -> Rect2:
	var columns := ATLAS_WIDTH / CELL.x
	var cell := Vector2(book.spine_cell % columns, book.spine_cell / columns) * Vector2(CELL)
	var ratio := book.size.x / book.size.y  # Breite : Höhe des Rückens
	var area_size := Vector2(CELL)
	if ratio < float(CELL.x) / CELL.y:
		area_size.x = CELL.y * ratio
	else:
		area_size.y = CELL.x / ratio
	area_size = area_size.floor().max(Vector2(4, 4))
	return Rect2(cell + (Vector2(CELL) - area_size) / 2.0, area_size)


## Zeichnet alle Buchrücken in einem Durchgang in ein unsichtbares Bild.
## Genre-Zeichen als Bilder (seit Etappe 8: Kistenschilder, Gedankenblasen) – ein Atlas, ein Feld je Zeichen.
const SYMBOL_CELL := 96
const SYMBOL_INK := Color(0.33, 0.23, 0.19)
var _symbol_atlas: ImageTexture
var _symbol_textures := {}


## Bild eines Genre-Zeichens (GenreSymbols.NAMES) in dunkler Tinte auf durchsichtigem Grund.
func get_symbol_texture(symbol_name: String) -> Texture2D:
	var index := GenreSymbols.NAMES.find(symbol_name)
	if index < 0:
		return null
	if not _symbol_textures.has(symbol_name):
		var atlas := AtlasTexture.new()
		atlas.atlas = _symbol_atlas
		atlas.region = Rect2(index * SYMBOL_CELL, 0, SYMBOL_CELL, SYMBOL_CELL)
		_symbol_textures[symbol_name] = atlas
	return _symbol_textures[symbol_name]


func _build_symbol_atlas() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var viewport := SubViewport.new()
	viewport.size = Vector2i(SYMBOL_CELL * GenreSymbols.NAMES.size(), SYMBOL_CELL)
	viewport.disable_3d = true
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(viewport)
	var painter := _SymbolPainter.new()
	painter.size = Vector2(viewport.size)
	viewport.add_child(painter)
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	viewport.queue_free()
	if image and not image.is_empty():
		image.generate_mipmaps()
		_symbol_atlas.set_image(image)


class _SymbolPainter extends Control:
	func _draw() -> void:
		for i in GenreSymbols.NAMES.size():
			var c := Vector2((i + 0.5) * SYMBOL_CELL, SYMBOL_CELL / 2.0)
			GenreSymbols.draw(self, GenreSymbols.NAMES[i], c, SYMBOL_CELL * 0.72, SYMBOL_INK, Color(1.0, 0.97, 0.9))


## Zwischenspeicher des Rücken-Atlas (seit Etappe 8, schnellerer Start): gezeichnet wird nur, wenn sich Bücher, Genres oder
## die Zeichen-Scripts geändert haben – sonst lädt der Start das gespeicherte Bild.
const ATLAS_CACHE := "user://cache/"
const ATLAS_CACHE_VERSION := 4


func _atlas_cache_path() -> String:
	var stamp := "%d|%s" % [ATLAS_CACHE_VERSION, _atlas_size]
	for book in Catalog.get_all_books():
		stamp += "|%s:%d" % [book.id, book.spine_cell]
	var sources: Array[String] = ["res://scripts/ui/book_cover.gd", "res://scripts/ui/book_motifs.gd", "res://scripts/data/book_data.gd",
		"res://scripts/ui/genre_symbols.gd", "res://scripts/ui/soft_shapes.gd", "res://scripts/autoload/game_config.gd"]
	for folder in ["res://data/genres/", "res://data/books/"]:
		for file in DirAccess.get_files_at(folder):
			sources.append(folder + file)
	for path in sources:
		stamp += "|%s:%d" % [path, FileAccess.get_modified_time(path)]
	return ATLAS_CACHE + "spines_%s.png" % stamp.md5_text()


func _build_atlas() -> void:
	if DisplayServer.get_name() == "headless":
		return  # ohne Grafik (z. B. automatische Tests) gibt es nichts zu zeichnen
	HitchLog.note("Buchrücken-Atlas")
	var cache_path := _atlas_cache_path()
	if FileAccess.file_exists(cache_path):
		var stored := Image.load_from_file(cache_path)
		if stored and stored.get_size() == _atlas_size:
			stored.generate_mipmaps()
			_atlas.set_image(stored)
			_is_atlas_ready = true
			atlas_ready.emit()
			return
	var viewport := SubViewport.new()
	viewport.size = _atlas_size
	viewport.disable_3d = true
	viewport.transparent_bg = false
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(viewport)
	var root := Control.new()
	root.size = Vector2(_atlas_size)
	viewport.add_child(root)
	var columns := ATLAS_WIDTH / CELL.x
	for book in Catalog.get_all_books():
		var spine := BookCover.new()
		spine.data = book
		spine.side = BookCover.SPINE
		spine.position = Vector2(book.spine_cell % columns, book.spine_cell / columns) * Vector2(CELL)
		spine.size = Vector2(CELL)
		var area := _spine_area(book)
		spine.content_rect = Rect2(area.position - spine.position, area.size)
		root.add_child(spine)
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	# Zweiter Durchgang (seit der Design-Runde): nur die Goldprägung, weiß auf Schwarz – kommt in den Alpha-Kanal
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.size = Vector2(_atlas_size)
	root.add_child(black)
	root.move_child(black, 0)
	for spine in root.get_children():
		if spine is BookCover:
			spine.foil_mask = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var mask := viewport.get_texture().get_image()
	viewport.queue_free()
	if image == null or image.is_empty() or mask == null or mask.is_empty():
		push_warning("BookArt: Buchrücken konnten nicht gezeichnet werden.")
		return
	image = await _with_foil_alpha(image, mask)
	# für den nächsten Start merken (alte Fassungen weg)
	DirAccess.make_dir_recursive_absolute(ATLAS_CACHE)
	for old_file in DirAccess.get_files_at(ATLAS_CACHE):
		if old_file.begins_with("spines_"):
			DirAccess.remove_absolute(ATLAS_CACHE + old_file)
	image.save_png(cache_path)
	image.generate_mipmaps()
	_atlas.set_image(image)
	_is_atlas_ready = true
	atlas_ready.emit()


## Bild der Rücken + Gold-Maske → ein Bild mit dem Gold im Alpha-Kanal (auf der Grafikkarte, siehe book_foil_mask.gdshader).
func _with_foil_alpha(color_image: Image, mask: Image) -> Image:
	var viewport := SubViewport.new()
	viewport.size = color_image.get_size()
	viewport.disable_3d = true
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(viewport)
	var rect := TextureRect.new()
	rect.texture = ImageTexture.create_from_image(color_image)
	rect.size = Vector2(color_image.get_size())
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var material := ShaderMaterial.new()
	material.shader = load("res://assets/shaders/book_foil_mask.gdshader")
	material.set_shader_parameter("mask_texture", ImageTexture.create_from_image(mask))
	rect.material = material
	viewport.add_child(rect)
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var result := viewport.get_texture().get_image()
	viewport.queue_free()
	if result == null or result.is_empty():
		return color_image
	return result


# --- Cover-Bilder ---

## Bestellt das Cover eines Titels als Bild. callback(texture) kommt, sobald es fertig ist
## (sofort, wenn es schon gemerkt ist).
func request_cover(book: BookData, callback: Callable) -> void:
	if _covers.has(book.id):
		callback.call(_covers[book.id])
		return
	_cover_queue.append([book, callback])
	if not _cover_busy:
		_work_covers()


func _work_covers() -> void:
	_cover_busy = true
	if _cover_viewport == null:
		_cover_viewport = SubViewport.new()
		_cover_viewport.disable_3d = true
		_cover_viewport.transparent_bg = false
		_cover_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(_cover_viewport)
		_cover_view = BookCover.new()
		_cover_viewport.add_child(_cover_view)
	while not _cover_queue.is_empty():
		var job: Array = _cover_queue.pop_front()
		var book: BookData = job[0]
		if not _covers.has(book.id):
			var height := roundi(COVER_WIDTH * book.size.y / book.size.z)
			_cover_viewport.size = Vector2i(COVER_WIDTH, height)
			_cover_view.size = Vector2(COVER_WIDTH, height)
			_cover_view.data = book
			_cover_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
			await RenderingServer.frame_post_draw
			var image := _cover_viewport.get_texture().get_image()
			var texture: Texture2D = null
			if image and not image.is_empty():
				image.generate_mipmaps()
				texture = ImageTexture.create_from_image(image)
			_remember_cover(book.id, texture)
		if (job[1] as Callable).is_valid():
			(job[1] as Callable).call(_covers.get(book.id))
	_cover_busy = false


func _remember_cover(id: String, texture: Texture2D) -> void:
	_covers[id] = texture
	_cover_order.append(id)
	while _cover_order.size() > COVER_CACHE_SIZE:
		_covers.erase(_cover_order.pop_front())


# --- Cover-Atlas für ausgelegte Bücher ---

## Das gemeinsame Bild mit den Covern ausgelegter Bücher (für book_loose.gdshader).
func get_cover_atlas() -> Texture2D:
	if _cover_atlas == null:
		var size := COVER_ATLAS_GRID * COVER_ATLAS_CELL
		_cover_atlas_image = Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
		_cover_atlas_image.fill(Color(0.5, 0.45, 0.4))
		var with_mipmaps := _cover_atlas_image.duplicate() as Image
		with_mipmaps.generate_mipmaps()
		_cover_atlas = ImageTexture.create_from_image(with_mipmaps)
		for slot in range(COVER_ATLAS_GRID.x * COVER_ATLAS_GRID.y - 1, -1, -1):
			_free_cover_slots.append(slot)
	return _cover_atlas


## Feld des Titels im Cover-Atlas – oder -1 (noch nicht gezeichnet bzw. kein Platz mehr).
func get_cover_slot(book: BookData) -> int:
	return int(_cover_slots.get(book.id, -1)) if _cover_slot_ready.has(book.id) else -1


## Ein ausgelegtes Buch möchte sein Cover zeigen (zu jedem retain gehört ein release).
func retain_cover(book: BookData) -> void:
	get_cover_atlas()
	_cover_slot_users[book.id] = int(_cover_slot_users.get(book.id, 0)) + 1
	if _cover_slots.has(book.id) or _free_cover_slots.is_empty():
		return
	var slot: int = _free_cover_slots.pop_back()
	_cover_slots[book.id] = slot
	request_cover(book, func(texture: Texture2D) -> void:
		if texture and _cover_slots.get(book.id, -1) == slot:
			_draw_into_cover_atlas(slot, texture.get_image())
			_cover_slot_ready[book.id] = true)


## Ein ausgelegtes Buch braucht sein Cover nicht mehr (z. B. wieder aufgenommen).
func release_cover(book: BookData) -> void:
	var users := int(_cover_slot_users.get(book.id, 0)) - 1
	if users > 0:
		_cover_slot_users[book.id] = users
		return
	_cover_slot_users.erase(book.id)
	if _cover_slots.has(book.id):
		_free_cover_slots.append(_cover_slots[book.id])
		_cover_slots.erase(book.id)
		_cover_slot_ready.erase(book.id)


func _draw_into_cover_atlas(slot: int, cover: Image) -> void:
	if cover == null or cover.is_empty():
		return
	var image := cover.duplicate() as Image
	image.clear_mipmaps()
	image.convert(Image.FORMAT_RGBA8)
	image.resize(COVER_ATLAS_CELL.x, COVER_ATLAS_CELL.y, Image.INTERPOLATE_BILINEAR)
	var position := Vector2i(slot % COVER_ATLAS_GRID.x, slot / COVER_ATLAS_GRID.x) * COVER_ATLAS_CELL
	_cover_atlas_image.blit_rect(image, Rect2i(Vector2i.ZERO, COVER_ATLAS_CELL), position)
	# Erst am Ende des Bildes übertragen (kommen mehrere Cover, nur einmal)
	if not _cover_atlas_dirty:
		_cover_atlas_dirty = true
		_upload_cover_atlas.call_deferred()


func _upload_cover_atlas() -> void:
	_cover_atlas_dirty = false
	var with_mipmaps := _cover_atlas_image.duplicate() as Image
	with_mipmaps.generate_mipmaps()
	_cover_atlas.update(with_mipmaps)
	cover_atlas_changed.emit()
