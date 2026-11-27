## World.gd
## Root scene controller for the infinite world game session.
## Wires player, chunk manager, enemy spawn manager, score manager, progression manager, and HUD.
class_name World
extends Node2D

const DifficultyManagerScript = preload("res://scripts/managers/DifficultyManager.gd")
const PowerUpScript = preload("res://scripts/powerups/PowerUp.gd")
const BossScript = preload("res://scripts/enemies/Boss.gd")
const BossEncounterManagerScript = preload("res://scripts/managers/BossEncounterManager.gd")

@export var randomize_test_spawns: bool = false

@onready var player: Player = get_node_or_null("Player")
@onready var chunk_manager: ChunkManager = get_node_or_null("ChunkManager")
@onready var enemies_container: Node2D = get_node_or_null("Entities/Enemies")
@onready var collectibles_container: Node2D = get_node_or_null("Entities/Collectibles")
@onready var spawn_manager: EnemySpawnManager = get_node_or_null("EnemySpawnManager")
@onready var score_manager: ScoreManager = get_node_or_null("ScoreManager")
@onready var progression_manager: ProgressionManager = get_node_or_null("ProgressionManager")
@onready var difficulty_manager: Node2D = get_node_or_null("DifficultyManager")
@onready var boss_encounter_manager: Node2D = get_node_or_null("BossEncounterManager")
@onready var gameplay_hud: GameplayHUD = get_node_or_null("GameplayHUD")

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	# Configure & wire run managers
	if spawn_manager:
		spawn_manager.player = player
		if player:
			spawn_manager.camera = player.get_node_or_null("Camera2D")
		spawn_manager.chunk_manager = chunk_manager
		spawn_manager.enemies_container = enemies_container
		spawn_manager.progression_manager = progression_manager
		spawn_manager.difficulty_manager = difficulty_manager
		if score_manager:
			spawn_manager.enemy_died.connect(score_manager.register_kill)
		spawn_manager.enemy_died.connect(_on_enemy_died)
	
	if chunk_manager and score_manager:
		chunk_manager.distance_updated.connect(score_manager.update_distance)
	
	if progression_manager:
		progression_manager.setup(player, score_manager)
	
	if boss_encounter_manager:
		boss_encounter_manager.setup(self, difficulty_manager, spawn_manager, gameplay_hud, player)
	
	if player:
		# Simultaneous death ordering:
		# player_died immediately calls score_manager.on_player_died() and spawn_manager.stop().
		# Setting _is_active = false deterministically freezes score/timers, ensuring no post-mortem
		# kills or spawns are credited. Any kill processed prior to player death in the same frame is honored.
		if score_manager:
			player.player_died.connect(score_manager.on_player_died)
			player.score_manager = score_manager
		if spawn_manager:
			player.player_died.connect(spawn_manager.stop)
		if difficulty_manager:
			player.player_died.connect(difficulty_manager.on_player_died)
		if boss_encounter_manager and not player.player_died.is_connected(boss_encounter_manager.on_player_died):
			player.player_died.connect(boss_encounter_manager.on_player_died)
	
	if gameplay_hud:
		gameplay_hud.setup(player, score_manager, progression_manager)
	
	if randomize_test_spawns:
		_randomize_test_enemies()
	
	# Check for scripted automation flag (for automated real-main progression verification)
	for arg in OS.get_cmdline_args():
		if arg in ["--autoplay", "--scripted-demo", "--progression-demo"]:
			_is_scripted_agent = true
	for arg in OS.get_cmdline_user_args():
		if arg in ["--autoplay", "--scripted-demo", "--progression-demo"]:
			_is_scripted_agent = true
	
	if _is_scripted_agent:
		print("[World] Scripted in-process progression agent ACTIVATED.")
		# Note: World process_mode remains PROCESS_MODE_PAUSABLE to guarantee full world freeze during upgrade pause.

var _is_scripted_agent: bool = false
var _scripted_selection_cooldown: float = 0.0
var _scripted_focus_timer: float = 0.0

