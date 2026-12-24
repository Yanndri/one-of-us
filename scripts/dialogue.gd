extends PanelContainer

signal line_finished

# The bubble's tail turns to whoever is speaking, wherever they are.
# The duration in say() is the reading time after the text finishes typing.
@export_range(1.0, 120.0, 1.0) var characters_per_second: float = 40.0
# Text speed in Settings multiplies the typing speed: slow, normal, fast. Instant shows the whole line at once.
@export var text_speed_scales: Array[float] = [0.6, 1.0, 1.8]

# Edit these colors on Dialogue in the Inspector, or add another character group.
# NPCs currently belong to the Enemy group.
@export var group_colors: Dictionary[StringName, Color] = {
	&"Friend": Color("ffd34f"),
	&"Leader": Color("a45aef"),
	&"Enemy": Color("a45aef"),
	&"Player": Color("738fe9"),
}
@export var default_text_color: Color = Color("738fe9")
# Somebody you know talks in their own colour, made this much darker so you can read it.
@export_range(0.0, 0.8, 0.05) var known_darker: float = 0.2

# Who each speaker name is. Paths are relative to this Dialogue node. NPC1, NPC2... are the people in
# Group, in the order of its Npcs list, so they are not listed here.
@export var speaker_nodes: Dictionary[StringName, NodePath] = {
	&"Friend1": NodePath("../../Friend"),
	&"Leader": NodePath("../../Leader"),
	&"Player1": NodePath("../../Player"),
}
@export var group_path: NodePath = ^"../../Group"
@export_group("Skip ahead")
# Hold Space (or Enter) this long to fly through lines you have already read, in this game or an earlier one.
# Each of them then stays for only fast_line_time seconds. New lines and questions always stop it.
@export_range(0.1, 2.0, 0.05) var hold_to_skip: float = 0.4
@export_range(0.02, 1.0, 0.01) var fast_line_time: float = 0.1
# The words in the corner that tell you about it. They show once in every game, and while you hold.
@export var skip_hint_path: NodePath = ^"../../Screen/SkipHint"
@export_range(0.0, 20.0, 0.5) var skip_hint_time: float = 5.0
@export_group("Tail")
# Half as much room as a person takes up: the tail ends there. And the shortest and longest it can be.
@export var person_radius: float = 58.0
@export var tail_shortest: float = 22.0
@export var tail_longest: float = 90.0
@export_group("Thoughts")
# What the player thinks shows in the Cloud instead of the bubble, in these smaller, softer words.
@export var thought_color: Color = Color("5f6b8c")
@export_range(8, 40, 1) var thought_font_size: int = 20
@export_group("Pop")
# Every bubble pops open: how small it starts, and how long it takes.
@export_range(0.1, 1.0, 0.05) var pop_from: float = 0.7
@export_range(0.05, 1.0, 0.01) var pop_time: float = 0.2
# With one of these faces, or shaking words, the bubble pops open harder and shakes for a moment.
@export var angry_faces: Array[StringName] = [&"angry", &"grumpy", &"frustrated", &"evil"]
@export_range(0.0, 10.0, 0.5, "suffix:deg") var angry_shake: float = 2.5
# With one of these it opens slowly instead. Thoughts do too.
@export var sad_faces: Array[StringName] = [&"sad_level_1", &"sad_level_2", &"sad_level_3", &"sad_level_4", &"lonely", &"hurt",
		&"guilty", &"ashamed", &"defeated", &"teary", &"heartbroken", &"left_out", &"disappointed", &"sulking", &"sighing"]
@export_range(0.05, 2.0, 0.05) var sad_pop_time: float = 0.5
@export_group("")

@onready var bubble: Polygon2D = $SpeechBodyDesign
@onready var tail: Polygon2D = $Tail
@onready var cloud: Node2D = $Cloud
@onready var dialogue_text: RichTextLabel = $MarginContainer/DialogueText
@onready var messages = %Messages

