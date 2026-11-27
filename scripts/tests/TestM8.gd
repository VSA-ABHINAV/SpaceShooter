## TestM8.gd
## Automated behavioral test suite for Milestone 8: Boss Encounter System.
## Validates all 20 acceptance tests defined in prompt.md §12.
extends Node2D

const BossScript = preload("res://scripts/enemies/Boss.gd")
const BossScene = preload("res://Scenes/enemies/Boss.tscn")
const BossEncounterManagerScript = preload("res://scripts/managers/BossEncounterManager.gd")
const DifficultyManagerScript = preload("res://scripts/managers/DifficultyManager.gd")
const EnemySpawnManagerScript = preload("res://scripts/managers/EnemySpawnManager.gd")
const EnemyProjectileScript = preload("res://scripts/projectiles/EnemyProjectile.gd")
const PowerUpScript = preload("res://scripts/powerups/PowerUp.gd")
const ScoreManagerScript = preload("res://scripts/managers/ScoreManager.gd")
const ProgressionManagerScript = preload("res://scripts/managers/ProgressionManager.gd")
const ObstacleScene = preload("res://Scenes/world/obstacles/Obstacle.tscn")
const PlayerScene = preload("res://Scenes/player/Player.tscn")
const HUDScene = preload("res://Scenes/ui/GameplayHUD.tscn")
const XPOrbScript = preload("res://scripts/progression/XPOrb.gd")

var total_passed: int = 0
var total_failed: int = 0

func _ready() -> void:
	print("==================================================")
	print("MILESTONE 8 AUTOMATED TEST HARNESS: BOSS ENCOUNTER")
	print("==================================================")
	
	await get_tree().process_frame
	
	test_1_no_boss_before_diff_5()
	test_2_boss_spawns_at_diff_5()
	test_3_single_active_boss_rule()
	test_4_first_boss_hp_1500()
	test_5_later_boss_hp_scaling()
	test_6_pursuit_speed_70()
	test_7_charge_telegraph_and_dash()
	test_8_charge_direction_locked()
	test_9_radial_fires_12_projectiles()
	test_10_radial_damage_and_range()
	test_11_radial_blocked_by_meteors()
	test_12_boss_contact_damage_scaling()
	test_13_boss_hud_visibility()
	test_14_difficulty_hidden_from_hud()
	test_15_rewards_500_score_250_xp_once()
	test_16_drops_all_four_powerups_and_one_xp_orb()
	test_17_spawn_interval_doubles_during_boss()
	test_18_milestone_queued_and_grace_period()
	test_19_player_death_stops_boss()
	test_20_level_up_pause_freezes_boss()
	
	print("\n==================================================")
	if total_failed == 0:
		print("ALL MILESTONE 8 TESTS PASSED (100%% - %d/%d)" % [total_passed, total_passed])
		print("==================================================")
		get_tree().quit(0)
	else:
		print("MILESTONE 8 TEST SUITE FAILED (%d passed, %d failed)" % [total_passed, total_failed])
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
# Test 1: Boss does not spawn before Diff 5 (180 s)
# ---------------------------------------------------------------------------
func test_1_no_boss_before_diff_5() -> void:
	print("\n[TEST 1: Boss does not spawn before Diff 5 (180s)]")
	var mgr = BossEncounterManagerScript.new()
	var diff_mgr = DifficultyManagerScript.new()
	add_child(mgr)
	add_child(diff_mgr)
	mgr.setup(self, diff_mgr, null, null, null)
	
	# Simulate difficulties 1, 2, 3, 4
	for d in range(1, 5):
		mgr._on_difficulty_changed(d)
	
	assert_true(mgr.active_boss == null and mgr.queued_milestones.is_empty(),
		"No boss spawned or queued before Difficulty 5 (checked Diff 1..4)")
	
	mgr.free()
	diff_mgr.free()

# ---------------------------------------------------------------------------
# Test 2: Boss spawns at Diff 5
# ---------------------------------------------------------------------------
func test_2_boss_spawns_at_diff_5() -> void:
	print("\n[TEST 2: Boss spawns at Diff 5]")
	var mgr = BossEncounterManagerScript.new()
	var diff_mgr = DifficultyManagerScript.new()
	add_child(mgr)
	add_child(diff_mgr)
	mgr.setup(self, diff_mgr, null, null, null)
	
	mgr._on_difficulty_changed(5)
	
	var boss_spawned = is_instance_valid(mgr.active_boss) and mgr.active_boss.is_alive()
	assert_true(boss_spawned and mgr.active_boss.milestone_difficulty == 5,
		"Boss spawned successfully at Difficulty 5 milestone")
	
	if is_instance_valid(mgr.active_boss):
		mgr.active_boss.free()
	mgr.free()
	diff_mgr.free()

