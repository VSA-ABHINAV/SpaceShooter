## EnemySpawnManager.gd
## Run-scoped manager responsible for camera-safe timed enemy spawning,
## population bounding, and far-distance despawn cleanup.
class_name EnemySpawnManager
extends Node2D

signal enemy_spawned(enemy: EnemyBase)
signal enemy_despawned(enemy: EnemyBase)
signal enemy_died(enemy: EnemyBase)

const DifficultyManagerScript = preload("res://scripts/managers/DifficultyManager.gd")

# ---------------------------------------------------------------------------
# Configuration Exports
# ---------------------------------------------------------------------------
@export var spawn_interval: float = 1.2             ## Seconds between spawn attempts
@export var max_active_enemies: int = 25            ## Hard cap on simultaneous living enemies
@export var offscreen_margin: float = 80.0          ## Margin outside visible camera rect (px)
@export var spawn_band_depth: float = 250.0         ## Distance depth beyond offscreen margin (px)
@export var max_spawn_retries: int = 10             ## Bounded attempts before skipping spawn
@export var despawn_distance: float = 2400.0        ## Distance from player to despawn distant enemies (px)
@export var spawn_arc_center: float = SpawnArcHelper.DEFAULT_ARC_CENTER  ## -PI/2 (world UP)
@export var spawn_arc_width: float = SpawnArcHelper.DEFAULT_ARC_WIDTH    ## deg_to_rad(140.0)
@export var enemy_scene: PackedScene = preload("res://Scenes/enemies/Chaser.tscn")
@export var use_weighted_roster: bool = true
@export var chaser_scene: PackedScene = preload("res://Scenes/enemies/Chaser.tscn")
@export var swarm_scene: PackedScene = preload("res://Scenes/enemies/Swarm.tscn")
@export var shooter_scene: PackedScene = preload("res://Scenes/enemies/Shooter.tscn")
@export var tank_scene: PackedScene = preload("res://Scenes/enemies/Tank.tscn")
@export var auto_start: bool = true

# ---------------------------------------------------------------------------
# References (wired by World.gd or auto-discovered)
# ---------------------------------------------------------------------------
@export var player: Player = null
@export var camera: Camera2D = null
@export var chunk_manager: ChunkManager = null
@export var enemies_container: Node2D = null
@export var progression_manager: ProgressionManager = null
@export var difficulty_manager: Node2D = null
var is_boss_alive: bool = false

# ---------------------------------------------------------------------------
# State
# ---------------------------------------------------------------------------
var _spawn_timer: float = 0.0
var _active_enemies: Array[EnemyBase] = []
var _is_active: bool = false
var _cleanup_timer: float = 0.0
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

func _ready() -> void:
	if not player:
		player = get_tree().get_first_node_in_group("player") as Player
	if player and not camera:
		camera = player.get_node_or_null("Camera2D") as Camera2D
	if not chunk_manager:
		chunk_manager = get_tree().get_first_node_in_group("chunk_manager") as ChunkManager
		if not chunk_manager and get_parent():
			chunk_manager = get_parent().get_node_or_null("ChunkManager") as ChunkManager
	if not enemies_container and get_parent():
		enemies_container = get_parent().get_node_or_null("Entities/Enemies") as Node2D
	if not difficulty_manager and get_parent():
		difficulty_manager = get_parent().get_node_or_null("DifficultyManager")
	if not difficulty_manager and get_tree():
		difficulty_manager = get_tree().get_first_node_in_group("difficulty_manager")
	
	if player:
		player.player_died.connect(_on_player_died)
	
	if auto_start:
		start()

func start() -> void:
	_is_active = true
	_spawn_timer = 0.0

func stop() -> void:
	_is_active = false

func _physics_process(delta: float) -> void:
	if not _is_active or get_tree().paused:
		return
	if is_instance_valid(player) and player._is_dead:
		stop()
		return
	
	# Periodic far-distance despawn check (every 0.5s)
	_cleanup_timer += delta
	if _cleanup_timer >= 0.5:
		_cleanup_timer = 0.0
		_check_far_despawns()
	
	# Timed spawn tick
	if difficulty_manager:
		var base_cadence: float = difficulty_manager.get_spawn_cadence()
		spawn_interval = base_cadence * (2.0 if is_boss_alive else 1.0)
		max_active_enemies = difficulty_manager.get_active_cap()
	
	_spawn_timer += delta
	if _spawn_timer >= spawn_interval:
		_spawn_timer -= spawn_interval
		if get_active_enemy_count() < max_active_enemies:
			try_spawn_enemy()

