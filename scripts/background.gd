extends ColorRect

# The coloured pattern behind everything (you pick it on the YOU page). Each chapter has its own colour, the dots are your shape, the
# colour gets greyer when things go badly for you, and relief spreads
# out from you as a circle of the next, brighter colour. That colour is what the background stays.

# The first is the start menu and Chapter 1, then Chapters 2, 3 and 4.
@export var chapter_colors: Array[Color] = [
	Color("3f9fa8"),
	Color("a85f92"),
	Color("5b79c9"),
	Color("bf5f5a"),
]
@export_range(0.0, 5.0, 0.1) var fade_duration: float = 1.0
# The patterns of drifting_dots.gdshader, in its order, by the names on the YOU page.
@export var patterns: Array[String] = ["Dots", "Stripes", "Checks", "Confetti", "Plain"]
@export_group("Mood")
# How grey and how dark it gets when it can't get any worse.
@export_range(0.0, 1.0, 0.05) var worst_grey: float = 0.65
@export_range(0.0, 1.0, 0.05) var worst_dark: float = 0.22
@export_range(0.05, 5.0, 0.05) var mood_speed: float = 0.6
@export_group("Relief")
@export_range(0.2, 5.0, 0.1) var relief_time: float = 1.5
# Used instead of the circle when "Less flashing" is on in Settings.
@export_range(0.2, 5.0, 0.1) var calm_relief_time: float = 2.5
# Relief always makes your mood at least this much better, so the circle can be seen.
@export_range(0.0, 1.0, 0.05) var relief_step: float = 0.25
@export_group("")

const SHAPES_FOLDER := "res://assets/Kenney_Shapes/PNG/Default/"

# 1 is a good mood, 0 is the worst. StageEffects sets it.
var mood_goal: float = 1.0
var _mood: float = 1.0
var _relief_tween: Tween
# The mood inside the circle. The whole background has it once the circle is done.
var _relief_mood: float = 1.0
var _relief_radius: float = 0.0
# Relief keeps your mood at least this good, until something bad happens again.
var _lifted: float = 0.0
var _best_goal: float = 0.0

@onready var _look: ShaderMaterial = material


func _ready() -> void:
	add_to_group(&"wears_your_shape")
	_look.set_shader_parameter("worst_grey", worst_grey)
	_look.set_shader_parameter("worst_dark", worst_dark)
	_look.set_shader_parameter("relief_radius", 0.0)
	if not chapter_colors.is_empty():
		_look.set_shader_parameter("base_color", chapter_colors[0])
	set_your_shape(GlobalAudio.player_shape)
	show_pattern(GlobalAudio.background_pattern)


func _process(delta: float) -> void:
	if mood_goal < _best_goal - 0.001:
		_lifted = 0.0
	_best_goal = mood_goal if _lifted == 0.0 else maxf(_best_goal, mood_goal)
	var goal := maxf(mood_goal, _lifted)
	if _is_spreading():
		# What is still outside the circle keeps the old mood.
		_relief_mood = goal if _relief_radius < 0.1 else move_toward(_relief_mood, goal, delta * mood_speed)
		_look.set_shader_parameter("relief_mood", _relief_mood)
		return
	var slowly := GlobalAudio.reduce_motion and goal > _mood
	_show_mood(move_toward(_mood, goal, delta / calm_relief_time if slowly else delta * mood_speed))


func _is_spreading() -> bool:
	return _relief_tween != null and _relief_tween.is_valid()


func _show_mood(value: float) -> void:
	_mood = value
	_look.set_shader_parameter("mood", value)


func set_chapter(chapter: int) -> void:
	if chapter_colors.is_empty():
		return
	var from: Color = _look.get_shader_parameter("base_color")
	var to := chapter_colors[clampi(chapter - 1, 0, chapter_colors.size() - 1)]
	create_tween().tween_method(func(share: float) -> void: _look.set_shader_parameter("base_color", from.lerp(to, share)), 0.0, 1.0, fade_duration)


# The next, brighter colour spreads from this spot on the screen (0 to 1 across and down) until it covers everything.
func relief(from: Vector2) -> void:
	_lifted = minf(maxf(_lifted, _mood + relief_step), 1.0)
	_best_goal = mood_goal
	# With "Less flashing" on it is a slow fade, and a circle already on its way carries on.
	if GlobalAudio.reduce_motion or _is_spreading():
		return
	_relief_mood = _lifted
	_look.set_shader_parameter("relief_center", from)
	_relief_tween = create_tween()
	_relief_tween.tween_method(_show_circle, 0.0, 2.4, relief_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_relief_tween.tween_callback(_end_relief)


func _show_circle(radius: float) -> void:
	_relief_radius = radius
	_look.set_shader_parameter("relief_radius", radius)


# The circle covers everything now, so its colour becomes the background.
func _end_relief() -> void:
	_show_mood(_relief_mood)
	_show_circle(0.0)


# A name that is not in the list shows the first pattern.
func show_pattern(pattern: String) -> void:
	_look.set_shader_parameter("pattern", maxi(patterns.find(pattern), 0))


func set_your_shape(shape: StringName) -> void:
	var path := SHAPES_FOLDER + "blue_body_%s.png" % shape
	if not ResourceLoader.exists(path):
		return
	# Shrunk once, nicely, so the small dots have smooth edges.
	var image: Image = (load(path) as Texture2D).get_image()
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	image.resize(48, 48, Image.INTERPOLATE_LANCZOS)
	image.generate_mipmaps()
	_look.set_shader_parameter("dot_shape", ImageTexture.create_from_image(image))
