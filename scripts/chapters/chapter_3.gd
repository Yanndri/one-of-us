extends "res://scripts/chapters/chapter.gd"

# Chapter 3 "Follow My Lead": now Friend can't keep up. Round 1 Friend messes up, round 2 the group
# turns on Friend and the player steps in, then help rounds where Friend copies the player's hits.

const Rhythm = preload("res://scripts/rhythm.gd")

# 0 = Friend first messes up, 1 = group turns on Friend, 2 = the help round.
var round_index: int = 0
# In the help round Friend copies the player: every beat the player lands, Friend lands too.
var help_round: bool = false
# The player begged for one more chance with everyone pointing at them.
var last_chance: bool = false


func reset() -> void:
	if rhythm != null and rhythm.lullaby:
		_set_lullaby(false)
	help_round = false
	last_chance = false
	round_index = 0


func start() -> void:
	if votes.friend_animations.is_empty() or not load_round(0):
		push_warning("Chapter 3 needs a Friend and a level.")
		return
	# Chapter 2's conclusion: everyone still pointing lowers their hand.
	await votes.lower_hands_one_by_one()
	controller.chapter = 3
	# The one you stood up for in Chapter 2 is on your side: they don't vote against Friend.
	votes.allies_can_vote = false
	round_index = 0
	help_round = false
	# This time the one who can't keep up is Friend.
	votes.odd_one_out = votes.friend_animations[0].get_parent() as Node2D
	votes.odd_one_out.get_node("FaceSprites").set_default_face_expression(&"default")
	controller.inner_color.set_chapter(controller.chapter)
	await controller.chapter_label.announce("Chapter [b]3 : [/b][i]Follow My Lead")
	await say(&"ChapterThreeIntro")
	controller.save_checkpoint()
	rhythm.restart()


func on_response_beat(index: int, _action: StringName) -> void:
	_play_friend_beat(index)


func on_beat_judged(index: int, result: String, action: StringName) -> void:
	if not help_round:
		return
	if result == "missed":
		_play_friend_pose(_wrong_gesture(rhythm.pattern[index]))
	else:
		# Friend follows the player's lead, right or wrong.
		_play_friend_pose(action if result == "correct" else _wrong_gesture(rhythm.pattern[index]))
	if result != "correct":
		votes.show_mistake_face(votes.friend)


func on_response_started() -> void:
	_set_lullaby(help_round)
	if help_round and not votes.odd_accuser_animations.is_empty():
		dialogue.play_line(&"C3Heckle", -1.0, dialogue.get_speaker_for_character(votes.odd_accuser_animations[0].get_parent()))


# The help rounds are the lullaby: the music goes soft and far away, hits chime gently,
# and everyone rocks slowly, matching Friend's sad, careful mood.
@export var lullaby_cutoff_hz: float = 900.0


func _set_lullaby(on: bool) -> void:
	if rhythm.lullaby == on:
		return
	rhythm.lullaby = on
	GlobalAudio.muffleMusic(on, lullaby_cutoff_hz, 1.2)


func on_round_failed() -> void:
	if help_round:
		# A slip while helping just means trying again together, with no new accuser.
		_retry_help_round()
	else:
		super()


func _play_friend_beat(beat: int) -> void:
	var action: StringName = rhythm.pattern[beat]
	if not help_round:
		# Friend can't keep up: every move comes out wrong, and their face shows it.
		_play_friend_pose(_wrong_gesture(action))
		votes.show_mistake_face(votes.friend)
	elif rhythm.results[beat] == "correct":
		# The player already landed this beat early, so Friend has it too.
		_play_friend_pose(action)
	else:
		# Friend waits to see what the player does.
		_play_friend_pose(&"default")


func _play_friend_pose(animation: StringName) -> void:
	for friend_animation in votes.friend_animations:
		Poses.play(friend_animation, animation)


func _wrong_gesture(action: StringName) -> StringName:
	var choices := GestureList.get_list().random_actions()
	choices.erase(action)
	return choices.pick_random()


