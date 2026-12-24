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
@export var sillyface_sprite: Texture2D:
	set(value):
		sillyface_sprite = value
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
# The newer hands (finger heart, OK, shaka, in-between hands...) are not slots above: they are
# loaded from res://assets/hands/<hand colour>/hand_<pose>.png. Pick this character's colour.
@export_enum("blue", "purple", "yellow") var hand_colour: String = "blue":
	set(value):
		hand_colour = value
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
# "same" keeps the hand colour it had before.
@export_enum("same", "blue", "purple", "yellow") var ally_hand_colour: String = "same"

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
# "same" keeps the hand colour it had before.
@export_enum("same", "blue", "purple", "yellow") var conform_hand_colour: String = "same"
@export_group("")

@export_group("Recolour")
# Optional: a ShaderMaterial (shaders/player_recolor.tres) put on the body and hands, so set_look
# can turn the blue art into any colour. Only the player uses it.
@export var recolor_material: ShaderMaterial
# Seconds the body and hands take to fade to the new colour when this character becomes an ally
# or becomes one of them. 0 switches at once.
@export_range(0.0, 5.0, 0.1) var colour_change_duration: float = 1.2
# The face shown while the colour changes. The new face opens near the end of the fade.
@export var colour_change_face: StringName = &"content"
@export_group("")

@export_group("Talking")
# Normal face -> its open-mouth version. While this character's line is typing out, the open
# version shows. A face with no open version here (or one already drawn open) stays as it is.
# The open versions are face_<name>_talk.png, made with tools/cut_talk_faces.py.
@export var talking_faces: Dictionary[Texture2D, Texture2D] = {}
# How much the body bobs up and down while they talk (0 turns it off), and how many times a second.
@export_range(0.0, 0.2, 0.005) var talk_bob: float = 0.03
@export_range(0.5, 10.0, 0.1) var talk_bobs_per_second: float = 3.4
@export_group("")

@export_group("Alive")
# Everyone blinks, each at their own time: at least x and at most y seconds apart. And how long the eyes stay shut.
# The shut eyes are pictures in assets/faces/blinks, made with tools/make_blinks.py.
@export var blink_every: Vector2 = Vector2(2.4, 6.5)
@export_range(0.02, 0.5, 0.01) var blink_time: float = 0.11
# How far the face turns to whoever is talking, in pixels, and how fast.
@export_range(0.0, 12.0, 0.5) var look_distance: float = 4.0
@export_range(1.0, 30.0, 0.5) var look_speed: float = 7.0
@export_group("")

var is_ally: bool = false
# Dialogue turns this on while this character's line is typing out.
var _talking: bool = false

# The last ones come from assets/hands/ (see Hand Colour).
@export_enum("wave", "point", "peace", "rock", "thumbs_up", "fist", "finger_heart", "heart_half", "ok", "shaka", "crossed", "half_closed", "finger_heart_before", "two_up", "thumb_half", "point_half") var hand_pose: String = "wave":
	set(value):
		hand_pose = value
		# Property tracks also invoke this setter when previewed in the editor.
		if is_inside_tree():
			_apply_hand_texture()

@export_enum("default", "happy", "angry", "smile", "sad_level_1", "sad_level_2", "sad_level_3", "sad_level_4", "smug", "smug_2", "smug_3", "evil", "fake_smile", "scared", "skeptical", "grumpy", "dizzy", "panicked", "joyful", "starstruck", "cheery", "content", "frustrated", "bored", "grin", "kissy", "puppy", "relaxed", "smirk", "disappointed", "lonely", "hurt", "guilty", "ashamed", "defeated", "teary", "sulking", "heartbroken", "left_out", "silly", "sighing") var face_expression: String = "default":
	set(value):
		face_expression = value
		if is_inside_tree():
			_apply_face_texture()

# For one-handed gestures: what the other (Right) hand does. "same" copies Hand Pose.
@export_enum("same", "wave", "fist", "half_closed", "two_up", "peace", "rock", "finger_heart_before", "finger_heart", "shaka") var other_hand_pose: String = "same":
	set(value):
		other_hand_pose = value
		if is_inside_tree():
			_apply_hand_texture()

