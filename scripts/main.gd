extends Node3D
## Hauptszene. Lädt beim Start den gespeicherten Spielstand (falls vorhanden) und
## stellt die Effekte der Umgebung passend zur gewählten Grafikstufe ein.

const LANTERN_GLASS := "res://assets/materials/storybook/laternenglas_leuchtend.tres"

@onready var _environment: Environment = $WorldEnvironment.environment
@onready var _dust: GPUParticles3D = $GroundFloorRoom/WindowDust
@onready var _sun: DirectionalLight3D = $Sun
@onready var _sky_fill: DirectionalLight3D = $SkyFill

var _dust_amount: int = 0
## Malfilter „Aquarell“ (Einstellung Grafik → Malstil)
var _paint := PaintFilterEffect.new()
var _soft := SoftLookEffect.new()


func _ready() -> void:
	# Kleider der Passanten im Hintergrund laden (seit den Looks der Design-Runde: sonst ruckelt es beim ersten Auftauchen)
	Wardrobe.warm_up()
	_dust_amount = _dust.amount
	# Draußen liegt alles tiefer als der Ladenboden (Etappe 4d, GameConfig.shop_floor_rise)
	($Outside as Node3D).position.y = StreetLayout.ground_y()
	_apply_sun_direction()
	_setup_paint_filter()
	_setup_grade()
	_apply_graphics_quality()
	_setup_sky_fill()
	# Licht und Himmel über den Tag (seit Etappe 7)
	if GameConfig.day_cycle_enabled:
		var cycle := DayCycle.new()
		cycle.name = "DayCycle"
		add_child(cycle)
		cycle.setup(self, _sun, _sky_fill, _environment)
	Settings.setting_changed.connect(_on_setting_changed)
	# Ruckel-Protokoll (seit der Überarbeitung): lange Bilder mit Ursache nach user://hitches.log
	if GameConfig.hitch_log_enabled:
		var hitches := HitchLog.new()
		hitches.name = "HitchLog"
		add_child(hitches)
	# Geräuschkulisse und Musik (Audio-System: Dateien in assets/audio/ambience und assets/audio/music)
	Audio.start_ambience("ambience/outdoor")
	Audio.start_music()
	# Vögel und Katzen sind seit Etappe 6f still: Tiergeräusche kommen nur noch von sichtbaren Tieren (Vögel folgen)
	_add_library_occluders()
	_add_room_haze()
	# Herbstlaub draußen (seit der großen Überarbeitung; nur im Herbst sichtbar)
	var leaves := AutumnLeaves.new()
	leaves.name = "AutumnLeaves"
	$Outside.add_child(leaves)
	# Regen (seit dem Wetter): landet auf dem Höhenfeld der Blätter, darum danach
	var rain := Rain.new()
	rain.name = "Rain"
	$Outside.add_child(rain)
	# Schneeflocken (seit dem Winter, Schritt 2): ebenso
	var snowfall := Snowfall.new()
	snowfall.name = "Snowfall"
	$Outside.add_child(snowfall)
	var decor := AutumnDecor.new()
	decor.name = "AutumnDecor"
	$Outside.add_child(decor)
	# Schnee-Karte (seit dem Winter): wo Schnee liegen bleibt (nur draußen, nie unter Dächern), Fahrspuren und Trampelpfade
	var snow := SnowMap.new()
	snow.name = "SnowMap"
	$Outside.add_child(snow)
	# Vogelschwärme hoch am Himmel und Kreidebilder auf den Gehwegen (seit der Design-Runde)
	var flocks := SkyFlocks.new()
	flocks.name = "SkyFlocks"
	$Outside.add_child(flocks)
	var chalk := ChalkDrawings.new()
	chalk.name = "ChalkDrawings"
	$Outside.add_child(chalk)
	var laundry := WashingLines.new()
	laundry.name = "WashingLines"
	$Outside.add_child(laundry)
	var doorsteps := Doorsteps.new()
	doorsteps.name = "Doorsteps"
	$Outside.add_child(doorsteps)
	# Abends warmes Licht aus den Schaufenstern (seit der großen Überarbeitung)
	var shop_glow := ShopGlow.new()
	shop_glow.name = "ShopGlow"
	$Outside.add_child(shop_glow)
	# Wimpelketten quer über die Straße (seit „Modelle schöner“)
	var bunting := Bunting.new()
	bunting.name = "Bunting"
	$Outside.add_child(bunting)
	# Alle Knoten der Szene sind jetzt bereit – also können sie ihre Daten übernehmen
	SaveManager.load_game()
	# Das Tablet mit dem Shop darf nie fehlen (auch nicht in älteren Spielständen)
	($GroundFloorRoom as Room).ensure_essentials()
	# Startgeschenke (z. B. ein Rückgabekasten) kommen einmal ins Inventar
	BookStock.give_start_gifts()
	# Erweiterungen (Story): Was noch gesperrt ist, steht verschüttet oder vernagelt da
	var sites := ExpansionSites.new()
	sites.name = "ExpansionSites"
	add_child(sites)
	# Story-Anfang: Die Maklerin übergibt das Haus (neues Spiel; mittendrin gespeichert = beginnt von vorn)
	if not Tutorial.intro_done:
		var story := StoryIntro.new()
		story.name = "StoryIntro"
		add_child(story)
	# Die Besuche der Geschichte „Das Buch der Torgasse“ (Story)
	var story_visits := StoryVisits.new()
	story_visits.name = "StoryVisits"
	add_child(story_visits)
	# Hauptmenü (nur beim echten Start über den Ladebildschirm – Prüfwerkzeuge laden die Szene ohne)
	if TitleScreen.show_on_start:
		TitleScreen.show_on_start = false
		var title := TitleScreen.new()
		title.name = "TitleScreen"
		add_child(title)


