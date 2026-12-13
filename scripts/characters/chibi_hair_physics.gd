class_name ChibiHairPhysics
extends SkeletonModifier3D
## Haar-Physik der Chibi-Figuren (seit dem 11.12.2026, Wunsch der Entwicklerin): Lange Haare, Zöpfe und Pferdeschwänze
## hängen an Ketten aus Feder-Knochen ("Hair<Kette>1" … "Hair<Kette>Tip", gebaut von tools/blender/chibi_hair_rig.py).
## Jede Kette ist eine Reihe von Punkten: Der Ansatz sitzt fest am Kopf, die übrigen Punkte sind träge, Federn ziehen sie in die
## Form der Frisur zurück, und die Glieder bleiben gleich lang ("Follow the Leader" mit Geschwindigkeits-Ausgleich, nach Müller
## u. a. 2012). So schwingt das Haar beim Losgehen, Anhalten und Umdrehen nach, ohne zu knicken, und ruht nach ein, zwei Schwüngen:
## - Federn am Ansatz straff, zur Spitze locker (GameConfig.chibi_hair_spring_hz, je Frisur mal ClothingData.hair_stiffness).
## - Biege-Steifigkeit: Jedes Glied will zum vorigen so stehen wie in der Frisur (chibi_hair_bend) – die Strähne schwingt als
##   Ganzes und behält ihre Locken, statt im Zickzack zu zappeln. Mehr als chibi_hair_max_bend knickt kein Glied gegenüber dem
##   vorigen ab, und keines steht mehr als chibi_hair_max_swing von seiner Richtung in der Frisur weg (auch bei schnellen
##   Drehungen nicht – das Haar flöge sonst waagerecht auseinander und das Netz dehnte sich sichtbar).
## - Dämpfung gegenüber dem Kopf (wie Reibung im Haar: chibi_hair_damping), zwischen Nachbarpunkten (chibi_hair_inner_damping:
##   die Strähne zappelt nicht im Zickzack) und etwas Luftwiderstand (chibi_hair_air): Beim Gehen und Radfahren weht das Haar
##   leicht nach hinten, im Auto nicht (ChibiCharacter.hair_in_vehicle).
## - Lange Haare und Zöpfe behalten ihre gebaute Länge und Dicke (Zusatzangabe "full_size"), auch wenn der Kopf kleiner gerechnet
##   wird (GameConfig.chibi_head_scale) – nur ihr Ansatz sitzt am kleineren Kopf. Sonst zöge die Kette sie in Brust und Schultern
##   (vor der Haar-Physik hingen sie unterhalb des Kinns am Oberkörper, in voller Größe). Zöpfchen schrumpfen wie bisher mit.
## - Schwerkraft nur, soweit der Kopf geneigt ist: Aufrecht bleibt die gebaute Frisur genau, wie sie ist; neigt die Figur den
##   Kopf oder bückt sie sich, hängt das Haar nach unten (chibi_hair_gravity).
## - Dreht sich die ganze Figur (Passanten wenden sehr schnell), nimmt sie ihr Haar zum Teil mit (chibi_hair_turn_carry) – es
##   schwingt nach, fliegt aber nicht auseinander. Losgehen und Anhalten wirken ganz.
## - Wind draußen (Weather.wind, mit Böen, je Kette etwas anders; nicht drinnen: ChibiCharacter.hair_indoors).
## - Rumpf, Schultern, Oberarme, Hals und Kopf halten das Haar als Kugeln und Kapseln auf Abstand (Maße je Figur aus der
##   Frisur-Datei, Zusatzangabe "chibi_hair"; dünne und dicke Figuren: die Maße wachsen mit, am Kopf mit dessen Größe).
## ChibiCharacter legt den Knoten an, wenn die Frisur Feder-Knochen hat, immer als letzten Modifikator am Skelett (er braucht die
## fertige Haltung samt Kopfdrehung; ChibiPasserbyModel ruft nach seinen Modifikatoren refresh()). Weit weg
## (chibi_hair_physics_distance) oder unsichtbar ruht die Physik, das Haar hängt dann in seiner gebauten Form.
## (Godots SpringBoneSimulator3D passte nicht: Er rechnet nur vom Ansatz zur Spitze und dämpft gegenüber der Welt – die Spitzen
## knickten schon im Stehen um bis zu 90°.)
## Alle Punkte aller Ketten liegen hintereinander in einfachen Listen dieses Knotens (_first/_count je Kette): So rechnet GDScript
## ohne Kopien und Umwege (eine Figur mit langen Haaren kostet etwa 0,1 ms je Bild).

