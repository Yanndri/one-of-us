extends Node

# Runs the game from the start menu to the endings, and hands each round to the current chapter.
# The work is split over its child nodes (select one to edit its settings in the Inspector):
# - Rhythm plays and scores each round.
# - Votes keeps track of who points at whom, seats, vote icons and exclusion.
# - Chapter1 to Chapter4 each tell their part of the story and hold their own levels.

@onready var rhythm = $Rhythm
@onready var votes = $Votes
@onready var chapters: Array[Node] = [$Chapter1, $Chapter2, $Chapter3, $Chapter4]

@onready var leader_animation: AnimationPlayer = $"../Leader/AnimationPlayer"
@onready var player = $"../Player"
@onready var lane = $"../Control/RhythmLane"
@onready var dialogue = $"../Control/Dialogue"
@onready var table = $"../Control/RoundTable"
@onready var chapter_label = $"../Control/ChapterLabel"
@onready var menu: Control = $"../Control/RoundTable/Menu"
# Per-chapter screen tint; set the colors on InnerColor in the Inspector.
@onready var inner_color = $"../Control/InnerColor"
@onready var reflection_screen = $"../Control/ReflectionScreen"

# Intro: how long each character's pop-in takes, and the gap between characters popping in.
@export_range(0.05, 1.0, 0.05) var intro_pop_duration: float = 0.35
@export_range(0.0, 1.0, 0.05) var intro_pop_gap: float = 0.15
@export_range(-40.0, 6.0, 1.0) var music_volume_db: float = -10.0

# Which chapter is playing, 1 to 4.
var chapter: int = 1
# Friend defends the newcomer on the first failure only, not every retry.
var _friend_defense_played: bool = false
# The player picked a new colour or shape on the start menu, so the lane icons need redrawing.
var _look_changed: bool = false
# Everything needed to replay the current chapter from its first round after Game Over.
var _checkpoint: Dictionary = {}


func _ready() -> void:
	votes.setup()
	votes.odd_one_out = chapters[1].get_node_or_null(chapters[1].odd_one_out_path) as Node2D
	rhythm.response_beat.connect(func(index: int, action: StringName) -> void: current_chapter().on_response_beat(index, action))
	rhythm.beat_judged.connect(func(index: int, result: String, action: StringName) -> void: current_chapter().on_beat_judged(index, result, action))
	rhythm.response_started.connect(func() -> void: current_chapter().on_response_started())
	rhythm.round_finished.connect(_on_round_finished)
	chapters[0].load_round(0)
	play_pose(&"default")
	player.rhythm_action.connect(rhythm.on_rhythm_action)
	player.pointed_at.connect(func(_target: Node2D) -> void: votes.update_vote_icons())
	menu.look_changed.connect(func(_colour: StringName, _shape: StringName) -> void: _look_changed = true)
	# Start menu: only the table, the controls and the player are visible until START is clicked.
	_show_gameplay(false)
	# Let the player try the A/S/D/F gestures while sitting at the menu.
	player.free_gesturing_enabled = true
	# Music starts on the menu so the volume sliders can be heard. On web, browsers keep it
	# silent until the first click, then Godot resumes it automatically.
	GlobalAudio.playMusic(GlobalAudio.BACKGROUND_MUSIC, music_volume_db)
	if not lane.is_node_ready():
		await lane.ready
	await lane.prepare_icons()
	player.set_pointing_pressure(votes.pointing_npc_animations.size(), votes.npc_animations.size())
	player.reset_gesture_feedback()
	# The menu hides itself and handles Friend's wave (main_menu.gd).
	await menu.start_pressed
	if _look_changed:
		await lane.refresh_player_icons()
	player.free_gesturing_enabled = false
	player.perform_rhythm_action(&"rest")
	# Intro: Friend arrives and talks with the player, then the Leader appears,
	# and the rest of the group joins after the intro dialogue.
	lane.visible = true
	chapter_label.visible = true
	# Show Chapter 1's title card with the label's own text from the scene.
	await chapter_label.announce(chapter_label.text)
	if not votes.friend_animations.is_empty():
		_pop_in(votes.friend_animations[0].get_parent())
	await get_tree().create_timer(intro_pop_duration).timeout
	for line in [&"FriendGreeting", &"PlayerGreeting", &"FriendReassure"]:
		await dialogue.play_line(line)
		await dialogue.wait_until_finished()
	_pop_in(leader_animation.get_parent())
	await get_tree().create_timer(intro_pop_duration).timeout
	await dialogue.play_line(&"LeaderIntro")
	await dialogue.wait_until_finished()
	# Friend guides the player while Leader demonstrates the sequence.
	# The round clock stays stopped until Introduction's wait_time has passed.
	await dialogue.play_line(&"Introduction")
	await dialogue.wait_until_finished()
	for animation in votes.npc_animations:
		_pop_in(animation.get_parent())
		await get_tree().create_timer(intro_pop_gap).timeout
	save_checkpoint()
	rhythm.set_process(true)


