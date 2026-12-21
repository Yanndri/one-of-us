@tool
extends Node

# Stores each character's own textures and applies them in the editor and game.
# AnimationPlayer changes hand_pose; scoring changes face_expression.

@export var body_sprite: Texture2D:
	set(value):
		body_sprite = value
		_queue_refresh()
@export var face_sprite: Texture2D:
	set(value):
		face_sprite = value
		_queue_refresh()
# Player pressure uses these levels; level 2 also supplies brief mistake feedback.
@export var annoyedface_sprite: Texture2D:
	set(value):
		annoyedface_sprite = value
		_queue_refresh()
@export var sadfacelevel1_sprite: Texture2D:
	set(value):
		sadfacelevel1_sprite = value
		_queue_refresh()
@export var sadfacelevel2_sprite: Texture2D:
	set(value):
		sadfacelevel2_sprite = value
		_queue_refresh()
@export var sadfacelevel3_sprite: Texture2D:
	set(value):
		sadfacelevel3_sprite = value
		_queue_refresh()
@export var sadfacelevel4_sprite: Texture2D:
	set(value):
		sadfacelevel4_sprite = value
		_queue_refresh()
@export var smileface_sprite: Texture2D:
	set(value):
		smileface_sprite = value
		_queue_refresh()
@export var happyface_sprite: Texture2D:
	set(value):
		happyface_sprite = value
		_queue_refresh()
@export var angryface_sprite: Texture2D:
	set(value):
		angryface_sprite = value
		_queue_refresh()
@export var smugface_sprite: Texture2D:
	set(value):
		smugface_sprite = value
		_queue_refresh()
@export var smugface2_sprite: Texture2D:
	set(value):
		smugface2_sprite = value
		_queue_refresh()
@export var smugface3_sprite: Texture2D:
	set(value):
		smugface3_sprite = value
		_queue_refresh()
# New faces: fake smile (resting face once you give in), scared, skeptical and grumpy
# for dialogue, and dizzy or panicked when a round is failed.
@export var fakesmileface_sprite: Texture2D:
	set(value):
		fakesmileface_sprite = value
		_queue_refresh()
@export var scaredface_sprite: Texture2D:
	set(value):
		scaredface_sprite = value
		_queue_refresh()
@export var skepticalface_sprite: Texture2D:
	set(value):
		skepticalface_sprite = value
		_queue_refresh()
@export var grumpyface_sprite: Texture2D:
	set(value):
		grumpyface_sprite = value
		_queue_refresh()
@export var dizzyface_sprite: Texture2D:
	set(value):
		dizzyface_sprite = value
		_queue_refresh()
@export var panickedface_sprite: Texture2D:
	set(value):
		panickedface_sprite = value
		_queue_refresh()
# More faces: joyful or starstruck when a round is cleared, cheery for Friend, content in the
# together ending, frustrated for a late odd one out, bored for the group while they wait.
@export var joyfulface_sprite: Texture2D:
	set(value):
		joyfulface_sprite = value
		_queue_refresh()
@export var starstruckface_sprite: Texture2D:
	set(value):
		starstruckface_sprite = value
		_queue_refresh()
@export var cheeryface_sprite: Texture2D:
	set(value):
		cheeryface_sprite = value
		_queue_refresh()
@export var contentface_sprite: Texture2D:
	set(value):
		contentface_sprite = value
		_queue_refresh()
@export var frustratedface_sprite: Texture2D:
	set(value):
		frustratedface_sprite = value
		_queue_refresh()
@export var boredface_sprite: Texture2D:
	set(value):
		boredface_sprite = value
		_queue_refresh()
# Spare faces, not used by the story yet: ready for dialogue lines and the dev panel.
@export var grinface_sprite: Texture2D:
	set(value):
		grinface_sprite = value
		_queue_refresh()
@export var kissyface_sprite: Texture2D:
	set(value):
		kissyface_sprite = value
		_queue_refresh()
@export var puppyface_sprite: Texture2D:
	set(value):
		puppyface_sprite = value
		_queue_refresh()
@export var relaxedface_sprite: Texture2D:
	set(value):
		relaxedface_sprite = value
		_queue_refresh()
@export var smirkface_sprite: Texture2D:
	set(value):
		smirkface_sprite = value
		_queue_refresh()
# Sad faces, not used by the story yet: ready for dialogue lines and the dev panel.
@export var disappointedface_sprite: Texture2D:
	set(value):
		disappointedface_sprite = value
		_queue_refresh()
@export var lonelyface_sprite: Texture2D:
	set(value):
		lonelyface_sprite = value
		_queue_refresh()