## Längster Rechenschritt (s): Bei wenigen Bildern je Sekunde rechnet die Physik mehrere kleine Schritte (bleibt so ruhig).
const MAX_STEP := 1.0 / 60.0
## Geschwindigkeits-Ausgleich beim Längehalten (0–1; ohne ihn schleudern die Spitzen zu sehr, Müller u. a. 2012)
const FTL_DAMPING := 0.9
## Liegen alle Punkte einer Kette so nah (m) an ihrer Frisur-Lage, bleiben die Knochen in Ruhe (spart das Drehen).
const STILL := 0.002

## Wie straff diese Frisur schwingt (ClothingData.hair_stiffness).
var stiffness_scale := 1.0:
	set(value):
		stiffness_scale = value
		_tune()
## Drinnen (kein Wind) bzw. im Auto (kein Wind und kein Fahrtwind) – ChibiCharacter reicht das weiter.
var indoors := false
var in_vehicle := false
## Feder-Knochen der Frisur (aus Wardrobe.mesh_for): "bones", "colliders", "radius", "full_size"
var rig: Dictionary = {}

# Je Kette: erster Punkt, Zahl der Punkte, Elternknochen (Kopf) und seine Ruhe-Drehung umgekehrt, Phase der Böen
var _first := PackedInt32Array()
var _count := PackedInt32Array()
var _parent := PackedInt32Array()
var _parent_unrest: Array[Basis] = []
var _phase := PackedFloat32Array()
# Ketten in gebauter Größe (nicht mit dem Kopf verkleinert)
var _full_size := false
# Je Punkt (Punkt k einer Kette = Anfang ihres Knochens k, der letzte = Spitze)
var _bone := PackedInt32Array()
var _rest: Array[Transform3D] = []
var _x := PackedVector3Array()
var _v := PackedVector3Array()
var _goal := PackedVector3Array()
var _goal_prev := PackedVector3Array()
var _p := PackedVector3Array()
var _corr := PackedVector3Array()
var _length := PackedFloat32Array()
var _spring := PackedFloat32Array()
var _bend := PackedFloat32Array()
var _bend_k := PackedFloat32Array()
var _radius := PackedFloat32Array()
# Kugeln und Kapseln: Knochen, Lage a/b im Skelett (Ruhe), Halbmesser dünn/mittel/dick – und ihre Lage jetzt (Welt)
var _col_bone := PackedInt32Array()
var _col_a := PackedVector3Array()
var _col_b := PackedVector3Array()
var _col_r := PackedVector3Array()
var _col_unrest: Array[Transform3D] = []
var _col_wa := PackedVector3Array()
var _col_wb := PackedVector3Array()
var _col_wr := PackedFloat32Array()
var _near := PackedInt32Array()
var _body_shape := 0.0
var _running := false
var _reset_pending := true
var _check_wait := 0.0
var _time := 0.0
var _step_h := -1.0
var _world_prev := Transform3D()


