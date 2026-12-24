extends Node

# Who points at whom around the table: accusers, votes against the odd one out,
# seats sliding away, vote icons, exclusion, and the "point at them" pressure scenes.

# How far a seat moves away from the table per step (per accuser for the player).
@export var seat_slide_distance: float = 40.0
@export var seat_slide_duration: float = 0.6
# At the end of a chapter, everyone still pointing lowers their hand one at a time, this far apart.
@export_range(0.1, 2.0, 0.05) var hand_lower_interval: float = 0.6
# How long an NPC's pointing arm takes to swing onto a new target. 0 snaps instantly.
@export_range(0.0, 1.0, 0.05) var npc_pointing_tween_duration: float = 0.3
# Excluded characters turn this grey (1 = no colour left at all).
@export_range(0.0, 1.0, 0.05) var excluded_grey: float = 1.0
@export_range(0.0, 3.0, 0.1) var excluded_fade_duration: float = 1.0
@export_group("Someone points at you")
# A soft thud, and you jump back a bit.
@export var pointed_at_sound: AudioStream = preload("res://assets/sounds/game/thud.wav")
@export_range(-40.0, 6.0, 0.5) var pointed_at_volume_db: float = -5.0
@export_range(0.05, 1.0, 0.05) var flinch_time: float = 0.3
# How thin and tall you get for a moment.
@export var flinch_size: Vector2 = Vector2(0.88, 1.1)
@export_group("")
# What an NPC says as the votes against the odd one out go up, in order. Edit them in messages.gd.
@export var odd_join_lines: Array[StringName] = [&"OddJoin1", &"OddJoin2", &"OddJoin3"]
# What the group says while the ring closes and they all watch you, in order. Edit them in messages.gd.
# (How long the ring takes is Ring Time on the Choice node.)
@export var pressure_lines: Array[StringName] = [&"Pressure1", &"Pressure2", &"Pressure3"]
@export_group("Group faces")
# While the group waits for you to point, NPCs who haven't turned on you look like this.
@export var waiting_face: StringName = &"bored"
# Whoever tells you to hurry up looks like this from then on.
@export var turned_face: StringName = &"skeptical"
# When someone is voted out, everyone still in the group looks like this for a moment.
@export var exclusion_face: StringName = &"scared"
@export_range(0.0, 5.0, 0.1) var exclusion_face_time: float = 1.5
# Anyone in the group who is pointing at someone (you or the odd one out) gets one of these
# while their hand is up, then goes back to their normal face when they lower it.
# Each new accuser gets the face fewest others are using, so the group doesn't all look the same.
@export var accuser_faces: Array[StringName] = [&"smug_2", &"smug_3", &"grumpy", &"smirk"]
# Used instead by good guys (anyone you stood up for), and by everyone once the group has
# softened (Friend kept up in Chapter 3): they still point, but they don't feel good about it.
# Each mistake an NPC or Friend makes in a round shows one of these at random (a different one
# from the last). It stays until the round ends. (The player has the same list on the Player node.)
@export var mistake_faces: Array[StringName] = [&"dizzy", &"panicked", &"scared"]
@export var softened_accuser_faces: Array[StringName] = [&"guilty", &"sighing"]
# Friend's face while their hand is up voting. Friend is kind, so they never look smug about it.
@export var friend_accuser_faces: Array[StringName] = [&"guilty", &"sighing"]
# Friend's face when you point at them, at yourself or at the Leader, and while everyone turns on you.
@export var friend_worried_face: StringName = &"scared"
@export_group("")

@export_group("Copying a finger")
# While you decide whom to point at, nobody points. Their hands go up together with yours, each a little
# later than the one before: 0 is exactly with you, 0.5 starts when your hand is halfway.
@export_range(0.0, 0.8, 0.05) var copy_delay: float = 0.35
# This one is always the last to point, and waits this many seconds when everyone copies the Leader.
@export var last_to_point: String = "Migs"
@export_range(0.0, 3.0, 0.1) var last_to_point_wait: float = 0.9
# Everyone looks like this when your finger, and so theirs, goes to the Leader.
@export var leader_target_face: StringName = &"scared"
# When you do nothing the Leader points first. The others follow, this many seconds after each other.
@export_range(0.0, 1.0, 0.05) var follow_leader_gap: float = 0.2
@export_group("")

@export_group("Odd one out faces")
# The odd one out's resting face as the votes against them add up, and once they're voted out.
@export var odd_face_one_vote: StringName = &"disappointed"
@export var odd_face_more_votes: StringName = &"teary"
@export var voted_out_face: StringName = &"heartbroken"
@export_group("")

