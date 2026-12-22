extends Control

# The start menu on the table. The player does a pose once each time a button is hovered.
# RoundController waits for start_pressed, then hides the menu and starts the game.

signal start_pressed
# The YOU panel changed the player's colour or shape (the shape is a name like "circle").
signal look_changed(colour: Color, shape: StringName)

# What the YOU panel offers. The colour slider runs through the rainbow but skips purple
# (the group's colour) and yellow (Friend's), and the rhombus is the Leader's shape, so those
# are left out on purpose.
# Hue ranges the slider skips (0 to 1 around the colour wheel). x is where a range starts, y where it ends.
@export var blocked_hues: Array[Vector2] = [Vector2(0.07, 0.2), Vector2(0.66, 0.85)]
# How strong and how bright every slider colour is. 0.51 and 0.91 match the original blue art.
@export_range(0.0, 1.0, 0.01) var body_saturation: float = 0.51
@export_range(0.0, 1.0, 0.01) var body_brightness: float = 0.91
# How strong the rainbow bar's colours are. Stronger than the body on purpose, so the bar looks bright.
@export_range(0.0, 1.0, 0.01) var rainbow_saturation: float = 0.85
# The groove look, so the rainbow seems set into the frame instead of sitting on top.
# The shadow along its top edge: how far down it fades, in pixels, and how dark it starts.
@export_range(0.0, 12.0, 0.5) var groove_shadow_size: float = 5.0
@export_range(0.0, 1.0, 0.05) var groove_shadow_strength: float = 0.45
# The thin darker rim around the inside, and its width in pixels.
@export var groove_rim_colour: Color = Color(0.72, 0.38, 0.0)
@export_range(0.0, 4.0, 0.5) var groove_rim_width: float = 1.5
# How many pixels the jumps at the skipped colours are blended over (0 keeps them sharp).
@export_range(0.0, 40.0, 1.0) var rainbow_blend: float = 14.0
# How tall the rainbow inside the orange slider frame is, in pixels.
@export_range(4, 24, 1) var rainbow_height: int = 16
# Light colours get this outline instead of white on the YOU button, so it stays readable.
@export var dark_outline: Color = Color("2f3a5a")
@export var shapes: Array[StringName] = [&"circle", &"square", &"squircle", &"hexagon", &"heart", &"egg", &"star", &"triangle"]

@export_group("Hover poses")
# The pose the player does when each button is hovered. Any pose name from the body's AnimationPlayer works.
@export var start_hover_pose: StringName = &"wave"
@export var you_hover_pose: StringName = &"peace"
@export var settings_hover_pose: StringName = &"thumbs_up"
@export var credits_hover_pose: StringName = &"heart_hands"
@export var back_hover_pose: StringName = &"wave"
@export var arrow_hover_pose: StringName = &"ok"
@export var easy_hover_pose: StringName = &"shaka"
@export_group("")

# The character who does the hover poses (the player, alone at the table on the menu).
@export var waver_animation_path: NodePath = ^"../../../Player/AnimationPlayer"
# The character the YOU panel restyles.
@export var player_path: NodePath = ^"../../../Player"

@onready var main_menu: Control = $MainMenu
@onready var settings_panel: Control = $SettingsPanel
@onready var start_button: Button = $MainMenu/START
@onready var settings_button: Button = $MainMenu/SETTINGS
@onready var settings_back_button: Button = $SettingsPanel/BACK
@onready var credits_panel: Control = $CreditsPanel
@onready var credits_button: Button = $MainMenu/CREDITS
@onready var credits_back_button: Button = $CreditsPanel/BACK
@onready var you_panel: Control = $YouPanel
@onready var you_button: Button = $MainMenu/YOU
@onready var you_back_button: Button = $YouPanel/BACK
@onready var waver_animation: AnimationPlayer = get_node_or_null(waver_animation_path)

# Which button the current hover pose is for, so staying on it doesn't repeat the pose.
var _posing_for: Control = null
# Goes up with every new hover pose, so an older one that finishes doesn't reset the newer one.
var _pose_count: int = 0
var shape_index: int = 0


