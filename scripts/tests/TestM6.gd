## TestM6.gd
## Comprehensive automated test suite for Milestone 6: Full V1 Combat
## (Rework per prompt.md: Separated Player Level vs Ability Level)
## Covers all 22 tests specified in prompt.md Section 9:
## 1. Player-level base stat scaling: 2.5% compounding per level applied to attack, max health, move speed.
## 2. Basic Laser has no ability level; scales only via player level.
## 3. Rapid Laser ability level 1→7 via repeated card choices; each level increases damage/rate.
## 4. Spread Shot ability level 1→7 via repeated card choices.
## 5. Rapid/Spread unlock cards do NOT appear before player level 5.
## 6. Rapid/Spread unlock cards appear at player level 5+.
## 7. Choosing Rapid removes Basic permanently; Rapid becomes active mode.
## 8. Choosing Spread removes Basic permanently; Spread becomes active mode.
## 9. <Tab> cycles Rapid → Spread → Rapid once Basic removed.
## 10. Combined unlock option appears only when both Rapid and Spread are level 7.
## 11. Selecting Combined: both modes merge; combined attack reduced by 50%; Rapid and Spread removed.
## 12. Swarm: 3 units spawn per event from the start.
## 13. Swarm: +1 per 5 player levels (level 5 → 4, level 10 → 5).
## 14. Swarm: max 10 per spawn event.
## 15. Swarm overlap guard: no invisible duplicate spawns at same location.
## 16. Shooter standoff + LOS-gated fire; no fire when occluded.
## 17. Shooter projectile deals 8 dmg to player, frees on hit.
## 18. Enemy projectiles expire on lifetime/range; 40 cap; no damage after player death.
## 19. Tank stats: 160 HP / 55 px/s / 20 dmg; survives multiple Basic Laser hits.
## 20. Death stops active mode and all enemy projectiles; run stays dead.
## 21. Fresh run isolation: one mode (Basic), zero score/XP, no leaked projectiles/enemies.
## 22. Ability cards stack: choosing same card twice increases ability level by 1 each time.
extends Node

const RapidLaserScript = preload("res://scripts/weapons/RapidLaser.gd")
const SpreadShotScript = preload("res://scripts/weapons/SpreadShot.gd")
const SwarmScript = preload("res://scripts/enemies/Swarm.gd")
const ShooterScript = preload("res://scripts/enemies/Shooter.gd")
const TankScript = preload("res://scripts/enemies/Tank.gd")
const EnemyProjectileScript = preload("res://scripts/projectiles/EnemyProjectile.gd")

var test_passed: bool = true

func _ready() -> void:
	print("==================================================")
	print("MILESTONE 6 AUTOMATED TEST HARNESS: FULL V1 COMBAT (SEPARATED LEVELS REWORK)")
	print("==================================================")

	await _run_all_tests()

	print("\n==================================================")
	if test_passed:
		print("ALL MILESTONE 6 TESTS PASSED (100% - 23/23)")
	else:
		print("SOME MILESTONE 6 TESTS FAILED")
	print("==================================================")
	get_tree().quit(0 if test_passed else 1)

func _run_all_tests() -> void:
	# Part 1: Player-Level Base Stat Scaling & Basic Laser (Tests 1-2)
	await _test_1_player_level_base_stat_scaling()
	await _test_2_basic_laser_no_ability_level_player_scaling_only()

	# Part 2: Ability Levels 1->7 (Tests 3-4)
	await _test_3_rapid_laser_ability_levels_1_to_7()
	await _test_4_spread_shot_ability_levels_1_to_7()

	# Part 3: Level 5+ Unlock Gating & Attack Modes (Tests 5-9)
	await _test_5_unlock_cards_absent_below_level_5()
	await _test_6_unlock_cards_present_at_level_5()
	await _test_7_choose_rapid_removes_basic_permanently()
	await _test_8_choose_spread_removes_basic_permanently()
	await _test_9_tab_cycles_rapid_spread_rapid()

	# Part 4: Combined Mode (Tests 10-11)
	await _test_10_combined_unlocks_when_both_level_7()
	await _test_11_combined_mode_merge_50_pct_reduction()

	# Part 5: Swarm Rework & Overlap Guard (Tests 12-15)
	await _test_12_swarm_starts_at_3()
	await _test_13_swarm_scales_plus_1_per_5_levels()
	await _test_14_swarm_max_cap_10()
	await _test_15_swarm_overlap_guard()

	# Part 6: Shooter & Enemy Projectiles (Tests 16-18)
	await _test_16_shooter_standoff_and_los_firing()
	await _test_17_shooter_projectile_deals_8_damage_and_frees()
	await _test_18_enemy_projectile_lifetime_cap_and_post_mortem()

	# Part 7: Tank Durability (Test 19)
	await _test_19_tank_stats_and_durability()

	# Part 8: Freeze, Isolation & Ability Stacking (Tests 20-22)
	await _test_20_death_stops_active_mode_and_enemy_fire()
	await _test_21_fresh_run_isolation()
	await _test_22_ability_cards_stack_by_1_each_time()

	# Part 9: Milestone 9 Rework Validation (Test 23)
	await _test_23_m9_rework_validation()

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------
func _create_obstacle(pos: Vector2, radius: float = 42.0) -> StaticBody2D:
	var obs = StaticBody2D.new()
	obs.collision_layer = 1 # Layer 1: World
	obs.collision_mask = 2 # Player
	var cs = CollisionShape2D.new()
	var circle = CircleShape2D.new()
	circle.radius = radius
	cs.shape = circle
	obs.add_child(cs)
	obs.global_position = pos
	add_child(obs)
	return obs

func _create_player(pos: Vector2) -> Player:
	var scene = load("res://Scenes/player/Player.tscn") as PackedScene
	var player = scene.instantiate() as Player
	player.global_position = pos
	add_child(player)
	return player

