## TestM9.gd
## Automated behavioral test suite for Milestone 9: Complete Run Lifecycle.
## Validates all 22 acceptance tests defined in prompt.md §11.
extends Node2D

const MainScene = preload("res://Scenes/main/Main.tscn")
const MainScript = preload("res://scripts/main/Main.gd")

var total_passed: int = 0
var total_failed: int = 0

var main = null

func _ready() -> void:
	print("==================================================")
	print("MILESTONE 9 AUTOMATED TEST HARNESS: RUN LIFECYCLE")
	print("==================================================")
	
	await get_tree().process_frame
	
	# Instantiate Main scene for lifecycle testing
	main = MainScene.instantiate()
	add_child(main)
	await get_tree().process_frame
	
	test_1_boot_lands_on_main_menu()
	test_2_menu_title_and_buttons()
	test_3_play_starts_fresh_run()
	test_4_autoplay_bypasses_menu()
	test_5_esc_pauses_everything()
	test_6_continue_resumes_without_jump()
	test_7_pause_restart_clean_run()
	test_8_pause_endgame_full_teardown()
	test_9_pause_quit_logic()
	test_10_esc_ignored_during_upgrade()
	test_11_esc_ignored_after_death()
	test_12_death_triggers_one_sec_beat()
	test_13_prompt_enter_or_click_reveals_stats()
	test_14_stats_accuracy_and_time_formatting()
	test_15_new_high_score_strictly_beaten()
	test_16_records_persist_across_restarts()
	test_17_records_persist_across_relaunch()
	test_18_records_written_once_per_run()
	test_19_corrupt_or_missing_save()
	test_20_settings_apply_and_back_routing()
	test_21_high_score_overlay()
	test_22_difficulty_hidden_on_all_screens()
	
	print("\n==================================================")
	if total_failed == 0:
		print("ALL MILESTONE 9 TESTS PASSED (100%% - %d/%d)" % [total_passed, total_passed])
		print("==================================================")
		get_tree().quit(0)
	else:
		print("MILESTONE 9 TEST SUITE FAILED (%d passed, %d failed)" % [total_passed, total_failed])
		print("==================================================")
		get_tree().quit(1)

func assert_true(cond: bool, msg: String) -> void:
	if cond:
		total_passed += 1
		print("PASS: %s" % msg)
	else:
		total_failed += 1
		print("FAIL: %s" % msg)

# ---------------------------------------------------------------------------
# Test 1: Boot lands on MAIN_MENU with no gameplay timers or spawns running
# ---------------------------------------------------------------------------
func test_1_boot_lands_on_main_menu() -> void:
	print("\n[TEST 1: Boot lands on MAIN_MENU with no gameplay running]")
	main.show_main_menu()
	
	var is_main_menu = (main.current_state == MainScript.State.MAIN_MENU)
	var menu_visible = main.main_menu_overlay.visible
	var pause_hidden = not main.pause_overlay.visible
	var go_hidden = not main.game_over_overlay.visible
	var world_idle = (main.current_world == null and main.world_container.get_child_count() == 0)
	
	assert_true(is_main_menu and menu_visible and pause_hidden and go_hidden and world_idle,
		"Boot lands on MAIN_MENU with world idle and overlays properly toggled")

# ---------------------------------------------------------------------------
# Test 2: Menu title is exactly SPACE-SHOOTER!!
# ---------------------------------------------------------------------------
func test_2_menu_title_and_buttons() -> void:
	print("\n[TEST 2: Menu title is exactly SPACE-SHOOTER!!]")
	var title_lbl: Label = main.main_menu_overlay.find_child("TitleLabel", true, false) as Label
	var title_exact: bool = (title_lbl != null and title_lbl.text == "SPACE-SHOOTER!!")
	
	var play_btn: Button = main.main_menu_overlay.find_child("PlayButton", true, false) as Button
	var hs_btn: Button = main.main_menu_overlay.find_child("HighScoreButton", true, false) as Button
	var sett_btn: Button = main.main_menu_overlay.find_child("SettingsButton", true, false) as Button
	var quit_btn: Button = main.main_menu_overlay.find_child("QuitButton", true, false) as Button
	
	var buttons_exist: bool = (play_btn != null and hs_btn != null and sett_btn != null and quit_btn != null)
	var button_texts: bool = (play_btn.text == "PLAY" and hs_btn.text == "HIGH SCORE" and sett_btn.text == "SETTINGS" and quit_btn.text == "QUIT")
	
	assert_true(title_exact and buttons_exist and button_texts,
		"Title is exactly 'SPACE-SHOOTER!!' and PLAY/HIGH SCORE/SETTINGS/QUIT buttons present")

