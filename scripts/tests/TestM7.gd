## TestM7.gd
## Comprehensive automated test suite for Milestone 7: Difficulty & Power-Ups
## Covers all 20 tests specified in prompt.md Section 11:
## 1. DifficultyManager increments every 45 s survival time
## 2. Difficulty hidden from HUD (no UI element)
## 3. Chaser HP scales x1.10 at Diff 2 vs Diff 1
## 4. Enemy speed scales x1.05 per difficulty step
## 5. Contact damage scales x1.05 per difficulty step
## 6. Spawn cadence decreases with difficulty, floored at 0.60 s
## 7. Active cap increases +5 per difficulty (max 45)
## 8. Swarm group size +1 per 2 difficulty levels
## 9. Enemy weights follow table (Chaser 30 / Swarm 45 / Shooter 20 / Tank 5 at Diff 1)
## 10. Shield pickup absorbs one contact hit, then breaks
## 11. Shield absorbs one projectile hit, then breaks
## 12. Shield does not stack (refresh timer only)
## 13. Health pickup heals 25 HP clamped to max
## 14. Double Score doubles kill + survival score for 15 s
## 15. Speed Boost +30% move speed for 10 s
## 16. Power-up despawns after 12 s if uncollected
## 17. Power-up despawns when player >2400 px away
## 18. Single-collection guard per power-up
## 19. Difficulty resets on new run
## 20. Death stops power-up timers and removes shield
extends Node

const DifficultyManagerScript = preload("res://scripts/managers/DifficultyManager.gd")
const PowerUpScript = preload("res://scripts/powerups/PowerUp.gd")
const EnemyProjectileScript = preload("res://scripts/projectiles/EnemyProjectile.gd")
const ChaserScript = preload("res://scripts/enemies/Chaser.gd")
const SwarmScript = preload("res://scripts/enemies/Swarm.gd")
const ShooterScript = preload("res://scripts/enemies/Shooter.gd")
const TankScript = preload("res://scripts/enemies/Tank.gd")

var test_passed: bool = true

func _ready() -> void:
	print("==================================================")
	print("MILESTONE 7 AUTOMATED TEST HARNESS: DIFFICULTY & POWER-UPS")
	print("==================================================")

	await _run_all_tests()

	print("\n==================================================")
	if test_passed:
		print("ALL MILESTONE 7 TESTS PASSED (100% - 20/20)")
	else:
		print("SOME MILESTONE 7 TESTS FAILED")
	print("==================================================")
	get_tree().quit(0 if test_passed else 1)

func _run_all_tests() -> void:
	# Part 1: Difficulty Progression & Visibility (Tests 1-2)
	await _test_1_difficulty_increments_every_45s()
	await _test_2_difficulty_hidden_from_hud()

	# Part 2: Enemy Stat Scaling (Tests 3-5)
	await _test_3_chaser_hp_scales_at_diff_2()
	await _test_4_enemy_speed_scales_per_diff_step()
	await _test_5_contact_damage_scales_per_diff_step()

	# Part 3: Spawner & Weight Scaling (Tests 6-9)
	await _test_6_spawn_cadence_decreases_floored_at_0_60s()
	await _test_7_active_cap_increases_plus_5_max_45()
	await _test_8_swarm_group_size_plus_1_per_2_diff_levels()
	await _test_9_enemy_weights_follow_table()

	# Part 4: Power-Up Mechanics & Shield (Tests 10-15)
	await _test_10_shield_absorbs_one_contact_hit_then_breaks()
	await _test_11_shield_absorbs_one_projectile_hit_then_breaks()
	await _test_12_shield_does_not_stack_refreshes_timer_only()
	await _test_13_health_pickup_heals_25_clamped_to_max()
	await _test_14_double_score_doubles_kill_and_survival_score()
	await _test_15_speed_boost_plus_30_percent_move_speed_for_10s()

	# Part 5: Lifecycle, Guards & Death (Tests 16-20)
	await _test_16_power_up_despawns_after_12s_if_uncollected()
	await _test_17_power_up_despawns_when_player_over_2400px_away()
	await _test_18_single_collection_guard_per_power_up()
	await _test_19_difficulty_resets_on_new_run()
	await _test_20_death_stops_power_up_timers_and_removes_shield()

