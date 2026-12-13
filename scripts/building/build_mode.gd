class_name BuildMode
extends Node
## Der Gestaltungsmodus: Möbel platzieren, verschieben, drehen, wegräumen,
## Wände streichen und Böden tauschen – alles in der Ego-Perspektive.
##
## Unten erscheint das Inventar (Inventory): nur Dinge, die mir gehören. Platzieren nimmt
## eins aus dem Inventar, Aufnehmen und Weglegen legen es wieder hinein.
##
## Öffnen und schließen mit Tab, schließen auch mit Esc. Seit Etappe 6b ist das Umsehen immer
## an die Maus gebunden (wie beim Herumlaufen), in der Bildmitte sitzt ein Punkt:
## - Rechtsklick nimmt das angeschaute Möbelstück auf (es wird sanft hervorgehoben),
## - Linksklick stellt das Gehaltene ab (bzw. streicht/belegt bei Wandfarben und Böden),
## - Mausrad dreht, Mausrad-Klick legt das Gehaltene weg (ins Inventar, nichts mehr ausgewählt).
## Auswählen geht über die Tasten Y/X (Kategorie) und C/V (Möbel) – das macht BuildUI und ruft
## select_furniture/select_surface/clear_selection. Nur solange der Filter offen ist (F,
## set_filter_open), ist der Mauszeiger frei; dann zählen Klicks nicht in der Welt.

## Wird gesendet, wenn der Gestaltungsmodus an- oder ausgeht.
signal active_changed(active: bool)
## Neuer Hinweistext für die Statuszeile.
signal status_changed(text: String, is_warning: bool)
## Einrasten an/aus.
signal grid_changed(enabled: bool)
## Das gewählte Katalog-Element hat sich geändert (null = nichts gewählt).
signal selection_changed(selected: Resource)
## Der Filter ist auf- oder zugegangen (nur dann ist der Mauszeiger frei).
signal filter_open_changed(open: bool)
## Symbol in der Bildmitte: "" = normaler Punkt, "roller" = Farbroller, "carpet" = Teppich.
signal cursor_icon_changed(icon: String)
## Mausrad bei leerer Hand (seit Testrunde 7b): BuildUI wählt das nächste/vorige Möbel der Leiste
signal item_step_requested(direction: int)
## Der gestaltete Raum hat gewechselt (drinnen ↔ draußen, seit „Draußen gestalten“).
signal room_changed(room: Room)

enum Tool { NONE, PLACE_NEW, MOVE, PAINT }

## Pfade zu Spielfigur und Raum (im Inspektor der Hauptszene eingetragen).
@export var player_path: NodePath
@export var room_path: NodePath
## Draußen vor der Bücherei (seit „Draußen gestalten“): zweiter Raum ohne Wände (Room.outdoor). Gestaltet wird immer der
## Raum, in dem ich gerade stehe – drinnen der Laden samt Hinterzimmer, sonst draußen.
@export var outdoor_room_path: NodePath

@onready var _player: Player = get_node(player_path)
@onready var _indoor_room: Room = get_node(room_path)
@onready var _outdoor_room: Room = get_node_or_null(outdoor_room_path) as Room
## Der Raum, der gerade gestaltet wird.
var _room: Room

var is_active: bool = false
var grid_enabled: bool = false
## Ist gerade der Filter offen? Dann ist der Mauszeiger frei (sonst immer gefangen).
var filter_open: bool = false

var _tool: Tool = Tool.NONE
var _selected_data: FurnitureData = null
## Farbvariante des gewählten Möbelstücks (jede Farbe ist ein eigener Inventar-Eintrag).
var _selected_variant: String = ""
var _selected_surface: SurfaceData = null
var _moving_item: PlacedFurniture = null
var _moving_extras: Array[PlacedFurniture] = []
## Ist das gerade verschobene Möbelstück fest verbaut (z. B. die Theke)? Dann zählt es nie
## zum Inventar und lässt sich nicht wegräumen.
var _moving_is_fixed: bool = false
## Drehung des Objekts relativ zur Blickrichtung (0 = Vorderseite zeigt zu mir).
var _rotation_offset: float = 0.0
var _hovered: PlacedFurniture = null

var _preview: FurniturePreview
var _grid: MeshInstance3D
var _grid_material: ShaderMaterial
## Raster je Raum (Room -> MeshInstance3D)
var _grids_by_room := {}

# Ergebnis der letzten Platzprüfung
var _placement_ok := false
var _placement_visible := false
var _placement_transform := Transform3D.IDENTITY
var _placement_support: PlacedFurniture = null
var _placement_on_floor := true
var _status_text := ""
# Streichen: Maustaste gehalten und zuletzt gestrichene Stelle (für Ziehen)
var _paint_held := false
var _last_painted := ""
var _cursor_icon := ""
var _flash_until_msec := 0


func _ready() -> void:
	grid_enabled = GameConfig.grid_enabled_at_start
	_room = _indoor_room
	_preview = FurniturePreview.new()
	_preview.name = "FurniturePreview"
	_preview.visible = false
	_room.add_child(_preview)
	_grid_material = ShaderMaterial.new()
	_grid_material.shader = load("res://assets/shaders/build_grid.gdshader")
	_grid_material.set_shader_parameter("cell_size", GameConfig.grid_cell_size)
	for room in get_rooms():
		_grids_by_room[room] = _create_grid(room)
	_grid = _grids_by_room[_room]
	Expansions.changed.connect(_on_expansion_changed)


## Eine Erweiterung ist dazugekommen (Story): die Raster um die neue Fläche ergänzen.
func _on_expansion_changed(_id: String) -> void:
	for room: Room in _grids_by_room:
		(_grids_by_room[room] as Node).queue_free()
		_grids_by_room[room] = _create_grid(room)
	_grid = _grids_by_room[_room]
	_update_grid_visibility()


## Der Raum, der gerade gestaltet wird.
func get_room() -> Room:
	return _room


## Alle Räume, die man gestalten kann (drinnen, Zuhause wie das Holzhäuschen im Garten, draußen).
func get_rooms() -> Array[Room]:
	var rooms: Array[Room] = [_indoor_room]
	rooms.append_array(_home_rooms())
	if _outdoor_room:
		rooms.append(_outdoor_room)
	return rooms


