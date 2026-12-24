extends Control

# The start menu on the table. The player does a pose once each time a button is hovered, and points at
# the one that is clicked. START opens the list of game modes, and STORY starts the game
# (RoundController waits for start_pressed). Once you got to Chapter 2, STORY lets you pick a chapter first.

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
@export var album_hover_pose: StringName = &"clap"
@export var story_hover_pose: StringName = &"rock"
# How long the player keeps pointing at the button that was clicked.
@export_range(0.0, 3.0, 0.1) var point_time: float = 0.9
@export_group("Title")
@export_range(0.0, 3.0, 0.1) var title_fade_time: float = 0.6
@export_group("")

# The character who does the hover poses (the player, alone at the table on the menu).
@export var waver_animation_path: NodePath = ^"../../Player/AnimationPlayer"
# The character the YOU panel restyles.
@export var player_path: NodePath = ^"../../Player"

@onready var main_menu: Control = $MainMenu
@onready var settings_panel: Control = $SettingsPanel
@onready var start_button: Button = $MainMenu/START
@onready var settings_button: Button = $MainMenu/SETTINGS
@onready var settings_back_button: Button = $SettingsPanel/BACK
@onready var keys_panel: Control = $KeysPanel
@onready var modes_panel: Control = $ModesPanel
@onready var story_button: Button = $ModesPanel/STORY
@onready var chapters_panel: Control = $ChaptersPanel
@onready var chapter_buttons: Array[Node] = [$ChaptersPanel/Chapter1, $ChaptersPanel/Chapter2, $ChaptersPanel/Chapter3, $ChaptersPanel/Chapter4]
# The gallery has two tabs: the endings you found (people around the table) and the photos from the breaks.
@onready var gallery: Control = $"../Gallery"
@onready var gallery_back_button: Button = $"../Gallery/BACK"
@onready var ending_people: Node2D = $"../../EndingPeople"
@onready var dialogue: Node = $"../../Control/Dialogue"
@onready var camera: Camera2D = $"../../Camera"
@onready var title: CanvasItem = $"../GameTitle"
@onready var friend: Node2D = $"../../Friend"
@onready var background: Control = $"../../Backdrop/Background"
@onready var gallery_button: Button = $MainMenu/GALLERY
# The Photos tab: one photo for each person you can sit with in a break.
@onready var album: Control = $"../Gallery/Album"
@onready var endings_tab: Button = $"../Gallery/Tabs/EndingsButton"
@onready var photos_tab: Button = $"../Gallery/Tabs/PhotosButton"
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
# True once the story has started, and the chapter it starts with.
var started: bool = false
var start_chapter: int = 1
# The player points at a clicked button until this moment (in seconds), and only poses again after it.
var _pointing_until: float = 0.0
# Friend may be sitting with you on the menu, and makes room while the endings are shown.
var _friend_was_here: bool = false