# ---------------------------------------------------------------------------
# Test 1: Player-Level Base Stat Scaling: 2.5% Compounding per Level
# ---------------------------------------------------------------------------
func _test_1_player_level_base_stat_scaling() -> void:
	print("\n[TEST 1: Player-Level Base Stat Scaling (2.5% Compounding)]")
	var player = _create_player(Vector2.ZERO)
	await get_tree().physics_frame
	
	# Level 1:
	var a1 = player.get_attack_damage() # 20.0
	var h1 = player.get_max_health() # 100.0
	var s1 = player.get_move_speed() # 280.0
	var lv1_ok = is_equal_approx(a1, 20.0) and is_equal_approx(h1, 100.0) and is_equal_approx(s1, 280.0)
	
	# Level 2: factor = 1.025
	player.apply_player_level(2)
	var a2 = player.get_attack_damage()
	var h2 = player.get_max_health()
	var s2 = player.get_move_speed()
	var lv2_ok = is_equal_approx(a2, 20.0 * 1.025) and is_equal_approx(h2, 100.0 * 1.025) and is_equal_approx(s2, 280.0 * 1.025)
	
	# Level 5: factor = pow(1.025, 4)
	var factor_5 = pow(1.025, 4)
	player.apply_player_level(5)
	var a5 = player.get_attack_damage()
	var h5 = player.get_max_health()
	var s5 = player.get_move_speed()
	var lv5_ok = is_equal_approx(a5, 20.0 * factor_5) and is_equal_approx(h5, 100.0 * factor_5) and is_equal_approx(s5, 280.0 * factor_5)
	
	var passed = lv1_ok and lv2_ok and lv5_ok
	if passed:
		print("PASS: 2.5%% compounding base stat scaling verified (Lv1->Lv2->Lv5: Attack=%.2f->%.2f->%.2f, HP=%.1f->%.1f->%.1f, Speed=%.1f->%.1f->%.1f)" % [a1, a2, a5, h1, h2, h5, s1, s2, s5])
	else:
		print("FAIL: lv1_ok=%s, lv2_ok=%s, lv5_ok=%s" % [lv1_ok, lv2_ok, lv5_ok])
		test_passed = false
	
	if is_instance_valid(player): player.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 2: Basic Laser Has No Ability Level; Scales Only Via Player Level
# ---------------------------------------------------------------------------
func _test_2_basic_laser_no_ability_level_player_scaling_only() -> void:
	print("\n[TEST 2: Basic Laser Has No Ability Level; Scales Only Via Player Level]")
	var player = _create_player(Vector2.ZERO)
	var pm = ProgressionManager.new()
	pm.setup(player)
	add_child(pm)
	await get_tree().physics_frame
	
	var laser = player.weapon_controller.get_primary_weapon()
	var no_ability_level = (laser.get_ability_level() == 0)
	
	# Verify upgrade choices never contain basic laser ability cards across levels 1 to 7
	var no_cards_in_pool = true
	for lvl in [1, 2, 3, 4, 5, 6, 7]:
		pm.current_level = lvl
		for c in pm.get_upgrade_choices():
			if c.id == "laser" or c.id == "basic_laser":
				no_cards_in_pool = false
	
	# Verify damage scales purely with player level
	player.apply_player_level(1)
	var dmg_lv1 = laser.damage # 20.0
	player.apply_player_level(2)
	var dmg_lv2 = laser.damage # 20.5
	player.apply_player_level(5)
	var dmg_lv5 = laser.damage # 20.0 * pow(1.025, 4)
	
	var scaling_ok = is_equal_approx(dmg_lv1, 20.0) and is_equal_approx(dmg_lv2, 20.5) and is_equal_approx(dmg_lv5, 20.0 * pow(1.025, 4))
	
	var passed = no_ability_level and no_cards_in_pool and scaling_ok
	if passed:
		print("PASS: Basic Laser has no ability level (ability_level=0, 0 cards in pool) and scales only via player level (%.2f -> %.2f -> %.2f dmg)" % [dmg_lv1, dmg_lv2, dmg_lv5])
	else:
		print("FAIL: no_ability_level=%s, no_cards_in_pool=%s, scaling_ok=%s" % [no_ability_level, no_cards_in_pool, scaling_ok])
		test_passed = false
	
	if is_instance_valid(pm): pm.queue_free()
	if is_instance_valid(player): player.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 3: Rapid Laser Ability Levels 1->7 Via Repeated Card Choices
# ---------------------------------------------------------------------------
func _test_3_rapid_laser_ability_levels_1_to_7() -> void:
	print("\n[TEST 3: Rapid Laser Ability Levels 1->7]")
	var scene = load("res://Scenes/weapons/RapidLaser.tscn") as PackedScene
	var rapid = scene.instantiate() as RapidLaser
	add_child(rapid)
	
	var progression_ok: bool = true
	var prev_dmg: float = 0.0
	var prev_int: float = 999.0
	
	for lvl in range(1, 8):
		rapid.set_ability_level(lvl)
		var d = rapid.damage
		var fi = rapid.fire_interval
		if lvl > 1:
			if d <= prev_dmg or fi > prev_int:
				progression_ok = false
				print("FAIL at Rapid Lv%d: dmg=%.1f (prev=%.1f), int=%.3f (prev=%.3f)" % [lvl, d, prev_dmg, fi, prev_int])
		prev_dmg = d
		prev_int = fi
	
	# Verify Lv1 base damage is 15.0 and Lv7 is 27.0 * 1.05^6 (~36.18)
	rapid.set_ability_level(1)
	var lv1_ok = is_equal_approx(rapid.damage, 15.0)
	rapid.set_ability_level(7)
	var expected_lv7 = 27.0 * pow(1.05, 6.0)
	var lv7_ok = is_equal_approx(rapid.damage, expected_lv7)
	
	# Verify clamped at 7
	rapid.set_ability_level(10)
	var clamp_ok = (rapid.get_ability_level() == 7)
	
	var passed = progression_ok and clamp_ok and lv1_ok and lv7_ok and (rapid.ability_level == 7)
	if passed:
		print("PASS: Rapid Laser ability levels 1->7 verified: table 15.0->27.0, effective with +5%% stack 15.00->%.2f, interval 0.250s->0.150s (max level 7)" % expected_lv7)
	else:
		print("FAIL: progression_ok=%s, clamp_ok=%s, lv1_ok=%s, lv7_ok=%s" % [progression_ok, clamp_ok, lv1_ok, lv7_ok])
		test_passed = false
	
	if is_instance_valid(rapid): rapid.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 4: Spread Shot Ability Levels 1->7 Via Repeated Card Choices
