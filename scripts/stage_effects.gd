extends Node

# Everything that moves with the music around the table:
# everyone sways on the beat, the background dots and the bar pulse, a spotlight follows whoever's turn it is,
# the background gets greyer while the group points at you and brightens again when they stop, and sparkles burst on an all-Perfect round.
# "Reduce flashing and motion" in Settings turns off the sway, pulses and sparkles.

@export_group("Sway")
# How far everyone leans on each beat, in degrees.
@export_range(0.0, 10.0, 0.25) var sway_degrees: float = 2.0
# Stiff: everyone leans exactly together, small and sharp (the group under the Leader's control).
# Loose: bigger, softer leans, each person a little different (the group having fun).
@export_enum("stiff", "loose") var groove: String = "stiff"
@export_range(1.0, 3.0, 0.05) var loose_sway_scale: float = 1.6

@export_group("Pulse")
# How strongly the background dots grow and brighten on each beat (0 turns it off).
@export_range(0.0, 1.0, 0.05) var dots_pulse: float = 1.0
# How much brighter the bar flashes on each beat.
@export_range(0.0, 1.0, 0.05) var bar_flash: float = 0.25

@export_group("Spotlight")
# How dark it gets outside the spotlight (0 turns the spotlight off).
@export_range(0.0, 1.0, 0.05) var spotlight_strength: float = 0.1
# How far above a character's middle the light sits, in pixels.
@export var spotlight_lift: float = 10.0
@export_range(0.5, 10.0, 0.1) var spotlight_speed: float = 4.0

@export_group("Vignette")
# How dark the edges get when every accuser points at you.
@export_range(0.0, 1.0, 0.05) var vignette_strength: float = 0.2
@export_range(0.5, 10.0, 0.1) var vignette_speed: float = 1.5

@export_group("Mood")
# How good your mood still is (1 = good, 0 = the worst) while the group is mean to someone else,
# and while they wait for you to point.
@export_range(0.0, 1.0, 0.05) var someone_else_mood: float = 0.75
@export_range(0.0, 1.0, 0.05) var pressure_mood: float = 0.55

# The endings set this: how good your mood can be at most.
var story_mood: float = 1.0

@onready var controller: Node = get_parent()
@onready var rhythm: Node = $"../Rhythm"
@onready var background: ColorRect = $"../../Backdrop/Background"
@onready var stage_light: ColorRect = $"../../Screen/StageLight"
@onready var sparkles: CPUParticles2D = $"../../Control/Sparkles"

var _last_beat: int = -1
var _beat_count: int = 0
var _nods_left: int = 0
var _sway_tweens: Dictionary = {}
var _pulse_tween: Tween
var _bar_tween: Tween
# Each character's own lean for the loose groove, so they don't all match.
var _loose_offsets: Dictionary = {}


func _ready() -> void:
	rhythm.perfect_round.connect(_burst_sparkles)
	rhythm.combo_lost.connect($"../../Screen/RhythmLane".drop_combo)
	rhythm.combo_changed.connect($"../../Screen/RhythmLane".show_combo)
	stage_light.show()


func _process(delta: float) -> void:
	_follow_beat()
	_update_spotlight(delta)
	_update_vignette(delta)
	_update_mood()
	_grey_bar_when_alone(delta)


# Singled out, your bar loses its colour.
func _grey_bar_when_alone(delta: float) -> void:
	var lane: Control = controller.lane
	var goal := Color(0.45, 0.45, 0.45, 0.85) if controller.votes.singled_out else Color.WHITE
	lane.modulate = lane.modulate.lerp(goal, minf(delta * 3.0, 1.0))


func _follow_beat() -> void:
	var position := GlobalAudio.musicPosition()
	if position < 0.0:
		return
	var beat: int = floori(maxf(position - controller.song_first_beat() - GlobalAudio.audio_offset, 0.0) / (60.0 / controller.song_bpm()))
	if beat == _last_beat:
		return
	# A loop or a new song jumps back: just carry on from there.
	_last_beat = beat
	_beat_count += 1
	if not GlobalAudio.reduce_motion:
		BeatText.last_beat = Time.get_ticks_msec() / 1000.0
	_on_beat()


func _on_beat() -> void:
	# The voted-out keep gesturing alone, off the beat (only once the game has started).
	if rhythm.phase != &"" and controller.lane.visible:
		controller.votes.gesture_alone(60.0 / controller.song_bpm())
	if GlobalAudio.reduce_motion:
		return
	_sway_everyone()
	_pulse_dots()
	_flash_bar()
	if _nods_left > 0:
		_nods_left -= 1
		controller.player.face_sprites.spring(Vector2(1.08, 0.88), 0.35)


# You nod along to this many beats (a new song).
func nod(beats: int) -> void:
	_nods_left = beats


func _characters() -> Array:
	return controller.votes.seats.keys().filter(func(character: Node2D) -> bool: return character.visible)


# The background shows how you feel.
func _update_mood() -> void:
	var votes = controller.votes
	var mood := story_mood
	if votes.voter_count() > 0:
		mood = minf(mood, 1.0 - float(votes.pointing_npc_animations.size()) / votes.voter_count())
	if votes.singled_out:
		mood = 0.0
	if controller.choice.target != null:
		mood = minf(mood, pressure_mood)
	elif not votes.odd_accuser_animations.is_empty():
		mood = minf(mood, someone_else_mood)
	background.mood_goal = mood


# Someone stops pointing at you, stands up for you, or you and Friend made it: brightness spreads out from you,
# or from whoever is given (Friend, when they stand up for you).
func relief(from: Node2D = null) -> void:
	background.relief(_screen_uv(from if from != null else controller.player))


