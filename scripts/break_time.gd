extends Node

# Break time, after Chapter 1 and after Chapter 2: the music goes soft and you sit with one person.
# You point at them, say if you want to hang out or not, talk, make up a secret handshake and take a photo.
# What everyone says is in messages.gd, under "talks". Whoever has a talk there can be picked.
# The words on the table are Control/BreakHint, the names are copies of Control/NameTags/Template, and the
# buttons, the handshake and the photo are under Screen/BreakTime.
# Who you sat with matters later: Chapter 2 picks on the first one, and the second one helps you in Chapter 4.

# One of the two answers was picked: 0 is the left one and 1 the right one.
signal answered(index: int)

@export_group("Mood")
# The music goes soft and far away. Lower is softer.
@export_range(200.0, 8000.0, 50.0) var soft_music_hz: float = 1400.0
# How everyone looks during the break (each gets one of these at random).
@export var relaxed_faces: Array[StringName] = [&"relaxed", &"content", &"sighing", &"silly"]
# Whoever brought the snacks (their name in the Npcs list on Group).
@export var snacks_from: String = "Jun"
@export_group("Sitting together")
# How long the others take to walk off, and how long you take to get to the seat next to someone.
@export_range(0.1, 3.0, 0.1) var walk_off_time: float = 0.6
@export_range(0.1, 3.0, 0.1) var walk_time: float = 1.1
# You hop there: how high, in pixels, and how many hops it takes to go one seat further.
@export_range(0.0, 60.0, 1.0) var walk_hop: float = 12.0
@export_range(1, 6, 1) var hops_per_seat: int = 2
# How far under a person's middle their name is.
@export var name_below: float = 38.0
@export_group("Handshake")
# How long after you they copy each move.
@export_range(0.0, 1.0, 0.05) var copy_after: float = 0.3
# Whoever has "late_at_first" in their talk is this late the first time you do it together, in beats.
@export_range(0.0, 0.9, 0.05) var late_by: float = 0.45
# The last move ends with a clap, and this many bits in both your colours.
@export var clap_sound: AudioStream = preload("res://assets/sounds/game/hands.wav")
@export_range(-40.0, 6.0, 0.5) var clap_volume_db: float = -4.0
@export_range(0, 40, 1) var clap_bits: int = 10
@export var pick_title: String = "Do any 3 moves!"
@export var together_title: String = "Now together!"
@export var again_title: String = "Once more!"
@export_group("Getting to know them")
# How long their own colour takes to come out, how many bits jump off them, and the sound.
@export_range(0.0, 3.0, 0.05) var own_look_time: float = 0.6
@export_range(0, 40, 1) var own_look_bits: int = 16
@export var own_look_sound: AudioStream = preload("res://assets/sounds/game/happy.wav")
@export_range(-40.0, 6.0, 0.5) var own_look_volume_db: float = -5.0
@export_group("Photo")
@export_range(0.5, 10.0, 0.5) var photo_time: float = 3.0
@export var your_photo_face: StringName = &"joyful"
# Space kept free around the two of you, in the photo's own pixels.
@export var photo_edge: float = 20.0
@export_group("")

@onready var controller: Node = get_parent()
@onready var player: Node2D = $"../../Player"
@onready var group: Node2D = $"../../Group"
@onready var camera: Camera2D = $"../../Camera"
@onready var hint: Control = $"../../Control/BreakHint"
@onready var names: Control = $"../../Control/NameTags"
@onready var name_template: Control = $"../../Control/NameTags/Template"
@onready var answers: Control = %Answers
@onready var question: RichTextLabel = %Question
@onready var answer_buttons: Array[Button] = [%AnswerA, %AnswerB]
@onready var handshake: Control = %Handshake
@onready var handshake_title: RichTextLabel = %HandshakeTitle
@onready var slots: Array[Control] = [%Slot1, %Slot2, %Slot3]
@onready var key_template: Control = %HandshakeKeys/Template
@onready var photo: Control = %Polaroid
@onready var flash: ColorRect = %Flash
@onready var booth: SubViewport = %PhotoBooth
@onready var merienda: Node2D = $"../../Merienda"

