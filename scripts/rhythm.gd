extends Node

# Plays and scores one round: the Leader's turn, a short count-in, then everyone copies him.
# All of it runs on the beat of the song that is playing, without stopping in between.
# The chapters decide what a round means; this node only runs it and reports the result.

const RhythmLevel = preload("res://scripts/rhythm_level.gd")

# A follower beat was reached during the response (the chapters add their own twists here).
signal response_beat(index: int, action: StringName)
# A beat was judged by a press, or missed. action is what was pressed (empty when missed).
signal beat_judged(index: int, result: String, action: StringName)
# The player pressed the key of a long block in time, and has to keep it down now.
signal hold_started(index: int, action: StringName)
# The player landed a gesture together with the table. perfect is true when it was right on the beat.
signal hit(perfect: bool)
# The player's turn has just started.
signal response_started
# The response is over. failed is true if any beat was wrong or missed.
signal round_finished(failed: bool)
# Hits in a row without a miss. 0 means the streak just broke.
signal combo_changed(count: int)
# A miss broke the streak.
signal combo_lost
# Every gesture of the round was Perfect.
signal perfect_round
# The Leader does one of his moves.
signal leader_moved
# "3, 2, 1" before the player's turn. step goes up from 1.
signal counted_in(step: int)

@export_group("Beat")
# Beats of music before the Leader starts.
@export_range(1, 8, 1) var beats_before_leader: int = 1
# The "3, 2, 1" between the Leader's turn and the player's, in beats of the song.
@export_range(1, 8, 1) var count_in_beats: int = 3
@export var play_countdown: bool = true
# Follows the music that is playing. Off: only counts time (used by the automatic tests).
@export var follow_music: bool = true

@export_group("Hits")
# A press this close to the beat, in seconds, is Perfect. Anything else inside the timing window is Good.
@export_range(0.01, 0.2, 0.01) var perfect_window: float = 0.07

@export_group("Long blocks")
# Letting go this many seconds before a long block ends still counts (easy mode is more forgiving, see Easy mode).
@export_range(0.0, 1.0, 0.01) var let_go_early: float = 0.2
# A soft note on every beat you keep holding, each one a bit higher.
@export var hold_note: AudioStream = preload("res://assets/sounds/game/low_note.wav")
@export_range(-40.0, 6.0, 0.5) var hold_note_volume_db: float = -15.0

@export_group("Sounds")
@export_range(-30.0, 6.0, 0.5) var hit_volume_db: float = -4.0
# A Perfect plays the drum a little higher, with a soft sparkle on top.
@export_range(1.0, 1.5, 0.01) var perfect_pitch: float = 1.12
@export_range(-40.0, 0.0, 0.5) var perfect_sparkle_db: float = -16.0
# Each hit in a row plays a little higher, up to combo_pitch_max.
@export_range(0.0, 0.1, 0.005) var combo_pitch_step: float = 0.02
@export_range(1.0, 1.5, 0.01) var combo_pitch_max: float = 1.2
@export_range(-40.0, 0.0, 0.5) var miss_volume_db: float = -6.0
# How much the music drops for a moment on a miss.
@export_range(0.0, 30.0, 0.5) var miss_music_dip_db: float = 8.0
# A quiet tick on each beat while the Leader shows the pattern.
@export var leader_beat_tick: bool = true
@export_range(-40.0, 0.0, 0.5) var tick_volume_db: float = -14.0
@export_range(-40.0, 6.0, 0.5) var round_clear_volume_db: float = -8.0
@export_range(-40.0, 6.0, 0.5) var perfect_cheer_volume_db: float = -6.0

@export_group("New gestures")
# Shows a card with the key before a round that has a gesture the player hasn't used yet.
@export var teach_new_gestures: bool = true

@export_group("Bar")
# The bar only shows during a round. After the round ends it stays this many seconds
# so the last Perfect or Good can be seen, then hides until the next round.
@export_range(0.0, 3.0, 0.1) var hide_bar_delay: float = 1.0

