extends PanelContainer

# Developer panel for quick testing. Press the ` key (top left of the keyboard) to open or close it.
# The Pause button freezes everything else, so you can look at a moment or try faces on it.
# It only exists when the game runs from the Godot editor or the "Play One Of Us" desktop
# shortcut. In an exported build it removes itself, unless Enabled In Exports is ticked.
#
# Jumps and endings reload the game and fast-forward to that point: every round is played
# for you, dialogue is skipped, and the group's votes are answered the way that path needs.

@export var enabled_in_exports: bool = false
@export var toggle_key: Key = KEY_QUOTELEFT
# Game speed while jumping to a chapter or an ending.
@export_range(2.0, 16.0, 1.0) var fast_forward_speed: float = 8.0
# How long the panel waits before it chooses for you (in game seconds), so the group gets to react.
@export_range(0.0, 10.0, 0.5) var pressure_click_delay: float = 2.0
# The same for everything you do in the breaks.
@export_range(0.0, 5.0, 0.1) var break_click_delay: float = 0.5
# Size of each face in the face picker.
@export var face_thumb_size: Vector2 = Vector2(28, 22)

# What the panel is doing for you. Survives the reload a jump makes.
static var _pending_plan: String = ""
var _plan: String = ""
var _started: bool = false
var _start_wait: float = 0.0
var _in_response: bool = false
var _fail_this_response: bool = false
var _failed_beat: bool = false
var _pressure_time: float = 0.0
var _break_wait: float = 0.0
var _face_character: Node2D = null

@onready var main: Node = owner
@onready var round_controller: Node = main.get_node("RoundController")
@onready var rhythm: Node = round_controller.get_node("Rhythm")
@onready var votes: Node = round_controller.get_node("Votes")
@onready var player: Node = main.get_node("Player")
@onready var dialogue: Node = main.get_node("Control/Dialogue")
@onready var reflection: Control = main.get_node("Screen/ReflectionScreen")
@onready var menu: Control = main.get_node("Screen/Menu")
@onready var lane: Control = main.get_node("Screen/RhythmLane")
@onready var speed_slider: HSlider = %SpeedSlider
@onready var speed_value: Label = %SpeedValue
@onready var character_picker: OptionButton = %CharacterPicker
@onready var face_name: Label = %FaceName
@onready var face_grid: GridContainer = %FaceGrid
@onready var status: Label = %Status


func _ready() -> void:
	if not OS.has_feature("editor") and not enabled_in_exports:
		queue_free()
		return
	hide()
	add_to_group(&"blocks_pointing")
	%Ch1.pressed.connect(_jump.bind("ch1"))
	%Ch2.pressed.connect(_jump.bind("ch2"))
	%Ch3.pressed.connect(_jump.bind("ch3"))
	%Ch4.pressed.connect(_jump.bind("ch4"))
	%WinRound.pressed.connect(_set_plan.bind("win"))
	%FailRound.pressed.connect(_set_plan.bind("fail"))
	%SkipLine.pressed.connect(func() -> void: dialogue._advance())
	%Pause.toggled.connect(_set_paused)
	%Together.pressed.connect(_jump.bind("together"))
	%OneOfUs.pressed.connect(_jump.bind("one_of_us"))
	%Alone.pressed.connect(_jump.bind("alone"))
	%Bystander.pressed.connect(_jump.bind("bystander"))
	%GameOver.pressed.connect(_jump.bind("game_over"))
	%ResetFace.pressed.connect(func() -> void: _show_face(&"default"))
	speed_slider.value_changed.connect(_on_speed_changed)
	rhythm.round_finished.connect(_on_round_finished)
	for character in [player, main.get_node("Friend"), main.get_node("Leader")] + main.get_node("Group").get_children():
		character_picker.add_item(character.name)
		character_picker.set_item_metadata(character_picker.item_count - 1, character)
	character_picker.item_selected.connect(_pick_character)
	_pick_character(0)
	_on_speed_changed(speed_slider.value)
	if _pending_plan != "":
		_plan = _pending_plan
		_pending_plan = ""
		Engine.time_scale = fast_forward_speed
		rhythm.teach_new_gestures = false


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == toggle_key:
		visible = not visible
		get_viewport().set_input_as_handled()


# Drag the panel by any empty spot (like its title) to move it off a character.
func _gui_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null and motion.button_mask & MOUSE_BUTTON_MASK_LEFT:
		position += motion.relative
		accept_event()


# Chapter 1 just restarts the game; every other jump restarts it and fast-forwards.
func _jump(plan: String) -> void:
	_pending_plan = "" if plan == "ch1" else plan
	Engine.time_scale = 1.0
	get_tree().paused = false
	get_tree().reload_current_scene()


# Freezes the whole game except this panel (it runs while paused), so you can look at a moment.
func _set_paused(paused: bool) -> void:
	get_tree().paused = paused
	%Pause.text = "Resume" if paused else "Pause"


func _set_plan(plan: String) -> void:
	_plan = plan
	_in_response = false


func _finish() -> void:
	_plan = ""
	rhythm.teach_new_gestures = true
	Engine.time_scale = speed_slider.value


func _on_speed_changed(value: float) -> void:
	speed_value.text = "%dx" % value
	if _plan == "" or _plan in ["win", "fail"]:
		Engine.time_scale = value


func _on_round_finished(_failed: bool) -> void:
	if _plan in ["win", "fail"]:
		_finish()


