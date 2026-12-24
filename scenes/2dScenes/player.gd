extends CharacterBody2D

# Plays the player's gestures. RoundController decides whether they are correct.
# Only scored inputs emit this signal; free gestures after the round do not.
signal rhythm_action(action: StringName)
# Every gesture done with a key, scored or not.
signal gestured(action: StringName)
# Emitted whenever the player points at someone with the mouse, or stops pointing (null).
signal pointed_at(target: Node2D)

# Scored input is enabled only during the response. Free input starts afterward.
var rhythm_input_enabled: bool = false
var free_gesturing_enabled: bool = false
# Off while one click may not point: when the group watches you (there you hold the mouse, see Choice), and
# while you sit with someone in the break.
var quick_pointing: bool = true

@export_range(0.01, 1.0, 0.01) var pointing_tween_duration: float = 0.2
# Two keys pressed within this many seconds of each other count as together (A + D).
@export_range(0.02, 0.3, 0.01, "suffix:s") var two_keys_time: float = 0.12
# Your resting face is shy while you stay yourself. Once you give in to the group, it
# becomes this face instead (the fake smile everyone else wears).
@export var gave_in_face: StringName = &"fake_smile"
# Your face right after you give in, while the one you pointed at is pushed out.
@export var gave_in_moment_face: StringName = &"guilty"
# Your face while you stand up for someone, and after you said nothing while they were pushed out.
@export var stand_up_face: StringName = &"angry"
@export var stayed_quiet_face: StringName = &"ashamed"
# Each mistake in a round shows one of these at random (a different one from the last).
# It stays until the round ends instead of flashing back to normal.
@export var mistake_faces: Array[StringName] = [&"dizzy", &"panicked", &"scared"]
# When you clear a round, your face shows one of these (picked at random) until the next round.
@export var round_cleared_faces: Array[StringName] = [&"joyful", &"starstruck"]
# Shown instead while the group is being mean to someone: you kept up, but that's nothing to be happy about.
@export var round_cleared_worried_faces: Array[StringName] = [&"disappointed", &"guilty"]
# When you fail a round, your face shows one of these (picked at random) until the next round.
@export var round_failed_faces: Array[StringName] = [&"dizzy", &"panicked"]

var pointing_tween: Tween
# Off while the group pressures you: Raise is an answer there, so it must not turn into another move.
var two_keys_enabled: bool = true
# The last key's gesture, and when it was pressed (in seconds).
var _last_key: StringName = &""
var _last_key_time: float = -1.0
var _mistakes_this_round: int = 0
# Prevent a new gesture or mouse point from interrupting the current gesture.
var _gesture_locked: bool = false
var sadness_level: int = 0
# True once you have given in to the group (pointed when they wanted you to).
var gave_in: bool = false
# How many times you said nothing while the group pushed someone out.
var times_quiet: int = 0
# True once you stood up for someone, took the blame for them, or pointed at the Leader instead.
var stood_up: bool = false

@onready var pointing: Node2D = $Pointing
@onready var pointing_hand: Sprite2D = $Pointing/PointHand
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var face_sprites = $FaceSprites


func _ready() -> void:
	animation_player.animation_finished.connect(_on_gesture_finished)
	# Aim around the body center, with the finger aligned to local +X.
	pointing.position = Vector2.ZERO
	pointing_hand.position = Vector2(76.0, 0.0)
	pointing_hand.rotation = PI / 4.0


func _unhandled_input(event: InputEvent) -> void:
	# Input Map owns the keys. Key-repeat events are ignored by is_action_pressed.
	if rhythm_input_enabled or free_gesturing_enabled:
		for key in GestureList.get_list().key_actions():
			if event.is_action_pressed(key):
				var action := _with_last_key(key)
				if action != key:
					# The first key already started its own move: this one takes its place.
					_gesture_locked = false
				var accepted := perform_rhythm_action(action)
				if accepted:
					gestured.emit(action)
					if rhythm_input_enabled:
						rhythm_action.emit(action)
				get_viewport().set_input_as_handled()
				return
		if rhythm_input_enabled:
			return
	# While quick pointing is off, a click is for Choice.
	if quick_pointing and event.is_action_pressed(&"point"):
		if event is InputEventMouseButton:
			_point_at_clicked_character(event.position)
		get_viewport().set_input_as_handled()


