extends Control

# The big words on the table during a round: "Watch!" while the Leader goes, then "Your turn!" with 3, 2, 1.

@export var watch_text: String = "Watch!"
@export var your_turn_text: String = "Your turn!"
@export var watch_color: Color = Color("ffffff")
# The menu gives this your own colour, like the "One" in the title.
@export var your_turn_color: Color = Color("738fe9")
# White line around coloured words, so they stand out from the brown table. White words do not need it.
@export_range(0, 20) var outline: int = 8

@onready var words: RichTextLabel = $Words
@onready var number: RichTextLabel = $Number


func _ready() -> void:
	clear()


func show_watch() -> void:
	show()
	number.text = ""
	_say(words, watch_text, watch_color)


func show_count(count: int) -> void:
	show()
	if words.text != your_turn_text:
		_say(words, your_turn_text, your_turn_color)
	_say(number, str(count), your_turn_color)


func clear() -> void:
	hide()
	words.text = ""
	number.text = ""


func _say(label: RichTextLabel, text: String, color: Color) -> void:
	label.text = text
	label.add_theme_color_override("default_color", color)
	label.add_theme_constant_override("outline_size", 0 if color == Color.WHITE else outline)
	label.pivot_offset = label.size * 0.5
	label.scale = Vector2.ONE * 0.6
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(label, "scale", Vector2.ONE, 0.2)