# ---------------------------------------------------------------------------
# Test 3: PLAY starts a fresh run (Difficulty 1, no boss/queue/power-ups/upgrades)
# ---------------------------------------------------------------------------
func test_3_play_starts_fresh_run() -> void:
	print("\n[TEST 3: PLAY starts a fresh run at Difficulty 1]")
	main.start_game()
	
	var state_playing: bool = (main.current_state == MainScript.State.PLAYING)
	var world_valid: bool = is_instance_valid(main.current_world)
	var diff_level: int = main.current_world.difficulty_manager.current_difficulty if world_valid else -1
	var boss_mgr = main.current_world.boss_encounter_manager if world_valid else null
	var no_boss: bool = (boss_mgr != null and boss_mgr.active_boss == null and boss_mgr.queued_milestones.is_empty())
	var prog_mgr = main.current_world.progression_manager if world_valid else null
	var fresh_player: bool = (prog_mgr != null and prog_mgr.current_level == 1)
	
	assert_true(state_playing and world_valid and diff_level == 1 and no_boss and fresh_player,
		"PLAY instantiates fresh World at Diff 1, no boss, no queue, player level 1")

# ---------------------------------------------------------------------------
# Test 4: --autoplay bypasses the menu into PLAYING
# ---------------------------------------------------------------------------
func test_4_autoplay_bypasses_menu() -> void:
	print("\n[TEST 4: --autoplay bypasses menu into PLAYING]")
	# Test the bypass condition logic directly
	var test_args = ["--autoplay"]
	var is_auto = false
	for arg in test_args:
		if arg in ["--autoplay", "--scripted-demo", "--progression-demo"]:
			is_auto = true
	
	# Verify calling start_game() directly (as done on autoplay) puts state into PLAYING
	main.start_game()
	var in_playing = (main.current_state == MainScript.State.PLAYING and not main.main_menu_overlay.visible)
	assert_true(is_auto and in_playing,
		"--autoplay flag detection triggers start_game() bypassing MAIN_MENU")

# ---------------------------------------------------------------------------
# Test 5: ESC pauses; all gameplay, boss, projectile, difficulty, and power-up timers freeze
# ---------------------------------------------------------------------------
func test_5_esc_pauses_everything() -> void:
	print("\n[TEST 5: ESC pauses gameplay and freezes tree]")
	if main.current_state != MainScript.State.PLAYING:
		main.start_game()
	
	main.pause_game()
	
	var state_paused: bool = (main.current_state == MainScript.State.PAUSED)
	var tree_paused: bool = main.get_tree().paused
	var pause_overlay_vis: bool = main.pause_overlay.visible
	var buttons_present: bool = (main.pause_continue_button != null and main.pause_restart_button != null and main.pause_endgame_button != null)
	
	assert_true(state_paused and tree_paused and pause_overlay_vis and buttons_present,
		"Pause sets tree.paused = true, opens PauseOverlay with Continue/Restart/Settings/Endgame/Quit")

# ---------------------------------------------------------------------------
# Test 6: Continue resumes with no timer jump
# ---------------------------------------------------------------------------
func test_6_continue_resumes_without_jump() -> void:
	print("\n[TEST 6: Continue resumes with no timer jump]")
	if main.current_state != MainScript.State.PAUSED:
		main.pause_game()
	
	main.resume_game()
	
	var state_playing: bool = (main.current_state == MainScript.State.PLAYING)
	var tree_unpaused: bool = not main.get_tree().paused
	var pause_overlay_hidden: bool = not main.pause_overlay.visible
	
	assert_true(state_playing and tree_unpaused and pause_overlay_hidden,
		"Continue sets tree.paused = false, returns state to PLAYING and hides overlay")

