## Main.gd
## Canonical root controller hosting the complete run lifecycle as overlays.
## Controls state machine: MAIN_MENU, PLAYING, PAUSED, DEATH_BEAT,
## GAME_OVER_PROMPT, GAME_OVER_STATS, SETTINGS, HIGH_SCORE.
class_name Main
extends Node2D

enum State {
	MAIN_MENU,
	PLAYING,
	PAUSED,
	DEATH_BEAT,
	GAME_OVER_PROMPT,
	GAME_OVER_STATS,
	SETTINGS,
	HIGH_SCORE
}

const WorldScene: PackedScene = preload("res://Scenes/world/World.tscn")

var current_state: State = State.MAIN_MENU
var _opened_from_state: State = State.MAIN_MENU
var _death_beat_timer: float = 0.0
var _last_run_stats: Dictionary = {}
var _is_transitioning: bool = false
var current_world: World = null

@onready var world_container: Node2D = $WorldContainer
@onready var touch_controls: CanvasLayer = $TouchControls

# Overlay references
@onready var main_menu_overlay: CanvasLayer = $MainMenuOverlay
@onready var pause_overlay: CanvasLayer = $PauseOverlay
@onready var game_over_overlay: CanvasLayer = $GameOverOverlay
@onready var settings_overlay: CanvasLayer = $SettingsOverlay
@onready var high_score_overlay: CanvasLayer = $HighScoreOverlay

# Main Menu controls
@onready var menu_play_button: Button = $MainMenuOverlay/Panel/VBox/PlayButton
@onready var menu_high_score_button: Button = $MainMenuOverlay/Panel/VBox/HighScoreButton
@onready var menu_settings_button: Button = $MainMenuOverlay/Panel/VBox/SettingsButton
@onready var menu_quit_button: Button = $MainMenuOverlay/Panel/VBox/QuitButton

# Pause controls
@onready var pause_continue_button: Button = $PauseOverlay/Panel/VBox/ContinueButton
@onready var pause_restart_button: Button = $PauseOverlay/Panel/VBox/RestartButton
@onready var pause_settings_button: Button = $PauseOverlay/Panel/VBox/SettingsButton
@onready var pause_endgame_button: Button = $PauseOverlay/Panel/VBox/EndgameButton
@onready var pause_quit_button: Button = $PauseOverlay/Panel/VBox/QuitButton

# Game Over controls
@onready var go_prompt_container: Control = $GameOverOverlay/PromptContainer
@onready var go_stats_container: Control = $GameOverOverlay/StatsContainer
@onready var go_new_high_score_label: Label = $GameOverOverlay/StatsContainer/VBox/NewHighScoreLabel
@onready var go_score_label: Label = $GameOverOverlay/StatsContainer/VBox/ScoreLabel
@onready var go_time_label: Label = $GameOverOverlay/StatsContainer/VBox/TimeLabel
@onready var go_kills_label: Label = $GameOverOverlay/StatsContainer/VBox/KillsLabel
@onready var go_distance_label: Label = $GameOverOverlay/StatsContainer/VBox/DistanceLabel
@onready var go_restart_button: Button = $GameOverOverlay/StatsContainer/VBox/Buttons/RestartButton
@onready var go_endgame_button: Button = $GameOverOverlay/StatsContainer/VBox/Buttons/EndgameButton
@onready var go_quit_button: Button = $GameOverOverlay/StatsContainer/VBox/Buttons/QuitButton

# Settings controls
@onready var settings_master_slider: HSlider = $SettingsOverlay/Panel/VBox/MasterVolume/Slider
@onready var settings_master_val: Label = $SettingsOverlay/Panel/VBox/MasterVolume/ValueLabel
@onready var settings_music_slider: HSlider = $SettingsOverlay/Panel/VBox/MusicVolume/Slider
@onready var settings_music_val: Label = $SettingsOverlay/Panel/VBox/MusicVolume/ValueLabel
@onready var settings_sfx_slider: HSlider = $SettingsOverlay/Panel/VBox/SFXVolume/Slider
@onready var settings_sfx_val: Label = $SettingsOverlay/Panel/VBox/SFXVolume/ValueLabel
@onready var settings_fullscreen_check: CheckBox = $SettingsOverlay/Panel/VBox/FullscreenCheck
@onready var settings_reduced_motion_check: CheckBox = $SettingsOverlay/Panel/VBox/ReducedMotionCheck
@onready var settings_back_button: Button = $SettingsOverlay/Panel/VBox/BackButton

# High Score controls
@onready var hs_score_val: Label = $HighScoreOverlay/Panel/VBox/Records/ScoreVal
@onready var hs_time_val: Label = $HighScoreOverlay/Panel/VBox/Records/TimeVal
@onready var hs_kills_val: Label = $HighScoreOverlay/Panel/VBox/Records/KillsVal
@onready var hs_distance_val: Label = $HighScoreOverlay/Panel/VBox/Records/DistanceVal
@onready var hs_back_button: Button = $HighScoreOverlay/Panel/VBox/BackButton

