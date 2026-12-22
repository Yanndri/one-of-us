extends Control

# The group photo at the end of Chapter 4: a polaroid of everyone still at the table.
# Anyone voted out on the way was torn off: their piece lies apart, crooked and faded.
# Layout and colours live in Main.tscn under Control/GroupPhoto; this script only fills in the people.

@export_range(0.1, 3.0, 0.1) var fade_in_time: float = 0.8
# How long the photo stays up before the ending carries on.
@export_range(0.5, 10.0, 0.5) var show_time: float = 4.0
# How big each person is in the photo, in pixels.
@export var person_size: Vector2 = Vector2(58, 58)
@export var torn_tint: Color = Color(0.72, 0.72, 0.75, 1.0)

@onready var people: HBoxContainer = %PhotoPeople
@onready var torn_piece: Control = %TornPiece
@onready var torn_people: HBoxContainer = %TornPeople


func _ready() -> void:
	hide()


# Shows the photo. `group` are the people in it, `gone` the ones torn off. Waits until it is done.
func take(group: Array, gone: Array) -> void:
	for child in people.get_children() + torn_people.get_children():
		child.queue_free()
	# Everyone squeezes in: smaller when there are more people than fit.
	var fit := minf(person_size.x, (people.get_parent() as Control).size.x / maxf(group.size(), 1.0) + 2.0)
	for character in group:
		people.add_child(_snapshot(character, Vector2(fit, fit)))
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
		picture.texture = sprite.texture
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
	var accessory := character.get_node_or_null("Accessory") as Sprite2D
	if accessory != null and accessory.visible and accessory.texture != null:
		var hat := TextureRect.new()
		hat.texture = accessory.texture
		hat.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hat.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		var scale_to_box := box_size.x / 80.0
		var hat_size := accessory.texture.get_size() * accessory.scale * scale_to_box
		hat.size = hat_size
		hat.position = box_size * 0.5 + (accessory.position - Vector2(0, 3)) * scale_to_box - hat_size * 0.5
		hat.rotation_degrees = accessory.rotation_degrees
		hat.pivot_offset = hat_size * 0.5
		box.add_child(hat)
	return box
