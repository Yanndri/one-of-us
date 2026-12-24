extends "res://scripts/chapters/chapter.gd"

# Chapter 3 "Follow My Lead": now Friend can't keep up. Round 1 Friend messes up, and after round 2 the
# group wants the player to point at Friend. Standing up for Friend leads to help rounds, where Friend
# copies the player's hits. Pointing at the Leader or at yourself does too, but then everyone is on you already.
# Pointing at Friend or staying quiet means Friend is pushed out.

const Rhythm = preload("res://scripts/rhythm.gd")

# 0 = Friend first messes up, 1 = group turns on Friend, 2 = the help round.
var round_index: int = 0
# In the help round Friend copies the player: every beat the player lands, Friend lands too.
var help_round: bool = false
# The player begged for one more chance with everyone pointing at them.
var last_chance: bool = false
# How many times the player stood up for Friend. Each time costs one more NPC pointing at them.
var times_stood_up: int = 0
# Friend's face when you stand up for them, and when you stay quiet.
@export var thankful_face: StringName = &"smile"
@export var let_down_face: StringName = &"teary"
# Friend's face at the start when you pointed at them in Chapter 2. One of the group still points at them then.
@export var hurt_face: StringName = &"lonely"


func reset() -> void:
	if rhythm != null and rhythm.lullaby:
		_set_lullaby(false)
	help_round = false
	last_chance = false
	times_stood_up = 0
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
	votes.odd_one_out.get_node("FaceSprites").set_default_face_expression(hurt_face if _pointed_at_friend_before() else &"default")
	controller.background.set_chapter(controller.chapter)
	await controller.chapter_label.announce("Chapter [b]3 : [/b][i]Follow My Lead")
	await say(&"ChapterThreeIntro")
	controller.save_checkpoint()
	await before_first_round()
	rhythm.restart()


func _pointed_at_friend_before() -> bool:
	return controller.break_time.chapter_two_choice == &"friend"


func before_first_round() -> void:
	if _pointed_at_friend_before():
		await votes.add_odd_accuser(false, 1)


func someone_is_bullied() -> bool:
	# In the help round Friend kept up with you, and that is something to be happy about.
	return not help_round


func move_teacher() -> AnimationPlayer:
	# The move with two keys is Friend's own.
	return votes.friend_animations[0] if help_round and not votes.friend_animations.is_empty() else super()


func on_response_beat(index: int, _action: StringName) -> void:
	_play_friend_beat(index)


func on_beat_judged(index: int, result: String, action: StringName) -> void:
	if not help_round:
		return
	if result == "correct" and rhythm.holds[index] > 0.0:
		# Their hands went up with yours, when you started holding.
		return
	if result == "missed":
		_play_friend_pose(_wrong_gesture(rhythm.pattern[index]))
	else:
		# Friend follows the player's lead, right or wrong.
		_play_friend_pose(action if result == "correct" else _wrong_gesture(rhythm.pattern[index]))
	if result != "correct":
		votes.show_mistake_face(votes.friend)


# A long block: Friend puts their hands up with you and keeps them there as long as you do.
func on_hold_started(index: int, action: StringName) -> void:
	if help_round:
		_play_friend_pose(action)
		for friend_animation in votes.friend_animations:
			rhythm.keep_up(friend_animation, index)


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
	elif rhythm.results[beat] in ["correct", "holding"]:
		# The player already landed this beat early, so Friend has it too.
		_play_friend_pose(action)
		for friend_animation in votes.friend_animations:
			rhythm.keep_up(friend_animation, beat)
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
		# Friend messed up, so the group votes against them, the same rule as Chapter 2.
		await votes.add_odd_accuser(true, _votes_per_step())
		await say(&"C3Worried")
	elif round_index == 1:
		# Friend messed up again: more votes, and now the player has to choose.
		await votes.add_odd_accuser(true, _votes_per_step())
		await _run_friend_pressure()
		return
	else:
		await _play_help_success()
		return
	round_index += 1
	load_round(round_index)
	rhythm.restart()


# How many NPCs turn at a time. With a bigger group it's more at once, so the chapter doesn't get longer.
@export_range(1, 12, 1) var steps_until_everyone: int = 4


func _votes_per_step() -> int:
	return votes.votes_per_step(steps_until_everyone)