# Easy mode (a toggle in Settings): fewer gestures per round and a wider timing window.
@export_group("Easy mode")
@export_range(1, 4, 1) var easy_max_gestures: int = 2
@export_range(1.0, 4.0, 0.25) var easy_timing_scale: float = 2.0
@export_group("")

@onready var controller: Node = get_parent()

# Copy the level settings at startup so the round uses one consistent setup.
var pattern: Array[StringName] = []
# When each gesture falls, as a share of the bar (0 to 1).
var gesture_positions: Array[float] = []
# How long each gesture is held, as a share of the bar too. 0 is a normal move.
var holds: Array[float] = []
# How many beats the bar lasts.
var beats: int = 4
var input_window: float = 0.15
# The speed of the song this round plays to, and how long the bar lasts at that speed.
var bpm: float = 100.0
var pass_duration: float = 1.0

# Seconds since the current turn began. Below 0 while waiting for it to begin.
var elapsed: float = 0.0
var current_beat: int = -1
# For each beat, its number in the full level before easy mode removed any (the same number when nothing was removed).
var original_indices: Array[int] = []
# leader, new_gesture, preparation, response, finished; the chapters also set pressure, chapter_end and game_over.
var phase: StringName = &"leader"
# One result per beat: pending, holding (a long block whose key is down), correct, wrong, or missed.
var results: Array[String] = []

# The song's clock in beats, and the beat the current turn starts on.
var _song_clock: float = 0.0
var _turn_start: float = 0.0
var _last_count: int = 0
# Gestures the player has already been shown.
var _known_gestures: Array[StringName] = []
# Everyone whose hands stay up for a long block: their AnimationPlayer -> {action, until}.
var _kept_up: Dictionary = {}
# Which of the held beats was a Perfect press, and how many notes it has played.
var _hold_perfect: bool = false
var _hold_notes: int = 0
var _knows_holds: bool = false
# Goes up on every restart, so an older one that is still waiting knows to stop.
var _restarts: int = 0
# Hits in a row, and Perfects this round.
var combo: int = 0
# The lullaby round (Chapter 3): hits ring soft like a music box instead of a drum.
var lullaby: bool = false
const LULLABY_HIT := preload("res://assets/sounds/game/gesture_heart_hands.wav")
# This chapter's play so far, for the accessories you unlock by playing well. Reset when a chapter (re)starts.
var chapter_stats: Dictionary = {"beats": 0, "perfects": 0, "misses": 0}
var _perfects: int = 0
var _last_tick: int = -1
# The first key of a move with two keys, waiting for the second: which one, for which beat, and when.
var _first_key: StringName = &""
var _first_key_beat: int = -1
var _first_key_time: float = 0.0
# The last press on the bar and its time, so the second key can change its picture.
var _last_press: Control
var _last_press_time: float = -10.0


func _ready() -> void:
	# The clock stays stopped until the first restart.
	set_process(false)


func forget_stats() -> void:
	chapter_stats = {"beats": 0, "perfects": 0, "misses": 0}


# The moves in these rounds are not new any more (when you start from a later chapter).
func already_knows(levels: Array[RhythmLevel]) -> void:
	for level in levels:
		if level == null:
			continue
		for step in level.resolve_gestures():
			if step.gesture not in _known_gestures:
				_known_gestures.append(step.gesture)
			_knows_holds = _knows_holds or step.get("hold", 0.0) > 0.0


func load_level(new_level: RhythmLevel) -> bool:
	# Copy a level's settings so the round uses one consistent setup until the next one.
	if new_level == null or new_level.gestures.is_empty():
		push_warning("Rhythm level needs at least one gesture.")
		return false
	var steps: Array[Dictionary] = new_level.resolve_gestures()
	if steps.is_empty():
		push_warning("Each level gesture needs a RhythmGesture resource.")
		return false
	for step in steps:
		if step.gesture != &"rest" and step.gesture not in GestureList.get_list().actions():
			push_warning("Unknown level gesture: " + str(step.gesture))
			return false
	input_window = new_level.input_window
	_set_round(steps, new_level.beats)
	return true


