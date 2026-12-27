class_name WaterLilies
extends Node3D
## Seerosen im Bach (seit der Design-Runde „22 Verbesserungen“): an jedem Platz in GameConfig.stream_lily_spots ein Grüppchen
## Seerosenblätter (verschieden groß und gedreht, nie übereinander) und ein, zwei Blüten dazwischen – im Herbst blüht nur noch jede
## zweite (wechselt nur, wenn die Kamera gerade nicht hinsieht). Alles schaukelt ganz sanft auf den Wellen. Im Winter ist der Bach
## zugefroren: dann sind auch die Blätter fort (seit dem Winter, Schritt 2; ebenso nur, wenn die Kamera nicht hinsieht).
## Ein Platz wird auf den Bach geschoben: Er bleibt auf seiner Seite der Mitte, die Blätter liegen ganz im Wasser (Abstand zum Ufer)
## und nicht an der Brücke oder in den Tunneln. Libellen setzen sich gern auf die Blätter (Gruppe PAD_GROUP, Dragonflies).
## Modelle: assets/models/world/water_lily_pad.glb, water_lily_flower.glb (tools/blender/build_storybook_pond.py, Ursprung =
## Wasserspiegel). Lage in Koordinaten unter „Outside“ (wie die Gasse).

const PAD := preload("res://assets/models/world/water_lily_pad.glb")
const FLOWER := preload("res://assets/models/world/water_lily_flower.glb")
## Seerosenblätter (für Libellen, die sich setzen wollen)
const PAD_GROUP := &"water_lily_pads"
## Halbmesser des Blatts im Modell und Platz einer Blüte (m)
const PAD_RADIUS := 0.12
const FLOWER_RADIUS := 0.055
## Abstand der Blätter zum Ufer (m) und so weit von der Brücke und den Gartenmauern bleiben die Grüppchen weg (m)
const BANK_MARGIN := 0.07
const BRIDGE_MARGIN := 2.0
const WALL_MARGIN := 1.2

var _floats: Array[Node3D] = []
var _phases := PackedFloat32Array()
var _rest_y := PackedFloat32Array()
var _flowers: Array[Node3D] = []
var _pads: Array[Node3D] = []
var _time := 0.0
var _season_wait := 0.0


func _ready() -> void:
	var line := StreetLayout.backyard_stream_line()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for spot in GameConfig.stream_lily_spots:
		_add_cluster(line, spot, rng)
	_update_flowers(true)


func _process(delta: float) -> void:
	_time += delta
	# sanftes Schaukeln: jedes Teil etwas anders (Höhe ± 1 mm, Neigung um Bruchteile eines Grads)
	for i in _floats.size():
		var node := _floats[i]
		var p := _phases[i]
		node.position.y = _rest_y[i] + 0.0011 * sin(_time * 0.9 + p)
		node.rotation.x = 0.008 * sin(_time * 0.7 + p * 1.3)
		node.rotation.z = 0.008 * sin(_time * 0.8 + p * 0.7)
	_season_wait -= delta
	if _season_wait <= 0.0:
		_season_wait = 5.0
		_update_flowers(false)