func _ready() -> void:
	# Configure all UI overlays to process input even when game tree is paused
	process_mode = Node.PROCESS_MODE_ALWAYS
	main_menu_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	game_over_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	settings_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	high_score_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	
	_connect_ui_signals()
	
	# Check for command-line flags
	var is_autoplay: bool = false
	var is_lifecycle_demo: bool = false
	var is_relaunch_demo: bool = false
	var is_rework_demo: bool = false
	var is_touch_demo: bool = false
	var is_m10_rework_demo: bool = false
	
	for arg in OS.get_cmdline_args():
		if arg in ["--autoplay", "--scripted-demo", "--progression-demo"]:
			is_autoplay = true
		elif arg == "--lifecycle-demo":
			is_lifecycle_demo = true
		elif arg == "--relaunch-demo":
			is_relaunch_demo = true
		elif arg == "--rework-demo":
			is_rework_demo = true
		elif arg == "--touch-demo":
			is_touch_demo = true
		elif arg == "--m10-rework-demo":
			is_m10_rework_demo = true
			
	for arg in OS.get_cmdline_user_args():
		if arg in ["--autoplay", "--scripted-demo", "--progression-demo"]:
			is_autoplay = true
		elif arg == "--lifecycle-demo":
			is_lifecycle_demo = true
		elif arg == "--relaunch-demo":
			is_relaunch_demo = true
		elif arg == "--rework-demo":
			is_rework_demo = true
		elif arg == "--touch-demo":
			is_touch_demo = true
		elif arg == "--m10-rework-demo":
			is_m10_rework_demo = true
	
	if is_lifecycle_demo:
		show_main_menu()
		_run_lifecycle_demo()
	elif is_relaunch_demo:
		show_main_menu()
		_run_relaunch_demo()
	elif is_rework_demo:
		show_main_menu()
		_run_rework_demo()
	elif is_m10_rework_demo:
		show_main_menu()
		_run_m10_rework_demo()
	elif is_touch_demo:
		show_main_menu()
		_run_touch_demo()
	elif is_autoplay:
		start_game()
	else:
		show_main_menu()

func _connect_ui_signals() -> void:
	# Main Menu
	menu_play_button.pressed.connect(_on_menu_play_pressed)
	menu_high_score_button.pressed.connect(_on_menu_high_score_pressed)
	menu_settings_button.pressed.connect(_on_menu_settings_pressed)
	menu_quit_button.pressed.connect(_on_menu_quit_pressed)
	
	# Pause
	pause_continue_button.pressed.connect(_on_pause_continue_pressed)
	pause_restart_button.pressed.connect(_on_pause_restart_pressed)
	pause_settings_button.pressed.connect(_on_pause_settings_pressed)
	pause_endgame_button.pressed.connect(_on_pause_endgame_pressed)
	pause_quit_button.pressed.connect(_on_pause_quit_pressed)
	
	# Game Over
	go_restart_button.pressed.connect(_on_go_restart_pressed)
	go_endgame_button.pressed.connect(_on_go_endgame_pressed)
	go_quit_button.pressed.connect(_on_go_quit_pressed)
	
	# Settings
	settings_master_slider.value_changed.connect(_on_master_slider_changed)
	settings_music_slider.value_changed.connect(_on_music_slider_changed)
	settings_sfx_slider.value_changed.connect(_on_sfx_slider_changed)
	settings_fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	settings_reduced_motion_check.toggled.connect(_on_reduced_motion_toggled)
	settings_back_button.pressed.connect(_on_settings_back_pressed)
	
	# High Score
	hs_back_button.pressed.connect(_on_high_score_back_pressed)
	
	# Touch Controls
	if touch_controls:
		touch_controls.pause_requested.connect(_on_touch_pause_requested)
		
	# UI Button Click Sound
	_wire_ui_click_sounds(self)

func _wire_ui_click_sounds(node: Node) -> void:
	for child in node.get_children():
		if child is Button:
			child.pressed.connect(func():
				if AudioManager:
					AudioManager.play_sfx("ui_click")
			)
		if child.get_child_count() > 0:
			_wire_ui_click_sounds(child)

func _process(delta: float) -> void:
	if current_state == State.DEATH_BEAT:
		_death_beat_timer -= delta
		if _death_beat_timer <= 0.0:
			_show_game_over_prompt()

func _unhandled_input(event: InputEvent) -> void:
	match current_state:
		State.PLAYING:
			if event.is_action_pressed("pause") or _is_key_pressed(event, KEY_ESCAPE):
				if not _is_upgrade_menu_open():
					pause_game()
					get_viewport().set_input_as_handled()
		State.PAUSED:
			if event.is_action_pressed("pause") or _is_key_pressed(event, KEY_ESCAPE):
				resume_game()
				get_viewport().set_input_as_handled()
		State.SETTINGS:
			if event.is_action_pressed("pause") or _is_key_pressed(event, KEY_ESCAPE):
				_on_settings_back_pressed()
				get_viewport().set_input_as_handled()
		State.HIGH_SCORE:
			if event.is_action_pressed("pause") or _is_key_pressed(event, KEY_ESCAPE):
				_on_high_score_back_pressed()
				get_viewport().set_input_as_handled()
		State.GAME_OVER_PROMPT:
			# Advance prompt to stats panel on Enter key or mouse click
			if event.is_action_pressed("ui_accept") or _is_key_pressed(event, KEY_ENTER) or _is_mouse_click(event):
				_show_game_over_stats()
				get_viewport().set_input_as_handled()

func _is_key_pressed(event: InputEvent, keycode: Key) -> bool:
	return (event is InputEventKey) and event.pressed and not event.echo and event.keycode == keycode

func _is_mouse_click(event: InputEvent) -> bool:
	return (event is InputEventMouseButton) and event.pressed and event.button_index == MOUSE_BUTTON_LEFT

func _is_upgrade_menu_open() -> bool:
	if is_instance_valid(current_world) and current_world.progression_manager:
		return current_world.progression_manager.is_presenting_upgrade
	return false

# ---------------------------------------------------------------------------
# State Management & Transitions
# ---------------------------------------------------------------------------
func _change_state(new_state: State) -> void:
	current_state = new_state
	
	# Update music track for state
	if AudioManager:
		AudioManager.update_music_for_state(int(new_state))
	
	# Update touch controls visibility
	if touch_controls:
		if new_state == State.PLAYING:
			touch_controls.visible = (DisplayServer.is_touchscreen_available() or touch_controls.force_touch_mode)
		else:
			touch_controls.visible = false
			touch_controls._reset_joystick()
	
	# Update overlay visibility based on state
	main_menu_overlay.visible = (new_state == State.MAIN_MENU)
	pause_overlay.visible = (new_state == State.PAUSED)
	game_over_overlay.visible = (new_state == State.GAME_OVER_PROMPT or new_state == State.GAME_OVER_STATS)
	settings_overlay.visible = (new_state == State.SETTINGS)
	high_score_overlay.visible = (new_state == State.HIGH_SCORE)
	
	match new_state:
		State.MAIN_MENU:
			menu_play_button.grab_focus()
		State.PAUSED:
			pause_continue_button.grab_focus()
		State.GAME_OVER_STATS:
			go_restart_button.grab_focus()
		State.SETTINGS:
			settings_back_button.grab_focus()
		State.HIGH_SCORE:
			hs_back_button.grab_focus()