func _sway_everyone() -> void:
	if sway_degrees <= 0.0:
		return
	var beat_time: float = 60.0 / controller.song_bpm()
	var side := 1.0 if _beat_count % 2 == 0 else -1.0
	# The lullaby round rocks slowly, once every two beats, like a cradle.
	if rhythm.lullaby:
		if _beat_count % 2 == 1:
			return
		side = 1.0 if _beat_count % 4 == 0 else -1.0
	for character in _characters():
		# The excluded keep their own, off-beat time (see Votes).
		if character in controller.votes.excluded:
			continue
		var angle := deg_to_rad(sway_degrees) * side
		var time: float = beat_time * 0.35
		var trans := Tween.TRANS_EXPO
		if rhythm.lullaby:
			angle *= 1.8
			time = beat_time * 1.8
			trans = Tween.TRANS_SINE
		elif groove == "loose" or controller.group_free:
			if not _loose_offsets.has(character):
				_loose_offsets[character] = randf_range(0.7, 1.3)
			angle *= loose_sway_scale * _loose_offsets[character]
			time = beat_time * 0.8
			trans = Tween.TRANS_SINE
		if _sway_tweens.has(character) and _sway_tweens[character].is_valid():
			_sway_tweens[character].kill()
		var tween: Tween = character.create_tween().set_trans(trans).set_ease(Tween.EASE_OUT)
		tween.tween_property(character, "rotation", angle, time)
		_sway_tweens[character] = tween


func stop_sway(character: Node2D) -> void:
	# Straightens one character (when they are left out, or a scene needs them still).
	if _sway_tweens.has(character) and _sway_tweens[character].is_valid():
		_sway_tweens[character].kill()
	character.rotation = 0.0


func _pulse_dots() -> void:
	var material := background.material as ShaderMaterial
	if material == null or dots_pulse <= 0.0:
		return
	if _pulse_tween != null and _pulse_tween.is_valid():
		_pulse_tween.kill()
	material.set_shader_parameter("pulse", dots_pulse)
	_pulse_tween = create_tween()
	_pulse_tween.tween_method(func(v: float) -> void: material.set_shader_parameter("pulse", v), dots_pulse, 0.0, 0.3)


func _flash_bar() -> void:
	var lane: Control = controller.lane
	if not lane.visible or bar_flash <= 0.0:
		return
	var bar := lane.get_node("Background") as CanvasItem
	if _bar_tween != null and _bar_tween.is_valid():
		_bar_tween.kill()
	bar.self_modulate = Color(1.0 + bar_flash, 1.0 + bar_flash, 1.0 + bar_flash)
	_bar_tween = bar.create_tween()
	_bar_tween.tween_property(bar, "self_modulate", Color.WHITE, 0.25)


func _screen_uv(character: Node2D) -> Vector2:
	var view := get_viewport()
	var point: Vector2 = view.get_canvas_transform() * (character.global_position - Vector2(0.0, spotlight_lift))
	return point / view.get_visible_rect().size


func _update_spotlight(delta: float) -> void:
	var material := stage_light.material as ShaderMaterial
	if material == null:
		return
	var target: Node2D = null
	if not controller.lane.visible:
		# No round is going on (the menu, a talk): the light stays off.
		pass
	elif rhythm.phase == &"leader" and rhythm.elapsed >= 0.0:
		target = controller.leader_animation.get_parent()
	elif rhythm.phase == &"response" or rhythm.phase == &"preparation":
		target = controller.player
	var strength: float = material.get_shader_parameter("spot_strength")
	var goal := spotlight_strength if target != null else 0.0
	strength = move_toward(strength, goal, delta * spotlight_speed * 0.5)
	material.set_shader_parameter("spot_strength", strength)
	if target != null:
		var centre: Vector2 = material.get_shader_parameter("spot_center")
		material.set_shader_parameter("spot_center", centre.lerp(_screen_uv(target), minf(delta * spotlight_speed, 1.0)))


func _update_vignette(delta: float) -> void:
	var material := stage_light.material as ShaderMaterial
	if material == null:
		return
	var votes = controller.votes
	var goal := 0.0
	if votes.voter_count() > 0:
		goal = float(votes.pointing_npc_animations.size()) / votes.voter_count()
	if votes.singled_out:
		goal = 1.0
	goal *= vignette_strength
	var now: float = material.get_shader_parameter("vignette")
	material.set_shader_parameter("vignette", move_toward(now, goal, delta * vignette_speed * 0.5))


func _burst_sparkles() -> void:
	if controller.group_free:
		_cheer_together()
		controller.round_words.shout()
	if GlobalAudio.reduce_motion:
		return
	sparkles.restart()
	sparkles.emitting = true


# A free group's Perfect round: everyone beams and hops.
func _cheer_together() -> void:
	for character in _characters():
		if character in controller.votes.excluded or character == controller.player:
			continue
		var faces = character.get_node("FaceSprites")
		faces.set_face_expression(&"joyful")
		get_tree().create_timer(1.6).timeout.connect(func() -> void:
			if is_instance_valid(faces):
				faces.set_face_expression(&"default")
		)
		if GlobalAudio.reduce_motion:
			continue
		var home: Vector2 = character.position
		var hop: Tween = character.create_tween().set_trans(Tween.TRANS_QUAD)
		hop.tween_interval(randf_range(0.0, 0.12))
		hop.tween_property(character, "position:y", home.y - 14.0, 0.16).set_ease(Tween.EASE_OUT)
		hop.tween_property(character, "position:y", home.y, 0.2).set_ease(Tween.EASE_IN)
