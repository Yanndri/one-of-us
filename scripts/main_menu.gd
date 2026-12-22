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
@export var shapes: Array[StringName] = [&"circle", &"square", &"squircle", &"hexagon", &"heart", &"egg", &"star", &"triangle"]

@export_group("Settings")
# The words on the Text speed button, from slowest to instant.
@export var text_speed_names: Array[String] = ["SLOW", "NORMAL", "FAST", "INSTANT"]
# The tap test: how many ticks play, how fast, and how many first taps are ignored while the player finds the beat.
@export_range(4, 16, 1) var tap_test_ticks: int = 10
@export_range(60.0, 160.0, 1.0) var tap_test_bpm: float = 90.0
@export_range(0, 6, 1) var tap_test_warmup: int = 2

@export_group("Hover poses")
# The pose the player does when each button is hovered. Any pose name from the body's AnimationPlayer works.
@export var start_hover_pose: StringName = &"wave"
@export var you_hover_pose: StringName = &"peace"
@export var settings_hover_pose: StringName = &"thumbs_up"
@export var credits_hover_pose: StringName = &"heart_hands"
@export var back_hover_pose: StringName = &"wave"
@export var arrow_hover_pose: StringName = &"ok"
@export var easy_hover_pose: StringName = &"shaka"
@export var gallery_hover_pose: StringName = &"finger_heart"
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
@onready var keys_panel: Control = $KeysPanel
@onready var gallery_panel: Control = $GalleryPanel
@onready var gallery_button: Button = $MainMenu/GALLERY
@onready var offset_panel: Control = $OffsetPanel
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
	keys_panel.hide()
	offset_panel.hide()
	gallery_panel.hide()
	for pair in [[start_button, start_hover_pose], [you_button, you_hover_pose],
			[settings_button, settings_hover_pose], [credits_button, credits_hover_pose],
			[settings_back_button, back_hover_pose], [credits_back_button, back_hover_pose],
			[you_back_button, back_hover_pose], [%ShapePrev, arrow_hover_pose],
			[%ShapeNext, arrow_hover_pose], [%EasyToggle, easy_hover_pose],
			[gallery_button, gallery_hover_pose], [$GalleryPanel/BACK, back_hover_pose],
			[%WearPrev, arrow_hover_pose], [%WearNext, arrow_hover_pose]]:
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
	%WearPrev.pressed.connect(_step_accessory.bind(-1))
	%WearNext.pressed.connect(_step_accessory.bind(1))
	gallery_button.pressed.connect(_open_gallery)
	$GalleryPanel/BACK.pressed.connect(_close_gallery)
	_show_accessory()
	_paint_colour_slider()
	# Start with the look saved last time. A shape not in the list falls back to the first one.
	%ColourSlider.value = _slider_from_hue(GlobalAudio.player_hue)
	shape_index = maxi(shapes.find(GlobalAudio.player_shape), 0)
	_show_look()
	_apply_look()
	%ColourSlider.value_changed.connect(func(_value: float) -> void: _look_edited())
	_setup_settings()


