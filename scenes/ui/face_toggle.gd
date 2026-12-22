extends Button

# An on/off switch with a little character on it.
# Off: the character is grey and sighing, on the left. On: it slides right in the player's colour and looks starstruck.
# Use it like a CheckButton: button_pressed is on or off, and the toggled signal fires when it changes.

@export var off_face: Texture2D = preload("res://assets/faces/face_sighing.png")
@export var on_face: Texture2D = preload("res://assets/faces/face_starstruck.png")
@export var on_track_color: Color = Color("ffb43a")
@export var off_track_color: Color = Color("5f4428")
# How grey the character is when off (0 = full colour, 1 = fully grey).
@export_range(0.0, 1.0, 0.05) var off_grey: float = 0.8
@export_range(0.0, 1.0, 0.01) var slide_time: float = 0.18

const SHAPES_FOLDER := "res://assets/Kenney_Shapes/PNG/Default/"

@onready var track: Panel = $Track
@onready var knob: Control = $Knob
@onready var body: TextureRect = $Knob/Body
@onready var face: TextureRect = $Knob/Face

var _tween: Tween
var _colour: Color = Color(0.451, 0.561, 0.914)


func _ready() -> void:
	add_to_group(&"FaceToggle")
	toggle_mode = true
	toggled.connect(func(_on: bool) -> void: _show_state(true))
	resized.connect(func() -> void: _show_state(false))
	set_look(Color.from_hsv(GlobalAudio.player_hue, 0.51, 0.91), GlobalAudio.player_shape)
	_show_state(false)


# The knob wears the player's colour and shape (called by the menu when the look changes).
func set_look(colour: Color, shape: StringName) -> void:
	_colour = colour
	var path := SHAPES_FOLDER + "blue_body_%s.png" % shape
	if ResourceLoader.exists(path):
		body.texture = load(path)
	var material := body.material as ShaderMaterial
	if material != null:
		material.set_shader_parameter("target_color", colour)
	_show_state(false)


# Sets the switch without firing toggled (for loading saved settings).
func set_on(on: bool) -> void:
	set_pressed_no_signal(on)
	_show_state(false)


func _show_state(animate: bool) -> void:
	if not is_node_ready():
		return
	var on := button_pressed
	var style := track.get_theme_stylebox(&"panel").duplicate() as StyleBoxFlat
	style.bg_color = on_track_color if on else off_track_color
	track.add_theme_stylebox_override(&"panel", style)
	face.texture = on_face if on else off_face
	var grey := Color(1, 1, 1).lerp(Color(0.55, 0.55, 0.6), off_grey)
	var target_modulate := Color.WHITE if on else grey
	var target_x := size.x - knob.size.x if on else 0.0
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if not animate:
		knob.position.x = target_x
		knob.modulate = target_modulate
		return
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(knob, "position:x", target_x, slide_time)
	_tween.tween_property(knob, "modulate", target_modulate, slide_time)
	# A small hop as it switches.
	knob.pivot_offset = knob.size * 0.5
	knob.scale = Vector2.ONE * 1.15
	_tween.tween_property(knob, "scale", Vector2.ONE, slide_time * 1.5)
