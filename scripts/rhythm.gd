extends Node

# Plays and scores one round: leader demonstration -> preparation -> player/NPC response.
# Each pass uses one clock; awaited dialogue separates the two passes.
# The chapters decide what a round means; this node only runs it and reports the result.

const RhythmLevel = preload("res://scripts/rhythm_level.gd")
const RANDOM_GESTURES: Array[StringName] = [&"clap", &"peace", &"hands_up", &"rock"]

# A follower beat was reached during the response (the chapters add their own twists here).
signal response_beat(index: int, action: StringName)
# A beat was judged by a press, or missed. action is what was pressed (empty when missed).
signal beat_judged(index: int, result: String, action: StringName)
# The player's turn has just started.
signal response_started
# The response is over. failed is true if any beat was wrong or missed.
signal round_finished(failed: bool)

# Draw each tick exactly as wide as its real timing window, so what players see is what counts.
# Turn off to use each gesture's Tick Thickness instead.
@export var ticks_match_timing_window: bool = true
# The "3, 2, 1, beep" before each turn. Go Time is where the final beep falls in the sound,
# so the player's turn starts right on it. Nudge it if the beep feels early or late.
@export var play_countdown: bool = true
@export_range(0.0, 5.0, 0.05) var countdown_go_time: float = 3.0

@export_group("Random rounds")
# Used by every chapter's empty level slots.
# Random gestures land in this part of the timeline, so the first half is for getting ready.
@export_range(0.0, 1.0, 0.05) var random_position_min: float = 0.55
@export_range(0.0, 1.0, 0.05) var random_position_max: float = 0.95
# Smallest gap between two gestures in one round, as a share of the timeline.
@export_range(0.05, 0.5, 0.05) var random_min_gap: float = 0.2
# Easy mode (a toggle in Settings): fewer gestures per round and a wider timing window.
@export_group("Easy mode")
@export_range(1, 4, 1) var easy_max_gestures: int = 2
@export_range(1.0, 4.0, 0.25) var easy_timing_scale: float = 2.0
@export_group("")

@onready var controller: Node = get_parent()

# Copy the level settings at startup so the round uses one consistent setup.
var pattern: Array[StringName] = []
var gesture_positions: Array[float] = []
var gesture_tick_widths: Array[float] = []
var pass_duration: float = 0.0
var bpm: float = 60.0
var start_delay: float = 2.0
var input_window: float = 0.15

var elapsed: float = 0.0
var current_beat: int = -1
# For each beat, its number in the full level before easy mode removed any (the same number when nothing was removed).
var original_indices: Array[int] = []
# leader, preparation, response, finished; the chapters also set pressure, chapter_end and game_over.
var phase: StringName = &"leader"
# One result per beat: pending, correct, wrong, or missed.
var results: Array[String] = []
var extra_inputs: int = 0


func _ready() -> void:
	# The clock stays stopped until RoundController finishes the intro.
	set_process(false)


func load_level(new_level: RhythmLevel) -> bool:
	# Copy a level's settings so the round uses one consistent setup until the next chapter.
	if new_level == null or new_level.gestures.is_empty():
		push_warning("Rhythm level needs at least one gesture.")
		return false
	var steps: Array[Dictionary] = new_level.resolve_gestures()
	if steps.is_empty():
		push_warning("Each level gesture needs a RhythmGesture resource.")
		return false
	pattern.clear()
	gesture_positions.clear()
	gesture_tick_widths.clear()
	for step in steps:
		var action: StringName = step.gesture
		if action not in [&"clap", &"peace", &"hands_up", &"rock", &"rest"]:
			push_warning("Unknown level gesture: " + str(action))
			return false
		pattern.append(action)
		gesture_positions.append(step.progress)
		gesture_tick_widths.append(step.tick_thickness)
	bpm = new_level.bpm
	start_delay = new_level.start_delay
	input_window = new_level.input_window
	pass_duration = pattern.size() * 60.0 / bpm
	_trim_for_easy_mode()
	# Scoring always has exactly one result per configured beat.
	results.resize(pattern.size())
	results.fill("pending")
	return true


func load_random_round(count: int) -> void:
	# New random gestures and positions, all after random_position_min so the player can prepare.
	var previous_pattern := pattern.duplicate()
	var previous_positions := gesture_positions.duplicate()
	var choices := RANDOM_GESTURES.duplicate()
	choices.shuffle()
	if count == 1 and previous_pattern.size() == 1:
		# A one-gesture round always changes gesture from the round before.
		choices.erase(previous_pattern[0])
	pattern.clear()
	gesture_positions.clear()
	gesture_tick_widths.clear()
	var earliest := random_position_min
	for index in count:
		pattern.append(choices[index % choices.size()])
		# Leave room for the gestures still to come.
		var latest := random_position_max - random_min_gap * (count - 1 - index)
		var position := randf_range(earliest, latest)
		if count == 1 and previous_positions.size() == 1:
			# Move a single gesture to a clearly different spot on the timeline.
			for attempt in 10:
				if absf(position - previous_positions[0]) >= random_min_gap * 0.5:
					break
				position = randf_range(earliest, latest)
		gesture_positions.append(position)
		gesture_tick_widths.append(24.0)
		earliest = position + random_min_gap
	pass_duration = pattern.size() * 60.0 / bpm
	_trim_for_easy_mode()
	results.resize(pattern.size())
	results.fill("pending")


