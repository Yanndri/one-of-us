extends Node

# What you do while everyone watches you and waits for you to point at someone:
# - point: hold the mouse on somebody. Your hand goes up slowly, and the group copies it. Let go and all the
#   hands go down again. Hold it to the end and everyone points. It counts as:
#     point   the one they are picking on
#     friend  Friend, while they are picking on somebody else
#     leader  the Leader
#     self    yourself: you take the blame
# - stand: stand up for them with the Raise key
# - quiet: do nothing until the ring has closed
# Votes runs the pressure itself, and moves the hands of the group. The rings, the list of choices and the
# "They won't forget this." text are ChoiceRing, HoldRing, Screen/ChoiceList and Screen/MemoryText in Main.tscn.

# Seconds the ring takes to close. The group tells you to hurry up on the way.
@export_range(4.0, 40.0, 1.0) var ring_time: float = 16.0
# The gesture that stands up for someone.
@export var stand_action: StringName = &"hands_up"
# Where the middle of the ring is, from the player's middle.
@export var ring_offset: Vector2 = Vector2(0, 3)
@export_range(0.0, 2.0, 0.05) var ring_fade_time: float = 0.35
@export_group("Heartbeat")
# While the ring closes you hear your heart: seconds between two beats when it is wide open and when it is closed.
@export var heart_sound: AudioStream = preload("res://assets/sounds/game/heartbeat.wav")
@export_range(-40.0, 6.0, 0.5) var heart_volume_db: float = -5.0
@export_range(0.2, 3.0, 0.05) var heart_slow: float = 1.15
@export_range(0.2, 3.0, 0.05) var heart_fast: float = 0.48
# The music sounds far away until you have chosen. Lower is further away.
@export_range(200.0, 8000.0, 50.0) var far_music_hz: float = 700.0
@export_group("Pointing")
# How long you hold the mouse on someone before it counts, and how long the hands take to go down again.
@export_range(0.3, 6.0, 0.1) var hold_time: float = 2.0
@export_range(0.05, 2.0, 0.05) var let_go_time: float = 0.35
# How much your hand shakes on the way up, in pixels.
@export_range(0.0, 10.0, 0.5) var hand_shake: float = 3.0
# How close to the middle of someone the mouse has to be, when it isn't right on them.
@export_range(10.0, 150.0, 5.0) var near_enough: float = 60.0
@export_group("They won't forget this")
# How long after your choice the text shows, and how long the story waits for you to read it.
@export_range(0.0, 3.0, 0.1) var memory_delay: float = 0.8
@export_range(0.0, 5.0, 0.1) var memory_time: float = 1.9
@export_group("")

@onready var controller: Node = get_parent()
@onready var player: Node2D = $"../../Player"
@onready var ring: Node2D = $"../../ChoiceRing"
@onready var hold_ring: Node2D = $"../../HoldRing"
@onready var list: Control = $"../../Screen/ChoiceList"
@onready var memory_text: Control = $"../../Screen/MemoryText"
@onready var _beat_size: float = ring.beat_size

# What the player did: point, friend, leader, self, stand or quiet. Empty while they are still choosing.
var made: StringName = &""
# Who the player pointed at, once they did.
var pointed_at: Node2D
# Who the group wants the player to point at (null when there is nothing to choose).
var target: Node2D
# What the player can do right now. Point covers everyone you can point at.
var allowed: Array[StringName] = []
# Who your hand is on its way to, and how far it is: 0 is down and 1 points right at them.
var aim: Node2D
var hold: float = 0.0
# False while the hands are going down again.
var holding: bool = false

var _time_used: float = 0.0
var _ring_tween: Tween
var _held_by_mouse: bool = false
var _clock: float = 0.0
# True while the ring is closing, and when the next heartbeat is due.
var _heart_on: bool = false
var _until_heart: float = 0.0


func _ready() -> void:
	ring.hide()
	hold_ring.hide()
	player.gestured.connect(_on_gestured)


# Lets the player choose. Call it again with more choices to add them (Chapter 2 explains them one by one).
func open(about: Node2D, choices: Array[StringName] = [&"point", &"stand", &"quiet"]) -> void:
	if target != about:
		target = about
		made = &""
		pointed_at = null
		player.two_keys_enabled = false
		player.quick_pointing = false
		allowed.clear()
		_time_used = 0.0
		ring.time_left = 1.0
		# The bar from the last round makes room for the list.
		controller.lane.hide()
		list.open()
	elif made != &"":
		# They chose before everything was explained, so there is nothing left to add.
		return
	for choice in choices:
		if choice in allowed:
			continue
		allowed.append(choice)
		list.show_row(choice)
		if choice == &"quiet":
			# "Reduce flashing and motion" in Settings: the ring still closes, but doesn't beat.
			ring.beat_size = 0.0 if GlobalAudio.reduce_motion else _beat_size
			_fade_ring(1.0)


