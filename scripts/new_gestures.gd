extends Control

# The "New move!" card on the table. It shows each new gesture with its key, the Leader does it (or Friend,
# in the round where the two of you play together), and the round starts once the player has tried them all.

# Starts anyway after this many seconds.
@export_range(1.0, 60.0, 0.5) var longest_wait: float = 12.0
# How long the card stays after the last gesture was tried.
@export_range(0.0, 3.0, 0.1) var wait_after_trying: float = 0.7
# The gesture is shown this often, in seconds.
@export_range(0.5, 5.0, 0.1) var leader_shows_every: float = 1.4
@export var one_title: String = "New move! Try it:"
@export var many_title: String = "New moves! Try them:"
@export var two_keys_title: String = "New move! Both keys at once:"
@export var hold_title: String = "Long block! Keep the key down:"
# How long you hold the key on that card, in seconds.
@export_range(0.2, 4.0, 0.1) var hold_seconds: float = 1.2
@export var tried_color: Color = Color("2fa85a")
# White line around it, so the green stands out from the brown table.
@export_range(0, 20) var tried_outline: int = 8

@onready var controller: Node = $"../../RoundController"
@onready var title: RichTextLabel = $Title
@onready var row: HBoxContainer = $Row
# A sample to edit; each gesture gets a copy of it.
@onready var template: Control = $Row/Template

# action: its card, for the ones still to try.
var _to_try: Dictionary = {}


func _ready() -> void:
	hide()
	template.hide()
	$"../../Player".gestured.connect(_on_gestured)


func show_gestures(actions: Array[StringName], pictures: Dictionary) -> void:
	for card in row.get_children():
		if card != template:
			row.remove_child(card)
			card.queue_free()
	_to_try.clear()
	title.text = one_title if actions.size() == 1 else many_title
	if actions.size() == 1 and GestureList.get_list().find(actions[0]).is_two_keys():
		title.text = two_keys_title
	for action in actions:
		var info := GestureList.get_list().find(action)
		var card := template.duplicate() as Control
		card.get_node("Picture").texture = pictures.get(action)
		# The card always shows the key, even when key letters are hidden on the bar.
		controller.lane.show_key(card.get_node("KeyRow"), info, true)
		row.add_child(card)
		card.show()
		_to_try[action] = card
	show()
	var waited := 0.0
	var until_shown := 0.0
	var shown := 0
	while not _to_try.is_empty() and waited < longest_wait:
		if until_shown <= 0.0:
			until_shown = leader_shows_every
			Poses.play(controller.current_chapter().move_teacher(), actions[shown % actions.size()])
			shown += 1
		await get_tree().process_frame
		var delta := get_process_delta_time()
		waited += delta
		until_shown -= delta
	Poses.play(controller.current_chapter().move_teacher(), &"default")
	if _to_try.is_empty():
		await get_tree().create_timer(wait_after_trying).timeout
	hide()


# The first long block: hold the key until the little bar is full. The teacher keeps their hands up too.
func show_hold(action: StringName, pictures: Dictionary) -> void:
	for card in row.get_children():
		if card != template:
			row.remove_child(card)
			card.queue_free()
	_to_try.clear()
	title.text = hold_title
	var info := GestureList.get_list().find(action)
	var card := template.duplicate() as Control
	card.get_node("Picture").texture = pictures.get(action)
	controller.lane.show_key(card.get_node("KeyRow"), info, true)
	row.add_child(card)
	card.show()
	var bar := card.get_node("HoldBar") as ProgressBar
	bar.show()
	show()
	var player: Node2D = $"../../Player"
	var teacher: AnimationPlayer = controller.current_chapter().move_teacher()
	Poses.play(teacher, action)
	var waited := 0.0
	var held := 0.0
	while held < hold_seconds and waited < longest_wait:
		await get_tree().process_frame
		var delta := get_process_delta_time()
		waited += delta
		held = held + delta if player.is_holding(action) else maxf(held - delta * 3.0, 0.0)
		bar.value = held / hold_seconds
		_stay_up(teacher, action, info.picture_time, true)
		_stay_up(player.animation_player, action, info.picture_time, player.is_holding(action))
	if held >= hold_seconds:
		_mark_tried(card)
		await get_tree().create_timer(wait_after_trying).timeout
	Poses.play(teacher, &"default")
	hide()


# Stops a move with the hands at their highest, or lets it go on.
func _stay_up(animation: AnimationPlayer, action: StringName, highest: float, on: bool) -> void:
	if StringName(animation.assigned_animation) != action:
		return
	if on and animation.is_playing() and animation.current_animation_position >= highest:
		animation.pause()
	elif not on and not animation.is_playing() and animation.current_animation_position < animation.current_animation_length:
		animation.play()


func _on_gestured(action: StringName) -> void:
	if not visible or not _to_try.has(action):
		return
	_mark_tried(_to_try[action])
	_to_try.erase(action)


func _mark_tried(card: Control) -> void:
	var label: RichTextLabel = card.get_node("KeyRow/Action")
	label.text += " ✓"
	label.add_theme_color_override("default_color", tried_color)
	label.add_theme_color_override("font_outline_color", Color.WHITE)
	label.add_theme_constant_override("outline_size", tried_outline)
	GlobalAudio.playSound(GlobalAudio.CORRECT_BEAT)