## Gruppe: Teile im Raum, die das Himmelslicht wie draußen bekommen statt des Fenster-Tageslichts (Glasanbau)
const OUTDOOR_LIT_GROUP := &"outdoor_lit"


## Himmelslicht (GameConfig.outdoor_fill_*): wirkt nur auf die Render-Ebene "draußen". Alles
## unter Outside, die Eingangstreppe, die Obergeschosse und die Fassade der Bücherei kommen auf
## diese Ebene – auch was später dazukommt (Lieferkartons, Passanten aus dem Vorrat).
func _setup_sky_fill() -> void:
	_sky_fill.light_energy = GameConfig.outdoor_fill_energy
	_sky_fill.light_color = GameConfig.outdoor_fill_color
	_sky_fill.light_cull_mask = 1 << (GameConfig.OUTDOOR_RENDER_LAYER - 1)
	_sky_fill.visible = GameConfig.outdoor_fill_energy > 0.0
	for root: Node in _outdoor_roots():
		_mark_outdoor(root)
	var room := get_node_or_null("GroundFloorRoom")
	if room:
		_mark_indoor(room)
	get_tree().node_added.connect(_on_node_added)


func _outdoor_roots() -> Array[Node]:
	var roots: Array[Node] = [$Outside, $EntranceSteps, $UpperFloors]
	var facade := get_node_or_null("GroundFloorRoom/Facade")
	if facade:
		roots.append(facade)
	# Teile im Raum, die wie draußen beleuchtet werden (der Glasanbau, Conservatory)
	roots.append_array(get_tree().get_nodes_in_group(OUTDOOR_LIT_GROUP))
	return roots


func _mark_outdoor(node: Node) -> void:
	if node is VisualInstance3D:
		(node as VisualInstance3D).set_layer_mask_value(GameConfig.OUTDOOR_RENDER_LAYER, true)
	for child in node.get_children():
		_mark_outdoor(child)


func _on_node_added(node: Node) -> void:
	if not node is VisualInstance3D:
		return
	for root: Node in _outdoor_roots():
		if root.is_ancestor_of(node):
			(node as VisualInstance3D).set_layer_mask_value(GameConfig.OUTDOOR_RENDER_LAYER, true)
			return
	var room := get_node_or_null("GroundFloorRoom")
	if room and room.is_ancestor_of(node) and not node is Light3D:
		(node as VisualInstance3D).set_layer_mask_value(GameConfig.INDOOR_RENDER_LAYER, true)


