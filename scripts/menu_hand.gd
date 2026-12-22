extends Sprite2D

# Your pointing hand, drawn again on top of the menu. The real hand belongs to the player, who is drawn
# under all the buttons, so without this it looked like it went underneath them.

@onready var hand: Sprite2D = $"../../Player/Pointing/PointHand"
@onready var menu: Control = $"../Menu"


func _ready() -> void:
	# After the player and the camera have moved, so both hands are in the same place.
	process_priority = 100


func _process(_delta: float) -> void:
	visible = menu.is_visible_in_tree() and hand.is_visible_in_tree()
	if not visible:
		return
	texture = hand.texture
	material = hand.material
	offset = hand.offset
	flip_h = hand.flip_h
	flip_v = hand.flip_v
	modulate = hand.modulate
	self_modulate = hand.self_modulate
	global_transform = hand.get_global_transform_with_canvas()