# A face that belongs to a gesture (Crossed shuts its eyes). Animations set it, and it only shows
# while the character has their normal face, so happy, mistake, dialogue and sad story faces win.
@export var gesture_face: String = "none":
	set(value):
		gesture_face = value
		if is_inside_tree():
			_apply_face_texture()

# How much a gesture stretches the body and face (1, 1 is not at all). Animations set it: Raise
# stretches up, Clap squashes down. It multiplies their own size, so the Leader stays bigger.
@export var body_stretch: Vector2 = Vector2.ONE:
	set(value):
		if value.x <= 0.0 or value.y <= 0.0:
			return
		_stretch_sprites(value / body_stretch)
		body_stretch = value

# The same, for small bounces that have nothing to do with a gesture (see squash_to and spring).
var bounce_stretch: Vector2 = Vector2.ONE:
	set(value):
		if value.x <= 0.0 or value.y <= 0.0:
			return
		_stretch_sprites(value / bounce_stretch)
		bounce_stretch = value


func _stretch_sprites(amount: Vector2) -> void:
	if not is_inside_tree():
		return
	for path in [^"../Body", ^"../Face"]:
		var sprite := get_node_or_null(path) as Sprite2D
		if sprite != null:
			sprite.scale *= amount


# How much the body is stretched in total. Whatever they wear goes along with it.
func total_stretch() -> Vector2:
	return body_stretch * bounce_stretch

# Coalesces Inspector edits into one refresh after all sibling nodes exist.
var _refresh_queued: bool = false
# The face used by "default" can change without replacing the normal face asset.
var default_face_expression: StringName = &"default"


func _ready() -> void:
	if recolor_material != null and not Engine.is_editor_hint():
		# Each game gets its own copy, so changes made while playing never stick to the saved material.
		recolor_material = recolor_material.duplicate()
	_refresh_appearance()
	# Copies for pictures (the bar's icons, photos) keep still.
	var alive := not Engine.is_editor_hint() and not get_viewport() is SubViewport
	set_process(alive)
	if alive:
		add_to_group(&"faces")
		_until_blink = randf_range(0.5, blink_every.y)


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
	# It cuts the skin pattern and the shadow of what they wear off at the edge of the body.
	_apply_texture(^"../Body/ShadowEdge", body_sprite)
	if _change_material != null:
		_set_material(_change_material)
	elif recolor_material != null:
		_set_material(recolor_material)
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
	if _changing_sides and textures.get(String(colour_change_face)) != null and not _talking:
		expression = String(colour_change_face)
	elif expression == "default" and gesture_face != "none" and not _talking:
		expression = gesture_face
	var texture: Texture2D = textures.get(expression)
	# Unassigned alternatives and unknown names keep the normal face visible.
	if texture == null:
		texture = face_sprite
	if _talking and talking_faces.has(texture):
		texture = talking_faces[texture]
	_open_face = texture
	if _eyes_shut:
		var shut := _shut_eyes(texture)
		if shut != null:
			texture = shut
	_apply_texture(^"../Face", texture)


# Opens or closes the mouth. Dialogue opens it when a line starts typing and closes it when the
# text is done, so the mouth just stays open while the character speaks.
func set_talking(talking: bool) -> void:
	_talking = talking
	_talk_clock = 0.0
	if not talking and _bounce_tween == null:
		bounce_stretch = Vector2.ONE
	if is_inside_tree():
		_apply_face_texture()


# --- Small signs of life: blinking, looking at whoever talks, bobbing and bouncing ---

const BLINKS_FOLDER := "res://assets/faces/blinks/"
static var _blink_cache: Dictionary = {}
var _until_blink: float = 3.0
var _eyes_shut: bool = false
var _open_face: Texture2D
var _talk_clock: float = 0.0
var _bounce_tween: Tween
# Who they look at (null looks straight ahead), and how far the face has moved for it, in pixels.
var _looks_at: Node2D
var look_offset: Vector2 = Vector2.ZERO


# The same face with its eyes shut, or null when it has none (some faces have no open eyes).
func _shut_eyes(texture: Texture2D) -> Texture2D:
	if texture == null:
		return null
	if not _blink_cache.has(texture):
		var file := texture.resource_path.get_file()
		var path := BLINKS_FOLDER + ("lashes/" if "/lashes/" in texture.resource_path else "") + file
		_blink_cache[texture] = load(path) if ResourceLoader.exists(path) else null
	return _blink_cache[texture]