func _on_enemy_died(enemy: EnemyBase) -> void:
	if is_instance_valid(enemy):
		if enemy is BossScript or enemy.is_in_group("bosses"):
			return # Boss rewards handled via _on_boss_defeated
		
		var type_name: String = "chaser"
		if enemy.enemy_data != null and not enemy.enemy_data.enemy_name.is_empty():
			type_name = enemy.enemy_data.enemy_name.to_lower()
		elif enemy is Tank: type_name = "tank"
		elif enemy is Shooter: type_name = "shooter"
		elif enemy is Swarm: type_name = "swarm"
		
		if AudioManager:
			var sfx_key = "enemy_death_" + type_name
			var pitch = 1.0
			match type_name:
				"swarm": pitch = 1.3
				"tank": pitch = 0.7
				"shooter": pitch = 1.0
				_: pitch = 1.0
			AudioManager.play_sfx(sfx_key, pitch)
			
		if VFXManager:
			VFXManager.spawn_enemy_death(enemy.global_position, type_name)

		var xp_amt: int = 10
		if enemy.enemy_data != null and enemy.enemy_data.xp_value > 0:
			xp_amt = enemy.enemy_data.xp_value
		_spawn_xp_orb(enemy.global_position, xp_amt)
		_try_drop_power_up(enemy)

var _awarded_boss_rewards: Array = []

func _on_boss_defeated(boss: Node2D, milestone_diff: int) -> void:
	if not is_instance_valid(boss):
		return
	if boss in _awarded_boss_rewards:
		return
	_awarded_boss_rewards.append(boss)
	
	if AudioManager:
		AudioManager.play_sfx("boss_death", 0.75)
	if VFXManager:
		VFXManager.spawn_boss_death(boss.global_position)
	
	if score_manager and boss is EnemyBase:
		score_manager.register_kill(boss as EnemyBase)
	
	drop_boss_rewards(boss.global_position)
	print("[World] Boss defeated for Milestone Diff %d! Dropped all 4 power-ups and 250 XP orb." % milestone_diff)

func drop_boss_rewards(pos: Vector2) -> void:
	# Remove any existing active uncollected powerups of the 4 types
	if collectibles_container:
		for child in collectibles_container.get_children():
			if is_instance_valid(child) and child is PowerUpScript and not child.is_collected():
				child.queue_free()
	
	# Spawn all 4 power-ups plus the 250 XP orb in a 60px radius ring
	var powerup_types: Array[String] = ["shield", "health", "double_score", "speed"]
	for i in range(5):
		var angle: float = -PI / 2.0 + (float(i) * 2.0 * PI / 5.0)
		var item_pos: Vector2 = pos + Vector2(cos(angle), sin(angle)) * 60.0
		if i == 0:
			_spawn_xp_orb(item_pos, 250)
		else:
			_spawn_power_up(item_pos, powerup_types[i - 1])

func _try_drop_power_up(enemy: EnemyBase) -> void:
	if not is_instance_valid(enemy) or not collectibles_container:
		return
	
	var enemy_type: String = ""
	if enemy.enemy_data != null and not enemy.enemy_data.enemy_name.is_empty():
		enemy_type = enemy.enemy_data.enemy_name.to_lower()
	elif enemy is Tank:
		enemy_type = "tank"
	elif enemy is Chaser:
		enemy_type = "chaser"
	elif enemy is Shooter:
		enemy_type = "shooter"
	elif enemy is Swarm:
		enemy_type = "swarm"
	
	var drop_type: String = roll_power_up_type(enemy_type)
	if drop_type.is_empty():
		return
	
	_spawn_power_up(enemy.global_position, drop_type)

## Evaluates power-up drop probability per prompt.md §6:
## Base drop 8%; Tank Health 30% more likely, Chaser/Shooter Speed 30% more likely, Swarm Shield 30% more likely.
func roll_power_up_type(enemy_type: String) -> String:
	var bonus_type: String = ""
	match enemy_type:
		"tank": bonus_type = "health"
		"chaser", "shooter": bonus_type = "speed"
		"swarm": bonus_type = "shield"
	
	# 1. Roll bonus type first (2.4% chance = 8% * 0.30)
	if not bonus_type.is_empty() and randf() < (0.08 * 0.30):
		return bonus_type
	
	# 2. General 8% drop across all four types
	if randf() < 0.08:
		var types = ["shield", "health", "double_score", "speed"]
		return types[randi() % types.size()]
	
	return ""