@export_group("Left out")
# How far the voted-out are pushed away from the table, in pixels.
@export_range(0.0, 200.0, 5.0) var excluded_distance: float = 75.0
# The highest and lowest they can end up. Anyone who would go past that is pushed further to the side instead.
@export var excluded_top: float = 60.0
@export var excluded_bottom: float = 455.0
# How much they fade after each round, and how faint they can get.
@export_range(0.0, 0.3, 0.01) var excluded_fade_per_round: float = 0.06
@export_range(0.0, 1.0, 0.05) var excluded_min_alpha: float = 0.2
# They keep gesturing alone, a little late: how late, in beats, and how often (1 = every beat).
@export_range(0.0, 0.9, 0.05) var excluded_lateness: float = 0.3
@export_range(0.0, 1.0, 0.05) var excluded_gesture_chance: float = 0.5
# Being pushed out: the chair scrapes over the floor and slows down heavily, and then the music is gone for one beat.
@export var scrape_sound: AudioStream = preload("res://assets/sounds/game/scrape.wav")
@export_range(-40.0, 6.0, 0.5) var scrape_volume_db: float = -5.0
@export_range(0.1, 4.0, 0.1) var push_time: float = 1.2
@export_group("")

@export_group("Happy moments")
# You hop when you cleared a round, and whoever comes back hops into their seat. How high, in pixels.
@export_range(0.0, 60.0, 1.0) var hop_height: float = 16.0
@export_range(0.1, 2.0, 0.05) var hop_time: float = 0.34
@export var come_back_sound: AudioStream = preload("res://assets/sounds/game/happy.wav")
@export_range(0.1, 3.0, 0.05) var come_back_time: float = 0.9
@export_group("")

@onready var controller: Node = get_parent()

var npc_animations: Array[AnimationPlayer] = []
# How many mistakes each NPC or Friend made this round, for their mistake face.
var _mistake_counts: Dictionary = {}
# False in Chapter 3: good guys (the Chapter 2 odd one out you stood up for) don't vote or point.
var allies_can_vote: bool = true
# True once the group has softened (Friend kept up in Chapter 3), so accusers look guilty.
var group_softened: bool = false
var friend_animations: Array[AnimationPlayer] = []
# Friend's node, kept even if Friend is excluded and leaves the Friend list.
var friend: Node2D
# Whoever is being singled out right now (Chapter 2's odd one out, Friend in Chapter 3...).
var odd_one_out: Node2D
# The NPC who most recently started pointing at the player (they speak the accusation).
var pointing_npc_animation: AnimationPlayer
# These persist across retries; attempt scores and lane marks still reset.
var pointing_npc_animations: Array[AnimationPlayer] = []
# NPCs pointing at the odd one out rather than the player.
var odd_accuser_animations: Array[AnimationPlayer] = []
# Votes against the odd one out. Votes only go up: an NPC can turn to point at the
# player for a while, but their vote against the odd one out still counts.
var odd_votes: int = 0
# How many of the Odd Join Lines have been said about this odd one out.
var _odd_lines_said: int = 0
# Who cast each of the odd one out's votes, in order, so each vote icon can use the voter's own hand.
var odd_voters: Array[Node2D] = []
# Characters the whole group voted out. They stay far from the table, sad, and stop taking part.
var excluded: Array[Node2D] = []
# True once every NPC who can accuse is pointing at the player.
var singled_out: bool = false
# True while everyone keeps their hands down and only watches the player. Who voted is still remembered.
var watching: bool = false
# True once anyone has pointed at the player, so lines can refer back to how that felt.
var player_was_pointed_at: bool = false
var reacted_this_attempt: bool = false
# Each character's starting position, so slides can always return them.
var seats: Dictionary = {}
# One running pointing tween per NPC, so a new target cancels the old swing.
var _pointing_tweens: Dictionary = {}
# One running slide per seat, for the same reason.
var _seat_tweens: Dictionary = {}
# True while somebody is being pushed out, until the silence after it is over.
var pushing: bool = false
# How many people had pushed you back the last time your seat moved.
var _player_steps: int = 0
# FaceSprites showing an accuser face: [resting face they had before, accuser face given].
var _accuser_faces: Dictionary = {}

var player: Node:
	get:
		return controller.player
var dialogue: Node:
	get:
		return controller.dialogue


func setup() -> void:
	# Find followers in Main (Group makes the NPCs). Friend follows the moves but never accuses the player.
	for character in controller.get_parent().get_children() + controller.get_node("../Group").get_children():
		if character.is_in_group("Enemy") or character.is_in_group("Friend"):
			var animation := character.get_node_or_null("AnimationPlayer") as AnimationPlayer
			if animation != null:
				if character.is_in_group("Friend"):
					friend_animations.append(animation)
				else:
					npc_animations.append(animation)
	seats[player] = player.global_position
	# The Leader can be pointed at too, so their vote icons need updating as well.
	seats[controller.leader_animation.get_parent()] = controller.leader_animation.get_parent().global_position
	for animation in npc_animations + friend_animations:
		var character := animation.get_parent() as Node2D
		seats[character] = character.global_position
	if not friend_animations.is_empty():
		friend = friend_animations[0].get_parent() as Node2D


