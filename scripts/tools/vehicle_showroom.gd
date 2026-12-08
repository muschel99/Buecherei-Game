extends Node3D
## Fahrzeug-Ausstellung (Prüfwerkzeug seit „Modelle schöner“): alle Autos aus GameConfig.car_scenes und der Lieferwagen
## nebeneinander auf einer Fläche, mit Sonne und Himmel wie im Spiel. Bilder (xvfb):
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --resolution 1600x900 --audio-driver Dummy
##     res://scenes/tools/vehicle_showroom.tscn -- [front|side|back|close]   → screenshots/vehicles/<blick>.png
## Ohne Bilder: Passt die Person am Steuer mit jeder Frisur hinein (Haar überall mindestens FIT_AIR m von Dach und Türen)?
##   godot --headless --path . res://scenes/tools/vehicle_showroom.tscn -- fit

const OUT := "res://screenshots/vehicles/"
const GAP := 3.0
## fit: so viel Luft (m) soll zwischen Haar und Karosserie sein
const FIT_AIR := 0.04

var _cars: Array[Node3D] = []


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.32, 0.52, 0.84)
	sky_mat.sky_horizon_color = Color(0.9, 0.86, 0.8)
	sky.sky_material = sky_mat
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.8
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.ssao_enabled = true
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.light_color = GameConfig.light_sun_color
	sun.light_energy = 1.5
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-42, 36, 0)
	add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40, 40)
	ground.mesh = plane
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.62, 0.58, 0.54)
	ground.material_override = gmat
	add_child(ground)
	var scenes: Array[String] = []
	scenes.append_array(GameConfig.car_scenes)
	scenes.append(GameConfig.delivery_van_scene)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var x := -float(scenes.size() - 1) * GAP / 2.0
	for path in scenes:
		var car := (load(path) as PackedScene).instantiate() as Node3D
		add_child(car)
		car.position = Vector3(x, 0, 0)
		if car.has_method("set_active"):
			car.call("set_active", true)  # im Spiel blendet StreetLife die Wagen erst beim Losfahren ein
		if car.has_method("randomize_look"):
			car.call("randomize_look", rng, GameConfig.delivery_van_color if path == GameConfig.delivery_van_scene else Color(0.5, 0.62, 0.8))
		_cars.append(car)
		x += GAP
	var cam := Camera3D.new()
	cam.name = "Cam"
	cam.fov = 40.0
	add_child(cam)
	cam.make_current()
	_shoot.call_deferred()


func _shoot() -> void:
	var args := OS.get_cmdline_user_args()
	if "fit" in args:
		await _check_fit()
		get_tree().quit()
		return
	var views := {"front": [Vector3(4, 3, 12), Vector3(0, 0.8, 0)], "side": [Vector3(0, 1.6, 13), Vector3(0, 0.8, 0)],
		"back": [Vector3(-5, 3, -11), Vector3(0, 0.8, 0)]}
	for name_: String in (args if not args.is_empty() else ["front", "side", "back"]):
		if name_ == "close":
			for i in _cars.size():
				var c := _cars[i].position
				await _shot(c + Vector3(3.2, 1.6, 4.2), c + Vector3(0, 0.75, 0), "close_%d" % i)
				await _shot(c + Vector3(-3.6, 1.2, -3.4), c + Vector3(0, 0.75, 0), "close_%d_back" % i)
			continue
		if views.has(name_):
			await _shot(views[name_][0], views[name_][1], name_)
	get_tree().quit()


func _shot(eye: Vector3, target: Vector3, name_: String) -> void:
	var cam := get_node("Cam") as Camera3D
	cam.look_at_from_position(eye, target, Vector3.UP)
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + name_ + ".png"))
	print("Bild: ", name_)


## Jede Frisur an jeder passenden Figur in jedem Wagen: vom Kopf aus ein Strahl durch jede Ecke des Haars nach außen – wie weit
## ist es bis zur Karosserie? Geradeaus und mit gedrehtem Kopf (so weit, wie die Figuren schauen). Gemeldet werden die kleinste
## Luft (negativ = das Haar steckt darin), bei welcher Figur, Kopfdrehung und an welchem Material.
func _check_fit() -> void:
	for car in _cars:
		var model := car.find_child("Model", true, false) as VehicleModel
		if model == null or model.driver() == null:
			continue
		var surfaces: Array[String] = []
		var walls := _body_triangles(model, surfaces)
		var who := model.driver()
		for data in Wardrobe.items(ClothingData.Slot.HAIR):
			var worst := INF
			var note := ""
			for figure in 6:
				if not (data.female if figure < 3 else data.male):
					continue
				who.take_off(ClothingData.Slot.HAIR)
				who.figure = figure as ChibiCharacter.Figure
				who.wear(data.id, Color(0.3, 0.2, 0.1))
				model.fit_driver()
				for i in 40:
					model.animate_drive(0.0, 1.0 / 30.0, 0.0, 0.0)
					await get_tree().process_frame
				var found := await _hair_air(who, model, walls)
				if found[0] < worst:
					worst = found[0]
					note = "Figur %d, Größe %.2f, Kopf %d°, %s bei %.2v" % [figure, who.scale.x, found[3], surfaces[found[2]], found[1]]
			if worst < INF:
				print("%s %-14s %-15s Luft %5.1f cm  (%s)" % ["OK " if worst >= FIT_AIR else "ENG",
					car.scene_file_path.get_file().get_basename(), data.id, worst * 100.0, note])


