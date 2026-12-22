@tool
class_name GestureInfo
extends Resource

# One gesture the player can do. Add a new one in gestures.tres (the Gestures list).
# action is three names in one: the Input Map action, the AnimationPlayer animation
# on body_template.tscn, and the name levels use for it.
@export var action: StringName = &"clap"
# The word shown on the rhythm lane and on the "New move!" card.
@export var label: String = "Clap"
# The picture of its key, shown next to the word. The key itself is set in Project Settings > Input Map.
@export var key_icon: Texture2D
# For a move made by pressing two keys together: the two gestures whose keys it uses, like
# finger_heart and rock for A + D. It has no key of its own, so leave Key Icon empty.
@export var two_keys: Array[StringName] = []
# The moment of the animation (in seconds) used for its picture on the rhythm lane.
@export_range(0.0, 2.0, 0.01, "suffix:s") var picture_time: float = 0.3
# Off: only levels that pick it by name use it. On: random rounds can pick it too.
@export var in_random_rounds: bool = true


func is_two_keys() -> bool:
	return two_keys.size() == 2