func _ready() -> void:
	# Always open on the main buttons, whichever panel was left visible in the editor.
	main_menu.show()
	settings_panel.hide()
	credits_panel.hide()
	you_panel.hide()
	keys_panel.hide()
	offset_panel.hide()
	modes_panel.hide()
	chapters_panel.hide()
	gallery.hide()
	album.hide()
	ending_people.hide()
	for pair in [[start_button, start_hover_pose], [you_button, you_hover_pose],
			[settings_button, settings_hover_pose], [credits_button, credits_hover_pose],
			[settings_back_button, back_hover_pose], [credits_back_button, back_hover_pose],
			[you_back_button, back_hover_pose], [%ShapePrev, arrow_hover_pose],
			[%ShapeNext, arrow_hover_pose], [%EasyToggle, easy_hover_pose],
			[gallery_button, gallery_hover_pose], [gallery_back_button, back_hover_pose],
			[endings_tab, gallery_hover_pose], [photos_tab, album_hover_pose],
			[story_button, story_hover_pose], [$ModesPanel/BACK, back_hover_pose], [$ChaptersPanel/BACK, back_hover_pose],
			[%WearPrev, arrow_hover_pose], [%WearNext, arrow_hover_pose],
			[%PatternPrev, arrow_hover_pose], [%PatternNext, arrow_hover_pose]]:
		var button: Control = pair[0]
		var pose: StringName = pair[1]
		button.mouse_entered.connect(_pose_once.bind(button, pose))
		button.focus_entered.connect(_pose_once.bind(button, pose))
		button.mouse_exited.connect(_end_hover.bind(button))
	# Every button on the menu gets pointed at, sliders and switches too.
	for button in find_children("*", "BaseButton", true, false) + [gallery_back_button, endings_tab, photos_tab]:
		button.pressed.connect(_point_at.bind(button))
	start_button.pressed.connect(_open_modes)
	story_button.pressed.connect(_open_story)
	$ModesPanel/BACK.pressed.connect(_close_modes)
	for button in chapter_buttons:
		button.mouse_entered.connect(_pose_once.bind(button, story_hover_pose))
		button.focus_entered.connect(_pose_once.bind(button, story_hover_pose))
		button.mouse_exited.connect(_end_hover.bind(button))
		button.pressed.connect(func() -> void: start_story(button.chapter))
	$ChaptersPanel/BACK.pressed.connect(_close_chapters)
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
	%PatternPrev.pressed.connect(_step_pattern.bind(-1))
	%PatternNext.pressed.connect(_step_pattern.bind(1))
	%PatternName.text = GlobalAudio.background_pattern
	gallery_button.pressed.connect(_open_gallery)
	gallery_back_button.pressed.connect(_close_gallery)
	endings_tab.pressed.connect(_show_gallery_tab.bind(false))
	photos_tab.pressed.connect(_show_gallery_tab.bind(true))
	%NameBox.text = GlobalAudio.player_name
	%NameBox.text_changed.connect(func(text: String) -> void: GlobalAudio.player_name = text)
	%NameBox.text_submitted.connect(func(_text: String) -> void: %ColourSlider.grab_focus())
	get_node(player_path).pointed_at.connect(_on_pointed_at)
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
	%KeysRow.pressed.connect(_use_row_keys)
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

const KEY_BUTTON := preload("res://scenes/ui/button_template.tscn")
@export var key_button_size: Vector2 = Vector2(134, 42)
# One button for each gesture.
var _key_buttons: Dictionary[StringName, Button] = {}
# The gesture waiting for its new key, or empty when none is.
var _waiting_for_key: StringName = &""


# The four main moves on A S D F, next to each other, in one click. RESET goes back to W A S D.
@export var row_keys: Dictionary[StringName, Key] = {&"finger_heart": KEY_A, &"clap": KEY_S, &"hands_up": KEY_D, &"rock": KEY_F}


func _use_row_keys() -> void:
	_waiting_for_key = &""
	GlobalAudio.reset_key_bindings()
	for action in row_keys:
		GlobalAudio.set_key(action, row_keys[action])
	# A move that used one of these keys gets the key that is free now.
	for info in GestureList.get_list().gestures:
		if info != null and not info.is_two_keys() and GlobalAudio.key_name(info.action) == "-":
			GlobalAudio.set_key(info.action, KEY_W)
	_fill_keys()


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
	for info in GestureList.get_list().gestures:
		# Moves with two keys use the keys of their two gestures, so there is nothing to change for them.
		if info == null or info.is_two_keys():
			continue
		if not _key_buttons.has(info.action):
			_key_buttons[info.action] = _new_key_button(info.action)
		var waiting: bool = _waiting_for_key == info.action
		_key_buttons[info.action].label.text = "press a key..." if waiting else "%s:  %s" % [info.label, GlobalAudio.key_name(info.action)]


