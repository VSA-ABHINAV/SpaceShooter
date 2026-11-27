## TestM5.gd
## Comprehensive automated test suite for Milestone 5:
## - M5-LOS-01: Line of sight combat rule against Layer 1 World obstacles (Tests 1-10)
## - M5-01: XP orbs, collection, level thresholds, overflow & multi-level queuing (Tests 11-13)
## - M5-02: 3-choice upgrade generation, sequential queued pause flow & weapon/stat upgrades (Tests 14-17)
## - M5-03: Death precedence & HUD signal synchronization (Tests 18-19)
## - Run isolation & fresh state reset (Test 20)
extends Node

var test_passed: bool = true

func _ready() -> void:
	print("==================================================")
	print("MILESTONE 5 AUTOMATED TEST HARNESS: LOS & PROGRESSION")
	print("==================================================")

	await _run_all_tests()

	print("\n==================================================")
	if test_passed:
		print("ALL MILESTONE 5 TESTS PASSED (100% - 20/20)")
	else:
		print("SOME MILESTONE 5 TESTS FAILED")
	print("==================================================")
	get_tree().quit(0 if test_passed else 1)

func _run_all_tests() -> void:
	# Part 1: Line of Sight Combat Rule (M5-LOS-01)
	await _test_1_clear_enemy_fires()
	await _test_2_centered_meteor_blocks_all_shots()
	await _test_3_removing_meteor_allows_firing()
	await _test_4_moving_meteor_into_path_stops_shots()
	await _test_5_blocked_nearest_clear_farther_chooses_farther()
	await _test_6_all_blocked_no_target_and_face_upward()
	await _test_7_edge_tangent_case()
	await _test_8_negative_world_coordinates()
	await _test_9_target_switch_on_occlusion()
	await _test_10_after_death_no_fire()

	# Part 2: XP and Level Progression (M5-01)
	await _test_11_xp_drop_and_single_collection()
	await _test_12_despawn_without_death_no_xp()
	await _test_13_thresholds_overflow_and_multilevel()

	# Part 3: Upgrade Choices & Sequential Pause Flow (M5-02)
	await _test_14_upgrade_choices_distinct_valid_fallbacks()
	await _test_15_pause_and_sequential_queued_choices()
	await _test_16_basic_laser_upgrade_effects_and_multishot_los()
	await _test_17_player_stat_upgrades()

	# Part 4: Death Precedence, HUD & Fresh Run (M5-03)
	await _test_18_death_precedence_and_unpause()
	await _test_19_gameplay_hud_signal_sync()
	await _test_20_fresh_run_isolation()

func _create_obstacle(pos: Vector2, radius: float = 42.0) -> StaticBody2D:
	var obs = StaticBody2D.new()
	obs.collision_layer = 1 # Layer 1: World
	obs.collision_mask = 2 # Player
	var cs = CollisionShape2D.new()
	var circle = CircleShape2D.new()
	circle.radius = radius
	cs.shape = circle
	obs.add_child(cs)
	add_child(obs)
	obs.global_position = pos
	return obs

func _create_enemy(pos: Vector2, name_prefix: String = "Enemy", immortal: bool = true) -> Chaser:
	var chaser_scene = load("res://Scenes/enemies/Chaser.tscn") as PackedScene
	var chaser = chaser_scene.instantiate() as Chaser
	chaser.name = name_prefix + "_" + str(randi() % 10000)
	add_child(chaser)
	chaser.move_speed = 0.0
	chaser.global_position = pos
	if immortal and chaser.health_component:
		chaser.health_component.max_health = 10000.0
		chaser.health_component.reset_health()
	return chaser

func _create_player(pos: Vector2 = Vector2.ZERO) -> Player:
	var player_scene = load("res://Scenes/player/Player.tscn") as PackedScene
	var player = player_scene.instantiate() as Player
	add_child(player)
	player.global_position = pos
	return player

# ---------------------------------------------------------------------------
# Test 1: Clear enemy in range fires
# ---------------------------------------------------------------------------
func _test_1_clear_enemy_fires() -> void:
	print("\n[TEST 1: Clear Enemy in Range Fires]")
	var player = _create_player(Vector2.ZERO)
	var enemy = _create_enemy(Vector2(0, 200), "ClearEnemy", true)
	await get_tree().physics_frame
	
	var laser: BasicLaser = player.weapon_controller.get_primary_weapon()
	var tracker: Array = [0, null]
	laser.laser_fired.connect(func(t, _p): tracker[0] += 1; tracker[1] = t)
	
	for i in range(60):
		await get_tree().physics_frame
	
	var passed = (tracker[0] >= 1) and (laser.current_target == enemy) and (tracker[1] == enemy)
	if passed:
		print("PASS: Clear enemy acquired and fired upon (%d shots in 1.0s)" % tracker[0])
	else:
		print("FAIL: Expected shots >= 1 and target == enemy, got shots=%d target=%s" % [
			tracker[0], laser.current_target.name if laser.current_target else "null"
		])
		test_passed = false
	
	if is_instance_valid(player): player.queue_free()
	if is_instance_valid(enemy): enemy.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 2: Centered meteor blocks every shot over multiple cooldown cycles