func load_round(levels: Array[RhythmLevel], random_sizes: Array[int], index: int) -> bool:
	# A level in the chapter's list sets the round by hand; an empty slot picks random gestures.
	if index < levels.size() and levels[index] != null:
		if load_level(levels[index]):
			return true
	# A random round keeps the tempo, start delay and input window of the round before it.
	# A chapter's first round borrows them from the chapter's first hand-made round, if there is one.
	if index == 0:
		for chapter_level in levels:
			if chapter_level != null:
				bpm = chapter_level.bpm
				start_delay = chapter_level.start_delay
				input_window = chapter_level.input_window
				break
	var count := random_sizes[index] if index < random_sizes.size() else 1
	load_random_round(count)
	return true


func _process(delta: float) -> void:
	# Transition dialogue runs once in _start_response(), outside this frame loop.
	if phase != &"leader" and phase != &"response":
		return
	var player = controller.player
	var lane = controller.lane
	elapsed += delta
	if phase == &"leader":
		var sequence_time := elapsed - start_delay
		if sequence_time < 0.0:
			return
		lane.show_leader(sequence_time / pass_duration)
		# Trigger each gesture when the marker reaches its configured percentage.
		while current_beat + 1 < pattern.size() and sequence_time >= gesture_positions[current_beat + 1] * pass_duration:
			current_beat += 1
			var action: StringName = pattern[current_beat]
			lane.plot_step(current_beat, gesture_positions[current_beat], action, _tick_width(current_beat))
			controller.play_pose(&"default" if action == &"rest" else action)
		# A gesture at 100% still needs time to be demonstrated after the marker stops.
		var last_animation: Animation = controller.leader_animation.get_animation("default" if pattern.back() == &"rest" else String(pattern.back()))
		var last_pose_duration := 0.0 if pattern.back() == &"rest" else last_animation.length
		var leader_end := maxf(pass_duration, gesture_positions.back() * pass_duration + last_pose_duration)
		if sequence_time < leader_end:
			return
		controller.play_pose(&"default")
		player.perform_rhythm_action(&"rest")
		phase = &"preparation"
		set_process(false)
		_start_response()
		return

	# Start a fresh clock after the awaited dialogue, independent of its duration.
	var response_time := elapsed
	lane.show_player(response_time / pass_duration)
	for index in pattern.size():
		# Judge unanswered beats only after their entire input window has closed.
		var due_time := gesture_positions[index] * pass_duration
		if response_time > due_time + _timing_window(index) and results[index] == "pending":
			results[index] = "correct" if pattern[index] == &"rest" else "missed"
			lane.show_result(index, results[index])
			player.show_gesture_feedback(results[index] == "correct")
			# Sound only for an unanswered beat after its input window closes.
			if results[index] == "missed":
				GlobalAudio.playMistake()
				beat_judged.emit(index, results[index], &"")

	# Followers use the same positions as the leader, including the lane endpoints.
	while current_beat + 1 < pattern.size() and response_time >= gesture_positions[current_beat + 1] * pass_duration:
		current_beat += 1
		var action: StringName = pattern[current_beat]
		play_followers_pose(&"default" if action == &"rest" else action)
		response_beat.emit(current_beat, action)
		if action == &"rest":
			player.perform_rhythm_action(&"rest")

	# Keep the final late-input window open even for a note placed at 100%.
	var response_end := maxf(pass_duration, gesture_positions.back() * pass_duration + _timing_window(pattern.size() - 1))
	if response_time > response_end:
		# Stop scoring, restore the normal face, then show the NPC reaction.
		phase = &"finished"
		controller.votes.update_vote_icons()
		player.rhythm_input_enabled = false
		controller.dialogue.skip_enabled = true
		player.free_gesturing_enabled = true
		player.perform_rhythm_action(&"rest")
		player.reset_gesture_feedback()
		play_followers_pose(&"default")
		set_process(false)
		round_finished.emit(extra_inputs > 0 or results.has("wrong") or results.has("missed"))
		return


func _start_response() -> void:
	var player = controller.player
	var dialogue = controller.dialogue
	if play_countdown:
		# The countdown sets the timing: the turn starts on its final beep.
		GlobalAudio.playSound(GlobalAudio.COUNTDOWN, false, -16.0)
		dialogue.play_line(&"YourTurn")
		await get_tree().create_timer(countdown_go_time).timeout
	else:
		# The message's wait_time controls preparation before the response starts.
		await dialogue.play_line(&"YourTurn")
	# No scoring or marker movement until all the waits have finished.
	elapsed = 0.0
	current_beat = -1
	phase = &"response"
	controller.votes.update_vote_icons()
	player.rhythm_input_enabled = true
	dialogue.skip_enabled = false
	player.reset_gesture_feedback()
	play_followers_pose(&"default")
	controller.lane.show_player(0.0)
	set_process(true)
	response_started.emit()


