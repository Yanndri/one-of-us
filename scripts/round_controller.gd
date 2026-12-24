extends Node

# Runs the game from the start menu to the endings, and hands each round to the current chapter.
# The work is split over its child nodes (select one to edit its settings in the Inspector):
# - Rhythm plays and scores each round, on the beat of the song.
# - HitBounce makes the table bounce when the player lands a gesture.
# - Votes keeps track of who points at whom, seats, vote icons and exclusion.
# - Choice is what you do when the group pressures you: point, stand up for them or stay quiet.
# - BreakTime is the break after Chapter 1 and after Chapter 2, where you sit with someone.
# - ChapterSaves remembers how each chapter began (for the chapter list on the menu) and gives the ranks.
# - Chapter1 to Chapter4 each tell their part of the story and hold their own levels.

@onready var rhythm = $Rhythm
@onready var votes = $Votes
@onready var choice = $Choice
@onready var break_time = $BreakTime
@onready var chapter_saves = $ChapterSaves
@onready var chapters: Array[Node] = [$Chapter1, $Chapter2, $Chapter3, $Chapter4]

@onready var leader_animation: AnimationPlayer = $"../Leader/AnimationPlayer"
@onready var player = $"../Player"
@onready var lane = $"../Screen/RhythmLane"
# "Watch!" and the count-in on the table, and the "New move!" card.
@onready var round_words = $"../Control/RoundWords"
@onready var new_gestures = $"../Control/NewGestures"
@onready var dialogue = $"../Control/Dialogue"
@onready var table = $"../Control/RoundTable"
@onready var chapter_label = $"../Screen/ChapterLabel"
@onready var menu: Control = $"../Screen/Menu"
# The coloured dots behind everything, with a colour for each chapter. Set them on Background in the Inspector.
@onready var background = $"../Backdrop/Background"
@onready var stage_effects = $StageEffects
@onready var camera = $"../Camera"
@onready var reflection_screen = $"../Screen/ReflectionScreen"
# The song switch in the top right. It shows on the start menu and when Chapters 2 to 4 begin,
# and hides when the player's turn starts.
@onready var music_button: Button = $"../Screen/MusicButton"

# Intro: how long each character's pop-in takes, and the gap between characters popping in.
@export_range(0.05, 1.0, 0.05) var intro_pop_duration: float = 0.35
@export_range(0.0, 1.0, 0.05) var intro_pop_gap: float = 0.2
# Everyone pops in with a wooden note, each one a bit higher than the last (1 is the note as it is).
@export var intro_note: AudioStream = preload("res://assets/sounds/game/low_note.wav")
@export_range(-40.0, 6.0, 0.5) var intro_note_volume_db: float = -8.0
@export var intro_note_pitches: Array[float] = [0.75, 0.84, 1.0, 1.125, 1.26, 1.5, 1.68, 2.0]
@export_range(-40.0, 6.0, 1.0) var music_volume_db: float = -10.0
@export_group("Music picker")
# The songs the music button steps through, in order. The first one plays when the game starts.
@export var songs: Array[AudioStream] = [
	preload("res://assets/music/arpmedia-retro-arcade-game-music-577821.mp3"),
	preload("res://assets/music/the_mountain-hip-hop-instrumental-628392.mp3"),
	preload("res://assets/music/nickpanek-k-pop-rush-upbeat-amp-energetic-instrumental-404669.mp3"),
	preload("res://assets/music/echobrainz-latin-fiesta-637055.mp3"),
	preload("res://assets/music/pink_sound-human-masks-608864.mp3"),
	preload("res://assets/music/alexgrohl-sad-soul-hip-hop-185750.mp3"),
	preload("res://assets/music/desifreemusic-primitive-battle-groove-taiko-491389.mp3"),
]
# The name shown on the music button for each song (same order as songs).
@export var song_names: Array[String] = ["Arcade", "Hip-hop", "K-pop", "Latin", "Masks", "Sad Soul", "Taiko"]
# How fast each song is, in beats per minute, and how many seconds into it the first beat falls (same
# order as songs). The rounds move on these beats. If a song feels early or late, change its first
# beat by 0.02 at a time: bigger is later.
@export var song_bpms: Array[float] = [107.0, 88.0, 85.0, 80.0, 110.0, 70.0, 72.5]
@export var song_first_beats: Array[float] = [0.031, 0.034, 0.157, 0.025, 0.166, 0.026, 0.182]
# The song each of Chapters 2 to 4 switches to when it begins, by name. Chapter 1 keeps the song picked on the menu.
# The music button can still swap it, and that pick lasts until the next chapter.
# Space kept free on each side of the music button's text, in pixels (both sides together).
@export var music_button_padding: float = 20.0
@export var chapter_songs: Array[String] = ["", "Masks", "Sad Soul", "Taiko"]
# Changing the song: a quick, quiet record scratch, and you nod along to the new beat this many times.
@export var scratch_sound: AudioStream = preload("res://assets/sounds/game/scratch.wav")
@export_range(-40.0, 6.0, 0.5) var scratch_volume_db: float = -10.0
@export_range(0, 16, 1) var nods: int = 4
@export_group("")

