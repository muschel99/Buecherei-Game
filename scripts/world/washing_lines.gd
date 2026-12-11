class_name WashingLines
extends Node3D
## Wäscheleinen über den Gassen (seit der Design-Runde „22 Verbesserungen“): Wie in alten Städten läuft eine Leine als Schlaufe
## über zwei Rollen quer über die Gasse – eine Rolle neben einem Fenster (von dort zieht man die Wäsche hinüber), die andere an
## der Wand gegenüber. Daran hängen Hemden, Kleider, Handtücher, Socken, Laken … mit Holzklammern; der Wind schaukelt die
## Leine und lässt die Wäsche flattern (Shader assets/shaders/laundry.gdshader, global weather_wind).
## Jede Leine ist ein Modell (aus Code gebaut, alle Teile geschlossene Körper). Lage: GameConfig.washing_lines – je Leine die
## beiden Wandpunkte (x, Höhe, z unter „Outside“); die Wandfläche sucht ein Strahl, die Halter sitzen genau auf der Wand.
## Liegt unter „Outside“ (main.gd).

## Kollision der Hauswände (world)
const WALL_MASK := 1
## Rolle: so weit vor der Wand (Mitte), Radius, Breite
const WHEEL_OUT := 0.14
const WHEEL_RADIUS := 0.045
const WHEEL_WIDTH := 0.022
const ROPE_RADIUS := 0.0045
## Stoffdicke
const CLOTH := 0.006
## Muster-Nummern (siehe Shader)
const PLAIN := 0
const STRIPES := 1
const DOTS := 2
const CHECKS := 3
const LONG_STRIPES := 4
const METAL := 5
const WOOD := 6
## Wäschefarben (Pastell und ein paar kräftige Töne, wie im Bilderbuch)
const COLORS := [Color(0.95, 0.93, 0.88), Color(0.62, 0.76, 0.9), Color(0.93, 0.66, 0.68), Color(0.98, 0.86, 0.55),
	Color(0.66, 0.82, 0.68), Color(0.8, 0.7, 0.9), Color(0.92, 0.6, 0.42), Color(0.52, 0.62, 0.78), Color(0.84, 0.36, 0.34)]
const IRON := Color(0.17, 0.16, 0.16)
const ROPE := Color(0.88, 0.85, 0.76)
const PEG := Color(0.82, 0.68, 0.48)

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_build.call_deferred()


func _build() -> void:
	await get_tree().physics_frame
	var material := ShaderMaterial.new()
	material.shader = load("res://assets/shaders/laundry.gdshader")
	var index := 0
	for spec: Dictionary in GameConfig.washing_lines:
		_rng.seed = 4711 + index * 31
		var line := _build_line(spec.a, spec.b)
		if line:
			line.material_override = material
			line.set_instance_shader_parameter("phase", index * 1.7)
			add_child(line)
		index += 1


