extends "res://scripts/chapters/chapter.gd"

# Chapter 2 "The Odd One Out": one NPC can't keep up. Each cleared round adds a vote against
# them, and once everyone else has voted, the group pressures the player to point too.

# The NPC who can't keep up (relative to this node), and which beats (0-based) they come in late on.
@export var odd_one_out_path: NodePath = ^"../../NPC3"
# Pick a random member of the Enemy group to be the odd one out each time Chapter 2 starts (ignores the path above).
@export var choose_from_enemy_group: bool = true
@export var odd_one_out_late_on_every_beat: bool = true
# Only used when the option above is off.
@export var odd_one_out_late_beats: Array[int] = [1, 3]
# How late they are, in beats.
@export_range(0.1, 0.9, 0.05) var odd_one_out_lateness: float = 0.5
# Seconds the "point at this guy" tutorial waits for a first click before the pressure starts anyway.
@export_range(1.0, 60.0, 1.0) var point_tutorial_time: float = 20.0

# Chapter 3 can read this: true if the player pointed at the odd one out.
var gave_in_to_pressure: bool = false


func start() -> void:
	if choose_from_enemy_group and not votes.npc_animations.is_empty():
		votes.odd_one_out = votes.npc_animations.pick_random().get_parent() as Node2D
	if votes.odd_one_out == null or not load_round(0):
		push_warning("Chapter 2 needs a level and an odd one out NPC.")
		return
	# Chapter 1's conclusion: anyone still pointing at the player lowers their hand.
	var chapter_two_odd_one_out: Node2D = votes.odd_one_out
	votes.odd_one_out = null
	await votes.lower_hands_one_by_one()
	votes.odd_one_out = chapter_two_odd_one_out
	controller.chapter = 2
	controller.inner_color.set_chapter(controller.chapter)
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
	return silent_round and votes.odd_votes == votes.npc_animations.size() - 2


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
	super()


func on_response_beat(index: int, action: StringName) -> void:
	if is_late_beat(index):
		play_late_pose(&"default" if action == &"rest" else action)


func is_late_beat(index: int) -> bool:
	# Late beats are counted in the full level, so they still line up when easy mode drops gestures.
	var full_index: int = rhythm.original_indices[index] if index < rhythm.original_indices.size() else index
	return odd_one_out_late_on_every_beat or full_index in odd_one_out_late_beats


func play_late_pose(animation: StringName) -> void:
	# The odd one out holds still on the beat, then catches up a moment too late.
	if votes.odd_one_out == null:
		return
	var odd_animation := votes.odd_one_out.get_node("AnimationPlayer") as AnimationPlayer
	Poses.play(odd_animation, &"default")
	# They know they missed it: each mistake this round looks worse than the last.
	votes.show_mistake_face(votes.odd_one_out)
	await get_tree().create_timer(odd_one_out_lateness * rhythm.beat_seconds()).timeout
	if rhythm.phase == &"response":
		Poses.play(odd_animation, animation)


func on_round_cleared() -> void:
	_end_silence()
	# The odd one out kept messing up, so one more NPC starts pointing at them.
	# Once only Friend and the player are left, the group pressures the player.
	await votes.add_odd_accuser()
	if votes.odd_votes >= votes.npc_animations.size() - 1:
		_run_peer_pressure()
		return
	# The next round: one per vote so far.
	load_round(votes.odd_votes)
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
	# An NPC teaches pointing. The countdown only starts once the player has pointed at someone.
	var teacher: StringName = dialogue.get_speaker_for_character(group[1 % group.size()].get_parent())
	# Don't clear selections here: a player who points early, during the accusation line,
	# should still get a reaction instead of having their click silently erased.
	dialogue.play_line(&"PointTutorial", -1.0, teacher)
	var first_target: Node = await votes.wait_for_any_click(point_tutorial_time)
	var gave_in := first_target == odd_one_out
	if not gave_in:
		# Keep the player's point and outline visible, so the click clearly registered.
		# If the time ran out with no click, skip straight to the pressure.
		if first_target != null:
			await say(&"PointThemOut")
		await dialogue.play_line(&"Pakikisama")
		# Each pause without pointing turns one more NPC from the odd one out to the player.
		gave_in = await votes.run_pressure(func(index: int) -> AnimationPlayer: return group[index % group.size()])
	gave_in_to_pressure = gave_in
	if not gave_in:
		controller.unlock(&"flower")
		controller.crack_leader_mask()
	if gave_in:
		player.gave_in = true
	rhythm.phase = &"chapter_end"
	player.free_gesturing_enabled = false
	dialogue.stop_talking()
	if gave_in:
		await _play_gave_in_ending(group)
	else:
		await _play_held_out_ending(group)
	controller.chapters[2].start()


func _play_gave_in_ending(group: Array[AnimationPlayer]) -> void:
	# The group got what it wanted: everyone points at the odd one out, who slides further out.
	# Friend follows the player's lead and points too. Neither of them feels good about it.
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
	votes.slide_seat(votes.odd_one_out, votes.odd_accuser_animations.size() + 1)
	votes.exclude(votes.odd_one_out)
	await say(&"GaveInLeader")
	# Only remind the player of being pointed at if it actually happened to them.
	await say(&"GaveInFriend" if votes.player_was_pointed_at else &"GaveInFriendNeverPointedAt")


func _play_held_out_ending(group: Array[AnimationPlayer]) -> void:
	# Friend sees the player refuse and lowers their hand. The group doesn't:
	# standing up costs the player, so the group splits its pointing between them and the odd one out.
	for animation in votes.friend_animations:
		votes.odd_accuser_animations.erase(animation)
		Poses.play(animation, &"default")
	# You stood up for them, so the odd one out is on your side now.
	votes.odd_one_out.get_node("FaceSprites").become_ally()
	await say(&"HeldOutPlayer")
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
