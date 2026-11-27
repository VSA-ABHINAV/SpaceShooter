## TestM3.gd
## Automated test suite for Milestone 3: Combat (Chaser + Basic Laser + Projectile).
extends Node

var test_passed: bool = true

func _ready() -> void:
	print("==================================================")
	print("MILESTONE 3 AUTOMATED TEST HARNESS: COMBAT & CHASER")
	print("==================================================")

	# 1. Target Selection (Nearest in range)
	_test_nearest_targeting()

	# 2. Weapon Range Boundary Test
	_test_weapon_range()

	# 3. Damage & Two-Hit Death Test
	_test_enemy_damage_and_death()

	# 4. Dead Target Cleanup & Next Target Acquisition
	_test_target_switching_on_death()

	# 5. Projectile Range & Lifetime Cleanup
	_test_projectile_cleanup()

	# 6. Player Contact Damage Integration
	_test_contact_damage()

	# 7. Speed Relationship (Player faster than Chaser)
	_test_speed_relationship()

	# 8. 140° Upper Spawn Arc Helper
	_test_spawn_arc_helper()

	# 9. Player Target Facing Orientation
	_test_player_target_facing()

	# 10. Chaser Scale & Collision Footprint
	_test_chaser_scale_and_colliders()

	print("\n==================================================")
	if test_passed:
		print("ALL MILESTONE 3 TESTS PASSED (100%)")
	else:
		print("SOME MILESTONE 3 TESTS FAILED")
	print("==================================================")
	get_tree().quit(0 if test_passed else 1)

func _test_nearest_targeting() -> void:
	print("\n[TEST 1: Nearest Target Selection]")
	var chaser_scene = load("res://Scenes/enemies/Chaser.tscn") as PackedScene
	
	# Create 3 enemies at varying distances from (0, 0)
	var e_a: Chaser = chaser_scene.instantiate() as Chaser
	e_a.position = Vector2(300, 0) # 300 px
	e_a.name = "Enemy_A"
	add_child(e_a)
	
	var e_b: Chaser = chaser_scene.instantiate() as Chaser
	e_b.position = Vector2(0, 150) # 150 px (NEAREST)
	e_b.name = "Enemy_B"
	add_child(e_b)
	
	var e_c: Chaser = chaser_scene.instantiate() as Chaser
	e_c.position = Vector2(400, 0) # 400 px
	e_c.name = "Enemy_C"
	add_child(e_c)

	var target = TargetingSystem.find_nearest_target(get_tree(), Vector2.ZERO, 520.0)
	if target == e_b:
		print("PASS: Enemy B (150 px) selected over Enemy A (300 px) and Enemy C (400 px)")
	else:
		print("FAIL: Expected Enemy B, got %s" % (target.name if target else "null"))
		test_passed = false

	e_a.remove_from_group("enemies")
	e_b.remove_from_group("enemies")
	e_c.remove_from_group("enemies")
	e_a.queue_free()
	e_b.queue_free()
	e_c.queue_free()

func _test_weapon_range() -> void:
	print("\n[TEST 2: Weapon Range Boundary Exclusion]")
	var chaser_scene = load("res://Scenes/enemies/Chaser.tscn") as PackedScene
	
	var e_far: Chaser = chaser_scene.instantiate() as Chaser
	e_far.position = Vector2(550, 0) # 550 px (OUTSIDE 520 px range)
	e_far.name = "Enemy_Far"
	add_child(e_far)

	var target = TargetingSystem.find_nearest_target(get_tree(), Vector2.ZERO, 520.0)
	if target == null:
		print("PASS: Enemy at 550 px properly ignored when weapon range is 520 px")
	else:
		print("FAIL: Enemy outside range was targeted: %s" % target.name)
		test_passed = false

	e_far.remove_from_group("enemies")
	e_far.queue_free()

