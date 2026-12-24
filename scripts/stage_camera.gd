extends Camera2D

# Looks at the table. On the start menu it is a bit closer, with you at the top and the whole table in view. On the endings page and in
# the game it shows everyone, a little closer to you, and nobody ever leaves the screen.
# Only the table and the people move with it: the bar, the menu and the texts are under Screen.

@export_group("Menu")
@export_range(1.0, 3.0, 0.05) var menu_zoom: float = 1.37
# How far above the middle of the screen you are, in pixels.
@export_range(-250.0, 250.0, 1.0) var menu_player_height: float = 144.0
# Settings and the keys page: closer, so the table is bigger and there is more room on it.
@export_range(1.0, 3.0, 0.05) var page_zoom: float = 1.55
@export_range(-250.0, 250.0, 1.0) var page_player_height: float = 189.0
@export_group("Endings")
@export_range(0.5, 2.0, 0.05) var endings_zoom: float = 1.0
@export var endings_offset: Vector2 = Vector2(0, 14)
@export_group("Game")
# How much it leans towards you: 0 stays on the middle of the group, 1 is right on you (when there is room).
@export_range(0.0, 1.0, 0.05) var player_pull: float = 0.35
@export_range(0.0, 1.0, 0.05) var your_turn_pull: float = 0.7
@export_range(0.5, 2.0, 0.01) var game_zoom: float = 1.0
@export_range(0.5, 2.0, 0.01) var your_turn_zoom: float = 1.06
# It never gets further away than this.
@export_range(0.3, 1.0, 0.01) var furthest_zoom: float = 0.7
# Half the space each person needs, and the parts of the screen that are taken (the bar is at the bottom).
@export var person_room: Vector2 = Vector2(74, 50)
# Empty space above the tallest hat.
@export var hat_gap: float = 6.0
@export var top_taken: float = 10.0
@export var bottom_taken: float = 100.0
# The same while people only talk, and while the list of choices is in the corner.
@export var bottom_taken_talking: float = 30.0
@export var bottom_taken_choosing: float = 138.0
@export var sides_taken: float = 8.0
@export_group("Break time")
# Everyone at the table, with a bit of room for the names under them.
@export var bottom_taken_break: float = 46.0
# Sitting with someone: as close as this, with the two of you and what you say in view.
@export_range(0.5, 2.5, 0.05) var talk_zoom: float = 1.6
# The parts of the screen that are taken while you talk (the answers), and while you make a handshake.
@export var talk_top_taken: float = 14.0
@export var talk_bottom_taken: float = 112.0
@export var handshake_bottom_taken: float = 190.0
@export_group("Moving")
@export_range(0.5, 10.0, 0.1) var speed: float = 2.6

# menu, page, endings, game or talk.
var view: StringName = &"menu"
# The two of you, while you sit together in the break (the talk view).
var talkers: Array[Node2D] = []
# True from the moment somebody in the break is about to ask you something, so there is room for the answers
# before they show.
var answers_coming: bool = false

@onready var player: Node2D = $"../Player"
@onready var table: Control = $"../Control/RoundTable"
@onready var lane: Control = $"../Screen/RhythmLane"
@onready var choice_list: Control = $"../Screen/ChoiceList"
@onready var votes: Node = $"../RoundController/Votes"
@onready var rhythm: Node = $"../RoundController/Rhythm"
@onready var dialogue: Control = $"../Control/Dialogue"
@onready var handshake: Control = $"../Screen/BreakTime/Handshake"


func _ready() -> void:
	make_current()
	_move(1.0)


func _process(delta: float) -> void:
	# On the menu pages it jumps straight there. In the game it glides.
	_move(1.0 - exp(-speed * delta) if view in [&"game", &"talk"] else 1.0)


func _move(share: float) -> void:
	var to := _goal()
	zoom = zoom.lerp(Vector2.ONE * to.z, share)
	position = position.lerp(Vector2(to.x, to.y), share)


# Where to look (x and y), and how close (z).
func _goal() -> Vector3:
	match view:
		&"menu":
			return Vector3(player.position.x, votes.seats.get(player, player.position).y + menu_player_height / menu_zoom, menu_zoom)
		&"page":
			return Vector3(player.position.x, votes.seats.get(player, player.position).y + page_player_height / page_zoom, page_zoom)
		&"endings":
			var middle := table.position + table.size * 0.5 + endings_offset
			return Vector3(middle.x, middle.y, endings_zoom)
		&"talk":
			return _show_talkers()
	return _show_everyone()


# The two of you, with the speech bubble when there is one.
func _show_talkers() -> Vector3:
	var both := _room_of(player)
	for character in talkers:
		both = both.merge(_room_of(character))
	if not handshake.visible:
		both = both.merge(Rect2(dialogue.position, dialogue.size))
	var screen := get_viewport_rect().size
	var bottom := handshake_bottom_taken if handshake.visible else talk_bottom_taken
	var free := Rect2(sides_taken, talk_top_taken, screen.x - sides_taken * 2.0, screen.y - talk_top_taken - bottom)
	var close := minf(minf(free.size.x / both.size.x, free.size.y / both.size.y), talk_zoom)
	var spot := both.get_center() + (screen * 0.5 - free.get_center()) / close
	return Vector3(spot.x, spot.y, close)


func _show_everyone() -> Vector3:
	var your_turn: bool = rhythm.phase in [&"preparation", &"response"] and not GlobalAudio.reduce_motion
	# The whole table is always in view too, also while the others have not arrived yet.
	var everyone := _room_of(player).merge(Rect2(table.position, table.size))
	for character: Node2D in votes.seats:
		if character.visible:
			everyone = everyone.merge(_room_of(character))
	var screen := get_viewport_rect().size
	var bottom := bottom_taken_talking
	if answers_coming:
		bottom = talk_bottom_taken
	elif rhythm.phase == &"break":
		bottom = bottom_taken_break
	elif choice_list.visible:
		bottom = bottom_taken_choosing
	elif lane.visible:
		bottom = bottom_taken
	var free := Rect2(sides_taken, top_taken, screen.x - sides_taken * 2.0, screen.y - top_taken - bottom)
	var close := your_turn_zoom if your_turn else game_zoom
	close = clampf(minf(free.size.x / everyone.size.x, free.size.y / everyone.size.y), furthest_zoom, close)
	var spot := everyone.get_center().lerp(player.position, your_turn_pull if your_turn else player_pull)
	# As close to you as it can get with everyone still in the free part of the screen.
	var half := free.size / close * 0.5
	for axis in 2:
		var least := everyone.end[axis] - half[axis]
		var most := everyone.position[axis] + half[axis]
		spot[axis] = clampf(spot[axis], least, most) if least <= most else everyone.get_center()[axis]
	spot += (screen * 0.5 - free.get_center()) / close
	return Vector3(spot.x, spot.y, close)


func _room_of(character: Node2D) -> Rect2:
	var size := absf(character.scale.x if character.scale.x > 0.1 else 1.0)
	var room := Rect2(-person_room, person_room * 2.0)
	# A tall hat needs more room above the head.
	var hat := character.get_node_or_null("Accessory") as Accessory
	if hat != null and hat.visible:
		var art: Texture2D = hat.texture if hat.texture != null else hat.back.texture
		if art != null:
			var top := hat.rest_position.y - art.get_height() * hat.scale.y * 0.5 - hat_gap
			room = room.expand(Vector2(0.0, minf(top, room.position.y)))
	return Rect2(character.position + room.position * size, room.size * size)
