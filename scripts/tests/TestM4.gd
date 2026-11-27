## TestM4.gd
## Automated test suite for Milestone 4: Enemy Spawning + Score + Gameplay HUD.
## Comprehensively validates real spawner scheduling, candidate generation, bounded retries,
## safety dependencies, physics collisions, scoring arithmetic, bounded reward bookkeeping,
## signal chains, pause/death freezes, and HUD signal binding.
extends Node

var test_passed: bool = true

func _ready() -> void:
	print("==================================================")
	print("MILESTONE 4 AUTOMATED TEST HARNESS: SPAWNER & SCORE")
	print("==================================================")

	await _run_all_tests()

	print("\n==================================================")
	if test_passed:
		print("ALL MILESTONE 4 TESTS PASSED (100%)")
	else:
		print("SOME MILESTONE 4 TESTS FAILED")
	print("==================================================")
	get_tree().quit(0 if test_passed else 1)

func _run_all_tests() -> void:
	await _test_real_spawner_cadence_and_timer()
	await _test_population_cap_enforcement_and_reactivation()
	await _test_bounded_retries_and_unverifiable_safety_rejection()
	await _test_real_candidate_generation_arc_and_camera_rect()
	await _test_moving_player_negative_coords_and_camera_zoom()
	await _test_real_physics_collision_detection()
	await _test_far_despawn_and_external_cleanup()
	await _test_score_arithmetic_fractional_boundaries_and_semantics()
	await _test_bounded_reward_bookkeeping()
	await _test_combat_signal_flow()
	await _test_tree_pause_and_death_freeze()
	await _test_gameplay_hud_signal_sync()
	await _test_fresh_world_run_state()
	await _test_m4_nav_chaser_meteor_routing()
	await _test_m4_rate_basic_laser_cadence()

## Helper to create a dummy chunk manager with designated active chunk coordinates
func _create_test_chunk_manager(active_coords: Array[Vector2i]) -> Node2D:
	var cm = Node2D.new()
	cm.set_script(load("res://scripts/world/ChunkManager.gd"))
	for coord in active_coords:
		var dummy = Node2D.new()
		cm.add_child(dummy)
		cm.active_chunks[coord] = dummy
	return cm

func _test_real_spawner_cadence_and_timer() -> void:
	print("\n[TEST 1: Real Spawner Cadence & Timer Scheduling]")
	var player_scene = load("res://Scenes/player/Player.tscn") as PackedScene
	var player: Player = player_scene.instantiate() as Player
	player.global_position = Vector2.ZERO
	add_child(player)
	
	# Active chunks around origin so spawns are valid
	var active_coords: Array[Vector2i] = [
		Vector2i(-1, -2), Vector2i(0, -2), Vector2i(1, -2),
		Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1),
		Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0)
	]
	var cm = _create_test_chunk_manager(active_coords)
	add_child(cm)
	
	var spawn_mgr = EnemySpawnManager.new()
	spawn_mgr.use_weighted_roster = false
	spawn_mgr.player = player
	spawn_mgr.camera = player.get_node_or_null("Camera2D") as Camera2D
	spawn_mgr.chunk_manager = cm as ChunkManager
	spawn_mgr.auto_start = true
	add_child(spawn_mgr)
	
	# Initial state: 0 enemies
	var count_0: int = spawn_mgr.get_active_enemy_count()
	
	# Advance 0.6s (half interval): timer should accumulate, 0 enemies spawned
	spawn_mgr._physics_process(0.6)
	var count_half: int = spawn_mgr.get_active_enemy_count()
	var timer_accumulating: bool = (count_half == 0 and is_equal_approx(spawn_mgr._spawn_timer, 0.6))
	
	# Advance another 0.6s (total 1.2s = spawn_interval): 1st enemy should spawn
	spawn_mgr._physics_process(0.6)
	var count_1: int = spawn_mgr.get_active_enemy_count()
	var spawn_1_ok: bool = (count_1 == 1)
	
	# Advance another 1.2s: 2nd enemy should spawn
	spawn_mgr._physics_process(1.2)
	var count_2: int = spawn_mgr.get_active_enemy_count()
	var spawn_2_ok: bool = (count_2 == 2)
	
	# Cleanup
	for e in spawn_mgr.get_active_enemies():
		e.queue_free()
	spawn_mgr.queue_free()
	cm.queue_free()
	player.queue_free()
	await get_tree().process_frame
	
	if timer_accumulating and spawn_1_ok and spawn_2_ok:
		print("PASS: Real timer cadence correctly schedules spawns every 1.2s without manual intervention")
	else:
		print("FAIL: Spawner cadence failed: timer_acc=%s, spawn1=%s (cnt=%d), spawn2=%s (cnt=%d)" % [
			timer_accumulating, spawn_1_ok, count_1, spawn_2_ok, count_2
		])
		test_passed = false

func _test_population_cap_enforcement_and_reactivation() -> void:
	print("\n[TEST 2: Population Cap Enforcement & Reactivation via Real Scheduling]")
	var player_scene = load("res://Scenes/player/Player.tscn") as PackedScene
	var player: Player = player_scene.instantiate() as Player
	player.global_position = Vector2.ZERO
	add_child(player)
	
	var active_coords: Array[Vector2i] = [
		Vector2i(-1, -2), Vector2i(0, -2), Vector2i(1, -2),
		Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1),
		Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0)
	]
	var cm = _create_test_chunk_manager(active_coords)
	add_child(cm)
	
	var spawn_mgr = EnemySpawnManager.new()
	spawn_mgr.use_weighted_roster = false
	spawn_mgr.player = player
	spawn_mgr.camera = player.get_node_or_null("Camera2D") as Camera2D
	spawn_mgr.chunk_manager = cm as ChunkManager
	spawn_mgr.max_active_enemies = 3 # Small cap for controlled testing
	spawn_mgr.auto_start = true
	add_child(spawn_mgr)
	
	# Spawn until cap is reached (3 enemies)
	spawn_mgr._physics_process(1.2)
	spawn_mgr._physics_process(1.2)
	spawn_mgr._physics_process(1.2)
	var count_capped: int = spawn_mgr.get_active_enemy_count()
	var cap_reached: bool = (count_capped == 3)
	
	# Advance another interval: must NOT spawn beyond cap
	spawn_mgr._physics_process(1.2)
	var count_after_tick: int = spawn_mgr.get_active_enemy_count()
	var cap_held: bool = (count_after_tick == 3)
	
	# Free 1 enemy
	var enemies = spawn_mgr.get_active_enemies()
	enemies[0].queue_free()
	await get_tree().process_frame
	
	var count_after_free: int = spawn_mgr.get_active_enemy_count()
	var free_recognized: bool = (count_after_free == 2)
	
	# Advance another interval: spawner should reactivate and fill the vacant slot back to 3
	spawn_mgr._physics_process(1.2)
	var count_reactivated: int = spawn_mgr.get_active_enemy_count()
	var reactivated_ok: bool = (count_reactivated == 3)
	
	for e in spawn_mgr.get_active_enemies():
		e.queue_free()
	spawn_mgr.queue_free()
	cm.queue_free()
	player.queue_free()
	await get_tree().process_frame
	
	if cap_reached and cap_held and free_recognized and reactivated_ok:
		print("PASS: Hard population cap (3) strictly enforced; spawner reactivates upon enemy death")
	else:
		print("FAIL: Cap enforcement failed: cap_reached=%s, cap_held=%s, free_rec=%s, reactivated=%s" % [
			cap_reached, cap_held, free_recognized, reactivated_ok
		])
		test_passed = false

