extends Node

var test_passed: bool = true

func _ready() -> void:
	print("==================================================")
	print("MILESTONE 1 RUNTIME TEST HARNESS")
	print("==================================================")

	# 1. Test HealthComponent
	_test_health_component()

	# 2. Test Player
	_test_player()

	# 3. Test Movement & Input
	_test_movement_and_input()

	print("\n==================================================")
	if test_passed:
		print("ALL MILESTONE 1 LOGIC & INTEGRATION TESTS PASSED (100%)")
	else:
		print("SOME TESTS FAILED")
	print("==================================================")
	get_tree().quit(0 if test_passed else 1)

func _test_health_component() -> void:
	print("\n[TEST: HealthComponent]")
	var hc = HealthComponent.new()
	hc.max_health = 100.0
	hc.reset_health()

	if hc.current_health != 100.0:
		print("FAIL: Initial health is %f, expected 100" % hc.current_health)
		test_passed = false
	else:
		print("PASS: Initial health = 100.0")

	var state = {"damaged": 0.0, "healed": 0.0, "died_count": 0}
	hc.damaged.connect(func(amt): state["damaged"] = amt)
	hc.healed.connect(func(amt): state["healed"] = amt)
	hc.died.connect(func(): state["died_count"] += 1)

	hc.take_damage(15.0)
	if hc.current_health == 85.0 and state["damaged"] == 15.0:
		print("PASS: 15 damage reduced HP from 100 to 85, damaged signal fired")
	else:
		print("FAIL: Damage failed. HP: %f" % hc.current_health)
		test_passed = false

	hc.heal(30.0)
	if hc.current_health == 100.0 and state["healed"] == 15.0:
		print("PASS: Healing clamped at max_health (100), healed actual amount = 15")
	else:
		print("FAIL: Healing failed. HP: %f" % hc.current_health)
		test_passed = false

	hc.take_damage(200.0)
	if hc.current_health == 0.0 and state["died_count"] == 1:
		print("PASS: Over-damage clamped at 0.0, died signal fired exactly once")
	else:
		print("FAIL: Over-damage failed. HP: %f, died_count: %d" % [hc.current_health, state["died_count"]])
		test_passed = false

	hc.take_damage(50.0)
	if state["died_count"] == 1 and hc.current_health == 0.0:
		print("PASS: Damage to dead entity ignored, died signal not re-emitted")
	else:
		print("FAIL: Dead entity re-emitted died signal")
		test_passed = false

	hc.free()