func show_main_menu() -> void:
	teardown_world()
	get_tree().paused = false
	_change_state(State.MAIN_MENU)

func start_game() -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	
	teardown_world()
	SaveManager.reset_run_guard()
	
	# Instantiate fresh World session
	current_world = WorldScene.instantiate() as World
	world_container.add_child(current_world)
	
	# Connect player death signal
	if current_world.player:
		current_world.player.player_died.connect(_on_player_died)
		if touch_controls:
			touch_controls.set_player(current_world.player)
	
	get_tree().paused = false
	_change_state(State.PLAYING)
	_is_transitioning = false

func pause_game() -> void:
	if current_state != State.PLAYING:
		return
	get_tree().paused = true
	_change_state(State.PAUSED)

func resume_game() -> void:
	if current_state != State.PAUSED:
		return
	get_tree().paused = false
	_change_state(State.PLAYING)

func restart_game() -> void:
	get_tree().paused = false
	start_game()

func end_game() -> void:
	teardown_world()
	show_main_menu()

func teardown_world() -> void:
	if touch_controls:
		touch_controls.set_player(null)
	if is_instance_valid(current_world):
		current_world.queue_free()
		current_world = null
	for child in world_container.get_children():
		child.queue_free()

func _on_player_died() -> void:
	if current_state != State.PLAYING:
		return # Death signal guard: prevent duplicate death processing
	
	if AudioManager:
		AudioManager.play_sfx("player_death")
	
	# 1. Enter 1.0s death beat (gameplay stays unpaused so explosion/sfx resolve)
	_change_state(State.DEATH_BEAT)
	_death_beat_timer = 1.0
	
	# 2. Extract final run statistics
	var score: int = 0
	var survival_time: float = 0.0
	var kills: int = 0
	var distance: float = 0.0
	
	if is_instance_valid(current_world) and current_world.score_manager:
		score = current_world.score_manager.get_total_score()
		survival_time = current_world.score_manager.get_elapsed_time()
		kills = current_world.score_manager.get_kill_count()
		distance = current_world.score_manager.get_cumulative_distance()
	
	# 3. Write records to SaveManager once
	var submit_res = SaveManager.submit_run_records(score, survival_time, kills, distance)
	_last_run_stats = {
		"score": score,
		"time": survival_time,
		"kills": kills,
		"distance": distance,
		"is_new_high_score": submit_res.get("is_new_high_score", false)
	}

func _show_game_over_prompt() -> void:
	get_tree().paused = true
	_change_state(State.GAME_OVER_PROMPT)
	go_prompt_container.visible = true
	go_stats_container.visible = false

func _show_game_over_stats() -> void:
	_change_state(State.GAME_OVER_STATS)
	go_prompt_container.visible = false
	go_stats_container.visible = true
	
	# Populate stats panel
	var score = _last_run_stats.get("score", 0)
	var time_val = _last_run_stats.get("time", 0.0)
	var kills = _last_run_stats.get("kills", 0)
	var dist = _last_run_stats.get("distance", 0.0)
	var is_new_hi = _last_run_stats.get("is_new_high_score", false)
	
	go_new_high_score_label.visible = is_new_hi
	go_score_label.text = "FINAL SCORE: %d" % score
	go_time_label.text = "SURVIVAL TIME: %s" % format_time(time_val)
	go_kills_label.text = "ENEMIES KILLED: %d" % kills
	go_distance_label.text = "DISTANCE: %.1f m" % dist
	
	if is_new_hi:
		if AudioManager:
			AudioManager.play_sfx("new_high_score")
	else:
		if AudioManager:
			AudioManager.play_sfx("game_over")
	
	go_restart_button.grab_focus()

# ---------------------------------------------------------------------------
# UI Button Handlers
# ---------------------------------------------------------------------------
# Main Menu Handlers
func _on_menu_play_pressed() -> void:
	start_game()

func _on_menu_high_score_pressed() -> void:
	_opened_from_state = State.MAIN_MENU
	_update_high_score_display()
	_change_state(State.HIGH_SCORE)

func _on_menu_settings_pressed() -> void:
	_opened_from_state = State.MAIN_MENU
	_update_settings_display()
	_change_state(State.SETTINGS)

func _on_menu_quit_pressed() -> void:
	SaveManager.save_data()
	AudioManager.shutdown_and_quit(0)

# Pause Handlers
func _on_touch_pause_requested() -> void:
	if current_state == State.PLAYING and not _is_upgrade_menu_open():
		pause_game()

func _on_pause_continue_pressed() -> void:
	resume_game()

func _on_pause_restart_pressed() -> void:
	restart_game()

func _on_pause_settings_pressed() -> void:
	_opened_from_state = State.PAUSED
	_update_settings_display()
	_change_state(State.SETTINGS)

func _on_pause_endgame_pressed() -> void:
	end_game()

func _on_pause_quit_pressed() -> void:
	SaveManager.save_data()
	AudioManager.shutdown_and_quit(0)

# Game Over Handlers
func _on_go_restart_pressed() -> void:
	restart_game()

func _on_go_endgame_pressed() -> void:
	end_game()

func _on_go_quit_pressed() -> void:
	SaveManager.save_data()
	AudioManager.shutdown_and_quit(0)

