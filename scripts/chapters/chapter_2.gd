extends "res://scripts/chapters/chapter.gd"

# Chapter 2 "The Odd One Out": one NPC can't keep up. Each cleared round adds a vote against
# them, and once everyone else has voted, the group pressures the player to point too.
# The player can point at them, at Friend, at the Leader or at themselves, stand up for them or stay quiet,
# and each one plays out differently.

# The NPC who can't keep up (relative to this node), and which beats (0-based) they come in late on.
@export var odd_one_out_path: NodePath = ^"../../Group/NPC3"
# The one you sat with in the first break is the odd one out. If that was Friend, it's anyone from the group at
# random. When this is off, it's always the path above.
@export var choose_from_enemy_group: bool = true
@export var odd_one_out_late_on_every_beat: bool = true
# Only used when the option above is off.
@export var odd_one_out_late_beats: Array[int] = [1, 3]
# How late they are, in beats.
@export_range(0.1, 0.9, 0.05) var odd_one_out_lateness: float = 0.5
# The odd one out's face when the player stood up for them, and when the player stayed quiet.
@export var thankful_face: StringName = &"content"
@export var let_down_face: StringName = &"teary"
# Friend's face after both of you stayed quiet, and after you pointed at them instead.
@export var friend_quiet_face: StringName = &"guilty"
@export var friend_hurt_face: StringName = &"lonely"


# Which round this is, from 0. However many NPCs there are, everyone has voted after the last one.
var round_index: int = 0


# As many rounds as there are levels, or fewer when only a few NPCs can vote.
func round_count() -> int:
	return clampi(votes.odd_vote_pool(), 1, maxi(levels.size(), 1))


func someone_is_bullied() -> bool:
	return true


func start() -> void:
	if choose_from_enemy_group and not votes.npc_animations.is_empty():
		votes.odd_one_out = votes.npc_animations.pick_random().get_parent() as Node2D
		var sat_together: Node2D = controller.break_time.person_from_break(0)
		if sat_together != null and sat_together != votes.friend:
			votes.odd_one_out = sat_together
	if votes.odd_one_out == null or not load_round(0):
		push_warning("Chapter 2 needs a level and an odd one out NPC.")
		return
	# Chapter 1's conclusion: anyone still pointing at the player lowers their hand.
	var chapter_two_odd_one_out: Node2D = votes.odd_one_out
	votes.odd_one_out = null
	await votes.lower_hands_one_by_one()
	votes.odd_one_out = chapter_two_odd_one_out
	# Lines with [them] in it are about this person from now on.
	dialogue.them_name = controller.break_time.name_of(chapter_two_odd_one_out)
	round_index = 0
	controller.chapter = 2
	controller.background.set_chapter(controller.chapter)
	await controller.chapter_label.announce("Chapter [b]2 : [/b][i]The Odd One Out")
	await say(&"ChapterTwoIntro")
	controller.save_checkpoint()
	rhythm.restart()


# The silent round: the last round before the group turns on the odd one out.
# The music cuts out on your turn and you keep the beat alone while everyone stares.
@export var silent_round: bool = true
@export var stare_face: StringName = &"skeptical"
var _silent_now: bool = false


func _is_silent_round() -> bool:
	return silent_round and round_index == round_count() - 1


func on_response_started() -> void:
	if not _is_silent_round() or _silent_now:
		return
	_silent_now = true
	GlobalAudio.fadeMusic(true, 0.25)
	for animation in votes.npc_animations + votes.friend_animations:
		animation.get_parent().get_node("FaceSprites").set_face_expression(stare_face)


func _end_silence() -> void:
	if not _silent_now:
		return
	_silent_now = false
	GlobalAudio.fadeMusic(false, 0.6)
	for animation in votes.npc_animations + votes.friend_animations:
		animation.get_parent().get_node("FaceSprites").set_face_expression(&"default")


func on_round_failed() -> void:
	_end_silence()
	super()


func reset() -> void:
	_end_silence()
	round_index = 0
	super()


func on_response_beat(index: int, action: StringName) -> void:
	if is_late_beat(index):
		play_late_pose(&"default" if action == &"rest" else action, index)


func is_late_beat(index: int) -> bool:
	# Late beats are counted in the full level, so they still line up when easy mode drops gestures.
	var full_index: int = rhythm.original_indices[index] if index < rhythm.original_indices.size() else index
	return odd_one_out_late_on_every_beat or full_index in odd_one_out_late_beats


