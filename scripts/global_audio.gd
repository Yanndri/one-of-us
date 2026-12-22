extends Node

# Preloaded sounds can be reused anywhere through GlobalAudio.
const ERROR_MISTAKE: AudioStream = preload("res://assets/music/lesiakower-error-mistake-sound-effect-incorrect-answer-437420.mp3")
const CORRECT_BEAT: AudioStream = preload("res://assets/music/universfield-clear-bell-chime-487898.mp3")
const MISTAKE_SOUNDS: Array[AudioStream] = [ERROR_MISTAKE]
const BACKGROUND_MUSIC: AudioStream = preload("res://assets/music/arpmedia-retro-arcade-game-music-577821.mp3")
const COUNTDOWN: AudioStream = preload("res://assets/music/freesound_community-arcade-countdown-7007-3-2-1-beep.mp3")
# Plays while dialogue text is typing out.
const TALKING: AudioStream = preload("res://assets/music/u_xg7ssi08yr-cartoon-phone-babble-404405.mp3")

# Music keeps playing across scene reloads (Play Again, Game Over) because GlobalAudio is an autoload.
var _music_player: AudioStreamPlayer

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
# The song picked with the in-game music button, saved by its name (like "K-pop").
var song_name: String = "Arcade"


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
	song_name = config.get_value("music", "song", "Arcade")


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
	config.set_value("music", "song", song_name)
	config.save(SETTINGS_PATH)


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
	_music_player.volume_db = volume_db
	_music_player.play()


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