## Selects an enemy type string according to dynamic difficulty weights (Diff 1: Chaser 30, Swarm 45, Shooter 20, Tank 5)
## or legacy fixed weights if difficulty_manager is absent.
func roll_enemy_type() -> String:
	if difficulty_manager:
		var weights: Dictionary = difficulty_manager.get_enemy_weights()
		var w_chaser: float = float(weights.get("Chaser", 30))
		var w_swarm: float = float(weights.get("Swarm", 45))
		var w_shooter: float = float(weights.get("Shooter", 20))
		var roll: float = rng.randf_range(0.0, 100.0)
		if roll < w_chaser:
			return "chaser"
		elif roll < w_chaser + w_swarm:
			return "swarm"
		elif roll < w_chaser + w_swarm + w_shooter:
			return "shooter"
		else:
			return "tank"
	
	var roll: float = rng.randf_range(0.0, 100.0)
	if roll < 55.0:
		return "chaser"
	elif roll < 80.0:
		return "swarm"
	elif roll < 95.0:
		return "shooter"
	else:
		return "tank"

func get_scene_for_type(type_name: String) -> PackedScene:
	match type_name:
		"chaser": return chaser_scene
		"swarm": return swarm_scene
		"shooter": return shooter_scene
		"tank": return tank_scene
	return enemy_scene

## Calculates Swarm group size per prompt.md:
## Exactly 3 units at start, +1 every 5 player levels (capped at 10 max),
## plus +1 per 2 difficulty levels (separate scaling).
func get_swarm_group_size(override_level: int = -1) -> int:
	var lvl: int = override_level
	if lvl < 0:
		if progression_manager:
			lvl = progression_manager.current_level
		elif is_instance_valid(player) and player.has_meta("player_level"):
			lvl = player.get_meta("player_level")
		elif is_instance_valid(player) and "player_level" in player:
			lvl = player.player_level
		else:
			lvl = 1
	var base_size: int = clampi(3 + int(lvl / 5), 3, 10)
	var diff_bonus: int = 0
	if difficulty_manager:
		diff_bonus = difficulty_manager.get_swarm_difficulty_bonus()
	return base_size + diff_bonus

## Attempts to spawn an enemy (or swarm group) at a verified safe candidate position.
## Returns the instantiated EnemyBase on success (or first enemy of group), or null if skipped/capped.
func try_spawn_enemy() -> EnemyBase:
	if not _is_active or (get_tree() != null and get_tree().paused):
		return null
	if get_active_enemy_count() >= max_active_enemies:
		return null
	if not is_instance_valid(player) or player._is_dead:
		return null
	
	var candidate_pos: Variant = find_safe_spawn_position()
	if candidate_pos == null:
		return null
	
	if not use_weighted_roster:
		return spawn_enemy_at(candidate_pos)
	
	var enemy_type: String = roll_enemy_type()
	if enemy_type == "swarm":
		var group_size: int = get_swarm_group_size()
		var remaining_cap: int = max_active_enemies - get_active_enemy_count()
		var count_to_spawn: int = mini(group_size, remaining_cap)
		var first_enemy: EnemyBase = null
		var spawned_positions: Array[Vector2] = []
		
		for i in range(count_to_spawn):
			var spawn_pos: Vector2 = candidate_pos
			if i > 0:
				var found_non_overlapping: bool = false
				var attempts: int = 0
				while attempts < 15 and not found_non_overlapping:
					attempts += 1
					var offset: Vector2 = Vector2(rng.randf_range(-60.0, 60.0), rng.randf_range(-60.0, 60.0))
					var test_pos: Vector2 = candidate_pos + offset
					
					# Overlap guard: Check distance to already chosen positions in this group
					var is_overlapping: bool = false
					for prev_pos in spawned_positions:
						if test_pos.distance_to(prev_pos) < 28.0:
							is_overlapping = true
							break
					
					if is_overlapping:
						continue
					
					if is_position_safe(test_pos):
						spawn_pos = test_pos
						found_non_overlapping = true
						break
				
				if not found_non_overlapping:
					print("[Spawner] Overlap guard: skipped overlapping Swarm unit to prevent duplicate invisible spawn.")
					continue
			
			spawned_positions.append(spawn_pos)
			var e: EnemyBase = spawn_enemy_of_type_at("swarm", spawn_pos)
			if first_enemy == null:
				first_enemy = e
		return first_enemy
	else:
		return spawn_enemy_of_type_at(enemy_type, candidate_pos)