var _time_remaining: float = 0.0
var _revealed_characters: float = 0.0
var _face_sprites: Node
var _previous_face: StringName = &"default"
var _dialogue_face: StringName = &""
var _face_time_remaining: float = -1.0
# The talking babble, playing only while the line is typing out.
var _babble: AudioStreamPlayer
# Who the tail points at.
var _tail_target: Node2D
# A note stays until close_note(), instead of closing by itself.
var _is_note: bool = false
# A question stays until close_question(), so you can still read it while you pick an answer.
var _is_question: bool = false
# Lines can say [them] for whoever the group picks on in Chapter 2.
var them_name: String = ""
# The FaceSprites of whoever is talking, so their mouth is open while the line types out.
var _talking_face: Node
# Space/Enter or a click on the box: the first press finishes typing, the next skips the line.
# RoundController turns this off while the player is answering a rhythm.
var skip_enabled: bool = true
# Counts lines so a skip only cuts short the wait of the line that was showing.
var _line_id: int = 0
var _skip_line_id: int = -1
var _pop_tween: Tween
# True when this line was read before, how long Space is down, and how long the line has been open.
var _seen_before: bool = false
var _held: float = 0.0
var _open_time: float = 0.0
# How many seconds the hint may still show without holding.
@onready var _hint_left: float = skip_hint_time
@onready var skip_hint: CanvasItem = get_node_or_null(skip_hint_path)


func _ready() -> void:
	# Lines in messages.gd can use BBCode, e.g. [color=red]red[/color], [shake]shake[/shake], [wave]wave[/wave].
	# The typewriter reveals only the visible letters, so tags never show while typing.
	dialogue_text.bbcode_enabled = true
	stop_talking()


# face_override, when given, replaces the face set for this line in messages.gd.
func play_line(line_name: StringName, reading_time_override: float = -1.0, speaker_override: StringName = &"", face_override: StringName = &"") -> void:
	# Read the entry from the Messages node's single dictionary.
	var line = messages.get_message(line_name)
	if line.is_empty():
		push_warning("Unknown dialogue line: " + str(line_name))
		return
	var duration: float = line.reading_time if reading_time_override < 0.0 else reading_time_override
	var speaker := StringName(line.speaker) if speaker_override == &"" else speaker_override
	say(speaker, line.text, duration)
	if visible:
		if face_override != &"":
			line = line.duplicate()
			line["face"] = face_override
		_apply_message_face(speaker, line)
		_pop_open(StringName(line.get("face", &"")), line.text)
	# Use `await dialogue.play_line(...)` to wait before the caller continues.
	# Dialogue typing and rendering keep running while that caller is waiting.
	var wait_time := maxf(float(line.get("wait_time", 0.0)), 0.0)
	var line_id := _line_id
	var timer := get_tree().create_timer(wait_time)
	while is_inside_tree() and timer.time_left > 0.0 and _skip_line_id != line_id:
		await get_tree().process_frame


func say(speaker: StringName, text: String, duration: float = 3.0, thought: bool = false) -> void:
	stop_talking()
	if text.is_empty() or duration <= 0.0:
		return
	var character := _speaker_character(speaker)
	if character == null:
		push_warning("Nobody is called: " + str(speaker))
		return
	_open_bubble(character, fill_in(text), thought_color if thought else _speaker_color(speaker), thought)
	dialogue_text.visible_characters = 0
	_line_id += 1
	_time_remaining = duration
	_seen_before = GlobalAudio.has_read(text)
	_open_time = 0.0
	GlobalAudio.remember_line(text)
	set_process(true)
	if not thought:
		_start_babble(_voice(character))
		_start_mouth(character)


# A line that is not in the messages list (the Break time talks). Waits until it's read.
func say_part(speaker: StringName, text: String, face: StringName = &"") -> void:
	say(speaker, text, reading_time(text))
	if visible:
		_apply_message_face(speaker, {"face": face})
		_pop_open(face, text)
	await wait_until_finished()