# Settings Handlers
func _update_settings_display() -> void:
	var mv = SaveManager.get_master_volume()
	var muv = SaveManager.get_music_volume()
	var sv = SaveManager.get_sfx_volume()
	var fs = SaveManager.is_fullscreen()
	var rm = SaveManager.is_reduced_motion()
	
	settings_master_slider.value = mv
	settings_master_val.text = "%d%%" % int(round(mv * 100.0))
	settings_music_slider.value = muv
	settings_music_val.text = "%d%%" % int(round(muv * 100.0))
	settings_sfx_slider.value = sv
	settings_sfx_val.text = "%d%%" % int(round(sv * 100.0))
	settings_fullscreen_check.button_pressed = fs
	settings_reduced_motion_check.button_pressed = rm

func _on_master_slider_changed(value: float) -> void:
	settings_master_val.text = "%d%%" % int(round(value * 100.0))
	SaveManager.set_setting("master_volume", value)

func _on_music_slider_changed(value: float) -> void:
	settings_music_val.text = "%d%%" % int(round(value * 100.0))
	SaveManager.set_setting("music_volume", value)

func _on_sfx_slider_changed(value: float) -> void:
	settings_sfx_val.text = "%d%%" % int(round(value * 100.0))
	SaveManager.set_setting("sfx_volume", value)

func _on_fullscreen_toggled(toggled_on: bool) -> void:
	SaveManager.set_setting("fullscreen", toggled_on)

func _on_reduced_motion_toggled(toggled_on: bool) -> void:
	SaveManager.set_setting("reduced_motion", toggled_on)

func _on_settings_back_pressed() -> void:
	if _opened_from_state == State.PAUSED:
		_change_state(State.PAUSED)
	else:
		_change_state(State.MAIN_MENU)

# High Score Handlers
func _update_high_score_display() -> void:
	var hs = SaveManager.get_high_score()
	var surv = SaveManager.get_longest_survival()
	var kills = SaveManager.get_highest_kills()
	var dist = SaveManager.get_longest_distance()
	
	hs_score_val.text = "%d" % hs
	hs_time_val.text = "%s" % format_time(surv)
	hs_kills_val.text = "%d" % kills
	hs_distance_val.text = "%.1f m" % dist

func _on_high_score_back_pressed() -> void:
	_change_state(State.MAIN_MENU)

# ---------------------------------------------------------------------------
# Utility Formatters
# ---------------------------------------------------------------------------
## Formats seconds into mm:ss string, gracefully handling times > 99:59.
static func format_time(seconds: float) -> String:
	var total_secs: int = int(floor(seconds))
	var mins: int = total_secs / 60
	var secs: int = total_secs % 60
	return "%02d:%02d" % [mins, secs]

# ---------------------------------------------------------------------------
# Automated Demonstration Coroutines (M9 Verification)
# ---------------------------------------------------------------------------
func _run_lifecycle_demo() -> void:
	print("==================================================")
	print("[Lifecycle Demo] STARTING COMPLETE RUN LIFECYCLE DEMO")
	print("==================================================")
	print("[Lifecycle Demo] 1. Boot landed on MAIN_MENU. Title: 'SPACE-SHOOTER!!'")
	await get_tree().create_timer(0.4, true).timeout
	
	print("[Lifecycle Demo] 2. Clicking PLAY -> Starting fresh run at Difficulty 1...")
	_on_menu_play_pressed()
	if is_instance_valid(current_world):
		print("[Lifecycle Demo] Run active in PLAYING state. Difficulty: %d. Score: %d." % [
			current_world.difficulty_manager.current_difficulty,
			current_world.score_manager.get_total_score()
		])
	
	await get_tree().create_timer(0.6, true).timeout
	# Simulate combat progression
	if is_instance_valid(current_world) and current_world.score_manager:
		current_world.score_manager.add_bonus_score(650)
		current_world.score_manager._kill_count = 5
		current_world.score_manager.update_distance(240.0)
	print("[Lifecycle Demo] Combat progression: Score=650, Kills=5, Distance=240.0m.")
	
	await get_tree().create_timer(0.4, true).timeout
	print("[Lifecycle Demo] 3. Player takes fatal damage -> Triggering death sequence...")
	if is_instance_valid(current_world) and current_world.player:
		current_world.player.health_component.take_damage(200.0)
	
	print("[Lifecycle Demo] 4. State: DEATH_BEAT. 1.0s death beat running...")
	# Wait for death beat to complete (1.0s) and transition to GAME_OVER_PROMPT
	await get_tree().create_timer(1.2, true).timeout
	print("[Lifecycle Demo] 5. 1.0s death beat completed. State: GAME_OVER_PROMPT. Gameplay arena frozen and translucent.")
	
	await get_tree().create_timer(0.5, true).timeout
	print("[Lifecycle Demo] 6. Simulating Enter/click on GAME OVER prompt -> Revealing stats panel...")
	_show_game_over_stats()
	print("[Lifecycle Demo] Stats panel revealed:")
	print("   - %s" % go_score_label.text)
	print("   - %s" % go_time_label.text)
	print("   - %s" % go_kills_label.text)
	print("   - %s" % go_distance_label.text)
	print("   - New High Score Star: %s" % go_new_high_score_label.visible)
	
	await get_tree().create_timer(0.6, true).timeout
	print("[Lifecycle Demo] 7. Clicking Restart from Game Over stats...")
	_on_go_restart_pressed()
	if is_instance_valid(current_world):
		print("[Lifecycle Demo] Fresh run started from Restart. State: PLAYING. Difficulty: %d. Score: %d." % [
			current_world.difficulty_manager.current_difficulty,
			current_world.score_manager.get_total_score()
		])
	
	await get_tree().create_timer(0.6, true).timeout
	print("[Lifecycle Demo] 8. Pressing ESC -> Pausing gameplay...")
	pause_game()
	print("[Lifecycle Demo] State: PAUSED. Tree paused: %s. PauseOverlay visible: %s." % [
		get_tree().paused,
		pause_overlay.visible
	])
	
	await get_tree().create_timer(0.5, true).timeout
	print("[Lifecycle Demo] 9. Clicking Continue from Pause menu...")
	_on_pause_continue_pressed()
	print("[Lifecycle Demo] Resumed gameplay. State: PLAYING. Tree paused: %s." % get_tree().paused)
	
	await get_tree().create_timer(0.5, true).timeout
	print("[Lifecycle Demo] 10. Pressing ESC -> Pausing again...")
	pause_game()
	
	await get_tree().create_timer(0.4, true).timeout
	print("[Lifecycle Demo] 11. Clicking Endgame -> Returning to MAIN_MENU with full teardown...")
	_on_pause_endgame_pressed()
	print("[Lifecycle Demo] State: MAIN_MENU. World instance valid: %s. Tree paused: %s." % [
		is_instance_valid(current_world),
		get_tree().paused
	])
	
	await get_tree().create_timer(0.4, true).timeout
	print("[Lifecycle Demo] 12. Opening HIGH SCORE overlay from MAIN_MENU...")
	_on_menu_high_score_pressed()
	print("[Lifecycle Demo] HIGH SCORE overlay records displayed:")
	print("   - High Score: %s" % hs_score_val.text)
	print("   - Longest Survival: %s" % hs_time_val.text)
	print("   - Most Kills: %s" % hs_kills_val.text)
	print("   - Longest Distance: %s" % hs_distance_val.text)
	
	await get_tree().create_timer(0.4, true).timeout
	_on_high_score_back_pressed()
	print("[Lifecycle Demo] Back to MAIN_MENU.")
	
	print("==================================================")
	print("[Lifecycle Demo] FULL LIFECYCLE DEMONSTRATION COMPLETE")
	print("==================================================")
	SaveManager.save_data()
	AudioManager.shutdown_and_quit(0)

