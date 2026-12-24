extends "res://scripts/chapters/chapter.gd"

# Chapter 4 "One of Us": someone else slips, and the endings play out.
# Friend with you: the Leader learns and everyone plays together. Friend gone: point (become
# one of them), stand up for them (be left alone) or stay quiet (keep your seat and watch).
# If you also stood up for someone before, whoever you sat with in the second break stands up with you.
# Then you are not alone, and it ends together after all.

# Seconds the Leader takes to glide into Friend's seat in the ending where Friend is gone.
@export_range(0.1, 5.0, 0.1) var leader_glide_duration: float = 1.5
# How much further that pushes Friend away, in pixels.
@export_range(0.0, 200.0, 5.0) var friend_pushed_further: float = 60.0
# The Leader's mask (Leader/Body/Mask). It comes off in the "together" ending
# and floats onto the player in the "one of us" ending.
@export_range(0.1, 3.0, 0.1) var mask_off_duration: float = 1.0
@export_range(0.1, 3.0, 0.1) var mask_float_duration: float = 1.2
# The Leader's face once the mask comes off.
@export var leader_unmasked_face: StringName = &"smile"
# Everyone's resting face in the together ending.
@export var ending_together_face: StringName = &"content"
# Your face in the "one of us" ending while the Leader says you're one of them, before the mask.
@export var one_of_us_face: StringName = &"ashamed"
# Your face in the alone ending, when everyone turns on you.
@export var ending_alone_face: StringName = &"defeated"
# Your face while somebody does your handshake with you in front of everyone.
@export var handshake_face: StringName = &"smile"
# The face of whoever you stood up for in the alone ending.
@export var stood_up_for_face: StringName = &"guilty"
# Your face in the bystander ending, once everyone has their hands down, and how long that silence lasts.
@export var ending_bystander_face: StringName = &"lonely"
@export_range(0.0, 5.0, 0.1) var bystander_pause: float = 1.5

@onready var leader_mask: Sprite2D = get_node_or_null("../../Leader/Body/Mask")

# 0 = normal round, 1 = someone slips, 2 = final round together.
var round_index: int = 0
# The final round: a slip just means trying again together.
var final_round: bool = false

var leader_animation: AnimationPlayer:
	get:
		return controller.leader_animation


func reset() -> void:
	final_round = false
	round_index = 0


func start() -> void:
	await votes.lower_hands_one_by_one()
	controller.chapter = 4
	votes.allies_can_vote = true
	round_index = 0
	controller.chapters[2].help_round = false
	final_round = false
	votes.odd_one_out = null
	load_round(0)
	controller.background.set_chapter(controller.chapter)
	await controller.chapter_label.announce("Chapter [b]4 : [/b][i]One of Us")
	await say(&"ChapterFourIntro")
	controller.save_checkpoint()
	rhythm.restart()


func on_response_beat(index: int, action: StringName) -> void:
	# In the slip round, whoever slips comes in late, like Chapter 2's odd one out.
	var chapter_two = controller.chapters[1]
	if round_index == 1 and chapter_two.is_late_beat(index):
		chapter_two.play_late_pose(&"default" if action == &"rest" else action, index)


func on_round_failed() -> void:
	if final_round:
		_retry_final_round()
	else:
		super()


func someone_is_bullied() -> bool:
	return round_index == 1


func _friend_is_with_you() -> bool:
	return votes.friend != null and not votes.excluded.has(votes.friend)


func on_round_cleared() -> void:
	if round_index == 0:
		# Next round, someone at the table starts slipping.
		round_index = 1
		votes.odd_one_out = _who_slips()
		load_round(1)
		rhythm.restart()
	elif round_index == 1:
		await _vote_against_struggler()
		if _friend_is_with_you():
			await _play_leader_learns()
		else:
			await _run_final_pressure()
	else:
		await _play_ending_together()