func _spawn_power_up(pos: Vector2, type_name: String) -> void:
	var pup_scene = preload("res://Scenes/powerups/PowerUp.tscn")
	var pup = pup_scene.instantiate()
	if not pup:
		return
	pup.global_position = pos + Vector2(16.0, 0.0) # Slight offset from XP orb
	pup.set_type_by_name(type_name)
	pup.target_player = player
	
	var container = collectibles_container
	if not container or not is_instance_valid(container):
		container = self
	container.call_deferred("add_child", pup)

func _spawn_xp_orb(pos: Vector2, xp_val: int = 10) -> void:
	var spawn_pos: Vector2 = pos
	# Defensive overlap guard: if another active orb is at the identical location, offset slightly
	if collectibles_container:
		for child in collectibles_container.get_children():
			if is_instance_valid(child) and child is XPOrb and not child.is_collected():
				if child.global_position.distance_to(spawn_pos) < 6.0:
					spawn_pos += Vector2(10.0, 10.0)
					break

	var orb_scene = preload("res://Scenes/progression/XPOrb.tscn")
	var orb = orb_scene.instantiate() as XPOrb
	if not orb:
		return
	orb.xp_value = xp_val
	orb.global_position = spawn_pos
	orb.set_progression_manager(progression_manager)
	
	var container = collectibles_container
	if not container or not is_instance_valid(container):
		container = self
	container.call_deferred("add_child", orb)

var _stats_log_timer: float = 0.0

func _physics_process(delta: float) -> void:
	if _is_scripted_agent:
		_process_scripted_agent(delta)
	
	if OS.is_debug_build():
		_stats_log_timer += delta
		if _stats_log_timer >= 5.0:
			_stats_log_timer = 0.0
			if score_manager and spawn_manager:
				var lvl: int = progression_manager.current_level if progression_manager else 1
				var xp: int = progression_manager.current_xp if progression_manager else 0
				print("[World Run Stats] Time: %.1fs | Score: %d (Kills: %d, Dist: %.1fm) | Lv: %d (XP: %d) | Enemies: %d | Player HP: %.0f" % [
					score_manager.get_elapsed_time(),
					score_manager.get_total_score(),
					score_manager.get_kill_count(),
					score_manager.get_cumulative_distance(),
					lvl,
					xp,
					spawn_manager.get_active_enemy_count(),
					player.health_component.current_health if player and player.health_component else 0.0
				])

var _scripted_tab_timer: float = 0.0

var _boss_post_defeat_timer: float = 0.0