func react_to_mistake() -> void:
	# React only after everyone has completed the response sequence.
	# Each new accuser also increases the player's resting sadness.
	if controller.rhythm.phase != &"finished" or reacted_this_attempt:
		return
	reacted_this_attempt = true
	var chapter: int = controller.chapter
	# Add exactly one new accuser per failed attempt, excluding Friend and the odd one out.
	# NPCs who aren't pointing at anyone turn first; after that, NPCs turn away from the odd one out.
	for animation in npc_animations:
		if (chapter >= 2 and animation.get_parent() == odd_one_out) or pointing_npc_animations.has(animation) or odd_accuser_animations.has(animation) or not can_vote(animation):
			continue
		pointing_npc_animation = animation
		break
	if pointing_npc_animation == null:
		for index in range(odd_accuser_animations.size() - 1, -1, -1):
			if not friend_animations.has(odd_accuser_animations[index]):
				# They turn to the player, but their vote against the odd one out stays.
				pointing_npc_animation = odd_accuser_animations[index]
				odd_accuser_animations.remove_at(index)
				break
	if pointing_npc_animation == null:
		# Everyone is already pointing. Keep the group and reuse the last speaker.
		if not pointing_npc_animations.is_empty():
			pointing_npc_animation = pointing_npc_animations.back()
		return
	pointing_npc_animations.append(pointing_npc_animation)
	player_was_pointed_at = true
	player.set_pointing_pressure(pointing_npc_animations.size(), voter_count())
	point_npc_at_player(pointing_npc_animation)
	slide_player_seat(pointing_npc_animations.size())
	# Singled out: every NPC who can accuse is now pointing at the player.
	var odd_is_npc := chapter >= 2 and npc_animations.any(func(animation): return animation.get_parent() == odd_one_out)
	singled_out = pointing_npc_animations.size() >= voter_count() - (1 if odd_is_npc else 0)


func forgive_one_accuser() -> void:
	# A clean round makes the latest accuser stop pointing, easing face and seat by one step.
	if pointing_npc_animations.is_empty():
		return
	controller.stage_effects.relief()
	var animation: AnimationPlayer = pointing_npc_animations.pop_back()
	Poses.play(animation, &"default")
	player.set_pointing_pressure(pointing_npc_animations.size(), voter_count())
	slide_player_seat(pointing_npc_animations.size())


func slide_player_seat(steps: int) -> void:
	var tween := slide_seat(player, steps)
	if steps > _player_steps:
		# One more finger on you: you jump back instead of sliding.
		tween.kill()
		_slide_to(player, seats[player] + _away_from_table(seats[player]) * seat_slide_distance * steps, flinch_time, Tween.TRANS_BACK)
		GlobalAudio.playSound(pointed_at_sound, true, pointed_at_volume_db)
		player.face_sprites.spring(flinch_size)
	_player_steps = steps


# Puts everyone's votes back to nothing, for "Try again" after Game Over.
func forget_votes() -> void:
	watching = false
	pointing_npc_animations.clear()
	odd_accuser_animations.clear()
	pointing_npc_animation = null
	odd_votes = 0
	odd_voters.clear()
	singled_out = false
	_player_steps = 0


func slide_seat(character: Node2D, steps: int) -> Tween:
	# Every vote change moves a seat, so this is where the vote icons stay in sync.
	update_vote_icons()
	# Move a character `steps` slides away from the table; 0 returns them to their seat.
	var seat: Vector2 = seats[character]
	return _slide_to(character, seat + _away_from_table(seat) * seat_slide_distance * steps)


func _away_from_table(seat: Vector2) -> Vector2:
	return (seat - controller.table.get_global_rect().get_center()).normalized()


func _slide_to(character: Node2D, spot: Vector2, seconds: float = seat_slide_duration, trans: Tween.TransitionType = Tween.TRANS_LINEAR) -> Tween:
	# A new slide replaces one that is still going, so two of them never pull at the same seat.
	if _seat_tweens.has(character) and _seat_tweens[character].is_valid():
		_seat_tweens[character].kill()
	var tween := create_tween()
	tween.tween_property(character, "global_position", spot, seconds).set_trans(trans).set_ease(Tween.EASE_OUT)
	# Keep accusers aimed at whoever they point at once everyone stops moving.
	tween.tween_callback(reaim_accusers)
	_seat_tweens[character] = tween
	return tween


# A happy hop on the spot, once they are done sliding. Moving the seat takes over from it.
func hop(character: Node2D) -> void:
	while _seat_tweens.has(character) and _seat_tweens[character].is_valid() and _seat_tweens[character].is_running():
		await get_tree().process_frame
	if GlobalAudio.reduce_motion or hop_height <= 0.0:
		return
	var spot := character.position
	character.get_node("FaceSprites").spring(Vector2(0.9, 1.12), hop_time * 1.6)
	_seat_tweens[character] = Juice.hop_along(character, func(_share: float) -> Vector2: return spot, hop_time, 1, hop_height)