func current_chapter() -> Node:
	return chapters[chapter - 1]


func _on_round_finished(failed: bool) -> void:
	if failed:
		current_chapter().on_round_failed()
	else:
		votes.forgive_one_accuser()
		current_chapter().on_round_cleared()


func _pop_in(character: Node2D) -> void:
	# Appear with a quick overshoot "pop", growing from nothing to the character's own scale.
	var full_scale := character.scale
	character.scale = Vector2.ZERO
	character.visible = true
	var tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(character, "scale", full_scale, intro_pop_duration)


func _show_gameplay(visible_now: bool) -> void:
	# Everything except the table, the keyboard controls and the player.
	if not votes.friend_animations.is_empty():
		votes.friend_animations[0].get_parent().visible = visible_now
	leader_animation.get_parent().visible = visible_now
	for animation in votes.npc_animations:
		animation.get_parent().visible = visible_now
	lane.visible = visible_now
	chapter_label.visible = visible_now


# The Leader's pose.
func play_pose(animation: StringName) -> void:
	Poses.play(leader_animation, animation)


func play_failure_dialogue() -> void:
	# Keep the accusation and defense in order, using the pointing NPC's identity.
	if is_instance_valid(votes.pointing_npc_animation):
		var speaker: StringName = dialogue.get_speaker_for_character(votes.pointing_npc_animation.get_parent())
		if speaker != &"":
			await dialogue.play_line(&"NPCAccusation", -1.0, speaker)
			await dialogue.wait_until_finished()
	if votes.singled_out:
		await game_over()
		return
	# Friend defends the newcomer on the first failure only, not every retry.
	if not _friend_defense_played:
		_friend_defense_played = true
		await dialogue.play_line(&"FriendDefense")
		await dialogue.wait_until_finished()
	await dialogue.play_line(&"TryAgain")
	await dialogue.wait_until_finished()
	rhythm.restart()


func game_over(line: StringName = &"GameOver") -> void:
	# The player has been singled out. Show it, then offer to replay this chapter.
	rhythm.phase = &"game_over"
	player.free_gesturing_enabled = false
	await dialogue.play_line(line)
	await dialogue.wait_until_finished()
	reflection_screen.show_reflection("Game Over", "Try again", _restart_chapter)


func save_checkpoint() -> void:
	var positions := {}
	var colors := {}
	var faces := {}
	for character in votes.seats:
		positions[character] = character.global_position
		colors[character] = character.modulate
		faces[character] = character.get_node("FaceSprites").default_face_expression
	_checkpoint = {
		"chapter": chapter,
		"label": chapter_label.text,
		"odd_one_out": votes.odd_one_out,
		"npc_animations": votes.npc_animations.duplicate(),
		"friend_animations": votes.friend_animations.duplicate(),
		"excluded": votes.excluded.duplicate(),
		"player_was_pointed_at": votes.player_was_pointed_at,
		"positions": positions,
		"colors": colors,
		"faces": faces,
	}


func _restart_chapter() -> void:
	# Put everyone back the way they were when this chapter's first round began, then replay it.
	reflection_screen.hide()
	dialogue.stop_talking()
	chapter = _checkpoint.chapter
	chapter_label.text = _checkpoint.label
	votes.odd_one_out = _checkpoint.odd_one_out
	votes.npc_animations.assign(_checkpoint.npc_animations)
	votes.friend_animations.assign(_checkpoint.friend_animations)
	votes.excluded.assign(_checkpoint.excluded)
	votes.player_was_pointed_at = _checkpoint.player_was_pointed_at
	votes.pointing_npc_animations.clear()
	votes.odd_accuser_animations.clear()
	votes.pointing_npc_animation = null
	votes.odd_votes = 0
	votes.odd_voters.clear()
	votes.singled_out = false
	for each_chapter in chapters:
		each_chapter.reset()
	for character in votes.seats:
		character.global_position = _checkpoint.positions[character]
		character.modulate = _checkpoint.colors[character]
		character.get_node("FaceSprites").set_default_face_expression(_checkpoint.faces[character])
		var animation := character.get_node_or_null("AnimationPlayer") as AnimationPlayer
		if animation != null and character != player:
			Poses.play(animation, &"default")
	play_pose(&"default")
	player.set_pointing_pressure(0, votes.npc_animations.size())
	votes.clear_selections()
	current_chapter().load_round(0)
	rhythm.restart()


func show_reflection(line_name: StringName) -> void:
	# The ReflectionScreen node lives in Main.tscn under Control, hidden until now.
	chapter_label.text = ""
	reflection_screen.show_reflection(String(dialogue.messages.get_message(line_name).get("text", "")))