# Only the player can hear this one: a cloud, softer words and no voice. Waits until it's read.
func think(text: String) -> void:
	say(&"Player1", text, reading_time(text), true)
	await wait_until_finished()


# Says a line that stays open until close_question(). Comes back once it has finished typing.
func ask(speaker: StringName, text: String, face: StringName = &"") -> void:
	say(speaker, text, INF)
	if not visible:
		return
	_is_question = true
	_apply_message_face(speaker, {"face": face})
	_pop_open(face, text)
	while _is_question and _revealed_characters < dialogue_text.get_total_character_count():
		await get_tree().process_frame


func close_question() -> void:
	if _is_question:
		stop_talking()


# Long enough to read it, after it has finished typing.
static func reading_time(text: String) -> float:
	return clampf(1.0 + text.length() * 0.03, 1.4, 3.5)


# Puts the names in a line.
func fill_in(text: String) -> String:
	return text.replace("[name]", GlobalAudio.shown_name()).replace("[them]",
			them_name if GlobalAudio.knows(them_name) else messages.somebody)


# Shows something about a character next to them, all at once, until close_note() (the endings on the menu).
func show_note(character: Node2D, text: String, color: Color) -> void:
	stop_talking()
	_open_bubble(character, text, color)
	dialogue_text.visible_characters = -1
	_is_note = true


func close_note() -> void:
	if _is_note:
		stop_talking()


func _open_bubble(character: Node2D, text: String, color: Color, thought: bool = false) -> void:
	dialogue_text.text = text
	dialogue_text.add_theme_color_override("default_color", color)
	if thought:
		dialogue_text.add_theme_font_size_override("normal_font_size", thought_font_size)
	else:
		dialogue_text.remove_theme_font_size_override("normal_font_size")
	bubble.visible = not thought
	tail.visible = not thought
	cloud.visible = thought
	cloud.target = character
	_tail_target = character
	_aim_tail()
	show()
	_pop_open(&"sighing" if thought else &"", text)