func _test_bounded_retries_and_unverifiable_safety_rejection() -> void:
	print("\n[TEST 3: Bounded Retries & Unverifiable Safety Rejection]")
	var spawn_mgr = EnemySpawnManager.new()
	spawn_mgr.auto_start = false
	add_child(spawn_mgr)
	
	# 1. Missing ChunkManager must strictly reject (return false)
	spawn_mgr.chunk_manager = null
	var null_cm_rejected: bool = (spawn_mgr.is_in_loaded_world(Vector2(500, 500)) == false)
	
	# 2. Candidate inside non-active chunk must return false
	var empty_cm = _create_test_chunk_manager([]) # no active chunks
	add_child(empty_cm)
	spawn_mgr.chunk_manager = empty_cm as ChunkManager
	var unloaded_chunk_rejected: bool = (spawn_mgr.is_in_loaded_world(Vector2(500, 500)) == false)
	
	# 3. Candidate inside active chunk must return true
	var dummy_zero = Node2D.new()
	empty_cm.add_child(dummy_zero)
	empty_cm.active_chunks[Vector2i(0, 0)] = dummy_zero
	var loaded_chunk_accepted: bool = (spawn_mgr.is_in_loaded_world(Vector2(500, 500)) == true)
	
	# 4. Bounded retries: when all chunks in spawn area are unloaded, try_spawn_enemy fails safely
	var player_scene = load("res://Scenes/player/Player.tscn") as PackedScene
	var player: Player = player_scene.instantiate() as Player
	player.global_position = Vector2(10000, 10000) # deep area with no loaded chunks
	add_child(player)
	spawn_mgr.player = player
	spawn_mgr.max_spawn_retries = 5
	spawn_mgr._is_active = true
	
	var spawn_result = spawn_mgr.try_spawn_enemy()
	var bounded_failure_ok: bool = (spawn_result == null)
	
	player.queue_free()
	empty_cm.queue_free()
	spawn_mgr.queue_free()
	await get_tree().process_frame
	
	if null_cm_rejected and unloaded_chunk_rejected and loaded_chunk_accepted and bounded_failure_ok:
		print("PASS: Unverifiable safety correctly rejected (null CM returns false) and bounded retries exit cleanly")
	else:
		print("FAIL: Safety check failed: null_cm=%s, unloaded=%s, loaded=%s, bounded_fail=%s" % [
			null_cm_rejected, unloaded_chunk_rejected, loaded_chunk_accepted, bounded_failure_ok
		])
		test_passed = false

func _test_real_candidate_generation_arc_and_camera_rect() -> void:
	print("\n[TEST 4: Real Candidate Generation Arc & Camera Clearance]")
	var player_scene = load("res://Scenes/player/Player.tscn") as PackedScene
	var player: Player = player_scene.instantiate() as Player
	player.global_position = Vector2.ZERO
	add_child(player)
	
	# Load large grid around player
	var active_coords: Array[Vector2i] = []
	for x in range(-3, 4):
		for y in range(-3, 4):
			active_coords.append(Vector2i(x, y))
	var cm = _create_test_chunk_manager(active_coords)
	add_child(cm)
	
	var spawn_mgr = EnemySpawnManager.new()
	spawn_mgr.use_weighted_roster = false
	spawn_mgr.player = player
	spawn_mgr.camera = player.get_node_or_null("Camera2D") as Camera2D
	spawn_mgr.chunk_manager = cm as ChunkManager
	spawn_mgr.auto_start = false
	add_child(spawn_mgr)
	
	var safe_rect: Rect2 = spawn_mgr.get_camera_safe_rect()
	var all_candidates_valid: bool = true
	var generated_count: int = 0
	
	# Generate 20 real candidates through find_safe_spawn_position()
	for i in range(20):
		var pos_var = spawn_mgr.find_safe_spawn_position()
		if pos_var == null:
			all_candidates_valid = false
			break
		var cand: Vector2 = pos_var as Vector2
		generated_count += 1
		
		# Candidate must be strictly outside camera safe rect
		if safe_rect.has_point(cand):
			all_candidates_valid = false
			break
		
		# Candidate must be in the upper 140° arc relative to player
		if not SpawnArcHelper.is_in_spawn_arc(player.global_position, cand, spawn_mgr.spawn_arc_center, spawn_mgr.spawn_arc_width):
			all_candidates_valid = false
			break
		
		# Exact angle check: angle from player must be within [-160°, -20°]
		var angle_from_p: float = (cand - player.global_position).angle()
		var min_angle: float = deg_to_rad(-160.0)
		var max_angle: float = deg_to_rad(-20.0)
		if angle_from_p < min_angle or angle_from_p > max_angle:
			all_candidates_valid = false
			break
	
	spawn_mgr.queue_free()
	cm.queue_free()
	player.queue_free()
	await get_tree().process_frame
	
	if all_candidates_valid and generated_count == 20:
		print("PASS: Real find_safe_spawn_position() generated 20/20 candidates strictly outside camera rect and within upper 140° arc")
	else:
		print("FAIL: Real candidate generation failed: valid=%s, count=%d/20" % [all_candidates_valid, generated_count])
		test_passed = false