## Alles im Raum (ohne die Fassade) bekommt die Innen-Ebene – nur das trifft das Tageslicht der Fenster.
func _mark_indoor(node: Node) -> void:
	if node.name == "Facade" and node.get_parent() == get_node_or_null("GroundFloorRoom"):
		return
	if node.is_in_group(OUTDOOR_LIT_GROUP):
		return
	if node is VisualInstance3D and not node is Light3D:
		(node as VisualInstance3D).set_layer_mask_value(GameConfig.INDOOR_RENDER_LAYER, true)
	for child in node.get_children():
		_mark_indoor(child)


func _on_setting_changed(key: String, _value: Variant) -> void:
	if key == "graphics/quality":
		_apply_graphics_quality()
	elif key == ImageStyle.SETTING:
		var preset := Settings.get_graphics_preset()
		ImageStyle.apply_filters(_paint, _soft, preset)
		ImageStyle.apply_environment($WorldEnvironment as WorldEnvironment, preset)


## Malfilter nachts (seit Testrunde 7b): Tusche nachtblau statt braun (0 = Tag, 1 = Nacht; setzt DayCycle).
func set_paint_night(amount: float) -> void:
	_paint.night = amount


## Farbabstimmung „Bilderbuch“ (seit der Überarbeitung, CozyGrade) und Dunst in der Ferne (Luftperspektive; Dichte und
## Farbe stellt DayCycle je nach Tageszeit und drinnen/draußen ein).
func _setup_grade() -> void:
	if GameConfig.grade_enabled:
		_environment.adjustment_enabled = true
		_environment.adjustment_color_correction = CozyGrade.make_lut()
	_environment.fog_enabled = GameConfig.haze_density > 0.0
	_environment.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	_environment.fog_density = GameConfig.haze_density
	_environment.fog_aerial_perspective = GameConfig.haze_aerial
	_environment.fog_sky_affect = 0.0
	_environment.fog_sun_scatter = 0.25


## Feiner Staubschleier im Laden (seit der Überarbeitung): macht die Sonnenstrahlen durch die Fenster sichtbar (nur mit
## volumetrischem Nebel, Grafikstufe Mittel/Hoch). Dichte GameConfig.room_haze_density.
func _add_room_haze() -> void:
	var room := get_node_or_null("GroundFloorRoom") as Room
	if room == null or GameConfig.room_haze_density <= 0.0:
		return
	var area := room.build_area
	var fog := FogVolume.new()
	fog.name = "RoomHaze"
	fog.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	fog.size = Vector3(area.size.x, GameConfig.room_height, area.size.y)
	fog.position = Vector3(area.get_center().x, GameConfig.room_height / 2.0, area.get_center().y)
	var material := FogMaterial.new()
	material.density = GameConfig.room_haze_density
	material.albedo = Color(1.0, 0.9, 0.76)
	material.edge_fade = 0.3
	fog.material = material
	room.add_child(fog)


## Bildstil als Nachbearbeitung der Kamera-Bilder dieser Welt (Compositor der WorldEnvironment, ImageStyle).
func _setup_paint_filter() -> void:
	var compositor := Compositor.new()
	compositor.compositor_effects = [_paint, _soft]
	($WorldEnvironment as WorldEnvironment).compositor = compositor
	ImageStyle.apply_filters(_paint, _soft, Settings.get_graphics_preset())


var _dust_check := 0.0


func _process(delta: float) -> void:
	_update_lanterns()
	# Staub im Sonnenstrahl (seit dem Wetter): bei Sonne tanzen alle Teilchen im Licht, an trüben Tagen nur wenige
	_dust_check -= delta
	if _dust_check > 0.0 or _dust == null:
		return
	_dust_check = 1.0
	var sunny := 1.0 - smoothstep(0.45, 0.95, Weather.cover) if GameConfig.weather_enabled else 1.0
	_dust.amount_ratio = lerpf(GameConfig.dust_overcast_share, 1.0, sunny)


