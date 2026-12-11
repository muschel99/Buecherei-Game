@tool
class_name FurnitureUtils
extends RefCounted
## Hilfsfunktionen rund um Möbel-Modelle (werden von mehreren Scripts genutzt).

## Physik-Ebenen als Bit-Werte (Ebene 1 = 1, Ebene 2 = 2, Ebene 3 = 4, Ebene 4 = 8, Ebene 5 = 16).
const WORLD_LAYER_BIT := 1
const PLAYER_LAYER_BIT := 4
const FURNITURE_LAYER_BIT := 8
const BUILD_BLOCKER_LAYER_BIT := 16
const SURFACE_LAYER_BIT := 32

## Rastergröße für Ersatz-Kisten im Editor (dort gibt es GameConfig noch nicht).
const _FALLBACK_CELL := 0.25

static var _highlight_material: ShaderMaterial
static var _build_highlight_material: ShaderMaterial
## Eingefärbte Kopien von Materialien (Original + Farbe -> Kopie), damit gleiche Farben dasselbe
## Material teilen.
static var _tinted_materials: Dictionary = {}


## Erzeugt das 3D-Modell eines Möbelstücks aus seinem Datenblatt, eingefärbt in der Farbvariante
## variant_id (leer = Standardfarbe). Fehlt eine Kollision (z. B. bei einer reinen .glb-Datei),
## wird eine passende Kiste ergänzt.
static func instantiate_model(data: FurnitureData, variant_id: String = "") -> Node3D:
	var model := _instantiate_plain(data)
	apply_variant(model, data.get_variant(variant_id))
	return model


## Färbt ein Modell in einer Farbvariante: Jedes Teil, dessen Material so heißt wie ein Eintrag
## der Variante (z. B. "fabric"), bekommt dessen Farbe; alles andere bleibt. variant = null:
## nichts ändern. Funktioniert mit den Bilderbuch-Materialien (Shader-Wert base_color), mit
## normalen Godot-Materialien (albedo_color) und mit eigenen Modellen (Materialname aus Blender).
static func apply_variant(root: Node, variant: ColorVariant) -> void:
	if root == null or variant == null or variant.colors.is_empty():
		return
	# Modelle, die sich ihr Netz erst selbst bauen (Vorhang: WindowCurtain), merken sich die Farbe und färben beim Bauen
	var builders: Array[Node] = root.find_children("*", "", true, false)
	builders.append(root)
	for node in builders:
		if node.has_method("set_color_variant"):
			node.call("set_color_variant", variant)
	var meshes: Array[Node] = root.find_children("*", "MeshInstance3D", true, false)
	if root is MeshInstance3D:
		meshes.append(root)
	for node in meshes:
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh == null:
			continue
		for i in mesh_instance.mesh.get_surface_count():
			var material := mesh_instance.get_active_material(i)
			if material == null:
				continue
			var color = variant.color_for(material.resource_name)
			if color == null and mesh_instance.mesh is ArrayMesh:
				color = variant.color_for(mesh_instance.mesh.surface_get_name(i))
			if color != null:
				mesh_instance.set_surface_override_material(i, tinted_material(material, color))


## Kopie eines Materials mit neuer Grundfarbe (zwischengespeichert).
static func tinted_material(material: Material, color: Color) -> Material:
	var key := "%d|%s" % [material.get_instance_id(), color.to_html()]
	if _tinted_materials.has(key):
		return _tinted_materials[key]
	var copy := material.duplicate() as Material
	if copy is BaseMaterial3D:
		copy.albedo_color = Color(color.r, color.g, color.b, copy.albedo_color.a)
	elif copy is ShaderMaterial and copy.shader:
		var names: Array = copy.shader.get_shader_uniform_list().map(func(entry: Dictionary) -> String: return entry.name)
		for parameter in ["base_color", "albedo", "albedo_color", "color"]:
			if names.has(parameter):
				copy.set_shader_parameter(parameter, color)
				break
	_tinted_materials[key] = copy
	return copy


static func _instantiate_plain(data: FurnitureData) -> Node3D:
	var packed: PackedScene = null
	if not data.scene_path.is_empty() and ResourceLoader.exists(data.scene_path):
		packed = load(data.scene_path) as PackedScene
	if packed == null:
		push_warning("Möbel '%s': Szene/Modell '%s' nicht gefunden – zeige Ersatz-Kiste." % [data.display_name, data.scene_path])
		return _create_fallback_box(data)

	var instance := packed.instantiate()
	if not instance is Node3D:
		push_warning("Möbel '%s': '%s' ist keine 3D-Szene." % [data.display_name, data.scene_path])
		instance.free()
		return _create_fallback_box(data)

	if find_bodies(instance).is_empty():
		_add_box_collision(instance)
	return instance