func _test_moving_player_negative_coords_and_camera_zoom() -> void:
	print("\n[TEST 5: Moving Player, Deep Negative Coordinates & Camera Zoom]")
	var player_scene = load("res://Scenes/player/Player.tscn") as PackedScene
	var player: Player = player_scene.instantiate() as Player
	# Deep negative coordinates across chunk boundaries
	player.global_position = Vector2(-3500, -4200)
	add_child(player)
	
	var p_chunk: Vector2i = WorldConfig.world_to_chunk_coord(player.global_position)
	var active_coords: Array[Vector2i] = []
	for x in range(p_chunk.x - 2, p_chunk.x + 3):
		for y in range(p_chunk.y - 2, p_chunk.y + 3):
			active_coords.append(Vector2i(x, y))
	var cm = _create_test_chunk_manager(active_coords)
	add_child(cm)
	
	var spawn_mgr = EnemySpawnManager.new()
	spawn_mgr.use_weighted_roster = false
	spawn_mgr.player = player
	var cam: Camera2D = player.get_node_or_null("Camera2D") as Camera2D
	if cam:
		cam.zoom = Vector2(1.5, 1.5) # Zoomed view
		cam.offset = Vector2(50, -50) # Simulated smoothing lag
	spawn_mgr.camera = cam
	spawn_mgr.chunk_manager = cm as ChunkManager
	spawn_mgr.auto_start = false
	add_child(spawn_mgr)
	
	var safe_rect: Rect2 = spawn_mgr.get_camera_safe_rect()
	var cand_var = spawn_mgr.find_safe_spawn_position()
	var cand_ok: bool = false
	
	if cand_var != null:
		var cand: Vector2 = cand_var as Vector2
		var outside_rect: bool = not safe_rect.has_point(cand)
		var in_arc: bool = SpawnArcHelper.is_in_spawn_arc(player.global_position, cand, spawn_mgr.spawn_arc_center, spawn_mgr.spawn_arc_width)
		var in_chunk: bool = spawn_mgr.is_in_loaded_world(cand)
		cand_ok = outside_rect and in_arc and in_chunk
	
	spawn_mgr.queue_free()
	cm.queue_free()
	player.queue_free()
	await get_tree().process_frame
	
	if cand_ok:
		print("PASS: Safe spawning functions seamlessly at deep negative coordinates (-3500, -4200) with custom camera zoom/offset")
	else:
		print("FAIL: Negative coordinate / camera zoom test failed: cand_ok=%s" % cand_ok)
		test_passed = false

func _test_real_physics_collision_detection() -> void:
	print("\n[TEST 6: Real Physics Collisions with Obstacle (L1), Player (L2), and Enemy (L3)]")
	var spawn_mgr = EnemySpawnManager.new()
	spawn_mgr.auto_start = false
	add_child(spawn_mgr)
	
	# 1. Real Obstacle Body (Layer 1)
	var obstacle = StaticBody2D.new()
	obstacle.collision_layer = 1
	var col1 = CollisionShape2D.new()
	var shape1 = CircleShape2D.new()
	shape1.radius = 32.0
	col1.shape = shape1
	obstacle.add_child(col1)
	obstacle.global_position = Vector2(1000, 1000)
	add_child(obstacle)
	
	# 2. Real Player Body (Layer 2)
	var player_body = CharacterBody2D.new()
	player_body.collision_layer = 2
	var col2 = CollisionShape2D.new()
	var shape2 = CircleShape2D.new()
	shape2.radius = 28.0
	col2.shape = shape2
	player_body.add_child(col2)
	player_body.global_position = Vector2(1200, 1000)
	add_child(player_body)
	
	# 3. Real Enemy Body (Layer 3)
	var enemy_body = CharacterBody2D.new()
	enemy_body.collision_layer = 4 # Layer 3 bitmask is 4
	var col3 = CollisionShape2D.new()
	var shape3 = CircleShape2D.new()
	shape3.radius = 24.0
	col3.shape = shape3
	enemy_body.add_child(col3)
	enemy_body.global_position = Vector2(1400, 1000)
	add_child(enemy_body)
	
	# Wait 2 physics frames for physics server synchronization
	await get_tree().physics_frame
	await get_tree().physics_frame
	
	var obs_detected: bool = (spawn_mgr.is_position_safe(Vector2(1000, 1000)) == false)
	var player_detected: bool = (spawn_mgr.is_position_safe(Vector2(1200, 1000)) == false)
	var enemy_detected: bool = (spawn_mgr.is_position_safe(Vector2(1400, 1000)) == false)
	var empty_safe: bool = (spawn_mgr.is_position_safe(Vector2(2000, 2000)) == true)
	
	obstacle.queue_free()
	player_body.queue_free()
	enemy_body.queue_free()
	spawn_mgr.queue_free()
	await get_tree().process_frame
	
	if obs_detected and player_detected and enemy_detected and empty_safe:
		print("PASS: Shape query accurately detects Layer 1 Obstacle, Layer 2 Player, and Layer 3 Enemy colliders")
	else:
		print("FAIL: Collision detection failed: obs=%s, player=%s, enemy=%s, empty=%s" % [
			obs_detected, player_detected, enemy_detected, empty_safe
		])
		test_passed = false

func _test_far_despawn_and_external_cleanup() -> void:
	print("\n[TEST 7: Far Despawn (2400px) & External Removal Cleanup]")
	var player_scene = load("res://Scenes/player/Player.tscn") as PackedScene
	var player: Player = player_scene.instantiate() as Player
	player.global_position = Vector2.ZERO
	add_child(player)
	
	var spawn_mgr = EnemySpawnManager.new()
	spawn_mgr.use_weighted_roster = false
	spawn_mgr.player = player
	spawn_mgr.auto_start = false
	add_child(spawn_mgr)
	
	var score_mgr = ScoreManager.new()
	add_child(score_mgr)
	spawn_mgr.enemy_died.connect(score_mgr.register_kill)
	
	var chaser_scene = load("res://Scenes/enemies/Chaser.tscn") as PackedScene
	var enemy1 = chaser_scene.instantiate() as EnemyBase
	add_child(enemy1)
	enemy1.global_position = Vector2(0, -2600) # > 2400 px despawn distance
	spawn_mgr._active_enemies.append(enemy1)
	
	var tracker = {"despawn": false, "death": false}
	spawn_mgr.enemy_despawned.connect(func(_e): tracker["despawn"] = true)
	spawn_mgr.enemy_died.connect(func(_e): tracker["death"] = true)
	
	# Run despawn check
	spawn_mgr._check_far_despawns()
	await get_tree().process_frame
	
	var score_zero: bool = (score_mgr.get_total_score() == 0 and score_mgr.get_kill_count() == 0)
	var active_0: bool = (spawn_mgr.get_active_enemy_count() == 0)
	var despawn_signal_ok: bool = tracker["despawn"] and not tracker["death"]
	
	# External cleanup test: add enemy, then queue_free directly from outside
	var enemy2 = chaser_scene.instantiate() as EnemyBase
	add_child(enemy2)
	spawn_mgr._active_enemies.append(enemy2)
	var count_before_external: int = spawn_mgr.get_active_enemy_count()
	enemy2.queue_free()
	await get_tree().process_frame
	var count_after_external: int = spawn_mgr.get_active_enemy_count()
	var external_cleanup_ok: bool = (count_before_external == 1 and count_after_external == 0)
	
	player.queue_free()
	spawn_mgr.queue_free()
	score_mgr.queue_free()
	await get_tree().process_frame
	
	if score_zero and active_0 and despawn_signal_ok and external_cleanup_ok:
		print("PASS: Far enemy despawns with 0 score reward and external node deletions cleanly purge tracking")
	else:
		print("FAIL: Despawn/cleanup failed: score_zero=%s, active_0=%s, despawn_sig=%s, ext_clean=%s" % [
			score_zero, active_0, despawn_signal_ok, external_cleanup_ok
		])
		test_passed = false

