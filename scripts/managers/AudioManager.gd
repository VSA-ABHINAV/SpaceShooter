## AudioManager.gd
## Autoload handling music playback, crossfading, SFX routing, voice limiting, and cooldowns.
extends Node

const MENU_THEME_PATH: String = "res://assets/audio/music/menu_theme.ogg"
const GAMEPLAY_THEME_PATH: String = "res://assets/audio/music/gameplay_theme.ogg"

const SFX_MAP: Dictionary = {
	"laser_player": "res://SpaceShooterRedux/Bonus/sfx_laser1.ogg",
	"laser_rapid": "res://SpaceShooterRedux/Bonus/sfx_laser1.ogg",
	"laser_spread": "res://SpaceShooterRedux/Bonus/sfx_laser2.ogg",
	"laser_enemy": "res://SpaceShooterRedux/Bonus/sfx_laser2.ogg",
	"player_hit": "res://SpaceShooterRedux/Bonus/sfx_shieldDown.ogg",
	"player_death": "res://SpaceShooterRedux/Bonus/sfx_lose.ogg",
	"shield_up": "res://SpaceShooterRedux/Bonus/sfx_shieldUp.ogg",
	"shield_break": "res://SpaceShooterRedux/Bonus/sfx_shieldDown.ogg",
	"enemy_death_chaser": "res://SpaceShooterRedux/Bonus/sfx_zap.ogg",
	"enemy_death_swarm": "res://SpaceShooterRedux/Bonus/sfx_zap.ogg",
	"enemy_death_shooter": "res://SpaceShooterRedux/Bonus/sfx_twoTone.ogg",
	"enemy_death_tank": "res://SpaceShooterRedux/Bonus/sfx_zap.ogg",
	"boss_telegraph": "res://SpaceShooterRedux/Bonus/sfx_twoTone.ogg",
	"boss_charge": "res://SpaceShooterRedux/Bonus/sfx_zap.ogg",
	"boss_radial": "res://SpaceShooterRedux/Bonus/sfx_laser2.ogg",
	"boss_death": "res://SpaceShooterRedux/Bonus/sfx_lose.ogg",
	"powerup_pickup": "res://SpaceShooterRedux/Bonus/sfx_twoTone.ogg",
	"xp_pickup": "res://SpaceShooterRedux/Bonus/sfx_twoTone.ogg",
	"level_up": "res://SpaceShooterRedux/Bonus/sfx_twoTone.ogg",
	"upgrade_chosen": "res://SpaceShooterRedux/Bonus/sfx_shieldUp.ogg",
	"ui_hover": "res://SpaceShooterRedux/Bonus/sfx_zap.ogg",
	"ui_click": "res://SpaceShooterRedux/Bonus/sfx_twoTone.ogg",
	"game_over": "res://SpaceShooterRedux/Bonus/sfx_lose.ogg",
	"new_high_score": "res://SpaceShooterRedux/Bonus/sfx_twoTone.ogg"
}

# Music Players for crossfading
var _music_player_a: AudioStreamPlayer
var _music_player_b: AudioStreamPlayer
var _active_music_player: AudioStreamPlayer = null
var _current_track_path: String = ""
var _crossfade_tween: Tween = null

## The headless display server uses the Dummy audio driver, which never mixes
## audio. Playbacks started there are never advanced or released, so Godot
## reports them as leaked ObjectDB instances at exit. Track state normally but
## skip actual playback when running headless (CI, scripted verification).
var _audio_playback_active: bool = true
var _is_shutting_down: bool = false

# SFX Pooling & Cooldowns
const MAX_SFX_VOICES: int = 16
const COOLDOWN_DEFAULT: float = 0.05
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_2d_players: Array[AudioStreamPlayer2D] = []
var _sfx_cooldowns: Dictionary = {} # sound_name -> last_play_time_msec
var _loaded_streams: Dictionary = {} # path -> AudioStream

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().auto_accept_quit = false
	_audio_playback_active = DisplayServer.get_name() != "headless" and not _is_throwaway_run()
	_setup_music_players()
	_setup_sfx_pools()
	_preload_audio()

## Releases every stream and playback before the engine tears down the audio
## server. Without this, OGG music playbacks are still referenced at exit and
## Godot reports leaked ObjectDB instances / resources still in use.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		shutdown_and_quit(0)
	elif what == NOTIFICATION_PREDELETE:
		_shutdown_audio()