# The names of who you sat with, the first break first.
var sat_with: Array[String] = []
# Your handshake with each person: name -> the three moves.
var handshakes: Dictionary = {}
# What you did in Chapter 2 and whom the group was picking on. Chapter 2 fills these in.
# stand, point, quiet or friend (you pointed at Friend).
var chapter_two_choice: StringName = &""
var chapter_two_person: String = ""
# What the player has to do right now: person, answer, handshake or nothing (the dev panel does it for them).
var waiting_for: StringName = &""

# The moves of the handshake being made, and when the last one was done.
var _moves: Array[StringName] = []
var _last_move_time: float = 0.0
# The resting face of the one you sit with, to give it back after the talk.
var _usual_face: StringName = &"default"
# How see-through everyone was before they walked off.
var _alphas: Dictionary = {}
var _answers_tween: Tween

var votes: Node:
	get:
		return controller.votes
var dialogue: Node:
	get:
		return controller.dialogue
var messages: Node:
	get:
		return controller.dialogue.messages


func _ready() -> void:
	for thing: CanvasItem in [hint, name_template, answers, handshake, key_template, photo, flash]:
		thing.hide()
	for index in answer_buttons.size():
		answer_buttons[index].pressed.connect(func() -> void: answered.emit(index))
	player.gestured.connect(_on_gestured)


# Plays one break from start to end.
func start() -> void:
	if people_to_sit_with().is_empty():
		return
	var second := not sat_with.is_empty()
	await _begin(second)
	var person: Node2D = await _pick_someone()
	sat_with.append(name_of(person))
	await _sit_down_with(person)
	await _hang_out(person, second)
	await _go_back()
	person.get_node("FaceSprites").set_default_face_expression(_usual_face)
	await _end()


# --- Who ---

func name_of(person: Node) -> String:
	return (person.get_meta(&"info") as NpcInfo).npc_name if person.has_meta(&"info") else String(person.name)


# You know Friend, and everyone you sat with before (in an earlier game too).
func knows(person: Node) -> bool:
	return GlobalAudio.knows(name_of(person))


# Everyone who has a talk and still sits at the table.
func people_to_sit_with() -> Array[Node2D]:
	var people: Array[Node2D] = []
	for animation: AnimationPlayer in votes.npc_animations + votes.friend_animations:
		var person := animation.get_parent() as Node2D
		if messages.talks.has(name_of(person)):
			people.append(person)
	return people


# Who you sat with in the first (0) or second (1) break, or null when that break hasn't been yet.
func person_from_break(index: int) -> Node2D:
	if index < sat_with.size():
		for person: Node2D in votes.seats:
			if name_of(person) == sat_with[index]:
				return person
	return null


# The one from the second break, if they are still at the table: they stand up with you in Chapter 4.
func helper() -> Node2D:
	var person := person_from_break(1)
	return person if person != null and not votes.excluded.has(person) and handshakes.has(name_of(person)) else null


# One of the lines from someone's talk, like "stands_with_you". Empty when they don't have it.
func line_of(person: Node2D, part: String) -> Dictionary:
	return messages.talks.get(name_of(person), {}).get(part, {})


# --- The break ---

func _begin(second: bool) -> void:
	controller.rhythm.phase = &"break"
	controller.finish_chapter()
	# The chapter is over: anyone still pointing lowers their hand.
	await votes.lower_hands_one_by_one()
	controller.stage_effects.groove = "loose"
	GlobalAudio.muffleMusic(true, soft_music_hz, 1.5)
	for animation: AnimationPlayer in votes.npc_animations + votes.friend_animations:
		var person := animation.get_parent() as Node2D
		var own_face: StringName = messages.talks.get(name_of(person), {}).get("listens", &"")
		if knows(person) and own_face != &"":
			# Somebody you know is just themselves: Migs is tired, Tin looks cool...
			person.get_node("FaceSprites").set_face_expression(own_face)
		elif not relaxed_faces.is_empty():
			person.get_node("FaceSprites").set_face_expression(relaxed_faces.pick_random())
	if chapter_two_choice == &"friend" and votes.friend != null:
		# You pointed at them, and they are not over it.
		votes.friend.get_node("FaceSprites").set_face_expression(&"lonely")
	await controller.chapter_label.announce("Break time")
	merienda.bring_out(_who_eats)
	await _say(&"BreakStartAgain" if second else &"BreakStart")
	await _share_snacks(second)
	var first := person_from_break(0)
	if second and first != null and votes.excluded.has(first):
		await dialogue.think(messages.break_empty_seat % sat_with[0])