# Anyone from the group, but not the one who may stand up with you.
func _who_slips() -> Node2D:
	var people: Array = votes.npc_animations.map(func(animation: AnimationPlayer) -> Node: return animation.get_parent())
	if people.size() > 1:
		people.erase(controller.break_time.helper())
	return people.pick_random()


func _vote_against_struggler() -> void:
	# The group votes against whoever slipped, one by one, until only the Leader's vote is missing.
	while votes.odd_votes < votes.odd_vote_pool():
		await votes.add_odd_accuser(votes.odd_votes == 0)
		await get_tree().create_timer(votes.hand_lower_interval).timeout
	# The Leader raises a hand to point too...
	votes.point_npc_at(leader_animation, votes.odd_one_out)
	await get_tree().create_timer(1.0).timeout


func _play_leader_learns() -> void:
	# Path A: Friend is with you, and the Leader learns from the two of you.
	await say(&"C4Remember")
	await say(&"C4PlayerHelp")
	# Whoever you sat with in the second break puts their hand down for your handshake.
	var helper: Node2D = controller.break_time.helper()
	if helper != null:
		await _do_handshake_with(helper, "with_you")
	await _leader_gives_in()


func _do_handshake_with(person: Node2D, line: String) -> void:
	votes.stop_pointing(person.get_node("AnimationPlayer"))
	person.get_node("FaceSprites").set_default_face_expression(&"default")
	await get_tree().create_timer(0.6).timeout
	await controller.break_time.they_say(person, controller.break_time.line_of(person, line))
	player.lower_hands()
	player.show_story_face(handshake_face)
	await controller.break_time.do_handshake(person)


func _leader_gives_in() -> void:
	# The Leader lowers his hand and takes off the mask as he realizes it.
	Poses.play(leader_animation, &"default")
	_take_off_leader_mask()
	await say(&"C4LeaderRealizes")
	await say(&"C4LeaderFollowMyLead")
	await votes.lower_hands_one_by_one()
	await _leader_takes_a_seat()
	await votes.welcome_back_excluded()
	# Free at last: the group loosens up and smiles for real.
	controller.free_the_group()
	# The final round: the one who slipped follows the Leader, and everyone plays together.
	final_round = true
	round_index = 2
	load_round(2)
	await say(&"C4Together")
	rhythm.restart()


# He always stood behind his empty seat, apart from everyone. Now he sits down, the same size as the rest.
func _leader_takes_a_seat() -> void:
	var leader := leader_animation.get_parent() as Node2D
	var group: Node2D = controller.get_node("../Group")
	votes.seats[leader] = group.leader_seat
	var sit := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	sit.tween_property(leader, "global_position", group.leader_seat, leader_glide_duration)
	sit.tween_property(leader, "scale", player.scale, leader_glide_duration)
	await sit.finished


func _retry_final_round() -> void:
	player.free_gesturing_enabled = false
	await say(&"C4Again")
	rhythm.restart()


# The group photo: everyone at the table, with anyone in `gone` torn off and lying apart.
# The line comes first, because the photo covers the speech bubble.
func _take_group_photo(gone: Array, line: StringName) -> void:
	var photo := controller.get_node_or_null("../Screen/GroupPhoto")
	if photo == null:
		return
	var group: Array = []
	for character in votes.seats:
		if character.visible and not gone.has(character) and not votes.excluded.has(character):
			group.append(character)
	# The Leader stands in the middle of the photo.
	var leader := leader_animation.get_parent()
	if group.has(leader):
		group.erase(leader)
		group.insert(group.size() / 2, leader)
	await say(line)
	await photo.take(group, gone)
	await photo.put_away()


func _play_ending_together() -> void:
	# Ending A: everyone made it through together.
	final_round = false
	rhythm.phase = &"chapter_end"
	await controller.round_words.wait_for_shout()
	# Everyone made it, so everyone can finally relax.
	for character in votes.seats:
		if not votes.excluded.has(character):
			character.get_node("FaceSprites").set_default_face_expression(ending_together_face)
	await say(&"C4EndingTogether")
	await _take_group_photo([], &"C4PhotoTogether")
	controller.record_ending("together")
	controller.show_reflection(&"ReflectionTogether")