@export var hurtface_sprite: Texture2D:
	set(value):
		hurtface_sprite = value
		_queue_refresh()
@export var guiltyface_sprite: Texture2D:
	set(value):
		guiltyface_sprite = value
		_queue_refresh()
@export var ashamedface_sprite: Texture2D:
	set(value):
		ashamedface_sprite = value
		_queue_refresh()
@export var defeatedface_sprite: Texture2D:
	set(value):
		defeatedface_sprite = value
		_queue_refresh()
@export var tearyface_sprite: Texture2D:
	set(value):
		tearyface_sprite = value
		_queue_refresh()
@export var sulkingface_sprite: Texture2D:
	set(value):
		sulkingface_sprite = value
		_queue_refresh()
@export var heartbrokenface_sprite: Texture2D:
	set(value):
		heartbrokenface_sprite = value
		_queue_refresh()
@export var left_outface_sprite: Texture2D:
	set(value):
		left_outface_sprite = value
		_queue_refresh()
@export var embarrassedface_sprite: Texture2D:
	set(value):
		embarrassedface_sprite = value
		_queue_refresh()
@export var sighingface_sprite: Texture2D:
	set(value):
		sighingface_sprite = value
		_queue_refresh()
@export var evilface_sprite: Texture2D:
	set(value):
		evilface_sprite = value
		_queue_refresh()
@export var wavehand_sprite: Texture2D:
	set(value):
		wavehand_sprite = value
		_queue_refresh()
@export var pointhand_sprite: Texture2D:
	set(value):
		pointhand_sprite = value
		_queue_refresh()
@export var peacehand_sprite: Texture2D:
	set(value):
		peacehand_sprite = value
		_queue_refresh()
@export var rocknrollhand_sprite: Texture2D:
	set(value):
		rocknrollhand_sprite = value
		_queue_refresh()
@export var thumbsuphand_sprite: Texture2D:
	set(value):
		thumbsuphand_sprite = value
		_queue_refresh()
@export var fisthand_sprite: Texture2D:
	set(value):
		fisthand_sprite = value
		_queue_refresh()

@export_group("Ally")
# The look this character switches to when they become the player's ally.
# Leave a slot empty to keep that texture as it is.
@export var ally_body_sprite: Texture2D
# Default (resting) face once they're an ally, so they stop looking hostile.
@export var ally_face_sprite: Texture2D
@export var ally_wavehand_sprite: Texture2D
@export var ally_pointhand_sprite: Texture2D
@export var ally_peacehand_sprite: Texture2D
@export var ally_rocknrollhand_sprite: Texture2D
@export var ally_thumbsuphand_sprite: Texture2D
@export var ally_fisthand_sprite: Texture2D

@export_group("Conform")
# The look this character switches to when they give in and become "one of us".
# Leave a slot empty to keep that texture as it is.
@export var conform_body_sprite: Texture2D
@export var conform_face_sprite: Texture2D
@export var conform_wavehand_sprite: Texture2D
@export var conform_pointhand_sprite: Texture2D
@export var conform_peacehand_sprite: Texture2D
@export var conform_rocknrollhand_sprite: Texture2D
@export var conform_thumbsuphand_sprite: Texture2D
@export var conform_fisthand_sprite: Texture2D
@export_group("")

@export_group("Recolour")
# Optional: a ShaderMaterial (shaders/player_recolor.tres) put on the body and hands, so set_look
# can turn the blue art into any colour. Only the player uses it.
@export var recolor_material: ShaderMaterial
@export_group("")

@export_group("Talking")
# Normal face -> its open-mouth version. While this character's line is typing out, the open
# version shows. A face with no open version here (or one already drawn open) stays as it is.
# The open versions are face_<name>_talk.png, made with tools/cut_talk_faces.py.
@export var talking_faces: Dictionary[Texture2D, Texture2D] = {}
@export_group("")

var is_ally: bool = false
# Dialogue turns this on while this character's line is typing out.
var _talking: bool = false

@export_enum("wave", "point", "peace", "rock", "thumbs_up", "fist") var hand_pose: String = "wave":
	set(value):
		hand_pose = value
		# Property tracks also invoke this setter when previewed in the editor.
		if is_inside_tree():
			_apply_hand_texture()

@export_enum("default", "happy", "angry", "smile", "sad_level_1", "sad_level_2", "sad_level_3", "sad_level_4", "smug", "smug_2", "smug_3", "evil", "fake_smile", "scared", "skeptical", "grumpy", "dizzy", "panicked", "joyful", "starstruck", "cheery", "content", "frustrated", "bored", "grin", "kissy", "puppy", "relaxed", "smirk", "disappointed", "lonely", "hurt", "guilty", "ashamed", "defeated", "teary", "sulking", "heartbroken", "left_out", "embarrassed", "sighing") var face_expression: String = "default":
	set(value):
		face_expression = value
		if is_inside_tree():
			_apply_face_texture()