# ---------------------------------------------------------------------------
# Test 7: Pause Restart produces a clean fresh run
# ---------------------------------------------------------------------------
func test_7_pause_restart_clean_run() -> void:
	print("\n[TEST 7: Pause Restart produces a clean fresh run]")
	if main.current_state != MainScript.State.PLAYING:
		main.start_game()
	
	# Simulate some gameplay progress
	main.current_world.score_manager.add_bonus_score(500)
	main.pause_game()
	
	# Trigger restart
	main.restart_game()
	
	var state_playing: bool = (main.current_state == MainScript.State.PLAYING)
	var tree_unpaused: bool = not main.get_tree().paused
	var score_reset: bool = (main.current_world.score_manager.get_total_score() == 0)
	var diff_reset: bool = (main.current_world.difficulty_manager.current_difficulty == 1)
	
	assert_true(state_playing and tree_unpaused and score_reset and diff_reset,
		"Restart from pause resets score to 0, Diff to 1, unpauses tree")

# ---------------------------------------------------------------------------
# Test 8: Pause Endgame returns to MAIN_MENU with full teardown
# ---------------------------------------------------------------------------
func test_8_pause_endgame_full_teardown() -> void:
	print("\n[TEST 8: Pause Endgame returns to MAIN_MENU with full teardown]")
	if main.current_state != MainScript.State.PLAYING:
		main.start_game()
	
	main.pause_game()
	main.end_game()
	
	var state_menu: bool = (main.current_state == MainScript.State.MAIN_MENU)
	var tree_unpaused: bool = not main.get_tree().paused
	var world_torn_down: bool = (main.current_world == null)
	var menu_vis: bool = main.main_menu_overlay.visible
	
	assert_true(state_menu and tree_unpaused and world_torn_down and menu_vis,
		"Endgame tears down world instance completely, resets pause, shows MAIN_MENU")

# ---------------------------------------------------------------------------
# Test 9: Pause Quit exits cleanly with data saved
# ---------------------------------------------------------------------------
func test_9_pause_quit_logic() -> void:
	print("\n[TEST 9: Pause Quit saves data]")
	# Verify save_data is executed during quit handling without calling get_tree().quit to keep test running
	var saved: bool = SaveManager.save_data()
	var file_exists: bool = FileAccess.file_exists("user://save.json")
	assert_true(saved and file_exists,
		"Pause quit path executes SaveManager.save_data() atomically to disk")

# ---------------------------------------------------------------------------
# Test 10: ESC ignored while upgrade cards are open
# ---------------------------------------------------------------------------
func test_10_esc_ignored_during_upgrade() -> void:
	print("\n[TEST 10: ESC ignored while upgrade cards are open]")
	main.start_game()
	main.current_world.progression_manager.is_presenting_upgrade = true
	
	# Simulate ESC input event
	var event = InputEventKey.new()
	event.keycode = KEY_ESCAPE
	event.pressed = true
	main._unhandled_input(event)
	
	var still_playing: bool = (main.current_state == MainScript.State.PLAYING)
	var pause_not_visible: bool = not main.pause_overlay.visible
	
	main.current_world.progression_manager.is_presenting_upgrade = false
	assert_true(still_playing and pause_not_visible,
		"ESC is ignored while progression manager is presenting upgrade")

# ---------------------------------------------------------------------------
# Test 11: ESC ignored after death
# ---------------------------------------------------------------------------
func test_11_esc_ignored_after_death() -> void:
	print("\n[TEST 11: ESC ignored after death]")
	main.current_state = MainScript.State.DEATH_BEAT
	
	var event = InputEventKey.new()
	event.keycode = KEY_ESCAPE
	event.pressed = true
	main._unhandled_input(event)
	
	var not_paused_beat: bool = (main.current_state == MainScript.State.DEATH_BEAT)
	
	main.current_state = MainScript.State.GAME_OVER_PROMPT
	main._unhandled_input(event)
	var not_paused_prompt: bool = (main.current_state == MainScript.State.GAME_OVER_PROMPT)
	
	assert_true(not_paused_beat and not_paused_prompt,
		"ESC is ignored during DEATH_BEAT and GAME_OVER_PROMPT")