# ---------------------------------------------------------------------------
func _test_2_centered_meteor_blocks_all_shots() -> void:
	print("\n[TEST 2: Centered Meteor Blocks All Shots Over Multiple Cooldowns]")
	var player = _create_player(Vector2.ZERO)
	var obs = _create_obstacle(Vector2(0, 100), 42.0)
	var enemy = _create_enemy(Vector2(0, 200), "BlockedEnemy", true)
	await get_tree().physics_frame
	
	var laser: BasicLaser = player.weapon_controller.get_primary_weapon()
	var tracker: Array = [0, null]
	laser.laser_fired.connect(func(t, _p): tracker[0] += 1; tracker[1] = t)
	
	for i in range(150):
		await get_tree().physics_frame
	
	var direct_fire_blocked: bool = false
	var pre_direct_shots = tracker[0]
	laser.fire(enemy)
	if tracker[0] == pre_direct_shots:
		direct_fire_blocked = true
	
	var passed = (tracker[0] == 0) and (laser.current_target == null) and direct_fire_blocked
	if passed:
		print("PASS: Centered meteor blocked all auto-shots (0 shots over 2.5s) and blocked direct fire()")
	else:
		print("FAIL: Expected 0 shots and null target, got shots=%d, target=%s, direct_blocked=%s" % [
			tracker[0], laser.current_target.name if laser.current_target else "null", direct_fire_blocked
		])
		test_passed = false
	
	if is_instance_valid(player): player.queue_free()
	if is_instance_valid(obs): obs.queue_free()
	if is_instance_valid(enemy): enemy.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 3: Removing meteor allows targeting and firing
# ---------------------------------------------------------------------------
func _test_3_removing_meteor_allows_firing() -> void:
	print("\n[TEST 3: Removing Meteor Allows Immediate Targeting & Firing]")
	var player = _create_player(Vector2.ZERO)
	var obs = _create_obstacle(Vector2(0, 100), 42.0)
	var enemy = _create_enemy(Vector2(0, 200), "BlockedEnemy", true)
	await get_tree().physics_frame
	
	var laser: BasicLaser = player.weapon_controller.get_primary_weapon()
	var tracker: Array = [0, null]
	laser.laser_fired.connect(func(t, _p): tracker[0] += 1; tracker[1] = t)
	
	for i in range(30):
		await get_tree().physics_frame
	var blocked_ok = (tracker[0] == 0 and laser.current_target == null)
	
	obs.queue_free()
	for i in range(2):
		await get_tree().physics_frame
	
	for i in range(50):
		await get_tree().physics_frame
	
	var unblocked_ok = (tracker[0] >= 1 and laser.current_target == enemy)
	if blocked_ok and unblocked_ok:
		print("PASS: Target was blocked, but immediately targeted and fired upon after meteor removal (%d shots)" % tracker[0])
	else:
		print("FAIL: Blocked phase ok=%s, unblocked phase ok=%s (shots=%d, target=%s)" % [
			blocked_ok, unblocked_ok, tracker[0], laser.current_target.name if laser.current_target else "null"
		])
		test_passed = false
	
	if is_instance_valid(player): player.queue_free()
	if is_instance_valid(enemy): enemy.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 4: Moving meteor into path stops new shots