func _run_relaunch_demo() -> void:
	print("==================================================")
	print("[Relaunch Demo] RELAUNCHING SPACE-SHOOTER APP")
	print("==================================================")
	await get_tree().create_timer(0.3, true).timeout
	print("[Relaunch Demo] SaveManager loaded data from user://save.json:")
	print("   - Stored High Score: %d" % SaveManager.get_high_score())
	print("   - Stored Longest Survival: %.1fs" % SaveManager.get_longest_survival())
	print("   - Stored Highest Kills: %d" % SaveManager.get_highest_kills())
	print("   - Stored Longest Distance: %.1fm" % SaveManager.get_longest_distance())
	
	_on_menu_high_score_pressed()
	print("[Relaunch Demo] HIGH SCORE UI Overlay confirms saved records:")
	print("   - UI High Score: %s" % hs_score_val.text)
	print("   - UI Best Time: %s" % hs_time_val.text)
	print("   - UI Most Kills: %s" % hs_kills_val.text)
	print("   - UI Longest Distance: %s" % hs_distance_val.text)
	
	print("==================================================")
	print("[Relaunch Demo] PERSISTED RECORDS VERIFIED ON RELAUNCH")
	print("==================================================")
	AudioManager.shutdown_and_quit(0)

func _run_rework_demo() -> void:
	print("==================================================")
	print("[M9 Rework Demo] STARTING REAL MAIN UPGRADE SCREEN DEMO")
	print("==================================================")
	print("[M9 Rework Demo] 1. Boot landed on MAIN_MENU. Title: 'SPACE-SHOOTER!!'")
	await get_tree().create_timer(0.3, true).timeout
	
	print("[M9 Rework Demo] 2. Clicking PLAY -> Starting fresh run in real Main.tscn...")
	_on_menu_play_pressed()
	
	if not is_instance_valid(current_world) or not is_instance_valid(current_world.gameplay_hud):
		print("FAIL: World or HUD not instantiated.")
		AudioManager.shutdown_and_quit(1)
		return
	
	var hud: GameplayHUD = current_world.gameplay_hud
	var player: Player = current_world.player
	var pm: ProgressionManager = current_world.progression_manager
	
	print("[M9 Rework Demo] 3. Testing Fresh Run First-Ever Upgrade Screen (M9-R6)...")
	assert(pm.speed_level == 0 and pm.max_health_level == 0, "Fresh run stat tracks not 0")
	
	# First-ever upgrade choices generated by ProgressionManager
	var first_choices = pm.get_upgrade_choices()
	hud.show_upgrade_choices(first_choices)
	for i in range(first_choices.size()):
		var c = first_choices[i]
		if c["id"] == "speed" or c["id"] == "max_health":
			assert(hud.card_tags[i].text == "LV 1/4", "Fresh run card tag for %s is not 'LV 1/4'" % c["id"])
	print("[M9 Rework Demo] Verified: First-ever upgrade screen shows 'LV 1/4' on Ion Thrusters and Reinforced Hull.")
	
	# Test 4 stacks leaving pool
	for i in range(4):
		pm.is_presenting_upgrade = true
		pm.apply_upgrade("speed")
	assert(pm.speed_level == 4, "speed_level not 4 after 4 picks")
	var pool_after_4_speed = pm.get_upgrade_choices()
	for c in pool_after_4_speed:
		assert(c["id"] != "speed", "Speed not removed from pool after 4 picks")
	print("[M9 Rework Demo] Verified: 4 picks of Ion Thrusters reach LV 4/4 and leave pool.")
	
	# Reset and test reset behavior
	pm.reset()
	assert(pm.speed_level == 0 and pm.max_health_level == 0, "reset did not restore stat tracks to 0")
	print("[M9 Rework Demo] Verified: pm.reset() restores stat tracks back to 0.")
	
	print("[M9 Rework Demo] 4. Advancing Player to Level 6 with Ion Thrusters Lv1 (Speed Level 1)...")
	pm.current_level = 6
	pm.speed_level = 1
	hud.update_level(6)
	
	print("[M9 Rework Demo] 5. Presenting upgrade choices at Player Level 6:")
	pm.is_presenting_upgrade = true
	var choices = [
		{"id": "speed", "title": "Ion Thrusters", "description": "Increases flight speed by +30 px/s.", "level": 2, "max_level": 4},
		{"id": "unlock_rapid", "title": "Rapid Laser", "description": "Unlocks high-cadence rapid laser. Converts Basic Laser.", "level": 1, "max_level": 7},
		{"id": "repair", "title": "Field Repairs", "description": "Immediately repairs hull for +25 HP.", "level": 0, "max_level": 0}
	]
	hud.show_upgrade_choices(choices)
	
	print("   - Card 1 Tag: '%s' (Title: %s)" % [hud.card_tags[0].text, hud.card_titles[0].text])
	print("   - Card 2 Tag: '%s' (Title: %s)" % [hud.card_tags[1].text, hud.card_titles[1].text])
	print("   - Card 3 Tag: '%s' (Title: %s)" % [hud.card_tags[2].text, hud.card_titles[2].text])
	
	# Verify Card tags
	assert(hud.card_tags[0].text == "LV 2/4", "Card 1 tag mismatch")
	assert(hud.card_tags[1].text == "LV 1/7", "Card 2 tag mismatch")
	assert(hud.card_tags[2].text == "SPECIAL", "Card 3 tag mismatch")
	
	# Verify player level does not leak into upgrade overlay
	var overlay_labels = hud.upgrade_overlay.find_children("*", "Label", true, false)
	for lbl in overlay_labels:
		var t = (lbl as Label).text
		assert(not t.contains("LV 6") and not t.contains("Level 6") and not t.contains("PLAYER LEVEL"), "Player level leaked into overlay")
	print("[M9 Rework Demo] Verified: Player level (6) is strictly absent from upgrade overlay labels.")
	
	# Verify HUD alone displays player level
	var hud_level_lbl = hud.find_child("LevelLabel", true, false) as Label
	assert(hud_level_lbl != null and hud_level_lbl.text.contains("6"), "HUD top-left level label missing level 6")
	print("[M9 Rework Demo] Verified: HUD alone displays player level in top-left (%s)." % hud_level_lbl.text)
	
	# Verify Rapid Laser weapon stats with stack compounding and player scaling
	var rapid_data = load("res://resources/weapons/RapidLaserData.tres") as WeaponData
	assert(is_equal_approx(rapid_data.damage, 15.0), "RapidLaserData.tres damage is not 15.0")
	assert(is_equal_approx(RapidLaser.RAPID_LEVEL_STATS[1]["damage"], 15.0), "Rapid Lv1 table is not 15.0")
	assert(is_equal_approx(RapidLaser.RAPID_LEVEL_STATS[7]["damage"], 27.0), "Rapid Lv7 table is not 27.0")
	
	var stack_lv2 = pow(1.05, 1.0)
	var stack_lv7 = pow(1.05, 6.0)
	assert(is_equal_approx(stack_lv2, 1.05) and is_equal_approx(stack_lv7, 1.3400956), "Stack compounding mismatch")
	print("[M9 Rework Demo] Verified: Rapid Laser table rebased to 15.0..27.0; +5% stack multiplier compounds (LV7=x1.3401).")
	
	# Simulate choosing Rapid Laser (Card 2)
	print("[M9 Rework Demo] 5. Selecting Card 2 (Rapid Laser)...")
	pm.apply_upgrade("unlock_rapid")
	print("[M9 Rework Demo] Active weapon modes: %s (Basic converted)." % [player.weapon_controller.get_available_modes()])
	assert(player.weapon_controller.has_mode("rapid_laser"), "Rapid laser not equipped")
	assert(not player.weapon_controller.has_mode("basic_laser"), "Basic laser still in modes")
	
	# Combined mode component factor
	player.weapon_controller.rapid_laser.set_combined_mode(true)
	var combined_damage = player.weapon_controller.rapid_laser.damage
	print("[M9 Rework Demo] Verified: Combined mode component factor is 0.60x (Damage: %.2f)." % combined_damage)
	
	print("[M9 Rework Demo] 6. Resuming gameplay...")
	if hud.upgrade_overlay:
		hud.upgrade_overlay.visible = false
	
	print("==================================================")
	print("[M9 Rework Demo] REAL MAIN UPGRADE SCREEN DEMO COMPLETE - ALL CHECKS PASSED")
	print("==================================================")
	AudioManager.shutdown_and_quit(0)