## Räume „Zuhause“ (Room.home, seit Etappe 8d: das Holzhäuschen im Garten).
func _home_rooms() -> Array[Room]:
	var rooms: Array[Room] = []
	for node in get_tree().get_nodes_in_group(Room.HOME_GROUP):
		if node is Room:
			rooms.append(node as Room)
	return rooms


## Der Raum an dieser Stelle: der Laden (mit Hinterzimmer) oder ein Zuhause, wenn ich darin stehe, sonst draußen.
func _room_at(point: Vector3) -> Room:
	var inner: Array[Room] = [_indoor_room]
	inner.append_array(_home_rooms())
	for room in inner:
		if room.is_inside_build_area(point):
			return room
	return _outdoor_room if _outdoor_room else _indoor_room


## Stehe ich draußen? (Nicht im Laden, im Hinterzimmer oder in einem Zuhause – auch auf der Treppe zählt als draußen.)
func is_outside() -> bool:
	return _outdoor_room != null and _room_at(_player.global_position) == _outdoor_room


## Wechselt zum Raum, in dem ich stehe. Ein aufgenommenes Möbelstück bleibt in seinem Raum (es wird dort zurückgestellt
## oder weggeräumt) – darum wird beim Umstellen nicht gewechselt.
func _follow_player_room() -> void:
	if _tool == Tool.MOVE:
		return
	var room := _room_at(_player.global_position)
	if room == _room:
		return
	_set_hovered(null)
	_grid.visible = false
	_room = room
	_preview.reparent(room, false)
	_grid = _grids_by_room[room]
	room_changed.emit(room)


## Farbe des gewählten Möbelstücks (leer = keine Auswahl oder Standardfarbe).
func get_selected_variant() -> String:
	return _selected_variant if _selected_data else ""


## Das gerade gewählte Inventar-Element (Möbel-Datenblatt, Oberfläche oder null).
func get_selected() -> Resource:
	if _selected_data:
		return _selected_data
	return _selected_surface


## Ist gerade nichts in der Hand (keine Blaupause)?
func has_nothing_in_hand() -> bool:
	return is_active and _tool == Tool.NONE


## Wird gerade ein platziertes Möbelstück umgestellt (aufgenommen)?
func is_moving() -> bool:
	return _tool == Tool.MOVE


