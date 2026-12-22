@tool
class_name RhythmGesture
extends Resource

# One editable entry in Level > Gestures.
# The dropdown lists every gesture in gestures.tres, plus rest (a beat with no gesture).
@export var gesture: String = "clap"
# Which beat of the bar it falls on. 0 is the left edge, so start at 1 to give the player time.
@export_range(0.0, 16.0, 0.5) var beat: float = 1.0


func _validate_property(property: Dictionary) -> void:
	if property.name == "gesture":
		var names: Array[String] = []
		for action in GestureList.get_list().actions():
			names.append(String(action))
		names.append("rest")
		property.hint = PROPERTY_HINT_ENUM
		property.hint_string = ",".join(names)
