extends Control

# The big words on the table during a round: "Watch!" while the Leader goes, then "Your turn!" with 3, 2, 1.

@export var watch_text: String = "Watch!"
@export var your_turn_text: String = "Your turn!"
@export var watch_color: Color = Color("ffffff")
@export var your_turn_color: Color = Color("ffe066")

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
	label.pivot_offset = label.size * 0.5
	label.scale = Vector2.ONE * 0.6
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(label, "scale", Vector2.ONE, 0.2)