# Coalesces Inspector edits into one refresh after all sibling nodes exist.
var _refresh_queued: bool = false
# The face used by "default" can change without replacing the normal face asset.
var default_face_expression: StringName = &"default"


func _ready() -> void:
	if recolor_material != null and not Engine.is_editor_hint():
		# Each game gets its own copy, so changes made while playing never stick to the saved material.
		recolor_material = recolor_material.duplicate()
	_refresh_appearance()


func _queue_refresh() -> void:
	# Export setters can run before the node or its siblings enter the tree.
	if not is_inside_tree() or _refresh_queued:
		return
	_refresh_queued = true
	_refresh_appearance.call_deferred()


func _refresh_appearance() -> void:
	_refresh_queued = false
	if not is_inside_tree():
		return
	_apply_texture(^"../Body", body_sprite)
	if recolor_material != null:
		for path in [^"../Body", ^"../Pointing/PointHand", ^"../LeftArmPivot/LeftHand", ^"../RightArmPivot/RightHand"]:
			var sprite := get_node_or_null(path) as Sprite2D
			if sprite != null:
				sprite.material = recolor_material
	_apply_face_texture()
	_apply_texture(^"../Pointing/PointHand", pointhand_sprite)
	_apply_hand_texture()


func set_hand_pose(pose: StringName) -> void:
	hand_pose = String(pose)


# Changes only the displayed expression; the normal face_sprite stays intact.
func set_face_expression(expression: StringName) -> void:
	face_expression = String(expression)


func set_default_face_expression(expression: StringName) -> void:
	# Active happy/shocked/dialogue expressions remain visible until they reset.
	default_face_expression = expression
	if is_inside_tree():
		_apply_face_texture()


# Every face this character has, by expression name (empty slots are left out).
# Used by the face code below and by the dev panel's face picker.
func face_textures() -> Dictionary:
	var all := _face_texture_slots()
	var filled := {}
	for key in all:
		if all[key] != null:
			filled[key] = all[key]
	return filled


func _apply_face_texture() -> void:
	# Every assigned face alternative is available to both dialogue and the editor.
	var textures := _face_texture_slots()
	var expression := String(default_face_expression) if face_expression == "default" else face_expression
	var texture: Texture2D = textures.get(expression)
	# Unassigned alternatives and unknown names keep the normal face visible.
	if texture == null:
		texture = face_sprite
	if _talking and talking_faces.has(texture):
		texture = talking_faces[texture]
	_apply_texture(^"../Face", texture)


# Opens or closes the mouth. Dialogue opens it when a line starts typing and closes it when the
# text is done, so the mouth just stays open while the character speaks.
func set_talking(talking: bool) -> void:
	_talking = talking
	if is_inside_tree():
		_apply_face_texture()


func _face_texture_slots() -> Dictionary:
	return {
		"default": face_sprite,
		"happy": happyface_sprite,
		"angry": angryface_sprite,
		"smile": smileface_sprite,
		"sad_level_1": sadfacelevel1_sprite,
		"sad_level_2": sadfacelevel2_sprite,
		"sad_level_3": sadfacelevel3_sprite,
		"sad_level_4": sadfacelevel4_sprite,
		"smug": smugface_sprite,
		"smug_2": smugface2_sprite,
		"smug_3": smugface3_sprite,
		"evil": evilface_sprite,
		"fake_smile": fakesmileface_sprite,
		"scared": scaredface_sprite,
		"skeptical": skepticalface_sprite,
		"grumpy": grumpyface_sprite,
		"dizzy": dizzyface_sprite,
		"panicked": panickedface_sprite,
		"joyful": joyfulface_sprite,
		"starstruck": starstruckface_sprite,
		"cheery": cheeryface_sprite,
		"content": contentface_sprite,
		"frustrated": frustratedface_sprite,
		"bored": boredface_sprite,
		"grin": grinface_sprite,
		"kissy": kissyface_sprite,
		"puppy": puppyface_sprite,
		"relaxed": relaxedface_sprite,
		"smirk": smirkface_sprite,
		"disappointed": disappointedface_sprite,
		"lonely": lonelyface_sprite,
		"hurt": hurtface_sprite,
		"guilty": guiltyface_sprite,
		"ashamed": ashamedface_sprite,
		"defeated": defeatedface_sprite,
		"teary": tearyface_sprite,
		"sulking": sulkingface_sprite,
		"heartbroken": heartbrokenface_sprite,
		"left_out": left_outface_sprite,
		"embarrassed": embarrassedface_sprite,
		"sighing": sighingface_sprite,
	}


