@tool
class_name NpcInfo
extends Resource

# One NPC at the table. Add, remove or change them in Main.tscn: click the Group node, then the Npcs list.
# Their seat is picked by the code, so there is nothing to place by hand.

# Used when the game talks about them, like "Bea was voted out."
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

const GROUP_COLOUR := Color(0.553, 0.367, 0.861)


func has_own_colour() -> bool:
	return not colour.is_equal_approx(GROUP_COLOUR)
