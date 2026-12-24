extends Node

# Preloaded sounds can be reused anywhere through GlobalAudio.
# A soft record scratch for a wrong or missed beat (the old buzzer felt too harsh).
const ERROR_MISTAKE: AudioStream = preload("res://assets/sounds/game/miss.wav")
# A snare drum for a beat you land, so your presses join the music.
const CORRECT_BEAT: AudioStream = preload("res://assets/sounds/game/hit.wav")
# A little glockenspiel sparkle played on top of the drum for a Perfect.
const PERFECT_SPARKLE: AudioStream = preload("res://assets/sounds/game/gesture_finger_heart.wav")
# A quiet tick on each beat while the Leader shows the pattern.
const BEAT_TICK: AudioStream = preload("res://assets/sounds/game/beat_tick.wav")
# A short jingle when a round is cleared, and a happy cheer when everyone gets it all Perfect.
const ROUND_CLEAR: AudioStream = preload("res://assets/sounds/game/round_clear.wav")
const PERFECT_CHEER: AudioStream = preload("res://assets/sounds/game/cheer.wav")
# A soft tick when the mouse moves onto a menu button.
const HOVER: AudioStream = preload("res://assets/sounds/game/hover.wav")
const MISTAKE_SOUNDS: Array[AudioStream] = [ERROR_MISTAKE]
const BACKGROUND_MUSIC: AudioStream = preload("res://assets/music/arpmedia-retro-arcade-game-music-577821.mp3")
const COUNTDOWN: AudioStream = preload("res://assets/music/freesound_community-arcade-countdown-7007-3-2-1-beep.mp3")
# Plays while dialogue text is typing out.
const TALKING: AudioStream = preload("res://assets/music/u_xg7ssi08yr-cartoon-phone-babble-404405.mp3")

# Music keeps playing across scene reloads (Play Again, Game Over) because GlobalAudio is an autoload.
var _music_player: AudioStreamPlayer
# The music's normal volume, so a dip or fade can return to it.
var _music_volume_db: float = -10.0
var _dip_tween: Tween

# Volumes from the settings screen, saved between sessions (browser storage on web).
const SETTINGS_PATH := "user://settings.cfg"
const VOLUME_BUSES: Array[StringName] = [&"Master", &"Music", &"SFX"]

# Easy mode from the settings screen, saved in the same file. Rhythm and Chapter 1 read it.
# Highest volume the settings sliders allow (1.0 is 100%). Must match their max_value in Main.tscn.
const MAX_VOLUME := 1.2
var easy_mode: bool = false
# The player's look from the YOU panel, saved in the same file. The start menu applies it.
# The player's colour on the colour wheel (0 to 1). 0.627 is the original blue.
var player_hue: float = 0.627
var player_shape: StringName = &"circle"
# The pattern behind everything, by its name (the list is on Backdrop/Background).
var background_pattern: String = "Dots"
# What everyone calls you, from the YOU page. Empty means they call you Kiddo.
const NO_NAME := "Kiddo"
var player_name: String = ""
# The song picked with the in-game music button, saved by its name (like "K-pop").
var song_name: String = "Arcade"
# More settings, saved in the same file.
# Seconds the beat is shifted to match slow speakers or Bluetooth (from the tap test).
var audio_offset: float = 0.0
# Turns off beat flashes, swaying, sparkles and screen effects.
var reduce_motion: bool = false
# Dialogue speed: 0 slow, 1 normal, 2 fast, 3 instant.
var text_speed: int = 1
var fullscreen: bool = false
# Show the key letters under the gestures on the bar.
var show_key_letters: bool = true
# Perfect, Good and Miss in colours that colour-blind players can tell apart.
var colour_blind: bool = false
# The player's own keys: gesture name -> physical keycode. Empty means the usual keys.
var key_bindings: Dictionary = {}
# Endings found and accessories unlocked, plus the accessory being worn ("" for none).
var endings_found: Array[String] = []
var accessories_unlocked: Array[String] = []
var accessory: String = ""
# How the last playthrough ended, and who was voted out, so the menu can remember.
var last_ending: String = ""
var last_excluded: String = ""
# Who was voted out in each ending found: ending -> character name ("" when nobody was).
var ending_excluded: Dictionary = {}
# The chapters where the player got a whole round Perfect at least once.
var perfect_round_chapters: Array[int] = []
# The names of the people you sat with. From then on they show their own colour, shape and name, in every game.
var known_people: Array[String] = []
# How each chapter began the last time you got there, and your best rank in each (S, A or B). Both by its number.
# RoundController/ChapterSaves fills them in.
var chapter_starts: Dictionary = {}
var chapter_ranks: Dictionary = {}
# The lines you have read, each as a short number made from its words, so you can skip them next time (dialogue.gd).
var _read_lines: Dictionary = {}


