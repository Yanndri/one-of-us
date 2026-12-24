extends CPUParticles2D

# A small burst of bits in somebody's shape and colour (scenes/effects/bits.tscn). Edit the look on the
# scene in the Inspector. Whoever wants a burst makes a copy, puts it in place and calls burst().
# With "Less flashing" on there are no bits.


# from is whose shape and colour the bits have.
func burst(from: Node2D, count: int) -> void:
	if GlobalAudio.reduce_motion or count <= 0:
		queue_free()
		return
	var faces := from.get_node("FaceSprites")
	texture = from.get_node("Body").texture
	material = faces.current_material()
	amount = count
	one_shot = true
	restart()
	finished.connect(queue_free)