# The bubble jumps open. Angry lines jump harder and shake, and sad ones open slowly.
func _pop_open(face: StringName, text: String) -> void:
	if _pop_tween != null and _pop_tween.is_valid():
		_pop_tween.kill()
	pivot_offset = bubble.position
	rotation = 0.0
	_pop_tween = create_tween()
	if GlobalAudio.reduce_motion:
		scale = Vector2.ONE
		modulate.a = 0.0
		_pop_tween.tween_property(self, "modulate:a", 1.0, 0.12)
		return
	modulate.a = 1.0
	if face in angry_faces or "[shake" in text:
		scale = Vector2.ONE * pop_from * 0.7
		_pop_tween.tween_property(self, "scale", Vector2.ONE, pop_time * 1.8).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		for shakes in 4:
			var lean := deg_to_rad(angry_shake) * (1.0 if shakes % 2 == 0 else -1.0) * (1.0 - shakes * 0.2)
			_pop_tween.parallel().tween_property(self, "rotation", lean, 0.04).set_delay(shakes * 0.05)
		_pop_tween.parallel().tween_property(self, "rotation", 0.0, 0.06).set_delay(0.2)
	elif face in sad_faces:
		scale = Vector2.ONE * lerpf(pop_from, 1.0, 0.6)
		modulate.a = 0.0
		_pop_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_pop_tween.tween_property(self, "scale", Vector2.ONE, sad_pop_time)
		_pop_tween.parallel().tween_property(self, "modulate:a", 1.0, sad_pop_time * 0.5)
	else:
		scale = Vector2.ONE * pop_from
		_pop_tween.tween_property(self, "scale", Vector2.ONE, pop_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# The tail starts at the edge of the bubble and points at whoever is speaking.
func _aim_tail() -> void:
	if not is_instance_valid(_tail_target):
		return
	var middle := bubble.position
	var target := get_global_transform().affine_inverse() * _tail_target.global_position
	var way := (target - middle).normalized()
	var edge := middle
	for index in bubble.polygon.size():
		var hit = Geometry2D.segment_intersects_segment(middle, middle + way * 1000.0,
				middle + bubble.polygon[index], middle + bubble.polygon[(index + 1) % bubble.polygon.size()])
		if hit != null:
			edge = hit
	var length := clampf(edge.distance_to(target) - person_radius * _tail_target.global_scale.y, tail_shortest, tail_longest)
	# The tail is drawn 100 pixels long, so it only has to be stretched and turned. (Giving it new points
	# every frame made web browsers complain.) It starts a bit inside the bubble, so there is no gap.
	tail.position = edge - way * 26.0
	tail.rotation = way.angle() + PI / 2.0
	tail.scale.y = (length + 26.0) / 100.0


# How high this character talks (set per NPC in the Npcs list on Group).
func _voice(character: Node) -> float:
	return (character.get_meta(&"info") as NpcInfo).voice if character.has_meta(&"info") else 1.0


func wait_until_finished() -> void:
	# Sequences can wait for typing and reading, beyond a shorter wait_time.
	if visible:
		await line_finished


func _speaker_color(speaker: StringName) -> Color:
	var character := _speaker_character(speaker)
	if character != null:
		if character.has_meta(&"info") and character.get_node("FaceSprites").shows_own_look:
			# Dark enough to read on the white bubble.
			return character.get_meta(&"info").own_colour.darkened(known_darker)
		for group in group_colors:
			if character.is_in_group(group):
				return group_colors[group]
	return default_text_color


func _speaker_character(speaker: StringName) -> Node:
	if speaker_nodes.has(speaker):
		return get_node_or_null(speaker_nodes[speaker])
	if String(speaker).begins_with("NPC"):
		# A line written for NPC4 still has a speaker when there are fewer NPCs.
		var people := get_node(group_path).get_children()
		if not people.is_empty():
			return people[posmod(String(speaker).to_int() - 1, people.size())]
	return null


func get_speaker_for_character(character: Node) -> StringName:
	# The speaker name of this character.
	if character != null and character.get_parent() == get_node(group_path):
		return character.name
	for speaker in speaker_nodes:
		if _speaker_character(speaker) == character:
			return speaker
	return &""


func _apply_message_face(speaker: StringName, line: Dictionary) -> void:
	var expression := StringName(line.get("face", &""))
	var character := _speaker_character(speaker)
	if expression == &"" or character == null:
		return
	_face_sprites = character.get_node_or_null("FaceSprites")
	if _face_sprites == null:
		return
	_previous_face = StringName(_face_sprites.get("face_expression"))
	_dialogue_face = expression
	_face_time_remaining = float(line.get("face_time", -1.0))
	_face_sprites.call("set_face_expression", expression)


func _restore_message_face() -> void:
	# Do not overwrite a newer expression set by gameplay while this line was open.
	if is_instance_valid(_face_sprites) and StringName(_face_sprites.get("face_expression")) == _dialogue_face:
		_face_sprites.call("set_face_expression", _previous_face)
	_face_sprites = null
	_dialogue_face = &""
	_face_time_remaining = -1.0


func _start_babble(voice: float = 1.0) -> void:
	_stop_babble()
	_babble = GlobalAudio.playSound(GlobalAudio.TALKING, true, -10.0)
	# Loop it so longer lines keep babbling until the last letter appears.
	if _babble != null:
		_babble.pitch_scale = voice
		var stream: AudioStream = _babble.stream
		if stream is AudioStreamMP3:
			(stream as AudioStreamMP3).loop = true


func _start_mouth(character: Node) -> void:
	_talking_face = character.get_node_or_null("FaceSprites") if character != null else null
	if _talking_face != null and _talking_face.has_method("set_talking"):
		_talking_face.call("set_talking", true)
		# Everyone else turns their face a tiny bit towards them.
		get_tree().call_group(&"faces", &"look_at_character", character)
	else:
		_talking_face = null


func _stop_mouth() -> void:
	if is_instance_valid(_talking_face):
		_talking_face.call("set_talking", false)
	_talking_face = null


# Stops the babble and closes the mouth together: when typing ends, on a skip, or when the line closes.
func _stop_babble() -> void:
	_stop_mouth()
	if is_instance_valid(_babble):
		_babble.stop()
		_babble.queue_free()
	_babble = null


func stop_talking() -> void:
	var was_talking := visible
	_stop_babble()
	_restore_message_face()
	_is_note = false
	_is_question = false
	dialogue_text.text = ""
	dialogue_text.visible_characters = 0
	_revealed_characters = 0.0
	_time_remaining = 0.0
	hide()
	if skip_hint != null:
		skip_hint.hide()
	get_tree().call_group(&"faces", &"look_at_character", null)
	set_process(false)
	if was_talking:
		line_finished.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"ui_accept") or event.is_echo():
		return
	_held = 0.0
	if _advance():
		get_viewport().set_input_as_handled()