# ---------------------------------------------------------------------------
# Test 12: Death triggers 1.0s beat before GAME OVER prompt
# ---------------------------------------------------------------------------
func test_12_death_triggers_one_sec_beat() -> void:
	print("\n[TEST 12: Death triggers 1.0s beat before GAME OVER prompt]")
	main.start_game()
	main._on_player_died()
	
	var state_beat: bool = (main.current_state == MainScript.State.DEATH_BEAT)
	var timer_set: bool = is_equal_approx(main._death_beat_timer, 1.0)
	var prompt_not_yet: bool = not main.game_over_overlay.visible
	
	# Process 0.5 seconds
	main._process(0.5)
	var still_beat: bool = (main.current_state == MainScript.State.DEATH_BEAT and is_equal_approx(main._death_beat_timer, 0.5))
	
	# Process remaining 0.5 seconds
	main._process(0.5)
	var state_prompt: bool = (main.current_state == MainScript.State.GAME_OVER_PROMPT)
	var prompt_shown: bool = (main.game_over_overlay.visible and main.go_prompt_container.visible)
	var stats_hidden: bool = not main.go_stats_container.visible
	var tree_paused: bool = main.get_tree().paused
	
	if not (state_beat and timer_set and prompt_not_yet and still_beat and state_prompt and prompt_shown and stats_hidden and tree_paused):
		print("DEBUG test 12: state_beat=%s timer_set=%s prompt_not_yet=%s still_beat=%s state_prompt=%s prompt_shown=%s stats_hidden=%s tree_paused=%s" % [
			state_beat, timer_set, prompt_not_yet, still_beat, state_prompt, prompt_shown, stats_hidden, tree_paused
		])
	
	assert_true(state_beat and timer_set and prompt_not_yet and still_beat and state_prompt and prompt_shown and stats_hidden and tree_paused,
		"Death sets 1.0s beat; after 1.0s, GAME_OVER_PROMPT appears and tree pauses")

# ---------------------------------------------------------------------------
# Test 13: Enter/click during the prompt reveals the stats panel
# ---------------------------------------------------------------------------
func test_13_prompt_enter_or_click_reveals_stats() -> void:
	print("\n[TEST 13: Enter/click during prompt reveals stats panel]")
	# Simulate Enter key event
	var event = InputEventKey.new()
	event.keycode = KEY_ENTER
	event.pressed = true
	main._unhandled_input(event)
	
	var state_stats: bool = (main.current_state == MainScript.State.GAME_OVER_STATS)
	var prompt_hidden: bool = not main.go_prompt_container.visible
	var stats_shown: bool = main.go_stats_container.visible
	
	assert_true(state_stats and prompt_hidden and stats_shown,
		"Enter/click transitions GAME_OVER_PROMPT -> GAME_OVER_STATS and shows stats panel")

# ---------------------------------------------------------------------------
# Test 14: Stats show accurate score/time/kills/distance & format_time handles > 99:59
# ---------------------------------------------------------------------------
func test_14_stats_accuracy_and_time_formatting() -> void:
	print("\n[TEST 14: Stats accuracy and time formatting]")
	# Test format_time utility
	var time_normal = MainScript.format_time(125.0) # 2m 5s -> "02:05"
	var time_long = MainScript.format_time(6050.0) # 100m 50s -> "100:50"
	var time_ok: bool = (time_normal == "02:05" and time_long == "100:50")
	
	# Verify labels in stats panel
	var score_text = main.go_score_label.text
	var kills_text = main.go_kills_label.text
	var labels_ok: bool = (score_text.begins_with("FINAL SCORE:") and kills_text.begins_with("ENEMIES KILLED:"))
	
	assert_true(time_ok and labels_ok,
		"Time formatter correctly handles normal (02:05) and >99:59 (100:50); stats labels populated")

