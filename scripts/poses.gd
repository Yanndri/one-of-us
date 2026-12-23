class_name Poses

# One shared way to switch a character to a pose (an AnimationPlayer animation).
# Used by RoundController's children, the start menu and the player.


# stop_first stops the old pose before the reset. The player passes false: their gesture
# switch has always gone straight to the reset, so their gesture sounds aren't cut short.
static func play(animation_player: AnimationPlayer, animation: StringName, stop_first: bool = true) -> void:
	if stop_first:
		animation_player.stop()
	# Clear flips and hand offsets left by the previous gesture.
	animation_player.play("RESET")
	animation_player.advance(0.0)
	animation_player.stop()
	animation_player.play(animation)
	animation_player.advance(0.0)


# How far a hand swings on its way up to point at someone.
const RAISE_ANGLE := 1.9


# A pointing hand on its way up: share 0 is just starting and 1 points right at the spot. shake moves the hand
# a few pixels to the side. follow is how much of the way it goes right now (1 is all of it, less is smoother).
# A spot on the character themselves turns the finger around.
static func raise_hand(character: Node2D, spot: Vector2, share: float, shake: float = 0.0, follow: float = 1.0) -> void:
	var pointing := character.get_node("Pointing") as Node2D
	var hand := pointing.get_node("PointHand") as Sprite2D
	var just_started := not pointing.visible
	if just_started:
		play(character.get_node("AnimationPlayer"), &"pointing")
	pointing.position = Vector2.ZERO
	var way := character.to_local(spot)
	var goal := 0.75
	if way.length() < 10.0:
		hand.position = Vector2(lerpf(112.0, 66.0, share), shake)
		hand.rotation = PI / 4.0 + PI
	else:
		hand.position = Vector2(76.0, shake)
		hand.rotation = PI / 4.0
		# It comes up from below. Someone right below you is reached from the side instead.
		var from_below := signf(wrapf(PI / 2.0 - way.angle(), -PI, PI))
		goal = way.angle() + RAISE_ANGLE * (1.0 - share) * (from_below if from_below != 0.0 else 1.0)
	pointing.rotation = goal if just_started else lerp_angle(pointing.rotation, goal, follow)