# Holding Space goes straight through lines you have read before.
func _skip_ahead(delta: float) -> void:
	_open_time += delta
	_held = _held + delta if skip_enabled and Input.is_action_pressed(&"ui_accept") else 0.0
	var on := _seen_before and _held >= hold_to_skip
	if skip_hint != null:
		skip_hint.visible = _seen_before and skip_enabled and not _is_question and (on or _hint_left > 0.0)
		if skip_hint.visible:
			_hint_left -= delta
	if on and (_open_time >= fast_line_time or _revealed_characters < dialogue_text.get_total_character_count()):
		_advance()


func _input(event: InputEvent) -> void:
	# Only clicks on the box itself advance; clicks anywhere else are still for pointing.
	# (The camera moves the box, so the click is turned into a spot on it.)
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT 			and visible and Rect2(Vector2.ZERO, size).has_point(get_global_transform_with_canvas().affine_inverse() * click.position) and _advance():
		get_viewport().set_input_as_handled()


func _advance() -> bool:
	if not skip_enabled or _is_note:
		return false
	if visible and _revealed_characters < dialogue_text.get_total_character_count():
		# Finish typing the line at once.
		_revealed_characters = dialogue_text.get_total_character_count()
		dialogue_text.visible_characters = -1
		_stop_babble()
		return true
	if _is_question:
		return false
	if visible or _skip_line_id != _line_id:
		# Close the line and stop play_line's wait, so the next line starts now.
		_skip_line_id = _line_id
		stop_talking()
		return true
	return false


func _process(delta: float) -> void:
	_skip_ahead(delta)
	if not visible:
		return
	# The speaker may be moving.
	_aim_tail()
	# Face duration uses real frame time, independent of typewriter/reading time.
	if _face_time_remaining > 0.0:
		_face_time_remaining -= delta
		if _face_time_remaining <= 0.0:
			_restore_message_face()
	# Reveal the existing text rather than rebuilding the string every frame.
	var character_count := dialogue_text.get_total_character_count()
	if _revealed_characters < character_count:
		var speed := characters_per_second * (text_speed_scales[GlobalAudio.text_speed] if GlobalAudio.text_speed < text_speed_scales.size() else 100000.0)
		var typing_time := (character_count - _revealed_characters) / speed
		_revealed_characters = minf(_revealed_characters + delta * speed, character_count)
		dialogue_text.visible_characters = floori(_revealed_characters)
		if _revealed_characters >= character_count:
			# The whole line is showing, so the speaker stops talking.
			_stop_babble()
		# Only count down the reading time once the complete line is visible.
		delta = maxf(delta - typing_time, 0.0)
	_time_remaining -= delta
	if _time_remaining <= 0.0:
		stop_talking()
