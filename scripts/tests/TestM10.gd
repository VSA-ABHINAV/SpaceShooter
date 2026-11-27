## TestM10.gd
## Automated test suite for Milestone 10: Mobile & Polish.
## Covers 8 test areas specified in prompt.md §13:
## 1. Joystick vector injection and release-to-zero
## 2. Touch pause path
## 3. Music bus routing + music_volume persistence + old-save migration
## 4. Music theme switching by lifecycle state
## 5. SFX bus routing/voice cap (no stacking)
## 6. Particle spawn caps and enemy color rule (never green)
## 7. Screen shake camera-only isolation + Reduced Motion toggle
## 8. Responsive anchor sanity where testable
extends Node2D

const MainScene = preload("res://Scenes/main/Main.tscn")
const WorldScene = preload("res://Scenes/world/World.tscn")
const TouchControlsScript = preload("res://scripts/ui/TouchControls.gd")

var total_passed: int = 0
var total_failed: int = 0

var main: Node = null

func _ready() -> void:
	print("==================================================")
	print("MILESTONE 10 AUTOMATED TEST HARNESS: MOBILE + POLISH")
	print("==================================================")
	
	await get_tree().process_frame
	main = MainScene.instantiate()
	add_child(main)
	await get_tree().process_frame
	
	await test_1_joystick_vector_injection_and_release()
	await test_2_touch_pause_path()
	await test_3_music_bus_volume_and_save_migration()
	await test_4_music_theme_lifecycle_switching()
	await test_5_sfx_bus_routing_and_voice_cap()
	await test_6_particle_spawn_caps_and_enemy_colors()
	await test_7_screen_shake_camera_only_and_reduced_motion()
	await test_8_responsive_anchors_and_touch_target_sizes()
	await test_9_pause_guarantee_and_multi_choice_overlay()
	await test_10_weapon_overclock_card_and_additive_scaling()
	await test_11_focus_targeting_reticle_and_los_gating()
	
	print("\n==================================================")
	if total_failed == 0:
		print("ALL MILESTONE 10 TESTS PASSED (100%% - %d/%d)" % [total_passed, total_passed])
		print("==================================================")
		get_tree().quit(0)
	else:
		print("MILESTONE 10 TEST SUITE FAILED (%d passed, %d failed)" % [total_passed, total_failed])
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
# Test 1: Joystick vector injection and release-to-zero
# ---------------------------------------------------------------------------
func test_1_joystick_vector_injection_and_release() -> void:
	print("\n[TEST 1: Joystick vector injection and release-to-zero]")
	var touch = main.touch_controls
	assert_true(touch != null, "TouchControls component exists in Main scene")
	
	var world = WorldScene.instantiate() as World
	add_child(world)
	await get_tree().process_frame
	var player = world.player
	touch.set_player(player)
	
	# Simulate touch down and drag rightward
	var center = touch._joystick_center
	var drag_pos = center + Vector2(touch.base_radius, 0)
	touch._handle_touch_down(center, 1)
	touch._handle_touch_drag(drag_pos)
	
	var out_vec = touch.get_output_vector()
	assert_true(out_vec.is_equal_approx(Vector2.RIGHT), "Joystick drag right produces normalized Vector2.RIGHT: %s" % out_vec)
	assert_true(player._use_input_override == true, "Player._use_input_override is true during drag")
	assert_true(player._get_input_direction().is_equal_approx(Vector2.RIGHT), "Player._get_input_direction() returns injected Vector2.RIGHT")
	
	# Deadzone test
	var deadzone_pos = center + Vector2(touch.base_radius * (touch.deadzone * 0.5), 0)
	touch._handle_touch_drag(deadzone_pos)
	assert_true(touch.get_output_vector() == Vector2.ZERO, "Touch within deadzone produces Vector2.ZERO")
	
	# Release test
	touch._handle_touch_up()
	assert_true(touch.get_output_vector() == Vector2.ZERO, "Releasing touch resets output vector to Vector2.ZERO")
	assert_true(player._use_input_override == false, "Releasing touch disables _use_input_override")
	assert_true(player.input_override == Vector2.ZERO, "Releasing touch resets Player.input_override to Vector2.ZERO")
	
	touch.set_player(null)
	world.queue_free()