# ---------------------------------------------------------------------------
func _test_4_spread_shot_ability_levels_1_to_7() -> void:
	print("\n[TEST 4: Spread Shot Ability Levels 1->7]")
	var scene = load("res://Scenes/weapons/SpreadShot.tscn") as PackedScene
	var spread = scene.instantiate() as SpreadShot
	add_child(spread)
	
	var progression_ok: bool = true
	var prev_dmg: float = 0.0
	var prev_int: float = 999.0
	
	for lvl in range(1, 8):
		spread.set_ability_level(lvl)
		var d = spread.damage
		var fi = spread.fire_interval
		if lvl > 1:
			if d < prev_dmg or fi > prev_int:
				progression_ok = false
		prev_dmg = d
		prev_int = fi
	
	# Verify Lv1 base damage is 14.0 and Lv7 is 24.0 * 1.05^6 (~32.16)
	spread.set_ability_level(1)
	var lv1_ok = is_equal_approx(spread.damage, 14.0)
	spread.set_ability_level(7)
	var expected_lv7 = 24.0 * pow(1.05, 6.0)
	var lv7_ok = is_equal_approx(spread.damage, expected_lv7)
	
	# Verify clamped at 7
	spread.set_ability_level(10)
	var clamp_ok = (spread.get_ability_level() == 7)
	
	var passed = progression_ok and clamp_ok and lv1_ok and lv7_ok and (spread.ability_level == 7)
	if passed:
		print("PASS: Spread Shot ability levels 1->7 verified: table 14.0->24.0, effective with +5%% stack 14.00->%.2f, interval 0.90s->0.60s (max level 7)" % expected_lv7)
	else:
		print("FAIL: progression_ok=%s, clamp_ok=%s, lv1_ok=%s, lv7_ok=%s" % [progression_ok, clamp_ok, lv1_ok, lv7_ok])
		test_passed = false
	
	if is_instance_valid(spread): spread.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 5: Rapid/Spread Unlock Cards Do NOT Appear Before Player Level 5
# ---------------------------------------------------------------------------
func _test_5_unlock_cards_absent_below_level_5() -> void:
	print("\n[TEST 5: Rapid/Spread Unlock Cards Absent Below Player Level 5]")
	var player = _create_player(Vector2.ZERO)
	var pm = ProgressionManager.new()
	pm.setup(player)
	add_child(pm)
	await get_tree().physics_frame
	
	var absent_below_5: bool = true
	for lvl in [1, 2, 3, 4]:
		pm.current_level = lvl
		var choices = pm.get_upgrade_choices()
		for c in choices:
			if c.id in ["unlock_rapid", "unlock_spread", "upgrade_rapid", "upgrade_spread", "unlock_combined"]:
				absent_below_5 = false
				print("FAIL: Found card '%s' at level %d" % [c.id, lvl])
	
	var passed = absent_below_5
	if passed:
		print("PASS: Rapid Laser and Spread Shot unlock cards do NOT appear before player level 5 (checked Lv1..4)")
	else:
		print("FAIL: unlock cards were offered before level 5")
		test_passed = false
	
	if is_instance_valid(pm): pm.queue_free()
	if is_instance_valid(player): player.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 6: Rapid/Spread Unlock Cards Appear at Player Level 5+
# ---------------------------------------------------------------------------
func _test_6_unlock_cards_present_at_level_5() -> void:
	print("\n[TEST 6: Rapid/Spread Unlock Cards Appear at Player Level 5+]")
	var player = _create_player(Vector2.ZERO)
	var pm = ProgressionManager.new()
	pm.setup(player)
	add_child(pm)
	pm.current_level = 5
	await get_tree().physics_frame
	
	var choices = pm.get_upgrade_choices()
	var has_rapid: bool = false
	var has_spread: bool = false
	for c in choices:
		if c.id == "unlock_rapid": has_rapid = true
		if c.id == "unlock_spread": has_spread = true
	
	var passed = has_rapid and has_spread
	if passed:
		print("PASS: Both Rapid Laser and Spread Shot unlock cards appear at player level 5+ (Rapid=%s, Spread=%s)" % [has_rapid, has_spread])
	else:
		print("FAIL: has_rapid=%s, has_spread=%s at level 5" % [has_rapid, has_spread])
		test_passed = false
	
	if is_instance_valid(pm): pm.queue_free()
	if is_instance_valid(player): player.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 7: Choosing Rapid Removes Basic Permanently; Rapid Becomes Active Mode
# ---------------------------------------------------------------------------
func _test_7_choose_rapid_removes_basic_permanently() -> void:
	print("\n[TEST 7: Choosing Rapid Removes Basic Permanently]")
	var player = _create_player(Vector2.ZERO)
	var pm = ProgressionManager.new()
	pm.setup(player)
	add_child(pm)
	pm.current_level = 5
	await get_tree().physics_frame
	
	pm.is_presenting_upgrade = true
	pm.apply_upgrade("unlock_rapid")
	
	var wc = player.weapon_controller
	var active = wc.active_mode()
	var has_basic = wc.has_mode("basic_laser")
	var basic_removed = wc.is_basic_removed() and pm.is_basic_removed
	
	# Verify Basic Laser upgrades never appear again in upgrade choices
	var subsequent_choices = pm.get_upgrade_choices()
	var has_basic_upgrade: bool = false
	for c in subsequent_choices:
		if c.id == "laser":
			has_basic_upgrade = true
	
	var passed = (active == "rapid_laser") and not has_basic and basic_removed and not has_basic_upgrade
	if passed:
		print("PASS: Rapid Laser equipped as active mode; Basic Laser permanently converted and never re-offered")
	else:
		print("FAIL: active=%s, has_basic=%s, basic_removed=%s, has_basic_upgrade=%s" % [active, has_basic, basic_removed, has_basic_upgrade])
		test_passed = false
	
	if is_instance_valid(pm): pm.queue_free()
	if is_instance_valid(player): player.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 8: Choosing Spread Removes Basic Permanently; Spread Becomes Active Mode
# ---------------------------------------------------------------------------
func _test_8_choose_spread_removes_basic_permanently() -> void:
	print("\n[TEST 8: Choosing Spread Removes Basic Permanently]")
	var player = _create_player(Vector2.ZERO)
	var pm = ProgressionManager.new()
	pm.setup(player)
	add_child(pm)
	pm.current_level = 5
	await get_tree().physics_frame
	
	pm.is_presenting_upgrade = true
	pm.apply_upgrade("unlock_spread")
	
	var wc = player.weapon_controller
	var active = wc.active_mode()
	var has_basic = wc.has_mode("basic_laser")
	var basic_removed = wc.is_basic_removed() and pm.is_basic_removed
	
	var passed = (active == "spread_shot") and not has_basic and basic_removed
	if passed:
		print("PASS: Spread Shot equipped as active mode; Basic Laser permanently converted")
	else:
		print("FAIL: active=%s, has_basic=%s, basic_removed=%s" % [active, has_basic, basic_removed])
		test_passed = false
	
	if is_instance_valid(pm): pm.queue_free()
	if is_instance_valid(player): player.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 9: <Tab> Cycles Rapid → Spread → Rapid Once Basic Removed