func play_late_pose(animation: StringName, index: int = -1) -> void:
	# The odd one out holds still on the beat, then catches up a moment too late.
	if votes.odd_one_out == null:
		return
	var odd_animation := votes.odd_one_out.get_node("AnimationPlayer") as AnimationPlayer
	Poses.play(odd_animation, &"default")
	# They know they missed it: each mistake this round looks worse than the last.
	votes.show_mistake_face(votes.odd_one_out)
	var late: float = odd_one_out_lateness * rhythm.beat_seconds()
	await get_tree().create_timer(late).timeout
	if rhythm.phase == &"response":
		Poses.play(odd_animation, animation)
		rhythm.keep_up(odd_animation, index, late)


func on_round_cleared() -> void:
	_end_silence()
	# The odd one out kept messing up, so more NPCs start pointing at them.
	# Once only Friend and the player are left, the group pressures the player.
	round_index += 1
	var votes_by_now := ceili(float(votes.odd_vote_pool()) * round_index / round_count())
	await votes.add_odd_accuser(true, votes_by_now - votes.odd_votes)
	if round_index == 1 and votes.odd_one_out == controller.break_time.person_from_break(0):
		await dialogue.think(dialogue.messages.get_message(&"ThatIsThem").text)
	if round_index >= round_count():
		_run_peer_pressure()
		return
	load_round(round_index)
	rhythm.restart()


func _run_peer_pressure() -> void:
	# The player kept up, but the odd one out didn't. The group wants the player to point.
	rhythm.phase = &"pressure"
	var odd_one_out: Node2D = votes.odd_one_out
	var odd_animation := odd_one_out.get_node("AnimationPlayer") as AnimationPlayer
	var group: Array[AnimationPlayer] = []
	for animation in votes.npc_animations:
		if animation != odd_animation:
			group.append(animation)
	# Friend waits to see what the player does, and only points if the player does.
	votes.odd_accuser_animations = group.duplicate()
	for animation in votes.friend_animations:
		Poses.play(animation, &"default")
	Poses.play(odd_animation, &"default")
	# The whole group accuses them at once, so they already have several votes.
	odd_one_out.get_node("FaceSprites").set_default_face_expression(votes.odd_face_more_votes)
	votes.reaim_accusers()
	votes.slide_seat(odd_one_out, votes.odd_accuser_animations.size())
	await say(&"OddAccusation", dialogue.get_speaker_for_character(group[0].get_parent()))
	# Your happy face from the round is gone: this isn't a moment to smile.
	player.reset_gesture_feedback()
	# Then every hand goes down, and they all look at you: they point where you point.
	votes.clear_selections()
	player.perform_rhythm_action(&"rest")
	votes.watch_player()
	# An NPC teaches pointing, then Friend adds that you can also stand up for them or stay quiet.
	# Each choice joins the list on the screen as it is explained, and works from then on.
	# The ring only starts closing after the Leader's line.
	var teacher: StringName = dialogue.get_speaker_for_character(group[1 % group.size()].get_parent())
	controller.choice.open(odd_one_out, [&"point"] as Array[StringName])
	await controller.choice.say(&"PointTutorial", teacher)
	controller.choice.open(odd_one_out)
	await controller.choice.say(&"StandTutorial")
	var made: StringName = await votes.run_pressure(&"Pakikisama")
	rhythm.phase = &"chapter_end"
	player.free_gesturing_enabled = false
	dialogue.stop_talking()
	match made:
		&"point":
			await _play_gave_in_ending(group)
		&"friend":
			await _play_pointed_at_friend_ending(odd_one_out)
		&"stand":
			await _play_held_out_ending(group)
		&"leader", &"self":
			await _play_turned_on_you_ending(made)
		_:
			await _play_quiet_ending()
	# In the break they talk about what you did.
	controller.break_time.chapter_two_choice = &"stand" if made in [&"leader", &"self"] else made
	controller.break_time.chapter_two_person = controller.break_time.name_of(odd_one_out)
	await controller.break_time.start()
	controller.chapters[2].start()


