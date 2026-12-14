class_name WashingLines
extends Node3D
## Wäscheleinen über den Gassen (seit der Design-Runde „22 Verbesserungen“): Wie in alten Städten läuft eine Leine als Schlaufe
## über zwei Rollen quer über die Gasse – eine Rolle neben einem Fenster (von dort zieht man die Wäsche hinüber), die andere an
## der Wand gegenüber. An der unteren Leine hängen Hemden, Kleider, Handtücher, Socken, Laken … mit Holzklammern (die obere läuft
## frei darüber zurück); der Wind schaukelt die Leine und lässt die Wäsche flattern (Shader assets/shaders/laundry.gdshader, global
## weather_wind).
## Die Wäsche selbst sind Modelle mit echten Falten (seit der Testrunde „Story“, tools/blender/build_storybook_laundry.py →
## assets/models/props/laundry.glb): je Stück ein Netz „Laundry_<name>“ und seine Klammern als Knoten „Peg_<name>_<n>“. Farbe und
## Muster würfelt jede Leine (PIECES). Leine, Rollen, Halter und Klammern sind aus Code gebaut (alle Teile geschlossene Körper).
## Lage: GameConfig.washing_lines – je Leine die beiden Wandpunkte a und b (x, Höhe, z unter „Outside“); die Wandfläche sucht ein
## Strahl, die Halter sitzen genau auf der Wand. Die Kleider zeigen nach rechts, wenn man von a nach b schaut (also zur Straße). Liegt unter „Outside“ (main.gd).

const MODELS := "res://assets/models/props/laundry.glb"
## Kollision der Hauswände (world)
const WALL_MASK := 1
## Rolle: so weit vor der Wand (Mitte), Radius, Breite
const WHEEL_OUT := 0.14
const WHEEL_RADIUS := 0.045
const WHEEL_WIDTH := 0.022
const ROPE_RADIUS := 0.0045
## Höhe der unteren (tragenden) Leine an den Rollen
const ROPE_LOW := -WHEEL_RADIUS - ROPE_RADIUS
## Muster-Nummern (siehe Shader)
const PLAIN := 0
const RINGS := 1
const DOTS := 2
const CHECKS := 3
const STRIPES := 4
const FLOWERS := 5
const KNIT := 6
const BORDER := 7
const TERRY := 8
## Arten der Teile aus Code (siehe Shader)
const ART_ROPE := 0
const ART_WOOD := 1
const ART_METAL := 2
## Wäschefarben (Pastell und ein paar kräftige Töne, wie im Bilderbuch) und Stoffe für Hosen
const COLORS := [Color(0.50, 0.66, 0.84), Color(0.88, 0.52, 0.55), Color(0.93, 0.74, 0.36), Color(0.52, 0.71, 0.55),
	Color(0.68, 0.57, 0.80), Color(0.88, 0.52, 0.34), Color(0.40, 0.50, 0.68), Color(0.78, 0.32, 0.31), Color(0.42, 0.63, 0.62)]