# Says a line while the player can already choose. Comes back when it's over, or when they have chosen.
func say(line: StringName, speaker: StringName = &"") -> void:
	if made != &"":
		return
	controller.dialogue.play_line(line, -1.0, speaker)
	while controller.dialogue.visible and made == &"":
		await get_tree().process_frame


# The ring closes for this many seconds. Comes back true as soon as the player has chosen.
func wait(seconds: float) -> bool:
	if made == &"" and not _heart_on:
		_heart_on = true
		_until_heart = 0.0
		GlobalAudio.muffleMusic(true, far_music_hz, 1.2)
	while made == &"" and seconds > 0.0:
		await get_tree().process_frame
		# It waits for you while your hand is on its way to someone.
		var delta := 0.0 if get_tree().paused or holding else get_process_delta_time()
		seconds -= delta
		_time_used += delta
		ring.time_left = clampf(1.0 - _time_used / ring_time, 0.0, 1.0)
		list.small_ring.time_left = ring.time_left
	return made != &""


# Your heart goes quiet and the music is close again (the lullaby round keeps its soft music).
func _stop_heart() -> void:
	if not _heart_on:
		return
	_heart_on = false
	if controller.rhythm.lullaby:
		GlobalAudio.muffleMusic(true, controller.chapters[2].lullaby_cutoff_hz, 0.8)
	else:
		GlobalAudio.muffleMusic(false, far_music_hz, 0.8)


# The choice is over. Whoever did nothing until now stayed quiet.
func close() -> StringName:
	if made == &"":
		_make(&"quiet")
	_drop_hands()
	target = null
	player.two_keys_enabled = true
	player.quick_pointing = true
	allowed.clear()
	return made


# Shows "They won't forget this." beside the person the last choice was about.
func remember(person: Node2D) -> void:
	await get_tree().create_timer(memory_delay).timeout
	# Not while they are still sliding away.
	while controller.votes.pushing:
		await get_tree().process_frame
	var avoid: Array[Rect2] = [controller.chapter_label.get_global_rect()]
	for character: Node2D in controller.votes.seats:
		if character != person and character.visible:
			# Where they are on the screen, which the camera moves.
			var spot := character.get_global_transform_with_canvas().origin
			avoid.append(Rect2(spot - memory_text.person_size, memory_text.person_size * 2.0))
	memory_text.show_beside(person, made, avoid)
	await get_tree().create_timer(memory_time).timeout


# Takes everything off the screen, for "Try again" after Game Over.
func reset() -> void:
	_stop_heart()
	_drop_hands()
	target = null
	player.two_keys_enabled = true
	player.quick_pointing = true
	allowed.clear()
	list.hide()
	ring.hide()
	memory_text.hide()


# --- Holding the mouse to point ---

func can_point() -> bool:
	return target != null and made == &"" and &"point" in allowed


# Your hand starts going up to this person, and everyone else's with it.
func hold_on(person: Node2D) -> void:
	if not can_point() or (holding and aim == person):
		return
	if aim != person:
		_drop_hands()
		aim = person
	holding = true
	hold_ring.show()
	aim.get_node("Selection").set_selected(true)


# The hands go down again. Holding on to the same person before they are down carries on from there.
func let_go() -> void:
	holding = false
	_held_by_mouse = false
	controller.votes.clear_selections()


# Who is under the mouse: anyone at the table, you too. Nobody who was pushed out.
func person_at(spot: Vector2) -> Node2D:
	var nearest: Node2D = null
	var distance := near_enough
	for selection in get_tree().get_nodes_in_group(&"character_selection"):
		var character := selection.get_parent() as Node2D
		if selection.get_viewport() != get_viewport() or not character.is_visible_in_tree() or controller.votes.excluded.has(character):
			continue
		if selection.hit_character(spot):
			return character
		var away := character.get_global_transform_with_canvas().origin.distance_to(spot)
		if away < distance:
			distance = away
			nearest = character
	return nearest


