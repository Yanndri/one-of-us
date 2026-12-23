@tool
extends Node2D

# The soft cloud around what you are thinking, with small circles going to your head.
# Dialogue shows it instead of the speech bubble. Change its size and look here in the Inspector.

@export var size: Vector2 = Vector2(320, 158):
	set(value):
		size = value
		queue_redraw()
@export var color: Color = Color(0.92, 0.95, 1.0):
	set(value):
		color = value
		queue_redraw()
@export_group("Puffs")
@export_range(5, 30, 1) var puffs: int = 14:
	set(value):
		puffs = value
		queue_redraw()
@export_range(5.0, 80.0, 1.0) var puff_size: float = 32.0:
	set(value):
		puff_size = value
		queue_redraw()
@export_group("Small circles")
# From the cloud to the head.
@export var circle_sizes: Array[float] = [11.0, 7.5, 5.0]:
	set(value):
		circle_sizes = value
		queue_redraw()
# They stop this far from the middle of the person, to the side (where the hands are) and up or down.
@export var person_size: Vector2 = Vector2(96, 52)
# Where they go while nobody is thinking, so you can see them in the editor.
@export var preview_spot: Vector2 = Vector2(0, -175):
	set(value):
		preview_spot = value
		queue_redraw()

# Who is thinking.
var target: Node2D


func _process(_delta: float) -> void:
	# The person or the camera may be moving.
	if is_visible_in_tree() and is_instance_valid(target):
		queue_redraw()


func _draw() -> void:
	# The puffs stick out a bit past the middle part.
	var half := (size * 0.5 - Vector2.ONE * puff_size * 0.8).max(Vector2.ONE * 8.0)
	var middle := PackedVector2Array()
	for step in 48:
		var angle := TAU * step / 48.0
		middle.append(Vector2(cos(angle) * (half.x + puff_size * 0.45), sin(angle) * (half.y + puff_size * 0.45)))
	draw_colored_polygon(middle, color)
	for index in puffs:
		var angle := TAU * index / puffs
		# Not all the same size, so it looks like a cloud and not like a flower.
		var puff := puff_size * (0.82 + 0.3 * absf(sin(index * 2.4)))
		draw_circle(Vector2(cos(angle) * half.x, sin(angle) * half.y), puff, color, true, -1.0, true)
	var head := to_local(target.global_position) if is_instance_valid(target) else preview_spot
	if head.length() < 1.0 or circle_sizes.is_empty():
		return
	var way := head.normalized()
	var edge := 1.0 / sqrt(pow(way.x / (half.x + puff_size), 2.0) + pow(way.y / (half.y + puff_size), 2.0))
	var person := person_size * (target.global_scale.y if is_instance_valid(target) else 1.0)
	var last := head.length() - 1.0 / sqrt(pow(way.x / person.x, 2.0) + pow(way.y / person.y, 2.0))
	# They share the space up to the head, and get smaller when there isn't much of it.
	var space := maxf(last - edge, 12.0)
	var widths := 0.0
	for radius in circle_sizes:
		widths += radius * 2.0
	var shrink := minf(space * 0.75 / maxf(widths, 1.0), 1.0)
	var gap := (space - widths * shrink) / circle_sizes.size()
	var away := edge
	for radius in circle_sizes:
		away += gap * 0.5 + radius * shrink
		draw_circle(way * away, radius * shrink, color, true, -1.0, true)
		away += radius * shrink + gap * 0.5