func _ready() -> void:
	# Always open on the main buttons, whichever panel was left visible in the editor.
	main_menu.show()
	settings_panel.hide()
	credits_panel.hide()
	you_panel.hide()
	for pair in [[start_button, start_hover_pose], [you_button, you_hover_pose],
			[settings_button, settings_hover_pose], [credits_button, credits_hover_pose],
			[settings_back_button, back_hover_pose], [credits_back_button, back_hover_pose],
			[you_back_button, back_hover_pose], [%ShapePrev, arrow_hover_pose],
			[%ShapeNext, arrow_hover_pose], [%EasyToggle, easy_hover_pose]]:
		var button: Control = pair[0]
		var pose: StringName = pair[1]
		button.mouse_entered.connect(_pose_once.bind(button, pose))
		button.focus_entered.connect(_pose_once.bind(button, pose))
		button.mouse_exited.connect(_end_hover.bind(button))
	start_button.pressed.connect(func() -> void:
		hide()
		start_pressed.emit()
	)
	settings_button.pressed.connect(_open_settings)
	settings_back_button.pressed.connect(_close_settings)
	credits_button.pressed.connect(_open_credits)
	credits_back_button.pressed.connect(_close_credits)
	you_button.pressed.connect(_open_you)
	you_back_button.pressed.connect(_close_you)
	%ShapePrev.pressed.connect(_step_look.bind(-1))
	%ShapeNext.pressed.connect(_step_look.bind(1))
	_paint_colour_slider()
	# Start with the look saved last time. A shape not in the list falls back to the first one.
	%ColourSlider.value = _slider_from_hue(GlobalAudio.player_hue)
	shape_index = maxi(shapes.find(GlobalAudio.player_shape), 0)
	_show_look()
	_apply_look()
	%ColourSlider.value_changed.connect(func(_value: float) -> void: _look_edited())
	# Each slider controls one audio bus, from 0 (muted) to 1 (full).
	for pair in [[%MasterSlider, &"Master"], [%MusicSlider, &"Music"], [%SFXSlider, &"SFX"]]:
		var slider: HSlider = pair[0]
		var bus: StringName = pair[1]
		slider.value = GlobalAudio.getBusVolume(bus)
		slider.value_changed.connect(func(value: float) -> void: GlobalAudio.setBusVolume(bus, value))
	# Easy mode is saved with the volumes when the settings close.
	%EasyToggle.button_pressed = GlobalAudio.easy_mode
	%EasyToggle.toggled.connect(func(on: bool) -> void: GlobalAudio.easy_mode = on)


func _open_settings() -> void:
	main_menu.hide()
	settings_panel.show()
	settings_back_button.unlock()
	%MasterSlider.grab_focus()


func _close_settings() -> void:
	GlobalAudio.saveVolumes()
	settings_panel.hide()
	main_menu.show()
	settings_button.unlock()
	settings_button.grab_focus()


func _open_credits() -> void:
	main_menu.hide()
	credits_panel.show()
	credits_back_button.unlock()
	credits_back_button.grab_focus()


func _close_credits() -> void:
	credits_panel.hide()
	main_menu.show()
	credits_button.unlock()
	credits_button.grab_focus()


func _open_you() -> void:
	main_menu.hide()
	you_panel.show()
	you_back_button.unlock()
	%ColourSlider.grab_focus()


func _close_you() -> void:
	GlobalAudio.player_hue = _hue_from_slider(%ColourSlider.value)
	GlobalAudio.player_shape = shapes[shape_index]
	GlobalAudio.saveVolumes()
	you_panel.hide()
	main_menu.show()
	you_button.unlock()
	you_button.grab_focus()


func _step_look(shape_step: int) -> void:
	# The arrows wrap around: after the last shape comes the first again.
	shape_index = posmod(shape_index + shape_step, shapes.size())
	_look_edited()


func _look_edited() -> void:
	_show_look()
	_apply_look()
	look_changed.emit(chosen_colour(), shapes[shape_index])


# The colour the slider is on right now.
func chosen_colour() -> Color:
	return Color.from_hsv(_hue_from_slider(%ColourSlider.value), body_saturation, body_brightness)


func _apply_look() -> void:
	var player := get_node_or_null(player_path)
	if player != null:
		player.get_node("FaceSprites").set_look(chosen_colour(), shapes[shape_index])


func _show_look() -> void:
	# The YOU button on the main menu is written in your chosen colour.
	var colour := chosen_colour()
	you_button.label.add_theme_color_override(&"default_color", colour)
	you_button.label.add_theme_color_override(&"font_outline_color", dark_outline if colour.get_luminance() > 0.7 else Color.WHITE)
	%ShapeName.text = String(shapes[shape_index]).capitalize()


# The slider goes from 0 to 1 over only the allowed hues, so the blocked ones are jumped over.
func _allowed_hue_ranges() -> Array[Vector2]:
	var ranges: Array[Vector2] = []
	var start := 0.0
	var blocked := blocked_hues.duplicate()
	blocked.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	for hues in blocked:
		if hues.x > start:
			ranges.append(Vector2(start, hues.x))
		start = maxf(start, hues.y)
	if start < 1.0:
		ranges.append(Vector2(start, 1.0))
	return ranges