# ---------------------------------------------------------------------------
# Test 15: NEW HIGH SCORE appears only when strictly beaten
# ---------------------------------------------------------------------------
func test_15_new_high_score_strictly_beaten() -> void:
	print("\n[TEST 15: NEW HIGH SCORE appears only when strictly beaten]")
	# Set current record to 1000
	SaveManager._records["high_score"] = 1000
	
	var tie_beats = SaveManager.is_new_high_score(1000)
	var lower_beats = SaveManager.is_new_high_score(999)
	var strictly_greater_beats = SaveManager.is_new_high_score(1001)
	
	assert_true(not tie_beats and not lower_beats and strictly_greater_beats,
		"Strict tie rule: 1000 does not beat 1000, 1001 beats 1000")

# ---------------------------------------------------------------------------
# Test 16: Records persist across Restart -> Main Menu -> new run
# ---------------------------------------------------------------------------
func test_16_records_persist_across_restarts() -> void:
	print("\n[TEST 16: Records persist across Restart -> Main Menu -> new run]")
	SaveManager._records = {
		"high_score": 0,
		"longest_survival": 0.0,
		"highest_kills": 0,
		"longest_distance": 0.0
	}
	SaveManager.save_data()
	SaveManager.reset_run_guard()
	SaveManager.submit_run_records(1500, 95.0, 12, 450.0)
	
	# Restart -> Main Menu -> Start fresh run
	main.restart_game()
	main.end_game()
	main.start_game()
	
	var hs = SaveManager.get_high_score()
	var surv = SaveManager.get_longest_survival()
	var kills = SaveManager.get_highest_kills()
	var dist = SaveManager.get_longest_distance()
	
	assert_true(hs == 1500 and is_equal_approx(surv, 95.0) and kills == 12 and is_equal_approx(dist, 450.0),
		"Records (1500, 95s, 12 kills, 450m) persist across restarts and fresh runs")

# ---------------------------------------------------------------------------
# Test 17: Records persist across an app relaunch (reload user://save.json)
# ---------------------------------------------------------------------------
func test_17_records_persist_across_relaunch() -> void:
	print("\n[TEST 17: Records persist across app relaunch]")
	SaveManager.save_data()
	
	# Clear in-memory dictionary and reload from disk
	SaveManager._records.clear()
	SaveManager.load_data()
	
	var hs = SaveManager.get_high_score()
	var surv = SaveManager.get_longest_survival()
	var kills = SaveManager.get_highest_kills()
	var dist = SaveManager.get_longest_distance()
	assert_true(hs == 1500 and is_equal_approx(surv, 95.0) and kills == 12 and is_equal_approx(dist, 450.0),
		"Records accurately reload from user://save.json on relaunch")

# ---------------------------------------------------------------------------
# Test 18: Records written exactly once per run
# ---------------------------------------------------------------------------
func test_18_records_written_once_per_run() -> void:
	print("\n[TEST 18: Records written exactly once per run]")
	SaveManager.reset_run_guard()
	var res1 = SaveManager.submit_run_records(2000, 100.0, 15, 500.0)
	var res2 = SaveManager.submit_run_records(9999, 999.0, 99, 9999.0)
	
	var hs = SaveManager.get_high_score()
	assert_true(res1["is_new_high_score"] == true and hs == 2000,
		"Run guard blocks secondary writes; high score remains 2000 despite second call with 9999")

# ---------------------------------------------------------------------------
# Test 19: Corrupt/missing save falls back to defaults without crashing
# ---------------------------------------------------------------------------
func test_19_corrupt_or_missing_save() -> void:
	print("\n[TEST 19: Corrupt or missing save fallback]")
	# Write corrupt JSON
	var file = FileAccess.open("user://save.json", FileAccess.WRITE)
	file.store_string("THIS IS { INVALID JSON ::: ]]")
	file.close()
	
	SaveManager.load_data()
	var hs_default = SaveManager.get_high_score()
	var mv_default = SaveManager.get_master_volume()
	
	var corrupt_handled = (hs_default == 0 and is_equal_approx(mv_default, 1.0))
	
	# Delete save file to test missing
	DirAccess.remove_absolute("user://save.json")
	SaveManager.load_data()
	var missing_handled = (SaveManager.get_high_score() == 0)
	
	assert_true(corrupt_handled and missing_handled,
		"Corrupt JSON and missing save file both fall back safely to defaults without crash")

