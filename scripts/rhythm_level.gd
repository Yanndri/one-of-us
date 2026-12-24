extends Resource

const Gesture = preload("res://scripts/rhythm_gesture.gd")

# One round. Expand each entry to pick its gesture and the beat it falls on.
@export var gestures: Array[Gesture] = []
# How many beats the bar lasts. The speed comes from the song that is playing.
# Keep it at least 1 more than the last gesture's beat.
@export_range(2, 16, 1) var beats: int = 4
# How far from the beat a press still counts, in seconds, early or late.
@export_range(0.05, 0.3, 0.01) var input_window: float = 0.15


func resolve_gestures() -> Array[Dictionary]:
	var resolved: Array[Dictionary] = []
	for entry in gestures:
		if entry == null:
			return []
		resolved.append({"gesture": StringName(entry.gesture), "beat": entry.beat, "hold": entry.hold})
	# Gestures may be entered in any order; playback follows the beats.
	resolved.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.beat < b.beat)
	return resolved