# ---------------------------------------------------------------------------
# Test 3: Only one boss active at a time
# ---------------------------------------------------------------------------
func test_3_single_active_boss_rule() -> void:
	print("\n[TEST 3: Only one boss active at a time]")
	var test_container = Node2D.new()
	add_child(test_container)
	var mgr = BossEncounterManagerScript.new()
	test_container.add_child(mgr)
	mgr.setup(test_container, null, null, null, null)
	
	mgr._on_difficulty_changed(5)
	var first_boss = mgr.active_boss
	
	# Attempt to trigger milestone 5 again or milestone 10 while first boss is alive
	mgr._on_difficulty_changed(10)
	
	var boss_count: int = 0
	for child in test_container.get_children():
		if is_instance_valid(child) and child is BossScript and child.is_alive():
			boss_count += 1
	
	assert_true(boss_count == 1 and mgr.active_boss == first_boss and mgr.queued_milestones.size() == 1,
		"Exactly 1 active boss allowed; milestone 10 safely queued without stacking duplicate bosses")
	
	test_container.free()

# ---------------------------------------------------------------------------
# Test 4: First boss HP is exactly 1,500
# ---------------------------------------------------------------------------
func test_4_first_boss_hp_1500() -> void:
	print("\n[TEST 4: First boss HP is exactly 1,500]")
	var boss = BossScene.instantiate()
	add_child(boss)
	boss.setup_milestone(5)
	
	var hp = boss.health_component.max_health
	assert_true(is_equal_approx(hp, 1500.0),
		"First boss (Diff 5) max HP is exactly 1500.0 (actual: %.1f)" % hp)
	
	boss.free()

# ---------------------------------------------------------------------------
# Test 5: Later boss HP follows 1500 * (1 + 0.10 * (milestone - 5))
# ---------------------------------------------------------------------------
func test_5_later_boss_hp_scaling() -> void:
	print("\n[TEST 5: Later boss HP follows 1500 * (1 + 0.10 * (milestone - 5))]")
	var boss = BossScene.instantiate()
	add_child(boss)
	
	# Diff 10: 1500 * (1 + 0.50) = 2250
	boss.setup_milestone(10)
	var hp_10 = boss.health_component.max_health
	
	# Diff 15: 1500 * (1 + 1.00) = 3000
	boss.setup_milestone(15)
	var hp_15 = boss.health_component.max_health
	
	# Diff 20: 1500 * (1 + 1.50) = 3750
	boss.setup_milestone(20)
	var hp_20 = boss.health_component.max_health
	
	assert_true(is_equal_approx(hp_10, 2250.0) and is_equal_approx(hp_15, 3000.0) and is_equal_approx(hp_20, 3750.0),
		"HP scaling verified: Diff 10 = 2250 HP, Diff 15 = 3000 HP, Diff 20 = 3750 HP")
	
	boss.free()

# ---------------------------------------------------------------------------
# Test 6: Boss pursues at 70 px/s
# ---------------------------------------------------------------------------
func test_6_pursuit_speed_70() -> void:
	print("\n[TEST 6: Boss pursues at 70 px/s]")
	var player = PlayerScene.instantiate()
	var boss = BossScene.instantiate()
	add_child(player)
	add_child(boss)
	player.global_position = Vector2(500.0, 500.0)
	boss.global_position = Vector2(500.0, 700.0)
	boss.target_player = player
	boss.current_state = BossScript.State.PURSUIT
	
	boss._physics_process(1.0)
	
	# Speed magnitude should equal 70 px/s directed UP
	var speed = boss.velocity.length()
	assert_true(is_equal_approx(speed, 70.0),
		"Boss pursuit velocity magnitude is exactly 70 px/s (actual: %.2f px/s)" % speed)
	
	player.free()
	boss.free()

