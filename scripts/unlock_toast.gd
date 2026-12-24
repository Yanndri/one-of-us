extends PanelContainer

# "New to wear": slides in from the left with a chime and the picture of what you unlocked, then slides out again.
# The rank at the end of a chapter comes in the same way, with its stamp.
# More than one at the same time wait for each other.

@export var words: String = "New to wear: %s"
@export var rank_words: String = "Chapter %d"
@export var stamp_sound: AudioStream = preload("res://assets/sounds/game/thud.wav")
@export_range(-40.0, 6.0, 0.5) var stamp_volume_db: float = -6.0
@export var chime: AudioStream = preload("res://assets/sounds/game/chime.wav")
@export_range(-40.0, 6.0, 0.5) var chime_volume_db: float = -8.0
@export_range(0.1, 2.0, 0.05) var slide_time: float = 0.45
@export_range(0.5, 10.0, 0.1) var show_time: float = 2.6
# How far to the left of its place it starts, in pixels.
@export var slide_from: float = 320.0

@onready var picture: TextureRect = %ToastPicture
@onready var label: RichTextLabel = %ToastText
@onready var badge: Control = %ToastRank
@onready var _home: float = position.x

# What still has to be shown, each one a Callable that fills in the panel.
var _waiting: Array[Callable] = []
var _busy: bool = false


func _ready() -> void:
	hide()


func announce(accessory: StringName) -> void:
	_add(_fill_in_accessory.bind(accessory))


func announce_rank(chapter: int, rank: String) -> void:
	_add(_fill_in_rank.bind(chapter, rank))


func _add(fill_in: Callable) -> void:
	_waiting.append(fill_in)
	if _busy:
		return
	_busy = true
	while not _waiting.is_empty():
		await _show_one(_waiting.pop_front())
	_busy = false


func _fill_in_accessory(accessory: StringName) -> void:
	picture.texture = load(Accessory.FOLDER + String(accessory) + ".png")
	picture.show()
	badge.show_rank("")
	label.text = words % Accessory.title(accessory)


func _fill_in_rank(chapter: int, rank: String) -> void:
	picture.hide()
	badge.show_rank(rank)
	# It stays see-through until it is stamped on.
	badge.modulate.a = 0.0
	label.text = rank_words % chapter


func _show_one(fill_in: Callable) -> void:
	fill_in.call()
	reset_size()
	position.x = _home - slide_from
	modulate.a = 1.0
	show()
	GlobalAudio.playSound(chime, false, chime_volume_db)
	picture.pivot_offset = picture.size * 0.5
	var tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "position:x", _home, slide_time)
	if not GlobalAudio.reduce_motion:
		picture.scale = Vector2.ONE * 0.4
		tween.parallel().tween_property(picture, "scale", Vector2.ONE, slide_time * 1.6).set_trans(Tween.TRANS_ELASTIC)
	if badge.visible:
		tween.tween_callback(_stamp)
	tween.tween_interval(show_time)
	tween.tween_property(self, "position:x", _home - slide_from, slide_time).set_ease(Tween.EASE_IN)
	await tween.finished
	hide()


func _stamp() -> void:
	badge.modulate.a = 1.0
	badge.stamp()
	GlobalAudio.playSound(stamp_sound, false, stamp_volume_db)