func _setup_settings() -> void:
	# Sound tab: each slider controls one audio bus, from 0 (muted) to 1 (full).
	for pair in [[%MasterSlider, &"Master"], [%MusicSlider, &"Music"], [%SFXSlider, &"SFX"]]:
		var slider: HSlider = pair[0]
		var bus: StringName = pair[1]
		slider.value = GlobalAudio.getBusVolume(bus)
		slider.value_changed.connect(func(value: float) -> void: GlobalAudio.setBusVolume(bus, value))
	%OffsetSlider.value = GlobalAudio.audio_offset
	_show_offset()
	%OffsetSlider.value_changed.connect(func(value: float) -> void:
		GlobalAudio.audio_offset = value
		_show_offset()
	)
	%TapTest.pressed.connect(_start_tap_test)
	%OffsetBack.pressed.connect(_end_tap_test)
	# Play tab.
	%EasyToggle.set_on(GlobalAudio.easy_mode)
	%EasyToggle.toggled.connect(func(on: bool) -> void: GlobalAudio.easy_mode = on)
	_show_text_speed()
	%TextSpeedButton.pressed.connect(func() -> void:
		GlobalAudio.text_speed = (GlobalAudio.text_speed + 1) % text_speed_names.size()
		_show_text_speed()
	)
	%KeyLettersToggle.set_on(GlobalAudio.show_key_letters)
	%KeyLettersToggle.toggled.connect(func(on: bool) -> void: GlobalAudio.show_key_letters = on)
	%ChangeKeys.pressed.connect(_open_keys)
	%KeysBack.pressed.connect(_close_keys)
	%KeysReset.pressed.connect(func() -> void:
		GlobalAudio.reset_key_bindings()
		_waiting_for_key = &""
		_fill_keys()
	)
	# Screen tab.
	%FullscreenToggle.set_on(GlobalAudio.fullscreen)
	%FullscreenToggle.toggled.connect(func(on: bool) -> void:
		GlobalAudio.fullscreen = on
		GlobalAudio.apply_fullscreen()
	)
	%LessMotionToggle.set_on(GlobalAudio.reduce_motion)
	%LessMotionToggle.toggled.connect(func(on: bool) -> void: GlobalAudio.reduce_motion = on)
	%ColourBlindToggle.set_on(GlobalAudio.colour_blind)
	%ColourBlindToggle.toggled.connect(func(on: bool) -> void: GlobalAudio.colour_blind = on)
	# The three tabs along the top.
	for pair in [[%SoundTab, $SettingsPanel/Tabs/SoundButton], [%PlayTab, $SettingsPanel/Tabs/PlayButton], [%ScreenTab, $SettingsPanel/Tabs/ScreenButton]]:
		var page: Control = pair[0]
		var tab: Button = pair[1]
		tab.pressed.connect(_show_tab.bind(page))
	_show_tab(%SoundTab)


func _show_tab(page: Control) -> void:
	# The chosen tab's label turns orange, the others stay white.
	for pair in [[%SoundTab, $SettingsPanel/Tabs/SoundButton], [%PlayTab, $SettingsPanel/Tabs/PlayButton], [%ScreenTab, $SettingsPanel/Tabs/ScreenButton]]:
		var this_page: Control = pair[0]
		var tab: Button = pair[1]
		this_page.visible = this_page == page
		tab.modulate = Color.WHITE if this_page == page else Color(1, 1, 1, 0.55)


func _show_offset() -> void:
	%OffsetValue.text = "%d ms" % roundi(GlobalAudio.audio_offset * 1000.0)


func _show_text_speed() -> void:
	%TextSpeedButton.label.text = text_speed_names[clampi(GlobalAudio.text_speed, 0, text_speed_names.size() - 1)]


# --- Change keys ---

# The gesture waiting for its new key, or empty when none is.
var _waiting_for_key: StringName = &""


func _open_keys() -> void:
	settings_panel.hide()
	keys_panel.show()
	%KeysBack.unlock()
	_fill_keys()


func _close_keys() -> void:
	_waiting_for_key = &""
	GlobalAudio.saveVolumes()
	keys_panel.hide()
	settings_panel.show()
	%ChangeKeys.unlock()


func _fill_keys() -> void:
	for child in %KeysGrid.get_children():
		child.queue_free()
	for info in GestureList.get_list().gestures:
		if info == null or info.action == &"point":
			continue
		var button := Button.new()
		button.custom_minimum_size = Vector2(112, 20)
		button.add_theme_font_size_override(&"font_size", 13)
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var key := GlobalAudio.key_name(info.action)
		button.text = "%s:  %s" % [info.label, "press a key..." if _waiting_for_key == info.action else key]
		button.pressed.connect(func() -> void:
			_waiting_for_key = info.action
			_fill_keys()
		)
		%KeysGrid.add_child(button)


