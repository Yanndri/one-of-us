extends Control

# The start menu on the table. The player waves once each time START is hovered.
# RoundController waits for start_pressed, then hides the menu and starts the game.

signal start_pressed
# The YOU panel changed the player's colour or shape (both are names like "blue" and "circle").
signal look_changed(colour: StringName, shape: StringName)

# What the YOU panel offers. Purple is the group's colour and yellow is Friend's, and the
# rhombus is the Leader's shape, so those are left out on purpose.
@export var colours: Array[StringName] = [&"blue", &"green", &"pink", &"red"]
# The colour name and the YOU button are written in the chosen colour (same order as colours),
# taken from the body art.
@export var colour_text_colours: Array[Color] = [Color("738fe9"), Color("64bf77"), Color("ff85c7"), Color("da5463")]
@export var shapes: Array[StringName] = [&"circle", &"square", &"squircle"]

# The character who waves when START is hovered (the player, alone at the table on the menu).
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

var _waving: bool = false
var colour_index: int = 0
var shape_index: int = 0


func _ready() -> void:
	# Always open on the main buttons, whichever panel was left visible in the editor.
	main_menu.show()
	settings_panel.hide()
	credits_panel.hide()
	you_panel.hide()
	start_button.mouse_entered.connect(_wave_once)
	start_button.focus_entered.connect(_wave_once)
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
	%ColourPrev.pressed.connect(_step_look.bind(-1, 0))
	%ColourNext.pressed.connect(_step_look.bind(1, 0))
	%ShapePrev.pressed.connect(_step_look.bind(0, -1))
	%ShapeNext.pressed.connect(_step_look.bind(0, 1))
	# Start with the look saved last time. Anything not in the lists falls back to the first choice.
	colour_index = maxi(colours.find(GlobalAudio.player_colour), 0)
	shape_index = maxi(shapes.find(GlobalAudio.player_shape), 0)
	_show_look()
	if colour_index != 0 or shape_index != 0:
		_apply_look()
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
	%ColourNext.grab_focus()


func _close_you() -> void:
	GlobalAudio.player_colour = colours[colour_index]
	GlobalAudio.player_shape = shapes[shape_index]
	GlobalAudio.saveVolumes()
	you_panel.hide()
	main_menu.show()
	you_button.unlock()
	you_button.grab_focus()


func _step_look(colour_step: int, shape_step: int) -> void:
	# The arrows wrap around: after the last colour comes the first again.
	colour_index = posmod(colour_index + colour_step, colours.size())
	shape_index = posmod(shape_index + shape_step, shapes.size())
	_show_look()
	_apply_look()
	look_changed.emit(colours[colour_index], shapes[shape_index])


func _apply_look() -> void:
	var player := get_node_or_null(player_path)
	if player != null:
		player.get_node("FaceSprites").set_look(colours[colour_index], shapes[shape_index])


func _show_look() -> void:
	%ColourName.text = String(colours[colour_index]).capitalize()
	if colour_index < colour_text_colours.size():
		%ColourName.add_theme_color_override(&"default_color", colour_text_colours[colour_index])
		# The YOU button on the main menu shows your chosen colour too.
		you_button.label.add_theme_color_override(&"default_color", colour_text_colours[colour_index])
	%ShapeName.text = String(shapes[shape_index]).capitalize()


func _wave_once() -> void:
	# Staying on the button doesn't repeat the wave, and a wave never restarts while playing.
	if waver_animation == null or _waving or not visible:
		return
	_waving = true
	Poses.play(waver_animation, &"wave")
	await waver_animation.animation_finished
	Poses.play(waver_animation, &"default")
	_waving = false