const DENIM := [Color(0.33, 0.42, 0.58), Color(0.52, 0.40, 0.29), Color(0.42, 0.46, 0.34), Color(0.60, 0.53, 0.42)]
const CREAM := Color(0.94, 0.91, 0.83)
const IRON := Color(0.17, 0.16, 0.16)
const ROPE := Color(0.88, 0.85, 0.76)
const PEG := Color(0.82, 0.68, 0.48)
## Je Stück: mögliche Muster; colors = andere Farben als COLORS; over = liegt über der Leine (die Klammern greifen weiter);
## accent = zweite Farbe: "cream", "light" (aufgehellte Hauptfarbe), "other" (eine zweite aus COLORS)
const PIECES := {
	"shirt": {"patterns": [PLAIN, STRIPES, CHECKS], "accent": "cream"},
	"tee": {"patterns": [RINGS, RINGS, PLAIN], "accent": "cream"},
	"sweater": {"patterns": [KNIT], "accent": "other"},
	"dress": {"patterns": [FLOWERS, DOTS, FLOWERS, PLAIN], "accent": "cream"},
	"trousers": {"patterns": [PLAIN], "colors": DENIM, "accent": "light"},
	"apron": {"patterns": [CHECKS, DOTS, FLOWERS], "accent": "cream"},
	"onesie": {"patterns": [PLAIN, DOTS, RINGS], "accent": "cream"},
	"socks": {"patterns": [RINGS, PLAIN, DOTS], "accent": "other"},
	"towel": {"patterns": [TERRY], "accent": "cream", "over": true},
	"tea_towel": {"patterns": [BORDER, CHECKS], "accent": "cream"},
	"sheet": {"patterns": [FLOWERS, STRIPES, BORDER], "accent": "cream", "over": true},
	"pillowcase": {"patterns": [PLAIN, FLOWERS, DOTS], "accent": "cream"},
}

var _rng := RandomNumberGenerator.new()
var _material: ShaderMaterial
var _models := {}   # Stück → {"mesh", "pegs" (x-Lagen), "from", "to" (entlang der Leine), "low" (unterster Punkt)}
var _used := {}     # schon aufgehängte Stücke (erst alle Arten einmal, dann wieder von vorn)
var _deck := []     # gemischte Farben, siehe _next_color()


func _ready() -> void:
	_build.call_deferred()


func _build() -> void:
	await get_tree().physics_frame
	_material = ShaderMaterial.new()
	_material.shader = load("res://assets/shaders/laundry.gdshader")
	_read_models()
	var index := 0
	for spec: Dictionary in GameConfig.washing_lines:
		_rng.seed = 4711 + index * 31
		_build_line(spec.a, spec.b, index * 1.7)
		index += 1


func _read_models() -> void:
	var scene := load(MODELS) as PackedScene
	if scene == null:
		return
	var root := scene.instantiate()
	for mi: MeshInstance3D in root.find_children("Laundry_*", "MeshInstance3D", true, false):
		var kind := String(mi.name).trim_prefix("Laundry_")
		var box := mi.mesh.get_aabb()
		var pegs: Array[float] = []
		for node: Node3D in root.find_children("Peg_%s_?" % kind, "Node3D", true, false):
			pegs.append(node.position.x)
		pegs.sort()
		_models[kind] = {"mesh": mi.mesh, "pegs": pegs, "from": box.position.x, "to": box.end.x, "low": box.position.y}
	root.free()


