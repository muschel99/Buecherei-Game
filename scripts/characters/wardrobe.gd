class_name Wardrobe
extends RefCounted
## Kleiderschrank der Chibi-Figuren (seit Schritt 1 von .scratch/outfits): alle Datenblätter aus data/clothes/
## (ClothingData) und die Netze daraus. Wird beim ersten Gebrauch geladen; die Netze je Stück und Figur nur einmal
## (alle Figuren teilen sie).

const FOLDER := "res://data/clothes/"

static var _items := {}
static var _loaded := false
## "id|figur" → [Mesh, Skin]
static var _meshes := {}


## Datenblatt zu einer id (null, wenn es sie nicht gibt).
static func item(id: StringName) -> ClothingData:
	_load()
	return _items.get(id)


## Alle Stücke (nach id sortiert), auf Wunsch nur für einen Platz am Körper (-1 = alle).
static func items(slot: int = -1) -> Array[ClothingData]:
	_load()
	var out: Array[ClothingData] = []
	var ids: Array[String] = []
	for id: StringName in _items:
		ids.append(String(id))
	ids.sort()
	for id in ids:
		var data: ClothingData = _items[StringName(id)]
		if slot < 0 or data.slot == slot:
			out.append(data)
	return out


## Netz und Skin eines Stücks für eine Figur ([Mesh, Skin], leer, wenn es fehlt).
static func mesh_for(data: ClothingData, figure_name: String) -> Array:
	var key := "%s|%s" % [data.id, figure_name]
	if _meshes.has(key):
		return _meshes[key]
	var found := []
	var scene := load(data.model_path) as PackedScene
	if scene:
		var root := scene.instantiate()
		var mi := root.find_child(data.mesh_name(figure_name), true, false) as MeshInstance3D
		if mi:
			found = [mi.mesh, mi.skin]
		else:
			push_warning("Kleiderschrank: In %s fehlt das Netz %s." % [data.model_path, data.mesh_name(figure_name)])
		root.free()
	_meshes[key] = found
	return found


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	# list_directory funktioniert auch im fertig exportierten Spiel
	for file_name in ResourceLoader.list_directory(FOLDER):
		if not (file_name.ends_with(".tres") or file_name.ends_with(".res")):
			continue
		var data := load(FOLDER + file_name) as ClothingData
		if data == null:
			continue
		if _items.has(data.id):
			push_warning("Kleiderschrank: Die id '%s' gibt es doppelt (%s)." % [data.id, data.resource_path])
			continue
		_items[data.id] = data