# --- Eingabe ---

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_build_mode"):
		# Ist gerade etwas anderes offen (z. B. der Shop), bleibt der Gestaltungsmodus zu
		if not is_active and MenuStack.has_open():
			return
		if not is_active and is_outside() and not Expansions.outdoor_open():
			# Story: draußen gehört einem noch kein Platz zum Gestalten (Frau Lindemann bietet ihn später an)
			Notice.post(self, "Draußen gibt es noch nichts zu gestalten")
			get_viewport().set_input_as_handled()
			return
		set_active(not is_active)
		get_viewport().set_input_as_handled()
		return
	if not is_active or filter_open:
		return  # Bei offenem Filter gehören die Klicks dem Filter

	# Umschalt + Mausrad wählt das nächste/vorige Möbel (seit dem Nachtest der Überarbeitung; vorher wählte das Mausrad
	# allein, wenn nichts in der Hand war – das fühlte sich komisch an). Das Mausrad allein dreht nur noch.
	var wheel := event as InputEventMouseButton
	if wheel and wheel.pressed and wheel.shift_pressed \
			and wheel.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		item_step_requested.emit(1 if wheel.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
	elif event.is_action_pressed("build_toggle_grid"):
		_set_grid_enabled(not grid_enabled)
	elif event.is_action_pressed("build_rotate"):
		if _tool != Tool.NONE:
			_rotate(1.0)
	elif event.is_action_pressed("build_rotate_back"):
		if _tool != Tool.NONE:
			_rotate(-1.0)
	elif event.is_action_pressed("build_place"):
		_on_primary_click()
	elif event.is_action_released("build_place"):
		_paint_held = false
	elif event.is_action_pressed("build_pick"):
		_pick_up_target()
	elif event.is_action_pressed("build_drop"):
		drop_selection()
	else:
		return
	get_viewport().set_input_as_handled()


func _physics_process(_delta: float) -> void:
	if not is_active:
		return
	_follow_player_room()
	match _tool:
		Tool.NONE:
			_update_hover()
		Tool.PLACE_NEW, Tool.MOVE:
			_update_placement()
		Tool.PAINT:
			_update_paint()


# --- Öffnen und Schließen ---

func set_active(active: bool) -> void:
	if active == is_active:
		return
	is_active = active
	_player.interaction_enabled = not active
	if active:
		if _player.is_seated():
			_player.stand_up()  # Zum Gestalten erst aufstehen
		_follow_player_room()
		# Offene Türen bleiben offen, damit man weiter hinein- und hinausgehen kann
		MenuStack.open(self)
		_set_status("")
	else:
		set_filter_open(false)
		MenuStack.close(self)
		_cancel_tool()
		_set_hovered(null)
		SaveManager.request_save()
	_apply_mouse_mode()
	_update_grid_visibility()
	# To-do-Zettel: Gestaltungsmodus geöffnet bzw. (danach) wieder geschlossen
	if active:
		Tutorial.report("build_open")
	elif Tutorial.is_done("build_open"):
		Tutorial.report("build_close")
	active_changed.emit(active)


## Esc: Gestaltungsmodus schließen (wird vom MenuStack aufgerufen).
## Was gerade in der Hand ist, wird zurückgelegt.
func close_from_escape() -> void:
	set_active(false)


## Nach dem Pausenmenü: passenden Mauszustand wiederherstellen.
func restore_mouse_mode() -> void:
	_apply_mouse_mode()


## Filter auf oder zu (BuildUI, Taste F). Nur bei offenem Filter ist der Mauszeiger frei.
func set_filter_open(open: bool) -> void:
	if open == filter_open:
		return
	filter_open = open and is_active
	_paint_held = false
	if filter_open:
		_set_hovered(null)
	_apply_mouse_mode()
	filter_open_changed.emit(filter_open)


## Mauszeiger nur bei offenem Filter frei, sonst gefangen (Umsehen mit der Maus).
func _apply_mouse_mode() -> void:
	if is_active and filter_open:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Wird von der Inventar-Leiste aufgerufen (variant = Farbe, leer = Standardfarbe).
func select_furniture(data: FurnitureData, variant: String = "") -> void:
	_cancel_tool()
	if Inventory.get_count(data.get_id(), variant) <= 0:
		_flash_status("%s: keins mehr im Inventar." % data.display_name)
		return
	_selected_data = data
	_selected_variant = data.resolve_variant(variant)
	_tool = Tool.PLACE_NEW
	_rotation_offset = 0.0  # Vorderseite zeigt zu mir
	_preview.setup(data)
	_enter_placing_state()
	Tutorial.report("build_selected")
	selection_changed.emit(data)


## Wird von der Inventar-Leiste aufgerufen.
func select_surface(surface: SurfaceData) -> void:
	_cancel_tool()
	_selected_surface = surface
	_tool = Tool.PAINT
	_enter_placing_state()
	selection_changed.emit(surface)


## „Nichts ausgewählt“ (C/V über das Ende hinaus, Kategorie gewechselt): keine Blaupause mehr.
## Ein aufgenommenes Möbelstück geht dabei an seinen alten Platz zurück.
func clear_selection() -> void:
	_cancel_tool()


func _enter_placing_state() -> void:
	_set_hovered(null)


# --- Aktionen ---

func _on_primary_click() -> void:
	match _tool:
		Tool.PLACE_NEW:
			if _placement_ok and Inventory.take_furniture(_selected_data.get_id(), 1, _selected_variant):
				var placed := _room.add_furniture(_selected_data, _placement_transform, _placement_support, _selected_variant)
				BuildFeedback.furniture_placed(placed, [], true)
				Tutorial.report("furniture_placed")
				var verb := "aufgehängt" if _selected_data.is_hanging() else "aufgestellt"
				_flash_status("%s %s." % [_selected_data.display_name, verb])
				# Ist noch eins im Inventar, bleibt es in der Hand (gleiche Drehung) – sonst nichts mehr
				if Inventory.get_count(_selected_data.get_id(), _selected_variant) <= 0:
					_clear_tool()
		Tool.MOVE:
			if _placement_ok:
				if not _moving_is_fixed:
					Inventory.take_furniture(_moving_item.data.get_id(), 1, _moving_item.variant)  # aus der Hand wieder in den Raum
				_room.move_furniture(_moving_item, _placement_transform, _placement_support)
				_flash_status("%s umgestellt." % _moving_item.data.display_name)
				var moved := _moving_item
				var extras := _moving_extras.duplicate()
				_finish_move()
				BuildFeedback.furniture_placed(moved, extras, false)
		Tool.PAINT:
			_paint_held = true
			_last_painted = ""
			_paint_at_target(Input.is_action_pressed("build_paint_all"))


## Rechtsklick: das angeschaute Möbelstück aufnehmen. Was ich gerade halte, gebe ich dafür ab:
## Neues aus dem Inventar bleibt im Inventar, ein aufgenommenes Möbelstück geht an seinen alten
## Platz zurück.
func _pick_up_target() -> void:
	var item := _find_target_item()
	if item == null:
		return
	if _is_on_open_door(item):
		_flash_status("%s hängt an der offenen Tür." % item.data.display_name)
		return
	_cancel_tool()
	BuildFeedback.furniture_picked(item)
	_pick_up(item)


## Mausrad-Klick: das Gehaltene weglegen – Neues bleibt im Inventar, ein aufgenommenes
## Möbelstück kommt ins Inventar (samt allem, was darauf steht). Danach ist nichts ausgewählt.
func drop_selection() -> void:
	match _tool:
		Tool.MOVE:
			if _moving_is_fixed:
				# Feste Möbel (z. B. die Theke) gehen nie ins Inventar – zurück an ihren Platz
				var fixed_name := _moving_item.data.display_name
				_cancel_tool()
				_flash_status("%s gehört fest zum Laden – wieder an ihrem Platz." % fixed_name)
				return
			# Das Möbelstück selbst zählt schon zum Inventar (seit dem Aufnehmen)
			var item := _moving_item
			_moving_item = null
			_moving_extras.clear()
			_store_in_inventory(item, false)
			_clear_tool()
		Tool.PLACE_NEW, Tool.PAINT:
			var held := _selected_data.display_name if _selected_data else _selected_surface.display_name
			_clear_tool()
			_flash_status("%s weggelegt." % held)


## Hebt ein platziertes Möbelstück auf, um es neu zu platzieren.
## In der Hand zählt es zum Inventar (die Anzahl steigt um eins).
func _pick_up(item: PlacedFurniture) -> void:
	_set_hovered(null)
	# Feste Möbel (z. B. die Theke) lassen sich verschieben, kommen dabei aber nie ins Inventar
	_moving_is_fixed = item.data.is_fixed
	if not _moving_is_fixed:
		Inventory.add_furniture(item.data.get_id(), 1, item.variant)
	_moving_item = item
	_moving_extras = _room.get_dependents(item)
	var extras: Array[Dictionary] = []
	var inverse := item.global_transform.affine_inverse()
	for extra in _moving_extras:
		extras.append({"data": extra.data, "variant": extra.variant, "transform": inverse * extra.global_transform})
	for piece: PlacedFurniture in [item] + _moving_extras:
		piece.set_collision_enabled(false)
		piece.visible = false
	# Bücher, die darauf liegen, verschwinden solange (sie wandern beim Abstellen mit)
	_room.loose_books.set_hidden_on(_room.get_uids(item, _moving_extras), true)
	# Die bisherige Ausrichtung bleibt relativ zu meinem Blick erhalten
	_rotation_offset = rad_to_deg(item.rotation.y) - _player_yaw_degrees()
	_preview.setup(item.data, extras)
	_preview.show_contents_of(item)  # z. B. die Bücher im Regal wandern sichtbar mit
	_tool = Tool.MOVE
	_enter_placing_state()
	selection_changed.emit(null)


## Stellt ein aufgehobenes Möbelstück wieder sichtbar hin.
func _finish_move() -> void:
	for piece_any in [_moving_item] + _moving_extras:
		# erst prüfen, dann typisieren (ein gelöschtes Objekt in „piece: PlacedFurniture“ hält Godot 4.6 an)
		var piece: PlacedFurniture = piece_any if is_instance_valid(piece_any) else null
		if is_instance_valid(piece):
			piece.set_collision_enabled(true)
			piece.visible = true
	if is_instance_valid(_moving_item):
		_room.loose_books.set_hidden_on(_room.get_uids(_moving_item, _moving_extras), false)
	_moving_item = null
	_moving_extras.clear()
	_clear_tool()


## Rechtsklick/Esc: Auswahl aufheben bzw. aufgehobenes Möbelstück an den alten Platz zurück.
func _cancel_tool() -> void:
	if _tool == Tool.MOVE:
		# Zurück an den alten Platz (die Position wurde nicht geändert) – also wieder aus
		# dem Inventar heraus (feste Möbel lagen nie im Inventar)
		if not _moving_is_fixed:
			Inventory.take_furniture(_moving_item.data.get_id(), 1, _moving_item.variant)
		_finish_move()
	elif _tool != Tool.NONE:
		_clear_tool()


## Nichts mehr in der Hand.
func _clear_tool() -> void:
	_tool = Tool.NONE
	_paint_held = false
	_moving_is_fixed = false
	_set_cursor_icon("")
	_selected_data = null
	_selected_variant = ""
	_selected_surface = null
	_preview.clear()
	_preview.visible = false
	_placement_visible = false
	_update_grid_visibility()
	selection_changed.emit(null)


## Räumt ein Möbelstück und alles, was darauf steht, ins Inventar.
func _store_in_inventory(item: PlacedFurniture, include_item: bool) -> void:
	var dependents := _room.get_dependents(item)
	if include_item:
		Inventory.add_furniture(item.data.get_id(), 1, item.variant)
	for dependent in dependents:
		Inventory.add_furniture(dependent.data.get_id(), 1, dependent.variant)
	var text := "%s ins Inventar gelegt." % item.data.display_name
	if not dependents.is_empty():
		var parts := "1 Teil" if dependents.size() == 1 else "%d Teile" % dependents.size()
		text = "%s und %s darauf ins Inventar gelegt." % [item.data.display_name, parts]
	_room.remove_furniture(item)
	_flash_status(text)


func _rotate(direction: float) -> void:
	if _tool != Tool.PLACE_NEW and _tool != Tool.MOVE:
		return
	if _preview.data and _preview.data.is_wall_mounted():
		return  # An Wand oder Tür richtet es sich nach der Fläche aus
	var step := GameConfig.rotation_step_grid if grid_enabled else GameConfig.rotation_step_free
	_rotation_offset = fposmod(_rotation_offset + step * direction, 360.0)


func _set_grid_enabled(enabled: bool) -> void:
	grid_enabled = enabled
	_update_grid_visibility()
	grid_changed.emit(enabled)
	_flash_status("Einrasten an" if enabled else "Einrasten aus")


# --- Zeigen und Prüfen ---

## Nichts in der Hand: das Möbelstück in der Bildmitte sanft hervorheben (Rechtsklick nimmt es auf).
func _update_hover() -> void:
	var item: PlacedFurniture = null if filter_open else _find_target_item()
	if item and _is_on_open_door(item):
		_set_hovered(null)
		_set_status("%s – hängt an der offenen Tür" % item.data.display_name)
		return
	_set_hovered(item)
	_set_status(item.data.display_name if item else "")


## Das platzierte Möbelstück in der Bildmitte (oder null).
func _find_target_item() -> PlacedFurniture:
	var hit := _ray_from_camera(FurnitureUtils.WORLD_LAYER_BIT | FurnitureUtils.FURNITURE_LAYER_BIT)
	if hit.is_empty():
		return null
	return FurnitureUtils.find_placed_furniture(hit.collider)


func _set_hovered(item: PlacedFurniture) -> void:
	if item == _hovered:
		return
	if is_instance_valid(_hovered):
		_hovered.set_highlighted(false)
	_hovered = item
	if _hovered:
		_hovered.set_highlighted(true, true)


## Texte und Symbole je Art der Oberfläche
const _PAINT_TEXTS := {
	SurfaceData.Kind.WALL: {"icon": "roller", "one": "Wandabschnitt streichen", "all": "ganze Wand", "where": "eine Wand"},
	SurfaceData.Kind.FLOOR: {"icon": "carpet", "one": "Bodenabschnitt belegen", "all": "Fläche füllen", "where": "den Boden"},
	SurfaceData.Kind.CEILING: {"icon": "ceiling", "one": "Deckenabschnitt gestalten", "all": "Fläche füllen", "where": "die Decke"},
}


## Gestalten: Ziel suchen, Symbol zeigen und beim Ziehen mit gedrückter Maustaste weitermachen.
func _update_paint() -> void:
	var target := _find_paint_target()
	var texts: Dictionary = _PAINT_TEXTS[_selected_surface.kind]
	_set_cursor_icon("" if target.is_empty() else texts.icon)
	if _paint_held and not target.is_empty():
		_paint_at_target(false)
	if target.is_empty():
		_set_status("%s – %s anschauen" % [_selected_surface.display_name, texts.where])
	else:
		_set_status(_selected_surface.display_name)


## Wohin zeige ich? Ergebnis: { "wall": …, "index": … } bei Wänden, { "cell": … } bei
## Boden und Decke – leer, wenn dort nichts Passendes ist oder es zu weit weg ist.
func _find_paint_target() -> Dictionary:
	var hit := _ray_from_camera(FurnitureUtils.WORLD_LAYER_BIT | FurnitureUtils.FURNITURE_LAYER_BIT, GameConfig.paint_reach)
	if hit.is_empty():
		return {}
	match _selected_surface.kind:
		SurfaceData.Kind.WALL:
			if absf(hit.normal.y) > 0.5:
				return {}
			var found := _room.find_wall_segment(hit.position)
			if not found.is_empty():
				found["point"] = hit.position
			return found
		SurfaceData.Kind.FLOOR:
			if hit.normal.y < 0.7:
				return {}
		SurfaceData.Kind.CEILING:
			if hit.normal.y > -0.7:
				return {}
	var cell := _room.find_grid_cell(_selected_surface.kind, hit.position)
	return {} if cell < 0 else {"cell": cell, "point": hit.position}


## Gestaltet die Stelle, auf die ich schaue. whole = ganze Wand bzw. bei Boden und Decke
## das Füllwerkzeug (alle zusammenhängenden Abschnitte mit gleichem Belag).
func _paint_at_target(whole: bool) -> void:
	var target := _find_paint_target()
	if target.is_empty():
		return
	var key := str(target.get("wall", "grid")) + ":" + str(target.get("index", target.get("cell")))
	if key == _last_painted:
		return  # diese Stelle wurde gerade schon gestaltet
	_last_painted = key
	var point: Vector3 = target.get("point", Vector3.ZERO)
	if target.has("wall"):
		var wall: PaintableWall = target.wall
		# Rückmeldung (seit der großen Überarbeitung): die neue Farbe breitet sich von der Pinselstelle aus
		var indices: Array[int] = []
		if whole:
			for i in wall.get_segment_count():
				indices.append(i)
		else:
			indices.append(target.index)
		var before := {}
		for i in indices:
			if wall.segment_ids[i] != _selected_surface.get_id():
				before[i] = Catalog.get_surface(wall.segment_ids[i])
		if whole:
			_room.paint_wall(wall, _selected_surface)
			_paint_held = false
		else:
			_room.paint_wall_segment(wall, target.index, _selected_surface)
		for i: int in before:
			var old_surface: SurfaceData = before[i]
			if old_surface:
				BuildFeedback.paint_wipe(wall.get_segment_parts(i), old_surface.material, point, whole)
		if not before.is_empty():
			BuildFeedback.painted(_room, point, _selected_surface, whole)
	else:
		var changed: bool = _room.grid_cell_surface(_selected_surface.kind, target.cell) != _selected_surface.get_id()
		if whole:
			_room.fill_grid(target.cell, _selected_surface)
			_paint_held = false
		else:
			_room.paint_grid_cell(target.cell, _selected_surface)
		if changed:
			BuildFeedback.painted(_room, point, _selected_surface, whole)


func _set_cursor_icon(icon: String) -> void:
	if icon != _cursor_icon:
		_cursor_icon = icon
		cursor_icon_changed.emit(icon)


## Drehung in der Welt (Grad): Blickrichtung + eigene Drehung, beim Einrasten in 15°-Schritten.
func _placement_yaw_degrees() -> float:
	var yaw := _player_yaw_degrees() + _rotation_offset
	if grid_enabled:
		yaw = snappedf(yaw, GameConfig.rotation_step_grid)
	return fposmod(yaw, 360.0)


func _player_yaw_degrees() -> float:
	return rad_to_deg(_player.rotation.y)


## Berechnet, wo die Vorschau steht und ob das Möbelstück dort passt.
func _update_placement() -> void:
	var data := _preview.data
	_placement_visible = false
	_placement_ok = false
	_placement_support = null
	_placement_on_floor = false
	# Draußen nur Dinge aus der Abteilung „Draußen“ (kein Sofa auf dem Gehweg)
	if _room.outdoor and not data.is_outdoor():
		_preview.visible = false
		_update_grid_visibility()
		_set_status("%s – draußen nur Sachen aus „Draußen“" % data.display_name, true)
		return

	# Ablageflächen sind nur für Dinge sichtbar, die darauf stehen dürfen
	var mask := FurnitureUtils.WORLD_LAYER_BIT | FurnitureUtils.FURNITURE_LAYER_BIT
	if data.allows(FurnitureData.PLACE_SURFACE):
		mask |= FurnitureUtils.SURFACE_LAYER_BIT
	var hit := _ray_from_camera(mask)

	var problem := ""
	var hang_kind := Room.HangKind.NONE
	if not hit.is_empty():
		hang_kind = _room.get_hang_kind(hit.collider)
	if data.allows(FurnitureData.PLACE_WINDOW):
		# Vorhänge und Gardinen: nur an Schaufenstern, passend zu ihrer Form (seit Etappe 6c)
		var window := _window_of(hit.collider) if not hit.is_empty() else null
		if window == null:
			_preview.visible = false
			_update_grid_visibility()
			_set_status("%s – ein Fenster anschauen" % data.display_name, true)
			return
		problem = _place_on_window(window)
	elif not hit.is_empty() and hang_kind == Room.HangKind.CEILING and data.allows(hang_kind) \
			and hit.normal.y < -0.5:
		problem = _place_on_ceiling(hit)
	elif not hit.is_empty() and hang_kind != Room.HangKind.NONE and data.allows(hang_kind) \
			and absf(hit.normal.y) < 0.5:
		problem = _place_on_wall(hit, hang_kind == Room.HangKind.DOOR)
		if hang_kind == Room.HangKind.DOOR and _door_is_open(hit.collider):
			problem = "Die Tür ist offen – an eine offene Tür hängt man nichts."
	elif not hit.is_empty() and hit.normal.y > -0.5 and \
			(data.allows(FurnitureData.PLACE_FLOOR) or data.allows(FurnitureData.PLACE_SURFACE)):
		problem = _place_standing(hit)
	else:
		_preview.visible = false
		_update_grid_visibility()
		var where := "den Boden oder eine Ablage"
		if data.allows(FurnitureData.PLACE_CEILING):
			where = "die Decke"
		elif data.allows(FurnitureData.PLACE_WALL):
			where = "eine Wand"
		elif data.allows(FurnitureData.PLACE_DOOR):
			where = "die Tür"
		_set_status("%s – %s anschauen" % [data.display_name, where], true)
		return

	_placement_visible = true
	_preview.global_transform = _placement_transform
	_preview.visible = true
	_placement_ok = problem.is_empty()
	_preview.set_valid(_placement_ok)
	_update_grid_visibility()

	if _placement_ok:
		# Nur der Name (die Tasten stehen in der Tastenhilfe rechts)
		var name_text := data.display_name
		if _tool == Tool.PLACE_NEW:
			name_text += " ×%d" % Inventory.get_count(data.get_id(), _selected_variant)
		_set_status(name_text)
	else:
		_set_status("%s – %s" % [data.display_name, problem], true)


## Stehende Dinge: auf dem Boden oder auf einer Ablagefläche.
## Setzt _placement_transform und liefert einen Grund, falls es nicht passt.
func _place_standing(hit: Dictionary) -> String:
	var data := _preview.data
	var yaw := _placement_yaw_degrees()
	var point: Vector3 = hit.position
	var normal: Vector3 = hit.normal

	# Zeigt man auf eine Wand oder eine Möbelseite, rückt die Vorschau davor
	if absf(normal.y) < 0.5:
		var half := _rotated_half_size(data, yaw)
		var flat := Vector3(normal.x, 0.0, normal.z).normalized()
		var reach := absf(flat.x) * half.x + absf(flat.z) * half.y
		point += flat * (reach + 0.01)

	# Von oben nach unten schauen: Worauf würde es stehen?
	var start_height: float = hit.position.y + 0.1
	var ground := _find_ground(point, start_height, data)
	# Auf dem Boden rastet es ein (wenn Einrasten an ist). Auf Ablagen nicht,
	# denn deren Fächer passen selten genau zum Raster des Raums.
	if grid_enabled and not ground.get("collider") is PlacementSurface:
		point = _snap_to_grid(point, data, yaw)
		ground = _find_ground(point, start_height, data)

	var surface_normal := Vector3.UP
	point.y = _room.floor_height
	var on_surface := false
	if not ground.is_empty():
		surface_normal = ground.normal
		if ground.collider is PlacementSurface:
			on_surface = true
			point.y = (ground.collider as PlacementSurface).get_surface_height()
			_placement_support = FurnitureUtils.find_placed_furniture(ground.collider)
		else:
			point.y = ground.position.y
	_placement_on_floor = not on_surface
	_placement_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), point)
	# feste Ablageflächen draußen (Seiten der Eingangstreppe): gehören zum Raum, auch außerhalb seiner Fläche
	var zone := on_surface and _room.accepts_surface(ground.collider)

	if not _room.is_inside_build_area(point) and not zone and hit.collider is Node \
			and (hit.collider as Node).is_in_group(Room.PASS_THROUGH_GROUP):
		return "Die Mitte der Treppe bleibt frei (Weg zur Tür) – an den Seiten geht es."
	if not _room.is_inside_build_area(point) and not zone:
		return _room.build_refusal(point)
	if not on_surface and not data.allows(FurnitureData.PLACE_FLOOR):
		return "Das gehört auf eine Ablage (Tisch, Regal, Sessel, Fensterbank)."
	if surface_normal.y < 0.7:
		return "Hier steht es nicht gerade."
	if on_surface and BookShelf.is_bookend(data):
		# Buchstützen rücken im Regalfach bündig an den Bücherblock heran
		var shelf := BookShelf.find_for_surface(ground.collider)
		if shelf:
			_preview.global_transform = _placement_transform
			_placement_transform.origin += shelf.bookend_snap_offset(ground.collider, _preview.get_world_corners())
	if on_surface:
		var problem := _check_surface_fit(ground.collider as PlacementSurface)
		if problem.is_empty() and zone:
			problem = _check_zone_fit(ground.collider as PlacementSurface)
		if not problem.is_empty():
			return problem
	return _find_overlap(Vector3.UP, true, zone)


