class_name FurniturePreview
extends Node3D
## Die Vorschau eines Möbelstücks im Gestaltungsmodus.
##
## Seit der Design-Runde (Wunsch der Entwicklerin: das blaue Leuchten gefiel ihr nicht) zeigt sie das echte Möbel in
## seinen Farben, im Licht des Raums und mit Schatten; darüber liegt nur eine dünne Schicht
## (FurnitureUtils.make_preview_overlay): passt = feiner warmer Rand, der langsam atmet, passt nicht = sanft korallrot
## (die Farbe wechselt weich). Die Vorschau hat selbst keine Kollision,
## kennt aber die Kollisionsformen des Möbelstücks, damit der Gestaltungsmodus
## prüfen kann, ob an der gewünschten Stelle Platz ist.

## So viel werden die Formen beim Prüfen verkleinert (in Metern), damit bloßes Berühren erlaubt ist.
const SHRINK := 0.02

var data: FurnitureData = null

var _material: ShaderMaterial
## Tönung jetzt und Ziel (0 = passt, 1 = passt nicht); _process blendet weich über
var _tint := 0.0
var _tint_target := 0.0
var _model: Node3D = null
var _shapes: Array[CollisionShape3D] = []
var _shrunk_shapes: Array[Shape3D] = []
var _model_box := AABB()


func _init() -> void:
	_material = FurnitureUtils.make_preview_overlay()
	set_valid(true)
	_tint = _tint_target
	_material.set_shader_parameter("tint", _tint)


func _process(delta: float) -> void:
	if is_equal_approx(_tint, _tint_target):
		return
	_tint = move_toward(_tint, _tint_target, delta * GameConfig.preview_tint_speed)
	_material.set_shader_parameter("tint", _tint)


## Baut die Vorschau für ein Möbelstück.
## extras: Dinge, die mitwandern (z. B. die Vase auf dem Tisch), als
## Liste von { "data": FurnitureData, "transform": Transform3D relativ zum Möbelstück }.
func setup(new_data: FurnitureData, extras: Array[Dictionary] = []) -> void:
	clear()
	data = new_data
	_model = FurnitureUtils.instantiate_model(data)
	add_child(_model)
	_prepare(_model)
	_shapes = FurnitureUtils.find_body_shapes(_model)
	for collision in _shapes:
		_shrunk_shapes.append(FurnitureUtils.shrink_shape(collision.shape, SHRINK))
	_model_box = FurnitureUtils.get_local_aabb(_model)

	for extra in extras:
		var extra_model := FurnitureUtils.instantiate_model(extra["data"])
		add_child(extra_model)
		extra_model.transform = extra["transform"]
		_prepare(extra_model)


## Zeigt in der Vorschau, was im Möbelstück steckt (z. B. die Bücher eines Regals),
## damit man beim Verschieben sieht, dass sie mitwandern.
func show_contents_of(item: PlacedFurniture) -> void:
	if _model == null or item.get_model() == null:
		return
	var original := _find_shelf(item.get_model())
	var copy := _find_shelf(_model)
	if original and copy:
		copy.copy_contents_from(original)


static func _find_shelf(root: Node) -> BookShelf:
	for node in root.find_children("*", "", true, false):
		if node is BookShelf:
			return node
	return null


func clear() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_model = null
	_shapes.clear()
	_shrunk_shapes.clear()
	data = null


func set_valid(valid: bool) -> void:
	_tint_target = 0.0 if valid else 1.0


## Die acht Ecken des umgebenden Quaders des Möbelstücks (ohne Mitwanderndes), in der Welt
## (z. B. um zu prüfen, ob Deko ins Regalfach passt).
func get_world_corners() -> PackedVector3Array:
	var corners := PackedVector3Array()
	for i in 8:
		corners.append(global_transform * _model_box.get_endpoint(i))
	return corners


## Kollisionsformen des Möbelstücks (für die Platzprüfung).
func get_shapes() -> Array[CollisionShape3D]:
	return _shapes


## Die etwas verkleinerte Version der Form mit gleicher Nummer.
func get_shrunk_shape(index: int) -> Shape3D:
	return _shrunk_shapes[index]


func _prepare(model: Node3D) -> void:
	FurnitureUtils.make_preview_only(model, true)
	FurnitureUtils.set_overlay(model, _material)