## Ketten und Kollision aus den Angaben der Frisur anlegen (der Knoten hängt schon am Skelett, die Knochen sind da).
func setup(rig_data: Dictionary, body_shape: float, stiffness: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	rig = rig_data
	_body_shape = body_shape
	# (Packed-Listen einzeln leeren: in einer Schleife über [_first, …] änderte clear() nur eine Kopie)
	_first.clear()
	_count.clear()
	_parent.clear()
	_phase.clear()
	_bone.clear()
	_radius.clear()
	_parent_unrest.clear()
	_rest.clear()
	var radius: Dictionary = rig.get("radius", {})
	_full_size = bool(rig.get("full_size", false))
	for entry: Array in rig.get("bones", []):
		var tip: String = entry[0]
		if not tip.ends_with("Tip"):
			continue
		# von der Spitze zurück bis zum ersten Glied (dessen Eltern-Knochen ist kein Haar mehr: der Kopf)
		var chain: Array[int] = []
		var bone := sk.find_bone(tip)
		while bone >= 0 and sk.get_bone_name(bone).begins_with("Hair"):
			chain.push_front(bone)
			bone = sk.get_bone_parent(bone)
		if chain.size() < 2 or bone < 0:
			continue
		_first.append(_bone.size())
		_count.append(chain.size())
		_parent.append(bone)
		_parent_unrest.append(sk.get_bone_global_rest(bone).basis.orthonormalized().inverse())
		_phase.append(randf() * TAU)
		for k in chain.size():
			_bone.append(chain[k])
			_rest.append(sk.get_bone_rest(chain[k]))
			# Punkt k (ab 1) ist das Ende von Glied k - 1; Punkt 0 sitzt fest am Kopf
			_radius.append(float(radius.get(sk.get_bone_name(chain[maxi(k - 1, 0)]), 0.015)))
	var zeros := PackedVector3Array()
	zeros.resize(_bone.size())
	zeros.fill(Vector3.ZERO)
	_x = zeros.duplicate()
	_v = zeros.duplicate()
	_goal = zeros.duplicate()
	_goal_prev = zeros.duplicate()
	_p = zeros.duplicate()
	_corr = zeros.duplicate()
	var numbers := PackedFloat32Array()
	numbers.resize(_bone.size())
	numbers.fill(0.0)
	_length = numbers.duplicate()
	_spring = numbers.duplicate()
	_bend = numbers.duplicate()
	_bend_k = numbers.duplicate()
	_make_colliders(sk)
	stiffness_scale = stiffness   # stimmt auch die Federn ab (_tune)
	refresh()


## Nach neuen Modifikatoren am Skelett: wieder an letzter Stelle rechnen und in Ruhe beginnen.
func refresh() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	sk.move_child(self, -1)
	_reset_pending = true


## Körperform -1 (dünn) … 1 (dick): Kugeln und Kapseln wachsen mit.
func set_body_shape(value: float) -> void:
	_body_shape = value


func chain_count() -> int:
	return _first.size()


func collider_count() -> int:
	return _col_bone.size()


## Für Prüf-Szenen: größter Abstand eines Punkts von seiner Frisur-Lage (m).
func max_offset() -> float:
	var worst := 0.0
	for i in _x.size():
		worst = maxf(worst, _x[i].distance_to(_goal[i]))
	return worst


## Für Prüf-Szenen: stärkster Zickzack (m) – wie weit ein Punkt aus der Mitte seiner Nachbarn verschoben ist (gegenüber der
## Frisur). Gleichmäßiges Schwingen ergibt fast 0, Knicke viel.
func max_kink() -> float:
	var worst := 0.0
	for c in _first.size():
		for k in range(1, _count[c] - 1):
			var i := _first[c] + k
			var around := (_x[i - 1] - _goal[i - 1] + _x[i + 1] - _goal[i + 1]) * 0.5
			worst = maxf(worst, (_x[i] - _goal[i]).distance_to(around))
	return worst


## Federn (ω² aus Schwingungen je Sekunde) und Biege-Steifigkeit je Punkt, am Ansatz straff, zur Spitze locker.
func _tune() -> void:
	var hz: Vector2 = GameConfig.chibi_hair_spring_hz * stiffness_scale
	var bend: Vector2 = GameConfig.chibi_hair_bend
	for c in _first.size():
		var n := _count[c]
		for k in n:
			var u := float(k) / float(n - 1)
			_spring[_first[c] + k] = pow(TAU * lerpf(hz.x, hz.y, u), 2.0)
			_bend[_first[c] + k] = lerpf(bend.x, bend.y, u) * stiffness_scale
	_step_h = -1.0


func _make_colliders(sk: Skeleton3D) -> void:
	_col_bone.clear()
	_col_a.clear()
	_col_b.clear()
	_col_r.clear()
	_col_unrest.clear()
	var shapes: Dictionary = rig.get("colliders", {})
	for key: String in shapes:
		var shape: Dictionary = shapes[key]
		var bone := sk.find_bone(shape.bone)
		if bone < 0:
			continue
		var r: Array = shape.r
		_col_bone.append(bone)
		_col_a.append(_vec(shape.a))
		_col_b.append(_vec(shape.b))
		_col_r.append(Vector3(r[0], r[1], r[2]))
		_col_unrest.append(sk.get_bone_global_rest(bone).affine_inverse())
	_col_wa.resize(_col_bone.size())
	_col_wb.resize(_col_bone.size())
	_col_wr.resize(_col_bone.size())


func _process(delta: float) -> void:
	_check_wait -= delta
	if _check_wait > 0.0:
		return
	_check_wait = 0.25 + randf() * 0.1
	# nur rechnen, wenn die Figur zu sehen und nah an der Kamera ist
	var sk := get_skeleton()
	var want := sk != null and GameConfig.chibi_hair_physics and is_visible_in_tree() and not _first.is_empty()
	if want:
		var camera := get_viewport().get_camera_3d()
		if camera:
			want = camera.global_position.distance_to(sk.global_position) < GameConfig.chibi_hair_physics_distance
	if want and not _running:
		_reset_pending = true
	_running = want


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	if not _running or delta <= 0.0:
		# ruht: das Haar hängt in seiner gebauten Form (Ketten in gebauter Größe bleiben so groß)
		for c in _first.size():
			_keep_size(sk, _first[c], sk.get_bone_global_pose(_parent[c]))
		return
	_time += delta
	var world := sk.global_transform
	var inv_world := world.affine_inverse()
	var world_turn := world.basis.orthonormalized()
	var grown := world.basis.get_scale().x   # Fahrer im Auto sind verkleinert
	# Lage der Kugeln und Kapseln jetzt (mit der Haltung, am Kopf mit dessen Größe)
	for c in _col_bone.size():
		var m := world * sk.get_bone_global_pose(_col_bone[c]) * _col_unrest[c]
		_col_wa[c] = m * _col_a[c]
		_col_wb[c] = m * _col_b[c]
		var r := _col_r[c]
		var size := lerpf(r.y, r.z, _body_shape) if _body_shape >= 0.0 else lerpf(r.y, r.x, -_body_shape)
		_col_wr[c] = size * m.basis.get_scale().x
	var steps := maxi(1, ceili(delta / MAX_STEP - 0.01))
	var h := delta / steps
	if absf(h - _step_h) > 0.0002:
		_step_h = h
		for i in _bend.size():
			_bend_k[i] = 1.0 - exp(-_bend[i] * h)
	var damp := 1.0 - exp(-GameConfig.chibi_hair_damping * h)
	var inner := 1.0 - exp(-GameConfig.chibi_hair_inner_damping * h)
	var air := 0.0 if in_vehicle else 1.0 - exp(-GameConfig.chibi_hair_air * h)
	var max_bend := deg_to_rad(GameConfig.chibi_hair_max_bend)
	var cos_bend := cos(max_bend)
	var max_swing := deg_to_rad(GameConfig.chibi_hair_max_swing)
	var wind := Vector3.ZERO
	if not in_vehicle and not indoors and Weather.wind > 0.0:
		wind = GameConfig.chibi_hair_wind_direction.normalized() * (GameConfig.chibi_hair_wind * Weather.wind)
	# Drehung der ganzen Figur seit dem letzten Bild: das Haar zum Teil mitnehmen (um die Figur herum)
	var carry := GameConfig.chibi_hair_turn_carry
	if not _reset_pending and carry > 0.0:
		var turned := world_turn * _world_prev.basis.orthonormalized().inverse()
		if not turned.is_equal_approx(Basis.IDENTITY):
			var part := Basis(Quaternion.IDENTITY.slerp(turned.get_rotation_quaternion(), carry))
			var pivot := _world_prev.origin
			for i in _x.size():
				_x[i] = pivot + part * (_x[i] - pivot)
				_v[i] = part * _v[i]
				# auch die alte Frisur-Lage: sonst zählte die Dämpfung die mitgenommene Drehung noch einmal
				_goal[i] = pivot + part * (_goal[i] - pivot)
	_world_prev = world
	for c in _first.size():
		var a := _first[c]
		var n := _count[c]
		var head := sk.get_bone_global_pose(_parent[c])
		# Frisur-Lage der Punkte (Welt) aus der jetzigen Lage des Kopfs und den Ruhelagen der Glieder
		var g := world * _root(head, a)
		for k in n:
			var i := a + k
			if k > 0:
				g = g * _rest[i]
				_length[i] = g.origin.distance_to(_goal[i - 1])
			_goal_prev[i] = _goal[i]
			_goal[i] = g.origin
		# Sprung (aus dem Vorrat an eine neue Stelle) oder neu eingeschaltet: in Ruhe beginnen
		if _reset_pending or _goal[a].distance_to(_goal_prev[a]) > 1.0 + 30.0 * delta:
			for i in range(a, a + n):
				_x[i] = _goal[i]
				_goal_prev[i] = _goal[i]
				_v[i] = Vector3.ZERO
		else:
			# Schwerkraft nur, soweit der Kopf gegenüber seiner Ruhelage geneigt ist (aufrecht bleibt die Frisur, wie gebaut)
			var tilt := head.basis.orthonormalized() * _parent_unrest[c]
			var gravity := (Vector3.DOWN - world_turn * (tilt * Vector3.DOWN)) * (9.81 * GameConfig.chibi_hair_gravity)
			var air_velocity := wind
			if wind != Vector3.ZERO:
				var t := _time + _phase[c] * 3.0
				air_velocity *= 0.6 + 0.3 * sin(t * 1.3) * sin(t * 0.47 + _phase[c]) + 0.15 * sin(t * 4.7 + 2.0 * _phase[c])
			_find_near(a, n, grown)
			_simulate(a, n, delta, steps, h, gravity, air_velocity, damp, inner, air, max_bend, cos_bend, max_swing, grown)
		_apply(sk, inv_world, a, n, head)
	_reset_pending = false


## Lage des ersten Glieds einer Kette im Skelett: am Kopf, bei Ketten in gebauter Größe ohne dessen Verkleinerung.
func _root(head: Transform3D, a: int) -> Transform3D:
	var root := head * _rest[a]
	if _full_size:
		root.basis = root.basis.orthonormalized()
	return root


## Ketten in gebauter Größe: Das erste Glied hebt die Verkleinerung des Kopfs wieder auf (das Skelett setzt die Größe jedes
## Bild zurück). Liefert den Faktor (sonst 1).
func _keep_size(sk: Skeleton3D, a: int, head: Transform3D) -> float:
	if not _full_size:
		return 1.0
	var grow := 1.0 / maxf(head.basis.get_scale().x, 0.01)
	sk.set_bone_pose_scale(_bone[a], Vector3.ONE * grow)
	return grow


## Kugeln und Kapseln, die eine Kette in diesem Bild erreichen kann (Hülle um ihre Punkte, mit Spielraum).
func _find_near(a: int, n: int, grown: float) -> void:
	_near.clear()
	var center := Vector3.ZERO
	for i in range(a, a + n):
		center += _x[i]
	center /= n
	var spread := 0.0
	for i in range(a, a + n):
		spread = maxf(spread, center.distance_to(_x[i]))
	spread += 0.06 + 0.03 * grown
	for c in _col_bone.size():
		if _segment_distance(center, _col_wa[c], _col_wb[c]) < spread + _col_wr[c]:
			_near.append(c)


func _simulate(a: int, n: int, delta: float, steps: int, h: float, gravity: Vector3, air_velocity: Vector3, damp: float,
		inner: float, air: float, max_bend: float, cos_bend: float, max_swing: float, grown: float) -> void:
	var cos_swing := cos(max_swing)
	var colliding := not _near.is_empty()
	for s in steps:
		var f := float(s + 1) / steps
		_p[a] = _goal_prev[a].lerp(_goal[a], f)
		# träge Punkte: Feder zur Frisur-Lage, Schwerkraft; Dämpfung gegenüber dem Kopf und gegenüber der Luft
		for i in range(a + 1, a + n):
			var goal := _goal_prev[i].lerp(_goal[i], f)
			var vi := _v[i] + (_spring[i] * (goal - _x[i]) + gravity) * h
			vi = vi.lerp((_goal[i] - _goal_prev[i]) / delta, damp)
			if air > 0.0:
				vi = vi.lerp(air_velocity, air)
			_p[i] = _x[i] + vi * h
		# vom Ansatz zur Spitze: biegen wie in der Frisur, nicht zu weit ausschwingen und knicken, Kugeln ausweichen, Länge
		# halten. frame = Drehung der Kette bis zum vorigen Glied gegenüber der Frisur, Glied für Glied auf dem kürzesten Weg
		# weitergereicht – genau so dreht _apply die Knochen (sonst zeigten sie stärkere Knicke, als hier begrenzt sind).
		var frame := Quaternion.IDENTITY
		for k in range(1, n):
			var i := a + k
			var before := _p[i]
			var prev := _p[i - 1]
			var style := _goal[i] - _goal[i - 1]
			var want := frame * style
			if k >= 2:
				_p[i] = _p[i].lerp(prev + want, _bend_k[i])
			var dir := (_p[i] - prev).normalized()
			var style_dir := style.normalized()
			if dir.dot(style_dir) < cos_swing:
				dir = _cone(dir, style_dir, max_swing)
			var want_dir := want.normalized()
			if dir.dot(want_dir) < cos_bend:
				dir = _cone(dir, want_dir, max_bend)
			_p[i] = prev + dir * _length[i]
			if colliding:
				for c in _near:
					_p[i] = _push_out(_p[i], c, _radius[i] * grown)
				_p[i] = prev + (_p[i] - prev).normalized() * _length[i]
			_corr[i] = _p[i] - before
			frame = (Quaternion(want_dir, (_p[i] - prev).normalized()) * frame).normalized()
		# neue Geschwindigkeiten (mit Ausgleich fürs Längehalten), dann Reibung zwischen Nachbarpunkten
		_v[a] = (_p[a] - _x[a]) / h
		_x[a] = _p[a]
		for k in range(1, n):
			var i := a + k
			var vi := (_p[i] - _x[i]) / h
			if k < n - 1:
				vi -= _corr[i + 1] * (FTL_DAMPING / h)
			_v[i] = vi
			_x[i] = _p[i]
		var left := _v[a]
		for k in range(1, n):
			var i := a + k
			var here := _v[i]
			var around := left if k == n - 1 else (left + _v[i + 1]) * 0.5
			_v[i] = here.lerp(around, inner)
			left = here


## Glieder so drehen, dass jedes zum nächsten Punkt zeigt (ohne Verdrehen um die eigene Achse). Liegen alle Punkte in ihrer
## Frisur-Lage, bleiben die Knochen in Ruhe (das Skelett setzt sie jedes Bild zurück).
func _apply(sk: Skeleton3D, inv_world: Transform3D, a: int, n: int, head: Transform3D) -> void:
	var grow := _keep_size(sk, a, head)
	var moved := false
	for i in range(a + 1, a + n):
		if _x[i].distance_squared_to(_goal[i]) > STILL * STILL:
			moved = true
			break
	if not moved:
		return
	var g := head
	for k in n - 1:
		var i := a + k
		var rest := _rest[i]
		var current := g * rest
		var from := current * _rest[i + 1].origin - current.origin
		var to := inv_world * _x[i + 1] - current.origin
		if from.length_squared() < 1e-12 or to.length_squared() < 1e-12:
			return
		var turn := Quaternion(from.normalized(), to.normalized())
		var local := (g.basis.get_rotation_quaternion().inverse() * turn * current.basis.get_rotation_quaternion()).normalized()
		sk.set_bone_pose_rotation(_bone[i], local)
		# (das erste Glied mit seiner Größe, siehe _keep_size)
		g = g * Transform3D(Basis(local).scaled(Vector3.ONE * (grow if k == 0 else 1.0)), rest.origin)


## Richtung höchstens um max_angle (Bogenmaß) von der gewünschten weg.
static func _cone(dir: Vector3, want: Vector3, max_angle: float) -> Vector3:
	var axis := want.cross(dir)
	if axis.length_squared() < 1e-12:
		axis = want.cross(Vector3.UP if absf(want.y) < 0.9 else Vector3.RIGHT)
	return want.rotated(axis.normalized(), max_angle)


## Punkt aus einer Kugel oder Kapsel schieben (Abstand: deren Halbmesser + der des Punkts).
func _push_out(point: Vector3, c: int, own: float) -> Vector3:
	var a := _col_wa[c]
	var ab := _col_wb[c] - a
	var nearest := a
	var span := ab.length_squared()
	if span > 0.0:
		nearest = a + ab * clampf((point - a).dot(ab) / span, 0.0, 1.0)
	var away := point - nearest
	var reach := _col_wr[c] + own
	var dist_sq := away.length_squared()
	if dist_sq >= reach * reach or dist_sq < 1e-10:
		return point
	return nearest + away * (reach / sqrt(dist_sq))


static func _segment_distance(point: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := b - a
	var span := ab.length_squared()
	var nearest := a if span <= 0.0 else a + ab * clampf((point - a).dot(ab) / span, 0.0, 1.0)
	return point.distance_to(nearest)


static func _vec(v: Array) -> Vector3:
	return Vector3(v[0], v[1], v[2])