# ---------------------------------------------------------------------------
# Test 1: DifficultyManager increments every 45 s survival time
# ---------------------------------------------------------------------------
func _test_1_difficulty_increments_every_45s() -> void:
	print("\n[TEST 1: DifficultyManager increments every 45s survival time]")
	var dm = DifficultyManagerScript.new()
	add_child(dm)
	
	var d0 = dm.current_difficulty
	dm._physics_process(44.9)
	var d44 = dm.current_difficulty
	dm._physics_process(0.2) # 45.1s
	var d45 = dm.current_difficulty
	dm._physics_process(45.0) # 90.1s
	var d90 = dm.current_difficulty
	dm._physics_process(45.0) # 135.1s
	var d135 = dm.current_difficulty
	
	var ok = (d0 == 1) and (d44 == 1) and (d45 == 2) and (d90 == 3) and (d135 == 4)
	if ok:
		print("PASS: DifficultyManager stepped cleanly: 0s->Diff 1, 44.9s->Diff 1, 45.1s->Diff 2, 90.1s->Diff 3, 135.1s->Diff 4")
	else:
		print("FAIL: d0=%d, d44=%d, d45=%d, d90=%d, d135=%d" % [d0, d44, d45, d90, d135])
		test_passed = false
	
	dm.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 2: Difficulty hidden from HUD (no UI element)
# ---------------------------------------------------------------------------
func _test_2_difficulty_hidden_from_hud() -> void:
	print("\n[TEST 2: Difficulty hidden from HUD (no UI element)]")
	var hud_scene = preload("res://Scenes/ui/GameplayHUD.tscn")
	var hud = hud_scene.instantiate() as GameplayHUD
	add_child(hud)
	
	var has_diff_element = false
	var stack = [hud]
	while stack.size() > 0:
		var node = stack.pop_back()
		var n_name = node.name.to_lower()
		if "diff" in n_name:
			has_diff_element = true
			break
		if node is Label:
			if "diff" in node.text.to_lower():
				has_diff_element = true
				break
		for child in node.get_children():
			stack.append(child)
	
	var ok = not has_diff_element
	if ok:
		print("PASS: Difficulty is strictly hidden from HUD; no difficulty label or UI element exists")
	else:
		print("FAIL: Found difficulty UI element in GameplayHUD!")
		test_passed = false
	
	hud.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 3: Chaser HP scales x1.10 at Diff 2 vs Diff 1
# ---------------------------------------------------------------------------
func _test_3_chaser_hp_scales_at_diff_2() -> void:
	print("\n[TEST 3: Chaser HP scales x1.10 at Diff 2 vs Diff 1]")
	var chaser_scene = preload("res://Scenes/enemies/Chaser.tscn")
	
	var c1 = chaser_scene.instantiate() as Chaser
	add_child(c1)
	var hp1 = c1.health_component.max_health
	
	var c2 = chaser_scene.instantiate() as Chaser
	c2.apply_difficulty_scaling(1.10, 1.05, 1.05)
	add_child(c2)
	var hp2 = c2.health_component.max_health
	
	var ok = is_equal_approx(hp1, 40.0) and is_equal_approx(hp2, 44.0)
	if ok:
		print("PASS: Chaser HP scaled accurately: Diff 1 = 40.0 HP, Diff 2 = 44.0 HP (x1.10)")
	else:
		print("FAIL: hp1=%.1f, hp2=%.1f" % [hp1, hp2])
		test_passed = false
	
	c1.queue_free()
	c2.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 4: Enemy speed scales x1.05 per difficulty step
# ---------------------------------------------------------------------------
func _test_4_enemy_speed_scales_per_diff_step() -> void:
	print("\n[TEST 4: Enemy speed scales x1.05 per difficulty step]")
	var tank_scene = preload("res://Scenes/enemies/Tank.tscn")
	var dm = DifficultyManagerScript.new()
	add_child(dm)
	
	# Tank base move speed = 55.0
	var t1 = tank_scene.instantiate() as Tank
	add_child(t1)
	var spd1 = t1.move_speed
	
	# Diff 3: speed_mult = 1.0 + 0.05 * (3 - 1) = 1.10 -> 55.0 * 1.10 = 60.5
	var mult_diff3 = dm.get_speed_multiplier(3)
	var t3 = tank_scene.instantiate() as Tank
	t3.apply_difficulty_scaling(dm.get_hp_multiplier(3), mult_diff3, dm.get_damage_multiplier(3))
	add_child(t3)
	var spd3 = t3.move_speed
	
	var ok = is_equal_approx(spd1, 55.0) and is_equal_approx(spd3, 60.5)
	if ok:
		print("PASS: Enemy speed scaled x1.05 per step: Tank Diff 1 = 55.0 px/s, Diff 3 = 60.5 px/s (x1.10)")
	else:
		print("FAIL: spd1=%.1f, spd3=%.1f" % [spd1, spd3])
		test_passed = false
	
	t1.queue_free()
	t3.queue_free()
	dm.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 5: Contact damage scales x1.05 per difficulty step