func _test_enemy_damage_and_death() -> void:
	print("\n[TEST 3: Damage Application & Two-Hit Death]")
	var chaser_scene = load("res://Scenes/enemies/Chaser.tscn") as PackedScene
	var chaser: Chaser = chaser_scene.instantiate() as Chaser
	add_child(chaser)

	var death_event = {"emitted": false}
	chaser.enemy_died.connect(func(_enemy): death_event["emitted"] = true)

	var initial_hp = chaser.health_component.current_health
	if initial_hp == 40.0:
		print("PASS: Initial Chaser health is 40.0 HP")
	else:
		print("FAIL: Expected 40.0 HP, got %f" % initial_hp)
		test_passed = false

	# Hit 1: 20 damage -> 20 HP
	chaser.take_damage(20.0)
	var hp_after_hit1 = chaser.health_component.current_health
	if hp_after_hit1 == 20.0 and not death_event["emitted"] and chaser.is_alive():
		print("PASS: Hit 1 dealt 20 damage, health reduced to 20.0 HP, enemy still alive")
	else:
		print("FAIL: Hit 1 failed: hp=%f, death_emitted=%s" % [hp_after_hit1, death_event["emitted"]])
		test_passed = false

	# Hit 2: 20 damage -> 0 HP + death
	chaser.take_damage(20.0)
	var hp_after_hit2 = chaser.health_component.current_health
	if hp_after_hit2 == 0.0 and death_event["emitted"] and not chaser.is_alive():
		print("PASS: Hit 2 dealt 20 damage, health reduced to 0.0 HP, enemy_died emitted once, marked dead")
	else:
		print("FAIL: Hit 2 failed: hp=%f, death_emitted=%s" % [hp_after_hit2, death_event["emitted"]])
		test_passed = false

func _test_target_switching_on_death() -> void:
	print("\n[TEST 4: Dead Target Reference Clearing & Next Target Switch]")
	var chaser_scene = load("res://Scenes/enemies/Chaser.tscn") as PackedScene
	
	var e1: Chaser = chaser_scene.instantiate() as Chaser
	e1.position = Vector2(200, 0)
	e1.name = "Target1"
	add_child(e1)
	
	var e2: Chaser = chaser_scene.instantiate() as Chaser
	e2.position = Vector2(350, 0)
	e2.name = "Target2"
	add_child(e2)

	var initial_target = TargetingSystem.find_nearest_target(get_tree(), Vector2.ZERO, 520.0)
	if initial_target == e1:
		print("PASS: Target1 (200 px) initially acquired over Target2 (350 px)")
	else:
		print("FAIL: Expected e1 as initial target, got %s" % (initial_target.name if initial_target else "null"))
		test_passed = false

	# Kill e1 (2 hits = 40 damage)
	e1.take_damage(40.0)

	# Query next target
	var next_target = TargetingSystem.find_nearest_target(get_tree(), Vector2.ZERO, 520.0)
	if next_target == e2:
		print("PASS: Dead Target1 ignored, targeting seamlessly switched to Target2 (350 px)")
	else:
		print("FAIL: Target switch failed: expected e2, got %s" % (next_target.name if next_target else "null"))
		test_passed = false

	e2.remove_from_group("enemies")
	e2.queue_free()

func _test_projectile_cleanup() -> void:
	print("\n[TEST 5: Projectile Range & Despawn]")
	var proj_scene = load("res://Scenes/projectiles/PlayerProjectile.tscn") as PackedScene
	var proj: PlayerProjectile = proj_scene.instantiate() as PlayerProjectile
	add_child(proj)
	
	# Setup with speed 700, range 100
	proj.setup(Vector2.RIGHT, 700.0, 20.0, 100.0)
	proj.global_position = Vector2.ZERO
	
	# Advance physics by 0.1s -> moved 70 px (< 100 px) -> still alive
	proj._physics_process(0.1)
	var alive_midway = is_instance_valid(proj) and not proj.is_queued_for_deletion()
	
	# Advance physics by another 0.1s -> total moved 140 px (> 100 px) -> queue_free called
	proj._physics_process(0.1)
	var freed_at_max_range = proj.is_queued_for_deletion()

	if alive_midway and freed_at_max_range:
		print("PASS: Projectile survived within range and called queue_free() upon exceeding max range")
	else:
		print("FAIL: Projectile cleanup failed: alive_midway=%s, freed_at_max_range=%s" % [alive_midway, freed_at_max_range])
		test_passed = false
	
	if is_instance_valid(proj) and not proj.is_queued_for_deletion():
		proj.queue_free()