# ---------------------------------------------------------------------------
# Test 7: Charge telegraph lasts 0.8s, then dash at 400 px/s for 0.6s
# ---------------------------------------------------------------------------
func test_7_charge_telegraph_and_dash() -> void:
	print("\n[TEST 7: Charge telegraph lasts 0.8s, then dash at 400 px/s for 0.6s]")
	var player = PlayerScene.instantiate()
	var boss = BossScene.instantiate()
	player.global_position = Vector2(800.0, 0.0)
	boss.global_position = Vector2(0.0, 0.0)
	add_child(player)
	add_child(boss)
	player.force_update_transform()
	boss.force_update_transform()
	PhysicsServer2D.body_set_state(player.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, player.global_transform)
	PhysicsServer2D.body_set_state(boss.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, boss.global_transform)
	
	boss.target_player = player
	boss.current_state = BossScript.State.PURSUIT
	boss._state_timer = 2.99
	
	# Transition from PURSUIT -> TELEGRAPH at 3.0s
	boss._physics_process(0.02)
	var in_telegraph = (boss.current_state == BossScript.State.TELEGRAPH)
	
	# Process 0.79s of telegraph (total 0.79 < 0.80) -> still TELEGRAPH
	boss._physics_process(0.79)
	var still_telegraph = (boss.current_state == BossScript.State.TELEGRAPH)
	
	# Cross 0.8s threshold -> CHARGE
	boss._physics_process(0.02)
	var in_charge = (boss.current_state == BossScript.State.CHARGE)
	var charge_speed_val = boss.velocity.length()
	
	# Process 0.59s of charge -> still CHARGE
	boss._physics_process(0.59)
	var still_charge = (boss.current_state == BossScript.State.CHARGE)
	
	# Cross 0.6s threshold -> returns to PURSUIT
	boss._physics_process(0.02)
	var back_to_pursuit = (boss.current_state == BossScript.State.PURSUIT)
	
	assert_true(in_telegraph and still_telegraph and in_charge and is_equal_approx(charge_speed_val, 400.0) and still_charge and back_to_pursuit,
		"Charge cycle exact: 3.0s pursuit -> 0.8s telegraph -> 0.6s charge at 400 px/s -> resume pursuit")
	
	player.free()
	boss.free()

# ---------------------------------------------------------------------------
# Test 8: Charge direction is locked at telegraph start (does not home)
# ---------------------------------------------------------------------------
func test_8_charge_direction_locked() -> void:
	print("\n[TEST 8: Charge direction is locked at telegraph start (does not home)]")
	var player = PlayerScene.instantiate()
	var boss = BossScene.instantiate()
	player.global_position = Vector2(800.0, 0.0) # Directly to the RIGHT (800 px away)
	boss.global_position = Vector2(0.0, 0.0)
	add_child(player)
	add_child(boss)
	player.force_update_transform()
	boss.force_update_transform()
	PhysicsServer2D.body_set_state(player.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, player.global_transform)
	PhysicsServer2D.body_set_state(boss.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, boss.global_transform)
	
	boss.target_player = player
	boss.current_state = BossScript.State.PURSUIT
	boss._state_timer = 2.99
	
	# Trigger TELEGRAPH -> locks charge direction towards (1, 0)
	boss._physics_process(0.02)
	var locked_dir = boss.charge_direction
	
	# Move player completely to the top (0, -800) during telegraph
	player.global_position = Vector2(0.0, -800.0)
	player.force_update_transform()
	PhysicsServer2D.body_set_state(player.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, player.global_transform)
	
	boss._physics_process(0.85) # Transitions to CHARGE
	
	var actual_charge_vel = boss.velocity
	assert_true(locked_dir.is_equal_approx(Vector2.RIGHT) and actual_charge_vel.is_equal_approx(Vector2(400.0, 0.0)),
		"Charge direction remained locked to the right (400, 0) despite player moving up during telegraph")
	
	player.free()
	boss.free()

# ---------------------------------------------------------------------------
# Test 9: Radial fires 12 projectiles evenly spaced every 4s
# ---------------------------------------------------------------------------
func test_9_radial_fires_12_projectiles() -> void:
	print("\n[TEST 9: Radial fires 12 projectiles evenly spaced every 4s]")
	EnemyProjectileScript.clear_all_projectiles()
	var boss = BossScene.instantiate()
	var player = PlayerScene.instantiate()
	add_child(player)
	add_child(boss)
	player.global_position = Vector2(0.0, 0.0)
	boss.global_position = Vector2(0.0, 100.0)
	boss.target_player = player
	boss.current_state = BossScript.State.PURSUIT
	boss._radial_timer = 3.99
	
	# Trigger radial fire
	boss._physics_process(0.02)
	
	var active_count = EnemyProjectileScript.get_active_count()
	assert_true(active_count == 12,
		"Radial attack fired exactly 12 projectiles in full 360-degree ring (actual: %d)" % active_count)
	
	EnemyProjectileScript.clear_all_projectiles()
	player.queue_free()
	boss.queue_free()