# Jun gives you a chip, unless he was pushed out.
func _share_snacks(second: bool) -> void:
	for animation: AnimationPlayer in votes.npc_animations:
		var person := animation.get_parent() as Node2D
		if name_of(person) == snacks_from:
			await dialogue.play_line(&"MeriendaAgain" if second else &"Merienda", -1.0, _speaker(person))
			merienda.give(player)
			await dialogue.wait_until_finished()
			return


# Everyone who still sits at the table takes some, but not the one who is just being asked something.
func _who_eats() -> Array:
	return (votes.npc_animations + votes.friend_animations).map(func(animation: AnimationPlayer) -> Node: return animation.get_parent())


func _end() -> void:
	merienda.put_away()
	await _say(&"BreakOver")
	controller.stage_effects.groove = "stiff"
	GlobalAudio.muffleMusic(false, soft_music_hz, 1.0)
	for animation: AnimationPlayer in votes.npc_animations + votes.friend_animations:
		animation.get_parent().get_node("FaceSprites").set_face_expression(&"default")
	player.quick_pointing = true
	controller.rhythm.phase = &"chapter_end"


# Waits until you pointed at someone and said yes. Maybe later doesn't use up the break.
func _pick_someone() -> Node2D:
	while true:
		hint.show()
		_show_names()
		player.free_gesturing_enabled = true
		player.quick_pointing = true
		waiting_for = &"person"
		merienda.munching = true
		var person: Node2D = null
		while person == null:
			person = await player.pointed_at
		waiting_for = &""
		merienda.munching = false
		player.free_gesturing_enabled = false
		player.quick_pointing = false
		hint.hide()
		_hide_names()
		var yes: bool = await _ask_to_hang_out(person)
		votes.clear_selections()
		player.perform_rhythm_action(&"rest")
		if yes:
			return person
	return null


func _ask_to_hang_out(person: Node2D) -> bool:
	var who := name_of(person)
	if votes.excluded.has(person):
		await dialogue.think(messages.break_gone % who if knows(person) else messages.break_gone_stranger)
		return false
	if not messages.talks.has(who):
		await dialogue.think(messages.break_not_them)
		return false
	var first := line_of(person, "first")
	if chapter_two_choice == &"friend" and person == votes.friend:
		first = line_of(person, "first_hurt")
	elif who in sat_with:
		first = line_of(person, "first_again")
	camera.answers_coming = true
	await dialogue.ask(_speaker(person), first.them, first.get("face", &""))
	var question_text: String = messages.break_question % who if knows(person) else messages.break_question_stranger
	var picked: int = await _choose(question_text, messages.break_answers)
	dialogue.close_question()
	camera.answers_coming = false
	if picked != 0:
		await they_say(person, line_of(person, "later"))
	return picked == 0


func _hang_out(person: Node2D, second: bool) -> void:
	var who := name_of(person)
	var talk: Dictionary = messages.talks[who]
	var again: bool = sat_with.count(who) > 1
	if second:
		await they_say(person, _about_chapter_two(who, talk))
	for part: Dictionary in talk.again if again else talk.talk:
		await _play_part(person, part)
	var after: Dictionary = talk.after_again if again else talk.after
	await they_say(person, talk.handshake_again if again else talk.handshake)
	await _handshake_with(person, after.get("face", &"default"))
	await _get_to_know(person)
	await they_say(person, after)
	await _take_photo(person, after.get("face", &"default"))


