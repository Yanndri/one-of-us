@tool
class_name Accessory
extends Sprite2D

# The hat or other accessory somebody wears. The player picks theirs in the YOU panel, and everyone else shows
# theirs once you know them (Group > Npcs > Wears).
# Each accessory is unlocked by finding an ending or playing well; the "just for fun" ones are free.
# The art is in assets/accessories/<name>.png at 4 times its size on screen, so it stays sharp.

const FOLDER := "res://assets/accessories/"

# Hats that go around the head also have <name>_back.png (behind the head) and <name>_front.png (over it),
# and <name>_shadow.png is the soft shadow on the body. tools/split_accessories.py makes those three.

# name: [where it sits from the body's middle on the circle, its tilt in degrees, how big, where it goes (see FITS)]
const PLACES := {
	&"party_hat": [Vector2(6.0, -52.0), 10.0, 1.0, &"top"],
	&"flower": [Vector2(29.0, -30.0), 0.0, 1.0, &"side"],
	&"crown": [Vector2(0.0, -40.0), 0.0, 1.0, &"crown"],
	&"mask": [Vector2(0.0, 4.3), 0.0, 1.0, &"eyes"],
	&"raincloud": [Vector2(0.0, -69.8), 0.0, 1.0, &""],
	&"headphones": [Vector2(0.0, -4.0), 0.0, 1.18, &"ears"],
	&"sunglasses": [Vector2(0.0, 2.1), 0.0, 1.0, &"eyes"],
	&"star": [Vector2(28.0, -28.0), 15.0, 1.0, &"side"],
	&"salakot": [Vector2(0.0, -41.0), 0.0, 1.0, &"hat"],
	&"sampaguita": [Vector2(29.0, -30.0), 0.0, 1.0, &"side"],
	&"parol": [Vector2(30.0, -34.0), 10.0, 1.0, &"side"],
	&"bow": [Vector2(24.0, -29.0), 25.0, 1.0, &"side"],
	&"beanie": [Vector2(0.0, -48.0), 0.0, 1.08, &"beanie"],
	&"halo": [Vector2(0.0, -47.0), 0.0, 1.0, &"halo"],
	&"sprout": [Vector2(0.0, -47.0), 0.0, 1.0, &"sprout"],
	&"plaster": [Vector2(-18.0, -25.0), -25.0, 1.0, &"forehead"],
}