## Eine Leine zwischen den Wandpunkten a und b (gleiche Höhe): Halter, Rollen, Schlaufe und Wäsche.
func _build_line(a: Vector3, b: Vector3, phase: float) -> void:
	var flat := Vector3(b.x - a.x, 0.0, b.z - a.z)
	if flat.length() < 0.8:
		return
	var dir := flat.normalized()
	# Wandflächen genau finden (Strahl von der Mitte zu den Wänden)
	var mid := (a + b) / 2.0
	var wall_a := _wall_point(mid, a - dir * 0.6, a)
	var wall_b := _wall_point(mid, b + dir * 0.6, b)
	var length := Vector3(wall_b.x - wall_a.x, 0.0, wall_b.z - wall_a.z).length()
	var span := length - 2.0 * WHEEL_OUT
	var line := MeshInstance3D.new()
	line.name = "WashingLine"
	line.transform = Transform3D(Basis(dir, Vector3.UP, dir.cross(Vector3.UP)), wall_a)
	add_child(line)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Halter mit Rolle an beiden Wänden (lokal: Leine entlang +x ab der Wand bei x = 0, oben +y)
	_bracket(st, 0.0, 1.0)
	_bracket(st, length, -1.0)
	# Schlaufe: die untere Leine trägt die Wäsche (hängt mehr durch), die obere läuft zurück
	var x0 := WHEEL_OUT
	var x1 := length - WHEEL_OUT
	var sag := 0.05 + span * 0.035
	var top := _rope_curve(x0, x1, WHEEL_RADIUS + ROPE_RADIUS, sag * 0.55)
	var bottom := _rope_curve(x0, x1, ROPE_LOW, sag)
	# an den Rollen läuft die Leine außen herum (auf der Wandseite) von oben nach unten
	for end: Array in [[x0, 1.0], [x1, -1.0]]:
		var wrap := PackedVector3Array()
		for i in 13:
			var angle := PI / 2.0 + PI * i / 12.0
			wrap.append(Vector3(end[0] + end[1] * cos(angle) * (WHEEL_RADIUS + ROPE_RADIUS), sin(angle) * (WHEEL_RADIUS + ROPE_RADIUS), 0.0))
		_tube(st, wrap, ROPE_RADIUS, ROPE)
	_tube(st, top, ROPE_RADIUS, ROPE)
	_tube(st, bottom, ROPE_RADIUS, ROPE)
	# Wäsche von links nach rechts, mit kleinen Lücken, nicht zu nah an den Rollen; erst auswählen, dann in der Mitte verteilen
	var room := x1 - x0 - 0.22
	var chosen: Array[String] = []
	var used := 0.0
	while chosen.size() < 12:
		var kind := _pick_piece(room - used)
		if kind.is_empty():
			break
		chosen.append(kind)
		used += float(_models[kind].to) - float(_models[kind].from) + 0.05
	chosen = _short_ends(chosen)
	var gap := clampf((room - used) / maxf(chosen.size(), 1.0), 0.0, 0.10)
	var x := (x0 + x1 - used - gap * (chosen.size() - 1)) / 2.0 + 0.025
	for kind in chosen:
		var model: Dictionary = _models[kind]
		_hang_piece(st, line, kind, x - float(model.from), x0, x1, sag, length, phase)
		x += float(model.to) - float(model.from) + 0.05 + gap
	st.index()
	line.mesh = st.commit()
	line.material_override = _material
	line.set_instance_shader_parameter("span", length)
	line.set_instance_shader_parameter("phase", phase)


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
	_box(st, Vector3(wall_x + side * 0.008, 0.0, 0.0), Vector3(0.016, 0.16, 0.09), IRON, ART_METAL, false)
	# Arm von der Platte bis kurz vor die Rolle, dort ein Querjoch, das die beiden Wangen der Gabel trägt
	var arm_end := WHEEL_OUT - WHEEL_RADIUS - 0.012
	_box(st, Vector3(wall_x + side * (0.016 + arm_end) / 2.0, 0.0, 0.0), Vector3(arm_end - 0.016, 0.022, 0.022), IRON, ART_METAL, false)
	_box(st, Vector3(wall_x + side * arm_end, 0.0, 0.0), Vector3(0.012, 0.03, WHEEL_WIDTH + 0.02), IRON, ART_METAL, false)
	# Gabel: zwei Wangen neben der Rolle (nie an der Rolle), vom Joch bis über die Achse hinaus
	var cheek_from := arm_end - 0.003
	var cheek_to := WHEEL_OUT + 0.015
	for z: float in [-1.0, 1.0]:
		_box(st, Vector3(wall_x + side * (cheek_from + cheek_to) / 2.0, 0.0, z * (WHEEL_WIDTH / 2.0 + 0.005)),
			Vector3(cheek_to - cheek_from, WHEEL_RADIUS * 0.9, 0.006), IRON, ART_METAL, false)
	# Rolle (Achse quer zur Leine) und Achsbolzen
	_cylinder(st, c, Vector3(0, 0, 1), WHEEL_RADIUS, WHEEL_WIDTH, IRON.lightened(0.15), ART_METAL, false, 16)
	_cylinder(st, c, Vector3(0, 0, 1), 0.007, WHEEL_WIDTH + 0.024, IRON, ART_METAL, false, 8)