## Hülle des Wagens als Dreiecksnetz in seinen Koordinaten: die Scheiben und je Material das größte zusammenhängende Stück
## (Karosserie) – Lenkrad und Sitze zählen nicht (dort darf das Haar anliegen). surfaces = je Dreieck der Name des Materials.
func _body_triangles(model: VehicleModel, surfaces: Array[String]) -> TriangleMesh:
	var faces := PackedVector3Array()
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if model.driver().is_ancestor_of(mi) or String(model.get_path_to(mi)).begins_with("Wheel"):
			continue
		var to_car := model.global_transform.affine_inverse() * mi.global_transform
		for s in mi.mesh.get_surface_count():
			var part := ArrayMesh.new()
			part.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mi.mesh.surface_get_arrays(s))
			var mat := mi.mesh.surface_get_material(s)
			var mat_name := mat.resource_name if mat else "?"
			var corners := part.get_faces()
			if not mat_name.begins_with("glass"):
				corners = _largest_piece(corners)
			for v in corners:
				faces.append(to_car * v)
			for i in corners.size() / 3:
				surfaces.append(mat_name)
	var walls := TriangleMesh.new()
	walls.create_from_faces(faces)
	return walls


## Das größte zusammenhängende Stück eines Netzes (Dreiecke, die sich Ecken teilen).
func _largest_piece(corners: PackedVector3Array) -> PackedVector3Array:
	var ids := {}
	var parent := PackedInt32Array()
	var corner_id := PackedInt32Array()
	for v in corners:
		var key := Vector3i((v * 5000.0).round())
		if not ids.has(key):
			ids[key] = parent.size()
			parent.append(parent.size())
		corner_id.append(ids[key])
	var root := func(i: int) -> int:
		while parent[i] != i:
			parent[i] = parent[parent[i]]
			i = parent[i]
		return i
	for i in range(0, corner_id.size(), 3):
		var first: int = root.call(corner_id[i])
		parent[root.call(corner_id[i + 1])] = first
		parent[root.call(corner_id[i + 2])] = first
	var pieces := {}
	for i in range(0, corner_id.size(), 3):
		var r: int = root.call(corner_id[i])
		if not pieces.has(r):
			pieces[r] = PackedInt32Array()
		pieces[r].append(i)
	var best := PackedInt32Array()
	for piece: PackedInt32Array in pieces.values():
		if piece.size() > best.size():
			best = piece
	var out := PackedVector3Array()
	for i in best:
		out.append_array(corners.slice(i, i + 3))
	return out


## [kleinste Luft in m, Stelle, Dreieck, Kopfdrehung in Grad] zwischen dem Haar der sitzenden Person und der Karosserie.
func _hair_air(who: ChibiPasserbyModel, model: VehicleModel, walls: TriangleMesh) -> Array:
	var sk: Skeleton3D = who._skeleton
	var head := sk.find_bone("Head")
	# die fertige Haltung (mit allen Modifikatoren) gibt es nur im Signal skeleton_updated
	var seen := {}
	var grab := func() -> void: seen["pose"] = sk.get_bone_global_pose(head)
	sk.skeleton_updated.connect(grab)
	for i in 3:
		await get_tree().process_frame
	sk.skeleton_updated.disconnect(grab)
	var pose: Transform3D = seen["pose"]
	var rest := sk.get_bone_global_rest(head)
	var forward := pose.basis * (rest.basis.inverse() * Vector3(0.0, 0.0, 1.0))
	var yaw_now := atan2(forward.x, forward.z)
	var to_car := model.global_transform.affine_inverse() * sk.global_transform
	var points := PackedVector3Array()
	for mi in who._all_meshes():
		if mi.name.begins_with("Hair"):
			for s in mi.mesh.get_surface_count():
				points.append_array(rest.affine_inverse() * (mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array))
	var max_yaw := GameConfig.chibi_look_max_yaw
	var result := [INF, Vector3.ZERO, 0, 0]
	for yaw: float in [0.0, -max_yaw, -max_yaw * 0.5, max_yaw * 0.5, max_yaw]:
		# echte Haltung der Person am Steuer (Kopf geneigt, Größe wie im Spiel), nur um die Hochachse weitergedreht
		var turned := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw) - yaw_now) * pose.basis, pose.origin)
		var center := to_car * (turned * Vector3(0.0, 0.2, 0.0))
		for i in range(0, points.size(), 3):
			var p := to_car * (turned * points[i])
			var dir := (p - center).normalized()
			var hit := walls.intersect_ray(center, dir)
			if hit.is_empty():
				continue
			var air := center.distance_to(hit["position"]) - center.distance_to(p)
			if air < result[0]:
				result = [air, p, hit["face_index"], int(yaw)]
	return result