# Where someone ends up when they are pushed out.
func _pushed_out_spot(character: Node2D) -> Vector2:
	var seat: Vector2 = seats[character]
	var spot := seat + _away_from_table(seat) * excluded_distance
	var y := clampf(spot.y, excluded_top, excluded_bottom)
	if is_equal_approx(y, spot.y):
		return spot
	return Vector2(seat.x + excluded_distance * 1.15 * (-1.0 if spot.x < seat.x else 1.0), y)


func update_vote_icons() -> void:
	# The player's votes are the NPCs pointing at them; the odd one out's are their remembered votes.
	# Votes hide while everyone is gesturing, and on anyone nobody is pointing at right now.
	var phase: StringName = controller.rhythm.phase
	var gesturing := watching or phase in [&"leader", &"new_gesture", &"preparation", &"response", &"break"]
	for character in seats:
		var icons: Node = character.get_node_or_null("VoteIcons")
		if icons == null:
			continue
		# Each icon uses the voter's own pointing hand, so its color shows who voted.
		var voters: Array[Node2D] = []
		if gesturing:
			pass
		elif character == player:
			for animation in pointing_npc_animations:
				voters.append(animation.get_parent() as Node2D)
		elif character == odd_one_out and controller.chapter >= 2 and not odd_accuser_animations.is_empty():
			voters = odd_voters.duplicate()
		# Whoever the player is pointing at right now also gets the player's hand.
		if not gesturing and character != player and player_target() == character and not voters.has(player):
			voters.append(player)
		var textures: Array[Texture2D] = []
		var materials: Array[Material] = []
		for voter in voters:
			textures.append(voter.get_node("FaceSprites").pointhand_sprite)
			materials.append(voter.get_node("FaceSprites").recolor_material)
		icons.show_votes(textures, materials)


func reaim_accusers() -> void:
	if watching:
		return
	for animation in pointing_npc_animations:
		point_npc_at_player(animation)
	for animation in odd_accuser_animations:
		point_npc_at(animation, odd_one_out)


func point_npc_at_player(animation: AnimationPlayer) -> void:
	point_npc_at(animation, player)


func point_npc_at(animation: AnimationPlayer, target: Node2D) -> void:
	# Reapply the pointing pose after an accuser finishes following gestures.
	var npc := animation.get_parent() as Node2D
	var pointing := npc.get_node("Pointing") as Node2D
	var hand := pointing.get_node("PointHand") as Sprite2D
	# An NPC already pointing swings from where their arm is; otherwise from the pose's rest angle.
	var was_pointing := pointing.visible
	var previous_rotation := pointing.rotation
	Poses.play(animation, &"pointing")
	pointing.position = Vector2.ZERO
	hand.position = Vector2(76.0, 0.0)
	hand.rotation = PI / 4.0
	if was_pointing:
		pointing.rotation = previous_rotation
	var target_angle := npc.to_local(target.global_position).angle()
	# Take the shortest way round, like the player's pointing tween.
	var end_angle := pointing.rotation + wrapf(target_angle - pointing.rotation, -PI, PI)
	if _pointing_tweens.has(npc) and _pointing_tweens[npc].is_valid():
		_pointing_tweens[npc].kill()
	if npc_pointing_tween_duration <= 0.0:
		pointing.rotation = end_angle
		return
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(pointing, "rotation", end_angle, npc_pointing_tween_duration)
	_pointing_tweens[npc] = tween


# How many votes to add at a time, so a bigger group doesn't need more rounds: everyone has voted after this many.
func votes_per_step(steps: int) -> int:
	return maxi(ceili(float(odd_vote_pool()) / maxi(steps, 1)), 1)


func add_odd_accuser(with_line: bool = true, count: int = 1) -> void:
	# One or more votes against the odd one out. Then as many NPCs point at them as there are votes,
	# so NPCs who turned to the player come back (several can come back at once).
	if odd_one_out == null:
		return
	var line_index := mini(_odd_lines_said, odd_join_lines.size() - 1) if odd_votes > 0 else 0
	odd_votes = mini(odd_votes + count, odd_vote_pool())
	var joiner: AnimationPlayer = null
	while odd_accuser_animations.size() < odd_votes:
		var next: AnimationPlayer = null
		# Prefer an NPC who isn't pointing at anyone, then one who is pointing at the player.
		for animation in npc_animations:
			if animation.get_parent() == odd_one_out or pointing_npc_animations.has(animation) or odd_accuser_animations.has(animation) or not can_vote(animation):
				continue
			next = animation
			break
		if next == null and not pointing_npc_animations.is_empty():
			next = pointing_npc_animations.pop_back()
		if next == null:
			break
		odd_accuser_animations.append(next)
		if joiner == null:
			joiner = next
	# Remember who cast the new vote: the first current accuser who hasn't voted yet.
	for animation in odd_accuser_animations:
		if odd_voters.size() >= odd_votes:
			break
		var voter := animation.get_parent() as Node2D
		if not odd_voters.has(voter):
			odd_voters.append(voter)
	player.set_pointing_pressure(pointing_npc_animations.size(), voter_count())
	slide_player_seat(pointing_npc_animations.size())
	reaim_accusers()
	slide_seat(odd_one_out, odd_votes)
	odd_one_out.get_node("FaceSprites").set_default_face_expression(odd_face_one_vote if odd_votes < 2 else odd_face_more_votes)
	if with_line and line_index >= 0 and joiner != null:
		_odd_lines_said = line_index + 1
		# A softened group or a good guy says it with a guilty face, not the line's usual smug one.
		var softened: bool = group_softened or joiner.get_parent().get_node("FaceSprites").is_ally
		var face: StringName = softened_accuser_faces[0] if softened and not softened_accuser_faces.is_empty() else &""
		await dialogue.play_line(odd_join_lines[line_index], -1.0, dialogue.get_speaker_for_character(joiner.get_parent()), face)
		await dialogue.wait_until_finished()