func load_random_round(count: int, choices: Array[StringName]) -> void:
	# Random gestures from choices, on random beats.
	var total := maxi(4, count * 2)
	var free_beats := range(1, total)
	free_beats.shuffle()
	var chosen := free_beats.slice(0, count)
	chosen.sort()
	var steps: Array[Dictionary] = []
	for beat in chosen:
		steps.append({"gesture": choices.pick_random(), "beat": float(beat)})
	_set_round(steps, total)


func load_round(levels: Array[RhythmLevel], random_sizes: Array[int], index: int) -> bool:
	# A level in the chapter's list sets the round by hand; an empty slot picks random gestures.
	if index < levels.size() and levels[index] != null:
		if load_level(levels[index]):
			return true
	# Random rounds only use the gestures of the chapter's hand-made rounds.
	var choices: Array[StringName] = []
	for level in levels:
		if level == null:
			continue
		for entry in level.gestures:
			if entry != null and entry.gesture != "rest" and StringName(entry.gesture) not in choices:
				choices.append(StringName(entry.gesture))
	if choices.is_empty():
		choices = GestureList.get_list().random_actions()
	load_random_round(random_sizes[index] if index < random_sizes.size() else 1, choices)
	return true


func _set_round(steps: Array[Dictionary], total_beats: int) -> void:
	beats = total_beats
	pattern.clear()
	gesture_positions.clear()
	holds.clear()
	for step in steps:
		pattern.append(step.gesture)
		gesture_positions.append(clampf(step.beat / beats, 0.0, 1.0))
		# A long block never goes past the end of the bar.
		holds.append(clampf(step.get("hold", 0.0) / beats, 0.0, 1.0 - gesture_positions[-1]))
	_trim_for_easy_mode()
	# Scoring always has exactly one result per gesture.
	results.resize(pattern.size())
	results.fill("pending")


func beat_seconds() -> float:
	return 60.0 / bpm


# Where the song is, in beats, or -1 when there is no music to follow.
func _song_beat() -> float:
	if not follow_music or not is_equal_approx(Engine.time_scale, 1.0):
		return -1.0
	var position := GlobalAudio.musicPosition()
	if position < 0.0:
		return -1.0
	return maxf(position - controller.song_first_beat(), 0.0) / beat_seconds()


func _run_clock(delta: float) -> void:
	var step := delta / beat_seconds()
	_song_clock += step
	var song := _song_beat()
	if song > 0.0:
		# Drift gently onto the song's beat, so a hitch or the song looping never makes a jump.
		var error := wrapf(song - _song_clock, -0.5, 0.5)
		_song_clock += clampf(error * 0.1, -step * 0.1, step * 0.1)
	elapsed = (_song_clock - _turn_start) * beat_seconds()


func _process(delta: float) -> void:
	_run_clock(delta)
	match phase:
		&"leader":
			_process_leader()
		&"preparation":
			_process_count_in()
		&"response":
			_process_response()


func _process_leader() -> void:
	if elapsed < 0.0:
		return
	var lane = controller.lane
	lane.show_leader(elapsed / pass_duration)
	var beat_now := floori(elapsed / beat_seconds())
	if beat_now > _last_tick and beat_now < beats:
		_last_tick = beat_now
		if leader_beat_tick:
			GlobalAudio.playSound(GlobalAudio.BEAT_TICK, false, tick_volume_db)
	while current_beat + 1 < pattern.size() and elapsed >= gesture_positions[current_beat + 1] * pass_duration:
		current_beat += 1
		var action: StringName = pattern[current_beat]
		if action == &"rest":
			controller.play_pose(&"default")
			continue
		lane.plot_step(current_beat, gesture_positions[current_beat], action, _block_width(current_beat), holds[current_beat])
		controller.play_pose(action)
		keep_up(controller.leader_animation, current_beat)
		leader_moved.emit()
	_settle_poses()
	if elapsed < pass_duration:
		return
	# Straight into the count-in, still on the beat.
	_kept_up.clear()
	controller.play_pose(&"default")
	phase = &"preparation"
	_turn_start += beats + count_in_beats
	_last_count = count_in_beats + 1