func _test_player() -> void:
	print("\n[TEST: Player Scene & Logic]")
	var player_scene = load("res://Scenes/player/Player.tscn")
	var player: Player = player_scene.instantiate()
	add_child(player)

	# Verify nodes
	if not player.has_node("HealthComponent") or not player.has_node("CollisionShape2D") or not player.has_node("Camera2D") or not player.has_node("InvulnerabilityTimer"):
		print("FAIL: Missing expected child nodes in Player")
		test_passed = false
	else:
		print("PASS: Player node hierarchy complete")

	# Diagonal normalization test
	player.input_override = Vector2(1, 1)
	player._use_input_override = true
	var input_vec = player._get_input_direction()
	if is_equal_approx(input_vec.length(), 1.0):
		print("PASS: Diagonal input vector length normalized to 1.0 (actual: %f)" % input_vec.length())
	else:
		print("FAIL: Diagonal vector length is %f" % input_vec.length())
		test_passed = false

	# Single axis test
	player.input_override = Vector2(1, 0)
	input_vec = player._get_input_direction()
	if is_equal_approx(input_vec.length(), 1.0):
		print("PASS: Single axis vector length is 1.0")
	else:
		print("FAIL: Single axis length is %f" % input_vec.length())
		test_passed = false

	# Damage & invulnerability
	print("\n[TEST: Damage, Invulnerability & Knockback]")
	player.global_position = Vector2.ZERO
	var hazard_pos = Vector2(50, 0)
	player.receive_damage(15.0, hazard_pos)

	if player.health_component.current_health == 85.0:
		print("PASS: Player received 15 damage, HP is 85/100")
	else:
		print("FAIL: Player HP is %f, expected 85" % player.health_component.current_health)
		test_passed = false

	if player._is_invulnerable:
		print("PASS: Player is in invulnerable state")
	else:
		print("FAIL: Player not invulnerable after taking damage")
		test_passed = false

	if player._knockback_velocity.x < 0.0:
		print("PASS: Knockback velocity pushes player away from hazard: %s" % player._knockback_velocity)
	else:
		print("FAIL: Knockback velocity in wrong direction: %s" % player._knockback_velocity)
		test_passed = false

	# Rapid hit during invulnerability
	player.receive_damage(15.0, hazard_pos)
	if player.health_component.current_health == 85.0:
		print("PASS: Rapid subsequent damage blocked by invulnerability")
	else:
		print("FAIL: Damage was applied during invulnerability! HP: %f" % player.health_component.current_health)
		test_passed = false

	# End invulnerability
	player._invuln_timer.stop()
	player._on_invuln_timer_timeout()
	if not player._is_invulnerable:
		print("PASS: Invulnerability timer timeout resets invulnerable flag")
	else:
		print("FAIL: Invulnerable flag remained true after timeout")
		test_passed = false

	# Death handling
	print("\n[TEST: Death Event Handling]")
	var player_death = [0]
	player.player_died.connect(func(): player_death[0] += 1)

	player.receive_damage(100.0, hazard_pos)
	if player.health_component.current_health == 0.0 and player._is_dead and player_death[0] == 1:
		print("PASS: Fatal hit reduced HP to 0, player marked dead, player_died emitted once")
	else:
		print("FAIL: Death state error. HP: %f, dead: %s, died_count: %d" % [player.health_component.current_health, player._is_dead, player_death[0]])
		test_passed = false

	# Secondary fatal hit
	player.receive_damage(50.0, hazard_pos)
	if player_death[0] == 1:
		print("PASS: Secondary damage while dead does not re-emit death signal")
	else:
		print("FAIL: Secondary damage re-emitted death signal! Count: %d" % player_death[0])
		test_passed = false

	player.queue_free()

func _test_movement_and_input() -> void:
	print("\n[TEST: Movement & Input Direction]")
	var player_scene = load("res://Scenes/player/Player.tscn")
	var player: Player = player_scene.instantiate()
	add_child(player)

	player._use_input_override = true

	# Up
	player.input_override = Vector2.UP
	if player._get_input_direction() == Vector2.UP:
		print("PASS: Vector2.UP direction mapped correctly")
	else:
		print("FAIL: UP direction incorrect")
		test_passed = false

	# Down
	player.input_override = Vector2.DOWN
	if player._get_input_direction() == Vector2.DOWN:
		print("PASS: Vector2.DOWN direction mapped correctly")
	else:
		print("FAIL: DOWN direction incorrect")
		test_passed = false

	# Left
	player.input_override = Vector2.LEFT
	if player._get_input_direction() == Vector2.LEFT:
		print("PASS: Vector2.LEFT direction mapped correctly")
	else:
		print("FAIL: LEFT direction incorrect")
		test_passed = false

	# Right
	player.input_override = Vector2.RIGHT
	if player._get_input_direction() == Vector2.RIGHT:
		print("PASS: Vector2.RIGHT direction mapped correctly")
	else:
		print("FAIL: RIGHT direction incorrect")
		test_passed = false

	# Velocity test during movement
	player.input_override = Vector2.RIGHT
	player._physics_process(0.016)
	if is_equal_approx(player.velocity.x, player.move_speed) and is_equal_approx(player.velocity.y, 0.0):
		print("PASS: Velocity equals move_speed in direction of input (speed = %f)" % player.move_speed)
	else:
		print("FAIL: Velocity mismatch: %s" % player.velocity)
		test_passed = false

	# Stop upon input release
	player.input_override = Vector2.ZERO
	player._physics_process(0.016)
	if player.velocity == Vector2.ZERO:
		print("PASS: Velocity returns to ZERO when input released")
	else:
		print("FAIL: Velocity not zero when input released: %s" % player.velocity)
		test_passed = false

	player.queue_free()