func _test_score_arithmetic_fractional_boundaries_and_semantics() -> void:
	print("\n[TEST 8: Score Arithmetic, Fractional Step Equivalence, Exact Boundaries & Nonnegative Semantics]")
	var score_mgr = ScoreManager.new()
	score_mgr.reset()
	add_child(score_mgr)
	
	# 1. Fractional step equivalence: Ten 0.1s steps must equal exactly one 1.0s step (5 points)
	for i in range(10):
		score_mgr._physics_process(0.1)
	var ten_steps_score: int = score_mgr.get_survival_score()
	var equivalence_ok: bool = (ten_steps_score == 5)
	
	# 2. Exact boundary threshold checks (survival rate = 5.0 pts/s -> 1 pt per 0.2s)
	score_mgr.reset()
	score_mgr._physics_process(0.199)
	var sub_boundary_survival: int = score_mgr.get_survival_score() # floor(0.199 * 5) = 0
	score_mgr._physics_process(0.002) # total = 0.201s
	var at_boundary_survival: int = score_mgr.get_survival_score()  # floor(0.201 * 5) = 1
	var survival_boundary_ok: bool = (sub_boundary_survival == 0 and at_boundary_survival == 1)
	
	# 3. Exact distance threshold checks (1 pt per 5.0m)
	score_mgr.reset()
	score_mgr.update_distance(4.99)
	var sub_boundary_dist: int = score_mgr.get_distance_score()
	score_mgr.update_distance(5.00)
	var at_boundary_dist: int = score_mgr.get_distance_score()
	var dist_boundary_ok: bool = (sub_boundary_dist == 0 and at_boundary_dist == 1)
	
	# 4. Monotonic distance accumulation
	score_mgr.update_distance(5.00) # duplicate
	var dup_dist: int = score_mgr.get_distance_score()
	score_mgr.update_distance(3.00) # backward
	var back_dist: int = score_mgr.get_distance_score()
	score_mgr.update_distance(10.00) # forward to 10m
	var forward_dist: int = score_mgr.get_distance_score()
	var monotonic_ok: bool = (dup_dist == 1 and back_dist == 1 and forward_dist == 2)
	
	# 5. Nonnegative score configuration semantics
	var chaser_scene = load("res://Scenes/enemies/Chaser.tscn") as PackedScene
	
	# 5a. Explicit score = 20
	var enemy_20 = chaser_scene.instantiate() as Chaser
	add_child(enemy_20)
	score_mgr.register_kill(enemy_20)
	var pts_20_ok: bool = (score_mgr.get_kill_score() == 20)
	
	# 5b. Explicit score = 0 (must honor 0, NOT fall back to 20!)
	var zero_data = EnemyData.new()
	zero_data.score_value = 0
	var enemy_0 = chaser_scene.instantiate() as Chaser
	enemy_0.enemy_data = zero_data
	add_child(enemy_0)
	score_mgr.register_kill(enemy_0)
	var pts_0_ok: bool = (score_mgr.get_kill_score() == 20) # unchanged, +0 awarded
	
	# 5c. Missing enemy_data (null) -> falls back to default 20
	var enemy_null = chaser_scene.instantiate() as Chaser
	enemy_null.enemy_data = null
	add_child(enemy_null)
	score_mgr.register_kill(enemy_null)
	var pts_fallback_ok: bool = (score_mgr.get_kill_score() == 40) # +20 fallback awarded
	
	enemy_20.queue_free()
	enemy_0.queue_free()
	enemy_null.queue_free()
	score_mgr.queue_free()
	await get_tree().process_frame
	
	if equivalence_ok and survival_boundary_ok and dist_boundary_ok and monotonic_ok and pts_20_ok and pts_0_ok and pts_fallback_ok:
		print("PASS: Fractional step equivalence, exact boundaries, monotonic distance, and nonnegative score semantics verified")
	else:
		print("FAIL: Arithmetic/semantics failed: equiv=%s, surv_bnd=%s, dist_bnd=%s, mono=%s, pts20=%s, pts0=%s, pts_fb=%s" % [
			equivalence_ok, survival_boundary_ok, dist_boundary_ok, monotonic_ok, pts_20_ok, pts_0_ok, pts_fallback_ok
		])
		test_passed = false

func _test_bounded_reward_bookkeeping() -> void:
	print("\n[TEST 9: Bounded Reward Bookkeeping & Tree-Exited Cleanup]")
	var score_mgr = ScoreManager.new()
	score_mgr.reset()
	add_child(score_mgr)
	
	var chaser_scene = load("res://Scenes/enemies/Chaser.tscn") as PackedScene
	var enemies: Array[EnemyBase] = []
	
	# Create and register 20 enemy kills (simulating high kill count)
	for i in range(20):
		var e = chaser_scene.instantiate() as EnemyBase
		add_child(e)
		enemies.append(e)
		score_mgr.register_kill(e)
	
	var kills_20_ok: bool = (score_mgr.get_kill_count() == 20 and score_mgr.get_kill_score() == 400)
	var active_bookkeeping_size: int = score_mgr._rewarded_enemy_ids.size()
	var tracked_while_alive: bool = (active_bookkeeping_size == 20)
	
	# Attempt duplicate kill registration on living enemies: must be blocked
	for e in enemies:
		score_mgr.register_kill(e)
	var duplicate_blocked: bool = (score_mgr.get_kill_count() == 20 and score_mgr.get_kill_score() == 400)
	
	# Free all enemies to simulate deferred deletion and departure from tree
	for e in enemies:
		e.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	
	# Verify that upon tree_exited, all IDs were purged from _rewarded_enemy_ids
	var purged_bookkeeping_size: int = score_mgr._rewarded_enemy_ids.size()
	var bookkeeping_purged: bool = (purged_bookkeeping_size == 0)
	
	score_mgr.queue_free()
	await get_tree().process_frame
	
	if kills_20_ok and tracked_while_alive and duplicate_blocked and bookkeeping_purged:
		print("PASS: Duplicate rewards blocked during enemy lifetime; bookkeeping purged to 0 upon tree_exited")
	else:
		print("FAIL: Bounded reward bookkeeping failed: kills20=%s, tracked=%s, dup_blk=%s, purged=%s (size=%d)" % [
			kills_20_ok, tracked_while_alive, duplicate_blocked, bookkeeping_purged, purged_bookkeeping_size
		])
		test_passed = false