# Which of the songs is playing.
var song_index: int = 0
# Which chapter is playing, 1 to 4.
var chapter: int = 1:
	set(value):
		if is_node_ready() and value > chapter:
			finish_chapter()
		if is_node_ready():
			rhythm.forget_stats()
		chapter = value
		# Each new chapter (and each retry of one) offers the song switch once.
		if is_node_ready() and chapter > 1:
			var index := song_names.find(chapter_songs[chapter - 1]) if chapter - 1 < chapter_songs.size() else -1
			if index >= 0:
				song_index = index
				_play_song()
			music_button.show()
# Friend defends the newcomer on the first failure only, not every retry.
var friend_defense_played: bool = false
# The player picked a new colour or shape on the start menu, so the lane icons need redrawing.
var _look_changed: bool = false
# Everything needed to replay the current chapter from its first round after Game Over.
var _checkpoint: Dictionary = {}


func _ready() -> void:
	votes.setup()
	votes.odd_one_out = chapters[1].get_node_or_null(chapters[1].odd_one_out_path) as Node2D
	rhythm.response_beat.connect(func(index: int, action: StringName) -> void: current_chapter().on_response_beat(index, action))
	rhythm.beat_judged.connect(func(index: int, result: String, action: StringName) -> void: current_chapter().on_beat_judged(index, result, action))
	rhythm.hold_started.connect(func(index: int, action: StringName) -> void: current_chapter().on_hold_started(index, action))
	rhythm.response_started.connect(func() -> void: current_chapter().on_response_started())
	rhythm.round_finished.connect(_on_round_finished)
	# The button stays up while the Leader shows the next round, and hides when it's the player's turn.
	rhythm.response_started.connect(music_button.hide)
	music_button.pressed.connect(_next_song)
	chapters[0].load_round(0)
	play_pose(&"default")
	player.rhythm_action.connect(rhythm.on_rhythm_action)
	player.pointed_at.connect(func(_target: Node2D) -> void: votes.update_vote_icons())
	menu.look_changed.connect(func(_colour: Color, _shape: StringName) -> void: _look_changed = true)
	# Start menu: only the table and the player are visible until START is clicked.
	_show_gameplay(false)
	_remember_last_ending()
	# Let the player try their gestures while sitting at the menu.
	player.free_gesturing_enabled = true
	# Music starts on the menu so the volume sliders can be heard. On web, browsers keep it
	# silent until the first click, then Godot resumes it automatically.
	# Start on the song picked last time. A name that's no longer in the list falls back to the first song.
	song_index = maxi(song_names.find(GlobalAudio.song_name), 0)
	_play_song()
	if not lane.is_node_ready():
		await lane.ready
	await lane.prepare_icons()
	player.set_pointing_pressure(votes.pointing_npc_animations.size(), votes.npc_animations.size())
	player.reset_gesture_feedback()
	# The menu hides itself and handles Friend's wave (main_menu.gd).
	if not menu.started:
		await menu.start_pressed
	camera.view = &"game"
	music_button.hide()
	if _look_changed:
		await lane.refresh_player_icons()
	player.free_gesturing_enabled = false
	player.perform_rhythm_action(&"rest")
	if menu.start_chapter > 1:
		_start_from_chapter(menu.start_chapter)
		return
	# Intro: Friend arrives and talks with the player, then the Leader appears,
	# and the rest of the group joins after the intro dialogue.
	# The bar stays hidden until a round starts (rhythm.gd shows it).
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
	await dialogue.play_line(&"Introduction")
	await dialogue.wait_until_finished()
	for animation in votes.npc_animations:
		_pop_in(animation.get_parent())
		await get_tree().create_timer(intro_pop_gap).timeout
	save_checkpoint()
	rhythm.restart()


# You picked a later chapter on the menu: everyone comes to the table the way you left them, and it begins.
func _start_from_chapter(number: int) -> void:
	chapter_saves.bring_back(number)
	chapter_label.text = ""
	chapter_label.visible = true
	for character: Node2D in votes.seats:
		if character != player and not character.visible:
			_pop_in(character)
			await get_tree().create_timer(intro_pop_gap).timeout
	await get_tree().create_timer(intro_pop_duration).timeout
	chapters[number - 1].start()