## Alle StaticBody3D-Knoten (Kollisionskörper) unterhalb von root.
static func find_bodies(root: Node) -> Array[StaticBody3D]:
	var result: Array[StaticBody3D] = []
	for node in root.find_children("*", "StaticBody3D", true, false):
		result.append(node)
	return result


## Alle Kollisionsformen der Kollisionskörper unterhalb von root.
static func find_body_shapes(root: Node) -> Array[CollisionShape3D]:
	var result: Array[CollisionShape3D] = []
	for body in find_bodies(root):
		for node in body.find_children("*", "CollisionShape3D", true, false):
			if not node.disabled and node.shape:
				result.append(node)
	return result


## Alle Ablageflächen (PlacementSurface) unterhalb von root.
static func find_surfaces(root: Node) -> Array[PlacementSurface]:
	var result: Array[PlacementSurface] = []
	for node in root.find_children("*", "Area3D", true, false):
		if node is PlacementSurface:
			result.append(node)
	return result


## Sucht zu einem getroffenen Kollisionskörper das zugehörige platzierte Möbelstück.
static func find_placed_furniture(node: Node) -> PlacedFurniture:
	while node:
		if node is PlacedFurniture:
			return node
		node = node.get_parent()
	return null


## Legt über alle sichtbaren Teile eine zusätzliche Material-Schicht (null = entfernen).
static func set_overlay(root: Node, material: Material) -> void:
	for node in _geometry_nodes(root):
		# Schrift und Bilder (Label3D, Sprite3D) nie: die Schicht läge als helles Kästchen über jedem Buchstaben (Türschild)
		if node is SpriteBase3D or node is Label3D:
			continue
		node.material_overlay = material


## Ersetzt das Material aller sichtbaren Teile (für die halbdurchsichtige Vorschau).
static func set_override(root: Node, material: Material) -> void:
	for node in _geometry_nodes(root):
		node.material_override = material


## Neues Material für die Buch-Vorschau (Kästchen dort, wo das Buch hinkäme): warmes Papierweiß, halb durchsichtig,
## leicht schattiert (Farben und Deckkraft in GameConfig). box_edges = feine Bleistift-Kanten. Passt / passt nicht:
## set_blueprint_valid. Möbel zeigen sich dagegen echt (make_preview_overlay).
static func make_blueprint_material(box_edges: bool = false) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load("res://assets/shaders/blueprint.gdshader")
	material.render_priority = 1
	material.set_shader_parameter("valid_color", GameConfig.preview_color_valid)
	material.set_shader_parameter("invalid_color", GameConfig.preview_color_invalid)
	material.set_shader_parameter("opacity", GameConfig.preview_opacity)
	material.set_shader_parameter("box_edges", box_edges)
	return material


## Vorschau hell (passt) oder korallrot (gesperrt).
static func set_blueprint_valid(material: ShaderMaterial, valid: bool) -> void:
	material.set_shader_parameter("tint", 0.0 if valid else 1.0)


## Dünne Schicht über dem echten Möbel in der Vorschau (seit der Design-Runde): warmer, atmender Rand; tint 0 = passt,
## 1 = passt nicht (Werte in GameConfig, preview_…).
static func make_preview_overlay() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load("res://assets/shaders/preview_ghost.gdshader")
	material.set_shader_parameter("valid_color", GameConfig.preview_color_valid)
	material.set_shader_parameter("invalid_color", GameConfig.preview_color_invalid)
	material.set_shader_parameter("valid_fill", GameConfig.preview_fill_valid)
	material.set_shader_parameter("invalid_fill", GameConfig.preview_fill_invalid)
	material.set_shader_parameter("rim_strength", GameConfig.preview_rim_strength)
	material.set_shader_parameter("breathe_speed", GameConfig.preview_breathe_speed)
	material.set_shader_parameter("breathe", GameConfig.preview_breathe)
	return material


## Gemeinsames Material für die dezente Hervorhebung (Stärke in GameConfig).
static func get_highlight_material() -> ShaderMaterial:
	if _highlight_material == null:
		_highlight_material = ShaderMaterial.new()
		_highlight_material.shader = load("res://assets/shaders/highlight.gdshader")
		_highlight_material.set_shader_parameter("brightness", GameConfig.highlight_brightness)
		_highlight_material.set_shader_parameter("rim_strength", GameConfig.highlight_rim_strength)
	return _highlight_material


## Hervorhebung im Gestaltungsmodus: etwas deutlicher und warm (Werte in GameConfig).
static func get_build_highlight_material() -> ShaderMaterial:
	if _build_highlight_material == null:
		_build_highlight_material = ShaderMaterial.new()
		_build_highlight_material.shader = load("res://assets/shaders/highlight.gdshader")
		_build_highlight_material.set_shader_parameter("brightness", GameConfig.build_highlight_brightness)
		_build_highlight_material.set_shader_parameter("rim_strength", GameConfig.build_highlight_rim_strength)
		var color := GameConfig.build_highlight_color
		_build_highlight_material.set_shader_parameter("tint", Vector3(color.r, color.g, color.b))
		_build_highlight_material.set_shader_parameter("breathe", GameConfig.build_highlight_breathe)
		_build_highlight_material.set_shader_parameter("breathe_speed", GameConfig.preview_breathe_speed)
	return _build_highlight_material


