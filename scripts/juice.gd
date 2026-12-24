class_name Juice

# Small helpers that more than one part of the game uses for bounces, hops, bits and pauses.
# Everything that moves a lot stays off when "Less flashing" is on in Settings.

const BITS := "res://scenes/effects/bits.tscn"
const STEP := preload("res://assets/sounds/game/step.wav")


# A sound, higher (above 1) or lower (below 1) than it is recorded.
static func play(sound: AudioStream, pitch: float = 1.0, volume_db: float = -6.0) -> void:
	var player := GlobalAudio.playSound(sound, false, volume_db)
	if player != null:
		player.pitch_scale = pitch


# Bits in somebody's own shape and colour jump off them.
static func burst(character: Node2D, count: int, size: float = 1.0) -> void:
	var bits: Node2D = load(BITS).instantiate()
	character.get_parent().add_child(bits)
	bits.global_position = character.global_position
	bits.scale = Vector2.ONE * size
	bits.burst(character, count)


# Moves somebody with little hops: place gets how far they are, from 0 to 1, and says where that is.
static func hop_along(character: Node2D, place: Callable, seconds: float, hops: int, height: float, sound: bool = true) -> Tween:
	var landed := [0]
	var lift := 0.0 if GlobalAudio.reduce_motion else height
	var tween := character.create_tween()
	tween.tween_method(func(share: float) -> void:
		character.position = place.call(share) - Vector2(0.0, absf(sin(share * hops * PI)) * lift)
		if sound and lift > 0.0 and floori(share * hops) > landed[0]:
			landed[0] = floori(share * hops)
			play(STEP, randf_range(0.92, 1.08), -10.0)
			character.get_node("FaceSprites").spring(Vector2(1.07, 0.92), 0.25)
	, 0.0, 1.0, seconds)
	return tween


# Everything stands still for a blink. seconds are real seconds.
static func hold_still(node: Node, seconds: float) -> void:
	const STILL := 0.02
	if seconds <= 0.0 or Engine.time_scale <= STILL:
		return
	var before := Engine.time_scale
	Engine.time_scale = STILL
	await node.get_tree().create_timer(seconds, true, false, true).timeout
	# Something else may have changed the speed meanwhile.
	if is_equal_approx(Engine.time_scale, STILL):
		Engine.time_scale = before