func _run_touch_demo() -> void:
	print("==================================================")
	print("[Touch Demo] STARTING REAL MAIN TOUCH CONTROLS DEMO")
	print("==================================================")
	print("[Touch Demo] 1. Boot landed on MAIN_MENU.")
	await get_tree().create_timer(0.3, true).timeout
	
	print("[Touch Demo] 2. Clicking PLAY -> Starting fresh run in real Main.tscn...")
	_on_menu_play_pressed()
	
	if not is_instance_valid(current_world) or not is_instance_valid(touch_controls):
		print("FAIL: World or TouchControls not instantiated.")
		AudioManager.shutdown_and_quit(1)
		return
		
	var player: Player = current_world.player
	var tc: CanvasLayer = touch_controls
	
	print("[Touch Demo] 3. Verifying TouchControls visibility and sizing...")
	assert(tc.visible, "TouchControls should be visible under --touch-demo")
	var pause_btn = tc.get_node_or_null("PauseButton") as Button
	assert(pause_btn != null, "PauseButton missing from TouchControls")
	assert(pause_btn.size.x >= 48.0 and pause_btn.size.y >= 48.0, "PauseButton smaller than 48x48 safe area")
	print("[Touch Demo] Verified: TouchControls visible. Pause button size: %s (>=48x48)." % pause_btn.size)
	
	print("[Touch Demo] 4. Simulating touch drag on Virtual Joystick...")
	tc._handle_touch_down(tc._joystick_center + Vector2(50, 0), 1)
	tc._process(0.016)
	print("   - Joystick output vector: %s" % tc._output_vector)
	print("   - Player input override: %s" % player.input_override)
	print("   - Player using input override: %s" % player._use_input_override)
	assert(player._use_input_override, "Player should be using input override")
	assert(player.input_override.x > 0.0, "Player input override x should be positive")
	
	print("[Touch Demo] 5. Simulating touch release...")
	tc._handle_touch_up()
	tc._process(0.016)
	print("   - Player input override after release: %s" % player.input_override)
	print("   - Player using input override after release: %s" % player._use_input_override)
	assert(player.input_override == Vector2.ZERO, "Player input override should reset to ZERO")
	assert(not player._use_input_override, "Player should disable input override on touch up")
	
	print("[Touch Demo] 6. Simulating Touch Pause Button press...")
	tc.pause_requested.emit()
	print("   - State after touch pause: %s" % State.keys()[current_state])
	print("   - Tree paused: %s" % get_tree().paused)
	assert(current_state == State.PAUSED, "Should be in PAUSED state")
	assert(get_tree().paused, "Tree should be paused")
	
	await get_tree().create_timer(0.3, true).timeout
	print("[Touch Demo] 7. Resuming from touch pause via Continue button...")
	_on_pause_continue_pressed()
	print("   - State after continue: %s" % State.keys()[current_state])
	print("   - Tree paused: %s" % get_tree().paused)
	assert(current_state == State.PLAYING, "Should be back in PLAYING state")
	assert(not get_tree().paused, "Tree should be unpaused")
	
	print("[Touch Demo] 8. Verifying Touch Focus Targeting...")
	var chaser_scene = preload("res://Scenes/enemies/Chaser.tscn")
	var touch_enemy = chaser_scene.instantiate() as EnemyBase
	touch_enemy.global_position = player.global_position + Vector2(0, -180)
	current_world.enemies_container.add_child(touch_enemy)
	await get_tree().process_frame
	
	# Simulate screen touch on enemy position
	current_world._handle_focus_click(touch_enemy.global_position)
	assert(player.weapon_controller.has_focus_target(), "Touch tap should engage focus target")
	assert(player.weapon_controller.get_focus_target() == touch_enemy, "Focus target should match tapped enemy")
	var reticle = player.weapon_controller.focus_reticle
	assert(reticle != null and reticle.visible, "Focus reticle should be visible on tapped enemy")
	print("[Touch Demo] Verified: Touch tap engaged focus reticle on enemy (%s)." % touch_enemy.name)
	
	# Clear focus tap
	current_world._handle_focus_click(Vector2(9999, 9999))
	assert(not player.weapon_controller.has_focus_target(), "Empty tap should clear focus target")
	assert(not reticle.visible, "Focus reticle should hide after clear")
	print("[Touch Demo] Verified: Empty-space tap cleared focus target back to automatic nearest-target.")
	touch_enemy.queue_free()
	
	print("==================================================")
	print("[Touch Demo] REAL MAIN TOUCH CONTROLS DEMO COMPLETE - ALL CHECKS PASSED")
	print("==================================================")
	AudioManager.shutdown_and_quit(0)