func _trim_for_easy_mode() -> void:
	# Easy mode keeps at most easy_max_gestures, spread from first to last, at their usual times.
	# The round stays the same length, so there is more time between presses.
	original_indices.clear()
	for i in pattern.size():
		original_indices.append(i)
	if not GlobalAudio.easy_mode or pattern.size() <= easy_max_gestures:
		return
	var keep: Array[int] = []
	for i in easy_max_gestures:
		keep.append(roundi(float(i) * (pattern.size() - 1) / maxf(easy_max_gestures - 1, 1)))
	var new_pattern: Array[StringName] = []
	var new_positions: Array[float] = []
	var new_widths: Array[float] = []
	for index in keep:
		new_pattern.append(pattern[index])
		new_positions.append(gesture_positions[index])
		new_widths.append(gesture_tick_widths[index])
	pattern.assign(new_pattern)
	original_indices.assign(keep)
	gesture_positions.assign(new_positions)
	gesture_tick_widths.assign(new_widths)


func _tick_width(index: int) -> float:
	if not ticks_match_timing_window:
		return gesture_tick_widths[index]
	# The window runs from early to late, so it spans twice the timing window on the lane.
	return maxf(2.0 * _timing_window(index) / pass_duration * controller.lane.travel_width(), 2.0)


func _timing_window(index: int) -> float:
	# Keep timing windows separate when custom positions are close together.
	var window := minf(input_window * (easy_timing_scale if GlobalAudio.easy_mode else 1.0), (60.0 / bpm) * 0.45)
	if index > 0:
		window = minf(window, (gesture_positions[index] - gesture_positions[index - 1]) * pass_duration * 0.45)
	if index + 1 < pattern.size():
		window = minf(window, (gesture_positions[index + 1] - gesture_positions[index]) * pass_duration * 0.45)
	return window


func on_rhythm_action(action: StringName) -> void:
	# Match the press to the nearest plotted step, then check timing and action.
	if phase != &"response":
		return
	var response_time := elapsed
	# Only accepted gestures emit this signal; show even wrong or offbeat actions.
	controller.lane.plot_player_step(response_time / pass_duration, action)
	# Find the nearest configured position instead of assuming evenly spaced beats.
	var beat := 0
	for index in range(1, pattern.size()):
		if absf(response_time - gesture_positions[index] * pass_duration) < absf(response_time - gesture_positions[beat] * pass_duration):
			beat = index
	var offset := response_time - gesture_positions[beat] * pass_duration
	if absf(offset) > _timing_window(beat):
		# Presses outside every timing window are ignored; only the windows are judged.
		return
	if results[beat] == "correct":
		# A beat that already landed stays correct, whatever is pressed after it.
		return
	if action == pattern[beat]:
		# A wrong press can still be fixed by a correct one inside the same window.
		results[beat] = "correct"
		# Reward a matching gesture inside the beat's timing window.
		GlobalAudio.playSound(GlobalAudio.CORRECT_BEAT)
	else:
		results[beat] = "wrong"
	controller.lane.show_result(beat, results[beat])
	controller.player.show_gesture_feedback(results[beat] == "correct")
	beat_judged.emit(beat, results[beat], action)


func restart() -> void:
	# Keep this level's resolved pattern/positions so retrying practices the same moves.
	# Clear attempt state; keep the accumulated NPC pointing and first-defense flag.
	var player = controller.player
	controller.dialogue.stop_talking()
	elapsed = 0.0
	current_beat = -1
	extra_inputs = 0
	results.fill("pending")
	controller.votes.pointing_npc_animation = null
	controller.votes.reacted_this_attempt = false
	player.rhythm_input_enabled = false
	controller.dialogue.skip_enabled = true
	player.free_gesturing_enabled = false
	player.perform_rhythm_action(&"rest")
	player.reset_gesture_feedback()
	controller.votes.end_mistake_faces()
	controller.play_pose(&"default")
	play_followers_pose(&"default")
	for selection in get_tree().get_nodes_in_group(&"character_selection"):
		if selection.get_viewport() == get_viewport():
			selection.set_selected(false)
	controller.lane.reset_round()
	phase = &"leader"
	controller.votes.update_vote_icons()
	set_process(true)


func play_followers_pose(animation: StringName) -> void:
	# Everyone follows during the response; remembered accusers point afterward.
	var votes = controller.votes
	for npc_animation in votes.npc_animations:
		if phase != &"response" and votes.pointing_npc_animations.has(npc_animation):
			votes.point_npc_at_player(npc_animation)
			continue
		if phase != &"response" and votes.odd_accuser_animations.has(npc_animation):
			votes.point_npc_at(npc_animation, votes.odd_one_out)
			continue
		Poses.play(npc_animation, animation)
	# Friend uses the same timing and their own color-matched gesture textures.
	for friend_animation in votes.friend_animations:
		if phase != &"response" and votes.odd_accuser_animations.has(friend_animation):
			continue
		Poses.play(friend_animation, animation)