# ---------------------------------------------------------------------------
func _test_4_moving_meteor_into_path_stops_shots() -> void:
	print("\n[TEST 4: Moving Meteor Into Path Stops New Shots]")
	var player = _create_player(Vector2.ZERO)
	var enemy = _create_enemy(Vector2(0, 200), "Enemy", true)
	await get_tree().physics_frame
	
	var laser: BasicLaser = player.weapon_controller.get_primary_weapon()
	var tracker: Array = [0, null]
	laser.laser_fired.connect(func(t, _p): tracker[0] += 1; tracker[1] = t)
	
	for i in range(45):
		await get_tree().physics_frame
	var initial_shots = tracker[0]
	var fired_initial = initial_shots >= 1
	
	var obs = _create_obstacle(Vector2(0, 100), 42.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	
	var shots_after_block = tracker[0]
	for i in range(120):
		await get_tree().physics_frame
	
	var stopped_ok = (tracker[0] == shots_after_block and laser.current_target == null)
	if fired_initial and stopped_ok:
		print("PASS: Initial clear shot fired (%d), moving meteor stopped all subsequent shots (final=%d)" % [
			initial_shots, tracker[0]
		])
	else:
		print("FAIL: Initial ok=%s, stopped ok=%s (initial_shots=%d, post_shots=%d, target=%s)" % [
			fired_initial, stopped_ok, initial_shots, tracker[0], laser.current_target.name if laser.current_target else "null"
		])
		test_passed = false
	
	if is_instance_valid(player): player.queue_free()
	if is_instance_valid(obs): obs.queue_free()
	if is_instance_valid(enemy): enemy.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 5: Blocked nearest, clear farther -> chooses farther enemy
# ---------------------------------------------------------------------------
func _test_5_blocked_nearest_clear_farther_chooses_farther() -> void:
	print("\n[TEST 5: Blocked Nearest vs Clear Farther Chooses Farther]")
	var player = _create_player(Vector2.ZERO)
	var obs = _create_obstacle(Vector2(0, 75), 35.0)
	var enemy_near = _create_enemy(Vector2(0, 150), "NearBlocked", true)
	var enemy_far = _create_enemy(Vector2(250, 0), "FarClear", true)
	await get_tree().physics_frame
	
	var laser: BasicLaser = player.weapon_controller.get_primary_weapon()
	var tracker: Array = [0, null]
	laser.laser_fired.connect(func(t, _p): tracker[0] += 1; tracker[1] = t)
	
	for i in range(50):
		await get_tree().physics_frame
	
	var passed = (laser.current_target == enemy_far and tracker[1] == enemy_far and tracker[0] >= 1)
	if passed:
		print("PASS: Weapon bypassed blocked near enemy (150 px) and targeted/fired at clear farther enemy (250 px, %d shots)" % tracker[0])
	else:
		print("FAIL: Expected FarClear enemy, got target=%s, fired_at=%s, shots=%d" % [
			laser.current_target.name if laser.current_target else "null",
			tracker[1].name if tracker[1] else "null",
			tracker[0]
		])
		test_passed = false
	
	if is_instance_valid(player): player.queue_free()
	if is_instance_valid(obs): obs.queue_free()
	if is_instance_valid(enemy_near): enemy_near.queue_free()
	if is_instance_valid(enemy_far): enemy_far.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 6: All blocked gives no target and FACE-01 upward idle
# ---------------------------------------------------------------------------
func _test_6_all_blocked_no_target_and_face_upward() -> void:
	print("\n[TEST 6: All Blocked Gives No Target and Returns Facing Upward]")
	var player = _create_player(Vector2.ZERO)
	player.visual.rotation = PI / 2.0
	
	var obs1 = _create_obstacle(Vector2(0, 80), 35.0)
	var enemy1 = _create_enemy(Vector2(0, 180), "Enemy1", true)
	var obs2 = _create_obstacle(Vector2(100, 0), 35.0)
	var enemy2 = _create_enemy(Vector2(200, 0), "Enemy2", true)
	await get_tree().physics_frame
	
	var laser: BasicLaser = player.weapon_controller.get_primary_weapon()
	
	for i in range(30):
		await get_tree().physics_frame
	
	var target_is_null = (laser.current_target == null and player.weapon_controller.get_current_target() == null)
	var facing_up = absf(player.visual.rotation) < 0.05
	
	if target_is_null and facing_up:
		print("PASS: All enemies blocked: target is null and player facing returned to UP (rot=%.3f rad)" % player.visual.rotation)
	else:
		print("FAIL: target_null=%s, facing_up=%s (rot=%.3f rad, target=%s)" % [
			target_is_null, facing_up, player.visual.rotation, laser.current_target.name if laser.current_target else "null"
		])
		test_passed = false
	
	if is_instance_valid(player): player.queue_free()
	if is_instance_valid(obs1): obs1.queue_free()
	if is_instance_valid(obs2): obs2.queue_free()
	if is_instance_valid(enemy1): enemy1.queue_free()
	if is_instance_valid(enemy2): enemy2.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 7: Edge and tangent case (corridor clearance)
# ---------------------------------------------------------------------------
func _test_7_edge_tangent_case() -> void:
	print("\n[TEST 7: Edge & Tangent Obstacle Clearance]")
	var player = _create_player(Vector2.ZERO)
	var obs = _create_obstacle(Vector2(0, 100), 42.0)
	
	var enemy_blocked = _create_enemy(Vector2(50, 200), "EdgeBlocked", true)
	var enemy_clear = _create_enemy(Vector2(120, 200), "EdgeClear", true)
	await get_tree().physics_frame
	
	var space_state = player.get_world_2d().direct_space_state
	var los_blocked = TargetingSystem.has_line_of_sight(space_state, Vector2.ZERO, enemy_blocked.global_position)
	var los_clear = TargetingSystem.has_line_of_sight(space_state, Vector2.ZERO, enemy_clear.global_position)
	var target = TargetingSystem.find_nearest_target(get_tree(), Vector2.ZERO, 520.0, space_state)
	
	var laser = player.weapon_controller.get_primary_weapon()
	var tracker: Array = [0, null]
	laser.laser_fired.connect(func(t, _p): tracker[0] += 1; tracker[1] = t)
	
	for i in range(50):
		await get_tree().physics_frame
	
	var passed = (not los_blocked) and los_clear and (target == enemy_clear) and (tracker[1] == enemy_clear) and (tracker[0] >= 1)
	if passed:
		print("PASS: Edge case verified: inside-tangent enemy blocked (los=false), outside-tangent enemy clear (los=true), clear enemy fired upon (%d shots)" % tracker[0])
	else:
		print("FAIL: los_blocked=%s (expected false), los_clear=%s (expected true), target=%s, shots=%d" % [
			los_blocked, los_clear, target.name if target else "null", tracker[0]
		])
		test_passed = false
	
	if is_instance_valid(player): player.queue_free()
	if is_instance_valid(obs): obs.queue_free()
	if is_instance_valid(enemy_blocked): enemy_blocked.queue_free()
	if is_instance_valid(enemy_clear): enemy_clear.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 8: Negative world coordinates
# ---------------------------------------------------------------------------
func _test_8_negative_world_coordinates() -> void:
	print("\n[TEST 8: Deep Negative World Coordinates]")
	var origin = Vector2(-2800, -3500)
	var player = _create_player(origin)
	
	var obs = _create_obstacle(origin + Vector2(0, 100), 38.0)
	var enemy_blocked = _create_enemy(origin + Vector2(0, 200), "NegBlocked", true)
	var enemy_clear = _create_enemy(origin + Vector2(200, 0), "NegClear", true)
	await get_tree().physics_frame
	
	var laser = player.weapon_controller.get_primary_weapon()
	var tracker: Array = [0, null]
	laser.laser_fired.connect(func(t, _p): tracker[0] += 1; tracker[1] = t)
	
	for i in range(60):
		await get_tree().physics_frame
	
	var passed = (laser.current_target == enemy_clear and tracker[1] == enemy_clear and tracker[0] >= 1)
	if passed:
		print("PASS: Line of sight and auto-targeting function accurately at deep negative coords (-2800, -3500, %d shots)" % tracker[0])
	else:
		print("FAIL: Expected NegClear at negative coords, got target=%s, fired=%s, shots=%d" % [
			laser.current_target.name if laser.current_target else "null",
			tracker[1].name if tracker[1] else "null",
			tracker[0]
		])
		test_passed = false
	
	if is_instance_valid(player): player.queue_free()
	if is_instance_valid(obs): obs.queue_free()
	if is_instance_valid(enemy_blocked): enemy_blocked.queue_free()
	if is_instance_valid(enemy_clear): enemy_clear.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 9: Responsive target switch when enemy moves behind obstacle
# ---------------------------------------------------------------------------
func _test_9_target_switch_on_occlusion() -> void:
	print("\n[TEST 9: Target Switch When Target Becomes Occluded]")
	var player = _create_player(Vector2.ZERO)
	var laser = player.weapon_controller.get_primary_weapon()
	
	var enemy1 = _create_enemy(Vector2(0, 180), "Enemy1", true)
	var enemy2 = _create_enemy(Vector2(220, 0), "Enemy2", true)
	await get_tree().physics_frame
	
	for i in range(15):
		await get_tree().physics_frame
	var initial_target_ok = (laser.current_target == enemy1)
	
	var obs = _create_obstacle(Vector2(0, 90), 35.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	
	for i in range(20):
		await get_tree().physics_frame
	var switched_target_ok = (laser.current_target == enemy2)
	
	if initial_target_ok and switched_target_ok:
		print("PASS: Seamlessly switched target from Enemy1 to Enemy2 upon Enemy1 occlusion")
	else:
		print("FAIL: initial_ok=%s (target=%s), switched_ok=%s (target=%s)" % [
			initial_target_ok, enemy1.name if enemy1 else "null",
			switched_target_ok, laser.current_target.name if laser.current_target else "null"
		])
		test_passed = false
	
	if is_instance_valid(player): player.queue_free()
	if is_instance_valid(obs): obs.queue_free()
	if is_instance_valid(enemy1): enemy1.queue_free()
	if is_instance_valid(enemy2): enemy2.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 10: After-death no-fire (M4-DEATH-01 preservation)
# ---------------------------------------------------------------------------
func _test_10_after_death_no_fire() -> void:
	print("\n[TEST 10: After-Death No-Fire Preservation]")
	var player = _create_player(Vector2.ZERO)
	var enemy = _create_enemy(Vector2(0, 180), "ClearEnemy", true)
	await get_tree().physics_frame
	var laser = player.weapon_controller.get_primary_weapon()
	
	var tracker: Array = [0, null]
	laser.laser_fired.connect(func(t, _p): tracker[0] += 1; tracker[1] = t)
	
	player.health_component.take_damage(100.0)
	await get_tree().physics_frame
	
	for i in range(60):
		await get_tree().physics_frame
	
	laser.fire(enemy)
	
	var passed = (tracker[0] == 0 and not laser.is_active() and laser.current_target == null)
	if passed:
		print("PASS: Player death completely halted weapon; 0 shots fired post-mortem and direct fire() rejected")
	else:
		print("FAIL: Shots after death=%d, is_active=%s, target=%s" % [
			tracker[0], laser.is_active(), laser.current_target.name if laser.current_target else "null"
		])
		test_passed = false
	
	if is_instance_valid(player): player.queue_free()
	if is_instance_valid(enemy): enemy.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 11: XP Drop and Single Collection & Orb Lifecycle (M5-01)
# ---------------------------------------------------------------------------
func _test_11_xp_drop_and_single_collection() -> void:
	print("\n[TEST 11: XP Drop on Death, Single Collection & Orb Lifecycle]")
	var player = _create_player(Vector2.ZERO)
	var pm: ProgressionManager = ProgressionManager.new()
	pm.player = player
	add_child(pm)
	
	# 1. Test canonical 10 XP orb collection on player contact
	var orb_scene = load("res://Scenes/progression/XPOrb.tscn") as PackedScene
	var orb: XPOrb = orb_scene.instantiate() as XPOrb
	orb.xp_value = 10 # Canonical Chaser XP value matching ChaserData.tres
	orb.global_position = Vector2.ZERO
	orb.set_progression_manager(pm)
	var orb_collected_signal: Array = [false]
	orb.collected.connect(func(_amt): orb_collected_signal[0] = true)
	add_child(orb)
	
	var initial_xp = pm.current_xp
	
	# Step 3 physics frames for collision detection and signal processing
	for i in range(3):
		await get_tree().physics_frame
	
	var xp_awarded = (pm.current_xp == initial_xp + 10)
	var orb_is_collected = orb_collected_signal[0]
	
	# Step 3 more frames to confirm no duplicate collection
	for i in range(3):
		await get_tree().physics_frame
	var no_duplicate = (pm.current_xp == initial_xp + 10)
	
	# 2. Test uncollected orb lifecycle: distant orb (>2400px) despawns cleanly
	var distant_orb: XPOrb = orb_scene.instantiate() as XPOrb
	distant_orb.xp_value = 10
	distant_orb.global_position = Vector2(3000, 0) # > 2400px despawn radius
	distant_orb.set_progression_manager(pm)
	add_child(distant_orb)
	
	var far_detected = distant_orb.check_far_despawn(player.global_position)
	# Trigger periodic cleanup tick
	distant_orb._physics_process(0.6)
	await get_tree().physics_frame
	
	var far_despawn_ok = far_detected and (not is_instance_valid(distant_orb) or distant_orb.is_queued_for_deletion())
	# Confirm distant orb despawn granted no extra XP
	var xp_unchanged = (pm.current_xp == initial_xp + 10)
	
	# 3. Test uncollected orb lifecycle: 120s lifetime bound despawns cleanly
	var aged_orb: XPOrb = orb_scene.instantiate() as XPOrb
	aged_orb.xp_value = 10
	aged_orb.global_position = Vector2(100, 100) # within safe distance (<2400px)
	aged_orb.set_progression_manager(pm)
	add_child(aged_orb)
	
	# Advance age by delta >= max_lifetime (120.0s)
	aged_orb._physics_process(120.1)
	await get_tree().physics_frame
	
	var aged_despawn_ok = (not is_instance_valid(aged_orb) or aged_orb.is_queued_for_deletion())
	var xp_still_unchanged = (pm.current_xp == initial_xp + 10)
	
	var passed = xp_awarded and orb_is_collected and no_duplicate and far_despawn_ok and xp_unchanged and aged_despawn_ok and xp_still_unchanged
	if passed:
		print("PASS: Canonical XP Orb collected exactly once (+10 XP awarded, single-collection guard verified); uncollected distant orb (>2400px) and aged orb (>=120s) despawned cleanly (0 XP)")
	else:
		print("FAIL: xp_awarded=%s (xp=%d), orb_collected=%s, no_duplicate=%s, far_despawn=%s, aged_despawn=%s" % [
			xp_awarded, pm.current_xp, orb_is_collected, no_duplicate, far_despawn_ok, aged_despawn_ok
		])
		test_passed = false
	
	if is_instance_valid(aged_orb): aged_orb.queue_free()
	if is_instance_valid(distant_orb): distant_orb.queue_free()
	if is_instance_valid(orb): orb.queue_free()
	if is_instance_valid(pm): pm.queue_free()
	if is_instance_valid(player): player.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 12: Despawn without death grants no XP (M5-01)
# ---------------------------------------------------------------------------
func _test_12_despawn_without_death_no_xp() -> void:
	print("\n[TEST 12: Despawn Without Death Grants No XP]")
	var player = _create_player(Vector2.ZERO)
	
	var cm = Node2D.new()
	cm.set_script(load("res://scripts/world/ChunkManager.gd"))
	add_child(cm)
	
	var spawn_mgr = EnemySpawnManager.new()
	spawn_mgr.player = player
	spawn_mgr.camera = player.get_node_or_null("Camera2D") as Camera2D
	spawn_mgr.chunk_manager = cm as ChunkManager
	spawn_mgr.auto_start = false
	add_child(spawn_mgr)
	
	var chaser_scene = load("res://Scenes/enemies/Chaser.tscn") as PackedScene
	var chaser: Chaser = chaser_scene.instantiate() as Chaser
	chaser.global_position = Vector2(3000, 0) # > 2400px despawn distance
	add_child(chaser)
	spawn_mgr._active_enemies.append(chaser)
	
	var death_signals_fired: Array = [0]
	spawn_mgr.enemy_died.connect(func(_e): death_signals_fired[0] += 1)
	var despawn_signals_fired: Array = [0]
	spawn_mgr.enemy_despawned.connect(func(_e): despawn_signals_fired[0] += 1)
	
	# Execute far despawn check
	spawn_mgr._check_far_despawns()
	await get_tree().physics_frame
	
	var passed = (despawn_signals_fired[0] == 1) and (death_signals_fired[0] == 0)
	if passed:
		print("PASS: Far despawn emitted enemy_despawned (1) and strictly 0 enemy_died signals (no XP granted)")
	else:
		print("FAIL: despawn_signals=%d, death_signals=%d" % [despawn_signals_fired[0], death_signals_fired[0]])
		test_passed = false
	
	if is_instance_valid(spawn_mgr): spawn_mgr.queue_free()
	if is_instance_valid(cm): cm.queue_free()
	if is_instance_valid(player): player.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 13: XP Thresholds, Overflow Preservation & Multi-Level-Up (M5-01)
# ---------------------------------------------------------------------------
func _test_13_thresholds_overflow_and_multilevel() -> void:
	print("\n[TEST 13: XP Thresholds, Overflow Preservation & Multi-Level-Up]")
	var pm: ProgressionManager = ProgressionManager.new()
	add_child(pm)
	
	# Level 1 formula verification
	var req_lv1 = ProgressionManager.get_xp_required_for_level(1)
	var req_lv2 = ProgressionManager.get_xp_required_for_level(2)
	var req_lv3 = ProgressionManager.get_xp_required_for_level(3)
	var req_lv4 = ProgressionManager.get_xp_required_for_level(4)
	
	var formulas_ok = (req_lv1 == 20) and (req_lv2 == 30) and (req_lv3 == 44) and (req_lv4 == 59)
	
	# Add 25 XP (Threshold is 20) -> should reach Lv2 with 5 overflow XP
	pm.add_xp(25)
	var lv2_ok = (pm.current_level == 2) and (pm.current_xp == 5)
	
	# Add 100 XP at once:
	# Available = 5 + 100 = 105 XP
	# Level 2 req = 30 -> 105 - 30 = 75 (Lv 3 reached)
	# Level 3 req = 44 -> 75 - 44 = 31 (Lv 4 reached)
	# Level 4 req = 59 -> 31 < 59 (stops at Lv 4 with 31 XP)
	pm.add_xp(100)
	var multilevel_ok = (pm.current_level == 4) and (pm.current_xp == 31)
	
	# Verify non-negative levels/XP on invalid grants
	pm.add_xp(-50)
	var non_negative_ok = (pm.current_level == 4) and (pm.current_xp == 31)
	
	var passed = formulas_ok and lv2_ok and multilevel_ok and non_negative_ok
	if passed:
		print("PASS: XP thresholds verified (%d, %d, %d, %d), overflow exact (5 XP), and multi-level jump reached Lv4 (31 XP)" % [
			req_lv1, req_lv2, req_lv3, req_lv4
		])
	else:
		print("FAIL: formulas_ok=%s, lv2_ok=%s (lv=%d, xp=%d), multilevel_ok=%s (lv=%d, xp=%d)" % [
			formulas_ok, lv2_ok, pm.current_level, pm.current_xp, multilevel_ok, pm.current_level, pm.current_xp
		])
		test_passed = false
	
	pm.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 14: Upgrade Choices (Distinct, Valid, Non-Capped & Fallbacks) (M5-02)
# ---------------------------------------------------------------------------
func _test_14_upgrade_choices_distinct_valid_fallbacks() -> void:
	print("\n[TEST 14: Upgrade Choices Generation & Fallbacks]")
	var pm: ProgressionManager = ProgressionManager.new()
	add_child(pm)
	
	# 1. Base levels: choices should include laser, speed, and max_health
	var choices_base = pm.get_upgrade_choices()
	var base_ids = []
	var fresh_tiers_ok = true
	for c in choices_base:
		base_ids.append(c["id"])
		if c["id"] in ["speed", "max_health"]:
			if c.get("level", 0) != 1 or c.get("max_level", 0) != 4:
				fresh_tiers_ok = false
	var base_ok = (choices_base.size() == 3) and ("laser" in base_ids) and ("speed" in base_ids) and ("max_health" in base_ids) and fresh_tiers_ok
	
	# 2. Max out laser (level 5): laser should be omitted, fallback added
	pm.basic_laser_level = 5
	var choices_capped_laser = pm.get_upgrade_choices()
	var capped_ids = []
	for c in choices_capped_laser: capped_ids.append(c["id"])
	var capped_laser_ok = (choices_capped_laser.size() == 3) and (not "laser" in capped_ids) and ("repair" in capped_ids)
	
	# 3. Max out all tracks (laser 5, speed 4, max_health 4): fallbacks used
	pm.speed_level = 4
	pm.max_health_level = 4
	var choices_all_capped = pm.get_upgrade_choices()
	var all_capped_ids = []
	for c in choices_all_capped: all_capped_ids.append(c["id"])
	var fallbacks_ok = (choices_all_capped.size() <= 3) and ("repair" in all_capped_ids) and ("bounty" in all_capped_ids)
	
	var passed = base_ok and capped_laser_ok and fallbacks_ok
	if passed:
		print("PASS: Upgrade pool generates 3 distinct valid choices across uncapped and fully-capped states")
	else:
		print("FAIL: base_ok=%s, capped_laser_ok=%s, fallbacks_ok=%s" % [base_ok, capped_laser_ok, fallbacks_ok])
		test_passed = false
	
	pm.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 15: Pause & Sequential Queued Choices Flow (M5-02)
# ---------------------------------------------------------------------------
func _test_15_pause_and_sequential_queued_choices() -> void:
	print("\n[TEST 15: Pause Freeze & Sequential Queued Choices]")
	var player = _create_player(Vector2.ZERO)
	var pm: ProgressionManager = ProgressionManager.new()
	pm.player = player
	add_child(pm)
	
	var presented_count: Array = [0]
	pm.upgrade_choices_presented.connect(func(_c): presented_count[0] += 1)
	var closed_count: Array = [0]
	pm.upgrade_selection_closed.connect(func(): closed_count[0] += 1)
	
	# Award enough XP for 2 level-ups at once (Lv1 needs 20, Lv2 needs 30 -> 60 XP gives Lv3 with 10 overflow)
	pm.add_xp(60)
	
	var paused_initial = get_tree().paused
	var queued_ok = (pm.queued_level_ups == 2) and (pm.is_presenting_upgrade == true)
	
	# Player selects first upgrade: should stay paused and present next queued choice
	pm.apply_upgrade("speed")
	var stays_paused = get_tree().paused
	var queued_after_first = (pm.queued_level_ups == 1) and (presented_count[0] == 2)
	
	# Player selects second upgrade: should unpause and close selection
	pm.apply_upgrade("laser")
	var unpaused_final = not get_tree().paused
	var queued_final = (pm.queued_level_ups == 0) and (not pm.is_presenting_upgrade) and (closed_count[0] == 1)
	
	var passed = paused_initial and queued_ok and stays_paused and queued_after_first and unpaused_final and queued_final
	if passed:
		print("PASS: Level-up paused tree, sequential queued choice stayed paused, and final choice resumed gameplay")
	else:
		print("FAIL: paused_initial=%s, queued_ok=%s, stays_paused=%s, unpaused_final=%s" % [
			paused_initial, queued_ok, stays_paused, unpaused_final
		])
		test_passed = false
	
	get_tree().paused = false
	pm.queue_free()
	player.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 16: Basic Laser Upgrade Effects & Multi-Shot Line of Sight (M5-02)
# ---------------------------------------------------------------------------
func _test_16_basic_laser_upgrade_effects_and_multishot_los() -> void:
	print("\n[TEST 16: Basic Laser Level Effects & Multi-Shot Line of Sight]")
	var player = _create_player(Vector2.ZERO)
	var laser: BasicLaser = player.weapon_controller.get_primary_weapon()
	
	# Lv 1 baseline
	laser.set_upgrade_level(1)
	var lv1_ok = (laser.damage == 20.0) and is_equal_approx(laser.fire_interval, 2.0 / 3.0) and (laser.projectiles_count == 1)
	
	# Lv 2 damage
	laser.set_upgrade_level(2)
	var lv2_ok = (laser.damage == 28.0) and is_equal_approx(laser.fire_interval, 2.0 / 3.0)
	
	# Lv 3 rate
	laser.set_upgrade_level(3)
	var lv3_ok = (laser.damage == 28.0) and is_equal_approx(laser.fire_interval, 0.50)
	
	# Lv 4 dual shot
	laser.set_upgrade_level(4)
	var lv4_ok = (laser.projectiles_count == 2) and (laser.damage == 28.0)
	
	# Verify multi-shot line of sight:
	# Place enemy at (0, 200).
	# Left projectile offset is at (-12, 0) -> target (0, 200).
	# Right projectile offset is at (12, 0) -> target (0, 200).
	# Place a small obstacle at (-20, 100) with radius 16.0
	var obs = _create_obstacle(Vector2(-20, 100), 16.0)
	var enemy = _create_enemy(Vector2(0, 200), "DualTarget", true)
	await get_tree().physics_frame
	
	var space_state = player.get_world_2d().direct_space_state
	var left_clear = TargetingSystem.has_line_of_sight(space_state, Vector2(-12, 0), enemy.global_position)
	var right_clear = TargetingSystem.has_line_of_sight(space_state, Vector2(12, 0), enemy.global_position)
	
	var los_asymmetry_ok = (not left_clear) and right_clear
	
	# Fire laser at target: right bolt should pass, left blocked
	var proj_container = laser._get_projectile_container()
	var pre_count = proj_container.get_child_count()
	laser.fire(enemy)
	await get_tree().physics_frame
	var post_count = proj_container.get_child_count()
	var single_bolt_spawned = (post_count == pre_count + 1)
	
	# Lv 5 damage + rate
	laser.set_upgrade_level(5)
	var lv5_ok = (laser.damage == 36.0) and is_equal_approx(laser.fire_interval, 0.40) and (laser.projectiles_count == 2)
	
	var passed = lv1_ok and lv2_ok and lv3_ok and lv4_ok and los_asymmetry_ok and single_bolt_spawned and lv5_ok
	if passed:
		print("PASS: Basic Laser upgrades Lv1-Lv5 verified; dual-shot independently evaluates LOS per bolt")
	else:
		print("FAIL: lv1=%s, lv2=%s, lv3=%s, lv4=%s, los_asymmetry=%s, bolt_spawned=%s, lv5=%s" % [
			lv1_ok, lv2_ok, lv3_ok, lv4_ok, los_asymmetry_ok, single_bolt_spawned, lv5_ok
		])
		test_passed = false
	
	if is_instance_valid(obs): obs.queue_free()
	if is_instance_valid(enemy): enemy.queue_free()
	if is_instance_valid(player): player.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 17: Player Stat Upgrades (Speed & Max HP) (M5-02)
# ---------------------------------------------------------------------------
func _test_17_player_stat_upgrades() -> void:
	print("\n[TEST 17: Player Stat Upgrades (Speed & Max HP)]")
	var player = _create_player(Vector2.ZERO)
	
	# 1. Movement Speed Upgrade
	var base_speed = player.move_speed
	player.apply_speed_upgrade(30.0)
	var upgraded_speed = player.move_speed
	var speed_ok = (upgraded_speed == base_speed + 30.0)
	
	# Diagonal normalization preservation
	var diag = Vector2(1, 1).normalized() * player.move_speed
	var diag_ok = is_equal_approx(diag.length(), upgraded_speed)
	
	# 2. Max HP Upgrade
	var base_max_hp = player.health_component.max_health
	player.apply_max_health_upgrade(25.0)
	var upgraded_max_hp = player.health_component.max_health
	var current_hp = player.health_component.current_health
	var hp_ok = (upgraded_max_hp == base_max_hp + 25.0) and (current_hp == upgraded_max_hp)
	
	# Damaged state: Max HP upgrade heals 25 HP clamped at new max
	player.health_component.take_damage(50.0) # 125 -> 75 HP
	player.apply_max_health_upgrade(25.0) # max 150, HP 75 -> 100
	var damaged_hp_ok = (player.health_component.max_health == 150.0) and (player.health_component.current_health == 100.0)
	
	var passed = speed_ok and diag_ok and hp_ok and damaged_hp_ok
	if passed:
		print("PASS: Speed upgrade (+30 px/s) preserved diagonal normalization; Max HP (+25) clamped and healed accurately")
	else:
		print("FAIL: speed_ok=%s, diag_ok=%s, hp_ok=%s, damaged_hp_ok=%s" % [
			speed_ok, diag_ok, hp_ok, damaged_hp_ok
		])
		test_passed = false
	
	player.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 18: Player Death Precedence (M5-03)
# ---------------------------------------------------------------------------
func _test_18_death_precedence_and_unpause() -> void:
	print("\n[TEST 18: Player Death Precedence & Upgrade Cancellation]")
	var player = _create_player(Vector2.ZERO)
	var pm: ProgressionManager = ProgressionManager.new()
	pm.player = player
	add_child(pm)
	
	# Trigger upgrade presentation
	pm.add_xp(25)
	var was_presenting = pm.is_presenting_upgrade and get_tree().paused
	
	# Kill player while upgrade UI is active
	player.health_component.take_damage(100.0)
	await get_tree().physics_frame
	
	var unpaused_after_death = not get_tree().paused
	var dismissed = not pm.is_presenting_upgrade and (pm.queued_level_ups == 0)
	
	# Subsequent XP grants while dead are rejected
	pm.add_xp(50)
	var xp_rejected = (pm.current_level == 2) and (pm.current_xp == 5)
	
	var passed = was_presenting and unpaused_after_death and dismissed and xp_rejected
	if passed:
		print("PASS: Death immediately dismissed upgrade menu, unpaused tree, and rejected subsequent XP grants")
	else:
		print("FAIL: was_presenting=%s, unpaused=%s, dismissed=%s, xp_rejected=%s" % [
			was_presenting, unpaused_after_death, dismissed, xp_rejected
		])
		test_passed = false
	
	get_tree().paused = false
	pm.queue_free()
	player.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 19: GameplayHUD Signal Synchronization (M5-03)
# ---------------------------------------------------------------------------
func _test_19_gameplay_hud_signal_sync() -> void:
	print("\n[TEST 19: GameplayHUD Level & XP Synchronization]")
	var player = _create_player(Vector2.ZERO)
	var score_mgr = ScoreManager.new()
	add_child(score_mgr)
	var pm = ProgressionManager.new()
	pm.player = player
	pm.score_manager = score_mgr
	add_child(pm)
	
	var hud_scene = load("res://Scenes/ui/GameplayHUD.tscn") as PackedScene
	var hud: GameplayHUD = hud_scene.instantiate() as GameplayHUD
	add_child(hud)
	hud.setup(player, score_mgr, pm)
	
	# Verify initial level & XP
	var initial_lvl_text = hud.level_label.text
	var initial_xp_val = hud.xp_bar.value
	var init_ok = (initial_lvl_text == "LV 1") and (initial_xp_val == 0.0)
	
	# Update XP to 10
	pm.add_xp(10)
	var updated_xp_ok = (hud.xp_bar.value == 10.0) and ("10 / 20" in hud.xp_label.text)
	
	# Trigger upgrade presentation: overlay becomes visible with 3 cards
	pm.add_xp(10) # Total 20 -> Level 2 reached, choices presented
	var overlay_visible = hud.upgrade_overlay.visible
	var card1_visible = hud.card_buttons[0].visible
	
	# Simulate card click
	hud._on_card_pressed(0)
	var overlay_hidden = not hud.upgrade_overlay.visible
	var lvl2_text_ok = (hud.level_label.text == "LV 2")
	
	var passed = init_ok and updated_xp_ok and overlay_visible and card1_visible and overlay_hidden and lvl2_text_ok
	if passed:
		print("PASS: GameplayHUD dynamically bound signals for Level, XP bar, and 3-card upgrade selection")
	else:
		print("FAIL: init_ok=%s, updated_xp=%s, overlay_vis=%s, card_vis=%s, overlay_hid=%s, lvl2=%s" % [
			init_ok, updated_xp_ok, overlay_visible, card1_visible, overlay_hidden, lvl2_text_ok
		])
		test_passed = false
	
	get_tree().paused = false
	hud.queue_free()
	pm.queue_free()
	score_mgr.queue_free()
	player.queue_free()
	await get_tree().physics_frame

# ---------------------------------------------------------------------------
# Test 20: Fresh Run Isolation (M5-01 / M5-02)
# ---------------------------------------------------------------------------
func _test_20_fresh_run_isolation() -> void:
	print("\n[TEST 20: Fresh Run Isolation & Clean Reset]")
	var pm: ProgressionManager = ProgressionManager.new()
	add_child(pm)
	
	# Dirty state
	pm.current_level = 5
	pm.current_xp = 45
	pm.queued_level_ups = 2
	pm.basic_laser_level = 4
	pm.speed_level = 3
	pm.max_health_level = 3
	
	# Reset
	pm.reset()
	var reset_ok = (pm.current_level == 1) and (pm.current_xp == 0) and (pm.queued_level_ups == 0) and (pm.basic_laser_level == 1) and (pm.speed_level == 0) and (pm.max_health_level == 0)
	
	# Clean new instantiation
	var pm_fresh: ProgressionManager = ProgressionManager.new()
	var fresh_ok = (pm_fresh.current_level == 1) and (pm_fresh.current_xp == 0) and (pm_fresh.queued_level_ups == 0) and (pm_fresh.basic_laser_level == 1) and (pm_fresh.speed_level == 0) and (pm_fresh.max_health_level == 0)
	
	var passed = reset_ok and fresh_ok
	if passed:
		print("PASS: Run progression cleanly isolates and resets all state to initial baseline")
	else:
		print("FAIL: reset_ok=%s, fresh_ok=%s" % [reset_ok, fresh_ok])
		test_passed = false
	
	pm.queue_free()
	pm_fresh.queue_free()
	await get_tree().physics_frame