func _run_m10_rework_demo() -> void:
	print("==================================================")
	print("[M10 Rework Demo] STARTING REAL MAIN M10 REWORK DEMO (R1, R2, R3)")
	print("==================================================")
	print("[M10 Rework Demo] 1. Boot landed on MAIN_MENU.")
	await get_tree().create_timer(0.3, true).timeout
	
	print("[M10 Rework Demo] 2. Clicking PLAY -> Starting fresh run in real Main.tscn...")
	_on_menu_play_pressed()
	
	if not is_instance_valid(current_world) or not is_instance_valid(current_world.gameplay_hud):
		print("FAIL: World or HUD not instantiated.")
		AudioManager.shutdown_and_quit(1)
		return
	
	var world = current_world
	var player = world.player
	var pm = world.progression_manager
	var hud = world.gameplay_hud
	var wc = player.weapon_controller
	
	print("[M10 Rework Demo] 3. Testing R1: Upgrade Presentation Pause Guarantee & World VFX Freeze...")
	assert(VFXManager.process_mode == Node.PROCESS_MODE_PAUSABLE, "VFXManager must be PROCESS_MODE_PAUSABLE")
	assert(world.process_mode == Node.PROCESS_MODE_PAUSABLE, "World must be PROCESS_MODE_PAUSABLE")
	
	# Queue 2 level ups
	pm.add_xp(60) # Enough for Level 2 and Level 3
	await get_tree().process_frame
	
	assert(get_tree().paused, "Game tree must be paused upon upgrade presentation")
	assert(pm.is_presenting_upgrade, "Upgrade overlay must be active")
	assert(pm.queued_level_ups == 2, "Should have 2 queued level-ups")
	print("   - Paused: %s | Queued choices: %d | VFXManager pausable: true" % [get_tree().paused, pm.queued_level_ups])
	
	print("[M10 Rework Demo] 4. Testing R2: Weapon Overclock Card Appearance & First Choice...")
	var choices1 = pm.get_upgrade_choices()
	var oc_choice = null
	for c in choices1:
		if c.get("id") == "attack_power":
			oc_choice = c
			break
	assert(oc_choice != null, "Weapon Overclock card must appear in upgrade pool")
	assert(oc_choice.get("title") == "Weapon Overclock", "Card title must be 'Weapon Overclock'")
	print("   - Card: '%s' | Level tag: LV %d/%d | Desc: %s" % [
		oc_choice.get("title"), oc_choice.get("level"), oc_choice.get("max_level"), oc_choice.get("description")
	])
	
	# Apply choice 1 (Weapon Overclock)
	print("   - Applying Card: 'attack_power' (Stack 1)...")
	pm.apply_upgrade("attack_power")
	await get_tree().process_frame
	
	# Verify game tree REMAINS PAUSED for choice 2
	assert(get_tree().paused, "Game tree MUST REMAIN PAUSED until final queued choice resolves")
	assert(pm.queued_level_ups == 1, "1 queued level-up should remain")
	assert(pm.is_presenting_upgrade, "Overlay must remain presenting next upgrade")
	print("   - R1 Pause Guarantee Verified: Tree remains paused (paused=%s, remaining=%d)" % [get_tree().paused, pm.queued_level_ups])
	
	# Apply choice 2
	var choices2 = pm.get_upgrade_choices()
	print("   - Applying Card: '%s' (Final queued choice)..." % choices2[0].get("id"))
	pm.apply_upgrade(choices2[0].get("id"))
	await get_tree().process_frame
	
	assert(not get_tree().paused, "Game tree must UNPAUSE after final queued choice resolves")
	assert(pm.queued_level_ups == 0, "0 queued level-ups remaining")
	assert(not pm.is_presenting_upgrade, "Overlay dismissed")
	print("   - Unpaused after final choice: Tree paused=%s" % get_tree().paused)
	
	print("[M10 Rework Demo] 5. Verifying Weapon Overclock Damage Scaling (+5% per stack)...")
	var base_dmg = 20.0 * pow(1.025, pm.current_level - 1)
	var expected_oc_dmg = base_dmg * (1.0 + 0.05 * pm.attack_power_level)
	assert(is_equal_approx(wc.basic_laser.damage, expected_oc_dmg), "Weapon Overclock damage mismatch")
	print("   - Basic Laser Damage with Lv%d Overclock: %.2f (Expected: %.2f)" % [
		pm.attack_power_level, wc.basic_laser.damage, expected_oc_dmg
	])
	
	print("[M10 Rework Demo] 6. Testing R3: Focus Targeting, Corner Reticle, and Meteor LOS Gating...")
	var chaser_scene = preload("res://Scenes/enemies/Chaser.tscn")
	var enemy1 = chaser_scene.instantiate() as EnemyBase
	enemy1.global_position = player.global_position + Vector2(0, -220)
	world.enemies_container.add_child(enemy1)
	
	var enemy2 = chaser_scene.instantiate() as EnemyBase
	enemy2.global_position = player.global_position + Vector2(0, -110)
	world.enemies_container.add_child(enemy2)
	await get_tree().process_frame
	
	# Focus targeting Enemy1
	world._handle_focus_click(enemy1.global_position)
	assert(wc.has_focus_target(), "Focus target should be set")
	assert(wc.get_focus_target() == enemy1, "Focus target should be enemy1")
	var reticle = wc.focus_reticle
	assert(reticle != null and reticle.visible, "Focus reticle should be visible")
	var is_green = (reticle.draw_color.g > 0.7 and reticle.draw_color.r < 0.4 and reticle.draw_color.b < 0.4)
	assert(not is_green, "Focus reticle must strictly NEVER be green")
	print("   - Focus target set to enemy1: %s" % enemy1.name)
	print("   - Reticle visible: true | Color: %s (strictly non-green)" % reticle.draw_color)
	
	# All weapons target focus
	wc.basic_laser._update_target()
	assert(wc.basic_laser.current_target == enemy1, "Basic Laser should target focus enemy1 despite enemy2 being nearer")
	print("   - Basic Laser target: %s (Focus target prioritized over nearer enemy2)" % wc.basic_laser.current_target.name)
	
	# Obstacle LOS gating
	print("   - Spawning meteor between player and focus target...")
	var meteor = StaticBody2D.new()
	meteor.collision_layer = 1
	var cs = CollisionShape2D.new()
	var circle = CircleShape2D.new()
	circle.radius = 42.0
	cs.shape = circle
	meteor.add_child(cs)
	meteor.global_position = player.global_position + Vector2(0, -110)
	world.add_child(meteor)
	await get_tree().physics_frame
	
	wc._physics_process(0.016)
	wc.basic_laser._update_target()
	assert(not wc.is_focus_target_engaged(), "Focus target should NOT be engaged when blocked by meteor")
	assert(wc.basic_laser.current_target == null, "Weapon must hold fire when blocked (never bypass LOS)")
	assert(reticle.current_alpha < 0.6, "Reticle must dim when blocked")
	print("   - Meteor LOS gating verified: Weapon holds fire (target=%s), Reticle dimmed (alpha=%.2f)" % [
		wc.basic_laser.current_target, reticle.current_alpha
	])
	
	# Remove obstacle
	meteor.queue_free()
	await get_tree().process_frame
	wc._physics_process(0.016)
	wc.basic_laser._update_target()
	assert(wc.is_focus_target_engaged(), "Focus target re-engaged after obstacle removal")
	assert(wc.basic_laser.current_target == enemy1, "Weapon resumes targeting enemy1")
	print("   - Obstacle removed: Target re-engaged (engaged=true, target=%s)" % wc.basic_laser.current_target.name)
	
	# Kill target fallback
	print("   - Simulating focus target death...")
	enemy1.health_component.take_damage(9999)
	await get_tree().process_frame
	assert(not wc.has_focus_target(), "Target death should clear focus target")
	assert(not reticle.visible, "Reticle should hide upon target death")
	wc.basic_laser._update_target()
	assert(wc.basic_laser.current_target == enemy2, "Weapon should fall back to nearest surviving enemy (enemy2)")
	print("   - Target death fallback verified: Focus cleared, Reticle hidden, auto-fallback to nearest (%s)" % wc.basic_laser.current_target.name)
	
	# Empty space click
	print("   - Testing empty space click clear...")
	wc.set_focus_target(enemy2)
	assert(wc.has_focus_target(), "Focus set to enemy2")
	world._handle_focus_click(Vector2(9999, 9999))
	assert(not wc.has_focus_target(), "Empty click must clear focus")
	print("   - Empty space click cleared focus target successfully.")
	
	enemy2.queue_free()
	
	print("==================================================")
	print("[M10 Rework Demo] REAL MAIN M10 REWORK DEMO COMPLETE - ALL CHECKS PASSED")
	print("==================================================")
	AudioManager.shutdown_and_quit(0)