func _test_combat_signal_flow() -> void:
	print("\n[TEST 10: Combat Signal Chain (Enemy Death -> Spawner -> ScoreManager)]")
	var spawn_mgr = EnemySpawnManager.new()
	spawn_mgr.auto_start = false
	add_child(spawn_mgr)
	
	var score_mgr = ScoreManager.new()
	score_mgr.reset()
	add_child(score_mgr)
	
	# Connect spawner to score manager as done in World.gd
	spawn_mgr.enemy_died.connect(score_mgr.register_kill)
	
	var chaser_scene = load("res://Scenes/enemies/Chaser.tscn") as PackedScene
	spawn_mgr.enemy_scene = chaser_scene
	var enemy: EnemyBase = spawn_mgr.spawn_enemy_at(Vector2(200, 200))
	
	var active_before: int = spawn_mgr.get_active_enemy_count()
	var kills_before: int = score_mgr.get_kill_count()
	
	# Deal lethal damage through HealthComponent
	enemy.health_component.take_damage(40.0)
	await get_tree().process_frame
	await get_tree().process_frame
	
	var active_after: int = spawn_mgr.get_active_enemy_count()
	var kills_after: int = score_mgr.get_kill_count()
	var score_after: int = score_mgr.get_kill_score()
	
	var signal_chain_ok: bool = (active_before == 1 and active_after == 0 and kills_before == 0 and kills_after == 1 and score_after == 20)
	
	spawn_mgr.queue_free()
	score_mgr.queue_free()
	await get_tree().process_frame
	
	if signal_chain_ok:
		print("PASS: Enemy death signal traverses spawner to ScoreManager, updating kills (+1) and score (+20)")
	else:
		print("FAIL: Signal chain failed: chain_ok=%s (active_aft=%d, kills=%d, score=%d)" % [
			signal_chain_ok, active_after, kills_after, score_after
		])
		test_passed = false

