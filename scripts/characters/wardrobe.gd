class_name Wardrobe
extends RefCounted
## Kleiderschrank der Chibi-Figuren (seit Schritt 1 von .scratch/outfits): alle Datenblätter aus data/clothes/
## (ClothingData) und die Netze daraus. Wird beim ersten Gebrauch geladen; die Netze je Stück und Figur nur einmal
## (alle Figuren teilen sie).

const FOLDER := "res://data/clothes/"

static var _items := {}
static var _loaded := false
## "id|figur" → [Mesh, Skin, Feder-Knochen (siehe mesh_for)]
static var _meshes := {}
## Geladene Modell-Dateien (Pfad → PackedScene): jede Datei nur einmal laden, auch wenn sechs Figuren sie brauchen
static var _scenes := {}
## Im Hintergrund angefordert (warm_up)
static var _requested := {}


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


## Netz und Skin eines Stücks für eine Figur ([Mesh, Skin, Feder-Knochen], leer, wenn es fehlt). Feder-Knochen (seit dem
## 11.12.2026, nur Frisuren mit Haar-Physik, sonst leer): "bones" = [[Name, Eltern, Ruhelage], …] – die Knochen der Ketten,
## die die Figur zu ihrem Skelett hinzufügt –, dazu aus der Datei "colliders", "radius" und "full_size" (ChibiHairPhysics).
static func mesh_for(data: ClothingData, figure_name: String) -> Array:
	var key := "%s|%s" % [data.id, figure_name]
	if _meshes.has(key):
		return _meshes[key]
	var found := []
	var scene := _scene(data.model_path)
	if scene:
		var root := scene.instantiate()
		var mi := root.find_child(data.mesh_name(figure_name), true, false) as MeshInstance3D
		if mi:
			found = [mi.mesh, mi.skin, _hair_rig(mi)]
		else:
			push_warning("Kleiderschrank: In %s fehlt das Netz %s." % [data.model_path, data.mesh_name(figure_name)])
		root.free()
	_meshes[key] = found
	return found


## Feder-Knochen einer Frisur: die Knochen "Hair…" aus dem Skelett ihrer Datei und die Zusatzangabe "chibi_hair" daran.
static func _hair_rig(mi: MeshInstance3D) -> Dictionary:
	var skeleton := mi.get_node_or_null(mi.skeleton) as Skeleton3D
	if skeleton == null:
		return {}
	var bones := []
	for i in skeleton.get_bone_count():
		var bone_name := skeleton.get_bone_name(i)
		if bone_name.begins_with("Hair"):
			var parent := skeleton.get_bone_parent(i)
			bones.append([bone_name, skeleton.get_bone_name(parent) if parent >= 0 else "", skeleton.get_bone_rest(i)])
	if bones.is_empty():
		return {}
	var rig := {"bones": bones}
	for node in [skeleton, skeleton.get_parent()]:
		if node and node.has_meta("extras"):
			var extras: Dictionary = node.get_meta("extras")
			if extras.has("chibi_hair"):
				rig.merge(extras["chibi_hair"])
	return rig


## Alle Stücke im Hintergrund laden (seit den Looks der Passanten, Design-Runde „22 Verbesserungen“: Passanten tragen alle
## Stücke – ohne das ruckelte es kurz, wenn eins zum ersten Mal auf die Straße kommt). main.gd ruft es beim Start.
static func warm_up() -> void:
	_load()
	for data: ClothingData in _items.values():
		var path := data.model_path
		if path.is_empty() or _scenes.has(path) or _requested.has(path) or not ResourceLoader.exists(path):
			continue
		if ResourceLoader.load_threaded_request(path) == OK:
			_requested[path] = true


## Modell-Datei eines Stücks (geladen oder aus dem Hintergrund abgeholt; wartet, bis sie fertig ist).
static func _scene(path: String) -> PackedScene:
	if _scenes.has(path):
		return _scenes[path]
	var scene: PackedScene = null
	if _requested.has(path):
		_requested.erase(path)
		scene = ResourceLoader.load_threaded_get(path) as PackedScene
	if scene == null:
		scene = load(path) as PackedScene
	_scenes[path] = scene
	return scene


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
