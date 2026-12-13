extends Node3D
## Prüfbilder der Haar-Physik (seit dem 11.12.2026, ChibiHairPhysics): eine Figur mit langen Haaren, Zöpfen oder
## Pferdeschwänzen steht, geht los, geht, bleibt stehen, dreht sich um, neigt und dreht den Kopf, bückt sich und steht im Wind.
## Bilder zu festen Zeitpunkten (Seite, hinten, vorn); mit --fixed-fps 60 immer gleich (die Physik rechnet je Bild).
## Gezeichnet wird nur für die Bilder (sonst läuft die Probe in Software-Grafik ewig).
## Start: xvfb-run -a -s "-screen 0 900x900x24" godot --path . --fixed-fps 60 --resolution 900x900 --audio-driver Dummy
##   res://scenes/tools/hair_probe.tscn -- [--hair=hair_long_wavy] [--figure=1] [--shape=0] [--views=side,back,front]
##   [--at=0.9,1.5] [--tag=name] [--static] (--static = ohne Haar-Physik, zum Vergleich)
## Ohne Bildschirm (godot --headless … -- --numbers): nur Zahlen je Abschnitt – stärkster Knick eines Glieds gegenüber der
## Frisur (Grad), weitester Ausschlag eines Punkts (cm) und stärkster Zickzack (cm, siehe ChibiHairPhysics.max_kink); "Ruhe" =
## 1,1 s nach dem Anhalten bzw. Umdrehen.
## Werte zum Ausprobieren: --cfg=chibi_hair_damping:8,chibi_hair_spring_hz:3/1.3 (GameConfig, nur für diesen Lauf).
## Zufall (Gesten der Figur, Böen) mit festem Startwert: --seed=1 (Vorgabe), so sind Läufe vergleichbar.
## Bilder: screenshots/hair/<frisur>_<zeit>_<blick>[_tag].png
const OUT := "res://screenshots/hair/"
## Ablauf (Sekunden): stehen, losgehen, gehen, anhalten, stehen, umdrehen, stehen, Kopf neigen und drehen, bücken, Wind
const PLAN := [[0.0, "stand"], [1.0, "start"], [1.6, "walk"], [3.0, "stop"], [3.3, "stand"], [4.5, "turn"], [5.0, "stand"],
	[6.5, "head"], [8.0, "stand"], [8.6, "bend"], [10.6, "stand"], [11.2, "wind"], [14.0, "end"]]
const SHOTS := [0.9, 1.4, 2.6, 3.35, 3.6, 4.0, 4.8, 5.4, 7.6, 9.6, 12.4, 13.4]
const WALK_SPEED := 1.1

var _args := {}
var _models: Array[ChibiPasserbyModel] = []
var _hairs: PackedStringArray = []
var _time := 0.0
var _shot_index := 0
var _distance := 0.0
var _speed := 0.0
var _yaw := 0.0
var _cam: Camera3D
var _numbers := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		_args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	seed(int(_args.get("seed", "1")))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	if _args.has("static"):
		GameConfig.chibi_hair_physics = false
	for pair in String(_args.get("cfg", "")).split(",", false):
		var kv := pair.split(":")
		var old: Variant = GameConfig.get(kv[0])
		if old is Vector2:
			GameConfig.set(kv[0], Vector2(kv[1].get_slice("/", 0).to_float(), kv[1].get_slice("/", 1).to_float()))
		else:
			GameConfig.set(kv[0], kv[1].to_float())
	Weather.wind = 0.0
	_hairs = PackedStringArray([String(_args.get("hair", "hair_long_wavy"))])
	if not _args.has("numbers"):
		RenderingServer.render_loop_enabled = false
	var light := DirectionalLight3D.new()
	add_child(light)
	light.rotation_degrees = Vector3(-50, 30, 0)
	light.shadow_enabled = true
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.78, 0.80, 0.78)
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.7
	env_node.environment = env
	add_child(env_node)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	ground.mesh = plane
	add_child(ground)
	_cam = Camera3D.new()
	_cam.fov = 34.0
	add_child(_cam)
	_cam.make_current()
	var rng := RandomNumberGenerator.new()
	for i in _hairs.size():
		var m := ChibiPasserbyModel.new()
		add_child(m)
		rng.seed = 7
		m.randomize_look(rng)
		m.undress()
		m.figure = int(_args.get("figure", "1")) as ChibiCharacter.Figure
		m.body_shape = float(_args.get("shape", "0"))
		m.wear(&"tshirt", Color(0.86, 0.80, 0.62))
		m.wear(&"trousers", Color(0.30, 0.34, 0.46))
		m.wear(StringName(_hairs[i]), Color(0.36, 0.23, 0.14))
		m.position = Vector3.ZERO
		_models.append(m)
		# die Lage nach allen Modifikatoren gibt es nur im Signal skeleton_updated
		m._skeleton.skeleton_updated.connect(_measure.bind(m, _hairs[i]))
		var physics := m._hair_physics
		if physics:
			print("Haar-Physik an: %d Ketten, %d Kugeln/Kapseln" % [physics.chain_count(), physics.collider_count()])
		else:
			print("Haar-Physik: keine (Frisur ohne Feder-Knochen?)")