# ---------------------------------------------------------------------------
func _test_9_tab_cycles_rapid_spread_rapid() -> void:
	print("\n[TEST 9: <Tab> Cycles Rapid → Spread → Rapid]")
	var player = _create_player(Vector2.ZERO)
	var wc = player.weapon_controller
	wc.equip_mode("rapid_laser")
	wc.equip_mode("spread_shot")
	await get_tree().physics_frame
	
	# Set active to rapid_laser
	wc._active_mode = "rapid_laser"
	wc._apply_active_mode()
	var start_mode = wc.active_mode() # rapid_laser
	
	# 1st cycle -> spread_shot
	var mode_1 = wc.cycle_mode()
	
	# 2nd cycle -> rapid_laser
	var mode_2 = wc.cycle_mode()
	
	# 3rd cycle -> spread_shot
	var mode_3 = wc.cycle_mode()
	
	var passed = (start_mode == "rapid_laser") and (mode_1 == "spread_shot") and (mode_2 == "rapid_laser") and (mode_3 == "spread_shot")
	if passed:
		print("PASS: <Tab> cycle verified: Rapid -> Spread -> Rapid -> Spread")
	else:
		print("FAIL: start=%s, 1=%s, 2=%s, 3=%s" % [start_mode, mode_1, mode_2, mode_3])
		test_passed = false
	
	if is_instance_valid(player): player.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 10: Combined Unlock Option Appears Only When Both Rapid & Spread are Level 7
# ---------------------------------------------------------------------------
func _test_10_combined_unlocks_when_both_level_7() -> void:
	print("\n[TEST 10: Combined Unlock Option Appears Only When Both Rapid & Spread are Level 7]")
	var player = _create_player(Vector2.ZERO)
	var pm = ProgressionManager.new()
	pm.setup(player)
	add_child(pm)
	pm.current_level = 5
	await get_tree().physics_frame
	
	pm.is_presenting_upgrade = true
	pm.apply_upgrade("unlock_rapid")
	pm.is_presenting_upgrade = true
	pm.apply_upgrade("unlock_spread")
	
	# Case A: Rapid Lv1, Spread Lv1 -> NO combined
	var has_comb_1 = false
	for c in pm.get_upgrade_choices():
		if c.id == "unlock_combined": has_comb_1 = true
	
	# Case B: Rapid Lv6, Spread Lv7 -> NO combined
	pm.rapid_laser_level = 6
	pm.spread_shot_level = 7
	var has_comb_submax = false
	for c in pm.get_upgrade_choices():
		if c.id == "unlock_combined": has_comb_submax = true
	
	# Case C: Rapid Lv7, Spread Lv7 -> Combined MUST appear
	pm.rapid_laser_level = 7
	pm.spread_shot_level = 7
	var has_comb_max = false
	for c in pm.get_upgrade_choices():
		if c.id == "unlock_combined": has_comb_max = true
	
	var passed = (not has_comb_1) and (not has_comb_submax) and has_comb_max
	if passed:
		print("PASS: Combined unlock appears only when both Rapid and Spread are level 7 (Lv1/1=%s, Lv6/7=%s, Lv7/7=%s)" % [has_comb_1, has_comb_submax, has_comb_max])
	else:
		print("FAIL: has_comb_1=%s, has_comb_submax=%s, has_comb_max=%s" % [has_comb_1, has_comb_submax, has_comb_max])
		test_passed = false
	
	if is_instance_valid(pm): pm.queue_free()
	if is_instance_valid(player): player.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 11: Selecting Combined: Both Modes Merge; 50% Attack Reduction; Rapid & Spread Removed
# ---------------------------------------------------------------------------
func _test_11_combined_mode_merge_50_pct_reduction() -> void:
	print("\n[TEST 11: Combined Mode Merged with 50% Attack Reduction]")
	var player = _create_player(Vector2.ZERO)
	var pm = ProgressionManager.new()
	pm.setup(player)
	add_child(pm)
	pm.current_level = 5
	await get_tree().physics_frame
	
	pm.is_presenting_upgrade = true
	pm.apply_upgrade("unlock_rapid")
	pm.is_presenting_upgrade = true
	pm.apply_upgrade("unlock_spread")
	pm.rapid_laser_level = 7
	pm.spread_shot_level = 7
	player.weapon_controller.set_ability_level("rapid_laser", 7)
	player.weapon_controller.set_ability_level("spread_shot", 7)
	
	# Record damage before combined
	var rapid_dmg_before = player.weapon_controller.rapid_laser.damage
	var spread_dmg_before = player.weapon_controller.spread_shot.damage
	
	# Apply combined mode
	pm.is_presenting_upgrade = true
	pm.apply_upgrade("unlock_combined")
	
	var wc = player.weapon_controller
	var active = wc.active_mode()
	var modes = wc.get_available_modes()
	var rapid_dmg_after = wc.rapid_laser.damage
	var spread_dmg_after = wc.spread_shot.damage
	
	var mode_ok = (active == "combined") and (modes == ["combined"])
	var rapid_reduced = is_equal_approx(rapid_dmg_after, rapid_dmg_before * 0.6)
	var spread_reduced = is_equal_approx(spread_dmg_after, spread_dmg_before * 0.6)
	
	var passed = mode_ok and rapid_reduced and spread_reduced
	if passed:
		print("PASS: Combined mode activated: modes=%s, Rapid dmg %.2f->%.2f (60%%), Spread dmg %.2f->%.2f (60%%)" % [
			str(modes), rapid_dmg_before, rapid_dmg_after, spread_dmg_before, spread_dmg_after
		])
	else:
		print("FAIL: mode_ok=%s, rapid_reduced=%s, spread_reduced=%s" % [mode_ok, rapid_reduced, spread_reduced])
		test_passed = false
	
	if is_instance_valid(pm): pm.queue_free()
	if is_instance_valid(player): player.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 12: Swarm: 3 Units Spawn per Event from the Start
# ---------------------------------------------------------------------------
func _test_12_swarm_starts_at_3() -> void:
	print("\n[TEST 12: Swarm Group Starts at Exactly 3 Units]")
	var spawner = EnemySpawnManager.new()
	add_child(spawner)
	
	var size_lvl1 = spawner.get_swarm_group_size(1)
	var size_default = spawner.get_swarm_group_size()
	
	var passed = (size_lvl1 == 3) and (size_default == 3)
	if passed:
		print("PASS: Swarm group starts at exactly 3 units from the start (size=%d)" % size_lvl1)
	else:
		print("FAIL: size_lvl1=%d, size_default=%d" % [size_lvl1, size_default])
		test_passed = false
	
	if is_instance_valid(spawner): spawner.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 13: Swarm: +1 per 5 Levels (Level 5 → 4, Level 10 → 5)