func _retry_help_round() -> void:
	player.free_gesturing_enabled = false
	# They already had their one more chance: now the player is the one singled out.
	if last_chance:
		await controller.game_over(&"C3SingledOutForFriend")
		return
	# Friend copied the mistake, so it counts against them like any other mess-up.
	if votes.odd_votes < votes.odd_vote_pool():
		await votes.add_odd_accuser(true, _votes_per_step())
	# Once everyone has voted, the group turns to the player: point at your friend.
	if votes.odd_votes >= votes.odd_vote_pool():
		await _run_friend_pressure()
		return
	await say(&"C3Again")
	rhythm.restart()


func _run_friend_pressure() -> void:
	# Chapter 2's pressure, aimed at Friend: point at them, stand up for them or stay quiet.
	rhythm.phase = &"pressure"
	player.free_gesturing_enabled = true
	votes.clear_selections()
	votes.update_vote_icons()
	# Friend's votes stay, whatever the player does.
	var made: StringName = await votes.run_pressure(&"C3PointAtFriend")
	rhythm.phase = &"chapter_end"
	dialogue.stop_talking()
	player.free_gesturing_enabled = false
	if made in [&"leader", &"self"]:
		# Now everyone is on the player already, so there is one more chance and that's it.
		await play_turned_on_you(made)
	if made in [&"stand", &"leader", &"self"]:
		await _play_stood_up_for_friend(made)
		return
	_set_lullaby(false)
	if made == &"point":
		await _play_friend_excluded_ending()
	else:
		await _play_friend_left_alone_ending()


# The next NPC who isn't pointing at the player yet: first anyone with their hands down.
func _next_to_turn() -> AnimationPlayer:
	var still_free: Array = votes.npc_animations.filter(func(animation: AnimationPlayer) -> bool:
		return votes.can_vote(animation) and not votes.pointing_npc_animations.has(animation))
	for animation in still_free:
		if not votes.odd_accuser_animations.has(animation):
			return animation
	return still_free[0] if not still_free.is_empty() else null


func _play_stood_up_for_friend(made: StringName) -> void:
	# Friend stays, and copies the player in the next round. But standing up costs the player:
	# more NPCs point at them each time.
	player.stood_up = true
	times_stood_up += 1
	votes.friend.get_node("FaceSprites").set_default_face_expression(thankful_face)
	if made == &"stand":
		player.stand_up(controller.choice.stand_action)
	await controller.choice.remember(votes.friend)
	while votes.pointing_npc_animations.size() < mini(times_stood_up * _votes_per_step(), votes.voter_count()):
		votes.turn_on_player(_next_to_turn())
		await get_tree().create_timer(votes.hand_lower_interval).timeout
	player.lower_hands()
	votes.slide_player_seat(votes.pointing_npc_animations.size())
	if votes.pointing_npc_animations.size() >= votes.voter_count():
		# Everyone is pointing at the player now: they ask for one last help round.
		last_chance = true
		await say(&"C3OneMoreChance")
		await say(&"C3LastChance")
	elif help_round:
		await say(&"C3StillWithMe")
	if not help_round:
		await say(&"C3FollowMyLead")
		await say(&"C3FriendAgrees")
		await say(&"C3OurMove")
		help_round = true
		round_index = 2
		load_round(round_index)
	rhythm.restart()


func _play_friend_left_alone_ending() -> void:
	# The player said nothing, so Friend is pushed out without them.
	var again: bool = player.times_quiet > 0
	player.times_quiet += 1
	await votes.follow_leader()
	player.show_story_face(player.stayed_quiet_face)
	votes.friend.get_node("FaceSprites").set_default_face_expression(let_down_face)
	await say(&"C3FriendQuietAgain" if again else &"C3FriendQuiet")
	await say(&"C3QuietLeader")
	votes.exclude(votes.friend)
	votes.friend.get_node("FaceSprites").set_default_face_expression(let_down_face)
	await controller.choice.remember(votes.friend)
	controller.chapters[3].start()


func _play_friend_excluded_ending() -> void:
	# The player pointed at Friend: everyone has voted, so Friend is out.
	player.gave_in = true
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
	votes.exclude(votes.odd_one_out)
	await controller.choice.remember(votes.friend)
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
	controller.stage_effects.relief()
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