## Spawns an enemy of the specified type at the designated position.
func spawn_enemy_of_type_at(type_name: String, pos: Vector2) -> EnemyBase:
	var scene: PackedScene = get_scene_for_type(type_name)
	if not scene:
		scene = enemy_scene
	if not scene:
		return null
	
	var enemy: EnemyBase = scene.instantiate() as EnemyBase
	if not enemy:
		return null
	
	if difficulty_manager:
		enemy.apply_difficulty_scaling(
			difficulty_manager.get_hp_multiplier(),
			difficulty_manager.get_speed_multiplier(),
			difficulty_manager.get_damage_multiplier()
		)
	
	enemy.global_position = pos
	if is_instance_valid(player):
		enemy.rotation = (player.global_position - pos).angle() + (PI / 2.0)
	
	var container: Node = enemies_container if enemies_container else self
	container.add_child(enemy)
	enemy.global_position = pos
	
	_active_enemies.append(enemy)
	enemy.enemy_died.connect(_on_enemy_died)
	enemy_spawned.emit(enemy)
	return enemy

## Spawns an enemy at the designated position, configuring its transform and tracking.
func spawn_enemy_at(pos: Vector2) -> EnemyBase:
	if not enemy_scene:
		return null
	
	var enemy: EnemyBase = enemy_scene.instantiate() as EnemyBase
	if not enemy:
		return null
	
	if difficulty_manager:
		enemy.apply_difficulty_scaling(
			difficulty_manager.get_hp_multiplier(),
			difficulty_manager.get_speed_multiplier(),
			difficulty_manager.get_damage_multiplier()
		)
	
	# Set intended transform before adding to scene tree
	enemy.global_position = pos
	if is_instance_valid(player):
		enemy.rotation = (player.global_position - pos).angle() + (PI / 2.0)
	
	var container: Node = enemies_container if enemies_container else self
	container.add_child(enemy)
	enemy.global_position = pos  # Re-assert after add_child in case parent has transform
	
	_active_enemies.append(enemy)
	enemy.enemy_died.connect(_on_enemy_died)
	enemy_spawned.emit(enemy)
	return enemy

## Finds a safe off-screen spawn position in the upper 140° arc relative to the player.
## Returns Vector2 if found, or null if all retries fail.
func find_safe_spawn_position() -> Variant:
	if not is_instance_valid(player):
		return null
	
	var p_pos: Vector2 = player.global_position
	var safe_rect: Rect2 = get_camera_safe_rect()
	
	for _attempt in range(max_spawn_retries):
		# 1. Random angle in upper 140° arc
		var half_width: float = spawn_arc_width * 0.5
		var angle: float = randf_range(spawn_arc_center - half_width, spawn_arc_center + half_width)
		var dir: Vector2 = Vector2.from_angle(angle)
		
		# 2. Minimum distance along dir to exit safe_rect
		var exit_dist: float = _calculate_ray_exit_distance(p_pos, dir, safe_rect)
		var spawn_dist: float = exit_dist + randf_range(20.0, spawn_band_depth)
		var candidate: Vector2 = p_pos + dir * spawn_dist
		
		# 3. Validation: outside camera view + margin
		if safe_rect.has_point(candidate):
			continue
		
		# 4. Validation: in upper 140° sector relative to player
		if not SpawnArcHelper.is_in_spawn_arc(p_pos, candidate, spawn_arc_center, spawn_arc_width):
			continue
		
		# 5. Validation: inside active/loaded chunk
		if not is_in_loaded_world(candidate):
			continue
		
		# 6. Validation: collision footprint free from obstacles, player, enemies
		if not is_position_safe(candidate):
			continue
		
		return candidate
	
	return null