## Ein Wäschestück auswählen, das noch in die Lücke passt ("" = keins). Jede Art kommt erst wieder, wenn alle anderen hingen.
func _pick_piece(room: float) -> String:
	var fresh: Array[String] = []
	var again: Array[String] = []
	for kind: String in PIECES:
		if not _models.has(kind) or float(_models[kind].to) - float(_models[kind].from) > room:
			continue
		(again if _used.has(kind) else fresh).append(kind)
	var pool := fresh if not fresh.is_empty() else again
	if pool.is_empty():
		return ""
	var kind := pool[_rng.randi() % pool.size()]
	_used[kind] = true
	if _used.size() >= PIECES.size():
		_used.clear()
	return kind


## Kurze Stücke an die Enden (neben den Wänden ragen Gesimse und Blumenkästen vor), lange in die Mitte.
func _short_ends(chosen: Array[String]) -> Array[String]:
	var by_length := chosen.duplicate()
	by_length.sort_custom(func(p: String, q: String) -> bool: return float(_models[p].low) < float(_models[q].low))
	var left: Array[String] = []
	var right: Array[String] = []
	# von lang nach kurz abwechselnd links und rechts außen anlegen
	var to_left := _rng.randf() < 0.5
	for kind: String in by_length:
		if to_left:
			left.push_front(kind)
		else:
			right.push_back(kind)
		to_left = not to_left
	return left + right


## Nächste Farbe vom Stapel (erst alle einmal, dann neu gemischt – so hängen selten zwei gleiche nebeneinander)
func _next_color() -> Color:
	if _deck.is_empty():
		_deck = COLORS.duplicate()
		for i in range(_deck.size() - 1, 0, -1):
			var j := _rng.randi() % (i + 1)
			var swap: Color = _deck[i]
			_deck[i] = _deck[j]
			_deck[j] = swap
	return _deck.pop_back()


## Ein Stück an die Leine hängen (seine Mitte bei x auf der Leine), mit Klammern.
func _hang_piece(st: SurfaceTool, line: MeshInstance3D, kind: String, x: float, x0: float, x1: float, sag: float, length: float,
		phase: float) -> void:
	var model: Dictionary = _models[kind]
	var style: Dictionary = PIECES[kind]
	var over: bool = style.get("over", false)
	var pegs: Array[float] = model.pegs
	# Höhe und Neigung der Leine zwischen der ersten und letzten Klammer: der Stoff folgt ihr oben, hängt aber senkrecht
	var left := _rope_height(x + pegs[0], x0, x1, ROPE_LOW, sag)
	var right := _rope_height(x + pegs[-1], x0, x1, ROPE_LOW, sag)
	var slope := (right - left) / maxf(pegs[-1] - pegs[0], 0.05)
	var mi := MeshInstance3D.new()
	mi.name = kind.to_pascal_case()
	mi.mesh = model.mesh
	mi.material_override = _material
	mi.transform = Transform3D(Basis(Vector3(1.0, slope, 0.0), Vector3.UP, Vector3.BACK),
		Vector3(x, (left + right) / 2.0 - slope * (pegs[0] + pegs[-1]) / 2.0 - (0.0 if over else 0.003), 0.0))
	line.add_child(mi)
	var own: Array = style.get("colors", [])
	var color: Color = _next_color() if own.is_empty() else own[_rng.randi() % own.size()]
	var accent := CREAM
	match String(style.accent):
		"light":
			accent = color.lerp(Color(0.9, 0.87, 0.8), 0.35)
		"other":
			accent = COLORS[_rng.randi() % COLORS.size()].lerp(CREAM, 0.35)
	var patterns: Array = style.patterns
	mi.set_instance_shader_parameter("cloth", 1.0)
	mi.set_instance_shader_parameter("color", color)
	mi.set_instance_shader_parameter("accent", accent)
	mi.set_instance_shader_parameter("pattern", float(patterns[_rng.randi() % patterns.size()]))
	mi.set_instance_shader_parameter("span", length)
	mi.set_instance_shader_parameter("phase", phase)
	mi.set_instance_shader_parameter("offset_x", x)
	for dx in pegs:
		_peg(st, Vector3(x + dx, _rope_height(x + dx, x0, x1, ROPE_LOW, sag), 0.0), 0.0100 if over else 0.0062)