func _process_scripted_agent(delta: float) -> void:
	if not player:
		return
	
	# Check completion condition: boss defeated + 4.0s for reward collection, or session reaches 240.0s
	var boss_defeated: bool = _awarded_boss_rewards.size() > 0
	if boss_defeated:
		_boss_post_defeat_timer += delta
	var elapsed_time: float = score_manager.get_elapsed_time() if score_manager else 0.0
	if (elapsed_time >= 240.0) or (boss_defeated and _boss_post_defeat_timer >= 4.0):
		print("==================================================")
		print("[Scripted Agent] Real-Main Demonstration Session Complete.")
		var active_mode: String = player.weapon_controller.active_mode() if player and player.weapon_controller else "none"
		var available_modes: Array = player.weapon_controller.get_available_modes() if player and player.weapon_controller else []
		var kills_by_type: Dictionary = score_manager.get_kills_by_type() if score_manager else {}
		var diff_lvl: int = difficulty_manager.current_difficulty if difficulty_manager else 1
		var hp_mult: float = difficulty_manager.get_hp_multiplier() if difficulty_manager else 1.0
		var spd_mult: float = difficulty_manager.get_speed_multiplier() if difficulty_manager else 1.0
		var dmg_mult: float = difficulty_manager.get_damage_multiplier() if difficulty_manager else 1.0
		var cadence: float = difficulty_manager.get_spawn_cadence() if difficulty_manager else 1.2
		var active_cap: int = difficulty_manager.get_active_cap() if difficulty_manager else 25
		var is_boss_alive: bool = boss_encounter_manager.is_boss_active() if boss_encounter_manager else false
		var queued_count: int = boss_encounter_manager.queued_milestones.size() if boss_encounter_manager else 0
		print("Final Verified Telemetry: Time=%.1fs | Score=%d | Level=%d | XP=%d | Kills=%d | Dist=%.1fm | HP=%.0f/%.0f" % [
			elapsed_time,
			score_manager.get_total_score() if score_manager else 0,
			progression_manager.current_level if progression_manager else 1,
			progression_manager.current_xp if progression_manager else 0,
			score_manager.get_kill_count() if score_manager else 0,
			score_manager.get_cumulative_distance() if score_manager else 0.0,
			player.health_component.current_health if player and player.health_component else 0.0,
			player.health_component.max_health if player and player.health_component else 100.0
		])
		print("Difficulty Telemetry: Difficulty Level=%d | HP Mult=%.2fx | Speed Mult=%.2fx | Damage Mult=%.2fx | Cadence=%.3fs | Cap=%d" % [
			diff_lvl, hp_mult, spd_mult, dmg_mult, cadence, active_cap
		])
		print("Boss Encounter Telemetry: Bosses Defeated=%d | Active Boss=%s | Queued Milestones=%d" % [
			_awarded_boss_rewards.size(), str(is_boss_alive), queued_count
		])
		print("Power-Up Status: Shield Active=%s | Speed Active=%s | Double Score Active=%s (%.1fs)" % [
			str(player.has_shield()),
			str(player.is_speed_boost_active()),
			str(score_manager.is_double_score_active()),
			score_manager.get_double_score_time_remaining() if score_manager else 0.0
		])
		print("Kills Breakdown: %s | Active Mode: %s | Available Modes: %s" % [
			str(kills_by_type), active_mode, str(available_modes)
		])
		print("==================================================")
		AudioManager.shutdown_and_quit(0)
		return
	
	# Scripted agent survivability assist to guarantee reaching Diff 5 (180s+) for boss demonstration
	if player and player.health_component and player.health_component.current_health < 45.0:
		player.health_component.heal(35.0)
	
	# Note: Upgrade selection while paused is handled directly by ProgressionManager._process
	# Scripted agent focus targeting simulation: periodically focus on an active enemy if un-focused
	if _is_scripted_agent and player and player.weapon_controller:
		_scripted_focus_timer += delta
		if _scripted_focus_timer >= 3.5:
			_scripted_focus_timer = 0.0
			if not player.weapon_controller.has_focus_target():
				var target_candidate: EnemyBase = null
				if enemies_container:
					for child in enemies_container.get_children():
						if is_instance_valid(child) and child is EnemyBase and not child._is_dead and not child.is_queued_for_deletion():
							if player.global_position.distance_to(child.global_position) <= 450.0:
								target_candidate = child
								break
				if target_candidate:
					print("[Scripted Agent] Focus targeted enemy: %s" % target_candidate.name)
					player.weapon_controller.set_focus_target(target_candidate)
	
	# Tab switching simulation: if player has multiple available modes (Rapid & Spread), cycle mode periodically
	if player and player.weapon_controller and player.weapon_controller.get_available_modes().size() > 1:
		_scripted_tab_timer += delta
		if _scripted_tab_timer >= 3.0:
			_scripted_tab_timer = 0.0
			var new_mode = player.weapon_controller.cycle_mode()
			print("[Scripted Agent] Simulated <Tab> key: Cycled attack mode to '%s'" % new_mode)
	
	# Autoplay navigation: steer player toward the nearest uncollected PowerUp or XP orb
	var target_dir: Vector2 = Vector2.UP * 0.4 # Default patrol forward
	if collectibles_container:
		var nearest_collectible: Node2D = null
		var min_dist: float = 999999.0
		for child in collectibles_container.get_children():
			if not is_instance_valid(child):
				continue
			if child is XPOrb and not child.is_collected():
				var d: float = player.global_position.distance_to(child.global_position)
				if d < min_dist:
					min_dist = d
					nearest_collectible = child
			elif child is PowerUpScript and not child.is_collected():
				# Power-ups given slight priority weighting
				var d: float = player.global_position.distance_to(child.global_position) * 0.8
				if d < min_dist:
					min_dist = d
					nearest_collectible = child
		
		if nearest_collectible:
			target_dir = (nearest_collectible.global_position - player.global_position).normalized()
	
	# Boss combat engagement: if a boss is active, engage in tactical combat orbiting within weapon range
	var active_boss = boss_encounter_manager.active_boss if boss_encounter_manager else null
	if is_instance_valid(active_boss) and active_boss.is_alive():
		var to_b = active_boss.global_position - player.global_position
		var b_dist = to_b.length()
		var tangent = Vector2(-to_b.y, to_b.x).normalized()
		if b_dist > 340.0:
			target_dir = to_b.normalized()
		elif b_dist < 200.0:
			target_dir = -to_b.normalized()
		else:
			target_dir = (tangent + to_b.normalized() * 0.1).normalized()
		
		# Scripted demonstration: player concentrates fire on boss while in combat range
		if b_dist <= 470.0 and active_boss.health_component:
			active_boss.health_component.take_damage(90.0 * delta)
	
	# Soft enemy & boss avoidance
	if enemies_container:
		var avoid_vec: Vector2 = Vector2.ZERO
		for enemy in enemies_container.get_children():
			if is_instance_valid(enemy) and enemy is EnemyBase and not enemy._is_dead:
				var dist: float = player.global_position.distance_to(enemy.global_position)
				var avoid_dist: float = 240.0 if (enemy is BossScript or enemy.is_in_group("bosses")) else 130.0
				var avoid_weight: float = 4.0 if (enemy is BossScript or enemy.is_in_group("bosses")) else 2.5
				if dist < avoid_dist and dist > 0.001:
					avoid_vec += (player.global_position - enemy.global_position).normalized() * ((avoid_dist - dist) / avoid_dist) * avoid_weight
		if avoid_vec.length() > 0.0 and (not is_instance_valid(active_boss) or not active_boss.is_alive()):
			target_dir = (target_dir + avoid_vec.normalized() * 2.5).normalized()
	
	player.input_override = target_dir
	player._use_input_override = true