# ---------------------------------------------------------------------------
func _test_5_contact_damage_scales_per_diff_step() -> void:
	print("\n[TEST 5: Contact damage scales x1.05 per difficulty step]")
	var chaser_scene = preload("res://Scenes/enemies/Chaser.tscn")
	var dm = DifficultyManagerScript.new()
	add_child(dm)
	
	var c1 = chaser_scene.instantiate() as Chaser
	add_child(c1)
	var dmg1 = c1.contact_damage
	
	# Diff 3: damage_mult = 1.0 + 0.05 * 2 = 1.10 -> 10.0 * 1.10 = 11.0
	var c3 = chaser_scene.instantiate() as Chaser
	c3.apply_difficulty_scaling(dm.get_hp_multiplier(3), dm.get_speed_multiplier(3), dm.get_damage_multiplier(3))
	add_child(c3)
	var dmg3 = c3.contact_damage
	
	var ok = is_equal_approx(dmg1, 10.0) and is_equal_approx(dmg3, 11.0)
	if ok:
		print("PASS: Contact damage scaled x1.05 per step: Chaser Diff 1 = 10.0, Diff 3 = 11.0 (x1.10)")
	else:
		print("FAIL: dmg1=%.1f, dmg3=%.1f" % [dmg1, dmg3])
		test_passed = false
	
	c1.queue_free()
	c3.queue_free()
	dm.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 6: Spawn cadence decreases with difficulty, floored at 0.60 s
# ---------------------------------------------------------------------------
func _test_6_spawn_cadence_decreases_floored_at_0_60s() -> void:
	print("\n[TEST 6: Spawn cadence decreases with difficulty, floored at 0.60s]")
	var dm = DifficultyManagerScript.new()
	add_child(dm)
	
	var cad1 = dm.get_spawn_cadence(1)
	var cad2 = dm.get_spawn_cadence(2)
	var cad3 = dm.get_spawn_cadence(3)
	var cad10 = dm.get_spawn_cadence(10)
	
	var ok1 = is_equal_approx(cad1, 1.20)
	var ok2 = is_equal_approx(cad2, 1.2 * 0.92) # 1.104
	var ok3 = is_equal_approx(cad3, 1.2 * 0.84) # 1.008
	var ok10 = is_equal_approx(cad10, 0.60)     # Floored at 0.60s!
	
	var ok = ok1 and ok2 and ok3 and ok10
	if ok:
		print("PASS: Spawn cadence scaled: Diff 1=1.20s, Diff 2=1.104s, Diff 3=1.008s, Diff 10=0.60s (floored)")
	else:
		print("FAIL: cad1=%.3f, cad2=%.3f, cad3=%.3f, cad10=%.3f" % [cad1, cad2, cad3, cad10])
		test_passed = false
	
	dm.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 7: Active cap increases +5 per difficulty (max 45)
# ---------------------------------------------------------------------------
func _test_7_active_cap_increases_plus_5_max_45() -> void:
	print("\n[TEST 7: Active cap increases +5 per difficulty (max 45)]")
	var dm = DifficultyManagerScript.new()
	add_child(dm)
	
	var cap1 = dm.get_active_cap(1)
	var cap2 = dm.get_active_cap(2)
	var cap3 = dm.get_active_cap(3)
	var cap5 = dm.get_active_cap(5)
	var cap10 = dm.get_active_cap(10)
	
	var ok = (cap1 == 25) and (cap2 == 30) and (cap3 == 35) and (cap5 == 45) and (cap10 == 45)
	if ok:
		print("PASS: Active cap scaled +5 per difficulty: Diff 1=25, Diff 2=30, Diff 3=35, Diff 5=45, Diff 10=45 (max 45)")
	else:
		print("FAIL: cap1=%d, cap2=%d, cap3=%d, cap5=%d, cap10=%d" % [cap1, cap2, cap3, cap5, cap10])
		test_passed = false
	
	dm.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 8: Swarm group size +1 per 2 difficulty levels