# The move this key makes: its own, or the one with two keys when another key was pressed just before it.
func _with_last_key(key: StringName) -> StringName:
	var now := Time.get_ticks_usec() / 1000000.0
	var together := &""
	if two_keys_enabled and _last_key != &"" and now - _last_key_time <= two_keys_time / maxf(Engine.time_scale, 0.01):
		together = GestureList.get_list().two_key_move(_last_key, key)
	_last_key = key if together == &"" else &""
	_last_key_time = now
	return key if together == &"" else together


func _point_at_clicked_character(viewport_position: Vector2) -> void:
	if rhythm_input_enabled or _gesture_locked or not quick_pointing:
		return
	# Pick the target first, then update every outline from that one selection.
	# A click on empty space or self leaves the target empty and clears all outlines.
	var target_selection: Node = null
	for selection in get_tree().get_nodes_in_group(&"character_selection"):
		var character := selection.get_parent() as Node2D
		if character == self or selection.get_viewport() != get_viewport():
			continue
		if selection.hit_character(viewport_position):
			target_selection = selection
			break
	for selection in get_tree().get_nodes_in_group(&"character_selection"):
		if selection.get_viewport() == get_viewport():
			selection.set_selected(selection == target_selection)
	if target_selection != null:
		point_at(target_selection.get_parent().global_position)
	pointed_at.emit(target_selection.get_parent() if target_selection != null else null)


# --- Long blocks ---

# The move whose key you keep down for a long block (Rhythm sets it). Other keys wait until it is over.
var held_move: StringName = &""
# The dev panel holds the keys for you.
var auto_hold: bool = false


# True while every key of this move is down.
func is_holding(action: StringName) -> bool:
	if auto_hold:
		return true
	var info := GestureList.get_list().find(action)
	var keys: Array = info.two_keys if info != null and info.is_two_keys() else [action]
	return keys.all(func(key: StringName) -> bool: return Input.is_action_pressed(key))


func perform_rhythm_action(action: StringName) -> bool:
	if held_move != &"":
		if action != &"rest":
			return false
		held_move = &""
	# A round/phase reset can always return the player to rest.
	# Other inputs are ignored until the gesture's animation finishes. In a round a new gesture
	# interrupts the old one instead, so fast songs never swallow a key.
	if action != &"rest" and _gesture_locked and not rhythm_input_enabled:
		return false
	_gesture_locked = action != &"rest"
	if action != &"rest":
		# A gesture drops the pointing hand.
		pointed_at.emit(null)
	if pointing_tween and pointing_tween.is_valid():
		pointing_tween.kill()
	# Restore the open hands when changing from a pointing pose.
	Poses.play(animation_player, &"default" if action == &"rest" else action, false)
	return true


func _on_gesture_finished(_animation: StringName) -> void:
	_gesture_locked = false


@export_group("Standing up for someone")
# Everything holds still for this many seconds first, then your hands go up this much bigger than a normal Raise.
@export_range(0.0, 1.0, 0.01) var stand_up_pause: float = 0.22
@export_range(1.0, 2.0, 0.05) var stand_up_hands: float = 1.4
@export var stand_up_sound: AudioStream = preload("res://assets/sounds/game/low_note.wav")
@export_group("")
var _hands_tween: Tween


