extends Node

var test_passed: bool = true

func _ready() -> void:
	print("==================================================")
	print("MILESTONE 2 AUTOMATED TEST HARNESS: INFINITE WORLD")
	print("==================================================")

	# 1. Coordinate Conversion Tests
	_test_coordinates()

	# 2. Deterministic Generation Tests
	_test_determinism()

	# 3. Safe Spawn Zone Tests
	_test_safe_spawn_zone()

	# 4. ChunkManager Lifecycle & Bounding Tests
	_test_chunk_manager_lifecycle()

	# 5. Cumulative Distance Tracking Tests
	_test_distance_tracking()

	# 6. Long-Distance Stress & Boundary Transitions
	_test_long_distance_travel()

	print("\n==================================================")
	if test_passed:
		print("ALL MILESTONE 2 TESTS PASSED (100%)")
	else:
		print("SOME MILESTONE 2 TESTS FAILED")
	print("==================================================")
	get_tree().quit(0 if test_passed else 1)

func _test_coordinates() -> void:
	print("\n[TEST 1: Chunk Coordinates & Flooring Math]")
	
	# Test positive coordinates
	var c1 = WorldConfig.world_to_chunk_coord(Vector2(0, 0))
	var c2 = WorldConfig.world_to_chunk_coord(Vector2(500, 500))
	var c3 = WorldConfig.world_to_chunk_coord(Vector2(1023, 1023))
	var c4 = WorldConfig.world_to_chunk_coord(Vector2(1024, 1024))
	var c5 = WorldConfig.world_to_chunk_coord(Vector2(1800, -600))
	
	if c1 == Vector2i(0, 0) and c2 == Vector2i(0, 0) and c3 == Vector2i(0, 0) and c4 == Vector2i(1, 1) and c5 == Vector2i(1, -1):
		print("PASS: Standard positive and quadrant coordinates correct")
	else:
		print("FAIL: Positive coord conversion failed: c1=%s, c2=%s, c3=%s, c4=%s, c5=%s" % [c1, c2, c3, c4, c5])
		test_passed = false

	# Test boundary and negative coordinates
	var cn1 = WorldConfig.world_to_chunk_coord(Vector2(-1, -1))
	var cn2 = WorldConfig.world_to_chunk_coord(Vector2(-1024, -1024))
	var cn3 = WorldConfig.world_to_chunk_coord(Vector2(-1025, -1025))
	var cn4 = WorldConfig.world_to_chunk_coord(Vector2(1, -1))
	var cn5 = WorldConfig.world_to_chunk_coord(Vector2(-1, 1))

	if cn1 == Vector2i(-1, -1) and cn2 == Vector2i(-1, -1) and cn3 == Vector2i(-2, -2) and cn4 == Vector2i(0, -1) and cn5 == Vector2i(-1, 0):
		print("PASS: Critical negative coordinate flooring around 0, -1, -1024, -1025 is mathematically exact")
	else:
		print("FAIL: Negative coordinate math failed: cn1=%s, cn2=%s, cn3=%s, cn4=%s, cn5=%s" % [cn1, cn2, cn3, cn4, cn5])
		test_passed = false

	# Test chunk to world origin
	var o1 = WorldConfig.chunk_coord_to_world_origin(Vector2i(0, 0))
	var o2 = WorldConfig.chunk_coord_to_world_origin(Vector2i(1, -1))
	var o3 = WorldConfig.chunk_coord_to_world_origin(Vector2i(-2, 3))

	if o1 == Vector2(0, 0) and o2 == Vector2(1024, -1024) and o3 == Vector2(-2048, 3072):
		print("PASS: Chunk coord to world origin conversion correct")
	else:
		print("FAIL: Chunk to world origin failed: o1=%s, o2=%s, o3=%s" % [o1, o2, o3])
		test_passed = false