## Eine Leine zwischen den Wandpunkten a und b (gleiche Höhe): Halter, Rollen, Schlaufe und Wäsche.
func _build_line(a: Vector3, b: Vector3) -> MeshInstance3D:
	var flat := Vector3(b.x - a.x, 0.0, b.z - a.z)
	if flat.length() < 0.8:
		return null
	var dir := flat.normalized()
	# Wandflächen genau finden (Strahl von der Mitte zu den Wänden)
	var mid := (a + b) / 2.0
	var wall_a := _wall_point(mid, a - dir * 0.6, a)
	var wall_b := _wall_point(mid, b + dir * 0.6, b)
	var length := Vector3(wall_b.x - wall_a.x, 0.0, wall_b.z - wall_a.z).length()
	var frame := Transform3D(Basis(dir, Vector3.UP, dir.cross(Vector3.UP)), wall_a)
	var span := length - 2.0 * WHEEL_OUT
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Halter mit Rolle an beiden Wänden (lokal: Leine entlang +x ab der Wand bei x = 0, oben +y)
	_bracket(st, 0.0, 1.0)
	_bracket(st, length, -1.0)
	# Schlaufe: oben trägt die Wäsche (hängt mehr durch), unten läuft die Leine zurück
	var x0 := WHEEL_OUT
	var x1 := length - WHEEL_OUT
	var sag_top := 0.05 + span * 0.035
	var top := _rope_curve(x0, x1, WHEEL_RADIUS + ROPE_RADIUS, sag_top)
	var bottom := _rope_curve(x0, x1, -WHEEL_RADIUS - ROPE_RADIUS, sag_top * 0.8)
	# an den Rollen läuft die Leine außen herum (auf der Wandseite) von oben nach unten
	for end: Array in [[x0, 1.0], [x1, -1.0]]:
		var wrap := PackedVector3Array()
		for i in 13:
			var angle := PI / 2.0 + PI * i / 12.0
			wrap.append(Vector3(end[0] + end[1] * cos(angle) * (WHEEL_RADIUS + ROPE_RADIUS), sin(angle) * (WHEEL_RADIUS + ROPE_RADIUS), 0.0))
		_tube(st, wrap, ROPE_RADIUS, ROPE, PLAIN, 0.0)
	_tube(st, top, ROPE_RADIUS, ROPE, PLAIN, 0.0)
	_tube(st, bottom, ROPE_RADIUS, ROPE, PLAIN, 0.0)
	# Wäsche von links nach rechts, mit kleinen Lücken, nicht zu nah an den Rollen
	var x := x0 + 0.14
	var guard := 0
	while x < x1 - 0.2 and guard < 20:
		guard += 1
		var piece := _pick_piece(x1 - 0.14 - x)
		if piece.is_empty():
			break
		var width: float = piece.width
		var center := x + width / 2.0
		var rope_y := _rope_height(center, x0, x1, WHEEL_RADIUS + ROPE_RADIUS, sag_top)
		_hang_piece(st, piece, center, rope_y, x0, x1, sag_top)
		x += width + _rng.randf_range(0.05, 0.12)
	st.index()
	var mesh := MeshInstance3D.new()
	mesh.name = "WashingLine"
	mesh.mesh = st.commit()
	mesh.transform = frame
	mesh.set_instance_shader_parameter("span", length)
	return mesh


## Wandfläche zwischen from und to (Strahl); ohne Treffer der gewünschte Punkt selbst.
func _wall_point(from: Vector3, to: Vector3, fallback: Vector3) -> Vector3:
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(to_global(from), to_global(to), WALL_MASK)
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return fallback
	return to_local(hit.position)


## Höhe der Leine bei x (durchhängend wie eine Kette, hier als sanfter Bogen)
func _rope_height(x: float, x0: float, x1: float, y: float, sag: float) -> float:
	var t := clampf((x - x0) / (x1 - x0), 0.0, 1.0)
	return y - sag * 4.0 * t * (1.0 - t)


func _rope_curve(x0: float, x1: float, y: float, sag: float) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for i in 25:
		var x := lerpf(x0, x1, i / 24.0)
		pts.append(Vector3(x, _rope_height(x, x0, x1, y, sag), 0.0))
	return pts


## Halter an der Wand: Wandplatte, Arm, Gabel und Rolle. side: +1 = Leine geht nach +x, -1 = nach -x.
func _bracket(st: SurfaceTool, wall_x: float, side: float) -> void:
	var c := Vector3(wall_x + side * WHEEL_OUT, 0.0, 0.0)
	# Wandplatte (liegt flach auf der Wand, 2 mm davor beginnt nichts anderes)
	_box(st, Vector3(wall_x + side * 0.008, 0.0, 0.0), Vector3(0.016, 0.16, 0.09), IRON, METAL, -1.0)
	# Arm von der Platte bis kurz vor die Rolle, dort ein Querjoch, das die beiden Wangen der Gabel trägt
	var arm_end := WHEEL_OUT - WHEEL_RADIUS - 0.012
	_box(st, Vector3(wall_x + side * (0.016 + arm_end) / 2.0, 0.0, 0.0), Vector3(arm_end - 0.016, 0.022, 0.022), IRON, METAL, -1.0)
	_box(st, Vector3(wall_x + side * arm_end, 0.0, 0.0), Vector3(0.012, 0.03, WHEEL_WIDTH + 0.02), IRON, METAL, -1.0)
	# Gabel: zwei Wangen neben der Rolle (nie an der Rolle), vom Joch bis über die Achse hinaus
	var cheek_from := arm_end - 0.003
	var cheek_to := WHEEL_OUT + 0.015
	for z: float in [-1.0, 1.0]:
		_box(st, Vector3(wall_x + side * (cheek_from + cheek_to) / 2.0, 0.0, z * (WHEEL_WIDTH / 2.0 + 0.005)),
			Vector3(cheek_to - cheek_from, WHEEL_RADIUS * 0.9, 0.006), IRON, METAL, -1.0)
	# Rolle (Achse quer zur Leine) und Achsbolzen
	_cylinder(st, c, Vector3(0, 0, 1), WHEEL_RADIUS, WHEEL_WIDTH, IRON.lightened(0.15), METAL, -1.0, 16)
	_cylinder(st, c, Vector3(0, 0, 1), 0.007, WHEEL_WIDTH + 0.024, IRON, METAL, -1.0, 8)