# ---------------------------------------------------------------------------
func _test_8_swarm_group_size_plus_1_per_2_diff_levels() -> void:
	print("\n[TEST 8: Swarm group size +1 per 2 difficulty levels]")
	var spawner_scene = preload("res://Scenes/managers/EnemySpawnManager.tscn")
	var spawner = spawner_scene.instantiate() as EnemySpawnManager
	var dm = DifficultyManagerScript.new()
	add_child(dm)
	spawner.difficulty_manager = dm
	add_child(spawner)
	
	dm.current_difficulty = 1
	var s1 = spawner.get_swarm_group_size(1)
	dm.current_difficulty = 2
	var s2 = spawner.get_swarm_group_size(1)
	dm.current_difficulty = 3
	var s3 = spawner.get_swarm_group_size(1)
	dm.current_difficulty = 4
	var s4 = spawner.get_swarm_group_size(1)
	dm.current_difficulty = 5
	var s5 = spawner.get_swarm_group_size(1)
	
	var ok = (s1 == 3) and (s2 == 3) and (s3 == 4) and (s4 == 4) and (s5 == 5)
	if ok:
		print("PASS: Swarm group size scaled +1 per 2 difficulty levels: Diff 1=3, Diff 2=3, Diff 3=4, Diff 4=4, Diff 5=5")
	else:
		print("FAIL: s1=%d, s2=%d, s3=%d, s4=%d, s5=%d" % [s1, s2, s3, s4, s5])
		test_passed = false
	
	spawner.queue_free()
	dm.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 9: Enemy weights follow table (Chaser 30 / Swarm 45 / Shooter 20 / Tank 5 at Diff 1)
# ---------------------------------------------------------------------------
func _test_9_enemy_weights_follow_table() -> void:
	print("\n[TEST 9: Enemy weights follow table]")
	var dm = DifficultyManagerScript.new()
	add_child(dm)
	
	var w1 = dm.get_enemy_weights(1)
	var w2 = dm.get_enemy_weights(2)
	var w3 = dm.get_enemy_weights(3)
	var w4 = dm.get_enemy_weights(4)
	var w5 = dm.get_enemy_weights(5)
	
	var ok1 = (w1["Chaser"] == 30) and (w1["Swarm"] == 45) and (w1["Shooter"] == 20) and (w1["Tank"] == 5)
	var ok2 = (w2["Chaser"] == 25) and (w2["Swarm"] == 45) and (w2["Shooter"] == 22) and (w2["Tank"] == 8)
	var ok3 = (w3["Chaser"] == 20) and (w3["Swarm"] == 45) and (w3["Shooter"] == 25) and (w3["Tank"] == 10)
	var ok4 = (w4["Chaser"] == 15) and (w4["Swarm"] == 45) and (w4["Shooter"] == 30) and (w4["Tank"] == 10)
	var ok5 = (w5["Chaser"] == 10) and (w5["Swarm"] == 45) and (w5["Shooter"] == 35) and (w5["Tank"] == 10)
	
	var ok = ok1 and ok2 and ok3 and ok4 and ok5
	if ok:
		print("PASS: Enemy weights table verified: Diff 1 (30/45/20/5), Diff 2 (25/45/22/8), Diff 3 (20/45/25/10), Diff 4 (15/45/30/10), Diff 5+ (10/45/35/10)")
	else:
		print("FAIL: w1=%s, w2=%s, w3=%s, w4=%s, w5=%s" % [str(w1), str(w2), str(w3), str(w4), str(w5)])
		test_passed = false
	
	dm.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 10: Shield pickup absorbs one contact hit, then breaks
# ---------------------------------------------------------------------------
func _test_10_shield_absorbs_one_contact_hit_then_breaks() -> void:
	print("\n[TEST 10: Shield pickup absorbs one contact hit, then breaks]")
	var player_scene = preload("res://Scenes/player/Player.tscn")
	var player = player_scene.instantiate() as Player
	add_child(player)
	
	player.activate_shield(10.0)
	var had_shield = player.has_shield()
	
	# Hit 1: 20 contact damage
	player.receive_damage(20.0, Vector2(100, 0))
	var hp_after_hit1 = player.health_component.current_health
	var shield_after_hit1 = player.has_shield()
	
	# Hit 2: 20 contact damage (no shield)
	player._is_invulnerable = false # Clear invulnerability to test hit 2
	player.receive_damage(20.0, Vector2(100, 0))
	var hp_after_hit2 = player.health_component.current_health
	
	var ok = had_shield and (hp_after_hit1 == 100.0) and (not shield_after_hit1) and (hp_after_hit2 == 80.0)
	if ok:
		print("PASS: Shield absorbed contact hit (HP 100->100), broke, and subsequent hit damaged player (HP 100->80)")
	else:
		print("FAIL: had_shield=%s, hp1=%.1f, shield1=%s, hp2=%.1f" % [had_shield, hp_after_hit1, shield_after_hit1, hp_after_hit2])
		test_passed = false
	
	player.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 11: Shield absorbs one projectile hit, then breaks