## Auf einer Stufe der Treppe muss es ganz auf die Stufe passen (sonst steckt es in der nächsten Stufe oder hängt über).
func _check_zone_fit(surface: PlacementSurface) -> String:
	var shape := surface.get_child(0) as CollisionShape3D
	var box := shape.shape as BoxShape3D if shape else null
	if box == null:
		return ""
	_preview.global_transform = _placement_transform
	var half := box.size / 2.0 + Vector3(0.02, 0.0, 0.02)
	for corner in _preview.get_world_corners():
		var local := surface.to_local(corner)
		if absf(local.x) > half.x or absf(local.z) > half.z:
			return "Passt nicht ganz auf die Stufe."
	return ""


## Passt es auf diese Ablage? Prüft die Höhe (z. B. bis zum nächsten Regalbrett) und im
## Bücherregal, ob dort Bücher stehen (Deko nur auf freie Stellen).
func _check_surface_fit(surface: PlacementSurface) -> String:
	_preview.global_transform = _placement_transform
	var corners := _preview.get_world_corners()
	if surface.max_height > 0.0:
		var top := -INF
		for corner in corners:
			top = maxf(top, corner.y)
		if top - surface.get_surface_height() > surface.max_height + 0.002:
			return "Zu hoch für dieses Fach."
	var shelf := BookShelf.find_for_surface(surface)
	if shelf and not shelf.is_free_for_deco(surface, corners, BookShelf.deco_margin(_preview.data)):
		return "Hier stehen Bücher."
	return ""


