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
# Excluded characters fade to this tint (the alpha makes them see-through).
@export var excluded_color: Color = Color(0.55, 0.55, 0.55, 0.55)
@export_range(0.0, 3.0, 0.1) var excluded_fade_duration: float = 1.0
# One line per NPC that starts pointing at the odd one out, in order. Edit them in messages.gd.
@export var odd_join_lines: Array[StringName] = [&"OddJoin1", &"OddJoin2", &"OddJoin3"]
# Seconds between each pressure line while the player refuses to point.
@export_range(1.0, 20.0, 0.5) var pressure_interval: float = 6.0
# One line per NPC that turns on the player, in order. Edit them in messages.gd.
@export var pressure_lines: Array[StringName] = [&"Pressure1", &"Pressure2", &"Pressure3"]
@export_group("Group faces")
# While the group waits for you to point, NPCs who haven't turned on you look like this.
@export var waiting_face: StringName = &"bored"
# An NPC who turns to point at you for hesitating looks like this.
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
@export_group("")

@export_group("Odd one out faces")
# The odd one out's resting face as the votes against them add up, and once they're voted out.
@export var odd_face_one_vote: StringName = &"disappointed"
@export var odd_face_more_votes: StringName = &"teary"
@export var voted_out_face: StringName = &"heartbroken"
@export_group("")

@export_group("Left out")
# How many seat slides the voted-out move away from the table.
@export_range(0, 6, 1) var excluded_slide_steps: int = 3
# How much they fade after each round, and how faint they can get.
@export_range(0.0, 0.3, 0.01) var excluded_fade_per_round: float = 0.06
@export_range(0.0, 1.0, 0.05) var excluded_min_alpha: float = 0.2
# Their chair stays at the table, empty. EmptyChair in Main.tscn is the one copied for each.
@export var empty_chair_path: NodePath = ^"../../EmptyChair"
# Where the chair sits from their seat, in pixels.
@export var empty_chair_offset: Vector2 = Vector2(0, 6)
# They keep gesturing alone, a little late: how late, in beats, and how often (1 = every beat).
@export_range(0.0, 0.9, 0.05) var excluded_lateness: float = 0.3
@export_range(0.0, 1.0, 0.05) var excluded_gesture_chance: float = 0.5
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
# Who cast each of the odd one out's votes, in order, so each vote icon can use the voter's own hand.
var odd_voters: Array[Node2D] = []
# Characters the whole group voted out. They stay far from the table, sad, and stop taking part.
var excluded: Array[Node2D] = []
# The empty chair left by each voted-out character.
var empty_chairs: Dictionary = {}
# True once every NPC who can accuse is pointing at the player.
var singled_out: bool = false
# True once anyone has pointed at the player, so lines can refer back to how that felt.
var player_was_pointed_at: bool = false
var reacted_this_attempt: bool = false
# Each character's starting position, so slides can always return them.
var seats: Dictionary = {}
# One running pointing tween per NPC, so a new target cancels the old swing.
var _pointing_tweens: Dictionary = {}
# FaceSprites showing an accuser face: [resting face they had before, accuser face given].
var _accuser_faces: Dictionary = {}

var player: Node:
	get:
		return controller.player
var dialogue: Node:
	get:
		return controller.dialogue


func setup() -> void:
	# Find followers in Main. Friend follows the moves but never accuses the player.
	for character in controller.get_parent().get_children():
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
	var animation: AnimationPlayer = pointing_npc_animations.pop_back()
	Poses.play(animation, &"default")
	player.set_pointing_pressure(pointing_npc_animations.size(), voter_count())
	slide_player_seat(pointing_npc_animations.size())


func slide_player_seat(steps: int) -> void:
	slide_seat(player, steps)


func slide_seat(character: Node2D, steps: int) -> Tween:
	# Every vote change moves a seat, so this is where the vote icons stay in sync.
	update_vote_icons()
	# Move a character `steps` slides away from the table; 0 returns them to their seat.
	var seat: Vector2 = seats[character]
	var away: Vector2 = (seat - controller.table.get_global_rect().get_center()).normalized()
	var tween := create_tween()
	tween.tween_property(character, "global_position", seat + away * seat_slide_distance * steps, seat_slide_duration)
	# Keep accusers aimed at whoever they point at once everyone stops moving.
	tween.tween_callback(reaim_accusers)
	return tween


func update_vote_icons() -> void:
	# The player's votes are the NPCs pointing at them; the odd one out's are their remembered votes.
	# Votes hide while everyone is gesturing, and on anyone nobody is pointing at right now.
	var phase: StringName = controller.rhythm.phase
	var gesturing := phase in [&"leader", &"new_gesture", &"preparation", &"response"]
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
		for voter in voters:
			textures.append(voter.get_node("FaceSprites").pointhand_sprite)
		icons.show_votes(textures)


func reaim_accusers() -> void:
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


