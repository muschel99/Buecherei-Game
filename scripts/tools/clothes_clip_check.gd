extends Node3D
## Sticht Stoff durch Stoff? (Testrunde „Story“, Punkt 5) Prüft ohne Bilder die Figuren in echten Haltungen (Stehen, Gehen, Sitzen):
## Gezählt werden die Ecken eines inneren Stücks (ClothingData.layer), die über der Außenseite eines äußeren stehen, und wie tief.
## Was der Shader ohnehin abschneidet (jenseits des Saums, Ärmel unter einer Jacke), zählt nicht. Bis GameConfig.chibi_layer_gap
## je Lage gleicht der Shader das beim Zeichnen aus – was tiefer sticht, sieht man im Spiel.
## Start: godot --headless --path . res://scenes/tools/clothes_clip_check.tscn -- [Optionen]
##   --looks=all | lindemann,trude   Hauptfiguren aus data/characters (Standard: all; none = keine)
##   --rolls=20 --seed=1             dazu so viele gewürfelte Passanten (Standard: 0)
##   --outfit=a,b,c --figure=0…5 --shape=-1…1   oder genau dieses Outfit
##   --poses=stand,walk,sit          (Standard: alle drei; walk = vier Zeitpunkte)
##   --min=6                         nur Paare mit mindestens so vielen Ecken nennen
##   --over=1                        nur Paare nennen, bei denen so viele tiefer stechen, als der Shader ausgleicht
##   --show=8                        dazu so viele einzelne Ecken je Paar (Lage, Richtung, Tiefe)

## So viel größer wird gerechnet: Bei Kanten von wenigen Millimetern hielte TriangleMesh.intersect_segment sonst jede Strecke für
## gleichlaufend mit dem Dreieck (feste Rundungsgrenze) und fände nie etwas.
const SCALE := 100.0

## So tief (m) wird nach dem äußeren Stück gesucht
const REACH := 0.03

var _min_hits := 6
var _allowed := 0.0
var _only_over := false
var _show := 0
var _xforms := {}   # Stück → Array[Transform3D] (Knochen mal Bindung, aus skeleton_updated)
var _model: ChibiPasserbyModel
var _arrays := {}   # Mesh → {"verts", "shapes", "bones", "weights", "uv", "custom", "index"}
var _total := {}
var _linings := {}  # Stück → je Ecke 1 = Innenseite (_find_linings)


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			args[a.substr(2, a.find("=") - 2)] = a.substr(a.find("=") + 1)
	_min_hits = int(args.get("min", "6"))
	_allowed = GameConfig.chibi_layer_gap
	_only_over = args.get("over", "0") == "1"
	_show = int(args.get("show", "0"))
	var poses := String(args.get("poses", "stand,walk,sit")).split(",", false)
	var jobs: Array[Dictionary] = []
	if args.has("outfit"):
		var outfit: Dictionary[StringName, Color] = {}
		for id in String(args.outfit).split(",", false):
			outfit[StringName(id)] = Color.WHITE
		jobs.append({"name": args.outfit, "figure": int(args.get("figure", "1")), "shape": float(args.get("shape", "0")), "outfit": outfit})
	else:
		var wanted := String(args.get("looks", "all")).split(",", false)
		for look in CharacterLook.all():
			if "all" in wanted or String(look.id) in wanted:
				jobs.append({"name": String(look.id), "look": look})
		var rng := RandomNumberGenerator.new()
		rng.seed = int(args.get("seed", "1"))
		for i in int(args.get("rolls", "0")):
			jobs.append({"name": "Passant %d" % i, "roll": rng.randi()})
	for job in jobs:
		await _check(job, poses)
	print("--- Summe je Paar ---")
	var keys := _total.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return _total[a].count > _total[b].count)
	for key: String in keys:
		print("%6d Ecken, davon %5d tiefer als %.0f mm, höchstens %4.1f mm  %s" % [_total[key].count, _total[key].over, _allowed * 1000.0,
			_total[key].deep * 1000.0, key])
	print("fertig")
	get_tree().quit()


