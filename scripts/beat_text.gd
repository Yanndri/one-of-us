@tool
class_name BeatText
extends RichTextEffect

# The [beat] tag: each letter hops on the beat of the music, one just after the other (the title).
# StageEffects tells it when a beat falls.

var bbcode := "beat"

# How high the letters hop, in pixels, how long a hop takes, and how much later each letter is.
@export_range(0.0, 40.0, 0.5) var height: float = 8.0
@export_range(0.05, 1.0, 0.01) var hop_time: float = 0.26
@export_range(0.0, 0.2, 0.005) var letter_gap: float = 0.03

# When the last beat was, in seconds.
static var last_beat: float = -10.0


func _process_custom_fx(char_fx: CharFXTransform) -> bool:
	var since := Time.get_ticks_msec() / 1000.0 - last_beat - char_fx.range.x * letter_gap
	if since > 0.0 and since < hop_time:
		char_fx.offset.y -= sin(since / hop_time * PI) * height
	return true