## Aufwändige Effekte je nach Grafikstufe (Werte in GameConfig.graphics_presets).
func _apply_graphics_quality() -> void:
	var preset := Settings.get_graphics_preset()
	ImageStyle.apply_filters(_paint, _soft, preset)
	ImageStyle.apply_environment($WorldEnvironment as WorldEnvironment, preset)
	_environment.ssao_enabled = preset.ssao
	_environment.ssil_enabled = preset.ssil
	# Spiegelungen in Pfützen und auf nassen Steinen (seit der Design-Runde, Mittel/Hoch)
	_environment.ssr_enabled = bool(preset.get("ssr", false))
	_environment.ssr_max_steps = GameConfig.ssr_max_steps
	_environment.ssr_depth_tolerance = GameConfig.ssr_depth_tolerance
	_environment.ssr_fade_in = GameConfig.ssr_fade_in
	_environment.ssr_fade_out = GameConfig.ssr_fade_out
	_environment.volumetric_fog_enabled = preset.volumetric_fog
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_MEDIUM, preset.ssao_half_size, 0.5, 2, 50.0, 300.0)
	RenderingServer.environment_set_volumetric_fog_volume_size(preset.fog_volume_size, preset.fog_volume_size)
	_dust.amount = maxi(1, roundi(_dust_amount * preset.dust_amount))
	_apply_sun_shadows(preset)


## Sonne nach GameConfig.sun_elevation / sun_azimuth ausrichten (das Licht fällt von dort ein).
func _apply_sun_direction() -> void:
	var el := deg_to_rad(GameConfig.sun_elevation)
	var az := deg_to_rad(GameConfig.sun_azimuth)
	# Richtung zur Sonne: gegenüber liegt bei -Z, rechts (vom Laden aus) bei +X
	var to_sun := Vector3(cos(el) * sin(az), sin(el), -cos(el) * cos(az))
	_sun.basis = Basis.looking_at(-to_sun, Vector3.UP)
	_apply_light_mood()


## Straßen- und Wandlaternen an oder aus (seit Etappe 6j): Am hellen Tag brennen sie nicht – das Glas ist dann matt
## und hell statt leuchtend. Seit der Design-Runde gehen sie nacheinander an und aus (wave = true, DayCycle): wie ein
## Laternenanzünder die Straße entlang (GameConfig.lantern_wave_minutes), jede beim Angehen mit kurzem Flackern. Ohne wave
## alle sofort (beim Start). Laternenglas, das erst später dazukommt (neue Fassade), folgt dem Schalter des Materials.
func set_street_lanterns(lit: bool, wave: bool = false) -> void:
	var glass := load(LANTERN_GLASS) as ShaderMaterial
	if glass:
		glass.set_shader_parameter("lamp_glass", true)
		glass.set_shader_parameter("lamp_off_color", GameConfig.lantern_glass_off_color)
		glass.set_shader_parameter("lamps_on", 1.0 if lit else 0.0)
	if lit and not _lantern_lights_built:
		_lantern_lights_built = true
		_build_lantern_lights(0.0 if wave else 1.0)
	var now := _clock_minutes()
	for lantern in _lanterns:
		lantern.want = lit
		lantern.at = now + float(lantern.delay) if wave else -1.0
		lantern.flicker_until = 0.0
		if not wave:
			_set_lantern_level(lantern, 1.0 if lit else 0.0)


## Echte Lichter in den Laternen (seit Testrunde 7b: warme Lichtkegel auf dem Pflaster, nachts mehr Stimmung). Beim ersten
## Einschalten sucht es alle Flächen mit dem Laternenglas (auch mehrere Laternen in einem Modell) und setzt je Laterne ein
## OmniLight ohne Schatten in die Mitte des Glases. Je Modell ein Eintrag in _lanterns (Laternen eines Modells schalten
## zusammen): mesh, lights, delay (Spielminuten nach dem Schalten), want, at (wann es schaltet; -1 = nichts vor), level,
## flicker_until / next_flick (Flackern beim Angehen, echte Sekunden).
var _lanterns: Array[Dictionary] = []
var _lantern_lights_built := false


