extends Control

# The bar at the bottom. The marker moves along it, and each gesture sits on its beat with its key under it.
# This script shows results; Rhythm is responsible for judging input.

@export_group("Hit words")
@export var perfect_text: String = "Perfect!"
@export var good_text: String = "Good!"
@export var wrong_text: String = "Oops!"
@export var missed_text: String = "Missed!"
@export var perfect_color: Color = Color("ffe066")
@export var good_color: Color = Color("7dea9b")
@export var mistake_color: Color = Color("ff7a70")
# Used instead when Colour-blind is on in Settings: blue for Good and orange for mistakes are easy to tell apart.
@export var colour_blind_good_color: Color = Color("5aa9ff")
@export var colour_blind_mistake_color: Color = Color("ff9a1f")
@export_range(0.1, 2.0, 0.05) var word_time: float = 0.6
# How far a word floats up, in pixels.
@export_range(0.0, 60.0, 1.0) var word_rise: float = 16.0
@export_group("Combo")
# The combo count shows once this many hits are in a row.
@export_range(2, 10, 1) var combo_min: int = 3
@export var combo_format: String = "x%d"
@export_group("Blocks")
# The block behind a gesture, after the player's press.
@export var correct_block_color: Color = Color(0.3, 0.85, 0.45)
@export var mistake_block_color: Color = Color(1.0, 0.35, 0.3)
# Beats close together: their words move apart until there is this much space between them, in pixels.
@export_range(0.0, 40.0, 1.0) var word_gap: float = 8.0
# The Leader's picture of a gesture the player got wrong is faded to this.
@export_range(0.0, 1.0, 0.05) var mistake_picture_alpha: float = 0.4

@onready var leader_marker: Control = $LeaderMarker
@onready var player_marker: Control = $PlayerMark
@onready var beat_marks: Control = $BeatMarks
@onready var step_plots: Control = $StepPlots
@onready var player_plots: Control = $PlayerPlots
# Visible samples in the editor; the marks in the game are copies of these designs.
@onready var beat_template: Control = $BeatTemplate
@onready var leader_step_template: Control = $LeaderStepTemplate
@onready var player_step_template: Control = $PlayerStepTemplate
@onready var word_template: RichTextLabel = $WordTemplate
@onready var combo_label: RichTextLabel = $Combo

var leader_progress: float = 0.0
var player_progress: float = 0.0
var pose_textures: Dictionary = {}
var player_pose_textures: Dictionary = {}


func _ready() -> void:
	for template in [beat_template, leader_step_template, player_step_template, word_template]:
		template.hide()
	resized.connect(_layout_marks)
	player_marker.hide()
	_layout_marks()


func show_leader(progress: float) -> void:
	leader_progress = clampf(progress, 0.0, 1.0)
	_layout_marks()


func show_player(progress: float) -> void:
	leader_marker.hide()
	player_marker.show()
	player_progress = clampf(progress, 0.0, 1.0)
	_layout_marks()


func reset_round() -> void:
	# Reuse captured gesture images, but remove the previous attempt's marks.
	_clear(step_plots)
	_clear(player_plots)
	combo_label.hide()
	leader_progress = 0.0
	player_progress = 0.0
	leader_marker.show()
	player_marker.hide()
	_layout_marks()


# A thin line on every beat of the bar.
func show_beats(count: int) -> void:
	_clear(beat_marks)
	for beat in range(1, count):
		var mark := beat_template.duplicate() as Control
		mark.set_meta("progress", float(beat) / count)
		beat_marks.add_child(mark)
		mark.show()
	_layout_marks()


func _clear(plots: Control) -> void:
	for step in plots.get_children():
		plots.remove_child(step)
		step.queue_free()


func prepare_icons() -> void:
	# The offscreen character is rendered once per pose, then its images are reused.
	pose_textures = await $EmoteCapture.capture_poses()
	player_pose_textures = await $EmoteCapture.capture_poses(get_node("../../Player"))


# The same pictures of somebody else, for when Friend is the one who shows a new move.
func pictures_of(character: Node2D) -> Dictionary:
	return await $EmoteCapture.capture_poses(character)


func refresh_player_icons() -> void:
	# The player changed colour or shape on the start menu, so their lane icons are redrawn.
	player_pose_textures = await $EmoteCapture.capture_poses(get_node("../../Player"))


func plot_step(index: int, progress: float, action: StringName, block_width: float) -> void:
	# The template supplies the design; code only supplies timing and content.
	if step_plots.has_node("Step%d" % index):
		return
	var step := leader_step_template.duplicate() as Control
	step.name = "Step%d" % index
	step.set_meta("progress", progress)
	step_plots.add_child(step)
	step.show()
	step.get_node("Emote").texture = pose_textures.get(action)
	var info := GestureList.get_list().find(action)
	show_key(step.get_node("KeyRow"), info)
	# The block is as wide as the timing window, centered on the beat.
	var block := step.get_node("Block") as Control
	block.size.x = block_width
	block.position.x = -block_width * 0.5
	_layout_marks()
	_move_words_apart(step_plots.get_node_or_null("Step%d" % (index - 1)), step)
	_pop(step.get_node("Emote"))


