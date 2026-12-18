extends "res://scripts/chapters/chapter.gd"

# Chapter 1 "Fitting in": the tutorial. Copy the Leader; each mistake turns one more NPC
# against the player, and Friend defends them the first time.

# Optional line before each round starts (round 1 first). Leave a slot empty for silence.
@export var round_lines: Array[StringName] = [&"", &"Ch1Round2", &"Ch1Round3", &""]
# Optional line after each round is cleared (round 1 first).
@export var cleared_lines: Array[StringName] = [&"", &"", &"Ch1Round3Cleared", &""]

var round_index: int = 0


func reset() -> void:
	round_index = 0


func on_round_cleared() -> void:
	await _play_optional_line(cleared_lines, round_index)
	round_index += 1
	if round_index >= _round_count():
		_finish()
		return
	load_round(round_index)
	await _play_optional_line(round_lines, round_index)
	rhythm.restart()


func _play_optional_line(lines: Array[StringName], index: int) -> void:
	if index < lines.size() and lines[index] != &"":
		await say(lines[index])


func _round_count() -> int:
	return maxi(levels.size(), random_round_sizes.size())


func _finish() -> void:
	await say(&"Success")
	controller.chapters[1].start()