func _ready() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return
	for bus in VOLUME_BUSES:
		# Older saves allowed up to 2.0; the sliders now stop at MAX_VOLUME (120%).
		setBusVolume(bus, minf(float(config.get_value("audio", String(bus), 1.0)), MAX_VOLUME))
	easy_mode = config.get_value("gameplay", "easy_mode", false)
	player_hue = float(config.get_value("look", "hue", 0.627))
	player_shape = StringName(config.get_value("look", "shape", "circle"))
	player_name = String(config.get_value("look", "name", ""))
	background_pattern = config.get_value("look", "background", "Dots")
	song_name = config.get_value("music", "song", "Arcade")
	audio_offset = float(config.get_value("gameplay", "audio_offset", 0.0))
	reduce_motion = config.get_value("screen", "reduce_motion", false)
	text_speed = int(config.get_value("gameplay", "text_speed", 1))
	fullscreen = config.get_value("screen", "fullscreen", false)
	show_key_letters = config.get_value("gameplay", "show_key_letters", true)
	colour_blind = config.get_value("screen", "colour_blind", false)
	key_bindings = config.get_value("gameplay", "key_bindings", {})
	endings_found.assign(config.get_value("progress", "endings", []))
	accessories_unlocked.assign(config.get_value("progress", "accessories", []))
	accessory = config.get_value("look", "accessory", "")
	last_ending = config.get_value("progress", "last_ending", "")
	last_excluded = config.get_value("progress", "last_excluded", "")
	ending_excluded = config.get_value("progress", "ending_excluded", {})
	perfect_round_chapters.assign(config.get_value("progress", "perfect_round_chapters", []))
	known_people.assign(config.get_value("progress", "known_people", []))
	chapter_starts = config.get_value("progress", "chapter_starts", {})
	chapter_ranks = config.get_value("progress", "chapter_ranks", {})
	for line: int in config.get_value("progress", "read_lines", PackedInt64Array()):
		_read_lines[line] = true
	apply_fullscreen()
	apply_key_bindings()


# Volume as 0 (muted) to 1 (full), the way the settings sliders show it.
func getBusVolume(bus: StringName) -> float:
	var index := AudioServer.get_bus_index(bus)
	if index < 0 or AudioServer.is_bus_mute(index):
		return 0.0
	return db_to_linear(AudioServer.get_bus_volume_db(index))


func setBusVolume(bus: StringName, volume: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index < 0:
		return
	AudioServer.set_bus_mute(index, volume <= 0.0)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(volume, 0.0001)))


# Saves the volumes, easy mode, the player's look and their song together.
func saveVolumes() -> void:
	var config := ConfigFile.new()
	for bus in VOLUME_BUSES:
		config.set_value("audio", String(bus), getBusVolume(bus))
	config.set_value("gameplay", "easy_mode", easy_mode)
	config.set_value("look", "hue", player_hue)
	config.set_value("look", "shape", String(player_shape))
	config.set_value("look", "name", player_name)
	config.set_value("look", "background", background_pattern)
	config.set_value("music", "song", song_name)
	config.set_value("gameplay", "audio_offset", audio_offset)
	config.set_value("screen", "reduce_motion", reduce_motion)
	config.set_value("gameplay", "text_speed", text_speed)
	config.set_value("screen", "fullscreen", fullscreen)
	config.set_value("gameplay", "show_key_letters", show_key_letters)
	config.set_value("screen", "colour_blind", colour_blind)
	config.set_value("gameplay", "key_bindings", key_bindings)
	config.set_value("progress", "endings", endings_found)
	config.set_value("progress", "accessories", accessories_unlocked)
	config.set_value("look", "accessory", accessory)
	config.set_value("progress", "last_ending", last_ending)
	config.set_value("progress", "last_excluded", last_excluded)
	config.set_value("progress", "ending_excluded", ending_excluded)
	config.set_value("progress", "perfect_round_chapters", perfect_round_chapters)
	config.set_value("progress", "known_people", known_people)
	config.set_value("progress", "chapter_starts", chapter_starts)
	config.set_value("progress", "chapter_ranks", chapter_ranks)
	config.set_value("progress", "read_lines", PackedInt64Array(_read_lines.keys()))
	config.save(SETTINGS_PATH)


