class_name Accessory
extends Sprite2D

# The hat or other accessory the player wears, picked in the YOU panel.
# Each accessory is unlocked by finding an ending or playing well; the "just for fun" ones are free.
# The art is in assets/accessories/<name>.png at twice its size on screen.

const FOLDER := "res://assets/accessories/"

# name: [where it sits from the body's middle, its tilt in degrees, drawn behind the body]
const PLACES := {
	&"party_hat": [Vector2(8.0, -53.4), 10.0, false],
	&"flower": [Vector2(33.6, -32.8), 0.0, false],
	&"crown": [Vector2(0.0, -40.3), 0.0, false],
	&"mask": [Vector2(0.0, 4.3), 0.0, false],
	&"raincloud": [Vector2(0.0, -69.8), 0.0, false],
	&"headphones": [Vector2(0.0, -6.2), 0.0, false],
	&"sunglasses": [Vector2(0.0, 2.1), 0.0, false],
	&"star": [Vector2(30.4, -22.3), 15.0, false],
	&"salakot": [Vector2(0.0, -42.8), 0.0, false],
	&"sampaguita": [Vector2(33.6, -33.2), 0.0, false],
	&"parol": [Vector2(33.6, -37.0), 10.0, false],
	&"bow": [Vector2(28.0, -35.1), -10.0, false],
	&"beanie": [Vector2(0.0, -40.2), 0.0, false],
	&"halo": [Vector2(0.0, -40.6), 0.0, true],
	&"sprout": [Vector2(0.0, -46.4), 0.0, false],
	&"plaster": [Vector2(-24.0, -18.2), -25.0, false],
}

# How each one is earned. Anything not listed here is free from the start.
const UNLOCKS := {
	&"party_hat": "Find the ending where everyone stays together",
	&"mask": "Find the \"one of us\" ending",
	&"raincloud": "Find the ending where you are left alone",
	&"crown": "Find every ending",
	&"flower": "Stand up for the odd one out in Chapter 2",
	&"headphones": "Get every beat Perfect in a chapter",
	&"sunglasses": "Clear a chapter without a single miss",
	&"star": "Get a Perfect round in every chapter",
}

# The order the YOU panel shows them in.
const ORDER: Array[StringName] = [&"party_hat", &"flower", &"crown", &"mask", &"raincloud", &"headphones",
		&"sunglasses", &"star", &"salakot", &"sampaguita", &"parol", &"bow", &"beanie", &"halo", &"sprout", &"plaster"]

# The body's middle inside the character.
@export var body_centre: Vector2 = Vector2(0.0, 3.0)

@onready var body: Node2D = get_node_or_null("../Body")
@onready var faces: Node = get_node_or_null("../FaceSprites")

# Where it sits and how it tilts while the body is upright (the group photo uses these too).
var rest_position: Vector2 = Vector2.ZERO
var rest_tilt: float = 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	scale = Vector2.ONE * 0.5
	wear(StringName(GlobalAudio.accessory))


func wear(accessory: StringName) -> void:
	if accessory == &"" or not PLACES.has(accessory):
		hide()
		return
	texture = load(FOLDER + String(accessory) + ".png")
	var place: Array = PLACES[accessory]
	rest_position = body_centre + place[0]
	rest_tilt = place[1]
	_follow_body()
	# Behind the body (the halo's back half) or in front of the face.
	z_index = -1 if place[2] else 2
	show()


func _process(_delta: float) -> void:
	_follow_body()


# Gestures move, lean and stretch the body, and whatever you wear goes along with it.
func _follow_body() -> void:
	var stretch: Vector2 = faces.body_stretch if faces != null else Vector2.ONE
	var lean := body.rotation if body != null else 0.0
	position = (body.position if body != null else Vector2.ZERO) + (rest_position * stretch).rotated(lean)
	rotation = lean + deg_to_rad(rest_tilt)


static func is_unlocked(accessory: StringName) -> bool:
	return not UNLOCKS.has(accessory) or String(accessory) in GlobalAudio.accessories_unlocked


static func title(accessory: StringName) -> String:
	return String(accessory).replace("_", " ").capitalize()
