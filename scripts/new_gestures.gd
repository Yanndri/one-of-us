extends Control

# The "New move!" card on the table. It shows each new gesture with its key, the Leader does it,
# and the round starts once the player has tried them all.

# Starts anyway after this many seconds.
@export_range(1.0, 60.0, 0.5) var longest_wait: float = 12.0
# How long the card stays after the last gesture was tried.
@export_range(0.0, 3.0, 0.1) var wait_after_trying: float = 0.7
# The Leader shows a gesture this often, in seconds.
@export_range(0.5, 5.0, 0.1) var leader_shows_every: float = 1.4
@export var one_title: String = "New move! Try it:"
@export var many_title: String = "New moves! Try them:"
@export var tried_color: Color = Color("7dea9b")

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
	for action in actions:
		var info := GestureList.get_list().find(action)
		var card := template.duplicate() as Control
		card.get_node("Picture").texture = pictures.get(action)
		# The card always shows the key, even when key letters are hidden on the bar.
		card.get_node("KeyRow/Key").texture = info.key_icon
		card.get_node("KeyRow/Key").visible = not GlobalAudio.has_custom_key(info.action)
		card.get_node("KeyRow/Action").text = info.label if not GlobalAudio.has_custom_key(info.action) else "%s  %s" % [GlobalAudio.key_name(info.action), info.label]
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
			controller.play_pose(actions[shown % actions.size()])
			shown += 1
		await get_tree().process_frame
		var delta := get_process_delta_time()
		waited += delta
		until_shown -= delta
	if _to_try.is_empty():
		await get_tree().create_timer(wait_after_trying).timeout
	hide()


func _on_gestured(action: StringName) -> void:
	if not visible or not _to_try.has(action):
		return
	var label: RichTextLabel = _to_try[action].get_node("KeyRow/Action")
	label.text += " ✓"
	label.add_theme_color_override("default_color", tried_color)
	_to_try.erase(action)
	GlobalAudio.playSound(GlobalAudio.CORRECT_BEAT)