# Your name in a line. A bracket in it would start a BBCode tag, so it is written as [lb].
func shown_name() -> String:
	var written := player_name.strip_edges()
	return NO_NAME if written == "" else written.replace("[", "[lb]")


# --- Who you know ---

# You came with Friend, so Friend you know from the start.
func knows(person: String) -> bool:
	return person == "Friend" or person in known_people


func get_to_know(person: String) -> void:
	if not knows(person):
		known_people.append(person)
		saveVolumes()


# --- Lines you have read ---

func has_read(text: String) -> bool:
	return _read_lines.has(text.hash())


# Kept in the save the next time something else is saved, which every chapter does.
func remember_line(text: String) -> void:
	_read_lines[text.hash()] = true


# --- Photo album ---
# Each photo from a break is saved as a picture next to the settings, one for each person.

func photo_path(person: String) -> String:
	return "user://photo_%s.png" % person.to_lower().validate_filename()


func save_photo(person: String, picture: Image) -> void:
	picture.save_png(photo_path(person))


# Null when you haven't sat with them yet.
func load_photo(person: String) -> Texture2D:
	if not FileAccess.file_exists(photo_path(person)):
		return null
	var picture := Image.load_from_file(photo_path(person))
	return ImageTexture.create_from_image(picture) if picture != null else null


func apply_fullscreen() -> void:
	# The web version can only go fullscreen after a click, so it is left to the browser there.
	if OS.has_feature("web"):
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)


# Gives each gesture the key the player chose (Settings > Play > Change keys).
func apply_key_bindings() -> void:
	for action in key_bindings:
		if not InputMap.has_action(action):
			continue
		InputMap.action_erase_events(action)
		var event := InputEventKey.new()
		event.physical_keycode = int(key_bindings[action])
		InputMap.action_add_event(action, event)


func set_key(action: StringName, keycode: int) -> void:
	# A key already used by another gesture moves to this one, so no two gestures share a key.
	for other in InputMap.get_actions():
		if other == action or other.begins_with("ui_"):
			continue
		for event in InputMap.action_get_events(other):
			if event is InputEventKey and event.physical_keycode == keycode:
				InputMap.action_erase_event(other, event)
				key_bindings.erase(other)
	key_bindings[action] = keycode
	apply_key_bindings()


# The key a gesture uses now, like "D".
func key_name(action: StringName) -> String:
	if not InputMap.has_action(action):
		return "?"
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			var code: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
			var name := OS.get_keycode_string(code)
			# Short signs for the punctuation keys, so they fit on the bar.
			var short := {"Semicolon": ";", "Comma": ",", "Period": ".", "Slash": "/", "Apostrophe": "'", "BracketLeft": "[", "BracketRight": "]", "Minus": "-", "Equal": "="}
			return short.get(name, name)
	return "-"


# True when the player picked their own key for this gesture.
func has_custom_key(action: StringName) -> bool:
	return key_bindings.has(action)


# Puts back the keys from Project Settings.
func reset_key_bindings() -> void:
	key_bindings.clear()
	InputMap.load_from_project_settings()


# Records a found ending and unlocks its accessory. Returns true the first time.
func find_ending(ending: String, excluded_name: String = "") -> bool:
	last_ending = ending
	last_excluded = excluded_name
	ending_excluded[ending] = excluded_name
	var first := ending not in endings_found
	if first:
		endings_found.append(ending)
	saveVolumes()
	return first


func unlock_accessory(name: String) -> bool:
	if name == "" or name in accessories_unlocked:
		return false
	accessories_unlocked.append(name)
	saveVolumes()
	return true