# The first time you made a handshake together they tell you their name, and who they are comes out: their own
# colour, shape and skin, and what they like to wear. The game remembers it.
func _get_to_know(person: Node2D) -> void:
	if knows(person):
		return
	GlobalAudio.get_to_know(name_of(person))
	var faces = person.get_node("FaceSprites")
	if not GlobalAudio.reduce_motion:
		faces.squash_to(Vector2(1.14, 0.84), 0.18)
		await get_tree().create_timer(0.2).timeout
	faces.show_own_look(person.get_meta(&"info"), own_look_time)
	faces.spring(Vector2(0.8, 1.25), 0.8)
	Juice.play(own_look_sound, 1.0, own_look_volume_db)
	Juice.burst(person, own_look_bits)
	_show_name(person)
	await they_say(person, line_of(person, "name"))


# What they say about what you did in Chapter 2. Different words when it was about them.
func _about_chapter_two(who: String, talk: Dictionary) -> Dictionary:
	var lines: Dictionary = talk.get("break_two", {})
	var about_them := String(chapter_two_choice) + "_me"
	if who == chapter_two_person and lines.has(about_them):
		return lines[about_them]
	return lines.get(String(chapter_two_choice), {})


# --- Talking ---

func _play_part(person: Node2D, part: Dictionary) -> void:
	if part.has("think"):
		await dialogue.think(part.think)
	elif part.has("you"):
		await dialogue.say_part(&"Player1", part.you, part.get("face", &""))
	elif part.has("pick"):
		await dialogue.ask(_speaker(person), part.them, part.get("face", &""))
		var picks: Array = part.pick
		var picked: int = await _choose("", picks.map(func(pick: Dictionary) -> String: return pick.you))
		dialogue.close_question()
		await dialogue.say_part(&"Player1", picks[picked].you)
		await they_say(person, picks[picked])
	else:
		await they_say(person, part)


func they_say(person: Node2D, line: Dictionary) -> void:
	if line.has("them"):
		await dialogue.say_part(_speaker(person), line.them, line.get("face", &""))


# A line from the messages list.
func _say(line: StringName) -> void:
	await dialogue.play_line(line)
	await dialogue.wait_until_finished()


func _speaker(person: Node2D) -> StringName:
	return dialogue.get_speaker_for_character(person)


# Shows two answers at the bottom and waits for a click. title is empty when you answer what they just said.
func _choose(title: String, options: Array) -> int:
	question.text = title
	question.visible = title != ""
	for index in answer_buttons.size():
		answer_buttons[index].label.text = dialogue.fill_in(options[index])
		answer_buttons[index].unlock()
	_fade_answers(true)
	waiting_for = &"answer"
	var picked: int = await answered
	waiting_for = &""
	_fade_answers(false)
	return picked


func _fade_answers(on: bool) -> void:
	if _answers_tween != null and _answers_tween.is_valid():
		_answers_tween.kill()
	if not on:
		answers.hide()
		return
	answers.modulate.a = 0.0
	answers.show()
	_answers_tween = create_tween()
	_answers_tween.tween_property(answers, "modulate:a", 1.0, 0.2)


# --- Names under the people you know ---

func _show_names() -> void:
	for person in people_to_sit_with():
		if knows(person):
			_show_name(person)


func _show_name(person: Node2D) -> void:
	var tag := name_template.duplicate() as Control
	tag.get_node("Name").text = name_of(person)
	names.add_child(tag)
	tag.show()
	tag.reset_size()
	tag.position = person.position + Vector2(-tag.size.x * 0.5, name_below)
	_pop(tag)


func _hide_names() -> void:
	for tag in names.get_children():
		if tag != name_template:
			tag.queue_free()


func _pop(thing: Control) -> void:
	thing.pivot_offset = thing.size * 0.5
	thing.scale = Vector2.ONE * 0.6
	thing.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(thing, "scale", Vector2.ONE, 0.25)