# The body shapes are not all alike, so each one moves things a little: [how far, how much wider].
# A shape that isn't listed wears it the way the circle does.
const FITS := {
	&"top": {&"square": [Vector2(0, -2), 1.0], &"hexagon": [Vector2(0, 2), 1.0], &"heart": [Vector2(9, 0), 1.0],
			&"star": [Vector2(-3, 5), 1.0], &"triangle": [Vector2(-2, 4), 1.0]},
	&"crown": {&"square": [Vector2(0, -5), 1.15], &"squircle": [Vector2(0, -4), 1.1], &"hexagon": [Vector2(0, 1), 1.0],
			&"heart": [Vector2(0, -2), 1.1], &"star": [Vector2(0, 3), 0.85], &"triangle": [Vector2(0, 2), 0.9]},
	&"hat": {&"square": [Vector2(0, -2), 1.2], &"squircle": [Vector2(0, -1), 1.12], &"hexagon": [Vector2(0, 2), 1.0],
			&"heart": [Vector2(0, -1), 1.14], &"star": [Vector2(0, 2), 0.95], &"triangle": [Vector2(0, 2), 0.95]},
	&"beanie": {&"square": [Vector2(0, -7), 1.2], &"squircle": [Vector2(0, -5), 1.12], &"hexagon": [Vector2(0, 1), 1.0],
			&"heart": [Vector2(0, -5), 1.14], &"star": [Vector2(0, 1), 0.92], &"triangle": [Vector2(0, 1), 0.92]},
	&"halo": {&"square": [Vector2(0, -3), 1.1], &"squircle": [Vector2(0, -2), 1.05], &"hexagon": [Vector2(0, 2), 1.0],
			&"star": [Vector2(0, 2), 0.9], &"triangle": [Vector2(0, 2), 0.9]},
	&"sprout": {&"hexagon": [Vector2(0, 3), 1.0], &"heart": [Vector2(0, 7), 1.0]},
	&"side": {&"square": [Vector2(4, -3), 1.0], &"squircle": [Vector2(3, -3), 1.0], &"hexagon": [Vector2(-5, -2), 1.0],
			&"heart": [Vector2(0, -4), 1.0], &"egg": [Vector2(-3, 0), 1.0], &"star": [Vector2(-19, -3), 0.85],
			&"triangle": [Vector2(-14, -1), 0.85]},
	&"forehead": {&"hexagon": [Vector2(3, -1), 1.0], &"egg": [Vector2(1, 0), 1.0], &"star": [Vector2(16, -2), 0.8],
			&"triangle": [Vector2(12, -2), 0.8]},
	&"eyes": {&"square": [Vector2.ZERO, 1.05], &"hexagon": [Vector2.ZERO, 0.97], &"egg": [Vector2.ZERO, 0.97],
			&"star": [Vector2.ZERO, 0.85], &"triangle": [Vector2.ZERO, 0.85]},
	&"ears": {&"square": [Vector2(0, -3), 1.05], &"squircle": [Vector2(0, -2), 1.02], &"hexagon": [Vector2(0, 2), 0.95],
			&"star": [Vector2(0, 1), 0.92], &"triangle": [Vector2(0, 2), 0.9]},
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

# On for the player, who wears what is picked in the YOU panel.
@export var players_choice: bool = true
# What the others wear, by name. Empty is nothing.
@export var wears: StringName = &""
# The body's middle inside the character.
@export var body_centre: Vector2 = Vector2(0.0, 3.0)

# How far the shadow falls below what you wear.
@export var shadow_drop: float = 5.0

@onready var body: Sprite2D = get_node_or_null("../Body")
@onready var faces: Node = get_node_or_null("../FaceSprites")
# The part behind the head, and the shadow on the body (ShadowEdge has the body's shape and cuts it off there).
@onready var back: Sprite2D = $Back
@onready var shadow: Sprite2D = get_node_or_null("../Body/ShadowEdge/AccessoryShadow")

# Where it sits and how it tilts while the body is upright (the group photo uses these too).
var rest_position: Vector2 = Vector2.ZERO
var rest_tilt: float = 0.0
var _wearing: StringName = &""
# The body art it was last fitted to: it is fitted again when the shape changes.
var _fitted_to: Texture2D


func _ready() -> void:
	if not players_choice:
		wear(wears)
	elif not Engine.is_editor_hint():
		wear(StringName(GlobalAudio.accessory))


func wear(accessory: StringName) -> void:
	wears = accessory
	_wearing = accessory if PLACES.has(accessory) else &""
	visible = _wearing != &""
	if shadow != null:
		shadow.visible = visible
	if not visible:
		return
	var front := _piece("_front")
	# Most things are one piece in front. The sprout grows from behind the top of the head.
	back.texture = _piece("_back")
	texture = front if front != null else _piece("")
	if _wearing == &"sprout":
		back.texture = texture
		texture = null
	if shadow != null:
		shadow.texture = _piece("_shadow")
	_fit()
	_follow_body()


func _piece(part: String) -> Texture2D:
	var path := FOLDER + String(_wearing) + part + ".png"
	return load(path) if ResourceLoader.exists(path) else null


# Puts it in the right spot, at the right size, for the body's shape.
func _fit() -> void:
	_fitted_to = body.texture if body != null else null
	if shadow != null:
		(shadow.get_parent() as Sprite2D).texture = _fitted_to
	var place: Array = PLACES[_wearing]
	var shape := _fitted_to.resource_path.get_file().get_basename().get_slice("_body_", 1) if _fitted_to != null else ""
	var fit: Array = FITS.get(place[3], {}).get(StringName(shape), [Vector2.ZERO, 1.0])
	rest_position = body_centre + place[0] + fit[0]
	rest_tilt = place[1]
	scale = Vector2.ONE * 0.25 * place[2] * fit[1]


func _process(_delta: float) -> void:
	if not visible or _wearing == &"":
		return
	if body != null and body.texture != _fitted_to:
		_fit()
	_follow_body()


# Whoever is pushed out turns grey, and so does what they wear.
func set_grey_material(grey_material: Material) -> void:
	material = grey_material
	if back != null:
		back.material = grey_material


# Gestures move, lean and stretch the body, and whatever you wear goes along with it.
func _follow_body() -> void:
	var stretch: Vector2 = faces.total_stretch() if faces != null else Vector2.ONE
	var lean := body.rotation if body != null else 0.0
	position = (body.position if body != null else Vector2.ZERO) + (rest_position * stretch).rotated(lean)
	if faces != null and _wearing != &"" and PLACES[_wearing][3] == &"eyes":
		# Glasses and masks turn with the face.
		position += faces.look_offset
	rotation = lean + deg_to_rad(rest_tilt)
	if shadow != null:
		shadow.global_transform = global_transform.translated(_down() * shadow_drop)


# One step down the character's own body, in the world.
func _down() -> Vector2:
	return (get_parent() as Node2D).global_transform.basis_xform(Vector2.DOWN)


static func is_unlocked(accessory: StringName) -> bool:
	return not UNLOCKS.has(accessory) or String(accessory) in GlobalAudio.accessories_unlocked


static func title(accessory: StringName) -> String:
	return String(accessory).replace("_", " ").capitalize()