func _test_contact_damage() -> void:
	print("\n[TEST 6: Player Contact Damage & Invulnerability Integration]")
	var player_scene = load("res://Scenes/player/Player.tscn") as PackedScene
	var chaser_scene = load("res://Scenes/enemies/Chaser.tscn") as PackedScene
	
	var player: Player = player_scene.instantiate() as Player
	add_child(player)
	player.global_position = Vector2.ZERO
	
	var chaser: Chaser = chaser_scene.instantiate() as Chaser
	add_child(chaser)
	chaser.global_position = Vector2.ZERO

	# Simulate contact trigger
	chaser._on_contact_area_body_entered(player)
	var hp_after_contact = player.health_component.current_health
	var invuln_active = player._is_invulnerable

	# Immediate secondary contact should be blocked by invulnerability
	chaser._on_contact_area_body_entered(player)
	var hp_blocked = player.health_component.current_health

	if hp_after_contact == 90.0 and invuln_active and hp_blocked == 90.0:
		print("PASS: Chaser dealt 10 contact damage (HP 100 -> 90), activated invulnerability, and blocked second rapid contact")
	else:
		print("FAIL: Contact damage failed: hp=%f, invuln=%s, hp_blocked=%f" % [hp_after_contact, invuln_active, hp_blocked])
		test_passed = false

	player.queue_free()
	chaser.queue_free()

func _test_speed_relationship() -> void:
	print("\n[TEST 7: Speed Relationship (Player vs Chaser)]")
	var player_scene = load("res://Scenes/player/Player.tscn") as PackedScene
	var chaser_scene = load("res://Scenes/enemies/Chaser.tscn") as PackedScene
	
	var player: Player = player_scene.instantiate() as Player
	var chaser: Chaser = chaser_scene.instantiate() as Chaser

	var p_speed: float = player.move_speed
	var c_speed: float = chaser.move_speed

	if p_speed > c_speed and c_speed >= 90.0 and c_speed <= 120.0 and p_speed >= 250.0:
		print("PASS: Player speed (%.0f px/s) > Chaser speed (%.0f px/s). Player can escape pursuit." % [p_speed, c_speed])
	else:
		print("FAIL: Invalid speed relationship: player=%.0f, chaser=%.0f" % [p_speed, c_speed])
		test_passed = false

	player.queue_free()
	chaser.queue_free()

func _test_spawn_arc_helper() -> void:
	print("\n[TEST 8: 140° Upper Spawn Arc Helper]")
	# 1. Verify center is straight UP (-PI/2) and width is 140 deg
	var center_ok: bool = is_equal_approx(SpawnArcHelper.DEFAULT_ARC_CENTER, -PI / 2.0)
	var width_ok: bool = is_equal_approx(SpawnArcHelper.DEFAULT_ARC_WIDTH, deg_to_rad(140.0))
	
	# 2. Test boundary angles
	var left_pos: Vector2 = SpawnArcHelper.get_arc_position(Vector2.ZERO, -1.0, 500.0)
	var right_pos: Vector2 = SpawnArcHelper.get_arc_position(Vector2.ZERO, 1.0, 500.0)
	var center_pos: Vector2 = SpawnArcHelper.get_arc_position(Vector2.ZERO, 0.0, 500.0)
	
	var in_arc_left: bool = SpawnArcHelper.is_in_spawn_arc(Vector2.ZERO, left_pos)
	var in_arc_right: bool = SpawnArcHelper.is_in_spawn_arc(Vector2.ZERO, right_pos)
	var in_arc_center: bool = SpawnArcHelper.is_in_spawn_arc(Vector2.ZERO, center_pos)
	
	# Point directly DOWN (0, 500) must NOT be in spawn arc
	var down_pos: Vector2 = Vector2(0, 500)
	var out_arc_down: bool = not SpawnArcHelper.is_in_spawn_arc(Vector2.ZERO, down_pos)
	
	# 3. Test 50 randomized samples
	var all_samples_valid: bool = true
	for i in range(50):
		var p: Vector2 = SpawnArcHelper.get_random_spawn_position(Vector2.ZERO)
		var d: float = p.length()
		var in_arc: bool = SpawnArcHelper.is_in_spawn_arc(Vector2.ZERO, p)
		var dist_ok: bool = d >= (SpawnArcHelper.DEFAULT_MIN_DISTANCE - 0.01) and d <= (SpawnArcHelper.DEFAULT_MAX_DISTANCE + 0.01)
		if not in_arc or not dist_ok:
			all_samples_valid = false
			break
	
	if center_ok and width_ok and in_arc_left and in_arc_right and in_arc_center and out_arc_down and all_samples_valid:
		print("PASS: 140° upper spawn sector math verified (center=-PI/2, width=140°, all random samples inside arc and distance range)")
	else:
		print("FAIL: Spawn arc helper check failed: center=%s width=%s left=%s right=%s center_in=%s down_out=%s samples=%s" % [
			center_ok, width_ok, in_arc_left, in_arc_right, in_arc_center, out_arc_down, all_samples_valid
		])
		test_passed = false