## Holzklammer über der Leine (zwei Schenkel, oben zusammen, darum eine Drahtfeder) – Mitte der Leine bei p, gap = halber Abstand
## der Schenkel.
func _peg(st: SurfaceTool, p: Vector3, gap: float) -> void:
	for z: float in [-1.0, 1.0]:
		_box(st, p + Vector3(0.0, -0.010, z * (gap + 0.004)), Vector3(0.012, 0.062, 0.008), PEG, ART_WOOD, true)
		_box(st, p + Vector3(0.0, 0.0195, z * (gap * 0.5 + 0.0035)), Vector3(0.0118, 0.012, gap + 0.009), PEG.darkened(0.08), ART_WOOD, true)
	_box(st, p + Vector3(0.0, 0.012, 0.0), Vector3(0.0155, 0.004, gap * 2.0 + 0.019), Color(0.62, 0.62, 0.6), ART_METAL, true)


## Dreieck mit Blickrichtung n (dreht die Reihenfolge, falls nötig). art: ART_…, loose = schwingt mit der Leine (sonst fest an der Wand)
func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, color: Color, art: int, loose: bool) -> void:
	if (b - a).cross(c - a).dot(n) > 0.0:
		var swap := b
		b = c
		c = swap
	for v in [a, b, c]:
		st.set_color(color)
		st.set_normal(n)
		st.set_uv(Vector2(v.x, v.y))
		st.set_uv2(Vector2(art, 1.0 if loose else 0.0))
		st.add_vertex(v)


func _box(st: SurfaceTool, center: Vector3, size: Vector3, color: Color, art: int, loose: bool) -> void:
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
			_tri(st, f - u - v, f + u - v, f + u + v, n, color, art, loose)
			_tri(st, f - u - v, f + u + v, f - u + v, n, color, art, loose)


## Walze (z. B. die Rolle) um die Achse axis, mit Deckeln.
func _cylinder(st: SurfaceTool, center: Vector3, axis: Vector3, radius: float, length: float, color: Color, art: int,
		loose: bool, sides: int) -> void:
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
		_tri(st, a0 + d0 * radius, a0 + d1 * radius, a1 + d1 * radius, dm, color, art, loose)
		_tri(st, a0 + d0 * radius, a1 + d1 * radius, a1 + d0 * radius, dm, color, art, loose)
		_tri(st, a0, a0 + d0 * radius, a0 + d1 * radius, -axis, color, art, loose)
		_tri(st, a1, a1 + d0 * radius, a1 + d1 * radius, axis, color, art, loose)


## Seil entlang der Punkte (rund, mit Deckeln an den Enden – endet in der Rille der Rolle).
func _tube(st: SurfaceTool, points: PackedVector3Array, radius: float, color: Color) -> void:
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
			_tri(st, points[i] + r0[k] * radius, points[i] + r0[k1] * radius, points[i + 1] + r1[k1] * radius, n, color, ART_ROPE, true)
			_tri(st, points[i] + r0[k] * radius, points[i + 1] + r1[k1] * radius, points[i + 1] + r1[k] * radius, n, color, ART_ROPE, true)
	for end in [0, points.size() - 1]:
		var ring: Array[Vector3] = rings[end]
		var axis := (points[mini(end + 1, points.size() - 1)] - points[maxi(end - 1, 0)]).normalized() * (-1.0 if end == 0 else 1.0)
		for k in sides:
			_tri(st, points[end], points[end] + ring[k] * radius, points[end] + ring[(k + 1) % sides] * radius, axis, color, ART_ROPE, true)