func _process(delta: float) -> void:
	_time += delta
	var phase := _phase()
	# Gehen entlang +z (die Figuren schauen nach +z), Anfahren/Anhalten weich
	var target := WALK_SPEED if phase in ["start", "walk"] else 0.0
	var accel := 2.2 if phase == "start" else 5.0
	_speed = move_toward(_speed, target, accel * delta)
	_distance += _speed * delta
	if phase in ["turn", "stand"] and _time > 4.5:
		_yaw = lerp_angle(_yaw, PI, minf(1.0, delta * 7.0))   # wie Passanten (Passerby.TURN_RATE)
	Weather.wind = 1.0 if phase == "wind" else 0.0
	for i in _models.size():
		var m := _models[i]
		m.position = Vector3(0.0, 0.0, _distance)
		m.rotation.y = _yaw
		var state := &"walk" if _speed > 0.05 else &"idle"
		m.animate(state, _speed, delta)
		if m._head_modifier:
			var head_on := phase == "head"
			m._head_modifier.pitch = move_toward(m._head_modifier.pitch, 25.0 if head_on else 0.0, 60.0 * delta)
			m._head_modifier.yaw = move_toward(m._head_modifier.yaw, 35.0 if head_on else 0.0, 80.0 * delta)
		if phase == "bend" and not m.is_playing_clip():
			m.play_clip(&"pick_up")
	if _shot_index < _shot_times().size() and _time >= _shot_times()[_shot_index]:
		_shot_index += 1
		if not _args.has("numbers"):
			await _capture(_shot_times()[_shot_index - 1])
	if phase == "end":
		_report()
		get_tree().quit()


func _phase() -> String:
	var current := "stand"
	for step: Array in PLAN:
		if _time >= step[0]:
			current = step[1]
	return current


func _shot_times() -> Array:
	if _args.has("at"):
		return Array(String(_args.at).split(",")).map(func(t: String) -> float: return t.to_float())
	return SHOTS


## Stärkster Knick (Grad zwischen Ruhelage und jetziger Lage eines Glieds, gegenüber dem Elternglied) und weitester Ausschlag
## eines Punkts (cm), je Abschnitt des Ablaufs.
func _measure(m: ChibiPasserbyModel, _hair: String) -> void:
	var sk := m._skeleton
	if sk == null or m._hair_physics == null:
		return
	var bend := 0.0
	var worst := ""
	for b in sk.get_bone_count():
		var bone_name := sk.get_bone_name(b)
		if not bone_name.begins_with("Hair") or bone_name.ends_with("Tip"):
			continue
		var turned := sk.get_bone_pose_rotation(b)
		var rest := sk.get_bone_rest(b).basis.get_rotation_quaternion()
		var angle := rad_to_deg(rest.angle_to(turned))
		if angle > bend:
			bend = angle
			worst = bone_name
	var offset := m._hair_physics.max_offset() * 100.0
	var kink := m._hair_physics.max_kink() * 100.0
	var phase := _phase()
	if _args.has("trace") and int(round(_time * 60.0)) % 6 == 0:
		var head := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Head"))
		print("  t=%.2f %s knick %.0f° (%s) ausschlag %.1fcm zickzack %.1fcm  kopf %s %s" % [_time, phase, bend, worst, offset,
			kink, (head.basis.get_euler() * 57.3).snapped(Vector3.ONE), head.origin.snapped(Vector3.ONE * 0.001)])
	var n: Vector3 = _numbers.get(phase, Vector3.ZERO)
	_numbers[phase] = Vector3(maxf(n.x, bend), maxf(n.y, offset), maxf(n.z, kink))
	for check: Array in [["Ruhe nach Halt", 4.4], ["Ruhe nach Drehen", 6.1]]:
		if absf(_time - check[1]) < 0.009:
			_numbers[check[0]] = Vector3(bend, offset, kink)


func _report() -> void:
	var line := "Haar-Physik %s:" % _hairs[0]
	for phase in ["stand", "start", "walk", "stop", "turn", "head", "bend", "wind", "Ruhe nach Halt", "Ruhe nach Drehen"]:
		var n: Vector3 = _numbers.get(phase, Vector3.ZERO)
		line += "  %s %.0f°/%.1f/%.1f" % [phase, n.x, n.y, n.z]
	print(line)


func _capture(t: float) -> void:
	var views := String(_args.get("views", "side,back,front")).split(",")
	var center := Vector3(0.0, 0.95, _distance)
	var offsets := {"side": Vector3(3.0, 0.15, 0.0), "back": Vector3(0.6, 0.2, -2.9), "front": Vector3(0.9, 0.15, 2.8)}
	RenderingServer.render_loop_enabled = true
	for view in views:
		_cam.look_at_from_position(center + offsets.get(view, offsets.side), center, Vector3.UP)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var tag := String(_args.get("tag", ""))
		var file := "%s%s_%05.2f_%s%s.png" % [OUT, _hairs[0], t, view, "_" + tag if tag else ""]
		img.save_png(ProjectSettings.globalize_path(file))
	RenderingServer.render_loop_enabled = false
	print("Bild bei %.2f s" % t)