## Hängende Dinge: an der Wand oder an der Tür. Die Rückseite liegt an der Fläche.
func _place_on_wall(hit: Dictionary, on_door := false) -> String:
	var normal: Vector3 = Vector3(hit.normal.x, 0.0, hit.normal.z).normalized()
	var point: Vector3 = hit.position
	if on_door:
		# Türkranz & Co. (seit Etappe 6f): rastet an jeder Tür fest ein – waagerecht in der Mitte des Türblatts,
		# in fester Höhe, auf der Seite, auf die man schaut (auch vor Glas) – springt also nicht mehr mit dem Blick
		var leaf := hit.collider as Node3D
		var up := leaf.global_basis.y.normalized()
		var bottom := leaf.global_position - up * (FacadeLayout.LEAF_H / 2.0)
		point = bottom + up * GameConfig.door_hang_height
		point += normal * (hit.position - point).dot(normal)
	elif grid_enabled:
		var cell := GameConfig.grid_cell_size
		point.y = snappedf(point.y, cell)
		# entlang der Wand einrasten
		if absf(normal.x) > absf(normal.z):
			point.z = snappedf(point.z, cell)
		else:
			point.x = snappedf(point.x, cell)
	point += normal * 0.002
	var yaw := atan2(normal.x, normal.z)
	_placement_transform = Transform3D(Basis(Vector3.UP, yaw), point)
	_placement_on_floor = false
	# Vor der Eingangstür darf etwas hängen – die Sperrzone gilt nur für den Boden
	return _find_overlap(normal, false)