# ---------------------------------------------------------------------------
func _test_11_shield_absorbs_one_projectile_hit_then_breaks() -> void:
	print("\n[TEST 11: Shield absorbs one projectile hit, then breaks]")
	var player_scene = preload("res://Scenes/player/Player.tscn")
	var player = player_scene.instantiate() as Player
	add_child(player)
	
	var proj_scene = preload("res://Scenes/projectiles/EnemyProjectile.tscn")
	var proj1 = proj_scene.instantiate() as EnemyProjectile
	add_child(proj1)
	proj1.setup(Vector2.RIGHT, 320.0, 8.0, 3.0)
	
	player.activate_shield(10.0)
	proj1._on_body_entered(player)
	
	var hp1 = player.health_component.current_health
	var shield1 = player.has_shield()
	
	# Hit 2 with second projectile
	var proj2 = proj_scene.instantiate() as EnemyProjectile
	add_child(proj2)
	proj2.setup(Vector2.RIGHT, 320.0, 8.0, 3.0)
	player._is_invulnerable = false
	proj2._on_body_entered(player)
	var hp2 = player.health_component.current_health
	
	var ok = (hp1 == 100.0) and (not shield1) and (hp2 == 92.0)
	if ok:
		print("PASS: Shield absorbed enemy projectile hit (HP 100->100), broke, and second projectile dealt 8 dmg (HP 100->92)")
	else:
		print("FAIL: hp1=%.1f, shield1=%s, hp2=%.1f" % [hp1, shield1, hp2])
		test_passed = false
	
	player.queue_free()
	if is_instance_valid(proj1): proj1.queue_free()
	if is_instance_valid(proj2): proj2.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 12: Shield does not stack (refresh timer only)
# ---------------------------------------------------------------------------
func _test_12_shield_does_not_stack_refreshes_timer_only() -> void:
	print("\n[TEST 12: Shield does not stack (refresh timer only)]")
	var player_scene = preload("res://Scenes/player/Player.tscn")
	var player = player_scene.instantiate() as Player
	add_child(player)
	
	player.activate_shield(10.0)
	player._shield_timer = 4.0 # Partially consumed time
	
	# Re-collect shield
	player.collect_power_up("shield")
	var timer_refreshed = is_equal_approx(player._shield_timer, 10.0)
	
	# Should still break on a single hit
	player.receive_damage(15.0, Vector2.ZERO)
	var hp = player.health_component.current_health
	var shield_broken = not player.has_shield()
	
	var ok = timer_refreshed and (hp == 100.0) and shield_broken
	if ok:
		print("PASS: Shield pickup refreshed timer to 10.0s without stacking hits (broke on single hit)")
	else:
		print("FAIL: timer_refreshed=%s, hp=%.1f, shield_broken=%s" % [timer_refreshed, hp, shield_broken])
		test_passed = false
	
	player.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 13: Health pickup heals 25 HP clamped to max
# ---------------------------------------------------------------------------
func _test_13_health_pickup_heals_25_clamped_to_max() -> void:
	print("\n[TEST 13: Health pickup heals 25 HP clamped to max]")
	var player_scene = preload("res://Scenes/player/Player.tscn")
	var player = player_scene.instantiate() as Player
	add_child(player)
	
	# Damaged to 60 HP
	player.health_component.take_damage(40.0)
	player.collect_power_up("health")
	var hp1 = player.health_component.current_health # 60 + 25 = 85
	
	# Damaged to 90 HP
	player.health_component.take_damage(10.0)
	player.collect_power_up("health")
	var hp2 = player.health_component.current_health # Clamped to 100
	
	var ok = (hp1 == 85.0) and (hp2 == 100.0)
	if ok:
		print("PASS: Health pickup healed +25 HP (60->85 HP) and clamped cleanly at max (90->100 HP)")
	else:
		print("FAIL: hp1=%.1f, hp2=%.1f" % [hp1, hp2])
		test_passed = false
	
	player.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 14: Double Score doubles kill + survival score for 15 s