func odd_vote_pool() -> int:
	# Everyone who can vote against the odd one out: every NPC except the odd one out themselves.
	return npc_animations.filter(func(animation): return animation.get_parent() != odd_one_out and can_vote(animation)).size()


# How many NPCs take part in votes right now (everyone, minus good guys in Chapter 3).
func voter_count() -> int:
	return npc_animations.filter(can_vote).size()


# Whether this NPC takes part in votes and pointing right now (good guys sit Chapter 3 out).
func can_vote(animation: AnimationPlayer) -> bool:
	return allies_can_vote or not animation.get_parent().get_node("FaceSprites").is_ally


func lower_hands_one_by_one() -> void:
	# A chapter's conclusion: everyone still pointing lowers their hand, one at a time,
	# then the player and the odd one out slide back to their seats.
	var pointing: Array[AnimationPlayer] = []
	if not pointing_npc_animations.is_empty():
		controller.stage_effects.relief()
	pointing.append_array(pointing_npc_animations)
	pointing.append_array(odd_accuser_animations)
	pointing_npc_animations.clear()
	odd_accuser_animations.clear()
	for animation in pointing:
		Poses.play(animation, &"default")
		await get_tree().create_timer(hand_lower_interval).timeout
	lower_leader_hand()
	clear_selections()
	player.perform_rhythm_action(&"rest")
	player.set_pointing_pressure(0, npc_animations.size())
	slide_player_seat(0)
	for friend_animation in friend_animations:
		friend_animation.get_parent().get_node("FaceSprites").set_default_face_expression(&"default")
	if odd_one_out != null and not excluded.has(odd_one_out):
		odd_one_out.get_node("FaceSprites").set_default_face_expression(&"default")
		slide_seat(odd_one_out, 0)
	odd_votes = 0
	odd_voters.clear()


# After every round the voted-out fade a little more.
func fade_excluded() -> void:
	for character in excluded:
		var alpha := maxf(character.modulate.a - excluded_fade_per_round, excluded_min_alpha)
		character.create_tween().tween_property(character, "modulate:a", alpha, 0.6)


# Called on every beat: the voted-out do a gesture of their own, a little late, not in time with anyone.
func gesture_alone(beat_time: float) -> void:
	for character in excluded:
		if randf() > excluded_gesture_chance:
			continue
		var animation := character.get_node_or_null("AnimationPlayer") as AnimationPlayer
		if animation == null:
			continue
		var actions := GestureList.get_list().random_actions()
		if actions.is_empty():
			return
		var action: StringName = actions.pick_random()
		get_tree().create_timer(beat_time * excluded_lateness * randf_range(0.8, 1.4)).timeout.connect(func() -> void:
			if is_instance_valid(animation) and excluded.has(character) and animation.has_animation(action):
				Poses.play(animation, action)
		)


func exclude(character: Node2D) -> void:
	# Everyone voted: this character is out. They keep their distance and their sad face,
	# and no longer gesture, vote or point for the rest of the game.
	if excluded.has(character):
		return
	excluded.append(character)
	character.get_node("FaceSprites").set_default_face_expression(voted_out_face)
	if excluded_distance > 0.0 and seats.has(character):
		update_vote_icons()
		_push_out(character)
	# All their colour goes.
	character.get_node("FaceSprites").fade_to_grey(excluded_grey, excluded_fade_duration)
	_stop_taking_part(character)
	_show_exclusion_faces()


# Someone who was pushed out before (when you start from a later chapter): already grey and away from the table.
func leave_out_at_once(character: Node2D) -> void:
	if excluded.has(character):
		return
	excluded.append(character)
	character.get_node("FaceSprites").set_default_face_expression(voted_out_face)
	character.get_node("FaceSprites").fade_to_grey(excluded_grey, 0.01)
	character.global_position = _pushed_out_spot(character)
	_stop_taking_part(character)


