@tool
extends Node2D

# A ring that closes as time runs out. The big one closes in on you while the group waits for your
# choice, and the small one is the picture next to "Stay quiet". Change its look here in the Inspector.

# How much time is left: 1 is wide open, 0 is closed.
@export_range(0.0, 1.0, 0.01) var time_left: float = 1.0

@export_group("Size")
@export_range(2.0, 300.0, 1.0) var open_radius: float = 81.0
@export_range(2.0, 300.0, 1.0) var closed_radius: float = 47.0
@export_range(0.5, 20.0, 0.5) var width: float = 5.0

@export_group("Colours")
@export var color: Color = Color.WHITE
# The ring turns to this colour once only this much time is left.
@export var hurry_color: Color = Color("ff4d4d")
@export_range(0.0, 1.0, 0.05) var hurry_from: float = 0.4
@export var fill_color: Color = Color(1, 1, 1, 0.1)
# A thin circle shows where the ring will end up.
@export var end_color: Color = Color(1, 1, 1, 0.45)
@export_range(0.0, 10.0, 0.5) var end_width: float = 1.5

@export_group("Heartbeat")
# Near the end the ring also beats like a heart: this many pixels bigger, this many times a second.
@export_range(0.0, 20.0, 0.5) var beat_size: float = 3.0
@export_range(0.5, 6.0, 0.1) var beats_per_second: float = 2.0

var _clock: float = 0.0


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_clock += delta
		queue_redraw()


func _draw() -> void:
	# 0 while there is plenty of time, 1 when it has run out.
	var hurry := clampf((hurry_from - time_left) / hurry_from, 0.0, 1.0) if hurry_from > 0.0 else 0.0
	var radius := lerpf(closed_radius, open_radius, time_left)
	radius += beat_size * hurry * (0.5 + 0.5 * sin(_clock * beats_per_second * TAU))
	draw_circle(Vector2.ZERO, radius, fill_color)
	if end_width > 0.0:
		draw_arc(Vector2.ZERO, closed_radius, 0.0, TAU, 72, end_color, end_width, true)
	# It is fully red a little before the end, so the last moment is easy to see.
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 96, color.lerp(hurry_color, minf(hurry * 2.0, 1.0)), width, true)
