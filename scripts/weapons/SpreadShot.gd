## SpreadShot.gd
## Spread-shot player weapon.
## Fires 3 laser bolts across a 25° cone (-12.5°, 0°, +12.5°) with per-bolt line-of-sight evaluation.
## Supports ability levels 1..7 (max 7), compounding ability stack scaling (+5% per stack),
## compounding player-level scaling (2.5%), and Combined mode (60% damage per component).
class_name SpreadShot
extends Node2D

signal laser_fired(target: EnemyBase, fire_position: Vector2)

@export var weapon_id: String = "spread_shot"
@export var damage: float = 14.0
@export var fire_interval: float = 0.90
@export var range_radius: float = 450.0
@export var projectile_speed: float = 700.0
@export var projectile_scene: PackedScene = preload("res://Scenes/projectiles/PlayerProjectile.tscn")

@onready var fire_audio: AudioStreamPlayer2D = $FireAudio

var current_target: EnemyBase = null
var _cooldown_timer: float = 0.0
var _is_active: bool = true

# Cone angles in radians (-12.5°, 0°, +12.5°)
const SPREAD_ANGLES: Array[float] = [
	deg_to_rad(-12.5),
	0.0,
	deg_to_rad(12.5)
]

var ability_level: int = 1
const MAX_ABILITY_LEVEL: int = 7
var player_level: int = 1
var is_combined: bool = false
var attack_power_level: int = 0

## Ability level 1..7 base stats (damage, fire interval, and spread angles improve per level)
const SPREAD_LEVEL_STATS: Dictionary = {
	1: {"damage": 14.0, "fire_interval": 0.90, "angles": [-12.5, 0.0, 12.5]},
	2: {"damage": 16.0, "fire_interval": 0.85, "angles": [-12.5, 0.0, 12.5]},
	3: {"damage": 18.0, "fire_interval": 0.80, "angles": [-12.5, 0.0, 12.5]},
	4: {"damage": 18.0, "fire_interval": 0.75, "angles": [-16.0, -8.0, 0.0, 8.0, 16.0]},
	5: {"damage": 20.0, "fire_interval": 0.70, "angles": [-16.0, -8.0, 0.0, 8.0, 16.0]},
	6: {"damage": 22.0, "fire_interval": 0.65, "angles": [-16.0, -8.0, 0.0, 8.0, 16.0]},
	7: {"damage": 24.0, "fire_interval": 0.60, "angles": [-16.0, -8.0, 0.0, 8.0, 16.0]},
}

var current_spread_angles: Array[float] = [
	deg_to_rad(-12.5),
	0.0,
	deg_to_rad(12.5)
]

func set_ability_level(lvl: int) -> void:
	ability_level = clampi(lvl, 1, MAX_ABILITY_LEVEL)
	_recalculate_stats()

func get_ability_level() -> int:
	return ability_level

func set_player_level(lvl: int) -> void:
	player_level = maxi(1, lvl)
	_recalculate_stats()

func set_attack_power_level(lvl: int) -> void:
	attack_power_level = clampi(lvl, 0, 5)
	_recalculate_stats()

func set_combined_mode(enabled: bool) -> void:
	is_combined = enabled
	_recalculate_stats()

func _recalculate_stats() -> void:
	var stats = SPREAD_LEVEL_STATS.get(ability_level, SPREAD_LEVEL_STATS[1])
	var base_dmg: float = stats["damage"]
	var base_int: float = stats["fire_interval"]
	var deg_angles: Array = stats["angles"]
	current_spread_angles.clear()
	for deg in deg_angles:
		current_spread_angles.append(deg_to_rad(deg))
	
	var stack_mult: float = pow(1.05, float(ability_level - 1))
	var player_mult: float = pow(1.025, float(player_level - 1))
	var combined_mult: float = 0.6 if is_combined else 1.0
	var overclock_mult: float = 1.0 + 0.05 * float(attack_power_level)
	damage = base_dmg * stack_mult * player_mult * combined_mult * overclock_mult
	fire_interval = base_int

func _physics_process(delta: float) -> void:
	if not _is_active:
		return

	if _cooldown_timer > 0.0:
		_cooldown_timer -= delta
	
	_update_target()
	
	if _cooldown_timer <= 0.0:
		if is_instance_valid(current_target) and not current_target.is_queued_for_deletion() and current_target.is_alive():
			var space_state: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state if is_inside_tree() else null
			var can_fire_any: bool = true
			if space_state != null:
				can_fire_any = _has_any_bolt_los(space_state, current_target)
			
			if can_fire_any:
				fire(current_target)
				_cooldown_timer = fire_interval
			else:
				current_target = null
				_cooldown_timer = 0.0
		else:
			_cooldown_timer = 0.0