# On half beats the words would run into each other, so both move over a little.
func _move_words_apart(left: Control, right: Control) -> void:
	if left == null:
		return
	var left_row := left.get_node("KeyRow") as Control
	var right_row := right.get_node("KeyRow") as Control
	var needed := (left_row.get_combined_minimum_size().x + right_row.get_combined_minimum_size().x) * 0.5 + word_gap
	var missing := needed - (right.position.x - left.position.x)
	if missing > 0.0:
		left_row.position.x -= missing * 0.5
		right_row.position.x += missing * 0.5


# result is perfect, good, wrong or missed.
func show_result(index: int, result: String) -> void:
	var step := step_plots.get_node_or_null("Step%d" % index) as Control
	if step == null:
		return
	var correct := result == "perfect" or result == "good"
	var cb := GlobalAudio.colour_blind
	step.get_node("Block").color = (colour_blind_good_color if cb else correct_block_color) if correct else (colour_blind_mistake_color if cb else mistake_block_color)
	var good := colour_blind_good_color if cb else good_color
	var mistake := colour_blind_mistake_color if cb else mistake_color
	# The player's own picture takes the Leader's place on a hit.
	step.get_node("Emote").modulate.a = 0.0 if correct else mistake_picture_alpha
	match result:
		"perfect":
			_show_word(step.position.x, perfect_text, perfect_color)
		"good":
			_show_word(step.position.x, good_text, good)
		"wrong":
			_show_word(step.position.x, wrong_text, mistake)
		"missed":
			_show_word(step.position.x, missed_text, mistake)


func plot_player_step(progress: float, action: StringName) -> Control:
	# Copy the editable player design at the actual input timing.
	var step := player_step_template.duplicate() as Control
	step.set_meta("progress", clampf(progress, 0.0, 1.0))
	player_plots.add_child(step)
	step.show()
	step.get_node("Emote").texture = player_pose_textures.get(action)
	_layout_marks()
	_pop(step.get_node("Emote"))
	return step


# Fills a key row: the key's picture and the gesture's word. A key the player chose shows as a letter,
# and Settings can hide the key letters altogether (the "New move!" card passes always, so it still shows them).
# A move with two keys shows both, with a plus between them.
static func show_key(row: Control, info: GestureInfo, always: bool = false) -> void:
	var letters := GlobalAudio.show_key_letters or always
	var keys: Array[StringName] = [info.action]
	if info.is_two_keys():
		keys.assign(info.two_keys)
	var custom := keys.any(func(action: StringName) -> bool: return GlobalAudio.has_custom_key(action))
	var pictures: Array[TextureRect] = [row.get_node("Key"), row.get_node("Key2")]
	for i in pictures.size():
		pictures[i].visible = letters and not custom and i < keys.size()
		if i < keys.size():
			pictures[i].texture = GestureList.get_list().find(keys[i]).key_icon
	row.get_node("Plus").visible = pictures[1].visible
	var label := row.get_node("Action") as RichTextLabel
	label.text = info.label
	if letters and custom:
		label.text = "%s  %s" % ["+".join(keys.map(func(action: StringName) -> String: return GlobalAudio.key_name(action))), info.label]


func _pop(thing: Control) -> void:
	thing.pivot_offset = thing.size * 0.5
	thing.scale = Vector2.ONE * 0.6
	# Made by the thing itself, so clearing the bar mid-pop is safe.
	thing.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(thing, "scale", Vector2.ONE, 0.2)


func _show_word(x: float, text: String, color: Color) -> void:
	# A word pops up over the beat, rises and fades.
	var word := word_template.duplicate() as RichTextLabel
	word.text = text
	word.add_theme_color_override("default_color", color)
	add_child(word)
	word.show()
	word.position.x = clampf(x - word.size.x * 0.5, 0.0, size.x - word.size.x)
	_pop(word)
	var tween := word.create_tween().set_parallel()
	tween.tween_property(word, "position:y", word.position.y - word_rise, word_time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(word, "modulate:a", 0.0, word_time * 0.4).set_delay(word_time * 0.6)
	tween.chain().tween_callback(word.queue_free)


func show_combo(count: int) -> void:
	# Hits in a row, near the end of the bar. It pops a little bigger with each hit.
	if count < combo_min:
		combo_label.hide()
		return
	combo_label.text = combo_format % count
	combo_label.show()
	_pop(combo_label)


func travel_width() -> float:
	# Pixels the markers travel from 0% to 100%, so timing can be drawn to scale.
	return maxf(size.x - leader_marker.size.x, 0.0)


func _layout_marks() -> void:
	# Normalized progress (0 to 1) lets resizing keep notes and markers aligned.
	if not is_node_ready():
		return
	var travel := travel_width()
	leader_marker.position.x = travel * leader_progress
	player_marker.position.x = travel * player_progress
	for plots in [beat_marks, step_plots, player_plots]:
		for step in plots.get_children():
			step.position.x = travel * float(step.get_meta("progress")) + leader_marker.size.x * 0.5
