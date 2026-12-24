extends Control

# The group photo at the end of Chapter 4: a polaroid of everyone still at the table.
# Anyone voted out on the way was torn off: their piece lies apart, crooked and faded.
# Layout and colours live in Main.tscn under Screen/GroupPhoto; this script only fills in the people.

@export_range(0.1, 3.0, 0.1) var fade_in_time: float = 0.8
# How long the photo stays up before the ending carries on.
@export_range(0.5, 10.0, 0.5) var show_time: float = 4.0
# How big each person is in the photo, in pixels.
@export var person_size: Vector2 = Vector2(84, 84)
# With more people than this they stand in two rows.
@export_range(1, 12, 1) var one_row: int = 4
@export var torn_tint: Color = Color(0.72, 0.72, 0.75, 1.0)

@onready var people: VBoxContainer = %PhotoPeople
@onready var back_row: HBoxContainer = %PhotoPeople/BackRow
@onready var front_row: HBoxContainer = %PhotoPeople/FrontRow
@onready var torn_piece: Control = %TornPiece
@onready var torn_people: HBoxContainer = %TornPeople


func _ready() -> void:
	hide()


# Shows the photo. `group` are the people in it, `gone` the ones torn off. Waits until it is done.
func take(group: Array, gone: Array) -> void:
	for child in back_row.get_children() + front_row.get_children() + torn_people.get_children():
		child.queue_free()
	# The front row has you in the middle, and the others stand behind it.
	var in_front := group.size() if group.size() <= one_row else ceili(group.size() / 2.0)
	var front := group.slice(0, in_front)
	if front.size() > 1:
		front.insert(front.size() / 2, front.pop_front())
	back_row.visible = group.size() > in_front
	# Everyone squeezes in: smaller when there are more people than fit.
	var rows := 2.0 if back_row.visible else 1.0
	var gap := float(front_row.get_theme_constant(&"separation"))
	var row_gap := float(people.get_theme_constant(&"separation"))
	var fit := minf(person_size.x, minf((people.size.x + gap) / maxf(in_front, 1.0) - gap, (people.size.y + row_gap) / rows - row_gap))
	for character in group.slice(in_front):
		back_row.add_child(_snapshot(character, Vector2(fit, fit)))
	for character in front:
		front_row.add_child(_snapshot(character, Vector2(fit, fit)))
	# The torn piece is as wide as the people torn off.
	torn_piece.size.x = 72.0 + 54.0 * maxf(gone.size() - 1, 0.0)
	torn_piece.get_node("TornPicture").size.x = torn_piece.size.x - 12.0
	for character in gone:
		torn_people.add_child(_snapshot(character, Vector2(52, 52)))
	torn_piece.visible = not gone.is_empty()
	torn_piece.modulate = torn_tint
	modulate.a = 0.0
	show()
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 1.0, fade_in_time)
	await tween.finished
	GlobalAudio.playSound(GlobalAudio.ROUND_CLEAR, false, -10.0)
	await get_tree().create_timer(show_time).timeout


func put_away() -> void:
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, fade_in_time)
	await tween.finished
	hide()


# A small copy of one character: their body (in their colour) and the face they have right now.
func _snapshot(character: Node2D, box_size: Vector2) -> Control:
	var box := Control.new()
	box.custom_minimum_size = box_size
	# Keep each person square in the row, so hats line up with heads.
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part in ["Body", "Face"]:
		var sprite := character.get_node_or_null(part) as Sprite2D
		if sprite == null:
			continue
		var picture := TextureRect.new()
		picture.texture = character.get_node("FaceSprites").photo_face() if part == "Face" else sprite.texture
		picture.material = sprite.material
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		picture.set_anchors_preset(Control.PRESET_FULL_RECT)
		if part == "Face":
			# The face sits a little low and smaller, as on the real body.
			picture.offset_left = box_size.x * 0.12
			picture.offset_right = -box_size.x * 0.12
			picture.offset_top = box_size.y * 0.2
			picture.offset_bottom = -box_size.y * 0.06
		box.add_child(picture)
	var pattern := character.get_node_or_null("Body/ShadowEdge/Pattern") as Sprite2D
	if pattern != null and pattern.is_visible_in_tree() and pattern.texture != null:
		var body_with_pattern := box.get_child(0) as Control
		body_with_pattern.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
		var skin := TextureRect.new()
		skin.texture = pattern.texture
		skin.material = pattern.material
		skin.modulate = pattern.self_modulate
		skin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		skin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		skin.set_anchors_preset(Control.PRESET_FULL_RECT)
		body_with_pattern.add_child(skin)
	var accessory := character.get_node_or_null("Accessory") as Accessory
	if accessory != null and accessory.visible:
		var body_picture := box.get_child(0) as Control
		# The body cuts the shadow off at its edge, as in the game.
		body_picture.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
		if accessory.shadow != null:
			var shadow := _worn(accessory, accessory.shadow.texture, box_size, accessory.shadow_drop)
			shadow.modulate = accessory.shadow.modulate
			body_picture.add_child(shadow)
		var behind := _worn(accessory, accessory.back.texture, box_size)
		box.add_child(behind)
		box.move_child(behind, 0)
		box.add_child(_worn(accessory, accessory.texture, box_size))
	return box


# One piece of what they wear, in the same spot as in the game.
func _worn(accessory: Accessory, art: Texture2D, box_size: Vector2, drop: float = 0.0) -> TextureRect:
	var picture := TextureRect.new()
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if art == null:
		return picture
	picture.texture = art
	picture.material = accessory.material
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var scale_to_box := box_size.x / 80.0
	picture.size = art.get_size() * accessory.scale * scale_to_box
	picture.position = box_size * 0.5 + (accessory.rest_position - Vector2(0, 3 - drop)) * scale_to_box - picture.size * 0.5
	picture.pivot_offset = picture.size * 0.5
	picture.rotation_degrees = accessory.rest_tilt
	return picture
