extends "res://scenes/ui/button_template.gd"

# One chapter on the menu (START, then STORY). You can start from every chapter you got to before.
# The stamp on the right is your best rank for it.

@export_range(1, 4, 1) var chapter: int = 1
# ADELIA has no numbers or signs, so those use the other font: [b] and [i].
@export var title: String = "FITTING IN"
@export var unknown_title: String = "[i]? ? ?[/i]"
@export_range(0.0, 1.0, 0.05) var locked_alpha: float = 0.55


func refresh() -> void:
	var open: bool = chapter == 1 or GlobalAudio.chapter_starts.has(chapter)
	disabled = not open
	modulate.a = 1.0 if open else locked_alpha
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if open else Control.CURSOR_ARROW
	label.text = "[b]%d[/b]   %s" % [chapter, title if open else unknown_title]
	$RankBadge.show_rank(GlobalAudio.chapter_ranks.get(chapter, ""))
	_scale_to(1.0)