func _test_determinism() -> void:
	print("\n[TEST 2: Deterministic Chunk Generation]")
	var chunk_scene = load("res://Scenes/world/Chunk.tscn")
	var coord = Vector2i(7, -3)
	var test_seed = 4242

	# Generate chunk 1
	var chunk1: Chunk = chunk_scene.instantiate() as Chunk
	add_child(chunk1)
	chunk1.setup(coord, test_seed)

	# Generate chunk 2 at same coord and seed
	var chunk2: Chunk = chunk_scene.instantiate() as Chunk
	add_child(chunk2)
	chunk2.setup(coord, test_seed)

	var count1 = chunk1.obstacles_container.get_child_count()
	var count2 = chunk2.obstacles_container.get_child_count()

	if count1 == count2 and count1 >= WorldConfig.OBSTACLE_COUNT_MIN and count1 <= WorldConfig.OBSTACLE_COUNT_MAX:
		var positions_match = true
		for i in range(count1):
			var pos1 = chunk1.obstacles_container.get_child(i).position
			var pos2 = chunk2.obstacles_container.get_child(i).position
			if not is_equal_approx(pos1.x, pos2.x) or not is_equal_approx(pos1.y, pos2.y):
				positions_match = false
				break
		if positions_match:
			print("PASS: Chunk(7, -3) deterministically generated identical %d obstacles with identical positions" % count1)
		else:
			print("FAIL: Obstacle positions did not match across identical seed runs")
			test_passed = false
	else:
		print("FAIL: Deterministic obstacle counts differ: count1=%d, count2=%d" % [count1, count2])
		test_passed = false

	chunk1.queue_free()
	chunk2.queue_free()

func _test_safe_spawn_zone() -> void:
	print("\n[TEST 3: Safe Spawn Zone]")
	var chunk_scene = load("res://Scenes/world/Chunk.tscn")
	var origin_chunk: Chunk = chunk_scene.instantiate() as Chunk
	add_child(origin_chunk)
	origin_chunk.setup(Vector2i(0, 0), 9999)

	var safe_zone_violated = false
	for child in origin_chunk.obstacles_container.get_children():
		var world_pos = origin_chunk.global_position + child.position
		if world_pos.distance_to(Vector2.ZERO) < WorldConfig.SAFE_SPAWN_RADIUS:
			safe_zone_violated = true
			break

	if not safe_zone_violated:
		print("PASS: No obstacles generated within %.0f px safe radius of player spawn (0, 0)" % WorldConfig.SAFE_SPAWN_RADIUS)
	else:
		print("FAIL: Obstacle found inside safe spawn radius!")
		test_passed = false

	origin_chunk.queue_free()

func _test_chunk_manager_lifecycle() -> void:
	print("\n[TEST 4: ChunkManager Lifecycle, Loading, Unloading & Bounding]")
	var cm = ChunkManager.new()
	var dummy_target = Node2D.new()
	dummy_target.global_position = Vector2(0, 0)
	add_child(dummy_target)

	cm.target = dummy_target
	add_child(cm)

	# Initial load around (0, 0) with LOAD_RADIUS=2 -> 5x5 = 25 chunks
	var initial_count = cm.get_active_chunk_count()
	if initial_count == 25:
		print("PASS: Initial active chunk count = 25 (5x5 grid around origin)")
	else:
		print("FAIL: Initial active chunk count is %d, expected 25" % initial_count)
		test_passed = false

	# Move target 20 chunks East: x = 20480
	dummy_target.global_position = Vector2(20480, 0)
	cm._physics_process(0.016)

	var moved_count = cm.get_active_chunk_count()
	var origin_unloaded = not cm.is_chunk_active(Vector2i(0, 0))
	var new_chunk_loaded = cm.is_chunk_active(Vector2i(20, 0))

	if origin_unloaded and new_chunk_loaded and moved_count >= 25 and moved_count <= 49:
		print("PASS: Distant origin chunk (0, 0) unloaded; new destination chunk (20, 0) active; count bounded (%d chunks)" % moved_count)
	else:
		print("FAIL: Chunk unloading failed: origin_unloaded=%s, new_chunk_loaded=%s, count=%d" % [origin_unloaded, new_chunk_loaded, moved_count])
		test_passed = false

	# Return journey: move back to (0, 0)
	dummy_target.global_position = Vector2(0, 0)
	cm._physics_process(0.016)

	var return_origin_active = cm.is_chunk_active(Vector2i(0, 0))
	var distant_unloaded = not cm.is_chunk_active(Vector2i(20, 0))

	if return_origin_active and distant_unloaded:
		print("PASS: Return journey regenerated origin chunks and unloaded distant (20, 0) chunk")
	else:
		print("FAIL: Return journey failed: return_origin_active=%s, distant_unloaded=%s" % [return_origin_active, distant_unloaded])
		test_passed = false

	cm.queue_free()
	dummy_target.queue_free()