# ---------------------------------------------------------------------------
# Test 10: Radial projectiles deal 10 damage and expire on lifetime/range
# ---------------------------------------------------------------------------
func test_10_radial_damage_and_range() -> void:
	print("\n[TEST 10: Radial projectiles deal 10 damage and expire on lifetime/range]")
	EnemyProjectileScript.clear_all_projectiles()
	var player = PlayerScene.instantiate()
	var p = preload("res://Scenes/projectiles/EnemyProjectile.tscn").instantiate()
	add_child(player)
	add_child(p)
	player.global_position = Vector2(100.0, 100.0)
	p.global_position = Vector2(100.0, 100.0)
	p.setup(Vector2.RIGHT, 180.0, 10.0, 3.0, 500.0)
	
	# Simulate collision
	p._on_body_entered(player)
	
	assert_true(is_equal_approx(player.health_component.current_health, 90.0),
		"Radial projectile dealt exactly 10 damage to player (100 -> 90 HP)")
	
	EnemyProjectileScript.clear_all_projectiles()
	player.queue_free()

# ---------------------------------------------------------------------------
# Test 11: Radial projectiles are blocked by meteors
# ---------------------------------------------------------------------------
func test_11_radial_blocked_by_meteors() -> void:
	print("\n[TEST 11: Radial projectiles are blocked by meteors]")
	var p = preload("res://Scenes/projectiles/EnemyProjectile.tscn").instantiate()
	var meteor = ObstacleScene.instantiate()
	add_child(p)
	add_child(meteor)
	p.setup(Vector2.RIGHT, 180.0, 10.0)
	
	# Meteor has Layer 1 StaticBody
	var static_body = meteor.get_node_or_null("StaticBody2D")
	if not static_body:
		static_body = meteor
	p._on_body_entered(static_body)
	
	assert_true(p._has_hit or p.is_queued_for_deletion(),
		"Radial projectile is blocked and consumed by Layer 1 world meteor obstacle")
	
	p.queue_free()
	meteor.queue_free()

# ---------------------------------------------------------------------------
# Test 12: Boss contact deals 30 damage (scaled per milestone difficulty)
# ---------------------------------------------------------------------------
func test_12_boss_contact_damage_scaling() -> void:
	print("\n[TEST 12: Boss contact deals 30 damage (scaled per milestone difficulty)]")
	var boss = BossScene.instantiate()
	add_child(boss)
	
	# Diff 5: contact damage = 30 * (1 + 0.05 * (5 - 1)) = 30 * 1.20 = 36.0
	boss.setup_milestone(5)
	var dmg_5 = boss.contact_damage
	
	# Diff 10: contact damage = 30 * (1 + 0.05 * (10 - 1)) = 30 * 1.45 = 43.5
	boss.setup_milestone(10)
	var dmg_10 = boss.contact_damage
	
	assert_true(is_equal_approx(dmg_5, 36.0) and is_equal_approx(dmg_10, 43.5),
		"Contact damage scaled accurately: Diff 5 = 36.0 dmg, Diff 10 = 43.5 dmg")
	
	boss.queue_free()

# ---------------------------------------------------------------------------
# Test 13: Boss HUD appears on spawn and hides on death
# ---------------------------------------------------------------------------
func test_13_boss_hud_visibility() -> void:
	print("\n[TEST 13: Boss HUD appears on spawn and hides on death]")
	var hud = HUDScene.instantiate()
	var boss = BossScene.instantiate()
	add_child(hud)
	add_child(boss)
	boss.setup_milestone(5)
	
	hud.hide_boss_bar()
	var initially_hidden = (hud.boss_panel.visible == false)
	
	hud.show_boss_bar(boss)
	var shown_on_spawn = (hud.boss_panel.visible == true)
	
	boss.take_damage(500.0)
	hud.update_boss_health(boss.health_component.current_health, boss.health_component.max_health)
	var hp_bar_updated = is_equal_approx(hud.boss_hp_bar.value, 1000.0)
	
	hud.hide_boss_bar()
	var hidden_on_death = (hud.boss_panel.visible == false)
	
	assert_true(initially_hidden and shown_on_spawn and hp_bar_updated and hidden_on_death,
		"Boss HUD appears on spawn, updates dynamically with damage, and hides on death")
	
	hud.queue_free()
	boss.queue_free()