func on_round_cleared() -> void:
	if round_index == 0:
		# Friend messed up, so one NPC votes against them, the same rule as Chapter 2.
		await votes.add_odd_accuser()
		await say(&"C3Worried")
	elif round_index == 1:
		# Friend messed up again: another NPC votes, and the player steps in.
		await votes.add_odd_accuser()
		await say(&"C3FollowMyLead")
		await say(&"C3FriendAgrees")
		help_round = true
	else:
		await _play_help_success()
		return
	round_index += 1
	load_round(round_index)
	rhythm.restart()


func _retry_help_round() -> void:
	player.free_gesturing_enabled = false
	# They already had their one more chance: now the player is the one singled out.
	if last_chance:
		await controller.game_over(&"C3SingledOutForFriend")
		return
	# Friend copied the mistake, so it counts against them like any other mess-up.
	if votes.odd_votes < votes.odd_vote_pool():
		await votes.add_odd_accuser()
	# Once everyone has voted, the group turns to the player: point at your friend.
	if votes.odd_votes >= votes.odd_vote_pool():
		await _run_friend_pressure()
		return
	await say(&"C3Again")
	rhythm.restart()


func _run_friend_pressure() -> void:
	# Chapter 2's pressure, aimed at Friend. Clicking Friend gives in; waiting it out holds out.
	rhythm.phase = &"pressure"
	player.free_gesturing_enabled = true
	votes.clear_selections()
	votes.update_vote_icons()
	await say(&"C3PointAtFriend")
	# One more NPC turns from Friend to the player each time. Friend's votes stay.
	var gave_in: bool = await votes.run_pressure(func(_index: int) -> AnimationPlayer:
		for animation in votes.npc_animations:
			if not votes.pointing_npc_animations.has(animation) and votes.can_vote(animation):
				return animation
		return null
	)
	dialogue.stop_talking()
	player.free_gesturing_enabled = false
	if gave_in:
		player.gave_in = true
		_set_lullaby(false)
		await _play_friend_excluded_ending()
		return
	# Held out with everyone pointing at the player: they ask for one last help round.
	if votes.pointing_npc_animations.size() >= votes.voter_count():
		last_chance = true
		await say(&"C3OneMoreChance")
		await say(&"C3LastChance")
		rhythm.restart()
		return
	# Otherwise another help round. Whoever turned on the player keeps pointing at them.
	await say(&"C3StillWithMe")
	rhythm.restart()


func _play_friend_excluded_ending() -> void:
	# The player pointed at Friend: everyone has voted, so Friend is out.
	rhythm.phase = &"chapter_end"
	if not votes.odd_voters.has(player):
		votes.odd_voters.append(player)
	votes.odd_votes = votes.odd_voters.size()
	# The group has what it wanted, so nobody points at the player any more.
	for animation in votes.pointing_npc_animations:
		votes.odd_accuser_animations.append(animation)
	votes.pointing_npc_animations.clear()
	player.set_pointing_pressure(0, votes.npc_animations.size())
	player.show_story_face(player.gave_in_moment_face)
	votes.reaim_accusers()
	votes.slide_player_seat(0)
	votes.slide_seat(votes.odd_one_out, votes.odd_votes + 1)
	votes.exclude(votes.odd_one_out)
	await say(&"C3GaveInLeader")
	await say(&"C3FriendBetrayed")
	controller.chapters[3].start()


func _play_help_success() -> void:
	# Friend kept up. One by one, the group lowers their hands, and Friend comes back to the table.
	help_round = false
	_set_lullaby(false)
	controller.crack_leader_mask()
	# The group has softened: from now on, anyone who points does it with a guilty face.
	votes.group_softened = true
	rhythm.phase = &"chapter_end"
	await say(&"C3Thanks")
	await votes.lower_hands_one_by_one()
	# One of the group says it, not the good guy who was on your side all along.
	var speaker_animation: AnimationPlayer = votes.npc_animations[0]
	for animation in votes.npc_animations:
		if votes.can_vote(animation):
			speaker_animation = animation
			break
	await say(&"C3GroupSoftens", dialogue.get_speaker_for_character(speaker_animation.get_parent()))
	await say(&"C3LeaderReconsiders")
	controller.chapters[3].start()