# Only a click that nothing else took, like a button or the speech bubble.
func _unhandled_input(event: InputEvent) -> void:
	if not can_point() or not event is InputEventMouseButton or not event.is_action_pressed(&"point"):
		return
	for blocker in get_tree().get_nodes_in_group(&"blocks_pointing"):
		if blocker.is_visible_in_tree() and blocker.get_global_rect().has_point(event.position):
			return
	var person := person_at(event.position)
	if person != null:
		hold_on(person)
		_held_by_mouse = true
		get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if not holding or not _held_by_mouse:
		return
	if event.is_action_released(&"point"):
		let_go()
	elif event is InputEventMouseMotion:
		# Moving onto someone else starts again on them, and moving away from everyone lets go.
		var person := person_at(event.position)
		if person == null:
			let_go()
		elif person != aim:
			hold_on(person)
			_held_by_mouse = true


# Going to another window in the middle of it lets go too: the game doesn't hear you let go of the mouse there.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and _held_by_mouse:
		let_go()


func _process(delta: float) -> void:
	if ring.visible:
		ring.global_position = player.global_position + ring_offset
	if _heart_on:
		_until_heart -= delta
		if _until_heart <= 0.0:
			_until_heart = lerpf(heart_fast, heart_slow, ring.time_left)
			GlobalAudio.playSound(heart_sound, false, heart_volume_db)
	if aim == null:
		return
	if holding and not can_point():
		let_go()
	var before := hold
	hold = clampf(hold + (delta / hold_time if holding else -delta / let_go_time), 0.0, 1.0)
	_move_hands(delta)
	if holding and floori(hold * 5.0) > floori(before * 5.0) and hold < 1.0:
		var tick := GlobalAudio.playSound(GlobalAudio.BEAT_TICK, false, -4.0)
		tick.pitch_scale = 0.7 + hold * 0.7
	if holding and hold >= 1.0:
		_pointed()
	elif not holding and hold <= 0.0:
		_drop_hands()


func _move_hands(delta: float) -> void:
	_clock += delta
	var shake := 0.0
	if holding and not GlobalAudio.reduce_motion:
		shake = sin(_clock * 58.0) * hand_shake * lerpf(0.4, 1.0, hold)
	# Smooth, so a hand that changes its mind swings over instead of jumping.
	var follow := 1.0 - exp(-16.0 * delta) if hold < 1.0 else 1.0
	Poses.raise_hand(player, aim.global_position, hold, shake, follow)
	controller.votes.copy_finger(aim, hold, follow)
	hold_ring.global_position = aim.global_position
	hold_ring.scale = aim.scale
	hold_ring.filled = hold


# You held it to the end.
func _pointed() -> void:
	var meaning := _what_it_means(aim)
	if meaning == &"":
		let_go()
		controller.dialogue.play_line(&"PointThemOut")
		return
	pointed_at = aim
	# All the hands stay up. Votes takes them from here.
	aim = null
	hold = 0.0
	holding = false
	_held_by_mouse = false
	hold_ring.hide()
	var thump := GlobalAudio.playSound(GlobalAudio.CORRECT_BEAT, false, -2.0)
	thump.pitch_scale = 0.5
	_make(meaning)


# Empty when it's somebody who has nothing to do with it.
func _what_it_means(person: Node2D) -> StringName:
	if person == target:
		return &"point"
	if person == player:
		return &"self"
	if person == controller.leader_animation.get_parent():
		return &"leader"
	if person == controller.votes.friend:
		return &"friend"
	return &""


# Every hand that was on its way goes down at once.
func _drop_hands(yours: bool = true) -> void:
	if aim == null:
		return
	controller.votes.copy_finger(aim, 0.0)
	controller.votes.clear_selections()
	if yours:
		player.perform_rhythm_action(&"rest")
	aim = null
	hold = 0.0
	holding = false
	_held_by_mouse = false
	hold_ring.hide()


func _on_gestured(action: StringName) -> void:
	# Your hands are busy with this now.
	_drop_hands(false)
	if target != null and made == &"" and &"stand" in allowed and action == stand_action:
		_make(&"stand")


func _make(choice: StringName) -> void:
	made = choice
	_stop_heart()
	# Pointing is one row in the list, whoever it was at.
	list.pick(choice if list.rows.has(choice) else &"point")
	_fade_ring(0.0)


func _fade_ring(alpha: float) -> void:
	if _ring_tween != null and _ring_tween.is_valid():
		_ring_tween.kill()
	if alpha > 0.0:
		ring.modulate.a = 0.0
		ring.show()
	_ring_tween = create_tween()
	_ring_tween.tween_property(ring, "modulate:a", alpha, ring_fade_time)
	if alpha <= 0.0:
		_ring_tween.tween_callback(ring.hide)