# ---------------------------------------------------------------------------
func _test_14_double_score_doubles_kill_and_survival_score() -> void:
	print("\n[TEST 14: Double Score doubles kill + survival score for 15s]")
	var score_scene = preload("res://Scenes/managers/ScoreManager.tscn")
	var sm = score_scene.instantiate() as ScoreManager
	add_child(sm)
	
	sm.activate_double_score(15.0)
	var active_init = sm.is_double_score_active()
	
	# Survival score: 2 seconds at double rate (10 pts/s instead of 5)
	sm._physics_process(2.0)
	var surv_score = sm.get_survival_score() # 2.0 * 10 = 20
	
	# Kill score: Chaser normally 20 pts -> 40 pts
	var chaser_scene = preload("res://Scenes/enemies/Chaser.tscn")
	var chaser = chaser_scene.instantiate() as Chaser
	add_child(chaser)
	sm.register_kill(chaser)
	var kill_score = sm.get_kill_score()
	
	# Step past 15s expiration
	sm._physics_process(14.0)
	var expired = not sm.is_double_score_active()
	
	var ok = active_init and (surv_score == 20) and (kill_score == 40) and expired
	if ok:
		print("PASS: Double Score doubled survival rate (20 pts in 2s) and kill score (20->40 pts), expired at 15s")
	else:
		print("FAIL: active=%s, surv=%d, kill=%d, expired=%s" % [active_init, surv_score, kill_score, expired])
		test_passed = false
	
	chaser.queue_free()
	sm.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 15: Speed Boost +30% move speed for 10 s
# ---------------------------------------------------------------------------
func _test_15_speed_boost_plus_30_percent_move_speed_for_10s() -> void:
	print("\n[TEST 15: Speed Boost +30% move speed for 10s]")
	var player_scene = preload("res://Scenes/player/Player.tscn")
	var player = player_scene.instantiate() as Player
	add_child(player)
	
	var base_spd = player.get_move_speed() # 280.0
	player.collect_power_up("speed")
	var boosted_spd = player.get_move_speed() # 280 * 1.30 = 364.0
	
	player._physics_process(10.5)
	var expired_spd = player.get_move_speed()
	
	var ok = is_equal_approx(base_spd, 280.0) and is_equal_approx(boosted_spd, 364.0) and is_equal_approx(expired_spd, 280.0)
	if ok:
		print("PASS: Speed Boost increased move speed +30% (280.0->364.0 px/s) and expired cleanly at 10s")
	else:
		print("FAIL: base=%.1f, boosted=%.1f, expired=%.1f" % [base_spd, boosted_spd, expired_spd])
		test_passed = false
	
	player.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 16: Power-up despawns after 12 s if uncollected
# ---------------------------------------------------------------------------
func _test_16_power_up_despawns_after_12s_if_uncollected() -> void:
	print("\n[TEST 16: Power-up despawns after 12s if uncollected]")
	var pup_scene = preload("res://Scenes/powerups/PowerUp.tscn")
	var pup = pup_scene.instantiate() as PowerUpScript
	add_child(pup)
	
	pup._physics_process(11.0)
	var alive_at_11 = is_instance_valid(pup) and not pup.is_queued_for_deletion()
	
	pup._physics_process(1.5)
	var freed_at_12 = pup.is_queued_for_deletion()
	
	var ok = alive_at_11 and freed_at_12
	if ok:
		print("PASS: Power-up survived at 11.0s and despawned cleanly at 12.0s uncollected lifetime bound")
	else:
		print("FAIL: alive_at_11=%s, freed_at_12=%s" % [alive_at_11, freed_at_12])
		test_passed = false
	
	if is_instance_valid(pup): pup.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 17: Power-up despawns when player >2400 px away