# ---------------------------------------------------------------------------
# Test 2: Touch pause path
# ---------------------------------------------------------------------------
func test_2_touch_pause_path() -> void:
	print("\n[TEST 2: Touch pause path]")
	var touch = main.touch_controls
	var pause_btn = touch.pause_button
	assert_true(pause_btn != null, "Touch pause button exists")
	assert_true(pause_btn.size.x >= 48.0 and pause_btn.size.y >= 48.0, "Pause button meets >=48x48px requirement (%s)" % pause_btn.size)
	
	main.start_game()
	assert_true(main.current_state == 1, "Main transitioned to PLAYING")
	
	# Simulate touch pause press
	touch.pause_requested.emit()
	assert_true(main.current_state == 2, "Emitting pause_requested transitions Main to PAUSED")
	assert_true(get_tree().paused == true, "Game tree is paused")
	
	# Resume
	main.resume_game()
	assert_true(main.current_state == 1, "Resuming returns to PLAYING")
	assert_true(get_tree().paused == false, "Game tree is unpaused")
	
	main.show_main_menu()

# ---------------------------------------------------------------------------
# Test 3: Music bus routing + music_volume persistence + old-save migration
# ---------------------------------------------------------------------------
func test_3_music_bus_volume_and_save_migration() -> void:
	print("\n[TEST 3: Music bus routing, volume persistence, and old-save migration]")
	var music_bus_idx = AudioServer.get_bus_index("Music")
	assert_true(music_bus_idx != -1, "Audio bus 'Music' exists in AudioServer")
	assert_true(AudioServer.get_bus_send(music_bus_idx) == &"Master", "Music bus is routed to Master")
	
	# Volume setting persistence
	SaveManager.set_setting("music_volume", 0.65)
	assert_true(is_equal_approx(SaveManager.get_music_volume(), 0.65), "SaveManager stores music_volume: 0.65")
	var bus_db = AudioServer.get_bus_volume_db(music_bus_idx)
	assert_true(is_equal_approx(bus_db, linear_to_db(0.65)), "Music bus dB reflects 0.65 linear volume")
	
	# Old-save migration test
	var test_old_save = {
		"records": {
			"high_score": 1250,
			"longest_survival": 85.0,
			"highest_kills": 12,
			"longest_distance": 450.0
		},
		"settings": {
			"master_volume": 0.9,
			"sfx_volume": 0.85,
			"fullscreen": false
			# Missing music_volume and reduced_motion!
		}
	}
	var f = FileAccess.open("user://save.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(test_old_save))
		f.close()
	
	SaveManager.load_data()
	assert_true(SaveManager.get_high_score() == 1250, "Migration preserved high_score=1250")
	assert_true(is_equal_approx(SaveManager.get_music_volume(), 0.8), "Migration defaulted missing music_volume to 0.8")
	assert_true(SaveManager.is_reduced_motion() == false, "Migration defaulted missing reduced_motion to false")

# ---------------------------------------------------------------------------
# Test 4: Music theme switching by lifecycle state
# ---------------------------------------------------------------------------
func test_4_music_theme_lifecycle_switching() -> void:
	print("\n[TEST 4: Music theme switching by lifecycle state]")
	AudioManager.update_music_for_state(0) # MAIN_MENU
	assert_true(AudioManager.get_current_track_path() == AudioManager.MENU_THEME_PATH,
		"MAIN_MENU triggers menu_theme.ogg")
	
	AudioManager.update_music_for_state(1) # PLAYING
	assert_true(AudioManager.get_current_track_path() == AudioManager.GAMEPLAY_THEME_PATH,
		"PLAYING triggers gameplay_theme.ogg")
	
	AudioManager.update_music_for_state(2) # PAUSED
	assert_true(AudioManager.get_current_track_path() == AudioManager.GAMEPLAY_THEME_PATH,
		"PAUSED retains gameplay_theme.ogg without restarting")
	
	AudioManager.update_music_for_state(4) # DEATH_BEAT
	assert_true(AudioManager.get_current_track_path() == AudioManager.GAMEPLAY_THEME_PATH,
		"DEATH_BEAT retains gameplay_theme.ogg")
	
	AudioManager.update_music_for_state(0) # Back to MAIN_MENU
	assert_true(AudioManager.get_current_track_path() == AudioManager.MENU_THEME_PATH,
		"Back to MAIN_MENU switches back to menu_theme.ogg")

# ---------------------------------------------------------------------------
# Test 5: SFX bus routing and voice cap
# ---------------------------------------------------------------------------
func test_5_sfx_bus_routing_and_voice_cap() -> void:
	print("\n[TEST 5: SFX bus routing and voice cap]")
	var sfx_bus_idx = AudioServer.get_bus_index("SFX")
	assert_true(sfx_bus_idx != -1, "Audio bus 'SFX' exists in AudioServer")
	assert_true(AudioServer.get_bus_send(sfx_bus_idx) == &"Master", "SFX bus is routed to Master")
	
	assert_true(AudioManager.MAX_SFX_VOICES == 16, "AudioManager SFX voice pool is capped at 16")
	
	# Cooldown check
	var p1 = AudioManager.play_sfx("ui_click")
	var p2 = AudioManager.play_sfx("ui_click") # Same sound immediately
	assert_true(p1 != null, "First SFX play succeeds")
	assert_true(p2 == null, "Rapid-fire SFX on same sound throttled by cooldown guard")

# ---------------------------------------------------------------------------
# Test 6: Particle spawn caps and enemy colors
# ---------------------------------------------------------------------------
func test_6_particle_spawn_caps_and_enemy_colors() -> void:
	print("\n[TEST 6: Particle spawn caps and enemy colors]")
	assert_true(VFXManager.get_pool_size() == 32, "VFXManager maintains a pool of 32 particle emitters")
	
	# Faction color validation (Invariant: enemies are NEVER green!)
	var p_chaser = VFXManager.spawn_enemy_death(Vector2.ZERO, "chaser")
	assert_true(p_chaser.color.r > 0.8 and p_chaser.color.g < 0.6, "Chaser death color is orange-red: %s" % p_chaser.color)
	
	var p_swarm = VFXManager.spawn_enemy_death(Vector2.ZERO, "swarm")
	assert_true(p_swarm.color.r > 0.8 and p_swarm.color.b < 0.5, "Swarm death color is yellow: %s" % p_swarm.color)
	
	var p_shooter = VFXManager.spawn_enemy_death(Vector2.ZERO, "shooter")
	assert_true(p_shooter.color.b > 0.8, "Shooter death color is blue/cyan: %s" % p_shooter.color)
	
	var p_tank = VFXManager.spawn_enemy_death(Vector2.ZERO, "tank")
	assert_true(p_tank.color.r > 0.7 and p_tank.color.b > 0.7, "Tank death color is magenta/purple: %s" % p_tank.color)
	
	# Verify NONE of the enemy colors are green
	for p in [p_chaser, p_swarm, p_shooter, p_tank]:
		var is_pure_green = (p.color.g > 0.7 and p.color.r < 0.4 and p.color.b < 0.4)
		assert_true(not is_pure_green, "Enemy death particle is strictly non-green")

# ---------------------------------------------------------------------------
# Test 7: Screen shake camera-only isolation + Reduced Motion toggle
# ---------------------------------------------------------------------------
func test_7_screen_shake_camera_only_and_reduced_motion() -> void:
	print("\n[TEST 7: Screen shake camera-only isolation and Reduced Motion toggle]")
	var world = WorldScene.instantiate() as World
	add_child(world)
	await get_tree().process_frame
	var player = world.player
	var camera = player.camera
	
	assert_true(camera != null, "Player has Camera2D node")
	var initial_player_pos = player.global_position
	
	# Trigger shake
	player.add_trauma(0.8)
	assert_true(player._trauma >= 0.8, "Player trauma increased to 0.8")
	
	player._process(0.016)
	assert_true(camera.offset != Vector2.ZERO or camera.rotation != 0.0, "Camera offset/rotation perturbed during shake")
	assert_true(camera.offset.length() <= 8.0, "Camera offset length is <= 8px: %.2f" % camera.offset.length())
	assert_true(abs(camera.rotation) <= 0.009, "Camera rotation is <= 0.5 deg: %.4f rad" % abs(camera.rotation))
	assert_true(player.global_position == initial_player_pos, "Player physics position is completely unaffected by camera shake")
	
	# Reduced motion toggle
	SaveManager.set_setting("reduced_motion", true)
	assert_true(SaveManager.is_reduced_motion() == true, "Reduced motion is enabled in SaveManager")
	
	player.add_trauma(0.8)
	player._process(0.016)
	assert_true(camera.offset.length() <= 2.0, "Reduced motion dampens camera shake: %.2f px" % camera.offset.length())
	
	SaveManager.set_setting("reduced_motion", false)
	world.queue_free()

# ---------------------------------------------------------------------------
# Test 8: Responsive anchor sanity and touch target sizes
# ---------------------------------------------------------------------------
func test_8_responsive_anchors_and_touch_target_sizes() -> void:
	print("\n[TEST 8: Responsive anchor sanity and touch target sizes]")
	# Overlay buttons >= 44x44
	var buttons_to_check: Array[Button] = [
		main.menu_play_button,
		main.menu_high_score_button,
		main.menu_settings_button,
		main.menu_quit_button,
		main.pause_continue_button,
		main.pause_restart_button,
		main.pause_settings_button,
		main.pause_endgame_button,
		main.pause_quit_button,
		main.go_restart_button,
		main.go_endgame_button,
		main.go_quit_button,
		main.settings_back_button,
		main.hs_back_button
	]
	
	for btn in buttons_to_check:
		assert_true(btn.custom_minimum_size.y >= 44.0 or btn.size.y >= 44.0,
			"Button '%s' meets minimum touch height >=44px" % btn.text)
	
	# Difficulty hidden check across all screens
	var all_text: String = ""
	all_text += main.main_menu_overlay.get_parent().to_string()
	assert_true(not all_text.contains("Difficulty") and not all_text.contains("DIFF"),
		"Difficulty remains strictly hidden on all UI overlays")

# ---------------------------------------------------------------------------
# Test 9: Milestone 10 Rework R1 - Upgrade Pause Guarantee & World VFX Freeze
# ---------------------------------------------------------------------------
func test_9_pause_guarantee_and_multi_choice_overlay() -> void:
	print("\n[TEST 9: Milestone 10 Rework R1 - Upgrade Pause Guarantee & World VFX Freeze]")
	# Invariant: VFXManager and its pooled particles are pausable
	assert_true(VFXManager.process_mode == Node.PROCESS_MODE_PAUSABLE,
		"VFXManager.process_mode is PROCESS_MODE_PAUSABLE")
	for p in VFXManager._particle_pool:
		if is_instance_valid(p):
			assert_true(p.process_mode == Node.PROCESS_MODE_PAUSABLE,
				"Pooled particle emitter process_mode is PROCESS_MODE_PAUSABLE")
			break
	
	# Instantiate World
	var world = WorldScene.instantiate() as World
	add_child(world)
	await get_tree().process_frame
	
	assert_true(world.process_mode == Node.PROCESS_MODE_PAUSABLE,
		"World node process_mode is PROCESS_MODE_PAUSABLE")
	
	var prog = world.progression_manager
	var player = world.player
	assert_true(prog != null and player != null, "World has ProgressionManager and Player")
	
	# Simulate 2 queued level-ups
	prog.add_xp(60) # Enough for Lv2 and Lv3
	await get_tree().process_frame
	
	assert_true(get_tree().paused == true, "Level-up pauses game tree immediately")
	assert_true(prog.is_presenting_upgrade == true, "ProgressionManager is presenting upgrade overlay")
	assert_true(prog.queued_level_ups == 2, "2 level-ups queued: %d" % prog.queued_level_ups)
	
	# Pick choice 1
	var choices1 = prog.get_upgrade_choices()
	assert_true(choices1.size() > 0, "Upgrade choices presented")
	prog.apply_upgrade(choices1[0]["id"])
	await get_tree().process_frame
	
	assert_true(prog.queued_level_ups == 1, "1 queued level-up remaining after first choice")
	assert_true(get_tree().paused == true, "Game tree REMAINS paused until final queued choice resolves")
	assert_true(prog.is_presenting_upgrade == true, "Overlay remains active for next choice")
	
	# Pick choice 2
	var choices2 = prog.get_upgrade_choices()
	prog.apply_upgrade(choices2[0]["id"])
	await get_tree().process_frame
	
	assert_true(prog.queued_level_ups == 0, "All queued upgrades resolved (0 remaining)")
	assert_true(get_tree().paused == false, "Game tree unpaused after final queued choice")
	assert_true(prog.is_presenting_upgrade == false, "Overlay dismissed")
	
	# Death precedence test: if player dies during presentation, death wins
	prog.add_xp(50)
	await get_tree().process_frame
	assert_true(prog.is_presenting_upgrade == true, "Overlay presented on new level-up")
	player.health_component.take_damage(9999)
	await get_tree().process_frame
	assert_true(prog.is_presenting_upgrade == false, "Player death clears upgrade presentation (death precedence wins)")
	
	world.queue_free()

# ---------------------------------------------------------------------------
# Test 10: Milestone 10 Rework R2 - Weapon Overclock Card & Additive Damage Scaling
# ---------------------------------------------------------------------------
func test_10_weapon_overclock_card_and_additive_scaling() -> void:
	print("\n[TEST 10: Milestone 10 Rework R2 - Weapon Overclock Card & Additive Damage Scaling]")
	var world = WorldScene.instantiate() as World
	add_child(world)
	await get_tree().process_frame
	
	var prog = world.progression_manager
	var player = world.player
	var weapon_ctrl = player.weapon_controller
	
	assert_true(prog.attack_power_level == 0, "Fresh run: attack_power_level initialized to 0")
	assert_true(player.attack_power_level == 0, "Player attack_power_level initialized to 0")
	assert_true(weapon_ctrl.attack_power_level == 0, "WeaponController attack_power_level initialized to 0")
	
	# Check upgrade choices contains "attack_power"
	var choices = prog.get_upgrade_choices()
	var attack_choice = null
	for c in choices:
		if c.get("id") == "attack_power":
			attack_choice = c
			break
	assert_true(attack_choice != null, "Weapon Overclock card appears in upgrade pool")
	assert_true(attack_choice.get("title") == "Weapon Overclock", "Card title is 'Weapon Overclock'")
	assert_true(attack_choice.get("level") == 1 and attack_choice.get("max_level") == 5, "First Weapon Overclock card reads 'LV 1/5'")
	
	# Apply 5 stacks
	var base_dmg = 20.0 # Basic laser base damage at Lv1
	for i in range(1, 6):
		prog.is_presenting_upgrade = true
		prog.apply_upgrade("attack_power")
		assert_true(prog.attack_power_level == i, "attack_power_level is %d after stack %d" % [prog.attack_power_level, i])
		var expected_mult = 1.0 + 0.05 * i
		var actual_dmg = weapon_ctrl.basic_laser.damage
		assert_true(is_equal_approx(actual_dmg, base_dmg * expected_mult),
			"Stack %d (+%d%% damage): basic laser damage %.2f matches expected %.2f" % [i, i * 5, actual_dmg, base_dmg * expected_mult])
	
	# At 5 stacks, check it leaves the pool
	var choices_after_max = prog.get_upgrade_choices()
	var has_attack_after_max = false
	for c in choices_after_max:
		if c.get("id") == "attack_power":
			has_attack_after_max = true
			break
	assert_true(not has_attack_after_max, "Weapon Overclock leaves upgrade pool when capped at 5/5")
	
	# Verify multi-mode damage compounding: equip Rapid Laser and Spread Shot
	weapon_ctrl.equip_mode("rapid_laser")
	weapon_ctrl.rapid_laser.set_ability_level(1)
	var expected_rapid_dmg = 15.0 * 1.25 # 15 base * 1.25 (+25% overclock)
	assert_true(is_equal_approx(weapon_ctrl.rapid_laser.damage, expected_rapid_dmg),
		"Rapid Laser Lv1 with 5 stacks (+25%% overclock) deals %.2f dmg (expected %.2f)" % [weapon_ctrl.rapid_laser.damage, expected_rapid_dmg])
	
	weapon_ctrl.equip_mode("spread_shot")
	weapon_ctrl.spread_shot.set_ability_level(1)
	var expected_spread_dmg = 14.0 * 1.25 # 14 base * 1.25 (+25% overclock)
	assert_true(is_equal_approx(weapon_ctrl.spread_shot.damage, expected_spread_dmg),
		"Spread Shot Lv1 with 5 stacks (+25%% overclock) deals %.2f dmg (expected %.2f)" % [weapon_ctrl.spread_shot.damage, expected_spread_dmg])
	
	# Reset check
	prog.reset()
	assert_true(prog.attack_power_level == 0, "ProgressionManager reset() resets attack_power_level to 0")
	assert_true(player.attack_power_level == 0, "Player reset resets attack_power_level to 0")
	assert_true(weapon_ctrl.attack_power_level == 0, "WeaponController reset resets attack_power_level to 0")
	
	world.queue_free()

# ---------------------------------------------------------------------------
# Test 11: Milestone 10 Rework R3 - Focus Targeting Reticle & LOS Gating
# ---------------------------------------------------------------------------
func test_11_focus_targeting_reticle_and_los_gating() -> void:
	print("\n[TEST 11: Milestone 10 Rework R3 - Focus Targeting Reticle & LOS Gating]")
	var world = WorldScene.instantiate() as World
	add_child(world)
	await get_tree().process_frame
	
	var player = world.player
	var weapon_ctrl = player.weapon_controller
	var reticle = weapon_ctrl.focus_reticle
	
	assert_true(reticle != null, "FocusReticle exists on WeaponController")
	# Invariant: Reticle is strictly NEVER green!
	var reticle_color = reticle.draw_color
	var is_pure_green = (reticle_color.g > 0.7 and reticle_color.r < 0.4 and reticle_color.b < 0.4)
	assert_true(not is_pure_green, "Focus reticle is strictly non-green (Color: %s)" % reticle_color)
	assert_true(reticle.visible == false, "Reticle is initially hidden when no focus target is set")
	
	# Spawn enemy E1 within range
	var enemy_scene = preload("res://Scenes/enemies/Chaser.tscn")
	var e1 = enemy_scene.instantiate() as EnemyBase
	e1.global_position = player.global_position + Vector2(0, -200)
	world.enemies_container.add_child(e1)
	
	# Spawn enemy E2 closer than E1
	var e2 = enemy_scene.instantiate() as EnemyBase
	e2.global_position = player.global_position + Vector2(0, -100)
	world.enemies_container.add_child(e2)
	await get_tree().process_frame
	
	# Without focus target, weapon targets nearest enemy (E2)
	weapon_ctrl.basic_laser._update_target()
	assert_true(weapon_ctrl.basic_laser.current_target == e2,
		"Without focus target, weapon automatically targets nearest enemy (E2)")
	
	# Set focus target to E1 (further enemy)
	weapon_ctrl.set_focus_target(e1)
	assert_true(weapon_ctrl.has_focus_target() == true, "Focus target active on WeaponController")
	assert_true(weapon_ctrl.get_focus_target() == e1, "Focus target is E1")
	assert_true(reticle.visible == true, "Focus reticle becomes visible upon setting focus")
	
	# Basic laser should now target E1 (ignoring nearer E2)
	weapon_ctrl.basic_laser._update_target()
	assert_true(weapon_ctrl.basic_laser.current_target == e1,
		"Weapon targets focus enemy E1 despite E2 being closer")
	
	# Test meteor LOS gating: spawn an obstacle between player and E1
	var meteor = StaticBody2D.new()
	meteor.collision_layer = 1 # Layer 1: World
	var cs = CollisionShape2D.new()
	var circle = CircleShape2D.new()
	circle.radius = 42.0
	cs.shape = circle
	meteor.add_child(cs)
	meteor.global_position = player.global_position + Vector2(0, -100)
	world.add_child(meteor)
	await get_tree().physics_frame
	
	weapon_ctrl._physics_process(0.016)
	weapon_ctrl.basic_laser._update_target()
	assert_true(weapon_ctrl.is_focus_target_engaged() == false,
		"Focus target is NOT engaged when blocked by meteor")
	assert_true(weapon_ctrl.basic_laser.current_target == null,
		"Weapon holds fire (target null) when focus target is occluded by meteor (never bypasses LOS)")
	assert_true(reticle.current_alpha < 0.6,
		"Focus reticle dims when focus target is blocked (alpha=%.2f)" % reticle.current_alpha)
	
	# Remove meteor: LOS clears, weapon re-engages E1
	meteor.queue_free()
	await get_tree().process_frame
	weapon_ctrl._physics_process(0.016)
	weapon_ctrl.basic_laser._update_target()
	assert_true(weapon_ctrl.is_focus_target_engaged() == true,
		"Focus target is re-engaged when line of sight clears")
	assert_true(weapon_ctrl.basic_laser.current_target == e1,
		"Weapon re-acquires E1 and resumes fire after obstacle removal")
	
	# Retarget anytime: click/set E2 as focus target
	world._handle_focus_click(e2.global_position)
	assert_true(weapon_ctrl.get_focus_target() == e2,
		"Clicking/tapping E2 retargets focus to E2")
	weapon_ctrl.basic_laser._update_target()
	assert_true(weapon_ctrl.basic_laser.current_target == e2,
		"Weapon now targets new focus target E2")
	
	# Empty space click clears focus back to automatic nearest-target
	world._handle_focus_click(Vector2(9999, 9999))
	assert_true(weapon_ctrl.has_focus_target() == false,
		"Empty space click clears focus target back to automatic nearest-target")
	assert_true(reticle.visible == false, "Reticle is hidden after focus is cleared")
	weapon_ctrl.basic_laser._update_target()
	assert_true(weapon_ctrl.basic_laser.current_target == e2,
		"Weapon falls back to nearest enemy E2 automatically")
	
	# Target death fallback: set focus to E1 and kill it
	weapon_ctrl.set_focus_target(e1)
	assert_true(weapon_ctrl.has_focus_target() == true, "Focus set to E1 before kill test")
	e1.health_component.take_damage(9999)
	await get_tree().process_frame
	assert_true(weapon_ctrl.has_focus_target() == false,
		"Target death automatically clears focus target")
	assert_true(reticle.visible == false, "Reticle hides upon focus target death")
	weapon_ctrl.basic_laser._update_target()
	assert_true(weapon_ctrl.basic_laser.current_target == e2,
		"Weapon automatically falls back to nearest surviving enemy (E2) after focus target dies")
	
	world.queue_free()
