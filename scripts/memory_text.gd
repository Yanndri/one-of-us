extends RichTextLabel

# "They won't forget this.", next to the person your choice was about.
# The words are always the same. Only the colour changes with what you did.

@export var choice_colors: Dictionary[StringName, Color] = {
	&"point": Color("d92c3a"),
	&"friend": Color("d92c3a"),
	&"leader": Color("f08a00"),
	&"self": Color("f08a00"),
	&"stand": Color("f08a00"),
	&"quiet": Color("5a5f80"),
}
@export_range(0.0, 2.0, 0.05) var fade_time: float = 0.4
# The words land one at a time, this many seconds apart, each with a low note (0.5 is half as high).
@export_range(0.05, 1.0, 0.01) var word_gap: float = 0.3
@export var word_note: AudioStream = preload("res://assets/sounds/game/low_note.wav")
@export_range(-40.0, 6.0, 0.5) var word_volume_db: float = -5.0
@export var word_pitches: Array[float] = [0.75, 0.67, 0.6, 0.5]
# How long it stays, and how far it floats up on the way.
@export_range(0.5, 8.0, 0.1) var show_time: float = 2.8
@export_range(0.0, 60.0, 1.0) var rise: float = 14.0
# Half the space a person takes up with their hands, so the text doesn't cover them.
@export var person_size: Vector2 = Vector2(92, 54)
@export var screen_margin: float = 8.0
# The text only leaves its usual place, under the person, when that covers this many square pixels less.
@export var worth_moving: float = 200.0
# It may also move this far to the left or right, and this far away from them, to stay off the others.
@export var side_step: float = 100.0
@export var away_step: float = 16.0

var _tween: Tween
# Who it is about, where it sits from them on the screen, and how far it still has to float up.
var _person: Node2D
var _from_person: Vector2
var _still_to_rise: float = 0.0


func _ready() -> void:
	hide()


# avoid: other things on screen the text should stay off, if it can.
func show_beside(person: Node2D, choice: StringName, avoid: Array[Rect2] = []) -> void:
	add_theme_color_override("default_color", choice_colors.get(choice, Color.WHITE))
	# As wide as the words, so they are never cut off at the edge of the screen.
	size.x = get_content_width() + 16.0
	var spot := _best_spot(person.get_global_transform_with_canvas().origin, avoid)
	_person = person
	_from_person = spot - person.get_global_transform_with_canvas().origin
	_still_to_rise = rise
	_follow()
	modulate.a = 1.0
	visible_characters = 0
	pivot_offset = size * 0.5
	show()
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_parallel()
	_tween.tween_property(self, "_still_to_rise", 0.0, show_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var words := get_parsed_text().split(" ")
	var letters := 0
	for index in words.size():
		letters += words[index].length() + 1
		_tween.tween_callback(_land_word.bind(index, letters)).set_delay(index * word_gap)
	_tween.chain().tween_property(self, "modulate:a", 0.0, fade_time)
	_tween.set_parallel(false)
	_tween.tween_callback(hide)


func _land_word(index: int, letters: int) -> void:
	visible_characters = letters
	if not word_pitches.is_empty():
		Juice.play(word_note, word_pitches[mini(index, word_pitches.size() - 1)], word_volume_db)
	if not GlobalAudio.reduce_motion:
		scale = Vector2.ONE * 1.12
		create_tween().tween_property(self, "scale", Vector2.ONE, word_gap * 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(_delta: float) -> void:
	if visible:
		_follow()


# The person or the camera may be moving, so the text goes along.
func _follow() -> void:
	if not is_instance_valid(_person):
		return
	var spot := _person.get_global_transform_with_canvas().origin + _from_person + Vector2(0, _still_to_rise)
	position = spot.clamp(Vector2.ONE * screen_margin, get_viewport_rect().size - size - Vector2.ONE * screen_margin)


# Under the person if there is room, otherwise over them or beside them: wherever it covers the least.
func _best_spot(middle: Vector2, avoid: Array[Rect2]) -> Vector2:
	var under := Vector2(middle.x - size.x * 0.5, middle.y + person_size.y)
	var over := Vector2(middle.x - size.x * 0.5, middle.y - person_size.y - size.y)
	var right := Vector2(middle.x + person_size.x, middle.y - size.y * 0.5)
	var left := Vector2(middle.x - person_size.x - size.x, middle.y - size.y * 0.5)
	var taken := avoid.duplicate()
	taken.append(Rect2(middle - person_size, person_size * 2.0))
	var last := get_viewport_rect().size - size - Vector2.ONE * screen_margin
	var best := under
	var least := INF
	var spots: Array[Vector2] = []
	for away: float in [0.0, away_step]:
		for aside: float in [0.0, -0.5, 0.5, -1.0, 1.0]:
			spots.append(under + Vector2(aside * side_step, away))
	for aside: float in [0.0, -0.5, 0.5, -1.0, 1.0]:
		spots.append(over + Vector2(aside * side_step, 0.0))
	for spot: Vector2 in spots + [right, left] as Array[Vector2]:
		var on_screen := spot.clamp(Vector2.ONE * screen_margin, last)
		var covered := 0.0
		for area in taken:
			covered += area.intersection(Rect2(on_screen, size)).get_area()
		# Never over the person it is about, if there is any other way.
		covered += taken[-1].intersection(Rect2(on_screen, size)).get_area() * 3.0
		if covered < least - worth_moving:
			least = covered
			best = on_screen
	return best
