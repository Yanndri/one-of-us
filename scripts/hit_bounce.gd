extends Node

# When the player lands a gesture together with everyone, the table and the characters give a small bounce.

@export_range(0.0, 0.2, 0.005) var table_bounce: float = 0.025
@export_range(0.0, 0.3, 0.005) var character_bounce: float = 0.07
# A Good hit bounces this much of a Perfect one.
@export_range(0.0, 1.0, 0.05) var good_share: float = 0.5
@export_range(0.05, 1.0, 0.01) var bounce_time: float = 0.22

@onready var controller: Node = get_parent()

# Everyone's own size, noted when the player's turn starts.
var _scales: Dictionary = {}
var _tween: Tween


func _ready() -> void:
	var rhythm: Node = $"../Rhythm"
	rhythm.response_started.connect(_note_sizes)
	rhythm.hit.connect(_bounce)
	rhythm.round_finished.connect(func(_failed: bool) -> void: _stop())


func _note_sizes() -> void:
	_stop()
	_scales.clear()
	controller.table.pivot_offset = controller.table.size * 0.5
	_scales[controller.table] = controller.table.scale
	for character in controller.votes.seats:
		_scales[character] = character.scale


func _bounce(perfect: bool) -> void:
	_stop()
	if GlobalAudio.reduce_motion or _scales.is_empty():
		return
	var share := 1.0 if perfect else good_share
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for thing in _scales:
		var amount := (table_bounce if thing == controller.table else character_bounce) * share
		thing.scale = _scales[thing] * (1.0 + amount)
		_tween.tween_property(thing, "scale", _scales[thing], bounce_time)


func _stop() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	for thing in _scales:
		thing.scale = _scales[thing]