## Quits gracefully: stops audio first, then gives the audio server a couple of
## frames to release stopped playbacks before the engine shuts down. Calling
## `get_tree().quit()` directly can race the audio thread and leak playbacks.
func shutdown_and_quit(exit_code: int = 0) -> void:
	if _is_shutting_down:
		return
	_is_shutting_down = true
	_shutdown_audio()
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().quit(exit_code)

## True when the active audio driver can actually mix playback. Headless runs
## use the Dummy driver, which never advances playbacks; starting one there
## would leave leaked engine objects behind at exit.
func is_playback_available() -> bool:
	return _audio_playback_active

## `--quit-after N` exits without any shutdown notification, so a live music
## playback can still be registered in the audio server and be reported as a
## leak. These are throwaway automation runs, so audio is skipped entirely.
func _is_throwaway_run() -> bool:
	for arg in OS.get_cmdline_args():
		if arg == "--quit-after" or arg.begins_with("--quit-after="):
			return true
	for arg in OS.get_cmdline_user_args():
		if arg == "--quit-after" or arg.begins_with("--quit-after="):
			return true
	return false

func _exit_tree() -> void:
	_shutdown_audio()

func _shutdown_audio() -> void:
	if _crossfade_tween and _crossfade_tween.is_valid():
		_crossfade_tween.kill()
	_crossfade_tween = null

	for player in [_music_player_a, _music_player_b]:
		if is_instance_valid(player):
			player.stop()
			player.stream = null
	_music_player_a = null
	_music_player_b = null
	_active_music_player = null
	_current_track_path = ""

	for player in _sfx_players:
		if is_instance_valid(player):
			player.stop()
			player.stream = null
	for player in _sfx_2d_players:
		if is_instance_valid(player):
			player.stop()
			player.stream = null

	_sfx_players.clear()
	_sfx_2d_players.clear()
	_sfx_cooldowns.clear()
	_loaded_streams.clear()

func _setup_music_players() -> void:
	_music_player_a = AudioStreamPlayer.new()
	_music_player_a.name = "MusicPlayerA"
	_music_player_a.bus = &"Music"
	_music_player_a.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_music_player_a)

	_music_player_b = AudioStreamPlayer.new()
	_music_player_b.name = "MusicPlayerB"
	_music_player_b.bus = &"Music"
	_music_player_b.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_music_player_b)

func _setup_sfx_pools() -> void:
	for i in range(MAX_SFX_VOICES):
		var p = AudioStreamPlayer.new()
		p.name = "SFXPlayer_%d" % i
		p.bus = &"SFX"
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(p)
		_sfx_players.append(p)
		
		var p2d = AudioStreamPlayer2D.new()
		p2d.name = "SFX2DPlayer_%d" % i
		p2d.bus = &"SFX"
		p2d.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(p2d)
		_sfx_2d_players.append(p2d)

func _preload_audio() -> void:
	for key in SFX_MAP:
		var path = SFX_MAP[key]
		if not _loaded_streams.has(path):
			if ResourceLoader.exists(path):
				_loaded_streams[path] = load(path)
	
	if ResourceLoader.exists(MENU_THEME_PATH):
		_loaded_streams[MENU_THEME_PATH] = load(MENU_THEME_PATH)
	if ResourceLoader.exists(GAMEPLAY_THEME_PATH):
		_loaded_streams[GAMEPLAY_THEME_PATH] = load(GAMEPLAY_THEME_PATH)

# --- Music API ---

## Plays the appropriate music track for the current game state.
func update_music_for_state(state: int) -> void:
	# 0: MAIN_MENU, 1: PLAYING, 2: PAUSED, 3: UPGRADE_SELECTION, 4: DEATH_BEAT, 5: GAME_OVER_PROMPT, 6: GAME_OVER_STATS, 7: SETTINGS, 8: HIGH_SCORE
	match state:
		0, 8: # MAIN_MENU, HIGH_SCORE
			play_music(MENU_THEME_PATH, 0.5)
		7: # SETTINGS: Keep whichever track is already playing (menu or gameplay)
			if _current_track_path.is_empty():
				play_music(MENU_THEME_PATH, 0.5)
		1, 2, 3, 4, 5, 6: # Gameplay states
			play_music(GAMEPLAY_THEME_PATH, 0.5)