func _run_final_pressure() -> void:
	# Path B: Friend is gone. The Leader expects the player to finish the vote.
	rhythm.phase = &"pressure"
	player.free_gesturing_enabled = true
	votes.clear_selections()
	votes.update_vote_icons()
	# Somebody only stands up with you if they saw you do it before.
	var helper: Node2D = controller.break_time.helper() if player.stood_up else null
	var made: StringName = await votes.run_pressure(&"C4YouKnow")
	dialogue.stop_talking()
	player.free_gesturing_enabled = false
	rhythm.phase = &"chapter_end"
	match made:
		&"point":
			player.gave_in = true
			await _play_ending_one_of_us()
		&"stand", &"leader", &"self":
			await _stand_up_alone(made, helper)
			if helper != null:
				await _play_not_alone(helper)
			else:
				await _play_ending_alone()
		_:
			await _play_ending_bystander()


func _play_ending_one_of_us() -> void:
	# Ending B1: the player pointed. The Leader takes Friend's seat, and the player becomes one of them.
	for animation in votes.pointing_npc_animations:
		votes.odd_accuser_animations.append(animation)
	votes.pointing_npc_animations.clear()
	if not votes.odd_voters.has(player):
		votes.odd_voters.append(player)
	votes.odd_votes = votes.odd_voters.size()
	player.set_pointing_pressure(0, votes.npc_animations.size())
	votes.reaim_accusers()
	votes.slide_player_seat(0)
	votes.exclude(votes.odd_one_out)
	votes.point_npc_at(leader_animation, votes.odd_one_out)
	await controller.choice.remember(votes.odd_one_out)
	var leader := leader_animation.get_parent() as Node2D
	if votes.friend != null:
		# Friend was only pushed a little way from this seat, so the Leader pushes them even further out.
		votes.friend.z_index = -8
		var further: Vector2 = votes.friend.global_position + (votes.friend.global_position - votes.seats[votes.friend]).normalized() * friend_pushed_further
		create_tween().tween_property(votes.friend, "global_position", further, leader_glide_duration)
		var glide := create_tween()
		glide.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		glide.tween_property(leader, "global_position", votes.seats[votes.friend], leader_glide_duration)
		await glide.finished
		# The Leader moved, so aim the pointing hand at Friend again from the new seat.
		votes.point_npc_at(leader_animation, votes.odd_one_out)
	controller.stage_effects.story_mood = 0.4
	player.show_story_face(one_of_us_face)
	await say(&"C4OneOfUsNow")
	# The Leader's mask floats over to the player while they turn purple.
	_give_leader_mask_to_player()
	await _turn_player_into_one_of_them()
	# Under the mask, the same fake smile as the rest of the group.
	player.face_sprites.set_default_face_expression(player.gave_in_face)
	player.point_at(votes.odd_one_out.global_position)
	await get_tree().create_timer(1.5).timeout
	await _take_group_photo(votes.excluded.duplicate(), &"C4PhotoOneOfUs")
	controller.record_ending("one_of_us")
	controller.show_reflection(&"ReflectionOneOfUs")


