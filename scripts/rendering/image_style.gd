class_name ImageStyle
extends RefCounted
## Bildstil (Design-Runde, Wunsch der Entwicklerin: der Aquarell-Filter gefiel ihr nicht mehr): Einstellung
## Grafik → „Bildstil“, Testtaste F4 wechselt der Reihe nach.
## - Weich (Standard): wie ein warmes Foto einer Miniaturwelt – weiches, weites Leuchten um helle Stellen, leichte
##   Unschärfe in der Ferne, warme dunklere Ecken, feine Körnung (SoftLookEffect + Glow und Tiefenunschärfe der Umgebung)
## - Klar: ohne Filter, nur die Farbabstimmung (CozyGrade)
## - Aquarell: der alte Malfilter mit Tuschelinien und Papier (PaintFilterEffect)
## Wer einen Compositor hat (Hauptszene, Hauptmenü), ruft apply_filters; die Hauptszene dazu apply_environment.

enum { SOFT, CLEAR, PAINT }
const SETTING := "graphics/image_style"
const NAMES: Array[String] = ["Weich", "Klar", "Aquarell"]
## Hier merkt sich die Umgebung ihr Leuchten ohne den Stil „Weich“ (für Klar und Aquarell)
const BASE_META := &"image_style_base"


static func current() -> int:
	return clampi(int(Settings.get_value(SETTING)), 0, NAMES.size() - 1)


## Nächster Stil (Testtaste F4); liefert seinen Namen für die Meldung.
static func next() -> String:
	var style := (current() + 1) % NAMES.size()
	Settings.set_value(SETTING, style)
	return NAMES[style]


## Die beiden Filter des Compositors passend schalten.
static func apply_filters(paint: PaintFilterEffect, soft: SoftLookEffect, preset: Dictionary) -> void:
	var style := current()
	if paint:
		paint.apply_config(preset)
		paint.enabled = style == PAINT
	if soft:
		soft.apply_config()
		soft.enabled = style == SOFT


## Leuchten und Tiefenunschärfe der Umgebung (nur die Hauptszene; das Hauptmenü hat sein eigenes Licht).
## Vorher setzen: glow_intensity und glow_bloom für Klar/Aquarell (GameConfig.light_glow_…, main.gd).
static func apply_environment(world: WorldEnvironment, preset: Dictionary) -> void:
	var environment := world.environment
	var soft := current() == SOFT
	# Grundwerte (Klar/Aquarell) einmal merken: Schwelle und Stufen wie in der Szene bzw. Godot-Standard
	if not environment.has_meta(BASE_META):
		var levels: Array[float] = []
		for i in 7:
			levels.append(environment.get_glow_level(i))
		environment.set_meta(BASE_META, {"threshold": environment.glow_hdr_threshold, "levels": levels})
	var base: Dictionary = environment.get_meta(BASE_META)
	environment.glow_intensity = GameConfig.soft_glow_intensity if soft else GameConfig.light_glow_intensity
	environment.glow_bloom = GameConfig.soft_glow_bloom if soft else GameConfig.light_glow_bloom
	environment.glow_hdr_threshold = GameConfig.soft_glow_threshold if soft else float(base.threshold)
	for i in 7:
		environment.set_glow_level(i, GameConfig.soft_glow_levels[i] if soft else float(base.levels[i]))
	# Unschärfe in der Ferne: Weich in den Grafikstufen, die sie erlauben (oder die alte Einstellung dof_far_amount)
	var soft_dof := soft and bool(preset.get("soft_dof", false)) and GameConfig.soft_dof_amount > 0.0
	if soft_dof or GameConfig.dof_far_amount > 0.0:
		var attributes := world.camera_attributes as CameraAttributesPractical
		if attributes == null:
			attributes = CameraAttributesPractical.new()
			world.camera_attributes = attributes
		attributes.dof_blur_far_enabled = true
		attributes.dof_blur_far_distance = GameConfig.soft_dof_distance if soft_dof else GameConfig.dof_far_distance
		attributes.dof_blur_far_transition = GameConfig.soft_dof_transition if soft_dof else GameConfig.dof_far_transition
		attributes.dof_blur_amount = GameConfig.soft_dof_amount if soft_dof else GameConfig.dof_far_amount
	elif world.camera_attributes is CameraAttributesPractical:
		(world.camera_attributes as CameraAttributesPractical).dof_blur_far_enabled = false