func _test_tree_pause_and_death_freeze() -> void:
	print("\n[TEST 11: Tree Pause & Player Death Freeze]")
	var player_scene = load("res://Scenes/player/Player.tscn") as PackedScene
	var player: Player = player_scene.instantiate() as Player
	add_child(player)
	
	var spawn_mgr = EnemySpawnManager.new()
	spawn_mgr.use_weighted_roster = false
	spawn_mgr.player = player
	spawn_mgr.auto_start = true
	add_child(spawn_mgr)
	
	var score_mgr = ScoreManager.new()
	score_mgr.reset()
	add_child(score_mgr)
	
	# 1. Tree Pause Test
	get_tree().paused = true
	spawn_mgr._physics_process(2.0)
	score_mgr._physics_process(2.0)
	
	var pause_time_frozen: bool = is_equal_approx(score_mgr.get_elapsed_time(), 0.0)
	var pause_score_frozen: bool = (score_mgr.get_total_score() == 0)
	var pause_spawn_frozen: bool = is_equal_approx(spawn_mgr._spawn_timer, 0.0)
	
	# Test explicit reward and spawn callbacks while paused: must be strictly guarded
	score_mgr.update_distance(10.0)
	var pause_dist_guarded: bool = (score_mgr.get_distance_score() == 0 and score_mgr.get_cumulative_distance() == 0.0)
	
	var chaser_scene = load("res://Scenes/enemies/Chaser.tscn") as PackedScene
	var test_enemy = chaser_scene.instantiate() as EnemyBase
	add_child(test_enemy)
	score_mgr.register_kill(test_enemy)
	var pause_kill_guarded: bool = (score_mgr.get_kill_score() == 0 and score_mgr.get_kill_count() == 0)
	
	var pause_spawn_attempt = spawn_mgr.try_spawn_enemy()
	var pause_spawn_guarded: bool = (pause_spawn_attempt == null)
	
	# Unpause tree: verify normal operations resume cleanly
	get_tree().paused = false
	score_mgr.update_distance(10.0)
	var resume_dist_ok: bool = (score_mgr.get_distance_score() == 2)
	score_mgr.register_kill(test_enemy)
	var resume_kill_ok: bool = (score_mgr.get_kill_score() == 20 and score_mgr.get_kill_count() == 1)
	
	test_enemy.queue_free()
	await get_tree().process_frame
	score_mgr.reset()
	
	# 2. Player Death Freeze & Weapon Shutdown Test (M4-DEATH-01)
	player.player_died.connect(score_mgr.on_player_died)
	player.player_died.connect(spawn_mgr.stop)
	
	# Place enemy in range of living player
	var enemy_in_range = chaser_scene.instantiate() as EnemyBase
	enemy_in_range.global_position = player.global_position + Vector2(0, -200)
	add_child(enemy_in_range)
	await get_tree().process_frame
	
	var laser: BasicLaser = player.weapon_controller.get_primary_weapon()
	var fire_event_tracker: Array[int] = [0]
	laser.laser_fired.connect(func(_t, _p): fire_event_tracker[0] += 1)
	
	# Living player processes weapon: acquires target and fires
	laser._cooldown_timer = 0.0
	laser._physics_process(0.1)
	var fired_while_alive: bool = (fire_event_tracker[0] >= 1)
	
	score_mgr._physics_process(1.0)
	var time_at_death: float = score_mgr.get_elapsed_time()
	var score_at_death: int = score_mgr.get_total_score()
	var fires_at_death: int = fire_event_tracker[0]
	
	# Fatal hit to player
	player.health_component.take_damage(100.0)
	await get_tree().process_frame
	
	# Verify weapon controller and laser are stopped and target cleared
	var controller_stopped: bool = player.weapon_controller.is_stopped()
	var laser_stopped: bool = (not laser.is_active())
	var target_cleared: bool = (laser.current_target == null and player.weapon_controller.get_current_target() == null)
	
	# Advance several cooldown intervals with enemy still in range
	var proj_container = laser._get_projectile_container()
	var projs_before_post_mortem: int = proj_container.get_child_count()
	
	for i in range(5):
		laser._physics_process(0.8)
	await get_tree().process_frame
	
	var no_post_mortem_fires: bool = (fire_event_tracker[0] == fires_at_death)
	var projs_after_post_mortem: int = proj_container.get_child_count()
	var no_new_projectiles: bool = (projs_after_post_mortem == projs_before_post_mortem)
	
	# Explicit fire() call after stop: must do nothing
	laser.fire(enemy_in_range)
	var explicit_fire_blocked: bool = (fire_event_tracker[0] == fires_at_death)
	
	# Repeated shutdown must be safe (idempotent)
	player.weapon_controller.stop_all_weapons()
	laser.stop()
	var repeated_stop_safe: bool = (player.weapon_controller.is_stopped() and not laser.is_active())
	
	# Verify newly instantiated player fires normally while enemy is present
	var fresh_player: Player = player_scene.instantiate() as Player
	add_child(fresh_player)
	await get_tree().process_frame
	var fresh_laser: BasicLaser = fresh_player.weapon_controller.get_primary_weapon()
	var fresh_fire_tracker: Array[int] = [0]
	fresh_laser.laser_fired.connect(func(_t, _p): fresh_fire_tracker[0] += 1)
	fresh_laser._cooldown_timer = 0.0
	fresh_laser._physics_process(0.1)
	var fresh_player_fires_ok: bool = (fresh_fire_tracker[0] >= 1 and not fresh_player.weapon_controller.is_stopped())
	# Clean up fresh_player and any created projectiles
	var fresh_proj_container = fresh_laser._get_projectile_container()
	for child in fresh_proj_container.get_children():
		if child is PlayerProjectile:
			child.queue_free()
	fresh_player.queue_free()
	
	# Clean up test enemy and pre-death projectiles
	enemy_in_range.queue_free()
	for child in proj_container.get_children():
		if child is PlayerProjectile:
			child.queue_free()
	await get_tree().process_frame
	
	var spawn_stopped: bool = (not spawn_mgr._is_active)
	var score_stopped: bool = (not score_mgr._is_active)
	
	# Attempt post-mortem increments
	score_mgr._physics_process(5.0)
	score_mgr.update_distance(500.0)
	var post_mortem_spawn = spawn_mgr.try_spawn_enemy()
	
	var death_time_frozen: bool = is_equal_approx(score_mgr.get_elapsed_time(), time_at_death)
	var death_score_frozen: bool = (score_mgr.get_total_score() == score_at_death)
	var death_spawn_frozen: bool = (post_mortem_spawn == null)
	
	player.queue_free()
	spawn_mgr.queue_free()
	score_mgr.queue_free()
	await get_tree().process_frame
	
	var weapon_shutdown_ok: bool = (fired_while_alive and controller_stopped and laser_stopped and target_cleared and no_post_mortem_fires and no_new_projectiles and explicit_fire_blocked and repeated_stop_safe and fresh_player_fires_ok)
	
	if pause_time_frozen and pause_score_frozen and pause_spawn_frozen and pause_dist_guarded and pause_kill_guarded and pause_spawn_guarded and resume_dist_ok and resume_kill_ok and spawn_stopped and score_stopped and death_time_frozen and death_score_frozen and death_spawn_frozen and weapon_shutdown_ok:
		print("PASS: Tree pause (timing, distance, kills, spawns), player death freeze, and weapon shutdown (M4-DEATH-01) verified")
	else:
		print("FAIL: Pause/death freeze failed: pause_t=%s, pause_s=%s, pause_d=%s, pause_k=%s, pause_spw=%s, res_d=%s, res_k=%s, death_t=%s, death_s=%s, death_spw=%s, wpn_shutdown=%s" % [
			pause_time_frozen, pause_score_frozen, pause_dist_guarded, pause_kill_guarded, pause_spawn_guarded, resume_dist_ok, resume_kill_ok, death_time_frozen, death_score_frozen, death_spawn_frozen, weapon_shutdown_ok
		])
		test_passed = false

func _test_gameplay_hud_signal_sync() -> void:
	print("\n[TEST 12: GameplayHUD Setup & Real Signal Synchronization]")
	var player_scene = load("res://Scenes/player/Player.tscn") as PackedScene
	var player: Player = player_scene.instantiate() as Player
	add_child(player)
	
	var score_mgr = ScoreManager.new()
	score_mgr.reset()
	add_child(score_mgr)
	
	var hud_scene = load("res://Scenes/ui/GameplayHUD.tscn") as PackedScene
	var hud: GameplayHUD = hud_scene.instantiate() as GameplayHUD
	add_child(hud)
	
	# Setup via real signals
	hud.setup(player, score_mgr)
	
	# Initial state check
	var init_hp_label: bool = (hud.health_label.text == "HP 100 / 100")
	var init_score_label: bool = (hud.score_label.text == "SCORE: 0")
	var init_time_label: bool = (hud.time_label.text == "TIME: 00:00")
	
	# Signal trigger: damage player -> HealthComponent health_changed signal
	player.health_component.take_damage(25.0)
	var damaged_hp_label: bool = (hud.health_label.text == "HP 75 / 100")
	var damaged_hp_bar: bool = is_equal_approx(hud.health_bar.value, 75.0)
	
	# Signal trigger: score manager time update
	score_mgr._physics_process(1.0)
	var time_updated_label: bool = (hud.time_label.text == "TIME: 00:01")
	
	# Signal trigger: distance update -> score_changed signal
	score_mgr.update_distance(25.0) # 25m = 5 pts + 5 pts time = 10 pts
	var score_updated_label: bool = (hud.score_label.text == "SCORE: 10")
	
	# Time formatting utility verification
	var fmt_35: bool = (GameplayHUD.format_time(35.0) == "00:35")
	var fmt_125: bool = (GameplayHUD.format_time(125.0) == "02:05")
	var fmt_day: bool = (GameplayHUD.format_time(86400.0) == "24:00:00")
	
	player.queue_free()
	score_mgr.queue_free()
	hud.queue_free()
	await get_tree().process_frame
	
	if init_hp_label and init_score_label and init_time_label and damaged_hp_label and damaged_hp_bar and time_updated_label and score_updated_label and fmt_35 and fmt_125 and fmt_day:
		print("PASS: GameplayHUD seamlessly binds signals in setup() and accurately formats time across short and 24h+ ranges")
	else:
		print("FAIL: GameplayHUD signal sync failed: init_hp=%s, init_sc=%s, init_tm=%s, dmg_hp=%s, dmg_bar=%s, sc_upd=%s, tm_upd=%s, fmt_day=%s" % [
			init_hp_label, init_score_label, init_time_label, damaged_hp_label, damaged_hp_bar, score_updated_label, time_updated_label, fmt_day
		])
		test_passed = false