func _check(job: Dictionary, poses: PackedStringArray) -> void:
	_model = ChibiPasserbyModel.new()
	add_child(_model)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(job.get("roll", 5))
	_model.randomize_look(rng)
	if job.has("look"):
		_model.apply_look(job.look)
	elif job.has("outfit"):
		_model.undress()
		_model.figure = job.figure
		_model.body_shape = job.shape
		_model.outfit = job.outfit
	_model.give_bag(false)
	await get_tree().process_frame
	var worn: Array[String] = []
	for id: StringName in _model.outfit:
		worn.append(String(id))
	print("%s (Figur %d, Form %.2f): %s" % [job.name, _model.figure, _model.body_shape, ", ".join(worn)])
	_find_linings()
	for pose in poses:
		var state: StringName = {"walk": &"walk", "sit": &"sit"}.get(pose, &"idle")
		var speed := 1.1 if pose == "walk" else 0.0
		# bis in die Haltung laufen lassen (Überblendung, Hinsetzen), dann an einem oder mehreren Zeitpunkten messen
		for i in 75:
			_model.animate(state, speed, 1.0 / 30.0)
			await get_tree().process_frame
		for k in (4 if pose == "walk" else 1):
			for i in 8:
				_model.animate(state, speed, 1.0 / 30.0)
				await get_tree().process_frame
			await _measure_pose(String(job.name), pose + (str(k) if pose == "walk" else ""))
	remove_child(_model)
	_model.queue_free()
	await get_tree().process_frame


func _measure_pose(who: String, pose: String) -> void:
	var skeleton := _model._skeleton
	_xforms.clear()
	skeleton.skeleton_updated.connect(_grab)
	for i in 3:
		if not _xforms.is_empty():
			break
		_model.animate(_model._prev_state, 0.0 if pose.begins_with("s") else 1.1, 1.0 / 60.0)
		await get_tree().process_frame
	skeleton.skeleton_updated.disconnect(_grab)
	if _xforms.is_empty():
		print("  (kein Skelett-Stand in der Haltung %s)" % pose)
		return
	var shells := {}
	for piece: String in _model._pieces:
		if piece.begins_with("Hair_"):
			continue
		shells[piece] = _shell(_model._pieces[piece], _xforms[piece])
		shells[piece]["lining"] = _linings.get(piece, PackedByteArray())
	var names := shells.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return _layer(a) < _layer(b))
	for i in names.size():
		for j in range(i + 1, names.size()):
			var inner: String = names[i]
			var outer: String = names[j]
			if _layer(inner) == _layer(outer):
				continue
			var found := _poking(shells[inner], shells[outer])
			var depths: Array = found.depths
			if depths.is_empty():
				continue
			depths.sort()
			var key := "%s durch %s" % [inner.trim_prefix("Cloth_"), outer.trim_prefix("Cloth_")]
			var sum: Dictionary = _total.get_or_add(key, {"count": 0, "deep": 0.0, "over": 0})
			sum.count += depths.size()
			sum.deep = maxf(sum.deep, depths[-1])
			var over := 0
			for d: float in depths:
				over += int(d > _allowed)
			sum.over += over
			if depths.size() < _min_hits or (_only_over and over < _min_hits):
				continue
			print("  %-6s %-34s %4d Ecken, Tiefe Mitte %4.1f, 95 %% unter %4.1f, höchstens %4.1f mm; Höhe %3d–%3d, seitlich %2d–%2d, vorn/hinten %3d…%3d cm" % [
				pose, key, depths.size(), depths[depths.size() / 2] * 1000.0, depths[int(depths.size() * 0.95)] * 1000.0, depths[-1] * 1000.0,
				roundi(found.lo.y * 100), roundi(found.hi.y * 100), roundi(found.lo.x * 100), roundi(found.hi.x * 100),
				roundi(found.lo.z * 100), roundi(found.hi.z * 100)])
			var points: Array = found.points
			points.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
			for k in mini(_show, points.size()):
				var q: Array = points[k * points.size() / _show] if points.size() > _show else points[k]
				print("      %4.1f mm bei (%.3f, %.3f, %.3f), schaut nach (%.2f, %.2f, %.2f)" % [q[0] * 1000.0, q[1].x, q[1].y, q[1].z,
					q[2].x, q[2].y, q[2].z])