# Both hands use the same pose texture, with their existing flips and rotations.
func _apply_hand_texture() -> void:
	var textures := {
		"wave": wavehand_sprite,
		"open": wavehand_sprite,
		"point": pointhand_sprite,
		"peace": peacehand_sprite,
		"rock": rocknrollhand_sprite,
		"thumbs_up": thumbsuphand_sprite,
		"fist": fisthand_sprite,
	}
	var texture: Texture2D = textures.get(hand_pose, wavehand_sprite)
	_apply_texture(^"../LeftArmPivot/LeftHand", texture)
	_apply_texture(^"../RightArmPivot/RightHand", texture)
	if hand_pose == "point":
		_apply_texture(^"../Pointing/PointHand", texture)


func _apply_texture(path: NodePath, texture: Texture2D) -> void:
	# Inspector setters may run while the scene is still being constructed.
	var sprite := get_node_or_null(path) as Sprite2D
	if sprite != null:
		sprite.texture = texture


# Where the Kenney body and hand art lives. Files are named like blue_body_circle.png and
# blue_hand_open.png, so a colour and a shape are enough to find them.
const SHAPES_FOLDER := "res://assets/Kenney_Shapes/PNG/Default/"


func set_look(colour: Color, shape: StringName) -> void:
	# The player's own pick from the YOU panel. The body and hands always use the blue art,
	# and the recolour shader turns them into the chosen colour. The face stays as it is.
	body_sprite = load(SHAPES_FOLDER + "blue_body_%s.png" % shape)
	wavehand_sprite = load(SHAPES_FOLDER + "blue_hand_open.png")
	pointhand_sprite = load(SHAPES_FOLDER + "blue_hand_point.png")
	peacehand_sprite = load(SHAPES_FOLDER + "blue_hand_peace.png")
	rocknrollhand_sprite = load(SHAPES_FOLDER + "blue_hand_rock.png")
	thumbsuphand_sprite = load(SHAPES_FOLDER + "blue_hand_thumb.png")
	fisthand_sprite = load(SHAPES_FOLDER + "blue_hand_closed.png")
	if recolor_material != null:
		recolor_material.set_shader_parameter(&"target_color", colour)
	# In the "one of us" ending you turn purple but keep the shape you picked.
	conform_body_sprite = load(SHAPES_FOLDER + "purple_body_%s.png" % shape)


func become_ally() -> void:
	# Swap to the Ally textures set in the Inspector, so the color shows whose side they're on.
	if is_ally:
		return
	is_ally = true
	if ally_body_sprite != null:
		body_sprite = ally_body_sprite
	if ally_face_sprite != null:
		face_sprite = ally_face_sprite
	if ally_wavehand_sprite != null:
		wavehand_sprite = ally_wavehand_sprite
	if ally_pointhand_sprite != null:
		pointhand_sprite = ally_pointhand_sprite
	if ally_peacehand_sprite != null:
		peacehand_sprite = ally_peacehand_sprite
	if ally_rocknrollhand_sprite != null:
		rocknrollhand_sprite = ally_rocknrollhand_sprite
	if ally_thumbsuphand_sprite != null:
		thumbsuphand_sprite = ally_thumbsuphand_sprite
	if ally_fisthand_sprite != null:
		fisthand_sprite = ally_fisthand_sprite


func become_conformed() -> void:
	# Swap to the Conform textures set in the Inspector.
	if conform_body_sprite != null:
		body_sprite = conform_body_sprite
	if conform_face_sprite != null:
		face_sprite = conform_face_sprite
	if conform_wavehand_sprite != null:
		wavehand_sprite = conform_wavehand_sprite
	if conform_pointhand_sprite != null:
		pointhand_sprite = conform_pointhand_sprite
	if conform_peacehand_sprite != null:
		peacehand_sprite = conform_peacehand_sprite
	if conform_rocknrollhand_sprite != null:
		rocknrollhand_sprite = conform_rocknrollhand_sprite
	if conform_thumbsuphand_sprite != null:
		thumbsuphand_sprite = conform_thumbsuphand_sprite
	if conform_fisthand_sprite != null:
		fisthand_sprite = conform_fisthand_sprite
	# The Conform art is already purple, so the recolour shader steps aside.
	if recolor_material != null:
		recolor_material.set_shader_parameter(&"active", false)
	set_default_face_expression(&"default")