func _process_count_in() -> void:
	if elapsed >= 0.0:
		_start_response()
		return
	var count := ceili(-elapsed / beat_seconds())
	if count < _last_count:
		_last_count = count
		controller.round_words.show_count(count)
		counted_in.emit(count_in_beats - count + 1)
		if play_countdown:
			GlobalAudio.playCountBeep(false)


func _start_response() -> void:
	var player = controller.player
	if play_countdown:
		GlobalAudio.playCountBeep(true)
	controller.round_words.clear()
	current_beat = -1
	phase = &"response"
	controller.votes.update_vote_icons()
	player.rhythm_input_enabled = true
	controller.dialogue.skip_enabled = false
	# A button left with keyboard focus would swallow some keys.
	get_viewport().gui_release_focus()
	player.reset_gesture_feedback()
	play_followers_pose(&"default")
	controller.lane.show_player(0.0)
	response_started.emit()


func _process_response() -> void:
	var player = controller.player
	var lane = controller.lane
	lane.show_player(elapsed / pass_duration)
	if _first_key != &"" and elapsed > _first_key_time + player.two_keys_time:
		# The second key never came.
		_judge(_first_key_beat, _first_key, _first_key_time)
	for index in pattern.size():
		# Judge unanswered beats only after their entire input window has closed.
		if results[index] != "pending" or (_first_key != &"" and index == _first_key_beat) or elapsed <= gesture_positions[index] * pass_duration + _timing_window(index):
			continue
		results[index] = "correct" if pattern[index] == &"rest" else "missed"
		if results[index] == "missed":
			lane.show_result(index, "missed")
			player.show_gesture_feedback(false)
			_play_miss()
			beat_judged.emit(index, results[index], &"")

	# Followers use the same positions as the leader.
	while current_beat + 1 < pattern.size() and elapsed >= gesture_positions[current_beat + 1] * pass_duration:
		current_beat += 1
		var action: StringName = pattern[current_beat]
		play_followers_pose(&"default" if action == &"rest" else action)
		for animation in controller.votes.npc_animations + controller.votes.friend_animations:
			keep_up(animation, current_beat)
		response_beat.emit(current_beat, action)
	_check_holds()
	_settle_poses()

	# Keep the final late-input window open even for a gesture at the very end of the bar.
	if _first_key != &"" or results.has("holding") or elapsed <= maxf(pass_duration, gesture_positions.back() * pass_duration + _timing_window(pattern.size() - 1)):
		return
	# Stop scoring, restore the normal face, then show the NPC reaction.
	phase = &"finished"
	_kept_up.clear()
	set_process(false)
	controller.votes.update_vote_icons()
	player.rhythm_input_enabled = false
	controller.dialogue.skip_enabled = true
	player.free_gesturing_enabled = true
	player.perform_rhythm_action(&"rest")
	player.reset_gesture_feedback()
	play_followers_pose(&"default")
	var failed := results.has("wrong") or results.has("missed")
	if not failed:
		GlobalAudio.playSound(GlobalAudio.ROUND_CLEAR, false, round_clear_volume_db)
		if _gesture_count() > 0 and _perfects >= _gesture_count() and not controller.votes.singled_out:
			# Under the Leader's control the group doesn't cheer; once they are free, they scream with joy.
			if controller.group_free:
				GlobalAudio.playSound(GlobalAudio.PERFECT_CHEER, false, perfect_cheer_volume_db)
			perfect_round.emit()
			if controller.chapter not in GlobalAudio.perfect_round_chapters:
				GlobalAudio.perfect_round_chapters.append(controller.chapter)
				if GlobalAudio.perfect_round_chapters.size() >= 4:
					controller.unlock(&"star")
	round_finished.emit(failed)
	_hide_bar_later()