func _take_off_leader_mask() -> void:
	# Lift the mask up and fade it out, revealing the Leader's real face underneath.
	if leader_mask == null or not leader_mask.visible:
		return
	# The last crack splits it, then it falls off and drops away.
	while controller.mask_cracks < 3:
		controller.crack_leader_mask()
		await get_tree().create_timer(0.35).timeout
	leader_animation.get_parent().get_node("FaceSprites").set_default_face_expression(leader_unmasked_face)
	var fall := create_tween().set_parallel()
	fall.tween_property(leader_mask, "position", leader_mask.position + Vector2(40, 280), mask_off_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(leader_mask, "rotation_degrees", 35.0, mask_off_duration)
	fall.tween_property(leader_mask, "modulate:a", 0.0, mask_off_duration).set_delay(mask_off_duration * 0.4)
	await fall.finished
	leader_mask.hide()


func _give_leader_mask_to_player() -> void:
	# Move the actual mask node from the Leader's body onto the player's, keeping its on-screen spot,
	# then float it into the same place on the player's face that it had on the Leader's.
	if leader_mask == null or not leader_mask.visible:
		return
	var leader_body := leader_mask.get_parent() as Node2D
	var player_body := player.get_node("Body") as Node2D
	var offset := leader_mask.global_position - leader_body.global_position
	leader_mask.reparent(player_body, true)
	var float_over := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	float_over.tween_property(leader_mask, "global_position", player_body.global_position + offset, mask_float_duration)
	float_over.tween_property(leader_mask, "global_rotation", player_body.global_rotation, mask_float_duration)
	await float_over.finished


func _turn_player_into_one_of_them() -> void:
	# The body and hands fade to the player's Conform art (set on FaceSprites in player.tscn).
	# Change the speed with Colour Change Duration on FaceSprites.
	var faces := player.get_node("FaceSprites")
	faces.become_conformed()
	if faces.colour_change_duration > 0.0:
		await get_tree().create_timer(faces.colour_change_duration).timeout


func _stand_up_alone(made: StringName, helper: Node2D) -> void:
	# The player stood up for them (or took their place) with nobody beside them, and the group turns on the player.
	votes.odd_one_out.get_node("FaceSprites").set_default_face_expression(stood_up_for_face)
	if made != &"stand":
		await play_turned_on_you(made)
		await controller.choice.remember(votes.odd_one_out)
		return
	player.stand_up(controller.choice.stand_action)
	await controller.choice.remember(votes.odd_one_out)
	for animation in votes.npc_animations.duplicate():
		if animation.get_parent() in [votes.odd_one_out, helper] or votes.pointing_npc_animations.has(animation):
			continue
		votes.turn_on_player(animation)
		await get_tree().create_timer(votes.hand_lower_interval).timeout
	votes.point_npc_at(leader_animation, player)


func _play_not_alone(helper: Node2D) -> void:
	# One hand goes down, and somebody stands up with the player. That is enough for the Leader to give in, and
	# from here it ends together.
	await get_tree().create_timer(votes.hand_lower_interval).timeout
	await _do_handshake_with(helper, "stands_with_you")
	await say(&"C4NotJustMe")
	await _leader_gives_in()


func _play_ending_alone() -> void:
	# Ending B2: nobody stands up with the player.
	player.lower_hands()
	player.set_pointing_pressure(votes.pointing_npc_animations.size(), votes.npc_animations.size())
	controller.stage_effects.story_mood = 0.0
	player.show_story_face(ending_alone_face)
	votes.slide_player_seat(votes.pointing_npc_animations.size() + 2)
	player.face_sprites.fade_to_grey(votes.excluded_grey, votes.excluded_fade_duration)
	await say(&"C4NotOneOfUs")
	await _take_group_photo([player], &"C4PhotoAlone")
	controller.record_ending("alone")
	controller.show_reflection(&"ReflectionAlone")


func _play_ending_bystander() -> void:
	# Ending B3: the player never said a word. Nobody points at them. They keep their seat, and everyone
	# who was pushed out stays outside, grey and alone.
	player.times_quiet += 1
	var left_alone: Node2D = votes.odd_one_out
	await votes.follow_leader()
	player.show_story_face(player.stayed_quiet_face)
	await say(&"C4QuietLeader")
	votes.exclude(left_alone)
	votes.point_npc_at(leader_animation, left_alone)
	await controller.choice.remember(left_alone)
	await votes.lower_hands_one_by_one()
	Poses.play(leader_animation, &"default")
	controller.stage_effects.story_mood = 0.25
	player.show_story_face(ending_bystander_face)
	await get_tree().create_timer(bystander_pause).timeout
	await _take_group_photo(votes.excluded.duplicate(), &"C4PhotoBystander")
	controller.record_ending("bystander")
	controller.show_reflection(&"ReflectionBystander")