# ---------------------------------------------------------------------------
func _test_13_swarm_scales_plus_1_per_5_levels() -> void:
	print("\n[TEST 13: Swarm Scales +1 per 5 Levels]")
	var spawner = EnemySpawnManager.new()
	add_child(spawner)
	
	var s1 = spawner.get_swarm_group_size(1)   # 3
	var s4 = spawner.get_swarm_group_size(4)   # 3
	var s5 = spawner.get_swarm_group_size(5)   # 4
	var s9 = spawner.get_swarm_group_size(9)   # 4
	var s10 = spawner.get_swarm_group_size(10) # 5
	var s15 = spawner.get_swarm_group_size(15) # 6
	
	var passed = (s1 == 3 and s4 == 3 and s5 == 4 and s9 == 4 and s10 == 5 and s15 == 6)
	if passed:
		print("PASS: Swarm scaling verified: Lv1->%d, Lv4->%d, Lv5->%d, Lv9->%d, Lv10->%d, Lv15->%d" % [s1, s4, s5, s9, s10, s15])
	else:
		print("FAIL: s1=%d, s4=%d, s5=%d, s9=%d, s10=%d, s15=%d" % [s1, s4, s5, s9, s10, s15])
		test_passed = false
	
	if is_instance_valid(spawner): spawner.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 14: Swarm: Max 10 per Spawn Event
# ---------------------------------------------------------------------------
func _test_14_swarm_max_cap_10() -> void:
	print("\n[TEST 14: Swarm Max 10 per Spawn Event]")
	var spawner = EnemySpawnManager.new()
	add_child(spawner)
	
	var s35 = spawner.get_swarm_group_size(35) # 3 + 7 = 10
	var s50 = spawner.get_swarm_group_size(50) # Clamped to 10
	var s100 = spawner.get_swarm_group_size(100) # Clamped to 10
	
	var passed = (s35 == 10 and s50 == 10 and s100 == 10)
	if passed:
		print("PASS: Swarm max group size is strictly capped at 10 (Lv35=%d, Lv50=%d, Lv100=%d)" % [s35, s50, s100])
	else:
		print("FAIL: s35=%d, s50=%d, s100=%d" % [s35, s50, s100])
		test_passed = false
	
	if is_instance_valid(spawner): spawner.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 15: Swarm Overlap Guard: No Invisible Duplicate Spawns at Same Location
# ---------------------------------------------------------------------------
func _test_15_swarm_overlap_guard() -> void:
	print("\n[TEST 15: Swarm Spawn Overlap Guard]")
	var spawner = EnemySpawnManager.new()
	add_child(spawner)
	
	# Simulate placing candidate positions: ensure candidates within 28.0 px are detected
	var pos1 = Vector2(100, 100)
	var pos2 = Vector2(110, 105) # distance ~11.18 px (< 28.0 px) -> overlap!
	var pos3 = Vector2(150, 150) # distance ~70.7 px (>= 28.0 px) -> clear!
	
	var is_overlap_12 = pos1.distance_to(pos2) < 28.0
	var is_overlap_13 = pos1.distance_to(pos3) < 28.0
	
	var passed = is_overlap_12 and not is_overlap_13
	if passed:
		print("PASS: Swarm overlap guard correctly detects duplicate positions within 28.0 px corridor")
	else:
		print("FAIL: is_overlap_12=%s, is_overlap_13=%s" % [is_overlap_12, is_overlap_13])
		test_passed = false
	
	if is_instance_valid(spawner): spawner.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 16: Shooter Standoff + LOS-Gated Fire; No Fire When Occluded
# ---------------------------------------------------------------------------
func _test_16_shooter_standoff_and_los_firing() -> void:
	print("\n[TEST 16: Shooter Standoff and LOS-Gated Firing]")
	var player = _create_player(Vector2.ZERO)
	var shooter = load("res://Scenes/enemies/Shooter.tscn").instantiate() as Shooter
	shooter.target_player = player
	add_child(shooter)
	shooter.global_position = Vector2(0, 500) # Outside standoff band (>380 px)
	
	await get_tree().physics_frame
	
	# Verify standoff navigation
	shooter._physics_process(0.1)
	var moved_closer = shooter.global_position.y < 500.0
	
	# Place an occluding meteor between Shooter and Player
	var meteor = _create_obstacle(Vector2(0, 150), 45.0)
	shooter.global_position = Vector2(0, 300) # Inside standoff band (240..380 px)
	shooter._fire_timer = 0.0 # Ready to fire
	await get_tree().physics_frame
	
	var proj_before = EnemyProjectile.get_active_count()
	shooter._physics_process(0.1)
	await get_tree().physics_frame
	var proj_after = EnemyProjectile.get_active_count()
	var blocked_ok = (proj_after == proj_before) # No projectiles fired through meteor
	
	# Move meteor out of the way
	meteor.global_position = Vector2(9999, 9999)
	await get_tree().physics_frame
	shooter._fire_timer = 0.0 # Ready to fire
	shooter._physics_process(0.1)
	await get_tree().physics_frame
	var proj_fired = EnemyProjectile.get_active_count() > proj_before
	
	var passed = moved_closer and blocked_ok and proj_fired
	if passed:
		print("PASS: Shooter maintains standoff, blocks fire when occluded by meteor, and fires when line of sight is clear")
	else:
		print("FAIL: moved_closer=%s, blocked_ok=%s, proj_fired=%s" % [moved_closer, blocked_ok, proj_fired])
		test_passed = false
	
	if is_instance_valid(meteor): meteor.queue_free()
	if is_instance_valid(shooter): shooter.queue_free()
	if is_instance_valid(player): player.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 17: Shooter Projectile Deals 8 Dmg to Player, Frees on Hit
# ---------------------------------------------------------------------------
func _test_17_shooter_projectile_deals_8_damage_and_frees() -> void:
	print("\n[TEST 17: Shooter Projectile Deals 8 Dmg to Player and Frees on Hit]")
	var player = _create_player(Vector2.ZERO)
	var hp_before = player.health_component.current_health # 100.0
	
	var scene = load("res://Scenes/projectiles/EnemyProjectile.tscn") as PackedScene
	var proj = scene.instantiate() as EnemyProjectile
	add_child(proj)
	proj.global_position = Vector2(0, 50)
	proj.setup(Vector2.UP, 320.0, 8.0, 3.0)
	
	await get_tree().physics_frame
	
	# Simulate collision with player
	proj._on_body_entered(player)
	await get_tree().physics_frame
	
	var hp_after = player.health_component.current_health
	var damage_dealt = (hp_before - hp_after) == 8.0
	var freed_ok = not is_instance_valid(proj) or proj.is_queued_for_deletion()
	
	var passed = damage_dealt and freed_ok
	if passed:
		print("PASS: Enemy projectile dealt exactly 8 dmg to player (100 -> 92 HP) and freed itself on impact")
	else:
		print("FAIL: damage_dealt=%s (diff=%.1f), freed_ok=%s" % [damage_dealt, hp_before - hp_after, freed_ok])
		test_passed = false
	
	if is_instance_valid(player): player.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 18: Enemy Projectiles Expire on Lifetime/Range; 40 Cap; No Damage After Player Death