## Innenseiten (umgeschlagene Säume): Sie schauen zum Körper und liegen richtig, wenn sie weiter innen sind als die des äußeren
## Stücks – sie zählen nicht. Gesucht in der Ruhehaltung (dort liegen Arme und Beine frei): Vor der Ecke steht gleich der Körper
## (auf derselben Seite, nicht das andere Bein) oder die eigene gegenüberliegende Seite.
func _find_linings() -> void:
	_linings.clear()
	var body := _shell(_model._body, [], true)
	var body_tri: TriangleMesh = body.tri
	for piece: String in _model._pieces:
		if piece.begins_with("Hair_"):
			continue
		var rest := _shell(_model._pieces[piece], [])
		var flags := PackedByteArray()
		flags.resize(rest.verts.size())
		for i in flags.size():
			var n: Vector3 = rest.normals[i]
			if rest.seen[i] == 0 or n.length_squared() < 1e-12:
				continue
			n = n.normalized()
			var v: Vector3 = rest.verts[i]
			if not (rest.tri as TriangleMesh).intersect_segment(v + n * 0.1, v + n * 0.45 * SCALE).is_empty():
				flags[i] = 1
				continue
			var hit := body_tri.intersect_segment(v + n * 0.02, v + n * 0.14 * SCALE)
			if not hit.is_empty() and (signf(hit.position.x) == signf(v.x) or v.y > 0.75 * SCALE):
				flags[i] = 1
		_linings[piece] = flags


func _layer(piece: String) -> int:
	for id: StringName in _model.outfit:
		var data := Wardrobe.item(id)
		if data and data.node_name() == piece:
			return data.layer()
	return 9


## Lage aller Knochen je Stück (nur im Signal skeleton_updated steht die fertige Haltung mit allen Modifikatoren).
func _grab() -> void:
	var skeleton := _model._skeleton
	for piece: String in _model._pieces:
		var mi: MeshInstance3D = _model._pieces[piece]
		var skin := mi.skin
		var list: Array[Transform3D] = []
		for b in skin.get_bind_count():
			var bone := skin.get_bind_bone(b)
			if bone < 0:
				bone = skeleton.find_bone(skin.get_bind_name(b))
			list.append(skeleton.get_bone_global_pose(bone) * skin.get_bind_pose(b) if bone >= 0 else Transform3D.IDENTITY)
		_xforms[piece] = list


## Daten eines Netzes (alle Flächen zusammen, einmal gelesen).
func _data(mesh: ArrayMesh) -> Dictionary:
	if _arrays.has(mesh):
		return _arrays[mesh]
	var arrays := mesh.surface_get_arrays(0)
	var shapes: Array[PackedVector3Array] = []
	for shape: Array in mesh.surface_get_blend_shape_arrays(0):
		shapes.append(shape[Mesh.ARRAY_VERTEX])
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var custom = arrays[Mesh.ARRAY_CUSTOM0]
	var d := {"verts": verts, "shapes": shapes, "bones": arrays[Mesh.ARRAY_BONES], "weights": arrays[Mesh.ARRAY_WEIGHTS],
		"uv": arrays[Mesh.ARRAY_TEX_UV], "custom": custom if custom is PackedFloat32Array else PackedFloat32Array(),
		"index": arrays[Mesh.ARRAY_INDEX], "relative": mesh.blend_shape_mode == Mesh.BLEND_SHAPE_MODE_RELATIVE}
	_arrays[mesh] = d
	return d


