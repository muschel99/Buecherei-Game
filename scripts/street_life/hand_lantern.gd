class_name HandLantern
extends Node3D
## Sturmlaterne in der Hand (Lichterfest, StoryFestival): hängt mit dem Drahtbügel an den Fingern und bleibt immer senkrecht,
## auch wenn der Arm beim Gehen schwingt. Der Ursprung ist die Stelle, an der die Finger den Bügel halten. Das Licht (OmniLight)
## leuchtet nur bei einigen Laternen (with_light) – die Flamme im Glas sieht man bei allen.

@export var with_light := true:
	set(value):
		with_light = value
		if is_inside_tree():
			_light.visible = value

@onready var _light: OmniLight3D = $Lantern/Light


func _ready() -> void:
	_light.visible = with_light


func _process(_delta: float) -> void:
	var parent := get_parent() as Node3D
	if parent == null:
		return
	# Blickrichtung der Hand behalten, aber aufrecht (hängt nach unten)
	var side := parent.global_basis.x
	var yaw := atan2(-side.z, side.x)
	global_basis = Basis(Vector3.UP, yaw).scaled(Vector3.ONE * GameConfig.festival_lantern_scale)