## Ein Wäschestück auswählen, das noch in die Lücke passt.
func _pick_piece(room: float) -> Dictionary:
	var options: Array[Dictionary] = []
	for kind: String in ["shirt", "towel", "socks", "dress", "pillow", "sheet", "onesie", "trousers"]:
		var w: float = {"shirt": 0.52, "towel": 0.38, "socks": 0.26, "dress": 0.46, "pillow": 0.48, "sheet": 0.8, "onesie": 0.3,
			"trousers": 0.42}[kind]
		if w <= room:
			options.append({"kind": kind, "width": w})
	if options.is_empty():
		return {}
	var piece: Dictionary = options[_rng.randi() % options.size()]
	piece.color = COLORS[_rng.randi() % COLORS.size()]
	piece.pattern = [PLAIN, PLAIN, STRIPES, DOTS, CHECKS, LONG_STRIPES][_rng.randi() % 6]
	return piece


## Ein Stück an die Leine hängen (Mitte center, Leine dort auf Höhe rope_y), mit Klammern.
func _hang_piece(st: SurfaceTool, piece: Dictionary, center: float, rope_y: float, x0: float, x1: float, sag: float) -> void:
	var w: float = piece.width
	var outline: PackedVector2Array
	var top := rope_y - ROPE_RADIUS * 0.5
	match piece.kind:
		"shirt":
			outline = PackedVector2Array([Vector2(-0.16, 0), Vector2(-0.06, 0), Vector2(0, -0.045), Vector2(0.06, 0), Vector2(0.16, 0),
				Vector2(0.26, -0.06), Vector2(0.21, -0.17), Vector2(0.15, -0.13), Vector2(0.15, -0.56), Vector2(-0.15, -0.56),
				Vector2(-0.15, -0.13), Vector2(-0.21, -0.17), Vector2(-0.26, -0.06)])
		"towel":
			outline = PackedVector2Array([Vector2(-0.19, 0), Vector2(0.19, 0), Vector2(0.18, -0.55), Vector2(-0.18, -0.56)])
		"pillow":
			outline = PackedVector2Array([Vector2(-0.24, 0), Vector2(0.24, 0), Vector2(0.23, -0.44), Vector2(-0.23, -0.45)])
		"sheet":
			outline = PackedVector2Array([Vector2(-0.4, 0), Vector2(0.4, 0), Vector2(0.39, -0.78), Vector2(0.0, -0.8), Vector2(-0.39, -0.77)])
		"dress":
			outline = PackedVector2Array([Vector2(-0.1, 0), Vector2(-0.06, 0), Vector2(-0.05, -0.06), Vector2(0.05, -0.06),
				Vector2(0.06, 0), Vector2(0.1, 0), Vector2(0.12, -0.16), Vector2(0.1, -0.26), Vector2(0.23, -0.7), Vector2(0.0, -0.73),
				Vector2(-0.23, -0.7), Vector2(-0.1, -0.26), Vector2(-0.12, -0.16)])
		"onesie":
			outline = PackedVector2Array([Vector2(-0.07, 0), Vector2(0.07, 0), Vector2(0.15, -0.04), Vector2(0.13, -0.11),
				Vector2(0.09, -0.09), Vector2(0.09, -0.26), Vector2(0.03, -0.32), Vector2(-0.03, -0.32), Vector2(-0.09, -0.26),
				Vector2(-0.09, -0.09), Vector2(-0.13, -0.11), Vector2(-0.15, -0.04)])
		"trousers":
			# kopfüber an den Beinenden aufgehängt
			outline = PackedVector2Array([Vector2(-0.2, 0), Vector2(-0.04, 0), Vector2(-0.02, -0.38), Vector2(0.02, -0.38),
				Vector2(0.04, 0), Vector2(0.2, 0), Vector2(0.17, -0.55), Vector2(-0.17, -0.55)])
		"socks":
			# zwei Socken nebeneinander
			for k: float in [-1.0, 1.0]:
				var sx := center + k * 0.065
				var sock := PackedVector2Array([Vector2(-0.035, 0), Vector2(0.035, 0), Vector2(0.035, -0.17), Vector2(0.09, -0.2),
					Vector2(0.09, -0.25), Vector2(0.0, -0.25), Vector2(-0.035, -0.21)])
				var sy := _rope_height(sx, x0, x1, WHEEL_RADIUS + ROPE_RADIUS, sag) - ROPE_RADIUS * 0.5
				_cloth(st, sock, Vector3(sx, sy, 0.0), piece.color, piece.pattern)
				_peg(st, Vector3(sx, sy + ROPE_RADIUS * 0.5, 0.0))
			return
	_cloth(st, outline, Vector3(center, top, 0.0), piece.color, piece.pattern)
	# Klammern an den oberen Ecken (bei breiten Stücken auch in der Mitte)
	var pegs := [-w * 0.42, w * 0.42] if w < 0.7 else [-w * 0.45, 0.0, w * 0.45]
	for dx: float in pegs:
		var px := center + dx
		_peg(st, Vector3(px, _rope_height(px, x0, x1, WHEEL_RADIUS + ROPE_RADIUS, sag), 0.0))