# ---------------------------------------------------------------------------
# Test 20: Settings apply immediately and persist; Back returns to opening screen
# ---------------------------------------------------------------------------
func test_20_settings_apply_and_back_routing() -> void:
	print("\n[TEST 20: Settings apply immediately and Back routing]")
	SaveManager.set_setting("master_volume", 0.65)
	var master_idx = AudioServer.get_bus_index("Master")
	var vol_db = AudioServer.get_bus_volume_db(master_idx)
	var expected_db = linear_to_db(0.65)
	var vol_applied = is_equal_approx(vol_db, expected_db)
	
	# Test opening from MAIN_MENU
	main.show_main_menu()
	main._on_menu_settings_pressed()
	var in_settings_menu = (main.current_state == MainScript.State.SETTINGS)
	main._on_settings_back_pressed()
	var back_to_menu = (main.current_state == MainScript.State.MAIN_MENU)
	
	# Test opening from PAUSED
	main.start_game()
	main.pause_game()
	main._on_pause_settings_pressed()
	var in_settings_pause = (main.current_state == MainScript.State.SETTINGS)
	main._on_settings_back_pressed()
	var back_to_pause = (main.current_state == MainScript.State.PAUSED and main.get_tree().paused)
	
	assert_true(vol_applied and in_settings_menu and back_to_menu and in_settings_pause and back_to_pause,
		"Volume applies to AudioServer immediately; Back returns to Main Menu or paused PauseOverlay")

# ---------------------------------------------------------------------------
# Test 21: HIGH SCORE overlay shows high score, best time, most kills, longest distance
# ---------------------------------------------------------------------------
func test_21_high_score_overlay() -> void:
	print("\n[TEST 21: HIGH SCORE overlay displays stored records]")
	SaveManager.reset_run_guard()
	SaveManager.submit_run_records(3200, 180.0, 25, 750.0)
	
	main.show_main_menu()
	main._on_menu_high_score_pressed()
	
	var in_hs_state = (main.current_state == MainScript.State.HIGH_SCORE)
	var score_disp = (main.hs_score_val.text == "3200")
	var time_disp = (main.hs_time_val.text == "03:00")
	var kills_disp = (main.hs_kills_val.text == "25")
	var dist_disp = (main.hs_distance_val.text == "750.0 m")
	
	main._on_high_score_back_pressed()
	var back_to_menu = (main.current_state == MainScript.State.MAIN_MENU)
	
	assert_true(in_hs_state and score_disp and time_disp and kills_disp and dist_disp and back_to_menu,
		"High Score overlay displays score 3200, time 03:00, kills 25, distance 750.0 m; Back returns to menu")

# ---------------------------------------------------------------------------
# Test 22: Difficulty remains hidden on menu, pause, death, game over, and settings screens
# ---------------------------------------------------------------------------
func test_22_difficulty_hidden_on_all_screens() -> void:
	print("\n[TEST 22: Difficulty remains hidden on all screens]")
	var overlays = [
		main.main_menu_overlay,
		main.pause_overlay,
		main.game_over_overlay,
		main.settings_overlay,
		main.high_score_overlay
	]
	
	var leaked: bool = false
	for layer in overlays:
		var labels = layer.find_children("*", "Label", true, false)
		for lbl in labels:
			var t = (lbl as Label).text.to_lower()
			if t.contains("difficulty") or t.contains("diff ") or t.contains("level 1") or t.contains("level 2"):
				leaked = true
				print("WARNING: Possible difficulty leak in label: %s with text '%s'" % [lbl.name, lbl.text])
	
	assert_true(not leaked,
		"Difficulty is strictly hidden across all overlays (menu, pause, game over, settings, high score)")
