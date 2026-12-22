extends VBoxContainer

# What you can do while the group pressures you, in the bottom left corner.
# Choice (under RoundController) shows the rows and says which one you did.

@export_range(0.0, 1.0, 0.05) var fade_time: float = 0.25
# What you did stays up this much longer than the other choices.
@export_range(0.0, 3.0, 0.1) var picked_time: float = 0.5
# The gesture whose key is shown next to "Stand up for them".
@export var stand_action: StringName = &"hands_up"

@onready var rows: Dictionary = {&"point": $Point, &"stand": $Stand, &"quiet": $Quiet}
# The small ring next to "Stay quiet". It closes together with the big one.
@onready var small_ring: Node2D = $Quiet/Icon/Ring

var _tweens: Dictionary = {}


func _ready() -> void:
	hide()


# Starts empty; show_row() brings the choices in one by one.
func open() -> void:
	_show_stand_key()
	for choice in rows:
		_stop_fading(choice)
		rows[choice].modulate.a = 0.0
	small_ring.time_left = 1.0
	show()


func show_row(choice: StringName) -> void:
	_stop_fading(choice)
	_tweens[choice] = create_tween()
	_tweens[choice].tween_property(rows[choice], "modulate:a", 1.0, fade_time)


# The other choices go first, so what you did is the last thing left.
func pick(picked: StringName) -> void:
	for choice in rows:
		_stop_fading(choice)
		_tweens[choice] = create_tween()
		if choice == picked:
			_tweens[choice].tween_property(rows[choice], "modulate:a", 1.0, 0.1)
			_tweens[choice].tween_interval(picked_time)
		_tweens[choice].tween_property(rows[choice], "modulate:a", 0.0, fade_time)
		if choice == picked:
			_tweens[choice].tween_callback(hide)


func _stop_fading(choice: StringName) -> void:
	if _tweens.has(choice) and _tweens[choice].is_valid():
		_tweens[choice].kill()


# The key's picture, or its letter when the player picked their own key in Settings.
func _show_stand_key() -> void:
	var custom := GlobalAudio.has_custom_key(stand_action)
	$Stand/Icon/Key.texture = GestureList.get_list().find(stand_action).key_icon
	$Stand/Icon/Key.visible = not custom
	$Stand/Icon/Letter.visible = custom
	if custom:
		$Stand/Icon/Letter.text = GlobalAudio.key_name(stand_action)
