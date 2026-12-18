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