func _new_key_button(action: StringName) -> Button:
	var button: Button = KEY_BUTTON.instantiate()
	button.custom_minimum_size = key_button_size
	button.focus_mode = Control.FOCUS_NONE
	%KeysGrid.add_child(button)
	# Its font and size are in the theme, under KeyText.
	button.label.theme_type_variation = &"KeyText"
	button.pressed.connect(func() -> void:
		_waiting_for_key = action
		_fill_keys()
	)
	button.pressed.connect(_point_at.bind(button))
	return button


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
	# Closer to the table, without the title, for more room.
	title.hide()
	camera.view = &"page"
	settings_panel.show()
	settings_back_button.unlock()
	_show_tab(%SoundTab)
	%MasterSlider.grab_focus()


func _close_settings() -> void:
	GlobalAudio.saveVolumes()
	settings_panel.hide()
	title.show()
	camera.view = &"menu"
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


# --- The pattern behind everything (Background row in the YOU panel) ---

func _step_pattern(step: int) -> void:
	var names: Array[String] = background.patterns
	GlobalAudio.background_pattern = names[posmod(names.find(GlobalAudio.background_pattern) + step, names.size())]
	%PatternName.text = GlobalAudio.background_pattern
	background.show_pattern(GlobalAudio.background_pattern)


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
	_pop_player()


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


# --- Game modes ---

func _open_modes() -> void:
	main_menu.hide()
	modes_panel.show()
	$ModesPanel/BACK.unlock()
	story_button.grab_focus()


func _close_modes() -> void:
	modes_panel.hide()
	main_menu.show()
	start_button.unlock()
	start_button.grab_focus()


# The first time the story just starts. After that you can pick a chapter you already got to.
func _open_story() -> void:
	if GlobalAudio.chapter_starts.is_empty():
		start_story()
		return
	modes_panel.hide()
	chapters_panel.show()
	$ChaptersPanel/BACK.unlock()
	for button in chapter_buttons:
		button.refresh()
	chapter_buttons[0].grab_focus()


func _close_chapters() -> void:
	chapters_panel.hide()
	modes_panel.show()
	story_button.unlock()
	story_button.grab_focus()


# Starts the story (the dev panel calls this too).
func start_story(from_chapter: int = 1) -> void:
	if started:
		return
	started = true
	start_chapter = from_chapter
	hide()
	var fade := title.create_tween()
	fade.tween_property(title, "modulate:a", 0.0, title_fade_time)
	fade.tween_callback(title.hide)
	start_pressed.emit()


# --- Gallery: the endings are people around the table, the photos lie on it ---

func _open_gallery() -> void:
	main_menu.hide()
	title.hide()
	gallery.show()
	gallery_back_button.unlock()
	_friend_was_here = friend.visible
	friend.hide()
	camera.view = &"endings"
	for person in ending_people.get_children():
		person.refresh()
	%Found.text = "Endings found: %d / %d\nPoint at someone!" % [GlobalAudio.endings_found.size(), ending_people.get_child_count()]
	var photos := %Photos.get_children()
	for photo in photos:
		photo.refresh()
	var taken := photos.filter(func(photo: Control) -> bool: return photo.picture.texture != null).size()
	%Hint.text = "Photos: %d / %d" % [taken, photos.size()]
	if taken < photos.size():
		%Hint.text += ".  Sit with someone in a break to take one."
	_show_gallery_tab(false)


# Switches between the endings and the photos.
func _show_gallery_tab(photos: bool) -> void:
	_forget_ending()
	album.visible = photos
	ending_people.visible = not photos
	%Found.visible = not photos
	endings_tab.modulate = Color(1, 1, 1, 0.55) if photos else Color.WHITE
	photos_tab.modulate = Color.WHITE if photos else Color(1, 1, 1, 0.55)


# Closes the bubble of the ending you pointed at.
func _forget_ending() -> void:
	dialogue.close_note()
	for person in ending_people.get_children():
		person.get_node("Selection").set_selected(false)


func _close_gallery() -> void:
	_forget_ending()
	ending_people.hide()
	friend.visible = _friend_was_here
	gallery.hide()
	title.show()
	camera.view = &"menu"
	main_menu.show()
	gallery_button.unlock()
	gallery_button.grab_focus()