func _hide_bar_later() -> void:
	var this_restart := _restarts
	if hide_bar_delay > 0.0:
		await get_tree().create_timer(hide_bar_delay).timeout
	# A new round started meanwhile: leave the bar showing.
	if this_restart == _restarts and phase != &"leader":
		controller.lane.visible = false


# --- Long blocks ---

# Somebody keeps their hands up until this beat's long block is over (nothing happens for a normal move).
# late is how many seconds after the beat they started.
func keep_up(animation: AnimationPlayer, index: int, late: float = 0.0) -> void:
	if index >= 0 and index < holds.size() and holds[index] > 0.0:
		_kept_up[animation] = {"action": pattern[index], "until": hold_end(index) + late}


# When a gesture's long block is over, in seconds from the start of the bar.
func hold_end(index: int) -> float:
	return (gesture_positions[index] + holds[index]) * pass_duration


# Hands on their way up stop at the top, and go down again when the block is over.
func _hold_hands_up() -> void:
	for animation: AnimationPlayer in _kept_up.keys():
		var kept: Dictionary = _kept_up[animation]
		if StringName(animation.assigned_animation) != kept.action:
			# They are doing something else by now.
			_kept_up.erase(animation)
		elif elapsed >= kept.until:
			_kept_up.erase(animation)
			animation.play()
		elif animation.is_playing() and animation.current_animation_position >= GestureList.get_list().find(kept.action).picture_time:
			animation.pause()


# The long block the player is holding: it is done when it ends, and letting go too soon is a mistake.
func _check_holds() -> void:
	for index in pattern.size():
		if results[index] != "holding":
			continue
		var start := gesture_positions[index] * pass_duration
		var end := hold_end(index)
		controller.lane.fill_hold(index, (elapsed - start) / maxf(end - start, 0.001))
		var notes := floori((elapsed - start) / beat_seconds() + 0.05)
		if notes > _hold_notes and elapsed < end - 0.05:
			_hold_notes = notes
			if not controller.votes.singled_out:
				Juice.play(hold_note, 1.0 + 0.125 * notes, hold_note_volume_db)
		if elapsed >= end:
			_end_hold(index, true)
		elif not controller.player.is_holding(pattern[index]):
			_end_hold(index, elapsed >= end - let_go_early * (easy_timing_scale if GlobalAudio.easy_mode else 1.0))


func _end_hold(index: int, held_long_enough: bool) -> void:
	var lane = controller.lane
	var animation: AnimationPlayer = controller.player.animation_player
	if _kept_up.erase(animation):
		animation.play()
	controller.player.held_move = &""
	if held_long_enough:
		results[index] = "correct"
		lane.finish_hold(index)
		if not controller.votes.singled_out:
			lane.burst_bits(index, false, controller.player, true)
	else:
		results[index] = "wrong"
		# The press was already counted, so it only turns from a hit into a miss.
		if _hold_perfect:
			_perfects -= 1
			chapter_stats.perfects -= 1
		chapter_stats.beats -= 1
		_play_miss()
		lane.show_result(index, "let_go")
		controller.player.show_gesture_feedback(false)
	beat_judged.emit(index, results[index], pattern[index])


func _settle_poses() -> void:
	_hold_hands_up()
	# A finished gesture holds its last frame, so put everyone back to rest once it's done.
	var votes = controller.votes
	var gestures := GestureList.get_list().actions()
	for animation in [controller.leader_animation, controller.player.animation_player] + votes.npc_animations + votes.friend_animations:
		if animation.is_playing() or _kept_up.has(animation) or StringName(animation.assigned_animation) not in gestures:
			continue
		if animation == controller.player.animation_player:
			controller.player.perform_rhythm_action(&"rest")
		else:
			Poses.play(animation, &"default")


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
	var new_holds: Array[float] = []
	for index in keep:
		new_holds.append(holds[index])
		new_pattern.append(pattern[index])
		new_positions.append(gesture_positions[index])
	pattern.assign(new_pattern)
	original_indices.assign(keep)
	gesture_positions.assign(new_positions)
	holds.assign(new_holds)


