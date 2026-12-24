@tool
extends Node2D

# Makes the NPCs from a list and gives everyone a seat around the table, evenly spaced.
# Change the Npcs list in the Inspector and the table fills itself: 1 to 12 of them fit.
# You sit in the middle of the top side, Friend sits on your left, and the Leader has the seat on the
# right. He stands a step behind it, apart from everyone, until he joins them in the together ending.

const NPC := preload("res://scenes/2dScenes/npc.tscn")
const RECOLOUR := preload("res://shaders/player_recolor.gdshader")
const MOST_NPCS := 12

@export var npcs: Array[NpcInfo] = []:
	set(value):
		npcs = value
		for info in npcs:
			if info != null and not info.changed.is_connected(_rebuild_later):
				info.changed.connect(_rebuild_later)
		_rebuild_later()

# Only for looking at them here in the editor: shows everyone the way they are once you know them.
@export var show_everyone_known: bool = false:
	set(value):
		show_everyone_known = value
		_rebuild_later()

@export_group("Seats")
# How far the seats are from the middle of the table: to the side, and up and down.
@export var seat_radius: Vector2 = Vector2(300, 171):
	set(value):
		seat_radius = value
		_rebuild_later()
# 2 is a plain oval. Bigger follows the table's straight sides more.
@export_range(2.0, 6.0, 0.1) var squareness: float = 2.5:
	set(value):
		squareness = value
		_rebuild_later()
# With less room than this for each person, everyone gets a bit smaller, down to Smallest Size.
@export_range(60.0, 300.0, 5.0) var room_per_person: float = 145.0:
	set(value):
		room_per_person = value
		_rebuild_later()
@export_range(0.3, 1.0, 0.05) var smallest_size: float = 0.6
@export_group("Leader")
# How far behind his seat the Leader stands, and how much bigger than everyone else he is.
@export_range(0.0, 200.0, 1.0) var leader_distance: float = 46.0:
	set(value):
		leader_distance = value
		_rebuild_later()
@export_range(0.5, 2.0, 0.05) var leader_size: float = 1.18:
	set(value):
		leader_size = value
		_rebuild_later()
@export_group("")

# The Leader's own place at the table, empty until the together ending.
var leader_seat: Vector2
# How far around the table everyone sits, clockwise: you are 0, the right side is 0.25, and so on.
var seat_shares: Dictionary = {}

var _rebuild_queued: bool = false


func _ready() -> void:
	_rebuild()


func _rebuild_later() -> void:
	# In the game the list is only read once, at the start.
	if not Engine.is_editor_hint() or not is_node_ready() or _rebuild_queued:
		return
	_rebuild_queued = true
	_rebuild.call_deferred()


func _rebuild() -> void:
	_rebuild_queued = false
	for old in get_children():
		remove_child(old)
		old.queue_free()
	var people: Array[Node2D] = []
	for info in npcs:
		if info == null or people.size() >= MOST_NPCS:
			continue
		var npc := NPC.instantiate() as Node2D
		npc.name = "NPC%d" % (people.size() + 1)
		npc.set_meta(&"info", info)
		_dress(npc, info)
		# No owner, so the scene file never saves them: this list is the only place they come from.
		add_child(npc)
		if show_everyone_known if Engine.is_editor_hint() else GlobalAudio.knows(info.npc_name):
			npc.get_node("FaceSprites").show_own_look(info)
		people.append(npc)
	_seat_everyone(people)


func _dress(npc: Node2D, info: NpcInfo) -> void:
	var faces := npc.get_node("FaceSprites")
	faces.body_sprite = load(faces.SHAPES_FOLDER + "purple_body_%s.png" % info.shape)
	faces.ally_body_sprite = load(faces.SHAPES_FOLDER + "yellow_body_%s.png" % info.shape)
	if info.has_own_colour():
		var material := ShaderMaterial.new()
		material.shader = RECOLOUR
		material.set_shader_parameter(&"base_color", NpcInfo.GROUP_COLOUR)
		material.set_shader_parameter(&"target_color", info.colour)
		faces.recolor_material = material


func _seat_everyone(people: Array[Node2D]) -> void:
	var player := get_node_or_null("../Player") as Node2D
	var friend := get_node_or_null("../Friend") as Node2D
	var leader := get_node_or_null("../Leader") as Node2D
	var table := get_node_or_null("../Control/RoundTable") as Control
	if player == null or friend == null or leader == null or table == null:
		return
	var middle := table.position + table.size * 0.5
	var total := people.size() + 3
	var room := _around() / total
	var size := clampf(room / room_per_person, smallest_size, 1.0)
	# Clockwise from you, at the top: NPCs, the Leader on the right, NPCs, and Friend last.
	var leader_index := clampi(roundi(total / 4.0), 1, total - 2)
	var order: Array[Node2D] = [player]
	var next := 0
	for index in range(1, total - 1):
		if index == leader_index:
			order.append(leader)
		else:
			order.append(people[next])
			next += 1
	order.append(friend)
	seat_shares.clear()
	for index in total:
		seat_shares[order[index]] = float(index) / total
		order[index].position = place_at(seat_shares[order[index]])
		order[index].rotation = 0.0
		order[index].scale = Vector2.ONE * size
	leader_seat = leader.position
	leader.position += (leader_seat - middle).normalized() * leader_distance
	leader.scale *= leader_size


# The spot at the table this far around it, clockwise from the middle of the top side (0 to 1).
func place_at(share: float) -> Vector2:
	var table := get_node("../Control/RoundTable") as Control
	return table.position + table.size * 0.5 + _seat(share)


# A point on the line of seats, from its angle.
func _edge(angle: float) -> Vector2:
	var way := Vector2(cos(angle), sin(angle))
	var reach := pow(pow(absf(way.x) / seat_radius.x, squareness) + pow(absf(way.y) / seat_radius.y, squareness), -1.0 / squareness)
	return way * reach


func _around() -> float:
	var length := 0.0
	for step in 240:
		length += _edge(TAU * step / 240.0).distance_to(_edge(TAU * (step + 1) / 240.0))
	return length


# share: 0 is the middle of the top side, 0.25 the right side, and so on, measured along the line of
# seats so everyone gets the same room.
func _seat(share: float) -> Vector2:
	var wanted := _around() * share
	var angle := -PI / 2.0
	while wanted > 0.0:
		var step := _edge(angle).distance_to(_edge(angle + TAU / 720.0))
		if step >= wanted:
			angle += TAU / 720.0 * wanted / step
			break
		wanted -= step
		angle += TAU / 720.0
	return _edge(angle)
