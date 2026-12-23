@tool
extends Node2D

# The ring around whoever you are pointing at while the group watches you. It fills up while you hold the
# mouse, and once it's full you have pointed. Choice (under RoundController) moves and fills it.
# Change its look here in the Inspector.

# How full it is: 0 is empty and 1 is all the way around.
@export_range(0.0, 1.0, 0.01) var filled: float = 0.0:
	set(value):
		filled = value
		queue_redraw()
@export_range(10.0, 200.0, 1.0) var radius: float = 70.0:
	set(value):
		radius = value
		queue_redraw()
@export_range(1.0, 30.0, 0.5) var width: float = 8.0:
	set(value):
		width = value
		queue_redraw()
@export var color: Color = Color("ff4d4d"):
	set(value):
		color = value
		queue_redraw()
@export var empty_color: Color = Color(1, 1, 1, 0.6):
	set(value):
		empty_color = value
		queue_redraw()


func _draw() -> void:
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 72, empty_color, width, true)
	if filled > 0.0:
		# It starts at the top, like a clock.
		draw_arc(Vector2.ZERO, radius, -PI / 2.0, -PI / 2.0 + TAU * filled, 72, color, width, true)