func _build_lantern_lights(initial_level: float) -> void:
	var centers_by_mesh := {}
	for root: Node in [get_node_or_null("Outside"), get_node_or_null("GroundFloorRoom")]:
		if root == null:
			continue
		for node in root.find_children("*", "MeshInstance3D", true, false):
			var instance := node as MeshInstance3D
			var mesh := instance.mesh
			if mesh == null:
				continue
			if not centers_by_mesh.has(mesh):
				centers_by_mesh[mesh] = _glass_centers(instance)
			var lights: Array[OmniLight3D] = []
			for center: Vector3 in centers_by_mesh[mesh]:
				var light := OmniLight3D.new()
				light.name = "LanternLight"
				light.light_color = GameConfig.lantern_light_color
				light.light_energy = GameConfig.lantern_light_energy
				light.omni_range = GameConfig.lantern_light_range
				light.omni_attenuation = 1.3
				light.shadow_enabled = false
				light.distance_fade_enabled = true
				light.distance_fade_begin = GameConfig.lantern_light_fade_distance
				light.distance_fade_length = 8.0
				instance.add_child(light)
				light.position = center
				lights.append(light)
			if not lights.is_empty():
				_lanterns.append({"mesh": instance, "lights": lights, "delay": 0.0, "want": false, "at": -1.0, "level": -1.0,
					"flicker_until": 0.0, "next_flick": 0.0})
	# Reihenfolge: von einem Ende der Straße zum anderen, jede Laterne ein wenig früher oder später (fest je Ort)
	var min_x := INF
	var max_x := -INF
	for lantern in _lanterns:
		var x: float = (lantern.lights[0] as OmniLight3D).global_position.x
		min_x = minf(min_x, x)
		max_x = maxf(max_x, x)
	for lantern in _lanterns:
		var p: Vector3 = (lantern.lights[0] as OmniLight3D).global_position
		var along := inverse_lerp(min_x, max_x, p.x) if max_x > min_x else 0.0
		var jitter := float(absi(hash(Vector3i(roundi(p.x * 10.0), roundi(p.y * 10.0), roundi(p.z * 10.0)))) % 1000) / 1000.0
		lantern.delay = along * GameConfig.lantern_wave_minutes + jitter * GameConfig.lantern_wave_jitter_minutes
		_set_lantern_level(lantern, initial_level)


## Helligkeit einer Laterne (Glas und Licht; 0 = aus … 1 = an).
func _set_lantern_level(lantern: Dictionary, level: float) -> void:
	if is_equal_approx(float(lantern.level), level):
		return
	lantern.level = level
	var mesh := lantern.mesh as MeshInstance3D
	if is_instance_valid(mesh):
		mesh.set_instance_shader_parameter(&"lamp_level", level)
	for light: OmniLight3D in lantern.lights:
		if is_instance_valid(light):
			light.light_energy = GameConfig.lantern_light_energy * level
			light.visible = level > 0.01


## Laternen, die gerade an der Reihe sind, schalten; beim Angehen flackern sie kurz (zufällig, mit der Zeit öfter an).
func _update_lanterns() -> void:
	if _lanterns.is_empty():
		return
	var now := _clock_minutes()
	var seconds := Time.get_ticks_msec() / 1000.0
	for lantern in _lanterns:
		if float(lantern.at) >= 0.0 and now >= float(lantern.at):
			lantern.at = -1.0
			if lantern.want and GameConfig.lantern_flicker_seconds > 0.0:
				lantern.flicker_until = seconds + GameConfig.lantern_flicker_seconds
				lantern.next_flick = 0.0
			else:
				_set_lantern_level(lantern, 1.0 if lantern.want else 0.0)
		if float(lantern.flicker_until) > 0.0:
			if seconds >= float(lantern.flicker_until):
				lantern.flicker_until = 0.0
				_set_lantern_level(lantern, 1.0)
			elif seconds >= float(lantern.next_flick):
				var progress := 1.0 - (float(lantern.flicker_until) - seconds) / GameConfig.lantern_flicker_seconds
				lantern.next_flick = seconds + randf_range(0.05, 0.14)
				_set_lantern_level(lantern, 1.0 if randf() < 0.3 + 0.65 * progress else randf_range(0.0, 0.3))