# --- Sitting next to someone ---

func _sit_down_with(person: Node2D) -> void:
	# Their own face while they listen: Migs looks tired, Tin looks cool...
	var faces = person.get_node("FaceSprites")
	var talk: Dictionary = messages.talks[name_of(person)]
	_usual_face = faces.default_face_expression
	if chapter_two_choice == &"friend" and person == votes.friend:
		faces.set_default_face_expression(&"lonely")
	else:
		faces.set_default_face_expression(talk.get("listens_again" if sat_with.count(name_of(person)) > 1 else "listens", &"default"))
	faces.set_face_expression(&"default")
	# Everyone else walks off for a moment.
	_alphas.clear()
	for character: Node2D in votes.seats:
		if character != person and character != player:
			_alphas[character] = character.modulate.a
			character.create_tween().tween_property(character, "modulate:a", 0.0, walk_off_time)
	camera.talkers = [player, person] as Array[Node2D]
	camera.view = &"talk"
	await get_tree().create_timer(walk_off_time).timeout
	await _walk(_seat_beside(person))


func _go_back() -> void:
	_hide_names()
	camera.view = &"game"
	await _walk(0.0)
	for character: Node2D in _alphas:
		character.create_tween().tween_property(character, "modulate:a", _alphas[character], walk_off_time)
	await get_tree().create_timer(walk_off_time).timeout


# Seats go around the table clockwise, from 0 (yours) to 1 (yours again). This is the one before theirs, coming
# from you. Bea and Friend already sit next to you, so there you stay where you are.
func _seat_beside(person: Node2D) -> float:
	var theirs: float = group.seat_shares.get(person, 0.0)
	var step: float = 1.0 / maxf(group.seat_shares.size(), 1.0)
	return theirs - step if theirs <= 0.5 else theirs + step


# You go around the table, not over it.
func _walk(to: float) -> void:
	var from: float = player.get_meta(&"seat_share", 0.0)
	# 0 and 1 are the same seat. Go back the way you came.
	if to == 0.0 and from > 0.5:
		to = 1.0
	elif from == 0.0 and to > 0.5:
		from = 1.0
	player.set_meta(&"seat_share", 0.0 if is_equal_approx(to, 1.0) else to)
	if is_equal_approx(from, to):
		return
	var hops := maxi(roundi(absf(to - from) * group.seat_shares.size() * hops_per_seat), 2)
	var walk := Juice.hop_along(player, func(share: float) -> Vector2: return group.place_at(lerpf(from, to, share)), walk_time, hops, walk_hop)
	await walk.finished


# --- The secret handshake ---

# likes_you is their face from the moment you do it together, until you get up again.
func _handshake_with(person: Node2D, likes_you: StringName) -> void:
	var who := name_of(person)
	var new_one: bool = not handshakes.has(who)
	for index in slots.size():
		_fill_slot(index, &"" if new_one else handshakes[who][index])
	_show_keys(new_one)
	handshake_title.text = pick_title if new_one else together_title
	merienda.make_room(true)
	handshake.show()
	if new_one:
		await _make_up_handshake(person)
	var late: bool = new_one and messages.talks[who].get("late_at_first", false)
	handshake_title.text = together_title
	person.get_node("FaceSprites").set_default_face_expression(likes_you)
	await do_handshake(person, late)
	if late:
		handshake_title.text = again_title
		await do_handshake(person)
	GlobalAudio.playSound(GlobalAudio.ROUND_CLEAR, false, -12.0)
	await get_tree().create_timer(0.7).timeout
	handshake.hide()
	merienda.make_room(false)


# You do any three moves, and they copy each one.
func _make_up_handshake(person: Node2D) -> void:
	_moves.clear()
	player.free_gesturing_enabled = true
	waiting_for = &"handshake"
	var copied := 0
	while copied < slots.size():
		await get_tree().process_frame
		if _moves.size() > copied:
			await get_tree().create_timer(copy_after).timeout
			Poses.play(person.get_node("AnimationPlayer"), _moves[copied])
			copied += 1
	waiting_for = &""
	player.free_gesturing_enabled = false
	handshakes[name_of(person)] = _moves.duplicate()
	await get_tree().create_timer(0.8).timeout