## Crossfades into track_path. If already playing this track, does nothing.
func play_music(track_path: String, fade_seconds: float = 0.5) -> void:
	if _current_track_path == track_path and _active_music_player != null and _active_music_player.playing:
		return
	
	var stream: AudioStream = _loaded_streams.get(track_path, null)
	if stream == null and ResourceLoader.exists(track_path):
		stream = load(track_path)
		_loaded_streams[track_path] = stream
	
	if stream == null:
		push_warning("[AudioManager] Failed to load music track: %s" % track_path)
		return
	
	_current_track_path = track_path
	
	if not _audio_playback_active:
		return
	
	# Determine incoming and outgoing players
	var incoming: AudioStreamPlayer
	var outgoing: AudioStreamPlayer
	if _active_music_player == _music_player_a:
		incoming = _music_player_b
		outgoing = _music_player_a
	else:
		incoming = _music_player_a
		outgoing = _music_player_b
	
	incoming.stream = stream
	incoming.volume_db = -80.0
	incoming.play()
	_active_music_player = incoming
	
	if _crossfade_tween and _crossfade_tween.is_valid():
		_crossfade_tween.kill()
	
	if fade_seconds <= 0.01:
		incoming.volume_db = 0.0
		if outgoing and outgoing.playing:
			outgoing.stop()
		return
	
	_crossfade_tween = create_tween()
	_crossfade_tween.set_parallel(true)
	_crossfade_tween.tween_property(incoming, "volume_db", 0.0, fade_seconds)
	if outgoing and outgoing.playing:
		_crossfade_tween.tween_property(outgoing, "volume_db", -80.0, fade_seconds)
		_crossfade_tween.chain().tween_callback(outgoing.stop)

func stop_music(fade_seconds: float = 0.5) -> void:
	_current_track_path = ""
	if _active_music_player == null or not _active_music_player.playing:
		return
	
	if _crossfade_tween and _crossfade_tween.is_valid():
		_crossfade_tween.kill()
		
	if fade_seconds <= 0.01:
		_active_music_player.stop()
		_active_music_player = null
		return
		
	var player = _active_music_player
	_crossfade_tween = create_tween()
	_crossfade_tween.tween_property(player, "volume_db", -80.0, fade_seconds)
	_crossfade_tween.tween_callback(player.stop)
	_active_music_player = null

func get_current_track_path() -> String:
	return _current_track_path

# --- SFX API ---

## Plays a 2D non-positional SFX by logical event key or resource path.
func play_sfx(event_name: String, pitch_scale: float = 1.0, volume_offset_db: float = 0.0) -> AudioStreamPlayer:
	var path: String = SFX_MAP.get(event_name, event_name)
	if not _check_cooldown(path):
		return null
	
	var stream: AudioStream = _get_or_load_stream(path)
	if stream == null:
		return null
	
	var player = _get_available_sfx_player()
	if player == null:
		return null
	
	if not _audio_playback_active:
		return player
	
	player.stream = stream
	player.pitch_scale = pitch_scale
	player.volume_db = volume_offset_db
	player.play()
	return player

## Plays a positional 2D SFX in world coordinates.
func play_sfx_2d(event_name: String, global_pos: Vector2, pitch_scale: float = 1.0, volume_offset_db: float = 0.0) -> AudioStreamPlayer2D:
	var path: String = SFX_MAP.get(event_name, event_name)
	if not _check_cooldown(path):
		return null
		
	var stream: AudioStream = _get_or_load_stream(path)
	if stream == null:
		return null
		
	var player = _get_available_sfx_2d_player()
	if player == null:
		return null
		
	if not _audio_playback_active:
		return player
		
	player.global_position = global_pos
	player.stream = stream
	player.pitch_scale = pitch_scale
	player.volume_db = volume_offset_db
	player.play()
	return player

func _check_cooldown(path: String) -> bool:
	var now = Time.get_ticks_msec()
	var last_time = _sfx_cooldowns.get(path, -10000)
	if (now - last_time) < int(COOLDOWN_DEFAULT * 1000.0):
		return false
	_sfx_cooldowns[path] = now
	return true

func _get_or_load_stream(path: String) -> AudioStream:
	if _loaded_streams.has(path):
		return _loaded_streams[path]
	if ResourceLoader.exists(path):
		var s = load(path)
		_loaded_streams[path] = s
		return s
	return null

func _get_available_sfx_player() -> AudioStreamPlayer:
	for p in _sfx_players:
		if not p.playing:
			return p
	# Voice stealing / round-robin fallback: return the first one
	return _sfx_players[0]

func _get_available_sfx_2d_player() -> AudioStreamPlayer2D:
	for p in _sfx_2d_players:
		if not p.playing:
			return p
	return _sfx_2d_players[0]