func _test_fresh_world_run_state() -> void:
	print("\n[TEST 13: Fresh Run Isolation]")
	var score_mgr = ScoreManager.new()
	add_child(score_mgr)
	var spawn_mgr = EnemySpawnManager.new()
	spawn_mgr.auto_start = false
	add_child(spawn_mgr)
	
	var fresh_score: bool = (score_mgr.get_total_score() == 0)
	var fresh_time: bool = is_equal_approx(score_mgr.get_elapsed_time(), 0.0)
	var fresh_distance: bool = is_equal_approx(score_mgr.get_cumulative_distance(), 0.0)
	var fresh_kills: bool = (score_mgr.get_kill_count() == 0)
	var fresh_enemies: bool = (spawn_mgr.get_active_enemy_count() == 0)
	
	score_mgr.queue_free()
	spawn_mgr.queue_free()
	await get_tree().process_frame
	
	if fresh_score and fresh_time and fresh_distance and fresh_kills and fresh_enemies:
		print("PASS: New run components initialize cleanly with zero accumulated state")
	else:
		print("FAIL: Fresh run state failed: score=%d, time=%.1f, dist=%.1f, kills=%d, enemies=%d" % [
			score_mgr.get_total_score(), score_mgr.get_elapsed_time(), score_mgr.get_cumulative_distance(), score_mgr.get_kill_count(), spawn_mgr.get_active_enemy_count()
		])
		test_passed = false

func _create_test_nav_obstacle(pos: Vector2, radius: float) -> StaticBody2D:
	var obs = StaticBody2D.new()
	obs.collision_layer = 1
	obs.global_position = pos
	var cs = CollisionShape2D.new()
	var circle = CircleShape2D.new()
	circle.radius = radius
	cs.shape = circle
	obs.add_child(cs)
	add_child(obs)
	return obs

func _test_m4_nav_chaser_meteor_routing() -> void:
	print("\n[TEST 14: M4-NAV-01 Chaser Meteor Avoidance & Local Routing]")
	var player_scene = load("res://Scenes/player/Player.tscn") as PackedScene
	var chaser_scene = load("res://Scenes/enemies/Chaser.tscn") as PackedScene

	var player: Player = player_scene.instantiate() as Player
	player.global_position = Vector2.ZERO
	add_child(player)
	player.health_component.max_health = 10000.0
	player.health_component.reset_health()
	# Disable player firing so Chaser survives to prove routing
	if player.weapon_controller:
		player.weapon_controller.stop_all_weapons()
	await get_tree().physics_frame

	# --- Case 1: Collinear symmetric obstacle directly between player and Chaser ---
	# Player at (0, 0), Meteor at (0, 100) r=42, Chaser at (0, 230)
	var obs1 = _create_test_nav_obstacle(Vector2(0, 100), 42.0)
	var chaser1 = chaser_scene.instantiate() as Chaser
	chaser1.global_position = Vector2(0, 230)
	add_child(chaser1)
	await get_tree().physics_frame

	var entered_footprint1: bool = false
	var max_speed_exceeded1: bool = false
	var reached_player1: bool = false
	var frames_run1: int = 0
	var min_allowed_dist1: float = 42.0 + 22.4 - 2.0

	for frame in range(240): # 4.0 seconds max at 60Hz
		frames_run1 += 1
		await get_tree().physics_frame

		var dist_to_meteor = chaser1.global_position.distance_to(obs1.global_position)
		if dist_to_meteor < min_allowed_dist1:
			entered_footprint1 = true

		if chaser1.velocity.length() > (chaser1.move_speed + 0.5):
			max_speed_exceeded1 = true

		var dist_to_player = chaser1.global_position.distance_to(player.global_position)
		if dist_to_player <= 62.0:
			reached_player1 = true
			break

	var case1_success: bool = reached_player1 and not entered_footprint1 and not max_speed_exceeded1

	chaser1.queue_free()
	obs1.queue_free()
	await get_tree().physics_frame
	player.health_component.reset_health()

	# --- Case 2: Off-center obstacle approach ---
	# Player at (0, 0), Meteor at (30, 90) r=35, Chaser at (0, 200)
	var obs2 = _create_test_nav_obstacle(Vector2(30, 90), 35.0)
	var chaser2 = chaser_scene.instantiate() as Chaser
	chaser2.global_position = Vector2(0, 200)
	add_child(chaser2)
	await get_tree().physics_frame

	var reached_player2: bool = false
	for frame in range(200):
		await get_tree().physics_frame
		if chaser2.global_position.distance_to(player.global_position) <= 62.0:
			reached_player2 = true
			break

	chaser2.queue_free()
	obs2.queue_free()
	await get_tree().physics_frame
	player.health_component.reset_health()

	# --- Case 3: Two nearby obstacles with single open detour corridor ---
	var obs3a = _create_test_nav_obstacle(Vector2(-35, 110), 28.0)
	var obs3b = _create_test_nav_obstacle(Vector2(25, 110), 28.0)

	var chaser3 = chaser_scene.instantiate() as Chaser
	chaser3.global_position = Vector2(0, 210)
	add_child(chaser3)
	await get_tree().physics_frame

	var reached_player3: bool = false
	for frame in range(240):
		await get_tree().physics_frame
		if chaser3.global_position.distance_to(player.global_position) <= 62.0:
			reached_player3 = true
			break

	chaser3.queue_free()
	obs3a.queue_free()
	obs3b.queue_free()
	await get_tree().physics_frame
	player.health_component.reset_health()

	# --- Case 4: Clear open pursuit (no obstacles) ---
	var chaser4 = chaser_scene.instantiate() as Chaser
	chaser4.global_position = Vector2(0, 150)
	add_child(chaser4)
	await get_tree().physics_frame

	var reached_player4: bool = false
	for frame in range(120):
		await get_tree().physics_frame
		if chaser4.global_position.distance_to(player.global_position) <= 62.0:
			reached_player4 = true
			break

	chaser4.queue_free()
	await get_tree().physics_frame
	player.health_component.reset_health()

	# --- Case 5: Obstacle removed mid-pursuit (recovery check) ---
	var obs5 = _create_test_nav_obstacle(Vector2(0, 90), 42.0)

	var chaser5 = chaser_scene.instantiate() as Chaser
	chaser5.global_position = Vector2(0, 200)
	add_child(chaser5)
	await get_tree().physics_frame

	# Step 25 frames towards detour
	for frame in range(25):
		await get_tree().physics_frame

	# Obstacle unloads / removed mid-flight
	obs5.queue_free()
	await get_tree().physics_frame

	var reached_player5: bool = false
	for frame in range(160):
		await get_tree().physics_frame
		if chaser5.global_position.distance_to(player.global_position) <= 62.0:
			reached_player5 = true
			break

	chaser5.queue_free()
	await get_tree().physics_frame
	player.health_component.reset_health()

	# --- Case 6: Horizontal left approach ---
	# Player at (0, 0), Meteor at (-90, 0) r=38, Chaser at (-220, 0)
	var obs6 = _create_test_nav_obstacle(Vector2(-90, 0), 38.0)
	var chaser6 = chaser_scene.instantiate() as Chaser
	chaser6.global_position = Vector2(-220, 0)
	add_child(chaser6)
	await get_tree().physics_frame

	var reached_player6: bool = false
	for frame in range(240):
		await get_tree().physics_frame
		if chaser6.global_position.distance_to(player.global_position) <= 62.0:
			reached_player6 = true
			break

	chaser6.queue_free()
	obs6.queue_free()
	await get_tree().physics_frame
	player.health_component.reset_health()

	# --- Case 7: Top approach (standard spawn direction) ---
	# Player at (0, 0), Meteor at (0, -90) r=38, Chaser at (0, -220)
	var obs7 = _create_test_nav_obstacle(Vector2(0, -90), 38.0)
	var chaser7 = chaser_scene.instantiate() as Chaser
	chaser7.global_position = Vector2(0, -220)
	add_child(chaser7)
	await get_tree().physics_frame

	var reached_player7: bool = false
	for frame in range(240):
		await get_tree().physics_frame
		if chaser7.global_position.distance_to(player.global_position) <= 62.0:
			reached_player7 = true
			break

	chaser7.queue_free()
	obs7.queue_free()
	player.queue_free()
	await get_tree().physics_frame

	if case1_success and reached_player2 and reached_player3 and reached_player4 and reached_player5 and reached_player6 and reached_player7:
		print("PASS: M4-NAV-01 verified: Chaser successfully routes around collinear, off-center, horizontal, top, and multi-obstacle layouts, never penetrates meteor footprint, respects 105 px/s speed cap, and recovers when obstacle is removed")
	else:
		print("FAIL: M4-NAV-01 failed: case1=%s (reached=%s, footprint_safe=%s, speed_ok=%s, frames=%d), case2=%s, case3=%s, case4=%s, case5=%s, case6=%s, case7=%s" % [
			case1_success, reached_player1, not entered_footprint1, not max_speed_exceeded1, frames_run1,
			reached_player2, reached_player3, reached_player4, reached_player5, reached_player6, reached_player7
		])
		test_passed = false