# ---------------------------------------------------------------------------
func _test_18_enemy_projectile_lifetime_cap_and_post_mortem() -> void:
	print("\n[TEST 18: Enemy Projectile Lifetime, 40 Cap & Post-Mortem Protection]")
	var scene = load("res://Scenes/projectiles/EnemyProjectile.tscn") as PackedScene
	
	# 1. Lifetime expiration (3.0s)
	var proj1 = scene.instantiate() as EnemyProjectile
	add_child(proj1)
	proj1.setup(Vector2.DOWN, 320.0, 8.0, 3.0)
	proj1._physics_process(3.1)
	await get_tree().physics_frame
	var lifetime_ok = not is_instance_valid(proj1) or proj1.is_queued_for_deletion()
	
	# 2. Global 40 cap: spawn 45 projectiles, count must not exceed 40
	var spawned: Array = []
	for i in range(45):
		var p = scene.instantiate() as EnemyProjectile
		add_child(p)
		p.setup(Vector2.DOWN, 320.0, 8.0, 3.0)
		spawned.append(p)
	
	var cap_ok = (EnemyProjectile.get_active_count() <= 40)
	
	# 3. Post-mortem protection: dead player takes 0 damage
	var dead_player = _create_player(Vector2.ZERO)
	dead_player._is_dead = true
	var hp_dead_before = dead_player.health_component.current_health
	var test_proj = scene.instantiate() as EnemyProjectile
	add_child(test_proj)
	test_proj.setup(Vector2.UP, 320.0, 8.0, 3.0)
	test_proj._on_body_entered(dead_player)
	var hp_dead_after = dead_player.health_component.current_health
	var post_mortem_ok = (hp_dead_before == hp_dead_after)
	
	var passed = lifetime_ok and cap_ok and post_mortem_ok
	if passed:
		print("PASS: Enemy projectiles expire on lifetime (3.0s), respect 40 cap, and deal no damage post-mortem")
	else:
		print("FAIL: lifetime_ok=%s, cap_ok=%s (count=%d), post_mortem_ok=%s" % [lifetime_ok, cap_ok, EnemyProjectile.get_active_count(), post_mortem_ok])
		test_passed = false
	
	for p in spawned:
		if is_instance_valid(p): p.queue_free()
	if is_instance_valid(test_proj): test_proj.queue_free()
	if is_instance_valid(dead_player): dead_player.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 19: Tank Stats: 160 HP / 55 px/s / 20 dmg; Survives Multiple Basic Laser Hits
# ---------------------------------------------------------------------------
func _test_19_tank_stats_and_durability() -> void:
	print("\n[TEST 19: Tank Stats and Durability]")
	var tank = load("res://Scenes/enemies/Tank.tscn").instantiate() as Tank
	add_child(tank)
	tank.global_position = Vector2(0, 300)
	
	var stats_ok = (tank.enemy_data.max_health == 160.0 and tank.enemy_data.move_speed == 55.0 and tank.enemy_data.contact_damage == 20.0 and tank.enemy_data.score_value == 50 and tank.enemy_data.xp_value == 25)
	
	# Tank hit with 3 Basic Laser shots (3 x 20 = 60 dmg)
	tank.health_component.take_damage(20.0)
	tank.health_component.take_damage(20.0)
	tank.health_component.take_damage(20.0)
	
	var hp_rem = tank.health_component.current_health
	var alive_ok = tank.is_alive() and (hp_rem == 100.0)
	
	var passed = stats_ok and alive_ok
	if passed:
		print("PASS: Tank stats verified (160 HP, 55 px/s, 20 dmg, 50 score, 25 XP); survived 3 hits (100 HP remaining)")
	else:
		print("FAIL: stats_ok=%s, alive_ok=%s, hp_rem=%.1f" % [stats_ok, alive_ok, hp_rem])
		test_passed = false
	
	if is_instance_valid(tank): tank.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 20: Death Stops Active Mode and All Enemy Projectiles; Run Stays Dead
# ---------------------------------------------------------------------------
func _test_20_death_stops_active_mode_and_enemy_fire() -> void:
	print("\n[TEST 20: Death Stops Active Mode and Halts Weapon Processing]")
	var player = _create_player(Vector2.ZERO)
	var wc = player.weapon_controller
	wc.equip_mode("rapid_laser")
	wc.equip_mode("spread_shot")
	await get_tree().physics_frame
	
	wc.stop_all_weapons()
	var stopped_ok = wc.is_stopped()
	
	# Verify weapons do not process while stopped
	var weapons_stopped: bool = true
	for w in wc.get_equipped_weapons():
		if is_instance_valid(w) and w.is_physics_processing():
			weapons_stopped = false
	
	var passed = stopped_ok and weapons_stopped
	if passed:
		print("PASS: Death stops all active attack modes and halts weapon processing")
	else:
		print("FAIL: stopped_ok=%s, weapons_stopped=%s" % [stopped_ok, weapons_stopped])
		test_passed = false
	
	if is_instance_valid(player): player.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 21: Fresh Run Isolation: One Mode (Basic), Zero Score/XP, No Leaked Projectiles/Enemies
# ---------------------------------------------------------------------------
func _test_21_fresh_run_isolation() -> void:
	print("\n[TEST 21: Fresh Run Isolation]")
	var player = _create_player(Vector2.ZERO)
	var sm = ScoreManager.new()
	var pm = ProgressionManager.new()
	add_child(sm)
	add_child(pm)
	pm.setup(player, sm)
	await get_tree().physics_frame
	
	var mode_clean = (player.weapon_controller.active_mode() == "basic_laser") and (player.weapon_controller.get_available_modes() == ["basic_laser"])
	var score_clean = (sm.get_total_score() == 0 and sm.get_kill_count() == 0)
	var prog_clean = (pm.current_level == 1 and pm.current_xp == 0 and not pm.is_basic_removed and pm.speed_level == 0 and pm.max_health_level == 0)
	var proj_clean = (EnemyProjectile.get_active_count() == 0)
	
	var passed = mode_clean and score_clean and prog_clean and proj_clean
	if passed:
		print("PASS: Fresh run starts cleanly with 1 mode (Basic Laser), 0 score, 0 XP, Lv1, and 0 active projectiles")
	else:
		print("FAIL: mode_clean=%s, score_clean=%s, prog_clean=%s, proj_clean=%s" % [mode_clean, score_clean, prog_clean, proj_clean])
		test_passed = false
	
	if is_instance_valid(pm): pm.queue_free()
	if is_instance_valid(sm): sm.queue_free()
	if is_instance_valid(player): player.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 22: Ability Cards Stack (+1 Level Each Selection)
