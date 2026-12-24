extends Node

# The small bounces of a round. When the player lands a gesture together with everyone, the table and the
# characters bounce. Each of the Leader's moves thumps the table a little. On "3, 2, 1" you squash down,
# more with each count, and spring up on "go" (everyone does once the group is free; before that they stay stiff).
# "Less flashing" in Settings turns all of it off.

@export_range(0.0, 0.2, 0.005) var table_bounce: float = 0.025
@export_range(0.0, 0.3, 0.005) var character_bounce: float = 0.07
# A Good hit bounces this much of a Perfect one.
@export_range(0.0, 1.0, 0.05) var good_share: float = 0.5
@export_range(0.05, 1.0, 0.01) var bounce_time: float = 0.22
@export_group("The Leader's moves")
# How much the table is pressed down by each of his moves.
@export_range(0.0, 0.1, 0.005) var leader_thump: float = 0.02
@export_range(0.05, 1.0, 0.01) var leader_thump_time: float = 0.25
@export_group("3, 2, 1")
# How much shorter you get with each count, and how tall you spring up on "go".
@export_range(0.0, 0.2, 0.005) var squash_per_count: float = 0.05
@export_range(0.0, 0.5, 0.01) var spring_height: float = 0.16
@export_range(0.0, 0.1, 0.005) var table_squash_per_count: float = 0.008
@export_group("")

@onready var controller: Node = get_parent()

# Everyone's own size, noted when the player's turn starts.
var _scales: Dictionary = {}
var _tween: Tween
var _table_size: Vector2 = Vector2.ONE
var _table_tween: Tween


func _ready() -> void:
	var rhythm: Node = $"../Rhythm"
	rhythm.response_started.connect(_note_sizes)
	rhythm.response_started.connect(_spring_up)
	rhythm.hit.connect(_bounce)
	rhythm.leader_moved.connect(_thump)
	rhythm.counted_in.connect(_squash)
	rhythm.round_finished.connect(func(_failed: bool) -> void: _stop())
	_table_size = $"../../Control/RoundTable".scale


func _note_sizes() -> void:
	_stop()
	_scales.clear()
	for character in controller.votes.seats:
		_scales[character] = character.scale


func _bounce(perfect: bool) -> void:
	_stop()
	if GlobalAudio.reduce_motion or _scales.is_empty():
		return
	var share := 1.0 if perfect else good_share
	_move_table(Vector2.ONE * (1.0 + table_bounce * share), bounce_time, Tween.TRANS_BACK)
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for character in _scales:
		character.scale = _scales[character] * (1.0 + character_bounce * share)
		_tween.tween_property(character, "scale", _scales[character], bounce_time)


func _stop() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	for character in _scales:
		character.scale = _scales[character]


# The table jumps to this share of its size and goes back to normal.
func _move_table(from: Vector2, seconds: float, trans: Tween.TransitionType) -> void:
	var table: Control = controller.table
	table.pivot_offset = table.size * 0.5
	if _table_tween != null and _table_tween.is_valid():
		_table_tween.kill()
	table.scale = _table_size * from
	_table_tween = create_tween().set_trans(trans).set_ease(Tween.EASE_OUT)
	_table_tween.tween_property(table, "scale", _table_size, seconds)


func _thump() -> void:
	if not GlobalAudio.reduce_motion and leader_thump > 0.0:
		_move_table(Vector2.ONE * (1.0 - leader_thump), leader_thump_time, Tween.TRANS_BACK)


# Who squashes and springs: only you, or everyone at the table once the group is free.
func _loose_ones() -> Array:
	if controller.votes.singled_out:
		return []
	if not controller.group_free:
		return [controller.player]
	return controller.votes.seats.keys().filter(func(character: Node2D) -> bool:
		return character.visible and character not in controller.votes.excluded)


func _squash(count: int) -> void:
	if GlobalAudio.reduce_motion:
		return
	for character in _loose_ones():
		character.get_node("FaceSprites").squash_to(Vector2(1.0 + squash_per_count * 0.8 * count, 1.0 - squash_per_count * count), 0.12)
	_move_table(Vector2(1.0 + table_squash_per_count * count, 1.0 - table_squash_per_count * 1.5 * count), 0.3, Tween.TRANS_SINE)


func _spring_up() -> void:
	for character in _loose_ones():
		character.get_node("FaceSprites").spring(Vector2(1.0 - spring_height * 0.7, 1.0 + spring_height))
	if not GlobalAudio.reduce_motion:
		_move_table(Vector2(1.0 - table_squash_per_count * 2.0, 1.0 + table_squash_per_count * 3.0), 0.4, Tween.TRANS_ELASTIC)