func _allowed_length() -> float:
	var total := 0.0
	for hues in _allowed_hue_ranges():
		total += hues.y - hues.x
	return total


func _hue_from_slider(value: float) -> float:
	var left := clampf(value, 0.0, 1.0) * _allowed_length()
	var ranges := _allowed_hue_ranges()
	for hues in ranges:
		if left <= hues.y - hues.x:
			return hues.x + left
		left -= hues.y - hues.x
	return ranges[-1].y if not ranges.is_empty() else 0.0


func _slider_from_hue(hue: float) -> float:
	var before := 0.0
	for hues in _allowed_hue_ranges():
		if hue <= hues.y:
			return clampf((before + maxf(hue - hues.x, 0.0)) / maxf(_allowed_length(), 0.001), 0.0, 1.0)
		before += hues.y - hues.x
	return 1.0


func _paint_colour_slider() -> void:
	# The slider's track is a rounded rainbow of the colours it can pick, from left to right.
	# The orange frame around it is the ColourFrame panel's style, and the knob is set in the Inspector.
	var width := 256
	var height := rainbow_height
	var radius := height / 2.0
	var image := Image.create_empty(width, height, false, Image.FORMAT_RGBA8)
	# The skipped yellow and purple leave sudden jumps in the rainbow, so the bar's colours are
	# softly blended across a few pixels. The character still jumps straight over the skipped colours.
	var row: Array[Color] = []
	for x in width:
		row.append(Color.from_hsv(_hue_from_slider(float(x) / (width - 1)), rainbow_saturation, body_brightness))
	var blend := int(rainbow_blend)
	for x in width:
		var colour := Color(0, 0, 0)
		var count := 0
		for i in range(x - blend, x + blend + 1):
			colour += row[clampi(i, 0, width - 1)]
			count += 1
		colour /= count
		colour.a = 1.0
		for y in height:
			# Round off both ends of the bar (soft edges, so it looks smooth when scaled).
			var cx := clampf(x + 0.5, radius, width - radius)
			var centre := Vector2(cx, radius)
			var point := Vector2(x + 0.5, y + 0.5)
			var distance := point.distance_to(centre)
			var pixel := colour
			# Shade the top edge, as if the frame casts a shadow into a groove.
			var depth := clampf((point.y - (centre.y - sqrt(maxf(radius * radius - (point.x - cx) * (point.x - cx), 0.0)))) / groove_shadow_size, 0.0, 1.0)
			pixel = pixel.darkened((1.0 - depth) * groove_shadow_strength)
			# A thin darker orange rim around the inside, so the rainbow sits below the frame.
			var rim := clampf(distance - (radius - groove_rim_width), 0.0, 1.0)
			pixel = pixel.lerp(groove_rim_colour, rim)
			pixel.a = clampf(radius - distance + 0.5, 0.0, 1.0)
			image.set_pixel(x, y, pixel)
	var track := StyleBoxTexture.new()
	track.texture = ImageTexture.create_from_image(image)
	# The rounded ends keep their shape however long the slider is.
	track.texture_margin_left = radius
	track.texture_margin_right = radius
	track.content_margin_top = radius
	track.content_margin_bottom = radius
	var slider: HSlider = %ColourSlider
	slider.add_theme_stylebox_override(&"slider", track)
	# No fill on the left of the handle, so the whole rainbow stays visible.
	slider.add_theme_stylebox_override(&"grabber_area", StyleBoxEmpty.new())
	slider.add_theme_stylebox_override(&"grabber_area_highlight", StyleBoxEmpty.new())


func _pose_once(button: Control, pose: StringName) -> void:
	# Staying on the same button doesn't repeat its pose. Moving to another button switches straight to its pose.
	if waver_animation == null or not visible or button == _posing_for:
		return
	if not waver_animation.has_animation(pose):
		push_warning("Main menu: no pose called '%s' for %s." % [pose, button.name])
		return
	_posing_for = button
	_pose_count += 1
	var this_pose := _pose_count
	Poses.play(waver_animation, pose)
	await waver_animation.animation_finished
	if this_pose == _pose_count:
		Poses.play(waver_animation, &"default")


func _end_hover(button: Control) -> void:
	# Leaving the button lets it pose again next time it is hovered.
	if _posing_for == button:
		_posing_for = null