func _process(delta: float) -> void:
	_update_status()
	# Long blocks are held for you too.
	player.auto_hold = _plan != ""
	if _plan == "" or get_tree().paused:
		return
	var jumping := _plan not in ["win", "fail"]
	if jumping:
		_press_start(delta)
		# Skip every line, so only the rounds take time.
		if dialogue.visible:
			dialogue._advance()
	_auto_play()
	_auto_choose(delta)
	_auto_break(delta)
	if _plan.begins_with("ch") and round_controller.chapter >= int(_plan.substr(2)):
		_finish()
	elif jumping and reflection.visible:
		_finish()


func _press_start(delta: float) -> void:
	# Keep starting the story until the game has begun: the menu ignores it while it's still loading.
	if _started:
		return
	# The music button hides once the game has really begun.
	if not round_controller.music_button.visible:
		_started = true
		return
	_start_wait += delta
	if _start_wait > 0.5:
		_start_wait = 0.0
		menu.start_story()


# Plays the player's turn: the right gesture on every beat, or one wrong one when this round should fail.
func _auto_play() -> void:
	var responding: bool = rhythm.phase == &"response" and player.rhythm_input_enabled
	if responding and not _in_response:
		_fail_this_response = _plan in ["fail", "game_over"]
		_failed_beat = false
	_in_response = responding
	if not responding:
		return
	for index in rhythm.pattern.size():
		if rhythm.results[index] != "pending" or rhythm.pattern[index] == &"rest":
			continue
		if rhythm.elapsed < rhythm.gesture_positions[index] * rhythm.pass_duration:
			continue
		var action: StringName = rhythm.pattern[index]
		if _fail_this_response and not _failed_beat:
			action = &"clap" if action != &"clap" else &"rock"
		if player.perform_rhythm_action(action) and player.rhythm_input_enabled:
			if action != rhythm.pattern[index]:
				_failed_beat = true
			player.rhythm_action.emit(action)
		break


# When the group pressures you, do what this path needs.
func _auto_choose(delta: float) -> void:
	var choice: Node = round_controller.choice
	if choice.target == null or choice.made != &"":
		_pressure_time = 0.0
		return
	_pressure_time += delta
	if _pressure_time < pressure_click_delay:
		return
	match _choice_for(round_controller.chapter):
		&"point":
			# It keeps holding until the hand is all the way up.
			choice.hold_on(choice.target)
		&"stand":
			if player.perform_rhythm_action(choice.stand_action):
				player.gestured.emit(choice.stand_action)
		# Staying quiet is doing nothing.


# Sits with somebody in the breaks, answers and makes a handshake.
func _auto_break(delta: float) -> void:
	var break_time: Node = round_controller.break_time
	if break_time.waiting_for == &"":
		_break_wait = 0.0
		return
	_break_wait += delta
	if _break_wait < break_click_delay:
		return
	_break_wait = 0.0
	match break_time.waiting_for:
		&"person":
			var people: Array[Node2D] = break_time.people_to_sit_with()
			# Alone needs nobody left who can stand up with you, so that one sits with Friend, who is gone by then.
			var person: Node2D = votes.friend if _plan == "alone" and people.has(votes.friend) else people[0]
			player.pointed_at.emit(person)
		&"answer":
			break_time.answered.emit(0)
		&"handshake":
			var moves := GestureList.get_list().random_actions()
			var move: StringName = moves[break_time.moves_done() % moves.size()]
			if player.perform_rhythm_action(move):
				player.gestured.emit(move)


# Chapter jumps and Together always stand up. Alone needs Friend gone, so it points once, in Chapter 3.
func _choice_for(chapter: int) -> StringName:
	match _plan:
		"one_of_us":
			return &"point"
		"alone":
			return &"point" if chapter == 3 else &"stand"
		"bystander":
			return &"quiet"
	return &"stand"


func _pick_character(index: int) -> void:
	_face_character = character_picker.get_item_metadata(index)
	for child in face_grid.get_children():
		child.queue_free()
	var faces: Dictionary = _face_character.get_node("FaceSprites").face_textures()
	for expression in faces:
		var button := TextureButton.new()
		button.texture_normal = faces[expression]
		button.ignore_texture_size = true
		button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		button.custom_minimum_size = face_thumb_size
		button.tooltip_text = expression
		button.pressed.connect(_show_face.bind(StringName(expression)))
		face_grid.add_child(button)
	face_name.text = String(_face_character.get_node("FaceSprites").face_expression)


func _show_face(expression: StringName) -> void:
	_face_character.get_node("FaceSprites").set_face_expression(expression)
	face_name.text = String(expression)


func _update_status() -> void:
	if not visible:
		return
	var chapter_node: Node = round_controller.current_chapter()
	var round_text := str(int(chapter_node.get("round_index")) + 1) if chapter_node.get("round_index") != null else "-"
	var faces: Node = player.get_node("FaceSprites")
	var face := String(faces.face_expression)
	if face == "default":
		face = String(faces.default_face_expression)
	var doing := ""
	if _plan != "":
		doing = "\nWorking on: " + _plan.replace("_", " ") + " ..."
	status.text = "Chapter %d, round %s, %s\nYou: %s, given in: %s, times quiet: %d%s" % [
		round_controller.chapter, round_text, rhythm.phase, face, "yes" if player.gave_in else "no", player.times_quiet, doing]