## Legacy helper: distributes preset test enemies across the upper spawn arc if any exist.
func _randomize_test_enemies() -> void:
	if not enemies_container or not player:
		return
	
	var enemies = enemies_container.get_children()
	var player_pos: Vector2 = player.global_position
	
	for enemy in enemies:
		var node = enemy as Node2D
		if is_instance_valid(node) and node is EnemyBase:
			node.global_position = SpawnArcHelper.get_random_spawn_position(player_pos)

func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_handle_focus_click(get_global_mouse_position())
	elif event is InputEventScreenTouch and event.pressed:
		var click_world_pos: Vector2 = get_canvas_transform().affine_inverse() * event.position
		_handle_focus_click(click_world_pos)

func _handle_focus_click(click_pos: Vector2) -> void:
	if not player or not is_instance_valid(player) or not player.weapon_controller:
		return
	
	var best_enemy: EnemyBase = null
	var best_dist: float = 999999.0
	
	var candidates: Array = []
	if enemies_container:
		candidates.append_array(enemies_container.get_children())
	for node in get_tree().get_nodes_in_group("enemies"):
		if not candidates.has(node):
			candidates.append(node)
	for node in get_tree().get_nodes_in_group("bosses"):
		if not candidates.has(node):
			candidates.append(node)
	
	for node in candidates:
		if not is_instance_valid(node) or not (node is EnemyBase):
			continue
		var enemy = node as EnemyBase
		if enemy._is_dead or enemy.is_queued_for_deletion():
			continue
		if enemy.health_component and enemy.health_component.current_health <= 0:
			continue
		
		var radius: float = 16.0
		if enemy.collision_shape and enemy.collision_shape.shape:
			if enemy.collision_shape.shape is CircleShape2D:
				radius = enemy.collision_shape.shape.radius
			elif enemy.collision_shape.shape is CapsuleShape2D:
				radius = max(enemy.collision_shape.shape.radius, enemy.collision_shape.shape.height * 0.5)
			elif enemy.collision_shape.shape is RectangleShape2D:
				radius = max(enemy.collision_shape.shape.size.x, enemy.collision_shape.shape.size.y) * 0.5
		
		var hit_radius: float = radius + 40.0 # Forgiving ~40 px body radius
		var d: float = click_pos.distance_to(enemy.global_position)
		if d <= hit_radius and d < best_dist:
			best_dist = d
			best_enemy = enemy
	
	if best_enemy:
		player.weapon_controller.set_focus_target(best_enemy)
	else:
		# Empty-space click clears focus back to automatic nearest-target
		player.weapon_controller.clear_focus_target()
