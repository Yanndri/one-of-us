extends Node

# What you do while the group pressures you to point at someone:
# - point: click on them
# - stand: stand up for them with the Raise key
# - quiet: do nothing until the ring has closed
# Votes runs the pressure itself. The ring, the list of choices and the "They won't forget this." text
# are ChoiceRing, Screen/ChoiceList and Screen/MemoryText in Main.tscn.

# Seconds the ring takes to close. The group turns to you one by one on the way.
@export_range(4.0, 40.0, 1.0) var ring_time: float = 16.0
# The gesture that stands up for someone.
@export var stand_action: StringName = &"hands_up"
# Where the middle of the ring is, from the player's middle.
@export var ring_offset: Vector2 = Vector2(0, 3)
@export_range(0.0, 2.0, 0.05) var ring_fade_time: float = 0.35
@export_group("They won't forget this")
# How long after your choice the text shows, and how long the story waits for you to read it.
@export_range(0.0, 3.0, 0.1) var memory_delay: float = 0.8
@export_range(0.0, 5.0, 0.1) var memory_time: float = 1.9
@export_group("")

@onready var controller: Node = get_parent()
@onready var player: Node2D = $"../../Player"
@onready var ring: Node2D = $"../../ChoiceRing"
@onready var list: Control = $"../../Screen/ChoiceList"
@onready var memory_text: Control = $"../../Screen/MemoryText"
@onready var _beat_size: float = ring.beat_size

# What the player did: point, stand or quiet. Empty while they are still choosing.
var made: StringName = &""
# Who the group wants the player to point at (null when there is nothing to choose).
var target: Node2D
# What the player can do right now.
var allowed: Array[StringName] = []

var _time_used: float = 0.0
var _ring_tween: Tween


func _ready() -> void:
	ring.hide()
	player.gestured.connect(_on_gestured)


# Lets the player choose. Call it again with more choices to add them (Chapter 2 explains them one by one).
func open(about: Node2D, choices: Array[StringName] = [&"point", &"stand", &"quiet"]) -> void:
	if target != about:
		target = about
		made = &""
		player.two_keys_enabled = false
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
	# They may already be pointing at them.
	_check_pointing()


# Says a line while the player can already choose. Comes back when it's over, or when they have chosen.
# With any_click it also comes back when they point at anyone else.
func say(line: StringName, speaker: StringName = &"", any_click: bool = false) -> void:
	if made != &"":
		return
	var clicked_before: Node = controller.votes.player_target()
	controller.dialogue.play_line(line, -1.0, speaker)
	while controller.dialogue.visible and made == &"":
		var clicked: Node = controller.votes.player_target()
		if any_click and clicked != null and clicked != clicked_before and clicked != target:
			return
		await get_tree().process_frame


# The ring closes for this many seconds. Comes back true as soon as the player has chosen.
func wait(seconds: float) -> bool:
	while made == &"" and seconds > 0.0:
		await get_tree().process_frame
		var delta := 0.0 if get_tree().paused else get_process_delta_time()
		seconds -= delta
		_time_used += delta
		ring.time_left = clampf(1.0 - _time_used / ring_time, 0.0, 1.0)
		list.small_ring.time_left = ring.time_left
	return made != &""


# The choice is over. Whoever did nothing until now stayed quiet.
func close() -> StringName:
	if made == &"":
		_make(&"quiet")
	target = null
	player.two_keys_enabled = true
	allowed.clear()
	return made


# Shows "They won't forget this." beside the person the last choice was about.
func remember(person: Node2D) -> void:
	await get_tree().create_timer(memory_delay).timeout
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
	target = null
	player.two_keys_enabled = true
	allowed.clear()
	list.hide()
	ring.hide()
	memory_text.hide()


func _process(_delta: float) -> void:
	if ring.visible:
		ring.global_position = player.global_position + ring_offset
	_check_pointing()


func _check_pointing() -> void:
	if target != null and made == &"" and &"point" in allowed and target.get_node("Selection").selected:
		_make(&"point")


func _on_gestured(action: StringName) -> void:
	if target != null and made == &"" and &"stand" in allowed and action == stand_action:
		_make(&"stand")


func _make(choice: StringName) -> void:
	made = choice
	list.pick(choice)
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