## Ein Grüppchen an einem Platz: Mitte auf den Bach schieben, dann Blätter und Blüten ohne Überlappung verteilen.
func _add_cluster(line: PackedVector2Array, spot: Vector2, rng: RandomNumberGenerator) -> void:
	var near := _nearest_on_line(line, spot)
	var center: Vector2 = near[0]
	var along: Vector2 = near[1]
	var side := Vector2(-along.y, along.x)
	var lat := (spot - center).dot(side)
	var half := GameConfig.backyard_stream_width / 2.0
	if center.distance_to(GameConfig.backyard_bridge_center) < BRIDGE_MARGIN \
			or center.x > GameConfig.backyard_left_x - WALL_MARGIN or center.x < StreetLayout.backyard_right_x() + WALL_MARGIN:
		push_warning("Seerosen: Platz %s liegt zu nah an Brücke oder Mauer – ausgelassen." % spot)
		return
	# Mitte des Grüppchens auf der Seite des Platzes, mit Platz für ein Blatt bis zum Ufer
	var reach := half - PAD_RADIUS - BANK_MARGIN
	var base_lat := signf(lat if absf(lat) > 0.01 else 1.0) * clampf(absf(lat), reach * 0.45, reach)
	var taken: Array[Vector3] = []
	var pads := rng.randi_range(GameConfig.stream_lily_pads.x, GameConfig.stream_lily_pads.y)
	var flowers := rng.randi_range(GameConfig.stream_lily_flowers.x, GameConfig.stream_lily_flowers.y)
	for i in pads + flowers:
		var is_pad := i < pads
		var scale_value := rng.randf_range(0.7, 1.15) if is_pad else rng.randf_range(0.85, 1.1)
		var radius := (PAD_RADIUS if is_pad else FLOWER_RADIUS) * scale_value
		for attempt in 24:
			var u := rng.randf_range(-0.42, 0.42)
			var w := clampf(base_lat + rng.randf_range(-0.16, 0.16), -(half - radius - BANK_MARGIN), half - radius - BANK_MARGIN)
			var at := center + along * u + side * w
			if _overlaps(taken, at, radius):
				continue
			taken.append(Vector3(at.x, at.y, radius))
			_add_float(PAD if is_pad else FLOWER, at, scale_value, rng, is_pad)
			break


## Liegt ein Kreis (Mitte at, Halbmesser radius) über einem schon gesetzten (mit 1 cm Luft)?
func _overlaps(taken: Array[Vector3], at: Vector2, radius: float) -> bool:
	for other in taken:
		if Vector2(other.x, other.y).distance_to(at) < other.z + radius + 0.01:
			return true
	return false


func _add_float(scene: PackedScene, at: Vector2, scale_value: float, rng: RandomNumberGenerator, is_pad: bool) -> void:
	var node := scene.instantiate() as Node3D
	node.name = ("Pad%d" if is_pad else "Flower%d") % _floats.size()
	var holder := Node3D.new()
	holder.rotation.y = rng.randf_range(0.0, TAU)
	holder.scale = Vector3.ONE * scale_value
	holder.add_child(node)
	# Höhe: Ursprung knapp über dem Wasserspiegel (schaukelt um ± 1 mm, nie unter die Wasserfläche)
	var y := GameConfig.backyard_water_level + 0.0018
	holder.position = Vector3(at.x, y, at.y)
	add_child(holder)
	for mesh in holder.find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_floats.append(holder)
	_phases.append(rng.randf_range(0.0, TAU))
	_rest_y.append(y)
	if is_pad:
		holder.add_to_group(PAD_GROUP)
		_pads.append(holder)
	else:
		_flowers.append(holder)


## Blüten im Sommer alle, im Herbst jede zweite, im Winter keine (und keine Blätter – der Bach ist zugefroren); ohne force nur,
## wenn die Kamera die Stelle gerade nicht sieht.
func _update_flowers(force: bool) -> void:
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	for i in _flowers.size():
		var bloom := not Season.is_winter() and (not Season.is_autumn() or i % 2 == 0)
		_show(_flowers[i], bloom, force, camera)
	for pad in _pads:
		_show(pad, not Season.is_winter(), force, camera)


func _show(node: Node3D, on: bool, force: bool, camera: Camera3D) -> void:
	if node.visible == on:
		return
	if force or camera == null or not camera.is_position_in_frustum(node.global_position):
		node.visible = on


## Nächster Punkt auf der Mittellinie und die Fließrichtung dort: [Vector2 Punkt, Vector2 Richtung].
static func _nearest_on_line(line: PackedVector2Array, p: Vector2) -> Array:
	var best := line[0]
	var best_dir := Vector2.RIGHT
	var best_d := INF
	for i in range(1, line.size()):
		var a := line[i - 1]
		var b := line[i]
		var ab := b - a
		var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
		var q := a + ab * t
		var d := q.distance_squared_to(p)
		if d < best_d:
			best_d = d
			best = q
			best_dir = ab.normalized()
	return [best, best_dir]