## Das Schaufenster, zu dem ein getroffener Körper gehört (Bank, Glas, Rahmen) – oder null.
func _window_of(collider: Object) -> ShopWindow:
	var node := collider as Node
	while node:
		if node is ShopWindow:
			return node as ShopWindow
		node = node.get_parent()
	return null


## Vorhang an ein Schaufenster: Ursprung Mitte unten an der Innenseite der Wand, +Z in den Raum.
func _place_on_window(window: ShopWindow) -> String:
	var segment := "front" if window.name.contains("Front") else "left"
	var opening: Dictionary = {}
	for o: Dictionary in FacadeLayout.openings(FacadeDesign.config):
		if o.id == "shop_" + segment:
			opening = o
	if opening.is_empty():
		return "Hier ist kein Fenster."
	var frame := _room.global_transform * FacadeLayout.opening_frame(opening)
	var origin := frame * Vector3(0.0, 0.0, -FacadeLayout.WALL_THICKNESS)
	var basis := Basis(-frame.basis.x, frame.basis.y, -frame.basis.z).orthonormalized()
	_placement_transform = Transform3D(basis, origin)
	_placement_on_floor = false
	for item in _room.get_placed_furniture():
		if item == _moving_item or item.data == null or not item.data.allows(FurnitureData.PLACE_WINDOW):
			continue
		if item.global_position.distance_to(origin) < 0.15:
			return "Hier hängt schon ein Vorhang."
	return ""