# Each sound gets its own player so simultaneous sounds do not cut each other off.
# Pass false as the second argument when you want the original pitch.
func playSound(sound_sfx: AudioStream, vary_pitch: bool = true, volume_db: float = 0.0, bus: StringName = &"SFX") -> AudioStreamPlayer:
	if sound_sfx == null:
		return null
	var sound_player := AudioStreamPlayer.new()
	sound_player.stream = sound_sfx
	sound_player.volume_db = volume_db
	sound_player.bus = bus
	sound_player.pitch_scale = randomizePitch() if vary_pitch else 1.0
	add_child(sound_player)
	sound_player.finished.connect(sound_player.queue_free)
	sound_player.play()
	return sound_player


# Small pitch changes keep repeated effects varied without changing them too much.
func randomizePitch(min_pitch: float = 0.95, max_pitch: float = 1.05) -> float:
	var lower := maxf(0.01, minf(min_pitch, max_pitch))
	var upper := maxf(lower, maxf(min_pitch, max_pitch))
	return randf_range(lower, upper)


func playMusic(music: AudioStream, volume_db: float = -10.0) -> void:
	# Loops one track. Calling it again with the same track leaves it playing.
	if _music_player == null:
		_music_player = AudioStreamPlayer.new()
		_music_player.bus = &"Music"
		add_child(_music_player)
	if _music_player.stream == music and _music_player.playing:
		return
	if music is AudioStreamMP3:
		music.loop = true
	_music_player.stream = music
	_music_volume_db = volume_db
	_music_player.volume_db = volume_db
	_music_player.play()


# Briefly turns the music down, then back up (used on a miss so it stings a little).
func dipMusic(drop_db: float = 8.0, seconds: float = 0.5) -> void:
	if _music_player == null or not _music_player.playing:
		return
	if _dip_tween != null and _dip_tween.is_valid():
		_dip_tween.kill()
	_music_player.volume_db = _music_volume_db - drop_db
	_dip_tween = create_tween()
	_dip_tween.tween_property(_music_player, "volume_db", _music_volume_db, seconds).set_ease(Tween.EASE_OUT)


# Fades the music out or back in without stopping it, so the song keeps its place (the silent round).
func fadeMusic(silent: bool, seconds: float = 0.4) -> void:
	if _music_player == null:
		return
	if _dip_tween != null and _dip_tween.is_valid():
		_dip_tween.kill()
	_dip_tween = create_tween()
	_dip_tween.tween_property(_music_player, "volume_db", -60.0 if silent else _music_volume_db, seconds)


# Makes the music soft and far away, like through a wall (the lullaby round), or clear again.
# Adds a low-pass filter to the Music bus the first time.
var _muffle: AudioEffectLowPassFilter
var _muffle_tween: Tween


func muffleMusic(on: bool, cutoff_hz: float = 900.0, seconds: float = 1.0) -> void:
	var bus := AudioServer.get_bus_index(&"Music")
	if bus < 0:
		return
	if _muffle == null:
		_muffle = AudioEffectLowPassFilter.new()
		_muffle.cutoff_hz = 20000.0
		AudioServer.add_bus_effect(bus, _muffle)
	if _muffle_tween != null and _muffle_tween.is_valid():
		_muffle_tween.kill()
	_muffle_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_muffle_tween.tween_property(_muffle, "cutoff_hz", cutoff_hz if on else 20000.0, seconds)


func playMistake() -> void:
	# Pick one effect per mistake rather than playing both on top of each other.
	playSound(MISTAKE_SOUNDS.pick_random())


# How far into the song the speakers are, in seconds, or -1 when no music is playing.
func musicPosition() -> float:
	if _music_player == null or not _music_player.playing or _music_player.stream_paused:
		return -1.0
	return maxf(_music_player.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency(), 0.0)


# One beep of the countdown, so the count can follow the song's speed. last is the final, higher one.
func playCountBeep(last: bool) -> void:
	var beep := playSound(COUNTDOWN, false, -16.0)
	# Where each beep starts inside the sound file, in seconds.
	beep.play(2.66 if last else 0.04)
	var fade := beep.create_tween()
	fade.tween_property(beep, "volume_db", -60.0, 0.08).set_delay(0.3)
	fade.tween_callback(beep.queue_free)