## Calculates the distance from start along direction dir to cross outside rect.
func _calculate_ray_exit_distance(start: Vector2, dir: Vector2, rect: Rect2) -> float:
	if not rect.has_point(start):
		return 0.0
	
	var t_min: float = INF
	if dir.x > 0.0001:
		t_min = minf(t_min, (rect.end.x - start.x) / dir.x)
	elif dir.x < -0.0001:
		t_min = minf(t_min, (rect.position.x - start.x) / dir.x)
	
	if dir.y > 0.0001:
		t_min = minf(t_min, (rect.end.y - start.y) / dir.y)
	elif dir.y < -0.0001:
		t_min = minf(t_min, (rect.position.y - start.y) / dir.y)
	
	return maxf(0.0, t_min if t_min != INF else 0.0)

## Computes the expanded visible camera rectangle in world coordinates.
func get_camera_safe_rect() -> Rect2:
	var cam_pos: Vector2
	var vp_size: Vector2
	var zoom: Vector2 = Vector2.ONE
	
	if camera and is_instance_valid(camera):
		cam_pos = camera.get_screen_center_position()
		vp_size = camera.get_viewport_rect().size
		zoom = camera.zoom
	elif player and is_instance_valid(player):
		cam_pos = player.global_position
		vp_size = get_viewport().get_visible_rect().size if get_viewport() else Vector2(1280, 720)
	else:
		cam_pos = Vector2.ZERO
		vp_size = Vector2(1280, 720)
	
	var half_w: float = (vp_size.x / (2.0 * maxf(0.1, zoom.x))) + offscreen_margin
	var half_h: float = (vp_size.y / (2.0 * maxf(0.1, zoom.y))) + offscreen_margin
	return Rect2(cam_pos.x - half_w, cam_pos.y - half_h, half_w * 2.0, half_h * 2.0)

## Verifies that candidate pos is inside an active, loaded chunk.
## Strictly rejects spawning if chunk_manager is unavailable.
func is_in_loaded_world(pos: Vector2) -> bool:
	if not chunk_manager or not is_instance_valid(chunk_manager):
		return false
	var coord: Vector2i = WorldConfig.world_to_chunk_coord(pos)
	return chunk_manager.is_chunk_active(coord)

## Performs a circular physics shape intersection check at pos.
## Returns true only if space state is verified and the position is free of obstacles, player, and other enemies.
## Rejects spawning if world_2d or space_state is unavailable.
func is_position_safe(pos: Vector2) -> bool:
	var world_2d: World2D = get_world_2d()
	if not world_2d:
		return false
	var space_state: PhysicsDirectSpaceState2D = world_2d.direct_space_state
	if not space_state:
		return false
	
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	var shape: CircleShape2D = CircleShape2D.new()
	shape.radius = 28.0
	query.shape = shape
	query.transform = Transform2D(0.0, pos)
	# Collision Mask: Layer 1 World (1) + Layer 2 Player (2) + Layer 3 Enemies (4) = 7
	query.collision_mask = 7
	query.collide_with_areas = false
	query.collide_with_bodies = true
	
	var results = space_state.intersect_shape(query, 1)
	return results.is_empty()

## Scans active enemies and despawns any that exceed despawn_distance from player.
func _check_far_despawns() -> void:
	if not is_instance_valid(player):
		return
	var p_pos: Vector2 = player.global_position
	var to_despawn: Array[EnemyBase] = []
	
	for enemy in _active_enemies:
		if is_instance_valid(enemy) and not enemy.is_queued_for_deletion():
			if enemy.global_position.distance_to(p_pos) > despawn_distance:
				to_despawn.append(enemy)
	
	for enemy in to_despawn:
		_despawn_enemy(enemy)

## Cleanly despawns an enemy without awarding kill score or emitting death signals.
func _despawn_enemy(enemy: EnemyBase) -> void:
	if not is_instance_valid(enemy):
		return
	_active_enemies.erase(enemy)
	enemy.remove_from_group("enemies")
	enemy_despawned.emit(enemy)
	enemy.queue_free()

func _on_enemy_died(enemy: EnemyBase) -> void:
	_active_enemies.erase(enemy)
	enemy_died.emit(enemy)

func _on_player_died() -> void:
	stop()

## Returns the current count of living, non-freed active enemies.
func get_active_enemy_count() -> int:
	var count: int = 0
	var cleaned: Array[EnemyBase] = []
	for e in _active_enemies:
		if is_instance_valid(e) and not e.is_queued_for_deletion() and e.is_alive():
			cleaned.append(e)
			count += 1
	_active_enemies = cleaned
	return count

func get_active_enemies() -> Array[EnemyBase]:
	get_active_enemy_count() # triggers cleanup
	return _active_enemies.duplicate()