## Deckenlampen: Der Aufhängepunkt (Ursprung) liegt an der Decke, die Lampe hängt nach unten.
## Drehen mit dem Mausrad geht wie bei stehenden Möbeln.
func _place_on_ceiling(hit: Dictionary) -> String:
	var point: Vector3 = hit.position
	if grid_enabled:
		var cell := GameConfig.grid_cell_size
		point.x = snappedf(point.x, cell)
		point.z = snappedf(point.z, cell)
	point.y -= 0.002
	_placement_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(_placement_yaw_degrees())), point)
	_placement_on_floor = false
	if not _room.is_inside_build_area(point):
		return "Das muss im Raum hängen."
	return _find_overlap(Vector3.DOWN, false)


## Hängt dieses Möbelstück an einer offenen Tür (schwingt mit)? Dann bleibt es, wo es ist.
func _is_on_open_door(item: PlacedFurniture) -> bool:
	for door in get_tree().get_nodes_in_group("doors"):
		if door.has_method("is_swinging") and door.is_swinging(item):
			return true
	return false


## Ist das Türblatt "collider" gerade offen (oder noch nicht ganz zu)?
func _door_is_open(collider: Object) -> bool:
	for door in get_tree().get_nodes_in_group("doors"):
		if door.has_method("is_leaf") and door.is_leaf(collider):
			return door.is_ajar()
	return false


## Prüft, ob die Vorschau etwas anderes berührt (leer = frei).
## lift: in diese Richtung wird etwas abgerückt, damit bloßes Anliegen erlaubt ist.
func _find_overlap(lift: Vector3, check_entrance: bool, pass_through: bool = false) -> String:
	var space := _player.get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	if pass_through:
		query.exclude = _pass_through_rids()
	query.collision_mask = FurnitureUtils.WORLD_LAYER_BIT | FurnitureUtils.PLAYER_LAYER_BIT \
		| FurnitureUtils.FURNITURE_LAYER_BIT
	# Teppiche liegen flach auf dem Boden: Sie dürfen unter Möbel und übereinander (Möbel stehen
	# ohnehin auf ihnen – die Prüfform ist um SHRINK kleiner als der Teppich dick ist)
	if _preview.data and _preview.data.subcategory == "rug":
		query.collision_mask &= ~FurnitureUtils.FURNITURE_LAYER_BIT
	if check_entrance:
		query.collision_mask |= FurnitureUtils.BUILD_BLOCKER_LAYER_BIT
	query.collide_with_areas = true
	_preview.global_transform = _placement_transform
	var shapes := _preview.get_shapes()
	for i in shapes.size():
		query.shape = _preview.get_shrunk_shape(i)
		query.transform = shapes[i].global_transform.translated(lift * FurniturePreview.SHRINK)
		for result in space.intersect_shape(query, 4):
			var other: Object = result.collider
			if other is Area3D:
				return str(other.get_meta("keep_clear_text", "Bitte den Eingang frei lassen."))
			if ReturnBox.is_part(other):
				return "Hier ist der Rückgabekasten."
			if other is Player:
				return "Du stehst im Weg – geh ein Stück zur Seite."
			if FurnitureUtils.find_placed_furniture(other):
				return "Hier ist schon etwas."
			return "Zu nah an der Wand."
		# Ausgelegte Bücher haben keine Kollision – sie werden extra geprüft, mit der echten Form
		# (nicht verkleinert und angehoben: sonst rutscht ein dünnes Buch am Boden darunter durch)
		if _room.loose_books and _room.loose_books.overlaps_shape(shapes[i].shape, shapes[i].global_transform, 0.003):
			return "Hier liegen Bücher."
	return ""


## Schaut senkrecht nach unten: Worauf würde das Ding hier stehen?
## Ablageflächen zählen nur für Dinge, die dort stehen dürfen.
func _find_ground(point: Vector3, start_height: float, data: FurnitureData) -> Dictionary:
	var mask := FurnitureUtils.WORLD_LAYER_BIT
	if data.allows(FurnitureData.PLACE_SURFACE):
		mask |= FurnitureUtils.SURFACE_LAYER_BIT
	var from := Vector3(point.x, start_height, point.z)
	# Dinge für Ablagen sehen durch die Lauf-Rampe der Treppe hindurch auf die Stufen
	# (kein „… if … else []“: eine leere Liste ohne Typ passt nicht in Array[RID])
	var skip: Array[RID] = []
	if data.allows(FurnitureData.PLACE_SURFACE):
		skip = _pass_through_rids()
	return _ray(from, Vector3(point.x, _room.floor_height - 1.0, point.z), mask, skip)


## Kollisionen, durch die man beim Aufstellen auf festen Draußen-Flächen hindurchschaut (Room.PASS_THROUGH_GROUP).
func _pass_through_rids() -> Array[RID]:
	var rids: Array[RID] = []
	for node in get_tree().get_nodes_in_group(Room.PASS_THROUGH_GROUP):
		if node is CollisionObject3D:
			rids.append((node as CollisionObject3D).get_rid())
	return rids


