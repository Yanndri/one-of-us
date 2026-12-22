extends ColorRect

# The coloured dots behind everything. Each chapter has its own colour, the dots are your shape, the
# colour gets greyer when things go badly for you, and relief spreads out from you as a bright circle.

# The first is the start menu and Chapter 1, then Chapters 2, 3 and 4.
@export var chapter_colors: Array[Color] = [
	Color("3f9fa8"),
	Color("a85f92"),
	Color("5b79c9"),
	Color("bf5f5a"),
]
@export_range(0.0, 5.0, 0.1) var fade_duration: float = 1.0
@export_group("Mood")
# How grey and how dark it gets when it can't get any worse.
@export_range(0.0, 1.0, 0.05) var worst_grey: float = 0.65
@export_range(0.0, 1.0, 0.05) var worst_dark: float = 0.22
@export_range(0.05, 5.0, 0.05) var mood_speed: float = 0.6
@export_group("Relief")
@export_range(0.2, 5.0, 0.1) var relief_time: float = 1.5
# Used instead of the circle when "Less flashing" is on in Settings.
@export_range(0.2, 5.0, 0.1) var calm_relief_time: float = 2.5
# How much brighter than normal the relief is before it settles.
@export_range(0.0, 1.0, 0.05) var relief_glow: float = 0.22
@export_group("")

const SHAPES_FOLDER := "res://assets/Kenney_Shapes/PNG/Default/"

# 1 is a good mood, 0 is the worst. StageEffects sets it.
var mood_goal: float = 1.0
var _mood: float = 1.0
var _relief_tween: Tween

@onready var _look: ShaderMaterial = material


func _ready() -> void:
	add_to_group(&"wears_your_shape")
	_look.set_shader_parameter("worst_grey", worst_grey)
	_look.set_shader_parameter("worst_dark", worst_dark)
	_look.set_shader_parameter("relief_radius", 0.0)
	if not chapter_colors.is_empty():
		_look.set_shader_parameter("base_color", chapter_colors[0])
	set_your_shape(GlobalAudio.player_shape)


func _process(delta: float) -> void:
	# While relief spreads, what is still outside the circle keeps the old mood.
	if _relief_tween == null or not _relief_tween.is_valid():
		_show_mood(move_toward(_mood, mood_goal, delta * mood_speed))


func _show_mood(value: float) -> void:
	_mood = value
	_look.set_shader_parameter("mood", value)


func set_chapter(chapter: int) -> void:
	if chapter_colors.is_empty():
		return
	var from: Color = _look.get_shader_parameter("base_color")
	var to := chapter_colors[clampi(chapter - 1, 0, chapter_colors.size() - 1)]
	create_tween().tween_method(func(share: float) -> void: _look.set_shader_parameter("base_color", from.lerp(to, share)), 0.0, 1.0, fade_duration)


# Brightness spreads from this spot on the screen (0 to 1 across and down) until it covers everything.
func relief(from: Vector2) -> void:
	if _relief_tween != null and _relief_tween.is_valid():
		_relief_tween.kill()
	_look.set_shader_parameter("relief_center", from)
	_relief_tween = create_tween()
	if GlobalAudio.reduce_motion:
		_look.set_shader_parameter("relief_radius", 0.0)
		_relief_tween.tween_method(_show_mood, _mood, 1.0, calm_relief_time).set_trans(Tween.TRANS_SINE)
		return
	_look.set_shader_parameter("relief_glow", relief_glow)
	_relief_tween.tween_method(func(radius: float) -> void: _look.set_shader_parameter("relief_radius", radius), 0.0, 2.4, relief_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# Everything is bright now: let the extra glow settle, and carry on from a good mood.
	_relief_tween.tween_callback(_show_mood.bind(1.0))
	_relief_tween.tween_method(func(glow: float) -> void: _look.set_shader_parameter("relief_glow", glow), relief_glow, 0.0, relief_time * 0.6)
	_relief_tween.tween_callback(func() -> void: _look.set_shader_parameter("relief_radius", 0.0))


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