# The face on show with its eyes open, so nobody blinks on a photo.
func photo_face() -> Texture2D:
	return _open_face


func _process(delta: float) -> void:
	_until_blink -= delta
	if _until_blink <= 0.0:
		_eyes_shut = not _eyes_shut
		_until_blink = blink_time if _eyes_shut else randf_range(blink_every.x, blink_every.y)
		_apply_face_texture()
	_turn_face(delta)
	if _talking and talk_bob > 0.0 and _bounce_tween == null and not GlobalAudio.reduce_motion:
		_talk_clock += delta
		var up := sin(_talk_clock * talk_bobs_per_second * TAU)
		bounce_stretch = Vector2(1.0 - talk_bob * 0.6 * up, 1.0 + talk_bob * up)


# Dialogue calls this on everyone when somebody starts to talk, and with null when they are done.
func look_at_character(character: Node2D) -> void:
	_looks_at = null if character == get_parent() else character


func _turn_face(delta: float) -> void:
	var goal := Vector2.ZERO
	var me := get_parent() as Node2D
	if is_instance_valid(_looks_at) and me != null:
		goal = me.to_local(_looks_at.global_position).normalized() * look_distance
	if look_offset.is_equal_approx(goal):
		return
	look_offset = look_offset.lerp(goal, 1.0 - exp(-look_speed * delta))
	if look_offset.distance_to(goal) < 0.05:
		look_offset = goal
	var face := get_node_or_null(^"../Face") as Sprite2D
	if face != null:
		# Offset is counted in the picture's own pixels.
		face.offset = (look_offset / face.scale).rotated(-face.rotation)


# Squashes the body and keeps it that way: x is the width and y the height. Nothing happens with "Less flashing" on.
func squash_to(size: Vector2, seconds: float) -> void:
	if GlobalAudio.reduce_motion:
		return
	_new_bounce().tween_property(self, "bounce_stretch", size, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


# Springs from this size back to normal.
func spring(from: Vector2, seconds: float = 0.45) -> void:
	if GlobalAudio.reduce_motion:
		_new_bounce().tween_property(self, "bounce_stretch", Vector2.ONE, 0.1)
	else:
		bounce_stretch = from
		_new_bounce().tween_property(self, "bounce_stretch", Vector2.ONE, seconds).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_bounce_tween.tween_callback(func() -> void: _bounce_tween = null)


func _new_bounce() -> Tween:
	if _bounce_tween != null and _bounce_tween.is_valid():
		_bounce_tween.kill()
	_bounce_tween = create_tween()
	return _bounce_tween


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
		"silly": sillyface_sprite,
		"sighing": sighingface_sprite,
	}


# Both hands use the same pose texture, unless Other Hand Pose gives the Right hand its own.
func _apply_hand_texture() -> void:
	var texture := _hand_texture(hand_pose)
	_apply_texture(^"../LeftArmPivot/LeftHand", texture)
	_apply_texture(^"../RightArmPivot/RightHand", texture if other_hand_pose == "same" else _hand_texture(other_hand_pose))
	if hand_pose == "point":
		_apply_texture(^"../Pointing/PointHand", texture)


func _hand_texture(pose: String) -> Texture2D:
	var textures := {
		"wave": wavehand_sprite,
		"open": wavehand_sprite,
		"point": pointhand_sprite,
		"peace": peacehand_sprite,
		"rock": rocknrollhand_sprite,
		"thumbs_up": thumbsuphand_sprite,
		"fist": fisthand_sprite,
	}
	var texture: Texture2D = textures.get(pose, null)
	if texture == null:
		texture = _new_hand(pose)
	if texture == null:
		texture = wavehand_sprite
	return texture


const NEW_HANDS_FOLDER := "res://assets/hands/"
static var _new_hand_cache: Dictionary = {}


