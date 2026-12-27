@tool
class_name PlacedFurniture
extends Node3D
## Ein Möbelstück, das im Raum steht.
##
## Im Inspektor wird nur das Datenblatt ("Data") eingetragen, das Modell erzeugt
## dieser Knoten selbst. Dadurch sieht man die Möbel auch im Editor und kann
## sie dort verschieben. Im Spiel verschiebt man sie im Gestaltungsmodus (Taste B).

## Das Datenblatt aus data/furniture/.
@export var data: FurnitureData:
	set(value):
		data = value
		if is_node_ready():
			_rebuild_model()

## Farbvariante (id einer ColorVariant aus dem Datenblatt; leer = Standardfarbe).
@export_storage var variant: String = "":
	set(value):
		variant = value
		if is_node_ready():
			_rebuild_model()

## Gruppe für Teile eines Modells, die etwas enthalten (z. B. Bücher im Regal, Rückgabekasten).
## Solche Knoten haben get_contents_data(), load_contents_data(daten) und release_contents().
const CONTENTS_GROUP := "furniture_contents"

## Laufende Nummer im Raum (für den Spielstand, wird automatisch vergeben).
## Wird mit der Szene gespeichert, aber nicht im Inspektor gezeigt.
@export_storage var uid: int = 0
## Nummer des Möbelstücks, auf dem dieses steht (0 = steht auf dem Boden).
@export_storage var support_uid: int = 0

var _model: Node3D = null
var _bodies: Array[StaticBody3D] = []
var _surfaces: Array[PlacementSurface] = []


func _ready() -> void:
	_rebuild_model()


## Das erzeugte Modell (z. B. für die Vorschau beim Verschieben).
func get_model() -> Node3D:
	return _model


## Schaltet die Kollision und die Ablageflächen ein oder aus
## (aus = beim Verschieben "in der Hand").
func set_collision_enabled(enabled: bool) -> void:
	for body in _bodies:
		body.collision_layer = FurnitureUtils.FURNITURE_LAYER_BIT if enabled else 0
	for surface in _surfaces:
		surface.collision_layer = FurnitureUtils.SURFACE_LAYER_BIT if enabled else 0


## Inhalte des Möbelstücks für den Spielstand (z. B. Genre und Bücher eines Regals).
## Leer, wenn es nichts enthält.
func get_contents_data() -> Dictionary:
	var result := {}
	for node in get_content_nodes():
		result[str(_model.get_path_to(node))] = node.get_contents_data()
	return result


## Stellt die Inhalte aus dem Spielstand wieder her.
func load_contents_data(data: Dictionary) -> void:
	for node in get_content_nodes():
		var key := str(_model.get_path_to(node))
		if data.get(key) is Dictionary:
			node.load_contents_data(data[key])


## Das Möbelstück wird weggeräumt: Inhalte (z. B. Bücher) gehen ins Lager.
func release_contents() -> void:
	for node in get_content_nodes():
		node.release_contents()


## Alle Teile des Modells, die etwas enthalten (Gruppe CONTENTS_GROUP).
func get_content_nodes() -> Array[Node]:
	var result: Array[Node] = []
	if _model:
		for node in _model.find_children("*", "", true, false):
			if node.is_in_group(CONTENTS_GROUP):
				result.append(node)
	return result


## Leichtes Aufleuchten, wenn man im Gestaltungsmodus darauf zeigt.
## Hervorheben (build = im Gestaltungsmodus: etwas deutlicher und warm).
func set_highlighted(highlighted: bool, build: bool = false) -> void:
	if _model:
		var material := FurnitureUtils.get_build_highlight_material() if build else FurnitureUtils.get_highlight_material()
		FurnitureUtils.set_overlay(_model, material if highlighted else null)


## Winter (seit dem 22.12.2026): Pflanzen-Möbel draußen, die grün bleiben oder weiter blühen (GameConfig.winter_green_furniture,
## winter_bloom_furniture), sagen es dem Shader (winter_keep, wie bei Greenery) – sonst ruhen sie im Winter.
func _set_winter_keep() -> void:
	var keep := 0.0
	if data.id in GameConfig.winter_bloom_furniture:
		keep = 2.0
	elif data.id in GameConfig.winter_green_furniture:
		keep = 1.0
	if keep <= 0.0:
		return
	for node in _model.find_children("*", "GeometryInstance3D", true, false):
		(node as GeometryInstance3D).set_instance_shader_parameter(&"winter_keep", keep)


func _rebuild_model() -> void:
	if _model:
		remove_child(_model)
		_model.queue_free()
		_model = null
	_bodies.clear()
	_surfaces.clear()
	if data == null:
		return

	_model = FurnitureUtils.instantiate_model(data, variant)
	# "Intern" heißt: Das Modell wird nicht in die Szenendatei gespeichert und
	# taucht nicht im Szenenbaum auf – es entsteht immer frisch aus dem Datenblatt.
	add_child(_model, false, Node.INTERNAL_MODE_FRONT)

	if Engine.is_editor_hint():
		return
	_set_winter_keep()
	_bodies = FurnitureUtils.find_bodies(_model)
	for body in _bodies:
		body.collision_layer = FurnitureUtils.FURNITURE_LAYER_BIT
		body.collision_mask = 0
	_surfaces = FurnitureUtils.find_surfaces(_model)