## Ein Stück in der jetzigen Haltung: sichtbare Dreiecke (faces) und ihre Kanten (edges, jede einmal).
func _shell(mi: MeshInstance3D, xforms: Array, everything: bool = false) -> Dictionary:
	var d := _data(mi.mesh)
	var verts: PackedVector3Array = d.verts.duplicate()
	var shapes: Array[PackedVector3Array] = d.shapes
	for s in shapes.size():
		var w := mi.get_blend_shape_value(s)
		if absf(w) < 0.001:
			continue
		var target := shapes[s]
		var base: PackedVector3Array = d.verts
		for i in verts.size():
			verts[i] += (target[i] if d.relative else target[i] - base[i]) * w
	var bones: PackedInt32Array = d.bones
	var weights: PackedFloat32Array = d.weights
	var per := bones.size() / verts.size()
	for i in verts.size():
		if xforms.is_empty():
			verts[i] *= SCALE      # Ruhehaltung
			continue
		var p := Vector3.ZERO
		for k in per:
			var w := weights[i * per + k]
			if w > 0.0:
				p += (xforms[bones[i * per + k]] as Transform3D) * verts[i] * w
		verts[i] = p * SCALE
	var uv: PackedVector2Array = d.uv if d.uv is PackedVector2Array else PackedVector2Array()
	var custom: PackedFloat32Array = d.custom
	var hide_sleeves := float(mi.get_instance_shader_parameter("hide_sleeves") if mi.get_instance_shader_parameter("hide_sleeves") != null else 0.0) > 0.5
	var index: PackedInt32Array = d.index
	var faces := PackedVector3Array()
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	var seen := PackedByteArray()
	seen.resize(verts.size())
	for t in range(0, index.size(), 3):
		var visible := true
		for k in 3:
			var v := index[t + k]
			if not everything and uv.size() > v and uv[v].x < 0.0:
				visible = false
			if hide_sleeves and custom.size() > v * 4 + 3 and custom[v * 4 + 3] < -0.5:
				visible = false
		if not visible:
			continue
		var a := index[t]
		var b := index[t + 1]
		var c := index[t + 2]
		# Godot: Vorderseite im Uhrzeigersinn
		var n := (verts[c] - verts[a]).cross(verts[b] - verts[a])
		for v: int in [a, b, c]:
			normals[v] += n
			seen[v] = 1
			faces.append(verts[v])
	var tri := TriangleMesh.new()
	if faces.size() >= 3:
		tri.create_from_faces(faces)
	return {"tri": tri, "faces": faces, "verts": verts, "normals": normals, "seen": seen, "empty": faces.size() < 3}


## Ecken des inneren Stücks, die über der Außenseite des äußeren stehen (Strahl nach innen trifft dessen Außenseite), und wie tief.
func _poking(inner: Dictionary, outer: Dictionary) -> Dictionary:
	var depths := []
	var points := []
	var lo := Vector3.INF
	var hi := -Vector3.INF
	if inner.empty or outer.empty:
		return {"depths": depths, "lo": lo, "hi": hi, "points": points}
	var verts: PackedVector3Array = inner.verts
	var normals: PackedVector3Array = inner.normals
	var seen: PackedByteArray = inner.seen
	var tri: TriangleMesh = outer.tri
	var lining: PackedByteArray = inner.lining
	for i in verts.size():
		if seen[i] == 0 or lining[i] == 1 or normals[i].length_squared() < 1e-12:
			continue
		var n := normals[i].normalized()
		var hit := tri.intersect_segment(verts[i], verts[i] - n * REACH * SCALE)
		if hit.is_empty():
			continue
		# dieselbe Richtung wie die wirkliche Vorderseite des Dreiecks (hit.normal zeigt immer zum Strahl): Es ist die Außenseite,
		# nicht die Innenseite am Saum oder das andere Bein
		var f: int = hit.face_index * 3
		var side := (outer.faces[f + 2] - outer.faces[f]).cross(outer.faces[f + 1] - outer.faces[f]) as Vector3
		if side.normalized().dot(n) < 0.5:
			continue
		# liegt darüber noch eine Lage des äußeren Stücks, ist die Ecke verdeckt
		if not tri.intersect_segment(verts[i] + n * 0.02, verts[i] + n * REACH * SCALE).is_empty():
			continue
		depths.append(verts[i].distance_to(hit.position) / SCALE)
		if _show > 0:
			points.append([depths[-1], verts[i] / SCALE, n])
		var q := verts[i] / SCALE
		q.x = absf(q.x)
		lo = lo.min(q)
		hi = hi.max(q)
	return {"depths": depths, "lo": lo, "hi": hi, "points": points}
