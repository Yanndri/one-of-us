@tool
class_name RhythmGesture
extends Resource

# One editable entry in Level > Gestures.
# The dropdown lists every gesture in gestures.tres, plus rest (a beat with no gesture).
@export var gesture: String = "clap"
# Which beat of the bar it falls on. 0 is the left edge, so start at 1 to give the player time.
@export_range(0.0, 16.0, 0.5) var beat: float = 1.0
# A long block: how many beats the key stays down and the hands stay up. 0 is a normal move.
# Leave at least 1 beat between the end of a long block and the next gesture.
@export_range(0.0, 8.0, 0.25) var hold: float = 0.0


func _validate_property(property: Dictionary) -> void:
	if property.name == "gesture":
		var names: Array[String] = []
		for action in GestureList.get_list().actions():
			names.append(String(action))
		names.append("rest")
		property.hint = PROPERTY_HINT_ENUM
		property.hint_string = ",".join(names)
