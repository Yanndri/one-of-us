extends Control

# A key list (Control/Keyboard on the left, Control/KeyboardRight on the right). When a gesture key or the mouse is pressed,
# that key's row lights up for a moment so the player can see which key does what.
# The keys themselves are set in Project Settings > Input Map; the icons are on each row's KeyIcon.

# Which row lights up for each input action, in the order of the rows.
# There are two legends: Control/Keyboard on the left and Control/KeyboardRight on the right.
@export var row_actions: Array[StringName] = [&"hands_up", &"peace", &"clap", &"rock", &"thumbs_up", &"point"]
@export var flash_color: Color = Color(1.0, 0.85, 0.3)
@export_range(0.05, 1.0, 0.05) var flash_duration: float = 0.3

@onready var _rows: Array[Node] = $VBoxContainer.get_children()
var _tweens: Dictionary = {}


func _input(event: InputEvent) -> void:
	# _input runs before the player handles the key, so the row lights up even while the
	# player can't gesture (for example during dialogue).
	if not is_visible_in_tree():
		return
	for index in mini(row_actions.size(), _rows.size()):
		if event.is_action_pressed(row_actions[index]):
			_flash(_rows[index] as CanvasItem)
			return


func _flash(row: CanvasItem) -> void:
	if _tweens.has(row) and _tweens[row].is_valid():
		_tweens[row].kill()
	row.modulate = flash_color
	var tween := create_tween()
	tween.tween_property(row, "modulate", Color.WHITE, flash_duration)
	_tweens[row] = tween
