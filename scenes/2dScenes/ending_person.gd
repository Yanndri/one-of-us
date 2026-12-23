extends CharacterBody2D

# One of the endings, as a person standing around the table (ENDINGS on the start menu).
# Point at them and they tell you about it. Until you have found it they are grey, with a "?".
# Their words are in messages.gd, under "endings".

@export_enum("together", "one_of_us", "alone", "bystander") var ending: String = "together"
@export_enum("circle", "square", "squircle", "hexagon", "heart", "egg", "star", "triangle") var shape: String = "circle"
@export var colour: Color = Color(0.451, 0.561, 0.914)
# Their face once you have found the ending, and while you have not.
@export var face: StringName = &"content"
@export var locked_face: StringName = &"bored"
# The move they do when you point at them, and what they wear (empty for nothing).
@export var pose: StringName = &"heart_hands"
@export var wears: StringName = &""

const SHAPES_FOLDER := "res://assets/Kenney_Shapes/PNG/Default/"
const RECOLOUR := preload("res://shaders/player_recolor.gdshader")

@onready var faces: Node = $FaceSprites
@onready var accessory: Accessory = $Accessory
@onready var unknown: CanvasItem = $Unknown

var is_found: bool = false


func _ready() -> void:
	faces.recolor_material = ShaderMaterial.new()
	faces.recolor_material.shader = RECOLOUR
	faces.set_look(colour, StringName(shape))
	refresh()


# Shows whether this ending has been found.
func refresh() -> void:
	is_found = ending in GlobalAudio.endings_found
	unknown.visible = not is_found
	faces.grey = 0.0 if is_found else 1.0
	faces.set_default_face_expression(face if is_found else locked_face)
	accessory.wear(wears if is_found else &"")
	$AnimationPlayer.play(&"default")


func act() -> void:
	if is_found:
		Poses.play($AnimationPlayer, pose)