func _stop_taking_part(character: Node2D) -> void:
	for animation in npc_animations.duplicate():
		if animation.get_parent() == character:
			npc_animations.erase(animation)
			odd_accuser_animations.erase(animation)
			pointing_npc_animations.erase(animation)
			Poses.play(animation, &"default")
	for animation in friend_animations.duplicate():
		if animation.get_parent() == character:
			friend_animations.erase(animation)
			Poses.play(animation, &"default")


func _push_out(character: Node2D) -> void:
	pushing = true
	GlobalAudio.playSound(scrape_sound, false, scrape_volume_db)
	GlobalAudio.fadeMusic(true, push_time * 0.8)
	_slide_to(character, _pushed_out_spot(character), push_time, Tween.TRANS_QUART)
	await get_tree().create_timer(push_time).timeout
	# One beat of nothing.
	await get_tree().create_timer(60.0 / controller.song_bpm()).timeout
	GlobalAudio.fadeMusic(false, 0.5)
	pushing = false


func _show_exclusion_faces() -> void:
	# The rest of the group sees what happens to someone who doesn't fit, and is scared for a moment.
	var shown: Array = []
	for animation in npc_animations:
		var faces = animation.get_parent().get_node("FaceSprites")
		faces.set_face_expression(exclusion_face)
		shown.append(faces)
	await get_tree().create_timer(exclusion_face_time).timeout
	for faces in shown:
		if is_instance_valid(faces) and StringName(faces.face_expression) == exclusion_face:
			faces.set_face_expression(&"default")


func welcome_back_excluded() -> void:
	# Everyone who was left out fades back in and returns to the table.
	for character in excluded:
		create_tween().tween_property(character, "modulate", Color.WHITE, come_back_time * 0.5)
		_come_back(character)
		character.get_node("FaceSprites").set_default_face_expression(&"default")
		var animation := character.get_node("AnimationPlayer") as AnimationPlayer
		if character == friend:
			friend_animations.append(animation)
		else:
			npc_animations.append(animation)
		await get_tree().create_timer(come_back_time + 0.3).timeout
	excluded.clear()


# They hop back to their seat, and when they land all their colour pops back.
func _come_back(character: Node2D) -> void:
	update_vote_icons()
	if _seat_tweens.has(character) and _seat_tweens[character].is_valid():
		_seat_tweens[character].kill()
	var from := character.position
	var seat: Vector2 = character.get_parent().to_local(seats[character]) if character.get_parent() is Node2D else seats[character]
	var tween := Juice.hop_along(character, func(share: float) -> Vector2: return from.lerp(seat, share), come_back_time, 3, hop_height * 1.4)
	_seat_tweens[character] = tween
	await get_tree().create_timer(come_back_time).timeout
	character.get_node("FaceSprites").fade_to_grey(0.0, 0.25)
	character.get_node("FaceSprites").spring(Vector2(1.2, 0.8), 0.7)
	Juice.play(come_back_sound, 1.0, -6.0)
	Juice.burst(character, 14)


func show_mistake_face(character: Node2D) -> void:
	# A random mistake face, different from the one they're showing, kept until the round ends.
	if character == null or mistake_faces.is_empty():
		return
	var faces = character.get_node("FaceSprites")
	faces.set_face_expression(pick_mistake_face(mistake_faces, StringName(faces.face_expression)))
	_mistake_counts[character] = _mistake_counts.get(character, 0) + 1


# A random face from the list, not the one already showing (unless it's the only one).
static func pick_mistake_face(choices: Array[StringName], current: StringName) -> StringName:
	var others := choices.filter(func(face): return face != current)
	return others.pick_random() if not others.is_empty() else choices.pick_random()


func end_mistake_faces() -> void:
	# The round is over: everyone drops their mistake face and shows their resting face again.
	for character in _mistake_counts:
		if is_instance_valid(character):
			var faces = character.get_node("FaceSprites")
			if StringName(faces.face_expression) in mistake_faces:
				faces.set_face_expression(&"default")
	_mistake_counts.clear()