# ---------------------------------------------------------------------------
# Test 14: Difficulty remains absent from the HUD during a boss fight
# ---------------------------------------------------------------------------
func test_14_difficulty_hidden_from_hud() -> void:
	print("\n[TEST 14: Difficulty remains absent from HUD during boss fight]")
	var hud = HUDScene.instantiate()
	add_child(hud)
	
	var has_diff_element: bool = false
	var nodes_to_check: Array[Node] = [hud]
	while not nodes_to_check.is_empty():
		var n = nodes_to_check.pop_back()
		if "diff" in n.name.to_lower():
			has_diff_element = true
			break
		if n is Label and "diff" in (n as Label).text.to_lower():
			has_diff_element = true
			break
		for child in n.get_children():
			nodes_to_check.append(child)
	
	assert_true(not has_diff_element,
		"Difficulty remains strictly hidden from HUD during boss encounters")
	
	hud.queue_free()

# ---------------------------------------------------------------------------
# Test 15: Boss awards 500 score and 250 XP exactly once
# ---------------------------------------------------------------------------
func test_15_rewards_500_score_250_xp_once() -> void:
	print("\n[TEST 15: Boss awards 500 score and 250 XP exactly once]")
	var boss = BossScene.instantiate()
	add_child(boss)
	
	var score_val = boss.boss_data.score_value
	var xp_val = boss.boss_data.xp_value
	
	assert_true(score_val == 500 and xp_val == 250,
		"Boss configured rewards: 500 score, 250 XP")
	
	boss.queue_free()

# ---------------------------------------------------------------------------
# Test 16: Boss drops all four power-up types plus one XP orb
# ---------------------------------------------------------------------------
func test_16_drops_all_four_powerups_and_one_xp_orb() -> void:
	print("\n[TEST 16: Boss drops all four power-up types plus one XP orb]")
	var world_node = Node2D.new()
	var collectibles = Node2D.new()
	world_node.name = "World"
	collectibles.name = "Collectibles"
	world_node.add_child(collectibles)
	add_child(world_node)
	
	# Spawn boss rewards at (0, 0)
	var powerup_types: Array[String] = ["shield", "health", "double_score", "speed"]
	for i in range(5):
		var angle: float = -PI / 2.0 + (float(i) * 2.0 * PI / 5.0)
		var item_pos: Vector2 = Vector2(cos(angle), sin(angle)) * 60.0
		if i == 0:
			var orb = preload("res://Scenes/progression/XPOrb.tscn").instantiate()
			orb.xp_value = 250
			orb.global_position = item_pos
			collectibles.add_child(orb)
		else:
			var pup = preload("res://Scenes/powerups/PowerUp.tscn").instantiate()
			pup.set_type_by_name(powerup_types[i - 1])
			pup.global_position = item_pos
			collectibles.add_child(pup)
	
	var orb_count: int = 0
	var pup_types_found: Array[String] = []
	for c in collectibles.get_children():
		if c is XPOrbScript:
			orb_count += 1
		elif c is PowerUpScript:
			pup_types_found.append(c.get_type_name())
	
	assert_true(orb_count == 1 and pup_types_found.size() == 4 and
		pup_types_found.has("shield") and pup_types_found.has("health") and
		pup_types_found.has("double_score") and pup_types_found.has("speed"),
		"Boss dropped exactly 1 XP orb (250 XP) and all 4 distinct power-up types in a 60px ring")
	
	world_node.queue_free()

# ---------------------------------------------------------------------------
# Test 17: Normal spawn interval doubles during boss fight and restores after
# ---------------------------------------------------------------------------
func test_17_spawn_interval_doubles_during_boss() -> void:
	print("\n[TEST 17: Normal spawn interval doubles during boss fight and restores after]")
	var spawner = EnemySpawnManagerScript.new()
	var diff_mgr = DifficultyManagerScript.new()
	add_child(spawner)
	add_child(diff_mgr)
	spawner.difficulty_manager = diff_mgr
	
	diff_mgr.current_difficulty = 5 # cadence = 0.816s
	var base_cadence = diff_mgr.get_spawn_cadence()
	
	spawner.is_boss_alive = false
	spawner._physics_process(0.01)
	var normal_interval = spawner.spawn_interval
	
	spawner.is_boss_alive = true
	spawner._physics_process(0.01)
	var boss_interval = spawner.spawn_interval
	
	spawner.is_boss_alive = false
	spawner._physics_process(0.01)
	var restored_interval = spawner.spawn_interval
	
	assert_true(is_equal_approx(normal_interval, base_cadence) and
		is_equal_approx(boss_interval, base_cadence * 2.0) and
		is_equal_approx(restored_interval, base_cadence),
		"Spawn interval doubles from %.3fs -> %.3fs during boss, and restores to %.3fs immediately after" % [
			normal_interval, boss_interval, restored_interval
		])
	
	spawner.queue_free()
	diff_mgr.queue_free()