## Spielzeit in Minuten seit Spielbeginn (läuft über Mitternacht weiter).
func _clock_minutes() -> float:
	return GameClock.day * 1440.0 + GameClock.minute_of_day()


## Mitten der Glasflächen eines Modells (je Laterne eine; Ecken, die weiter als 0,5 m auseinander liegen, sind zwei Laternen).
func _glass_centers(instance: MeshInstance3D) -> Array[Vector3]:
	var result: Array[Vector3] = []
	var mesh := instance.mesh
	for i in mesh.get_surface_count():
		var material := instance.get_surface_override_material(i)
		if material == null:
			material = mesh.surface_get_material(i)
		if material == null or material.resource_path != LANTERN_GLASS:
			continue
		var clusters: Array[AABB] = []
		for v: Vector3 in mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
			var placed := false
			for c in clusters.size():
				if clusters[c].get_center().distance_to(v) < 0.5:
					clusters[c] = clusters[c].expand(v)
					placed = true
					break
			if not placed:
				clusters.append(AABB(v, Vector3.ZERO))
		for box in clusters:
			result.append(box.get_center())
	return result


## Lichtstimmung (seit Etappe 6j, alle Werte in GameConfig "light_*"): warme Nachmittagssonne, kühleres Himmelslicht in
## den Schatten, blauer Himmel mit warmem Horizont, sanftes Leuchten um helle Stellen.
func _apply_light_mood() -> void:
	set_street_lanterns(GameConfig.street_lanterns_lit)
	_sun.light_color = GameConfig.light_sun_color
	_sun.light_energy = GameConfig.light_sun_energy
	_environment.ambient_light_color = GameConfig.light_ambient_color
	_environment.ambient_light_energy = GameConfig.light_ambient_energy
	_environment.tonemap_exposure = GameConfig.light_exposure
	_environment.adjustment_saturation = GameConfig.light_saturation
	_environment.adjustment_contrast = GameConfig.light_contrast
	ImageStyle.apply_environment($WorldEnvironment as WorldEnvironment, Settings.get_graphics_preset())
	_environment.ssao_intensity = GameConfig.light_ssao_intensity
	_environment.ssao_radius = GameConfig.light_ssao_radius
	var sky := _environment.sky.sky_material as ProceduralSkyMaterial if _environment.sky else null
	if sky:
		sky.sky_top_color = GameConfig.light_sky_top_color
		sky.sky_horizon_color = GameConfig.light_sky_horizon_color
		sky.ground_horizon_color = GameConfig.light_sky_horizon_color
		sky.sky_curve = GameConfig.light_sky_curve


## Sonnenschatten: Die Sonne verteilt ihre Schatten auf mehrere Stufen ("Kaskaden") – nah
## an der Kamera fein, weiter weg gröber. Ohne Überblendung sieht man dort, wo eine Stufe in
## die nächste übergeht, eine Linie im Fensterlicht, die beim Laufen mitwandert. Deshalb
## werden die Übergänge weich überblendet.
## Die Schattenkanten macht der normale weiche Filter (Sun: shadow_blur) weich. Eine "breite
## Sonnenscheibe" (light_angular_distance > 0) bleibt bewusst aus (seit Etappe 4c): Sie ist
## teurer und zeigte an langen geraden Kanten (Dachkante, Fenstersturz, Fensterlicht am Boden)
## eine Treppenlinie.
func _apply_sun_shadows(preset: Dictionary) -> void:
	var two := int(preset.get("sun_cascades", 4)) <= 2
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if two \
		else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	# Bei 2 Stufen liegt die Grenze weiter weg, damit das Fensterlicht in der feinen
	# ersten Stufe liegt (Anteil der Schattenweite, siehe GameConfig)
	# Erste Stufe fein (etwa 5 m, Fensterlicht), weiter weg gröber bis zur ganzen Straße
	_sun.directional_shadow_split_1 = GameConfig.sun_two_cascade_split if two else 0.07
	_sun.directional_shadow_split_2 = 0.2
	_sun.directional_shadow_split_3 = 0.5
	_sun.directional_shadow_blend_splits = true
	_sun.directional_shadow_max_distance = GameConfig.sun_shadow_distance


