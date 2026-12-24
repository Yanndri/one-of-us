extends Node

# Shared parts of every chapter. Chapter1 to Chapter4 under RoundController extend this script.
# RoundController hands each finished round to the current chapter, which decides what happens next.

const RhythmLevel = preload("res://scripts/rhythm_level.gd")

# Hand-made rounds, in order. Edit these .tres files to set gestures and beats yourself.
# Keep a chapter to about four different gestures, so there is less to remember.
# Clear a slot (or make the list shorter) to let that round pick random gestures instead.
@export var levels: Array[RhythmLevel] = []
# Gestures per random round, used only for empty slots above.
@export var random_round_sizes: Array[int] = []

@onready var controller: Node = get_parent()

var rhythm: Node:
	get:
		return controller.rhythm
var votes: Node:
	get:
		return controller.votes
var dialogue: Node:
	get:
		return controller.dialogue
var player: Node:
	get:
		return controller.player


# Takes over from the chapter before: lowers hands, shows the title card, plays round 1.
func start() -> void:
	pass


# Clears this chapter's own progress, for "Try again" after Game Over.
func reset() -> void:
	pass


# Right before the first round, also when you try again after Game Over.
func before_first_round() -> void:
	pass


func load_round(index: int) -> bool:
	return rhythm.load_round(levels, random_round_sizes, index)


func on_round_cleared() -> void:
	pass


# Who shows you a new move on the "New move!" card.
func move_teacher() -> AnimationPlayer:
	return controller.leader_animation


# True while the group is being mean to someone else: you look worried after a cleared round, not happy.
func someone_is_bullied() -> bool:
	return false


func on_round_failed() -> void:
	# The usual mistake: one more NPC points at the player, then they try again.
	votes.react_to_mistake()
	controller.play_failure_dialogue()


# Hooks from Rhythm during the player's turn, for chapters that add their own twist.
func on_response_beat(_index: int, _action: StringName) -> void:
	pass


func on_beat_judged(_index: int, _result: String, _action: StringName) -> void:
	pass


func on_hold_started(_index: int, _action: StringName) -> void:
	pass


func on_response_started() -> void:
	pass


# You pointed at the Leader, or at yourself. Either way the one they were picking on is safe, and everyone
# ends up pointing at you, the Leader too. It counts as standing up for them.
func play_turned_on_you(made: StringName) -> void:
	player.stood_up = true
	player.face_sprites.set_face_expression(player.stand_up_face)
	if made == &"leader":
		# For a moment every finger is on the Leader, and nobody dares to move.
		await say(&"PointedAtLeader")
		await say(&"LeaderLaughs")
		votes.clear_selections()
		player.perform_rhythm_action(&"rest")
		await votes.everyone_turns_on_player()
		await say(&"LeaderPointsBack")
	else:
		await say(&"ItWasMe")
		await votes.everyone_turns_on_player()
		await say(&"ItWasMeLeader")
		player.perform_rhythm_action(&"rest")
	votes.clear_selections()
	player.reset_gesture_feedback()


# Shows a line and waits until it's read.
func say(line: StringName, speaker: StringName = &"") -> void:
	await dialogue.play_line(line, -1.0, speaker)
	await dialogue.wait_until_finished()