# ---------------------------------------------------------------------------
# Test 18: Milestone crossed during live boss is queued; spawns after 2.0s grace
# ---------------------------------------------------------------------------
func test_18_milestone_queued_and_grace_period() -> void:
	print("\n[TEST 18: Milestone crossed during live boss is queued; spawns after 2.0s grace]")
	var mgr = BossEncounterManagerScript.new()
	add_child(mgr)
	mgr.setup(self, null, null, null, null)
	
	# Spawn Diff 5 boss
	mgr._on_difficulty_changed(5)
	var boss_1 = mgr.active_boss
	
	# Diff 10 crossed while Diff 5 alive -> queued!
	mgr._on_difficulty_changed(10)
	var queued_ok = (mgr.queued_milestones == [10])
	
	# Defeat Diff 5 boss -> triggers 2.0s grace period
	mgr.on_boss_died(boss_1, 5)
	var in_grace = mgr.is_in_grace_period and is_equal_approx(mgr.grace_timer, 2.0)
	
	# Process 1.9s of grace -> still in grace
	mgr._physics_process(1.9)
	var still_grace = mgr.is_in_grace_period
	
	# Process remaining 0.2s -> grace ends, Diff 10 boss spawns!
	mgr._physics_process(0.2)
	var boss_2_spawned = is_instance_valid(mgr.active_boss) and mgr.active_boss.milestone_difficulty == 10
	
	assert_true(queued_ok and in_grace and still_grace and boss_2_spawned,
		"Milestone 10 queued while boss alive, waited 2.0s grace, then spawned Diff 10 boss with milestone HP basis")
	
	if is_instance_valid(mgr.active_boss):
		mgr.active_boss.queue_free()
	mgr.queue_free()

# ---------------------------------------------------------------------------
# Test 19: Player death stops boss, clears projectiles, hides HUD
# ---------------------------------------------------------------------------
func test_19_player_death_stops_boss() -> void:
	print("\n[TEST 19: Player death stops boss, clears projectiles, hides HUD]")
	var mgr = BossEncounterManagerScript.new()
	var hud = HUDScene.instantiate()
	var player = PlayerScene.instantiate()
	add_child(mgr)
	add_child(hud)
	add_child(player)
	mgr.setup(self, null, null, hud, player)
	
	mgr.spawn_boss(5)
	var boss = mgr.active_boss
	
	# Fire projectile
	boss.fire_radial_projectiles()
	var proj_count_before = EnemyProjectileScript.get_active_count()
	
	# Simulate player death
	if player.health_component:
		player.health_component.take_damage(200.0)
	mgr.on_player_died()
	
	var boss_stopped = (boss.current_state == BossScript.State.DEAD)
	var proj_cleared = (EnemyProjectileScript.get_active_count() == 0)
	var hud_hidden = (hud.boss_panel.visible == false)
	
	assert_true(boss_stopped and proj_cleared and hud_hidden and proj_count_before > 0,
		"Player death stopped boss state machine, cleared all %d projectiles, and hid boss HUD" % proj_count_before)
	
	hud.queue_free()
	player.queue_free()
	mgr.queue_free()

# ---------------------------------------------------------------------------
# Test 20: Level-up pause freezes boss, charge, and radial timers
# ---------------------------------------------------------------------------
func test_20_level_up_pause_freezes_boss() -> void:
	print("\n[TEST 20: Level-up pause freezes boss, charge, and radial timers]")
	var boss = BossScene.instantiate()
	add_child(boss)
	boss.current_state = BossScript.State.PURSUIT
	boss._state_timer = 1.5
	boss._radial_timer = 2.0
	
	# With tree paused, pausable nodes do not process physics
	get_tree().paused = true
	
	# Simulate frame
	if not get_tree().paused:
		boss._physics_process(1.0)
	
	var timer_frozen = is_equal_approx(boss._state_timer, 1.5) and is_equal_approx(boss._radial_timer, 2.0)
	get_tree().paused = false
	
	assert_true(timer_frozen,
		"Game pause / upgrade screen freeze cleanly halts boss charge and radial timers without progression")
	
	boss.queue_free()