# How many moves of the handshake you have done.
func moves_done() -> int:
	return _moves.size()


func _on_gestured(action: StringName) -> void:
	if waiting_for != &"handshake":
		return
	var now := Time.get_ticks_msec() / 1000.0
	var info := GestureList.get_list().find(action)
	# The first key of a move with two keys already counted as its own move: the real one takes its place.
	if info != null and info.is_two_keys() and not _moves.is_empty() and _moves[-1] in info.two_keys and now - _last_move_time < 0.3:
		_moves[-1] = action
	elif _moves.size() < slots.size():
		_moves.append(action)
	else:
		return
	_last_move_time = now
	_fill_slot(_moves.size() - 1, action)
	GlobalAudio.playSound(GlobalAudio.CORRECT_BEAT, false, -8.0)


# Your handshake with someone, both of you together, one move on each beat (Chapter 4 does it too).
func do_handshake(person: Node2D, late: bool = false) -> void:
	var animation := person.get_node("AnimationPlayer") as AnimationPlayer
	var beat: float = 60.0 / controller.song_bpm()
	player.perform_rhythm_action(&"rest")
	Poses.play(animation, &"default")
	await _next_beat()
	await _next_beat()
	var moves: Array = handshakes.get(name_of(person), [])
	for index in moves.size():
		# Resting first lets the new move start even when the last one isn't over.
		player.perform_rhythm_action(&"rest")
		player.perform_rhythm_action(moves[index])
		if late:
			get_tree().create_timer(late_by * beat).timeout.connect(Poses.play.bind(animation, moves[index]))
		else:
			Poses.play(animation, moves[index])
			GlobalAudio.playSound(GlobalAudio.PERFECT_SPARKLE, false, -18.0)
		if handshake.visible and index < slots.size():
			_pop(slots[index])
		if index == moves.size() - 1 and not late:
			_clap_together(person)
		await _next_beat()
	await _next_beat()
	player.perform_rhythm_action(&"rest")
	Poses.play(animation, &"default")


# The last move: your hands meet, and bits in both your colours jump off you.
func _clap_together(person: Node2D) -> void:
	GlobalAudio.playSound(clap_sound, true, clap_volume_db)
	for character: Node2D in [player, person]:
		Juice.burst(character, clap_bits)
		character.get_node("FaceSprites").spring(Vector2(1.1, 0.88), 0.5)


# The song keeps playing, so the handshake is on its beat.
func _next_beat() -> void:
	var beat: float = 60.0 / controller.song_bpm()
	var position := GlobalAudio.musicPosition()
	var left := beat
	if position >= 0.0:
		left = beat - fposmod(position - controller.song_first_beat(), beat)
		if left < beat * 0.4:
			left += beat
	await get_tree().create_timer(left).timeout


func _fill_slot(index: int, action: StringName) -> void:
	var picture := slots[index].get_node("Picture") as TextureRect
	picture.texture = controller.lane.player_pose_textures.get(action)
	slots[index].get_node("Number").visible = picture.texture == null
	if picture.texture != null:
		_pop(slots[index])


# The keys of the moves you know from the rounds, so nobody has to remember them.
func _show_keys(on: bool) -> void:
	var row := key_template.get_parent()
	for key in row.get_children():
		if key != key_template:
			key.queue_free()
	row.visible = on
	if not on:
		return
	for action in GestureList.get_list().random_actions():
		var key := key_template.duplicate() as Control
		controller.lane.show_key(key, GestureList.get_list().find(action), true)
		row.add_child(key)
		key.show()


# --- The photo ---