func add_odd_accuser(with_line: bool = true) -> void:
	# One more vote against the odd one out. Then as many NPCs point at them as there are votes,
	# so NPCs who turned to the player come back (several can come back at once).
	if odd_one_out == null:
		return
	odd_votes = mini(odd_votes + 1, odd_vote_pool())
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
	var line_index := mini(odd_votes - 1, odd_join_lines.size() - 1)
	if with_line and line_index >= 0 and joiner != null:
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
	pointing.append_array(pointing_npc_animations)
	pointing.append_array(odd_accuser_animations)
	pointing_npc_animations.clear()
	odd_accuser_animations.clear()
	for animation in pointing:
		Poses.play(animation, &"default")
		await get_tree().create_timer(hand_lower_interval).timeout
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


# Puts an empty chair at a seat (the table remembers who's missing).
func show_empty_chair(seat: Vector2) -> Node2D:
	var template := get_node_or_null(empty_chair_path) as Node2D
	if template == null:
		return null
	var chair := template.duplicate() as Node2D
	# Main may still be setting up its children (on the menu), so the chair is added a moment later.
	template.get_parent().add_child.call_deferred(chair)
	chair.position = template.get_parent().to_local(seat + empty_chair_offset) if template.get_parent() is Node2D else seat + empty_chair_offset
	chair.modulate.a = 0.0
	chair.show()
	chair.create_tween().tween_property(chair, "modulate:a", 1.0, excluded_fade_duration)
	return chair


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
	empty_chairs[character] = show_empty_chair(seats.get(character, character.global_position))
	if excluded_slide_steps > 0 and seats.has(character):
		slide_seat(character, excluded_slide_steps)
	# Grey them out so they fade into the background.
	create_tween().tween_property(character, "modulate", excluded_color, excluded_fade_duration)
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
	_show_exclusion_faces()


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
		var chair := empty_chairs.get(character) as Node2D
		if is_instance_valid(chair):
			chair.queue_free()
		create_tween().tween_property(character, "modulate", Color.WHITE, excluded_fade_duration)
		slide_seat(character, 0)
		character.get_node("FaceSprites").set_default_face_expression(&"default")
		var animation := character.get_node("AnimationPlayer") as AnimationPlayer
		if character == friend:
			friend_animations.append(animation)
		else:
			npc_animations.append(animation)
		await get_tree().create_timer(hand_lower_interval).timeout
	excluded.clear()
	empty_chairs.clear()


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


func run_pressure(pick_turner: Callable) -> bool:
	# The group wants the player to point at the odd one out. Clicking them gives in (true).
	# Each pause without pointing turns one more NPC, picked by pick_turner(index), to the player.
	# Waiting it out to the end holds out (false).
	# The round is over, so drop your cleared or failed face: your sad step shows while they push you.
	player.reset_gesture_feedback()
	for animation in npc_animations:
		if animation.get_parent() != odd_one_out and not pointing_npc_animations.has(animation) and can_vote(animation):
			animation.get_parent().get_node("FaceSprites").set_face_expression(waiting_face)
	var gave_in := await _run_pressure_turns(pick_turner)
	# The wait is over either way: the group stops looking bored or doubtful.
	for animation in npc_animations:
		var faces = animation.get_parent().get_node("FaceSprites")
		if StringName(faces.face_expression) in [waiting_face, turned_face]:
			faces.set_face_expression(&"default")
	return gave_in


func _run_pressure_turns(pick_turner: Callable) -> bool:
	for index in pressure_lines.size():
		if await wait_for_accusation(pressure_interval):
			return true
		var turner: AnimationPlayer = pick_turner.call(index)
		if turner == null:
			continue
		odd_accuser_animations.erase(turner)
		if not pointing_npc_animations.has(turner):
			pointing_npc_animations.append(turner)
		point_npc_at_player(turner)
		turner.get_parent().get_node("FaceSprites").set_face_expression(turned_face)
		player.set_pointing_pressure(pointing_npc_animations.size(), voter_count())
		slide_player_seat(pointing_npc_animations.size())
		dialogue.play_line(pressure_lines[index], -1.0, dialogue.get_speaker_for_character(turner.get_parent()))
	return await wait_for_accusation(pressure_interval)


func wait_for_accusation(seconds: float) -> bool:
	return await wait_for_click(odd_one_out, seconds)


func wait_for_any_click(seconds: float) -> Node:
	# Returns whichever character the player points at, or null if the time runs out.
	var time_left := seconds
	while time_left > 0.0:
		for selection in get_tree().get_nodes_in_group(&"character_selection"):
			if selection.selected and selection.get_viewport() == get_viewport():
				return selection.get_parent()
		await get_tree().process_frame
		time_left -= get_process_delta_time()
	return null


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


func wait_for_click(character: Node, seconds: float = -1.0) -> bool:
	# True as soon as the player clicks this character (the existing selection outline).
	# A negative time waits with no time limit.
	var selection := character.get_node("Selection")
	var time_left := seconds
	while seconds < 0.0 or time_left > 0.0:
		if selection.selected:
			return true
		await get_tree().process_frame
		time_left -= get_process_delta_time()
	return selection.selected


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