func _new_hand(pose: String) -> Texture2D:
	# assets/hands/<colour>/hand_<pose>.png, loaded once and shared by everyone.
	var path := NEW_HANDS_FOLDER + "%s/hand_%s.png" % [hand_colour, pose]
	if not _new_hand_cache.has(path):
		_new_hand_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _new_hand_cache[path]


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
	hand_colour = "blue"
	if recolor_material != null:
		recolor_material.set_shader_parameter(&"target_color", colour)
	# In the "one of us" ending you turn purple but keep the shape you picked.
	conform_body_sprite = load(SHAPES_FOLDER + "purple_body_%s.png" % shape)


# --- Somebody you know: their own colour, shape, skin pattern and accessory ---

# True once they show who they are. They keep that look, whichever side they are on.
var shows_own_look: bool = false


# seconds is how long their colour takes to come out (0 is at once).
func show_own_look(info: NpcInfo, seconds: float = 0.0) -> void:
	shows_own_look = true
	var old_average: Vector3 = ART_COLOURS[hand_colour][0]
	if _change_material != null:
		# They were still changing sides.
		_change_material = null
		_changing_sides = false
	recolor_material = ShaderMaterial.new()
	recolor_material.shader = RECOLOUR_SHADER
	recolor_material.set_shader_parameter(&"grey", grey)
	set_look(info.own_colour, StringName(info.own_shape))
	_refresh_appearance()
	var pattern := get_node_or_null(^"../Body/ShadowEdge/Pattern") as Sprite2D
	if pattern != null:
		pattern.get_parent().show()
		pattern.texture = info.skin_pattern
		pattern.self_modulate = info.pattern_colour
	var accessory := get_node_or_null(^"../Accessory") as Accessory
	if accessory != null:
		accessory.wear(StringName(info.wears))
	if seconds > 0.0:
		var tween := create_tween().set_parallel()
		var old := Color(old_average.x, old_average.y, old_average.z)
		tween.tween_method(func(share: float) -> void:
			# Around the colour wheel, so it never turns grey on the way.
			recolor_material.set_shader_parameter(&"target_color", Color.from_hsv(
					fposmod(lerp_angle(old.h * TAU, info.own_colour.h * TAU, share) / TAU, 1.0),
					lerpf(old.s, info.own_colour.s, share), lerpf(old.v, info.own_colour.v, share)))
		, 0.0, 1.0, seconds)
		if pattern != null:
			pattern.self_modulate.a = 0.0
			tween.tween_property(pattern, "self_modulate:a", info.pattern_colour.a, seconds)


# What they wear and their skin pattern lose their colour together with them.
var _worn_grey: ShaderMaterial


func _grey_what_they_wear(amount: float) -> void:
	if _worn_grey == null:
		if amount <= 0.0:
			return
		_worn_grey = ShaderMaterial.new()
		_worn_grey.shader = RECOLOUR_SHADER
		_worn_grey.set_shader_parameter(&"active", false)
		var accessory := get_node_or_null(^"../Accessory") as Accessory
		if accessory != null:
			accessory.set_grey_material(_worn_grey)
		var pattern := get_node_or_null(^"../Body/ShadowEdge/Pattern") as Sprite2D
		if pattern != null:
			pattern.material = _worn_grey
	_worn_grey.set_shader_parameter(&"grey", amount)


const RECOLOUR_SHADER := preload("res://shaders/player_recolor.gdshader")
const COLOUR_CHANGE_SHADER := preload("res://shaders/colour_change.gdshader")
# Each set of Kenney art: its average colour, and how far its light and shadow go from that.
const ART_COLOURS := {
	"blue": [Vector3(0.456, 0.566, 0.917), Vector3(0.028, 0.069, 0.004)],
	"purple": [Vector3(0.553, 0.367, 0.861), Vector3(0.082, 0.062, 0.048)],
	"yellow": [Vector3(0.983, 0.726, 0.234), Vector3(0.009, 0.055, 0.088)],
}
# Only set while the colour is changing.
var _change_material: ShaderMaterial
var _changing_sides: bool = false
# How grey the body and hands are: 0 is their own colour, 1 is no colour left (see fade_to_grey).
var grey: float = 0.0:
	set(value):
		grey = value
		if recolor_material == null and value > 0.0:
			# Characters without their own colour get a material that only does the grey.
			recolor_material = ShaderMaterial.new()
			recolor_material.shader = RECOLOUR_SHADER
			recolor_material.set_shader_parameter(&"active", false)
			_set_material(recolor_material)
		if recolor_material != null:
			recolor_material.set_shader_parameter(&"grey", value)
		if is_inside_tree():
			_grey_what_they_wear(value)