# Standing up for someone: your raised hands stay up, with a brave face, until lower_hands().
func stand_up(action: StringName = &"hands_up") -> void:
	face_sprites.set_face_expression(stand_up_face)
	await Juice.hold_still(self, stand_up_pause)
	_grow_hands(stand_up_hands, 0.35)
	face_sprites.spring(Vector2(0.86, 1.2), 0.6)
	Juice.play(stand_up_sound, 0.75, -4.0)
	Juice.play(stand_up_sound, 1.125, -7.0)
	Juice.burst(self, 12)
	if animation_player.current_animation != action:
		perform_rhythm_action(&"rest")
		perform_rhythm_action(action)
	var highest := GestureList.get_list().find(action).picture_time
	while animation_player.current_animation == action and animation_player.current_animation_position < highest:
		await get_tree().process_frame
	if animation_player.current_animation == action:
		animation_player.pause()


func _grow_hands(size: float, seconds: float) -> void:
	if _hands_tween != null and _hands_tween.is_valid():
		_hands_tween.kill()
	_hands_tween = create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for arm in [$LeftArmPivot, $RightArmPivot]:
		_hands_tween.tween_property(arm, "scale", Vector2.ONE * size, seconds)


func lower_hands() -> void:
	_grow_hands(1.0, 0.2)
	perform_rhythm_action(&"rest")
	reset_gesture_feedback()


# More accusing NPCs make the player's resting face progressively sadder.
func set_pointing_pressure(pointing_count: int, total_npcs: int) -> void:
	sadness_level = 0
	if pointing_count > 0 and total_npcs > 0:
		sadness_level = clampi(ceili(float(pointing_count) / total_npcs * 4.0), 1, 4)
	var resting := gave_in_face if gave_in else &"default"
	var expression := resting if sadness_level == 0 else StringName("sad_level_%d" % sadness_level)
	face_sprites.set_default_face_expression(expression)


# A correct beat shows happy. A mistake shows a random face from mistake_faces, and it stays
# (even over later correct beats) until the round ends.
func show_gesture_feedback(correct: bool) -> void:
	if correct:
		if _mistakes_this_round == 0:
			face_sprites.set_face_expression(&"happy")
		return
	if not mistake_faces.is_empty():
		# Random, but not the same face twice in a row.
		var current := StringName(face_sprites.face_expression)
		var others := mistake_faces.filter(func(face): return face != current)
		face_sprites.set_face_expression(others.pick_random() if not others.is_empty() else mistake_faces.pick_random())
	_mistakes_this_round += 1


func show_round_cleared(worried: bool = false) -> void:
	reset_gesture_feedback()
	var faces := round_cleared_worried_faces if worried else round_cleared_faces
	if not faces.is_empty():
		face_sprites.set_face_expression(faces.pick_random())


func show_round_failed() -> void:
	# Cancel a pending wrong-beat reset so it cannot clear this face early.
	reset_gesture_feedback()
	if not round_failed_faces.is_empty():
		face_sprites.set_face_expression(round_failed_faces.pick_random())


# A story moment's face (guilty, ashamed, defeated...). Clears any round cleared or failed face
# on top first, so the story face is what actually shows.
func show_story_face(expression: StringName) -> void:
	reset_gesture_feedback()
	face_sprites.set_default_face_expression(expression)


func reset_gesture_feedback() -> void:
	_mistakes_this_round = 0
	face_sprites.set_face_expression(&"default")


# Mouse pointing is separate from rhythm input and works after the response.
func point_at(target: Vector2) -> void:
	if _gesture_locked:
		return
	if pointing.global_position.distance_squared_to(target) < 0.001:
		return
	animation_player.play("pointing")
	animation_player.advance(0.0)
	# The finger points away from you again, if you pointed at yourself before.
	pointing_hand.position = Vector2(76.0, 0.0)
	pointing_hand.rotation = PI / 4.0
	if pointing_tween and pointing_tween.is_valid():
		pointing_tween.kill()
	# Wrap the angle difference so the hand always takes the shortest turn.
	var target_angle := pointing.get_angle_to(target) + pointing.rotation
	var end_angle := pointing.rotation + wrapf(
		target_angle - pointing.rotation, -PI, PI
	)
	pointing_tween = create_tween()
	pointing_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	pointing_tween.tween_property(
		pointing, "rotation", end_angle, pointing_tween_duration
	)