func run_pressure(opening_line: StringName) -> StringName:
	# The group wants the player to point at the odd one out. Nobody points: they all watch the player, and
	# after the opening line a ring closes in (see the Choice node). Comes back with what the player did:
	# point, friend, leader or self (who they pointed at), stand, or quiet.
	var choice: Node = controller.choice
	# The round is over, so drop your cleared or failed face: your sad step shows while they push you.
	player.reset_gesture_feedback()
	choice.open(odd_one_out)
	# In Chapter 2 you can point before this, while it's still being explained.
	if choice.made == &"":
		watch_player()
	await choice.say(opening_line)
	# The ring closes in equal parts, with somebody telling you to hurry up in between.
	var part: float = choice.ring_time / (pressure_lines.size() + 1)
	var speakers := copycats(odd_one_out, false)
	for index in pressure_lines.size():
		if await choice.wait(part):
			break
		if speakers.is_empty():
			continue
		var speaker: Node = speakers[index % speakers.size()].get_parent()
		speaker.get_node("FaceSprites").set_face_expression(turned_face)
		dialogue.play_line(pressure_lines[index], -1.0, dialogue.get_speaker_for_character(speaker))
	await choice.wait(part)
	var made: StringName = choice.close()
	if made in [&"stand", &"quiet"]:
		# If your hand was on its way to someone, that is over.
		clear_selections()
	if made == &"stand":
		# The group still wants it, so they point again. Standing up for someone means stepping forward,
		# back to the table.
		watching = false
		reaim_accusers()
		slide_player_seat(0)
	elif made == &"quiet":
		player.perform_rhythm_action(&"rest")
	else:
		_everyone_points_at(choice.pointed_at)
	# The wait is over either way: the group stops looking bored or doubtful.
	for animation in npc_animations:
		var faces = animation.get_parent().get_node("FaceSprites")
		if StringName(faces.face_expression) in [waiting_face, turned_face]:
			faces.set_face_expression(&"default")
	return made


# Everyone puts their hand down and looks at you: it's your turn to point.
func watch_player() -> void:
	watching = true
	lower_leader_hand()
	for animation in npc_animations + friend_animations:
		if (animation.get_parent().get_node("Pointing") as CanvasItem).visible:
			Poses.play(animation, &"default")
	for animation in copycats(odd_one_out, false):
		animation.get_parent().get_node("FaceSprites").set_face_expression(waiting_face)
	update_vote_icons()


# Everyone who copies your finger when you point at this person: the group, without whoever they are picking on.
# Friend only follows you when it's about the odd one out.
func copycats(target: Node2D, with_friend: bool = true) -> Array[AnimationPlayer]:
	var people: Array[AnimationPlayer] = []
	var last: Array[AnimationPlayer] = []
	for animation in npc_animations:
		var character := animation.get_parent()
		if character == target or character == odd_one_out or not can_vote(animation):
			continue
		if controller.break_time.name_of(character) == last_to_point:
			last.append(animation)
		else:
			people.append(animation)
	if with_friend and target == odd_one_out:
		for animation in friend_animations:
			if animation.get_parent() != target:
				people.append(animation)
	return people + last


# Your hand is on its way to someone, and theirs go up with it. share: 0 is down, 1 is pointing at them.
func copy_finger(target: Node2D, share: float, follow: float = 1.0) -> void:
	var people := copycats(target)
	if target != odd_one_out:
		_worry_friend(share > 0.0)
	var at_leader: bool = target == controller.leader_animation.get_parent()
	for index in people.size():
		var character := people[index].get_parent() as Node2D
		var faces = character.get_node("FaceSprites")
		var late := copy_delay * (index + 1) / people.size()
		var theirs := clampf((share - late) / (1.0 - late), 0.0, 1.0)
		if theirs > 0.0:
			Poses.raise_hand(character, target.global_position, theirs, 0.0, follow)
			# The bored look goes, so the face they point with shows. Nobody dares to point at the Leader.
			if at_leader:
				faces.set_face_expression(leader_target_face)
			elif StringName(faces.face_expression) in [waiting_face, turned_face]:
				faces.set_face_expression(&"default")
		elif (character.get_node("Pointing") as CanvasItem).visible:
			Poses.play(people[index], &"default")
			if not friend_animations.has(people[index]):
				faces.set_face_expression(waiting_face)


# You pointed, so now everyone does, and it counts.
func _everyone_points_at(target: Node2D) -> void:
	var people := copycats(target)
	watching = false
	pointing_npc_animations.clear()
	odd_accuser_animations.clear()
	for animation in people:
		Poses.raise_hand(animation.get_parent(), target.global_position, 1.0)
	if target == player:
		pointing_npc_animations = people
		player_was_pointed_at = true
		player.set_pointing_pressure(people.size(), voter_count())
		slide_player_seat(people.size())
	elif target != controller.leader_animation.get_parent():
		# Every finger on someone is a vote against them.
		if target != odd_one_out:
			slide_seat(odd_one_out, 0)
			odd_voters.clear()
			odd_one_out = target
		odd_accuser_animations = people
		for animation in people:
			var voter := animation.get_parent() as Node2D
			if not odd_voters.has(voter):
				odd_voters.append(voter)
		odd_votes = odd_voters.size()
		slide_seat(target, odd_votes)
	update_vote_icons()


# You did nothing, so the Leader points first, and one by one they all copy him instead.
func follow_leader() -> void:
	watching = false
	point_npc_at(controller.leader_animation, odd_one_out)
	await get_tree().create_timer(0.8).timeout
	pointing_npc_animations.clear()
	odd_accuser_animations.clear()
	for animation in copycats(odd_one_out, false):
		var person := animation.get_parent() as Node2D
		if controller.break_time.name_of(person) == last_to_point:
			await get_tree().create_timer(last_to_point_wait).timeout
		odd_accuser_animations.append(animation)
		if not odd_voters.has(person):
			odd_voters.append(person)
		point_npc_at(animation, odd_one_out)
		update_vote_icons()
		await get_tree().create_timer(follow_leader_gap).timeout
	odd_votes = odd_voters.size()
	player.set_pointing_pressure(0, voter_count())
	slide_player_seat(0)
	slide_seat(odd_one_out, odd_votes)