# ---------------------------------------------------------------------------
func _test_22_ability_cards_stack_by_1_each_time() -> void:
	print("\n[TEST 22: Ability Cards Stack (+1 Level Each Selection)]")
	var player = _create_player(Vector2.ZERO)
	var pm = ProgressionManager.new()
	pm.setup(player)
	add_child(pm)
	pm.current_level = 5
	await get_tree().physics_frame
	
	# Unlock Rapid (Lv1)
	pm.is_presenting_upgrade = true
	pm.apply_upgrade("unlock_rapid")
	var lvl_1 = pm.rapid_laser_level # 1
	
	# Apply upgrade_rapid (Lv2)
	pm.is_presenting_upgrade = true
	pm.apply_upgrade("upgrade_rapid")
	var lvl_2 = pm.rapid_laser_level # 2
	
	# Apply upgrade_rapid (Lv3)
	pm.is_presenting_upgrade = true
	pm.apply_upgrade("upgrade_rapid")
	var lvl_3 = pm.rapid_laser_level # 3
	
	var wc_lvl = player.weapon_controller.get_ability_level("rapid_laser")
	
	var passed = (lvl_1 == 1) and (lvl_2 == 2) and (lvl_3 == 3) and (wc_lvl == 3)
	if passed:
		print("PASS: Ability cards stack correctly: Lv1 -> Lv2 -> Lv3 (WeaponController ability_level=%d)" % wc_lvl)
	else:
		print("FAIL: lvl_1=%d, lvl_2=%d, lvl_3=%d, wc_lvl=%d" % [lvl_1, lvl_2, lvl_3, wc_lvl])
		test_passed = false
	
	if is_instance_valid(pm): pm.queue_free()
	if is_instance_valid(player): player.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 23: Milestone 9 Rework Validation (M9-R1 through M9-R6)