# The two of you doing the last move of your handshake. It goes into the GALLERY on the menu.
func _take_photo(person: Node2D, face: StringName) -> void:
	var who := name_of(person)
	var move: StringName = handshakes[who][-1]
	var you := _pose_in_booth(player, booth.get_node("People/You"), your_photo_face, move)
	var them := _pose_in_booth(person, booth.get_node("People/Them"), face, move)
	_fit_in_photo(you, them)
	booth.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	# One drawn frame is not always enough for the new pose (see emote_capture.gd).
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := booth.get_texture().get_image()
	booth.render_target_update_mode = SubViewport.UPDATE_DISABLED
	you.queue_free()
	them.queue_free()
	if image == null or image.is_empty():
		push_warning("Could not take the photo with " + who)
		return
	GlobalAudio.save_photo(who, image)
	photo.show_photo(ImageTexture.create_from_image(image), messages.photo_caption % [GlobalAudio.shown_name(), who])
	_flash()
	photo.modulate.a = 1.0
	photo.show()
	_pop(photo)
	await get_tree().create_timer(photo_time).timeout
	var fade := create_tween()
	fade.tween_property(photo, "modulate:a", 0.0, 0.5)
	await fade.finished
	photo.hide()


# A copy of someone, standing still in the middle of a pose.
func _pose_in_booth(character: Node2D, spot: Node2D, face: StringName, move: StringName) -> Node2D:
	var copy := character.duplicate(Node.DUPLICATE_SCRIPTS | Node.DUPLICATE_USE_INSTANTIATION) as Node2D
	copy.set_script(null)
	for each_group in copy.get_groups():
		copy.remove_from_group(each_group)
	copy.transform = Transform2D.IDENTITY
	copy.modulate = Color.WHITE
	spot.add_child(copy)
	copy.get_node("FaceSprites").set_face_expression(face)
	var animation := copy.get_node("AnimationPlayer") as AnimationPlayer
	animation.play(&"RESET")
	animation.advance(0.0)
	animation.play(move)
	animation.seek(GestureList.get_list().find(move).picture_time, true)
	animation.pause()
	return copy


# Some moves lean or reach far to one side. This keeps your hands off each other's faces, puts the two of you back
# in the middle, and makes you a bit smaller when a hand would be cut off. You and Them in the PhotoBooth show how
# big you are at most.
func _fit_in_photo(you: Node2D, them: Node2D) -> void:
	var people := booth.get_node("People") as Node2D
	people.transform = Transform2D.IDENTITY
	var body := ["Body"]
	var hands := ["LeftArmPivot/LeftHand", "RightArmPivot/RightHand"]
	var too_close := maxf(_space_of(you, hands).end.x - _space_of(them, body).position.x,
			_space_of(you, body).end.x - _space_of(them, hands).position.x)
	them.global_position.x += maxf(too_close, 0.0)
	var everything := body + hands + ["Accessory", "Accessory/Back"]
	var space := _space_of(you, everything).merge(_space_of(them, everything))
	var room := Vector2(booth.size) - Vector2.ONE * photo_edge * 2.0
	people.scale = Vector2.ONE * minf(1.0, minf(room.x / space.size.x, room.y / space.size.y))
	people.position = Vector2(booth.size) * 0.5 - space.get_center() * people.scale


# The part of the photo that these parts of someone take up.
func _space_of(copy: Node2D, parts: Array) -> Rect2:
	var space := Rect2()
	for part: String in parts:
		var sprite := copy.get_node_or_null(part) as Sprite2D
		if sprite != null and sprite.visible:
			var place := sprite.get_global_transform() * sprite.get_rect()
			space = space.merge(place) if space.has_area() else place
	return space


func _flash() -> void:
	# The click of a camera.
	GlobalAudio.playSound(GlobalAudio.BEAT_TICK, false, 2.0)
	get_tree().create_timer(0.09).timeout.connect(func() -> void: GlobalAudio.playSound(GlobalAudio.BEAT_TICK, false, -2.0))
	if GlobalAudio.reduce_motion:
		return
	flash.modulate.a = 0.9
	flash.show()
	var fade := create_tween()
	fade.tween_property(flash, "modulate:a", 0.0, 0.45)
	fade.tween_callback(flash.hide)
