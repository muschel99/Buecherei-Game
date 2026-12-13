class_name StoryPlaces
extends RefCounted
## Orte und Gesten für die Geschichte (StoryIntro, StoryVisits, StoryFestival): worauf die Kamera bei einem Satz mit „@blick“
## schaut und wie die Figur dabei darauf zeigt.

## Punkt in der Welt zu einem Wort aus den Textdateien (null = kein besonderer Ort, die Kamera bleibt auf der Figur).
static func focus(room: Room, look: String) -> Variant:
	var tree := room.get_tree()
	match look:
		"haus":
			return room.to_global(StreetLayout.door_center() + Vector3(0.0, 2.4, 0.0))
		"tuer":
			return room.to_global(StreetLayout.door_center() + Vector3(0.0, 1.2, 0.0))
		"theke":
			var counter := counter_of(tree)
			return counter.global_position + Vector3.UP * 0.85 if counter else null
		"tablet":
			var tablet := tree.get_first_node_in_group(ShopTablet.GROUP) as Node3D
			return tablet.global_position + Vector3.UP * 0.15 if tablet else null
		"kisten":
			var counter := counter_of(tree)
			return counter.global_position - counter.global_basis.z * 0.2 + Vector3.UP * 0.35 if counter else null
		"sessel":
			var chair := furniture(room, "armchair_velvet")
			return chair.global_position + Vector3.UP * 0.55 if chair else null
		"regal":
			var shelf := furniture(room, "deco_shelf_light")
			return shelf.global_position + Vector3.UP * 0.9 if shelf else null
		"hintertuer":
			return room.to_global(BackRoom.door_frame().origin + Vector3(-0.05, 1.1, 0.0))
		"durchgang":
			# der Bogen zum Glasanbau in der Rückwand
			return room.conservatory.passage_center() if room.conservatory else null
		"rueckgabe":
			# der Einwurf draußen an der Hauswand neben der Tür
			var box := ReturnBox.find(tree)
			var out := (room.global_basis * StreetLayout.door_outward()).normalized()
			return box.global_position + out * 0.25 + Vector3.UP * 0.95 if box else null
		"schild":
			var signs := room.find_children("*", "OpenSign", true, false)
			return (signs[0] as OpenSign).focus_point() if not signs.is_empty() else null
	return null


static func counter_of(tree: SceneTree) -> Node3D:
	return tree.get_first_node_in_group(Counter.GROUP) as Node3D


## Ein Möbelstück im Laden nach seinem Datenblatt (das erste, das dasteht).
static func furniture(room: Room, id: String) -> Node3D:
	for item: PlacedFurniture in room.find_children("*", "PlacedFurniture", true, false):
		if item.data and item.data.id == id:
			return item
	return null


## Schritte für ein Gespräch aus den Sätzen der Textdateien ([{text, look, answers?}] → [{text, focus?, answers?}]).
static func talk_steps(room: Room, lines: Array) -> Array:
	var steps: Array = []
	for line: Dictionary in lines:
		var step := {"text": String(line.text)}
		var point: Variant = focus(room, String(line.get("look", "")))
		if point != null:
			step.focus = point
		if line.has("answers"):
			step.answers = line.answers
		steps.append(step)
	return steps


## Bei Sätzen mit Blickpunkt dreht sich die Figur dorthin und zeigt darauf, sonst schaut sie die Spielfigur an.
static func gesture(agent: Passerby, life: StreetLife, player: Node3D, step: Dictionary) -> void:
	var target: Vector3 = step.focus if step.get("focus") is Vector3 else player.global_position
	var d := life.to_local2(target) - agent.pos
	if d.length() > 0.05:
		agent.get_action()["face"] = d.normalized()
	if step.get("focus") is Vector3 and agent._model and agent._model.has_method("play_clip"):
		agent._model.call("play_clip", &"point", 2.2)


## Ist die Spielfigur nah genug und ist freie Sicht (nicht durch eine Wand oder die geschlossene Tür hindurch)?
static func can_meet(agent: Passerby, player: Player, distance: float) -> bool:
	var eye := agent.talk_focus()
	var head := player.camera.global_position
	if head.distance_to(eye) > distance:
		return false
	var query := PhysicsRayQueryParameters3D.create(head, eye, 1)
	return player.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Wo eine Figur der Geschichte losgeht: auf dem Gehweg der Bücherei, möglichst nah (GameConfig.story_start_distances), aber nur
## dort, wo gerade niemand hinsieht und niemand steht – zur Not am Straßenende. {"pos", "face"} oder {} (gerade nirgends).
static func street_start(life: StreetLife, target: Vector2) -> Dictionary:
	var length := life.centerline.length()
	var lane: StreetRoute = life.sidewalks[1]
	var goal := lane.project(target).x
	var spots: Array[float] = []
	for distance: float in GameConfig.story_start_distances:
		var pair := [goal - distance, goal + distance]
		pair.shuffle()
		for s: float in pair:
			if s > 1.0 and s < length - 1.0:
				spots.append(s)
	var ends := [0.0, length]
	ends.shuffle()
	spots.append_array(ends)
	for s in spots:
		var pos := life.lane_point(1, s)
		if life.is_visible_spot(pos, 1.8, 0.7) or life.spot_crowded(pos) \
				or life.player_pos().distance_to(pos) < GameConfig.passerby_spawn_player_distance:
			continue
		return {"pos": pos, "face": lane.direction_at(s) * (1.0 if s < goal else -1.0)}
	return {}