func _next_song() -> void:
	song_index = posmod(song_index + 1, songs.size())
	GlobalAudio.playSound(scratch_sound, true, scratch_volume_db)
	_play_song()
	stage_effects.nod(nods)
	GlobalAudio.song_name = song_names[song_index]
	GlobalAudio.saveVolumes()
	# The new song has its own speed, so a round that's still being shown starts over on it.
	if rhythm.is_processing() and rhythm.phase != &"response":
		rhythm.restart()


func song_bpm() -> float:
	return song_bpms[song_index] if song_index < song_bpms.size() else 100.0


func song_first_beat() -> float:
	return song_first_beats[song_index] if song_index < song_first_beats.size() else 0.0


func _play_song() -> void:
	# Swaps the music straight away so the player hears their pick; the next rounds keep it.
	GlobalAudio.playMusic(songs[song_index], music_volume_db)
	# get_node, not .label: this can run before the button itself is ready.
	var label: RichTextLabel = music_button.get_node("RichTextLabel")
	# ADELIA has no real numbers or signs, so signs use the other font ([i] in the theme).
	label.text = "Music[i]:[/i] " + song_names[song_index]
	# Long names are drawn smaller so they stay on one line inside the button.
	label.remove_theme_font_size_override(&"normal_font_size")
	var font := label.get_theme_font(&"normal_font")
	var size := label.get_theme_font_size(&"normal_font_size")
	var room := music_button.custom_minimum_size.x - music_button_padding
	while size > 8 and font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > room:
		size -= 1
	label.add_theme_font_size_override(&"normal_font_size", size)


func current_chapter() -> Node:
	return chapters[chapter - 1]


func _on_round_finished(failed: bool) -> void:
	# Mistake faces last for the whole round, and end here.
	votes.end_mistake_faces()
	votes.fade_excluded()
	if failed:
		player.show_round_failed()
		current_chapter().on_round_failed()
	else:
		player.show_round_cleared(current_chapter().someone_is_bullied())
		votes.forgive_one_accuser()
		if not current_chapter().someone_is_bullied() and not votes.singled_out:
			votes.hop(player)
		current_chapter().on_round_cleared()


# How many people have popped in, for the next note.
var _popped_in: int = 0


func _pop_in(character: Node2D) -> void:
	# Appear with a quick overshoot "pop", growing from nothing to the character's own scale.
	if not intro_note_pitches.is_empty():
		Juice.play(intro_note, intro_note_pitches[mini(_popped_in, intro_note_pitches.size() - 1)], intro_note_volume_db)
	_popped_in += 1
	var full_scale := character.scale
	character.scale = Vector2.ZERO
	character.visible = true
	var tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(character, "scale", full_scale, intro_pop_duration)


# The menu remembers how the last game ended: Friend still sits with you if you stayed together.
func _remember_last_ending() -> void:
	if GlobalAudio.last_ending == "together" and votes.friend != null:
		votes.friend.visible = true


func _show_gameplay(visible_now: bool) -> void:
	# Everything except the table and the player.
	if not votes.friend_animations.is_empty():
		votes.friend_animations[0].get_parent().visible = visible_now
	leader_animation.get_parent().visible = visible_now
	for animation in votes.npc_animations:
		animation.get_parent().visible = visible_now
	if not visible_now:
		lane.visible = false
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
	if not friend_defense_played:
		friend_defense_played = true
		stage_effects.relief(votes.friend)
		await dialogue.play_line(&"FriendDefense")
		await dialogue.wait_until_finished()
	await dialogue.play_line(&"TryAgain")
	await dialogue.wait_until_finished()
	rhythm.restart()


func game_over(line: StringName = &"GameOver") -> void:
	# The player has been singled out. Show it, then offer to replay this chapter.
	rhythm.phase = &"game_over"
	music_button.hide()
	player.free_gesturing_enabled = false
	await dialogue.play_line(line)
	await dialogue.wait_until_finished()
	reflection_screen.show_reflection("Game Over", "Try again", _restart_chapter)


