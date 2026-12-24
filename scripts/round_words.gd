extends Control

# The big words on the table during a round: "Watch!" while the Leader goes, then "Your turn!" with 3, 2, 1.
# "Sabay-sabay!" comes when everyone is free and the round was all Perfect. Its words and colours are on the Shout node.

@export var watch_text: String = "Watch!"
@export var your_turn_text: String = "Your turn!"
@export var watch_color: Color = Color("ffffff")
# The menu gives this your own colour, like the "One" in the title.
@export var your_turn_color: Color = Color("738fe9")
# White line around coloured words, so they stand out from the brown table. White words do not need it.
@export_range(0, 20) var outline: int = 8

# How long "Sabay-sabay!" stays.
@export_range(0.0, 6.0, 0.1) var shout_time: float = 1.9

@onready var words: RichTextLabel = $Words
@onready var number: RichTextLabel = $Number
@onready var shout_words: RichTextLabel = $Shout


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


func shout() -> void:
	words.text = ""
	number.text = ""
	show()
	shout_words.modulate.a = 1.0
	shout_words.show()
	shout_words.pivot_offset = shout_words.size * 0.5
	shout_words.scale = Vector2.ONE * 0.3
	var tween := create_tween()
	tween.tween_property(shout_words, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(shout_time)
	tween.tween_property(shout_words, "modulate:a", 0.0, 0.3)
	tween.tween_callback(clear)


# Whoever wants to talk waits for this, so the bubble doesn't cover the words.
func wait_for_shout() -> void:
	while shout_words.visible:
		await get_tree().process_frame


func clear() -> void:
	hide()
	shout_words.hide()
	words.text = ""
	number.text = ""


func _say(label: RichTextLabel, text: String, color: Color) -> void:
	label.text = text
	label.add_theme_color_override("default_color", color)
	label.add_theme_constant_override("outline_size", 0 if color == Color.WHITE else outline)
	label.pivot_offset = label.size * 0.5
	label.scale = Vector2.ONE * 0.6
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(label, "scale", Vector2.ONE, 0.2)
