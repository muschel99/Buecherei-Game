extends Node3D
## Lichtschalter: schaltet mit E alle Lampen im selben Raum (Laden und Hinterzimmer sind zwei Räume, obwohl beide zum selben
## Room gehören: BackRoom.is_inside).
##
## Ist mindestens eine Lampe an, gehen alle aus – sonst gehen alle an.
## Geschaltet werden elektrische Lichtquellen (LightSource). Kerzen und Laternen nur,
## wenn GameConfig.light_switch_includes_flames eingeschaltet ist.

@onready var _interactable: Interactable = $Interactable


func _process(_delta: float) -> void:
	# Kurzes Wort passend zum aktuellen Zustand der Lampen (ohne Lampe: kein Symbol)
	var lamps := _find_lamps()
	if lamps.is_empty():
		_interactable.prompt_text = ""
	elif _any_on(lamps):
		_interactable.prompt_text = "Aus"
	else:
		_interactable.prompt_text = "An"


func _on_interactable_interacted(_interactor: Node) -> void:
	var lamps := _find_lamps()
	var turn_on := not _any_on(lamps)
	for lamp in lamps:
		lamp.set_on(turn_on)


func _any_on(lamps: Array[LightSource]) -> bool:
	for lamp in lamps:
		if lamp.is_on:
			return true
	return false


## Sucht den Raum, in dem der Schalter hängt, und fragt ihn nach seinen Lampen (nur die auf derselben Seite der Zwischenwand).
func _find_lamps() -> Array[LightSource]:
	var node: Node = get_parent()
	while node and not node is Room:
		node = node.get_parent()
	if node == null:
		return []
	var room := node as Room
	var in_back := BackRoom.is_inside(room, global_position)
	return room.get_switchable_lights().filter(func(lamp: LightSource) -> bool:
		return BackRoom.is_inside(room, lamp.global_position) == in_back)