## Verdecker (Occlusion Culling, seit Etappe 6d): Was hinter einem Verdecker liegt, zeichnet Godot nicht.
## Ein Verdecker darf nur in wirklich massiven Teilen stecken – seit Etappe 6f darum nur noch in den zwei
## fensterlosen Wänden der Bücherei (Rückwand, Wand zum Nachbarn; hilft vor allem im Laden). In den Häusern
## füllte ein Kasten das ganze Innere: Alles hinter den Schaufenstern (Lampen, Flaschen, Kerzen, Blumen, die
## Tafel im Pub-Fenster) galt dann als verdeckt und verschwand oder flackerte beim Gehen.
func _add_library_occluders() -> void:
	if not GameConfig.library_occluders:
		return
	var room := $GroundFloorRoom as Node3D
	# Rückwand ganz; rechte Wand (zum Modegeschäft) mit Loch an der Tür zum Hinterzimmer (seit dem Nachtest von Etappe 8 –
	# ein Verdecker vor einer offenen Tür lässt alles dahinter verschwinden)
	var door_from := GameConfig.back_room_door_z - GameConfig.back_room_door_width / 2.0 - 0.1
	var door_to := GameConfig.back_room_door_z + GameConfig.back_room_door_width / 2.0 + 0.1
	var above := GameConfig.back_room_door_height + 0.1
	var specs := [[Vector3(3.1, 1.6, (-4.0 + door_from) / 2.0), Vector3(0.15, 3.0, door_from + 4.0)],
		[Vector3(3.1, (above + 3.1) / 2.0, (door_from + door_to) / 2.0), Vector3(0.15, 3.1 - above, door_to - door_from)]]
	if door_to < 3.9:
		specs.append([Vector3(3.1, 1.6, (door_to + 4.0) / 2.0), Vector3(0.15, 3.0, 4.0 - door_to)])
	# Rückwand: mit Loch am Bogen zum Glasanbau (seit der Testrunde nach Zettel 04 der Oase – sonst fehlte beim Durchschauen
	# alles dahinter, wie früher am Hinterzimmer)
	var conservatory: Conservatory = (room as Room).conservatory if room is Room else null
	var arch: Rect2 = conservatory.passage_opening() if conservatory else Rect2()
	if arch.size.x <= 0.0:
		specs.append([Vector3(0.0, 1.6, 4.1), Vector3(6.0, 3.0, 0.15)])
	else:
		var left := arch.position.x - 0.1
		var right := arch.end.x + 0.1
		var top := arch.end.y + 0.1
		if left > -3.0:
			specs.append([Vector3((-3.0 + left) / 2.0, 1.6, 4.1), Vector3(left + 3.0, 3.0, 0.15)])
		if right < 3.0:
			specs.append([Vector3((right + 3.0) / 2.0, 1.6, 4.1), Vector3(3.0 - right, 3.0, 0.15)])
		if top < 3.1:
			specs.append([Vector3((left + right) / 2.0, (top + 3.1) / 2.0, 4.1), Vector3(right - left, 3.1 - top, 0.15)])
	for spec in specs:
		var box := BoxOccluder3D.new()
		box.size = spec[1]
		var occluder := OccluderInstance3D.new()
		occluder.name = "Occluder"
		occluder.occluder = box
		occluder.position = spec[0]
		room.add_child(occluder)