# ---------------------------------------------------------------------------
func _test_17_power_up_despawns_when_player_over_2400px_away() -> void:
	print("\n[TEST 17: Power-up despawns when player >2400 px away]")
	var player_scene = preload("res://Scenes/player/Player.tscn")
	var player = player_scene.instantiate() as Player
	player.global_position = Vector2(2500, 0)
	add_child(player)
	
	var pup_scene = preload("res://Scenes/powerups/PowerUp.tscn")
	var pup = pup_scene.instantiate() as PowerUpScript
	pup.global_position = Vector2.ZERO
	pup.target_player = player
	add_child(pup)
	
	pup._physics_process(0.1)
	var despawned = pup.is_queued_for_deletion()
	
	var ok = despawned
	if ok:
		print("PASS: Distant power-up (>2400px away) despawned cleanly")
	else:
		print("FAIL: Power-up failed to despawn at distance 2500px!")
		test_passed = false
	
	player.queue_free()
	if is_instance_valid(pup): pup.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 18: Single-collection guard per power-up
# ---------------------------------------------------------------------------
func _test_18_single_collection_guard_per_power_up() -> void:
	print("\n[TEST 18: Single-collection guard per power-up]")
	var player_scene = preload("res://Scenes/player/Player.tscn")
	var player = player_scene.instantiate() as Player
	add_child(player)
	player.health_component.take_damage(50.0) # Damaged to 50 HP
	
	var pup_scene = preload("res://Scenes/powerups/PowerUp.tscn")
	var pup = pup_scene.instantiate() as PowerUpScript
	pup.set_type(PowerUpScript.Type.HEALTH)
	add_child(pup)
	
	pup._try_collect(player)
	var hp1 = player.health_component.current_health # 50 + 25 = 75
	var collected_flag = pup.is_collected()
	
	# Attempt second collection
	pup._try_collect(player)
	var hp2 = player.health_component.current_health # Should still be 75
	
	var ok = (hp1 == 75.0) and (hp2 == 75.0) and collected_flag
	if ok:
		print("PASS: Single-collection guard blocked duplicate power-up award")
	else:
		print("FAIL: hp1=%.1f, hp2=%.1f, collected_flag=%s" % [hp1, hp2, collected_flag])
		test_passed = false
	
	player.queue_free()
	if is_instance_valid(pup): pup.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 19: Difficulty resets on new run
# ---------------------------------------------------------------------------
func _test_19_difficulty_resets_on_new_run() -> void:
	print("\n[TEST 19: Difficulty resets on new run]")
	var dm = DifficultyManagerScript.new()
	add_child(dm)
	
	dm._physics_process(150.0) # Stepped to Diff 4
	var diff_high = dm.current_difficulty
	
	dm.reset()
	var diff_reset = dm.current_difficulty
	var time_reset = dm.get_elapsed_survival_time()
	
	var ok = (diff_high == 4) and (diff_reset == 1) and (time_reset == 0.0)
	if ok:
		print("PASS: DifficultyManager cleanly isolated: stepped to Diff 4 and reset to Diff 1 (0.0s time)")
	else:
		print("FAIL: diff_high=%d, diff_reset=%d, time_reset=%.1f" % [diff_high, diff_reset, time_reset])
		test_passed = false
	
	dm.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 20: Death stops power-up timers and removes shield
# ---------------------------------------------------------------------------
func _test_20_death_stops_power_up_timers_and_removes_shield() -> void:
	print("\n[TEST 20: Death stops power-up timers and removes shield]")
	var player_scene = preload("res://Scenes/player/Player.tscn")
	var player = player_scene.instantiate() as Player
	add_child(player)
	
	var score_scene = preload("res://Scenes/managers/ScoreManager.tscn")
	var sm = score_scene.instantiate() as ScoreManager
	add_child(sm)
	player.score_manager = sm
	
	player.activate_shield(10.0)
	player.activate_speed_boost(10.0)
	sm.activate_double_score(15.0)
	
	var had_buffs = player.has_shield() and player.is_speed_boost_active() and sm.is_double_score_active()
	
	# Kill player
	player.health_component.take_damage(100.0)
	await get_tree().physics_frame
	
	var shield_cleared = not player.has_shield()
	var speed_cleared = not player.is_speed_boost_active()
	var score_cleared = not sm.is_double_score_active()
	
	var ok = had_buffs and shield_cleared and speed_cleared and score_cleared
	if ok:
		print("PASS: Player death immediately removed active shield and halted all power-up timers")
	else:
		print("FAIL: had_buffs=%s, shield_cleared=%s, speed_cleared=%s, score_cleared=%s" % [
			had_buffs, shield_cleared, speed_cleared, score_cleared
		])
		test_passed = false
	
	player.queue_free()
	sm.queue_free()
	await get_tree().physics_frame
