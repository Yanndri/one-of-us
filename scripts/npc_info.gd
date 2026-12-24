@tool
class_name NpcInfo
extends Resource

# One NPC at the table. Add, remove or change them in Main.tscn: click the Group node, then the Npcs list.
# Their seat is picked by the code, so there is nothing to place by hand.
# To see here in the editor what everyone looks like once you know them, tick Show Everyone Known on Group.

# Used when the game talks about them, like "Bea was voted out." Nobody's name shows before you know them.
@export var npc_name: String = "New kid":
	set(value):
		npc_name = value
		emit_changed()
# The rhombus is the Leader's shape, so it is left out on purpose.
@export_enum("circle", "square", "squircle", "hexagon", "heart", "egg", "star", "triangle") var shape: String = "square":
	set(value):
		shape = value
		emit_changed()
# Purple is the group's colour. Anything else makes this one stand out.
@export var colour: Color = GROUP_COLOUR:
	set(value):
		colour = value
		emit_changed()
# How high their voice is: 1 is normal, bigger is higher.
@export_range(0.5, 2.0, 0.05) var voice: float = 1.0

# Who they really are. It comes out when you sat with them, and the game remembers it.
@export_group("Once you know them")
@export_enum("circle", "square", "squircle", "hexagon", "heart", "egg", "star", "triangle") var own_shape: String = "circle":
	set(value):
		own_shape = value
		emit_changed()
@export var own_colour: Color = Color("5f9df0"):
	set(value):
		own_colour = value
		emit_changed()
# One of the accessories from the YOU page.
@export_enum("none", "party_hat", "flower", "crown", "mask", "raincloud", "headphones", "sunglasses", "star", "salakot", "sampaguita", "parol", "bow", "beanie", "halo", "sprout", "plaster") var wears: String = "none":
	set(value):
		wears = value
		emit_changed()
# A picture from assets/patterns, and its colour. The more see-through, the softer it looks.
@export var skin_pattern: Texture2D:
	set(value):
		skin_pattern = value
		emit_changed()
@export var pattern_colour: Color = Color(1, 1, 1, 0.3):
	set(value):
		pattern_colour = value
		emit_changed()

const GROUP_COLOUR := Color(0.553, 0.367, 0.861)


func has_own_colour() -> bool:
	return not colour.is_equal_approx(GROUP_COLOUR)
