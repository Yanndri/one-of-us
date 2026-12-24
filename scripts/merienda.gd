extends Node2D

# The snacks on the table in the breaks. They pop up when the break begins, Jun gives you a chip, and while you
# choose who to sit with the others keep taking some. BreakTime calls it. The bowls and the plate are its children:
# move them, or add more, in merienda.tscn. A chip flies from the closest one.

@export var chip_picture: Texture2D = preload("res://assets/snacks/chip.png")
@export var chip_size: float = 0.5
# How long a chip is in the air, and how high it flies, in pixels.
@export_range(0.1, 2.0, 0.05) var fly_time: float = 0.45
@export_range(0.0, 200.0, 5.0) var fly_height: float = 50.0
@export var crunch: AudioStream = preload("res://assets/sounds/game/crunch.wav")
@export_range(-40.0, 6.0, 0.5) var crunch_volume_db: float = -8.0
# The others are quieter than you.
@export_range(-40.0, 6.0, 0.5) var others_volume_db: float = -17.0
# How many crumbs, and how big they are.
@export_range(0, 20, 1) var crumbs: int = 5
@export var crumb_size: float = 0.55
@export var eating_face: StringName = &"content"
@export_range(0.1, 5.0, 0.1) var eating_time: float = 1.0
# Somebody takes a chip every so many seconds: at least x, at most y.
@export var next_bite: Vector2 = Vector2(1.4, 3.2)

# Set while the others may take some.
var munching: bool = false
var _wait: float = 1.0
var _eaters: Callable


func _ready() -> void:
	hide()


func _process(delta: float) -> void:
	if not munching or not visible:
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = randf_range(next_bite.x, next_bite.y)
	var people: Array = _eaters.call()
	if not people.is_empty():
		give(people.pick_random(), others_volume_db)


# Everything pops up on the table, one after the other. who_eats gives a list of everyone who can take some.
func bring_out(who_eats: Callable) -> void:
	_eaters = who_eats
	modulate.a = 1.0
	show()
	var place := 0
	for snack: Node2D in get_children():
		var full: Vector2 = snack.get_meta(&"full_size", snack.scale)
		snack.set_meta(&"full_size", full)
		snack.scale = Vector2.ZERO
		var pop := snack.create_tween()
		pop.tween_interval(place * 0.12)
		pop.tween_callback(Juice.play.bind(Juice.STEP, 0.9 + place * 0.1, -10.0))
		pop.tween_property(snack, "scale", full, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		place += 1


# The handshake's cards need this spot for a moment.
func make_room(away: bool) -> void:
	create_tween().tween_property(self, "modulate:a", 0.0 if away else 1.0, 0.25)


func put_away() -> void:
	munching = false
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0.0, 0.4)
	fade.tween_callback(hide)


# A chip flies over to somebody, and they eat it.
func give(person: Node2D, volume_db: float = crunch_volume_db) -> void:
	if not GlobalAudio.reduce_motion:
		var chip := Sprite2D.new()
		chip.texture = chip_picture
		chip.scale = Vector2.ONE * chip_size
		chip.z_index = 12
		get_parent().add_child(chip)
		var from := _closest_to(person)
		var fly := chip.create_tween().set_parallel()
		fly.tween_method(func(share: float) -> void:
			chip.global_position = from.lerp(person.global_position, share) - Vector2(0.0, sin(share * PI) * fly_height)
		, 0.0, 1.0, fly_time)
		fly.tween_property(chip, "rotation", randf_range(-5.0, 5.0), fly_time)
		await fly.finished
		chip.queue_free()
	if not is_instance_valid(person):
		return
	GlobalAudio.playSound(crunch, true, volume_db)
	var faces = person.get_node("FaceSprites")
	faces.spring(Vector2(1.08, 0.92), 0.4)
	Juice.burst(person, crumbs, crumb_size)
	var before: String = faces.face_expression
	faces.set_face_expression(eating_face)
	await get_tree().create_timer(eating_time).timeout
	if is_instance_valid(faces) and faces.face_expression == String(eating_face):
		faces.set_face_expression(StringName(before))


func _closest_to(person: Node2D) -> Vector2:
	var closest := global_position
	for snack: Node2D in get_children():
		if closest == global_position or snack.global_position.distance_to(person.global_position) < closest.distance_to(person.global_position):
			closest = snack.global_position
	return closest