func _block_width(index: int) -> float:
	# Each block on the bar is exactly as wide as its timing window, so what players see is what counts.
	return maxf(2.0 * _timing_window(index) / pass_duration * controller.lane.travel_width(), 2.0)


func _timing_window(index: int) -> float:
	# Keep timing windows separate when gestures are close together.
	var window := minf(input_window * (easy_timing_scale if GlobalAudio.easy_mode else 1.0), beat_seconds() * 0.45)
	if index > 0:
		window = minf(window, (gesture_positions[index] - gesture_positions[index - 1] - holds[index - 1]) * pass_duration * 0.45)
	if index + 1 < pattern.size():
		window = minf(window, (gesture_positions[index + 1] - gesture_positions[index]) * pass_duration * 0.45)
	return window


func on_rhythm_action(action: StringName) -> void:
	# Match the press to the nearest gesture on the bar, then check timing and action.
	if phase != &"response":
		return
	var lane = controller.lane
	var move := GestureList.get_list().find(action)
	var two_keys := move != null and move.is_two_keys()
	# Two keys together count from the moment of the first one.
	var time := elapsed
	if two_keys and elapsed - _last_press_time <= controller.player.two_keys_time + 0.05:
		time = _last_press_time
		if is_instance_valid(_last_press):
			_last_press.queue_free()
	# Show every press, even a wrong or offbeat one.
	_last_press = lane.plot_player_step(time / pass_duration, action)
	_last_press_time = time
	var beat := 0
	for index in range(1, pattern.size()):
		if absf(time - gesture_positions[index] * pass_duration) < absf(time - gesture_positions[beat] * pass_duration):
			beat = index
	# Presses outside every timing window are ignored, and the first press inside one decides it.
	if absf(time - gesture_positions[beat] * pass_duration) > _timing_window(beat) or results[beat] != "pending":
		return
	var wanted := GestureList.get_list().find(pattern[beat])
	if not two_keys and _first_key == &"" and wanted != null and action in wanted.two_keys:
		# The first of two keys: wait a moment for the other one.
		_first_key = action
		_first_key_beat = beat
		_first_key_time = time
		return
	_judge(beat, action, time)


# Decides a beat: what was pressed for it, and when.
func _judge(beat: int, action: StringName, time: float) -> void:
	_first_key = &""
	var lane = controller.lane
	var offset := time - gesture_positions[beat] * pass_duration
	if action == pattern[beat]:
		var long := holds[beat] > 0.0
		results[beat] = "holding" if long else "correct"
		var perfect := absf(offset) <= perfect_window
		combo += 1
		chapter_stats.beats += 1
		if perfect:
			_perfects += 1
			chapter_stats.perfects += 1
		_play_hit(perfect)
		lane.show_result(beat, "perfect" if perfect else "good")
		# Once you are singled out nobody reacts: no bounce, no combo.
		if not controller.votes.singled_out:
			hit.emit(perfect)
			lane.burst_bits(beat, perfect, controller.player)
			combo_changed.emit(combo)
		if long:
			_hold_perfect = perfect
			_hold_notes = 0
			controller.player.held_move = action
			keep_up(controller.player.animation_player, beat)
			controller.player.show_gesture_feedback(true)
			hold_started.emit(beat, action)
			return
	else:
		results[beat] = "wrong"
		_play_miss()
		lane.show_result(beat, "wrong")
	controller.player.show_gesture_feedback(results[beat] == "correct")
	beat_judged.emit(beat, results[beat], action)


func _gesture_count() -> int:
	return pattern.size() - pattern.count(&"rest")