# Pointing at one of the endings makes them tell you about it.
func _on_pointed_at(target: Node2D) -> void:
	if not gallery.visible or album.visible:
		return
	dialogue.close_note()
	%Found.visible = target == null
	if target == null:
		return
	target.act()
	dialogue.show_note(target, _ending_words(target), _ending_colour(target))


func _ending_words(person: Node2D) -> String:
	var messages: Node = dialogue.messages
	if not person.is_found:
		return "[font_size=30]???[/font_size]\n[font_size=18]%s[/font_size]" % (messages.ending_hint % messages.endings[person.ending].hint)
	var words: Dictionary = messages.endings[person.ending]
	var note: String = words.note
	var gone_name: String = GlobalAudio.ending_excluded.get(person.ending, "")
	if gone_name != "":
		note += " " + messages.ending_voted_out % _name_of(gone_name)
	return "[font_size=22]%s[/font_size]\n[font_size=16]%s\n[color=#4a4f66]%s[/color][/font_size]" % [words.title, note, words.lesson]


# "NPC3" is saved with the ending. Their name is in the Npcs list on Group.
func _name_of(node_name: String) -> String:
	if node_name == "Friend":
		return "Friend"
	var npc := get_node_or_null("../../Group/" + node_name)
	var person: String = (npc.get_meta(&"info") as NpcInfo).npc_name if npc != null else ""
	return person if GlobalAudio.knows(person) else "Someone"


# Dark enough to read on the white bubble.
func _ending_colour(person: Node2D) -> Color:
	return person.colour.darkened(0.25) if person.is_found else Color(0.4, 0.42, 0.55)


func _step_look(shape_step: int) -> void:
	# The arrows wrap around: after the last shape comes the first again.
	shape_index = posmod(shape_index + shape_step, shapes.size())
	_look_edited()
	_pop_player()


# You squash and pop up again in your new look.
func _pop_player() -> void:
	var player := get_node_or_null(player_path)
	if player == null:
		return
	player.get_node("FaceSprites").spring(Vector2(1.22, 0.74), 0.6)
	Juice.play(Juice.STEP, 1.0, -8.0)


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
	# And so do the dots in the background.
	get_tree().call_group(&"wears_your_shape", &"set_your_shape", shapes[shape_index])


func _show_look() -> void:
	# The YOU button on the main menu is written in your chosen colour.
	var colour := chosen_colour()
	you_button.label.add_theme_color_override(&"default_color", colour)
	_match_title(colour)
	%ShapeName.text = String(shapes[shape_index]).capitalize()


# "One" in the title is you, so it wears your colour too, and so does "Your turn!".
func _match_title(colour: Color) -> void:
	title.text = title.text.replace(_title_colour, colour.to_html(false))
	_title_colour = colour.to_html(false)
	$"../../Control/RoundWords".your_turn_color = colour


var _title_colour: String = "738fe9"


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


# The player points at the button that was clicked, wherever the camera has put it.
func _point_at(button: Control) -> void:
	var player := get_node_or_null(player_path)
	if player == null or started:
		return
	_pointing_until = Time.get_ticks_msec() / 1000.0 + point_time
	_pose_count += 1
	var this_pose := _pose_count
	var middle := button.get_global_transform_with_canvas() * (button.size * 0.5)
	player.point_at(get_node(player_path).get_canvas_transform().affine_inverse() * middle)
	await get_tree().create_timer(point_time).timeout
	# Something newer may be going on: another click, a pose, or the story.
	if this_pose == _pose_count and not started and not dialogue.visible:
		player.perform_rhythm_action(&"rest")


func _pose_once(button: Control, pose: StringName) -> void:
	# Staying on the same button doesn't repeat its pose. Moving to another button switches straight to its pose.
	if waver_animation == null or not visible or button == _posing_for:
		return
	if Time.get_ticks_msec() / 1000.0 < _pointing_until or dialogue.visible:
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