func _test_player_target_facing() -> void:
	print("\n[TEST 9: Player Target Facing Orientation]")
	var player_scene = load("res://Scenes/player/Player.tscn") as PackedScene
	var chaser_scene = load("res://Scenes/enemies/Chaser.tscn") as PackedScene
	
	var player: Player = player_scene.instantiate() as Player
	add_child(player)
	player.global_position = Vector2.ZERO
	
	var chaser_up: Chaser = chaser_scene.instantiate() as Chaser
	chaser_up.position = Vector2(0, -300) # Directly UP
	add_child(chaser_up)
	
	# Process physics to allow weapon controller and target update
	player.weapon_controller.basic_laser._physics_process(0.016)
	player._physics_process(0.016)
	
	# Target is UP (0, -1). angle = -PI/2. Desired rotation = (-PI/2) + PI/2 = 0 radians.
	var facing_up: bool = absf(player.visual.rotation) < 0.05
	
	# Move chaser to the right (300, 0). angle = 0. Desired rotation = 0 + PI/2 = PI/2 radians.
	chaser_up.position = Vector2(300, 0)
	player.weapon_controller.basic_laser._physics_process(0.016)
	player._physics_process(0.016)
	var facing_right: bool = absf(player.visual.rotation - (PI / 2.0)) < 0.05
	
	# Now move chaser outside targeting range (e.g., 600 px > 520 px)
	chaser_up.position = Vector2(600, 0)
	player.weapon_controller.basic_laser._physics_process(0.016)
	player._physics_process(0.016)
	var returned_out_of_range: bool = absf(player.visual.rotation) < 0.05

	# Move chaser back in range (300 px) -> should resume target facing (PI/2)
	chaser_up.position = Vector2(300, 0)
	player.weapon_controller.basic_laser._physics_process(0.016)
	player._physics_process(0.016)
	var resumed_facing: bool = absf(player.visual.rotation - (PI / 2.0)) < 0.05

	# Now free the chaser (no target available)
	chaser_up.remove_from_group("enemies")
	chaser_up.queue_free()
	
	player.weapon_controller.basic_laser._physics_process(0.016)
	player._physics_process(0.016)
	
	# With no target, ship must return to upward facing (0 radians)
	var returned_to_forward: bool = absf(player.visual.rotation) < 0.05
	
	# Two-enemy visual target switching test:
	# Enemy 1 is at (0, -200) (closer, UP -> rotation = 0)
	# Enemy 2 is at (250, 0) (further, RIGHT -> rotation = PI/2)
	# When Enemy 1 is killed, verify player visual rotates to face Enemy 2 (PI/2)
	var e1: Chaser = chaser_scene.instantiate() as Chaser
	e1.position = Vector2(0, -200)
	add_child(e1)
	var e2: Chaser = chaser_scene.instantiate() as Chaser
	e2.position = Vector2(250, 0)
	add_child(e2)
	player.weapon_controller.basic_laser._physics_process(0.016)
	player._physics_process(0.016)
	var switch_e1_facing: bool = absf(player.visual.rotation) < 0.05
	e1.take_damage(40.0) # kill e1
	player.weapon_controller.basic_laser._physics_process(0.016)
	player._physics_process(0.016)
	var switch_e2_facing: bool = absf(player.visual.rotation - (PI / 2.0)) < 0.05
	var two_enemy_switch_ok: bool = switch_e1_facing and switch_e2_facing
	e2.remove_from_group("enemies")
	e2.queue_free()
	
	# Movement without target: simulate input sideways/backward
	player.weapon_controller.basic_laser._physics_process(0.016)
	player.input_override = Vector2(-1.0, 1.0)
	player._use_input_override = true
	player._physics_process(0.016)
	var idle_move_facing_up: bool = absf(player.visual.rotation) < 0.05
	var idle_move_responsive: bool = player.velocity.length() > 200.0
	player._use_input_override = false
	player.input_override = Vector2.ZERO

	# Test smooth rotation policy (rotation_speed > 0.0)
	player.rotation_speed = 5.0
	var chaser_smooth: Chaser = chaser_scene.instantiate() as Chaser
	chaser_smooth.position = Vector2(300, 0) # Desired: PI/2 (~1.57 rad)
	add_child(chaser_smooth)
	player.weapon_controller.basic_laser._physics_process(0.016)
	player._physics_process(0.1) # should rotate toward PI/2 by 0.5 rad (0.0 -> ~0.5)
	var smooth_targeting: bool = player.visual.rotation > 0.1 and player.visual.rotation < 1.0
	chaser_smooth.remove_from_group("enemies")
	chaser_smooth.queue_free()
	player.weapon_controller.basic_laser._physics_process(0.016)
	player._physics_process(0.1) # should rotate back toward 0.0
	var smooth_return: bool = player.visual.rotation < 0.4
	
	if facing_up and facing_right and returned_out_of_range and resumed_facing and returned_to_forward and two_enemy_switch_ok and idle_move_facing_up and idle_move_responsive and smooth_targeting and smooth_return:
		print("PASS: Player visual accurately rotates to face target (UP=0 rad, RIGHT=PI/2 rad), switches target visually on death, returns forward when out of range, resumes when in range, stays forward during diagonal movement, and supports smooth rotation")
	else:
		print("FAIL: Facing failed: facing_up=%s, facing_right=%s, returned_out_of_range=%s, resumed_facing=%s, returned_to_forward=%s, two_enemy_switch=%s, idle_move_facing=%s, idle_move_resp=%s, smooth_tgt=%s, smooth_ret=%s" % [
			facing_up, facing_right, returned_out_of_range, resumed_facing, returned_to_forward, two_enemy_switch_ok, idle_move_facing_up, idle_move_responsive, smooth_targeting, smooth_return
		])
		test_passed = false
	
	player.queue_free()