func _play_gave_in_ending(group: Array[AnimationPlayer]) -> void:
	# The group got what it wanted: everyone points at the odd one out, who slides further out.
	# Friend follows the player's lead and points too. Neither of them feels good about it.
	player.gave_in = true
	votes.pointing_npc_animations.clear()
	votes.odd_accuser_animations = group + votes.friend_animations
	player.set_pointing_pressure(0, votes.npc_animations.size())
	player.show_story_face(player.gave_in_moment_face)
	for animation in votes.friend_animations:
		animation.get_parent().get_node("FaceSprites").set_default_face_expression(&"sad_level_2")
	# The player's point, and Friend's after it, are votes too: everyone has voted now.
	for voter in [player] + votes.friend_animations.map(func(animation): return animation.get_parent()):
		if not votes.odd_voters.has(voter):
			votes.odd_voters.append(voter)
	votes.odd_votes = votes.odd_voters.size()
	votes.reaim_accusers()
	votes.slide_player_seat(0)
	votes.exclude(votes.odd_one_out)
	await controller.choice.remember(votes.odd_one_out)
	await say(&"GaveInLeader")
	# Only remind the player of being pointed at if it actually happened to them.
	await say(&"GaveInFriend" if votes.player_was_pointed_at else &"GaveInFriendNeverPointedAt")


func _play_pointed_at_friend_ending(spared: Node2D) -> void:
	# Everyone copied the player's finger, so now it's Friend they point at. The odd one out is safe, and
	# Friend keeps their seat for now, but they won't forget it.
	var friend: Node2D = votes.friend
	player.gave_in = true
	player.show_story_face(player.gave_in_moment_face)
	friend.get_node("FaceSprites").set_default_face_expression(friend_hurt_face)
	friend.get_node("FaceSprites").set_face_expression(&"default")
	await say(&"PointedAtFriend")
	await controller.choice.remember(friend)
	await say(&"PointedAtFriendLeader")
	await say(&"PointedAtFriendOdd", dialogue.get_speaker_for_character(spared))
	spared.get_node("FaceSprites").set_default_face_expression(&"default")


func _play_turned_on_you_ending(made: StringName) -> void:
	# The player took the odd one out's place, by pointing at the Leader or at themselves.
	var safe: Node2D = votes.odd_one_out
	await play_turned_on_you(made)
	safe.get_node("FaceSprites").set_default_face_expression(thankful_face)
	safe.get_node("FaceSprites").become_ally()
	await controller.choice.remember(safe)
	if made == &"leader":
		await say(&"PointedAtLeaderFriend")
	else:
		await say(&"ItWasMeOdd", dialogue.get_speaker_for_character(safe))
	controller.unlock(&"flower")


func _play_held_out_ending(group: Array[AnimationPlayer]) -> void:
	# Friend sees the player refuse and lowers their hand. The group doesn't:
	# standing up costs the player, so the group splits its pointing between them and the odd one out.
	player.stood_up = true
	for animation in votes.friend_animations:
		votes.odd_accuser_animations.erase(animation)
		Poses.play(animation, &"default")
	player.stand_up(controller.choice.stand_action)
	controller.crack_leader_mask()
	# You stood up for them, so the odd one out is on your side now.
	votes.odd_one_out.get_node("FaceSprites").set_default_face_expression(thankful_face)
	votes.odd_one_out.get_node("FaceSprites").become_ally()
	await controller.choice.remember(votes.odd_one_out)
	await say(&"HeldOutPlayer")
	player.lower_hands()
	await say(&"HeldOutFriend")
	votes.pointing_npc_animations.clear()
	votes.odd_accuser_animations.clear()
	for index in group.size():
		if index % 2 == 0:
			votes.pointing_npc_animations.append(group[index])
		else:
			votes.odd_accuser_animations.append(group[index])
	votes.reaim_accusers()
	player.set_pointing_pressure(votes.pointing_npc_animations.size(), votes.npc_animations.size())
	votes.slide_player_seat(votes.pointing_npc_animations.size())
	await say(&"HeldOutHook")
	controller.unlock(&"flower")


func _play_quiet_ending() -> void:
	# Nobody said anything, so the group does it without you. What hurts the odd one out isn't the ones
	# who pointed, but that you only watched. Friend copied you, and stayed quiet too.
	player.times_quiet += 1
	await votes.follow_leader()
	player.show_story_face(player.stayed_quiet_face)
	for animation in votes.friend_animations:
		animation.get_parent().get_node("FaceSprites").set_default_face_expression(friend_quiet_face)
	await say(&"QuietLeader")
	var left_alone: Node2D = votes.odd_one_out
	left_alone.get_node("FaceSprites").set_default_face_expression(let_down_face)
	await say(&"QuietOdd", dialogue.get_speaker_for_character(left_alone))
	votes.exclude(left_alone)
	left_alone.get_node("FaceSprites").set_default_face_expression(let_down_face)
	await controller.choice.remember(left_alone)
	await say(&"QuietFriend")