## Hebt das Objekt hervor, zu dem ein Interactable gehört (oder nimmt die Hervorhebung weg).
static func set_interactable_highlighted(interactable: Node, highlighted: bool) -> void:
	if not is_instance_valid(interactable):
		return
	var item := find_placed_furniture(interactable)
	if item:
		item.set_highlighted(highlighted)
	elif interactable.get_parent():
		set_overlay(interactable.get_parent(), get_highlight_material() if highlighted else null)


## Macht aus einem Modell eine reine Vorschau: keine Kollision, kein eigenes Licht; Schatten nur mit with_shadows
## (die Möbel-Vorschau wirft seit der Design-Runde echte Schatten und steht so sichtbar auf dem Boden).
static func make_preview_only(root: Node, with_shadows: bool = false) -> void:
	var nodes: Array[Node] = root.find_children("*", "", true, false)
	nodes.append(root)
	for node in nodes:
		if node is CollisionObject3D:
			node.collision_layer = 0
			node.collision_mask = 0
		if node is Interactable:
			node.is_enabled = false
		if node is Light3D or node is GPUParticles3D:
			node.visible = false
		if node is GeometryInstance3D and not with_shadows:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Umgebender Quader aller sichtbaren Teile, gemessen im Koordinatensystem von root.
static func get_local_aabb(root: Node3D) -> AABB:
	var result := AABB()
	var is_first := true
	for node in _geometry_nodes(root):
		if node is GPUParticles3D:
			continue
		var relative := Transform3D.IDENTITY
		var current: Node = node
		while current and current != root:
			if current is Node3D:
				relative = current.transform * relative
			current = current.get_parent()
		var box: AABB = relative * node.get_aabb()
		result = box if is_first else result.merge(box)
		is_first = false
	return result


## Verkleinert eine Kollisionsform etwas, damit Möbel, die sich nur berühren, nicht als
## Überschneidung zählen (z. B. eine Vase, die genau auf dem Tisch steht).
static func shrink_shape(shape: Shape3D, amount: float) -> Shape3D:
	if shape is BoxShape3D:
		var box := BoxShape3D.new()
		box.size = (shape.size - Vector3.ONE * amount * 2.0).max(Vector3.ONE * 0.01)
		return box
	if shape is CylinderShape3D:
		var cylinder := CylinderShape3D.new()
		cylinder.radius = maxf(shape.radius - amount, 0.01)
		cylinder.height = maxf(shape.height - amount * 2.0, 0.01)
		return cylinder
	if shape is SphereShape3D:
		var sphere := SphereShape3D.new()
		sphere.radius = maxf(shape.radius - amount, 0.01)
		return sphere
	if shape is CapsuleShape3D:
		var capsule := CapsuleShape3D.new()
		capsule.radius = maxf(shape.radius - amount, 0.01)
		capsule.height = maxf(shape.height - amount * 2.0, capsule.radius * 2.0)
		return capsule
	return shape


static func _geometry_nodes(root: Node) -> Array[GeometryInstance3D]:
	var result: Array[GeometryInstance3D] = []
	if root is GeometryInstance3D:
		result.append(root)
	for node in root.find_children("*", "GeometryInstance3D", true, false):
		result.append(node)
	return result


## Ergänzt eine Kollisions-Kiste in Größe des Modells (für .glb-Modelle ohne eigene Kollision).
static func _add_box_collision(root: Node3D) -> void:
	var bounds := get_local_aabb(root)
	if bounds.size == Vector3.ZERO:
		bounds = AABB(Vector3(-0.2, 0, -0.2), Vector3(0.4, 0.4, 0.4))
	var body := StaticBody3D.new()
	body.name = "Body"
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = bounds.size
	collision.shape = box
	collision.position = bounds.get_center()
	body.add_child(collision)
	root.add_child(body)


## Pinke Ersatz-Kiste, falls das Modell fehlt – so fällt der Fehler sofort auf.
static func _create_fallback_box(data: FurnitureData) -> Node3D:
	var root := Node3D.new()
	root.name = "MissingModel"
	var size := Vector3(data.footprint.x * _FALLBACK_CELL, 0.5, data.footprint.y * _FALLBACK_CELL)
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.9, 0.2, 0.7)
	mesh.material = material
	mesh_instance.mesh = mesh
	mesh_instance.position.y = size.y / 2.0
	root.add_child(mesh_instance)
	_add_box_collision(root)
	return root