func save_checkpoint() -> void:
	chapter_saves.remember(chapter)
	var positions := {}
	var colors := {}
	var faces := {}
	var greys := {}
	for character in votes.seats:
		greys[character] = character.get_node("FaceSprites").grey
		positions[character] = character.global_position
		colors[character] = character.modulate
		faces[character] = votes.resting_face(character.get_node("FaceSprites"))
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
		"greys": greys,
		"player_gave_in": player.gave_in,
		"player_times_quiet": player.times_quiet,
		"player_stood_up": player.stood_up,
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
	player.gave_in = _checkpoint.player_gave_in
	player.times_quiet = _checkpoint.player_times_quiet
	player.stood_up = _checkpoint.player_stood_up
	choice.reset()
	votes.forget_votes()
	group_free = false
	for each_chapter in chapters:
		each_chapter.reset()
	for character in votes.seats:
		character.global_position = _checkpoint.positions[character]
		character.modulate = _checkpoint.colors[character]
		character.get_node("FaceSprites").fade_to_grey(_checkpoint.greys[character], 0.01)
		character.get_node("FaceSprites").set_default_face_expression(_checkpoint.faces[character])
		var animation := character.get_node_or_null("AnimationPlayer") as AnimationPlayer
		if animation != null and character != player:
			Poses.play(animation, &"default")
	play_pose(&"default")
	player.set_pointing_pressure(0, votes.npc_animations.size())
	votes.clear_selections()
	current_chapter().load_round(0)
	await current_chapter().before_first_round()
	rhythm.restart()


# False while the group is under the Leader's control: stiff, in perfect sync, no joy.
# True once the mask falls off: they loosen up, laugh, and scream with joy at a Perfect round.
var group_free: bool = false
# The faces the group picks from once they are free.
@export var free_faces: Array[StringName] = [&"joyful", &"cheery", &"grin", &"content"]


func free_the_group() -> void:
	group_free = true
	for animation in votes.npc_animations + votes.friend_animations:
		animation.get_parent().get_node("FaceSprites").set_default_face_expression(free_faces.pick_random())


# How many cracks the Leader's mask has: one more each time the player stands up for someone.
var mask_cracks: int = 0


# A new crack in the Leader's mask (Mask/Crack1, Crack2, Crack3 in leader.tscn), with a small shake.
func crack_leader_mask() -> void:
	var mask := leader_animation.get_parent().get_node_or_null("Body/Mask") as Node2D
	if mask == null or not mask.visible:
		return
	if not _show_crack(mask):
		return
	var sound := GlobalAudio.playSound(GlobalAudio.CORRECT_BEAT, false, -6.0)
	if sound != null:
		sound.pitch_scale = 0.55
	var home := mask.position
	var shake := mask.create_tween()
	for i in 4:
		shake.tween_property(mask, "position", home + Vector2(8.0 if i % 2 == 0 else -8.0, 0.0), 0.04)
	shake.tween_property(mask, "position", home, 0.04)


# The next crack, without the shake (when you start from a later chapter).
func show_mask_crack() -> void:
	_show_crack(leader_animation.get_parent().get_node_or_null("Body/Mask"))


func _show_crack(mask: Node2D) -> bool:
	mask_cracks += 1
	var crack := mask.get_node_or_null("Crack%d" % mask_cracks) as CanvasItem if mask != null else null
	if crack != null:
		crack.show()
	return crack != null


# Unlocks an accessory and says so at the top of the screen, the first time only.
func unlock(accessory: StringName) -> void:
	if GlobalAudio.unlock_accessory(String(accessory)):
		$"../Screen/UnlockToast".announce(accessory)


# At the end of each chapter: your rank, and the accessories for playing it well. Only the first call counts.
func finish_chapter() -> void:
	var stats: Dictionary = rhythm.chapter_stats
	if stats.beats <= 0:
		return
	rhythm.forget_stats()
	chapter_saves.give_rank(chapter, stats)
	if stats.misses == 0:
		unlock(&"sunglasses")
		if stats.perfects >= stats.beats:
			unlock(&"headphones")


# Saves which ending was found (and who was voted out), and hands out the accessories for it.
func record_ending(ending: String) -> void:
	finish_chapter()
	var gone := ""
	for character in votes.excluded:
		gone = character.name
	GlobalAudio.find_ending(ending, gone)
	match ending:
		"together":
			unlock(&"party_hat")
		"one_of_us":
			unlock(&"mask")
		"alone":
			unlock(&"raincloud")
	# The crown is for finding all of them.
	if GlobalAudio.endings_found.size() >= 4:
		unlock(&"crown")


func show_reflection(line_name: StringName) -> void:
	# The ReflectionScreen node lives in Main.tscn under Screen, hidden until now.
	chapter_label.text = ""
	music_button.hide()
	reflection_screen.show_reflection(String(dialogue.messages.get_message(line_name).get("text", "")))