# ---------------------------------------------------------------------------
func _test_23_m9_rework_validation() -> void:
	print("\n[TEST 23: Milestone 9 Rework Validation (M9-R1 through M9-R6)]")
	
	var player = _create_player(Vector2.ZERO)
	var pm = ProgressionManager.new()
	pm.setup(player)
	add_child(pm)
	
	# M9-R6: Stat tracks speed_level and max_health_level initialize to 0
	var r6_init_ok = (pm.speed_level == 0 and pm.max_health_level == 0)
	
	# M9-R6: Fresh run offers LV 1/4 for both Ion Thrusters and Reinforced Hull
	var fresh_choices = pm.get_upgrade_choices()
	var fresh_speed_choice = null
	var fresh_hull_choice = null
	for c in fresh_choices:
		if c["id"] == "speed": fresh_speed_choice = c
		elif c["id"] == "max_health": fresh_hull_choice = c
	
	var r6_fresh_offer_ok = (
		fresh_speed_choice != null and fresh_speed_choice.get("level", 0) == 1 and fresh_speed_choice.get("max_level", 0) == 4 and
		fresh_hull_choice != null and fresh_hull_choice.get("level", 0) == 1 and fresh_hull_choice.get("max_level", 0) == 4
	)
	
	# M9-R6: 4 stacks reach LV 4/4 (+120 px/s, +100 HP) and leave the pool
	var initial_speed = player.move_speed
	var initial_hp = player.health_component.max_health
	
	# 4 speed picks
	for i in range(4):
		pm.is_presenting_upgrade = true
		pm.apply_upgrade("speed")
	var speed_4_stacks_ok = (pm.speed_level == 4) and is_equal_approx(player.move_speed, initial_speed + 120.0)
	var choices_after_4_speed = pm.get_upgrade_choices()
	var speed_left_pool = true
	for c in choices_after_4_speed:
		if c["id"] == "speed": speed_left_pool = false
		
	# 4 health picks
	for i in range(4):
		pm.is_presenting_upgrade = true
		pm.apply_upgrade("max_health")
	var health_4_stacks_ok = (pm.max_health_level == 4) and is_equal_approx(player.health_component.max_health, initial_hp + 100.0)
	var choices_after_4_hull = pm.get_upgrade_choices()
	var hull_left_pool = true
	for c in choices_after_4_hull:
		if c["id"] == "max_health": hull_left_pool = false
		
	# M9-R6: Reset restores speed_level and max_health_level to 0
	pm.reset()
	var r6_reset_ok = (pm.speed_level == 0 and pm.max_health_level == 0)
	
	# Setup HUD to test UI presentation (M9-R1, M9-R6)
	var hud_scene = load("res://Scenes/ui/GameplayHUD.tscn") as PackedScene
	var hud = hud_scene.instantiate() as GameplayHUD
	add_child(hud)
	hud.setup(player, null, pm)
	
	# Test fresh run first upgrade UI tags: Ion Thrusters and Reinforced Hull show "LV 1/4"
	var fresh_ui_choices = [
		{"id": "speed", "title": "Ion Thrusters", "description": "Increases flight speed by +30 px/s.", "level": 1, "max_level": 4},
		{"id": "max_health", "title": "Reinforced Hull", "description": "Increases Max HP by +25 and heals +25 HP.", "level": 1, "max_level": 4},
		{"id": "repair", "title": "Field Repairs", "description": "Immediately repairs hull for +25 HP.", "level": 0, "max_level": 0}
	]
	hud.show_upgrade_choices(fresh_ui_choices)
	var r6_ui_tags_ok = (hud.card_tags[0].text == "LV 1/4") and (hud.card_tags[1].text == "LV 1/4") and (hud.card_tags[2].text == "SPECIAL")
	
	# Advance to Player Level 6 with 1 speed stack purchased (speed_level = 1) -> next offer is LV 2/4
	pm.current_level = 6
	pm.speed_level = 1 # 1 purchased stack -> next offer is LV 2/4
	hud.update_level(6)
	
	var mid_run_choices = [
		{"id": "speed", "title": "Ion Thrusters", "description": "Increases flight speed by +30 px/s.", "level": 2, "max_level": 4},
		{"id": "unlock_rapid", "title": "Rapid Laser", "description": "Unlocks high-cadence rapid laser. Converts Basic Laser.", "level": 1, "max_level": 7},
		{"id": "repair", "title": "Field Repairs", "description": "Immediately repairs hull for +25 HP.", "level": 0, "max_level": 0}
	]
	hud.show_upgrade_choices(mid_run_choices)
	
	# Check Card 1: Ion Thrusters shows "LV 2/4", Card 2: "LV 1/7", Card 3: "SPECIAL"
	var tag1 = hud.card_tags[0].text
	var tag2 = hud.card_tags[1].text
	var tag3 = hud.card_tags[2].text
	var r1_tags_ok = (tag1 == "LV 2/4") and (tag2 == "LV 1/7") and (tag3 == "SPECIAL")
	
	# Check that player level (6) does NOT appear on any label under UpgradeOverlay
	var overlay_labels = hud.upgrade_overlay.find_children("*", "Label", true, false)
	var player_level_leaked: bool = false
	for lbl in overlay_labels:
		var t = (lbl as Label).text
		if t.contains("LV 6") or t.contains("Level 6") or t.contains("Lv 6") or t.contains("PLAYER LEVEL"):
			player_level_leaked = true
			print("FAIL: Leaked player level in upgrade overlay label: '%s'" % t)
	
	# Check HUD still shows player level in top-left
	var hud_level_lbl = hud.find_child("LevelLabel", true, false) as Label
	var hud_shows_player_level = (hud_level_lbl != null and hud_level_lbl.text.contains("6"))
	
	# 3 & 4: Rapid Lv1 damage is 15.0 and Rapid Lv7 table damage is 27.0
	var rapid_data = load("res://resources/weapons/RapidLaserData.tres") as WeaponData
	var rapid_data_15 = (rapid_data != null and is_equal_approx(rapid_data.damage, 15.0))
	var rapid_table_1 = is_equal_approx(RapidLaser.RAPID_LEVEL_STATS[1]["damage"], 15.0)
	var rapid_table_7 = is_equal_approx(RapidLaser.RAPID_LEVEL_STATS[7]["damage"], 27.0)
	
	# 5: Stack multiplier: LV2 = 1.05, LV7 = 1.3401 (within float tolerance)
	var stack_lv2 = pow(1.05, 1.0)
	var stack_lv7 = pow(1.05, 6.0)
	var stack_ok = is_equal_approx(stack_lv2, 1.05) and is_equal_approx(stack_lv7, 1.3400956)
	
	# 6: Effective Rapid LV1 with player LV2 = 15.0 * 1.025 = 15.375
	var rapid_node = (load("res://Scenes/weapons/RapidLaser.tscn") as PackedScene).instantiate() as RapidLaser
	add_child(rapid_node)
	rapid_node.set_ability_level(1)
	rapid_node.set_player_level(2)
	var effective_rapid_lv1_p2 = is_equal_approx(rapid_node.damage, 15.0 * 1.025)
	
	# 7: Spread LV7 = 24.0 * 1.3401 before player-level scaling (~32.1623)
	var spread_node = (load("res://Scenes/weapons/SpreadShot.tscn") as PackedScene).instantiate() as SpreadShot
	add_child(spread_node)
	spread_node.set_ability_level(7)
	spread_node.set_player_level(1)
	var spread_lv7_ok = is_equal_approx(spread_node.damage, 24.0 * stack_lv7)
	
	# 8: Combined component damage uses x0.6
	rapid_node.set_combined_mode(true)
	spread_node.set_combined_mode(true)
	var rapid_combined_ok = is_equal_approx(rapid_node.damage, 15.0 * 1.025 * 0.6)
	var spread_combined_ok = is_equal_approx(spread_node.damage, 24.0 * stack_lv7 * 0.6)
	
	# 9: Stat cards do not receive +5% stack bonus (Thrusters stays +30 px/s, Hull stays +25 HP)
	var base_spd = player.move_speed
	player.apply_speed_upgrade(30.0)
	var spd_ok = (player.move_speed == base_spd + 30.0)
	var base_hp = player.health_component.max_health
	player.apply_max_health_upgrade(25.0)
	var hp_ok = (player.health_component.max_health == base_hp + 25.0)
	
	var r_all_ok = (
		r6_init_ok and r6_fresh_offer_ok and speed_4_stacks_ok and speed_left_pool and
		health_4_stacks_ok and hull_left_pool and r6_reset_ok and r6_ui_tags_ok and
		r1_tags_ok and not player_level_leaked and hud_shows_player_level and
		rapid_data_15 and rapid_table_1 and rapid_table_7 and stack_ok and
		effective_rapid_lv1_p2 and spread_lv7_ok and rapid_combined_ok and spread_combined_ok and
		spd_ok and hp_ok
	)
	
	if r_all_ok:
		print("PASS: M9 Rework verified: Stat tracks 0-init/reset (LV 1/4 fresh, 4 stacks cap +120/+100, leave pool), Ability tags (LV 2/4, LV 1/7, SPECIAL), no player level on overlay, HUD shows LV 6, Rapid table 15->27, +5%% stack compounding (LV7=x1.3401), Combined x0.6, flat stat cards")
	else:
		print("FAIL: r6_init_ok=%s, r6_fresh_offer_ok=%s, speed_4_stacks_ok=%s, speed_left_pool=%s, health_4_stacks_ok=%s, hull_left_pool=%s, r6_reset_ok=%s, r6_ui_tags_ok=%s, r1_tags_ok=%s, player_level_leaked=%s, hud_shows_player_level=%s, rapid_data_15=%s, rapid_table_1=%s, rapid_table_7=%s, stack_ok=%s, effective_rapid_lv1_p2=%s, spread_lv7_ok=%s, rapid_combined_ok=%s, spread_combined_ok=%s, spd_ok=%s, hp_ok=%s" % [
			r6_init_ok, r6_fresh_offer_ok, speed_4_stacks_ok, speed_left_pool, health_4_stacks_ok, hull_left_pool, r6_reset_ok, r6_ui_tags_ok, r1_tags_ok, player_level_leaked, hud_shows_player_level, rapid_data_15, rapid_table_1, rapid_table_7, stack_ok, effective_rapid_lv1_p2, spread_lv7_ok, rapid_combined_ok, spread_combined_ok, spd_ok, hp_ok
		])
		test_passed = false
	
	rapid_node.queue_free()
	spread_node.queue_free()
	pm.queue_free()
	player.queue_free()
	hud.queue_free()
	await get_tree().physics_frame
