@tool
class_name RhythmGesture
extends Resource

# One editable entry in Level > Gestures.
# The dropdown lists every gesture in gestures.tres, plus rest (a beat with no gesture).
@export var gesture: String = "clap"
@export_range(1.0, 60.0, 0.5) var tick_thickness: float = 4.0
@export var randomize_position: bool = false
@export_range(0.0, 100.0, 0.1, "suffix:%") var position_percent: float = 50.0


func _validate_property(property: Dictionary) -> void:
	if property.name == "gesture":
		var names: Array[String] = []
		for action in GestureList.get_list().actions():
			names.append(String(action))
		names.append("rest")
		property.hint = PROPERTY_HINT_ENUM
		property.hint_string = ",".join(names)