var _grey_tween: Tween


# The voted-out lose all their colour, and get it back when they are welcomed back.
func fade_to_grey(amount: float, duration: float) -> void:
	if _grey_tween != null and _grey_tween.is_valid():
		_grey_tween.kill()
	# The outline around someone you point at makes room for the colour change.
	_set_material(current_material())
	_grey_tween = create_tween()
	_grey_tween.tween_property(self, "grey", amount, duration)


# What the body and hands should be drawn with right now (Selection puts it back after the outline).
func current_material() -> Material:
	return _change_material if _change_material != null else recolor_material


func _set_material(new_material: Material) -> void:
	for path in [^"../Body", ^"../Pointing/PointHand", ^"../LeftArmPivot/LeftHand", ^"../RightArmPivot/RightHand"]:
		var sprite := get_node_or_null(path) as Sprite2D
		if sprite != null:
			sprite.material = new_material


# The new art is already in place; it starts out looking like the old colour and fades to its own.
func _fade_colour_from(old_hand_colour: String) -> void:
	if colour_change_duration <= 0.0 or not is_inside_tree():
		return
	_change_material = ShaderMaterial.new()
	_change_material.shader = COLOUR_CHANGE_SHADER
	_change_material.set_shader_parameter(&"old_average", ART_COLOURS[old_hand_colour][0])
	_change_material.set_shader_parameter(&"old_shading", ART_COLOURS[old_hand_colour][1])
	_change_material.set_shader_parameter(&"new_average", ART_COLOURS[hand_colour][0])
	_change_material.set_shader_parameter(&"new_shading", ART_COLOURS[hand_colour][1])
	if recolor_material != null:
		# The player's old colour is the blue art turned into the colour they picked.
		_change_material.set_shader_parameter(&"recolour", recolor_material.get_shader_parameter(&"active") != false or old_hand_colour == "blue")
		var base = recolor_material.get_shader_parameter(&"base_color")
		if base != null:
			_change_material.set_shader_parameter(&"base_color", base)
		_change_material.set_shader_parameter(&"target_color", recolor_material.get_shader_parameter(&"target_color"))
	_change_material.set_shader_parameter(&"progress", 0.0)
	_changing_sides = true
	# Swap the art and the material in the same frame, so the new colour never flashes.
	_refresh_appearance()
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_change_material, "shader_parameter/progress", 1.0, colour_change_duration)
	# Open the eyes on the new face when the new colour is almost there.
	tween.parallel().tween_callback(func() -> void:
		_changing_sides = false
		_apply_face_texture()).set_delay(colour_change_duration * 0.8)
	tween.tween_callback(func() -> void:
		_change_material = null
		_set_material(recolor_material))


func become_ally() -> void:
	# Swap to the Ally textures set in the Inspector, so the color shows whose side they're on.
	if is_ally:
		return
	is_ally = true
	if shows_own_look:
		# Somebody you know keeps their own colour. Only their face shows that they are with you.
		if ally_face_sprite != null:
			face_sprite = ally_face_sprite
		spring(Vector2(0.85, 1.16), 0.6)
		return
	var old_hand_colour := hand_colour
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
	if ally_hand_colour != "same":
		hand_colour = ally_hand_colour
	_fade_colour_from(old_hand_colour)
	# The Ally art already has its colour, so an NPC's own colour steps aside.
	if recolor_material != null:
		recolor_material.set_shader_parameter(&"active", false)


func become_conformed() -> void:
	# Swap to the Conform textures set in the Inspector.
	var old_hand_colour := hand_colour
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
	if conform_hand_colour != "same":
		hand_colour = conform_hand_colour
	# The Conform art is already purple, so the recolour shader steps aside.
	if recolor_material != null:
		recolor_material.set_shader_parameter(&"active", false)
	set_default_face_expression(&"default")
	_fade_colour_from(old_hand_colour)