## Stoffstück: Umriss (oben y = 0, nach unten negativ) als dünner geschlossener Körper, oben an der Leine bei origin.
func _cloth(st: SurfaceTool, outline: PackedVector2Array, origin: Vector3, color: Color, pattern: int) -> void:
	var indices := Geometry2D.triangulate_polygon(outline)
	if indices.is_empty():
		return
	var half := CLOTH / 2.0
	var tint := color.lerp(color.darkened(0.08), _rng.randf())
	for side: float in [1.0, -1.0]:
		var n := Vector3(0, 0, side)
		for i in range(0, indices.size(), 3):
			var p := [outline[indices[i]], outline[indices[i + 1]], outline[indices[i + 2]]]
			var v: Array[Vector3] = []
			for q: Vector2 in p:
				v.append(origin + Vector3(q.x, q.y, side * half))
			_tri(st, v[0], v[1], v[2], n, tint, pattern, 0.0, origin.y)
	# Kanten rundherum
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		var edge := (b - a).normalized()
		var out2 := Vector2(edge.y, -edge.x)
		# nach außen zeigen lassen (Umriss kann in beide Richtungen laufen)
		var center2 := Vector2.ZERO
		for q in outline:
			center2 += q
		center2 /= outline.size()
		if out2.dot((a + b) / 2.0 - center2) < 0.0:
			out2 = -out2
		var n := Vector3(out2.x, out2.y, 0.0)
		var a0 := origin + Vector3(a.x, a.y, -half)
		var a1 := origin + Vector3(a.x, a.y, half)
		var b0 := origin + Vector3(b.x, b.y, -half)
		var b1 := origin + Vector3(b.x, b.y, half)
		_tri(st, a0, b0, b1, n, tint.darkened(0.1), pattern, 0.0, origin.y)
		_tri(st, a0, b1, a1, n, tint.darkened(0.1), pattern, 0.0, origin.y)


## Holzklammer über der Leine (zwei Schenkel, oben zusammen) – Mitte der Leine bei p.
func _peg(st: SurfaceTool, p: Vector3) -> void:
	for z: float in [-1.0, 1.0]:
		_box(st, p + Vector3(0.0, -0.012, z * (CLOTH / 2.0 + 0.005)), Vector3(0.013, 0.07, 0.008), PEG, WOOD, 0.0)
	_box(st, p + Vector3(0.0, 0.026, 0.0), Vector3(0.013, 0.014, CLOTH + 0.018), PEG.darkened(0.1), WOOD, 0.0)