# --- Raster ---

## Rastet die Position ein. Steht das Möbelstück gerade (Vielfaches von 90°), liegen
## seine Kanten genau auf Rasterlinien; bei schrägen Winkeln rastet nur die Mitte ein.
func _snap_to_grid(point: Vector3, data: FurnitureData, yaw: float) -> Vector3:
	var quarter := roundf(yaw / 90.0)
	if absf(yaw - quarter * 90.0) > 0.5:
		var cell := GameConfig.grid_cell_size
		return Vector3(snappedf(point.x, cell), point.y, snappedf(point.z, cell))
	var cells := data.footprint
	if int(quarter) % 2 == 1:
		cells = Vector2i(cells.y, cells.x)
	return Vector3(_snap_axis(point.x, cells.x), point.y, _snap_axis(point.z, cells.y))


## Halbe Grundfläche in Metern (x, z) nach dem Drehen.
func _rotated_half_size(data: FurnitureData, yaw: float) -> Vector2:
	var size := data.get_footprint_size()
	var angle := deg_to_rad(yaw)
	var c := absf(cos(angle))
	var s := absf(sin(angle))
	return Vector2(size.x * c + size.y * s, size.x * s + size.y * c) / 2.0


## Rastet einen Wert ein: Bei ungerader Feldzahl liegt die Mitte in einem Feld,
## bei gerader Feldzahl auf einer Rasterlinie – so liegen die Kanten immer auf Linien.
func _snap_axis(value: float, cells: int) -> float:
	var cell := GameConfig.grid_cell_size
	if cells % 2 == 1:
		return (floorf(value / cell) + 0.5) * cell
	return roundf(value / cell) * cell


func _create_grid(room: Room) -> MeshInstance3D:
	var area := room.build_area
	var plane := PlaneMesh.new()
	plane.size = area.size
	var grid := MeshInstance3D.new()
	grid.name = "BuildGrid"
	grid.mesh = plane
	grid.material_override = _grid_material
	grid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# draußen liegt der Gehweg etwas höher als floor_height an der Bordsteinkante – Raster knapp darüber
	grid.position = Vector3(area.get_center().x, room.floor_height + (0.03 if room.outdoor else 0.004), area.get_center().y)
	grid.visible = false
	room.add_child(grid)
	if room.outdoor and not Expansions.is_done("terrace"):
		plane.size = Vector2.ONE * 0.001   # Platz vor der Tür noch gesperrt (Story) – nur die Teile unten zeigen
	# gedrehte Flächen (Veranda des Holzhäuschens): eigenes Raster in ihrer Lage und Höhe
	for frame in room.extra_build_frames:
		if not Expansions.is_done("cottage"):
			break
		var turned := MeshInstance3D.new()
		var turned_plane := PlaneMesh.new()
		turned_plane.size = (frame.rect as Rect2).size
		turned.mesh = turned_plane
		turned.material_override = _grid_material
		turned.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		turned.transform = grid.transform.affine_inverse() * (frame.xform as Transform3D) * Transform3D(Basis(),
			Vector3((frame.rect as Rect2).get_center().x, 0.03, (frame.rect as Rect2).get_center().y))
		grid.add_child(turned)
	# weitere Flächen (Hinterzimmer, Streifen in der Gasse, Glasanbau auf seinem tieferen Boden, Garten) bekommen ihr eigenes Raster, es
	# zeigt sich mit dem Hauptraster
	var pieces: Array[Rect2] = []
	if not room.outdoor or Expansions.is_done("terrace"):
		pieces.append_array(room.extra_build_areas)
	if room.conservatory and Expansions.is_done("conservatory"):
		pieces.append_array(room.conservatory.build_rects())
	if Expansions.is_done("garden"):
		pieces.append_array(room.garden_grid_rects())   # Rasen im Garten (seit Zettel 04 der Oase)
	for extra in pieces:
		var piece := MeshInstance3D.new()
		var extra_plane := PlaneMesh.new()
		extra_plane.size = extra.size
		piece.mesh = extra_plane
		piece.material_override = _grid_material
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var drop := room.floor_offset(room.to_global(Vector3(extra.get_center().x, 0.0, extra.get_center().y)))
		piece.position = Vector3(extra.get_center().x - area.get_center().x, drop, extra.get_center().y - area.get_center().y)
		grid.add_child(piece)
	return grid


func _update_grid_visibility() -> void:
	var show := is_active and grid_enabled and _placement_visible and _placement_on_floor \
		and (_tool == Tool.PLACE_NEW or _tool == Tool.MOVE)
	_grid.visible = show
	if show:
		_grid_material.set_shader_parameter("focus_point", _placement_transform.origin)


# --- Hilfsfunktionen ---

func _ray_from_camera(mask: int, reach: float = GameConfig.build_reach) -> Dictionary:
	var camera := _player.camera
	var from := camera.global_position
	var to := from - camera.global_basis.z * reach
	return _ray(from, to, mask)


func _ray(from: Vector3, to: Vector3, mask: int, skip: Array[RID] = []) -> Dictionary:
	var exclude: Array[RID] = [_player.get_rid()]
	exclude.append_array(skip)
	var query := PhysicsRayQueryParameters3D.create(from, to, mask, exclude)
	# Ablageflächen sind Area3D-Knoten und werden nur so gefunden
	query.collide_with_areas = (mask & FurnitureUtils.SURFACE_LAYER_BIT) != 0
	return _player.get_world_3d().direct_space_state.intersect_ray(query)


## Normale Statuszeile (wird laufend aktualisiert).
func _set_status(text: String, is_warning := false) -> void:
	if Time.get_ticks_msec() < _flash_until_msec or text == _status_text:
		return
	_status_text = text
	status_changed.emit(text, is_warning)


## Kurze Rückmeldung, die ein paar Sekunden stehen bleibt (z. B. "Sessel entfernt.").
func _flash_status(text: String) -> void:
	_flash_until_msec = 0
	_set_status(text)
	_flash_until_msec = Time.get_ticks_msec() + 2200