func _play_hit(perfect: bool) -> void:
	# Singled out, your hits make no sound at all.
	if controller.votes.singled_out:
		return
	# The drum climbs a little with each hit in a row; a Perfect is brighter still.
	var pitch := minf(1.0 + combo_pitch_step * (combo - 1), combo_pitch_max) * (perfect_pitch if perfect else 1.0)
	var drum := GlobalAudio.playSound(LULLABY_HIT if lullaby else GlobalAudio.CORRECT_BEAT, false, hit_volume_db - (6.0 if lullaby else 0.0))
	if drum != null:
		drum.pitch_scale = pitch
	if perfect:
		GlobalAudio.playSound(GlobalAudio.PERFECT_SPARKLE, false, perfect_sparkle_db)


func _play_miss() -> void:
	chapter_stats.beats += 1
	chapter_stats.misses += 1
	GlobalAudio.playSound(GlobalAudio.ERROR_MISTAKE, true, miss_volume_db)
	if miss_music_dip_db > 0.0:
		GlobalAudio.dipMusic(miss_music_dip_db)
	if combo > 0:
		combo = 0
		combo_lost.emit()
		combo_changed.emit(0)


func restart() -> void:
	# Keep this level's pattern so retrying practices the same moves.
	# Clear attempt state; keep the accumulated NPC pointing and first-defense flag.
	var player = controller.player
	_restarts += 1
	var this_restart := _restarts
	set_process(false)
	controller.dialogue.stop_talking()
	controller.round_words.clear()
	elapsed = 0.0
	current_beat = -1
	results.fill("pending")
	_kept_up.clear()
	player.held_move = &""
	combo = 0
	_perfects = 0
	_first_key = &""
	_last_press_time = -10.0
	combo_changed.emit(0)
	controller.votes.pointing_npc_animation = null
	controller.votes.reacted_this_attempt = false
	player.rhythm_input_enabled = false
	controller.dialogue.skip_enabled = true
	player.free_gesturing_enabled = false
	player.perform_rhythm_action(&"rest")
	player.reset_gesture_feedback()
	controller.votes.end_mistake_faces()
	controller.play_pose(&"default")
	phase = &"leader"
	play_followers_pose(&"default")
	controller.votes.clear_selections()
	controller.lane.reset_round()
	controller.votes.update_vote_icons()
	await _teach_new_gestures()
	if this_restart == _restarts:
		_start_leader()


func _start_leader() -> void:
	phase = &"leader"
	_last_tick = -1
	bpm = controller.song_bpm()
	pass_duration = beats * beat_seconds()
	controller.lane.show_beats(beats)
	controller.lane.visible = true
	# Begin on one of the song's own beats.
	var song := _song_beat()
	_song_clock = fposmod(song, 1.0) if song >= 0.0 else 0.0
	_turn_start = ceilf(_song_clock) + beats_before_leader
	elapsed = (_song_clock - _turn_start) * beat_seconds()
	controller.round_words.show_watch()
	set_process(true)


func _teach_new_gestures() -> void:
	# The card shows each new gesture with its key and waits until the player has tried it.
	var new_gestures: Array[StringName] = []
	for action in pattern:
		if action != &"rest" and action not in _known_gestures:
			new_gestures.append(action)
			_known_gestures.append(action)
	var first_hold := -1 if _knows_holds else holds.find_custom(func(hold: float) -> bool: return hold > 0.0)
	if first_hold >= 0:
		_knows_holds = true
	if (new_gestures.is_empty() and first_hold < 0) or not teach_new_gestures:
		return
	phase = &"new_gesture"
	var player = controller.player
	player.free_gesturing_enabled = true
	var pictures: Dictionary = controller.lane.pose_textures
	var teacher: AnimationPlayer = controller.current_chapter().move_teacher()
	if teacher != controller.leader_animation:
		pictures = await controller.lane.pictures_of(teacher.get_parent())
	if not new_gestures.is_empty():
		await controller.new_gestures.show_gestures(new_gestures, pictures)
	# The first long block gets a card of its own.
	if first_hold >= 0:
		await controller.new_gestures.show_hold(pattern[first_hold], pictures)
	player.free_gesturing_enabled = false
	player.perform_rhythm_action(&"rest")
	controller.votes.clear_selections()
	controller.play_pose(&"default")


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