## Dreieck mit Blickrichtung n (dreht die Reihenfolge, falls nötig). hang: 0 = an der Leine, -1 = fest an der Wand;
## top_y (Stoff): wie tief jede Ecke unter dieser Höhe hängt, wird selbst gerechnet.
func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, color: Color, pattern: int, hang: float,
		top_y: float = INF) -> void:
	if (b - a).cross(c - a).dot(n) > 0.0:
		var swap := b
		b = c
		c = swap
	for v in [a, b, c]:
		st.set_color(color)
		st.set_normal(n)
		st.set_uv(Vector2(v.x, v.y))
		st.set_uv2(Vector2(pattern, hang if is_inf(top_y) else maxf(top_y - v.y, 0.0)))
		st.add_vertex(v)


func _box(st: SurfaceTool, center: Vector3, size: Vector3, color: Color, pattern: int, hang: float) -> void:
	var h := size / 2.0
	for axis in 3:
		for s: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = s
			var u := Vector3.ZERO
			var v := Vector3.ZERO
			u[(axis + 1) % 3] = h[(axis + 1) % 3]
			v[(axis + 2) % 3] = h[(axis + 2) % 3]
			var f := center + n * h[axis]
			_tri(st, f - u - v, f + u - v, f + u + v, n, color, pattern, hang)
			_tri(st, f - u - v, f + u + v, f - u + v, n, color, pattern, hang)


## Walze (z. B. die Rolle) um die Achse axis, mit Deckeln.
func _cylinder(st: SurfaceTool, center: Vector3, axis: Vector3, radius: float, length: float, color: Color, pattern: int,
		hang: float, sides: int) -> void:
	var u := axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := axis.cross(u).normalized()
	var a0 := center - axis * length / 2.0
	var a1 := center + axis * length / 2.0
	for i in sides:
		var t0 := TAU * i / sides
		var t1 := TAU * (i + 1) / sides
		var d0 := u * cos(t0) + v * sin(t0)
		var d1 := u * cos(t1) + v * sin(t1)
		var dm := (d0 + d1).normalized()
		_tri(st, a0 + d0 * radius, a0 + d1 * radius, a1 + d1 * radius, dm, color, pattern, hang)
		_tri(st, a0 + d0 * radius, a1 + d1 * radius, a1 + d0 * radius, dm, color, pattern, hang)
		_tri(st, a0, a0 + d0 * radius, a0 + d1 * radius, -axis, color, pattern, hang)
		_tri(st, a1, a1 + d0 * radius, a1 + d1 * radius, axis, color, pattern, hang)


## Seil entlang der Punkte (rund, mit Deckeln an den Enden – endet in der Rille der Rolle).
func _tube(st: SurfaceTool, points: PackedVector3Array, radius: float, color: Color, pattern: int, hang: float) -> void:
	var sides := 6
	var rings: Array = []
	for i in points.size():
		var tangent := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		var u := tangent.cross(Vector3.BACK).normalized()
		if u.length() < 0.5:
			u = Vector3.UP
		var v := tangent.cross(u).normalized()
		var ring: Array[Vector3] = []
		for k in sides:
			var a := TAU * k / sides
			ring.append(u * cos(a) + v * sin(a))
		rings.append(ring)
	for i in points.size() - 1:
		for k in sides:
			var k1 := (k + 1) % sides
			var r0: Array[Vector3] = rings[i]
			var r1: Array[Vector3] = rings[i + 1]
			var n := (r0[k] + r0[k1] + r1[k] + r1[k1]).normalized()
			_tri(st, points[i] + r0[k] * radius, points[i] + r0[k1] * radius, points[i + 1] + r1[k1] * radius, n, color, pattern, hang)
			_tri(st, points[i] + r0[k] * radius, points[i + 1] + r1[k1] * radius, points[i + 1] + r1[k] * radius, n, color, pattern, hang)
	for end in [0, points.size() - 1]:
		var ring: Array[Vector3] = rings[end]
		var axis := (points[mini(end + 1, points.size() - 1)] - points[maxi(end - 1, 0)]).normalized() * (-1.0 if end == 0 else 1.0)
		for k in sides:
			_tri(st, points[end], points[end] + ring[k] * radius, points[end] + ring[(k + 1) % sides] * radius, axis, color, pattern, hang)