func _unhandled_input(event: InputEvent) -> void:
	if _tap_testing and event.is_action_pressed(&"ui_accept"):
		_record_tap()
		get_viewport().set_input_as_handled()
		return
	if _waiting_for_key == &"" or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var key := event as InputEventKey
	get_viewport().set_input_as_handled()
	if key.physical_keycode != KEY_ESCAPE:
		GlobalAudio.set_key(_waiting_for_key, key.physical_keycode)
	_waiting_for_key = &""
	_fill_keys()


# --- Audio offset tap test ---

var _tap_testing: bool = false
var _tick_times: Array[float] = []
var _tap_offsets: Array[float] = []


func _start_tap_test() -> void:
	settings_panel.hide()
	offset_panel.show()
	%OffsetBack.unlock()
	_tap_testing = true
	_tick_times.clear()
	_tap_offsets.clear()
	%OffsetHint.text = "Press SPACE on every tick."
	var gap := 60.0 / tap_test_bpm
	await get_tree().create_timer(0.8).timeout
	for i in tap_test_ticks:
		if not _tap_testing:
			return
		# When the tick will really come out of the speakers.
		_tick_times.append(Time.get_ticks_usec() / 1000000.0 + AudioServer.get_output_latency())
		GlobalAudio.playSound(GlobalAudio.BEAT_TICK, false, -4.0)
		await get_tree().create_timer(gap).timeout
	if not _tap_testing:
		return
	if _tap_offsets.size() < 3:
		%OffsetHint.text = "Not enough taps. Press BACK and try again."
		return
	var total := 0.0
	for offset in _tap_offsets:
		total += offset
	GlobalAudio.audio_offset = clampf(total / _tap_offsets.size(), -0.25, 0.25)
	%OffsetSlider.set_value_no_signal(GlobalAudio.audio_offset)
	_show_offset()
	%OffsetHint.text = "Done! Your offset is %d ms." % roundi(GlobalAudio.audio_offset * 1000.0)


func _record_tap() -> void:
	if _tick_times.is_empty():
		return
	var now := Time.get_ticks_usec() / 1000000.0
	var nearest := _tick_times[0]
	for tick in _tick_times:
		if absf(now - tick) < absf(now - nearest):
			nearest = tick
	# The first few taps are practice.
	if _tick_times.size() > tap_test_warmup:
		_tap_offsets.append(now - nearest)
	%OffsetHint.text = "Tap %d" % (_tap_offsets.size())


func _end_tap_test() -> void:
	_tap_testing = false
	GlobalAudio.saveVolumes()
	offset_panel.hide()
	settings_panel.show()
	%TapTest.unlock()


func _open_settings() -> void:
	main_menu.hide()
	settings_panel.show()
	settings_back_button.unlock()
	_show_tab(%SoundTab)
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


# --- Accessories (Wear row in the YOU panel) ---

# The accessory on show in the Wear row: -1 is none, then Accessory.ORDER. Locked ones can be looked at but not worn.
var _wear_index: int = -1


func _step_accessory(step: int) -> void:
	_wear_index = posmod(_wear_index + 1 + step, Accessory.ORDER.size() + 1) - 1
	var name := _accessory_on_show()
	if name == &"" or Accessory.is_unlocked(name):
		GlobalAudio.accessory = String(name)
		_wear(name)
	else:
		_wear(StringName(GlobalAudio.accessory))
	_show_accessory()


func _accessory_on_show() -> StringName:
	return &"" if _wear_index < 0 else Accessory.ORDER[_wear_index]


func _show_accessory() -> void:
	if _wear_index < 0 and GlobalAudio.accessory != "":
		_wear_index = Accessory.ORDER.find(StringName(GlobalAudio.accessory))
	var name := _accessory_on_show()
	if name == &"":
		%WearName.text = "None"
		%WearHint.text = ""
	elif Accessory.is_unlocked(name):
		%WearName.text = Accessory.title(name)
		%WearHint.text = ""
	else:
		%WearName.text = "Locked"
		%WearHint.text = Accessory.UNLOCKS[name]


