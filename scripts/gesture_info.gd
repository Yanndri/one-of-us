@tool
class_name GestureInfo
extends Resource

# One gesture the player can do. Add a new one in gestures.tres (the Gestures list).
# action is three names in one: the Input Map action, the AnimationPlayer animation
# on body_template.tscn, and the name levels use for it.
@export var action: StringName = &"clap"
# The word shown on the rhythm lane (and what the key legend row should say).
@export var label: String = "Clap"
# The moment of the animation (in seconds) used for its picture on the rhythm lane.
@export_range(0.0, 2.0, 0.01, "suffix:s") var picture_time: float = 0.3
# Off: only levels that pick it by name use it. On: random rounds can pick it too.
@export var in_random_rounds: bool = true
