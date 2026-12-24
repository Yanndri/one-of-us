extends Panel

# The rank you got for a chapter: a round stamp with S, A or B on it. The colours are here, the paper and the
# size are in rank_badge.tscn, and what you need for each rank is on RoundController/ChapterSaves in Main.tscn.

@export var colours: Dictionary[String, Color] = {"S": Color("f08a24"), "A": Color("3fa45b"), "B": Color("4a7fd4")}

@onready var letter: Label = $Letter


# An empty rank hides the stamp.
func show_rank(rank: String) -> void:
	visible = rank != ""
	letter.text = rank
	var colour: Color = colours.get(rank, Color.DIM_GRAY)
	letter.add_theme_color_override(&"font_color", colour)
	$Ring.self_modulate = colour


# Stamps it down: it comes from above, big, and lands with a small bounce.
func stamp(seconds: float = 0.3) -> void:
	if GlobalAudio.reduce_motion:
		return
	pivot_offset = size * 0.5
	scale = Vector2.ONE * 2.4
	modulate.a = 0.0
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "scale", Vector2.ONE, seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 1.0, seconds * 0.4)