func _update_target() -> void:
	if not _is_active:
		current_target = null
		return

	var space_state: PhysicsDirectSpaceState2D = null
	if is_inside_tree():
		space_state = get_world_2d().direct_space_state

	# M10 Rework R3: Focus targeting priority
	var controller = get_parent() as WeaponController
	var focus: EnemyBase = controller.get_focus_target() if controller else null
	if is_instance_valid(focus) and focus.is_alive():
		var in_range = global_position.distance_to(focus.global_position) <= range_radius
		var can_fire_any = false
		if in_range and space_state != null:
			can_fire_any = _has_any_bolt_los(space_state, focus)
		elif in_range and space_state == null:
			can_fire_any = true
			
		if in_range and can_fire_any:
			current_target = focus
		else:
			# Hold fire: focus target is blocked or out of range; do NOT switch to another enemy
			current_target = null
		return

	# Find nearest valid target that has at least one clear bolt path
	current_target = _find_nearest_spread_target(space_state)

func _find_nearest_spread_target(space_state: PhysicsDirectSpaceState2D) -> EnemyBase:
	var tree = get_tree()
	if not tree:
		return null
	var enemies = tree.get_nodes_in_group("enemies")
	if enemies.is_empty():
		return null

	var candidates: Array = []
	var fire_pos: Vector2 = global_position
	
	for node in enemies:
		if not is_instance_valid(node) or node.is_queued_for_deletion():
			continue
		var enemy = node as EnemyBase
		if not enemy or not enemy.is_alive():
			continue
		
		var dist: float = fire_pos.distance_to(enemy.global_position)
		if dist <= range_radius:
			candidates.append({"enemy": enemy, "distance": dist})

	candidates.sort_custom(func(a, b): return a["distance"] < b["distance"])

	for item in candidates:
		var cand: EnemyBase = item["enemy"]
		if space_state == null or _has_any_bolt_los(space_state, cand):
			return cand

	return null

func _has_any_bolt_los(space_state: PhysicsDirectSpaceState2D, target: EnemyBase) -> bool:
	var fire_pos: Vector2 = global_position
	var base_dir: Vector2 = (target.global_position - fire_pos).normalized()
	var dist: float = fire_pos.distance_to(target.global_position)
	
	for angle in current_spread_angles:
		var bolt_dir: Vector2 = base_dir.rotated(angle)
		var end_pos: Vector2 = fire_pos + bolt_dir * dist
		if TargetingSystem.has_line_of_sight(space_state, fire_pos, end_pos):
			return true
	return false

func fire(target: EnemyBase) -> void:
	if not _is_active or not is_instance_valid(target) or not target.is_alive() or not projectile_scene:
		return
	
	var space_state: PhysicsDirectSpaceState2D = null
	if is_inside_tree():
		space_state = get_world_2d().direct_space_state

	var fire_pos: Vector2 = global_position
	var target_pos: Vector2 = target.global_position
	var base_dir: Vector2 = (target_pos - fire_pos).normalized()
	var dist: float = fire_pos.distance_to(target_pos)
	var container = _get_projectile_container()
	
	var any_bolt_fired: bool = false
	for angle in current_spread_angles:
		var bolt_dir: Vector2 = base_dir.rotated(angle)
		var check_target_pos: Vector2 = fire_pos + bolt_dir * dist
		
		var los_ok = true
		if space_state != null:
			los_ok = TargetingSystem.has_line_of_sight(space_state, fire_pos, check_target_pos)
		
		# Per-bolt independent line of sight evaluation
		if not los_ok:
			continue # This specific angle is blocked by an obstacle; skip it
		
		var projectile = projectile_scene.instantiate() as PlayerProjectile
		if not projectile:
			continue
		
		container.add_child(projectile)
		projectile.global_position = fire_pos
		projectile.setup(bolt_dir, projectile_speed, damage, range_radius)
		any_bolt_fired = true

	if any_bolt_fired:
		if fire_audio and AudioManager.is_playback_available():
			fire_audio.play()
		laser_fired.emit(target, fire_pos)

func _get_projectile_container() -> Node:
	var tree = get_tree()
	if not tree or not tree.current_scene:
		return self
	var proj_node = tree.current_scene.get_node_or_null("Entities/Projectiles")
	if proj_node:
		return proj_node
	return tree.current_scene

func get_cooldown_remaining() -> float:
	return maxf(0.0, _cooldown_timer)

func stop() -> void:
	_is_active = false
	current_target = null
	set_physics_process(false)
	set_process(false)

func is_active() -> bool:
	return _is_active