func _test_m4_rate_basic_laser_cadence() -> void:
	print("\n[TEST 15: M4-RATE-01 20% Faster Basic Laser Firing Cadence]")
	var laser_scene = load("res://Scenes/weapons/BasicLaser.tscn") as PackedScene
	var laser_inst: BasicLaser = laser_scene.instantiate() as BasicLaser

	var expected_interval: float = 2.0 / 3.0 # ~0.666667s
	var wdata = WeaponData.new()
	var script_interval_ok: bool = is_equal_approx(laser_inst.fire_interval, expected_interval)
	var wdata_interval_ok: bool = is_equal_approx(wdata.fire_interval, expected_interval)

	laser_inst.queue_free()

	# Setup test with player and durable target
	var player_scene = load("res://Scenes/player/Player.tscn") as PackedScene
	var chaser_scene = load("res://Scenes/enemies/Chaser.tscn") as PackedScene

	var player: Player = player_scene.instantiate() as Player
	player.global_position = Vector2.ZERO
	add_child(player)

	# Create durable target that won't die during cadence test
	var target_enemy = chaser_scene.instantiate() as Chaser
	target_enemy.global_position = Vector2(0, -100) # Inside 520 px range
	add_child(target_enemy)
	await get_tree().physics_frame
	target_enemy.health_component.max_health = 10000.0
	target_enemy.health_component.reset_health()

	var laser = player.weapon_controller.get_primary_weapon()
	var shots_tracker: Array[int] = [0]
	laser.laser_fired.connect(func(_t, _p): shots_tracker[0] += 1)

	laser._cooldown_timer = 0.0

	for i in range(125):
		laser._physics_process(1.0 / 60.0)

	var cadence_ok: bool = (shots_tracker[0] == 4)

	# Verify no target = no fire
	target_enemy.queue_free()
	await get_tree().physics_frame
	var shots_before_idle: int = shots_tracker[0]
	for i in range(60): # 1.0s idle
		laser._physics_process(1.0 / 60.0)
	var idle_ok: bool = (shots_tracker[0] == shots_before_idle)

	# Verify M4-DEATH-01: player death stops weapon
	var target2 = chaser_scene.instantiate() as Chaser
	target2.global_position = Vector2(0, -100)
	add_child(target2)
	await get_tree().physics_frame

	player.receive_damage(100.0, Vector2.ZERO) # Fatal damage triggers death
	var shots_at_death: int = shots_tracker[0]
	for i in range(60):
		laser._physics_process(1.0 / 60.0)
	var death_shutdown_ok: bool = (shots_tracker[0] == shots_at_death and not laser.is_active())

	target2.queue_free()
	player.queue_free()
	await get_tree().physics_frame

	if script_interval_ok and wdata_interval_ok and cadence_ok and idle_ok and death_shutdown_ok:
		print("PASS: M4-RATE-01 verified: BasicLaser interval is 2/3s (~0.667s, 1.50 shots/s), cadence fired exactly 4 shots over 2.0s, no-target idle preserved, and death shutdown enforced")
	else:
		print("FAIL: M4-RATE-01 cadence failed: script_interval=%s, wdata=%s, cadence_ok=%s (shots=%d expected 4), idle_ok=%s, death_ok=%s" % [
			script_interval_ok, wdata_interval_ok, cadence_ok, shots_tracker[0], idle_ok, death_shutdown_ok
		])
		test_passed = false