# The Leader and everyone who may vote point at the player now, one after another.
func everyone_turns_on_player() -> void:
	watching = false
	odd_accuser_animations.clear()
	point_npc_at(controller.leader_animation, player)
	_worry_friend(true)
	for animation in copycats(player):
		animation.get_parent().get_node("FaceSprites").set_face_expression(&"default")
		if not pointing_npc_animations.has(animation):
			turn_on_player(animation)
			await get_tree().create_timer(follow_leader_gap).timeout


# Friend looks worried when the finger goes anywhere else than to the odd one out.
func _worry_friend(on: bool) -> void:
	if friend != null and friend != odd_one_out and not excluded.has(friend):
		friend.get_node("FaceSprites").set_face_expression(friend_worried_face if on else &"default")


# This one changes their mind: their hand goes down, and it doesn't count any more.
func stop_pointing(animation: AnimationPlayer) -> void:
	pointing_npc_animations.erase(animation)
	odd_accuser_animations.erase(animation)
	odd_voters.erase(animation.get_parent())
	odd_votes = mini(odd_votes, odd_voters.size())
	Poses.play(animation, &"default")
	player.set_pointing_pressure(pointing_npc_animations.size(), voter_count())
	slide_player_seat(pointing_npc_animations.size())


func lower_leader_hand() -> void:
	if (controller.leader_animation.get_parent().get_node("Pointing") as CanvasItem).visible:
		Poses.play(controller.leader_animation, &"default")


# This NPC points at the player now, instead of at the odd one out (their vote still counts).
func turn_on_player(animation: AnimationPlayer) -> void:
	odd_accuser_animations.erase(animation)
	if not pointing_npc_animations.has(animation):
		pointing_npc_animations.append(animation)
	player_was_pointed_at = true
	point_npc_at_player(animation)
	player.set_pointing_pressure(pointing_npc_animations.size(), voter_count())
	slide_player_seat(pointing_npc_animations.size())


func clear_selections() -> void:
	for selection in get_tree().get_nodes_in_group(&"character_selection"):
		if selection.get_viewport() == get_viewport():
			selection.set_selected(false)
	update_vote_icons()


func player_target() -> Node:
	# The player points at whoever has the selection outline.
	for selection in get_tree().get_nodes_in_group(&"character_selection"):
		if selection.selected and selection.get_viewport() == get_viewport():
			return selection.get_parent()
	return null


# Every frame, give the accuser face to whoever has their pointing hand up, and take it away
# when the hand goes down. Watching the hand catches every way pointing starts and stops.
func _process(_delta: float) -> void:
	for animation in npc_animations + friend_animations:
		var character := animation.get_parent()
		var pointing := character.get_node_or_null("Pointing") as CanvasItem
		var faces := character.get_node_or_null("FaceSprites")
		if pointing == null or faces == null:
			continue
		# The odd one out only counts from Chapter 2, when they are actually being singled out.
		var singled_out_now: bool = character == odd_one_out and controller.chapter >= 2
		var accusing: bool = pointing.visible and character.visible and not singled_out_now
		if accusing and not _accuser_faces.has(faces) and not accuser_faces.is_empty():
			var softened: bool = group_softened or faces.is_ally
			var face_list: Array[StringName] = softened_accuser_faces if softened and not softened_accuser_faces.is_empty() else accuser_faces
			if character == friend and not friend_accuser_faces.is_empty():
				face_list = friend_accuser_faces
			var face := _least_used_accuser_face(face_list)
			_accuser_faces[faces] = [faces.default_face_expression, face]
			faces.set_default_face_expression(face)
		elif not accusing and _accuser_faces.has(faces):
			# Only put the old face back if nothing else changed it in the meantime.
			if faces.default_face_expression == _accuser_faces[faces][1]:
				faces.set_default_face_expression(_accuser_faces[faces][0])
			_accuser_faces.erase(faces)


func _least_used_accuser_face(faces_to_use: Array[StringName]) -> StringName:
	# Random among the faces the fewest current accusers have.
	var counts := {}
	for face in faces_to_use:
		counts[face] = 0
	for entry in _accuser_faces.values():
		if counts.has(entry[1]):
			counts[entry[1]] += 1
	var fewest: int = counts.values().min()
	var choices := faces_to_use.filter(func(face): return counts[face] == fewest)
	return choices.pick_random()


# A character's normal resting face, ignoring the accuser face (used by the checkpoint).
func resting_face(faces: Node) -> StringName:
	return _accuser_faces[faces][0] if _accuser_faces.has(faces) else faces.default_face_expression