func _test_chaser_scale_and_colliders() -> void:
	print("\n[TEST 10: Chaser Scale & Collision Footprint]")
	var chaser_scene = load("res://Scenes/enemies/Chaser.tscn") as PackedScene
	var chaser: Chaser = chaser_scene.instantiate() as Chaser
	add_child(chaser)
	
	# Verify visual scale is 0.7 (30% reduction)
	var visual_scale_ok: bool = chaser.visual.scale.is_equal_approx(Vector2(0.7, 0.7))
	
	# Verify collision shape radius is 22.4 (32 * 0.7)
	var body_col = chaser.get_node("CollisionShape2D") as CollisionShape2D
	var body_radius_ok: bool = is_equal_approx(body_col.shape.radius, 22.4)
	
	# Verify contact area shape radius is 23.8 (34 * 0.7)
	var contact_col = chaser.get_node("ContactArea/CollisionShape2D") as CollisionShape2D
	var contact_radius_ok: bool = is_equal_approx(contact_col.shape.radius, 23.8)
	
	# Verify stats remain unchanged
	var hp_ok: bool = chaser.health_component.max_health == 40.0
	var speed_ok: bool = chaser.move_speed == 105.0
	var contact_dmg_ok: bool = chaser.contact_damage == 10.0
	
	if visual_scale_ok and body_radius_ok and contact_radius_ok and hp_ok and speed_ok and contact_dmg_ok:
		print("PASS: Chaser visual reduced 30% to 0.7 scale, colliders sized to 22.4 & 23.8 px, stats unchanged (40 HP, 105 px/s, 10 dmg)")
	else:
		print("FAIL: Chaser scale/collider check failed: scale=%s, body_r=%s, contact_r=%s, hp=%s, speed=%s, dmg=%s" % [
			visual_scale_ok, body_radius_ok, contact_radius_ok, hp_ok, speed_ok, contact_dmg_ok
		])
		test_passed = false
	
	chaser.queue_free()