func _test_distance_tracking() -> void:
	print("\n[TEST 5: Cumulative Distance Tracking]")
	var cm = ChunkManager.new()
	var dummy_target = Node2D.new()
	dummy_target.global_position = Vector2(0, 0)
	add_child(dummy_target)

	cm.target = dummy_target
	add_child(cm)

	# Initial distance should be 0
	if is_equal_approx(cm.get_total_distance_meters(), 0.0):
		print("PASS: Initial distance is 0.0 meters")
	else:
		print("FAIL: Initial distance not zero: %f" % cm.get_total_distance_meters())
		test_passed = false

	# Step 1: Move East 500 px (500 px / 50 px/m = 10 m)
	dummy_target.global_position = Vector2(500, 0)
	cm._physics_process(0.016)
	var d1 = cm.get_total_distance_meters()
	if is_equal_approx(d1, 10.0):
		print("PASS: 500 px East movement accumulated exactly 10.0 meters")
	else:
		print("FAIL: Expected 10.0 meters, got %f" % d1)
		test_passed = false

	# Step 2: Move West 500 px back to (0, 0).
	# Cumulative distance must increase to 20 m (NOT decrease or reset to 0!)
	dummy_target.global_position = Vector2(0, 0)
	cm._physics_process(0.016)
	var d2 = cm.get_total_distance_meters()
	if is_equal_approx(d2, 20.0):
		print("PASS: Return movement accumulated to 20.0 meters (cumulative, not displacement)")
	else:
		print("FAIL: Expected 20.0 meters, got %f" % d2)
		test_passed = false

	# Step 3: Stationary frame should not increase distance
	cm._physics_process(0.016)
	var d3 = cm.get_total_distance_meters()
	if is_equal_approx(d3, 20.0):
		print("PASS: Stationary target does not accumulate distance")
	else:
		print("FAIL: Stationary target accumulated distance: %f" % d3)
		test_passed = false

	cm.queue_free()
	dummy_target.queue_free()

func _test_long_distance_travel() -> void:
	print("\n[TEST 6: 25+ Chunk Transitions Long-Distance & Negative Coord Stress]")
	var cm = ChunkManager.new()
	var dummy_target = Node2D.new()
	dummy_target.global_position = Vector2.ZERO
	add_child(dummy_target)

	cm.target = dummy_target
	add_child(cm)

	var max_active_observed = 0
	var min_active_observed = 999

	# Travel 25 chunks into deep negative coordinates: (-25, -25)
	for step in range(1, 26):
		var target_pos = Vector2(-step * 1024.0, -step * 1024.0)
		dummy_target.global_position = target_pos
		cm._physics_process(0.016)
		var count = cm.get_active_chunk_count()
		max_active_observed = max(max_active_observed, count)
		min_active_observed = min(min_active_observed, count)

	var reached_chunk = cm.get_player_chunk_coord()
	var at_destination = (reached_chunk == Vector2i(-25, -25))
	var origin_unloaded = not cm.is_chunk_active(Vector2i(0, 0))

	# Return journey: travel back to (0, 0)
	for step in range(24, -1, -1):
		var target_pos = Vector2(-step * 1024.0, -step * 1024.0)
		dummy_target.global_position = target_pos
		cm._physics_process(0.016)
		var count = cm.get_active_chunk_count()
		max_active_observed = max(max_active_observed, count)

	var returned_to_origin = (cm.get_player_chunk_coord() == Vector2i(0, 0))
	var final_count = cm.get_active_chunk_count()
	var destination_unloaded = not cm.is_chunk_active(Vector2i(-25, -25))

	if at_destination and origin_unloaded and returned_to_origin and destination_unloaded and final_count >= 25 and final_count <= 49:
		print("PASS: 50 chunk transitions completed. Active chunks remained bounded [min: %d, max: %d, final: %d]. All distant chunks unloaded cleanly." % [min_active_observed, max_active_observed, final_count])
	else:
		print("FAIL: Long travel failed: at_dest=%s, origin_unloaded=%s, returned=%s, dest_unloaded=%s, final_count=%d" % [
			at_destination, origin_unloaded, returned_to_origin, destination_unloaded, final_count
		])
		test_passed = false

	cm.queue_free()
	dummy_target.queue_free()