func _wear(name: StringName) -> void:
	var player := get_node_or_null(player_path)
	if player != null and player.has_node("Accessory"):
		player.get_node("Accessory").wear(name)


# --- Endings gallery ---

# Each card: its ending, its title, what happened, and the face shown.
@export_group("Endings gallery")
@export var gallery_titles: Dictionary = {"together": "Together", "one_of_us": "One of Us", "alone": "Alone"}
@export var gallery_notes: Dictionary = {"together": "Everyone stayed.", "one_of_us": "You put on the mask.", "alone": "You stood apart."}
@export var gallery_faces: Dictionary = {"together": &"content", "one_of_us": &"smile", "alone": &"defeated"}
@export_group("")


func _open_gallery() -> void:
	main_menu.hide()
	gallery_panel.show()
	$GalleryPanel/BACK.unlock()
	_fill_gallery()


func _close_gallery() -> void:
	gallery_panel.hide()
	main_menu.show()
	gallery_button.unlock()
	gallery_button.grab_focus()


func _fill_gallery() -> void:
	%Found.text = "Endings found: %d / %d" % [GlobalAudio.endings_found.size(), gallery_titles.size()]
	var cards := {"together": $GalleryPanel/Cards/TogetherCard, "one_of_us": $GalleryPanel/Cards/OneOfUsCard, "alone": $GalleryPanel/Cards/AloneCard}
	var game := get_node_or_null(player_path).get_parent()
	for ending in cards:
		var box: Control = cards[ending].get_node("Box")
		var found: bool = ending in GlobalAudio.endings_found
		var picture: Control = box.get_node("Picture")
		picture.get_node("Unknown").visible = not found
		picture.get_node("Body").visible = found
		picture.get_node("Face").visible = found
		box.get_node("Title").text = gallery_titles[ending] if found else "???"
		box.get_node("Note").text = gallery_notes[ending] if found else "Not found yet"
		var gone_body: TextureRect = picture.get_node("GoneBody")
		gone_body.hide()
		if not found:
			continue
		# The player as they look now, with the ending's face (purple in the "one of us" ending).
		var body: TextureRect = picture.get_node("Body")
		body.texture = load("res://assets/Kenney_Shapes/PNG/Default/%s_body_%s.png" % ["purple" if ending == "one_of_us" else "blue", shapes[shape_index]])
		body.material = null
		if ending != "one_of_us":
			var recolour := ShaderMaterial.new()
			recolour.shader = load("res://shaders/player_recolor.gdshader")
			recolour.set_shader_parameter("target_color", chosen_colour())
			body.material = recolour
		body.modulate = Color(0.75, 0.75, 0.8) if ending == "alone" else Color.WHITE
		var face_path := "res://assets/faces/face_%s.png" % gallery_faces[ending]
		if ResourceLoader.exists(face_path):
			picture.get_node("Face").texture = load(face_path)
		# Who you voted out on the way, small and grey beside you.
		var gone_name: String = GlobalAudio.ending_excluded.get(ending, "")
		var gone := game.get_node_or_null(NodePath(gone_name)) as Node2D if gone_name != "" else null
		if gone != null:
			gone_body.texture = (gone.get_node("Body") as Sprite2D).texture
			gone_body.get_node("GoneFace").texture = load("res://assets/faces/face_heartbroken.png")
			gone_body.show()
			box.get_node("Note").text += "\n%s was voted out." % ("Friend" if gone_name == "Friend" else "Someone")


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
	# The little characters on the settings switches wear your look too.
	get_tree().call_group(&"FaceToggle", &"set_look", chosen_colour(), shapes[shape_index])


func _show_look() -> void:
	# The YOU button on the main menu is written in your chosen colour.
	var colour := chosen_colour()
	you_button.label.add_theme_color_override(&"default_color", colour)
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
