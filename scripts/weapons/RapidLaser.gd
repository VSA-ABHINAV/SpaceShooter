## RapidLaser.gd
## Rapid-fire player weapon.
## Fires high-cadence low-damage laser bolts with line-of-sight gating.
## Supports ability levels 1..7 (max 7), compounding ability stack scaling (+5% per stack),
## compounding player-level scaling (2.5%), and Combined mode (60% damage per component).
class_name RapidLaser
extends Node2D

signal laser_fired(target: EnemyBase, fire_position: Vector2)

@export var weapon_id: String = "rapid_laser"
@export var damage: float = 15.0
@export var fire_interval: float = 0.25
@export var range_radius: float = 470.0
@export var projectile_speed: float = 800.0
@export var projectile_scene: PackedScene = preload("res://Scenes/projectiles/PlayerProjectile.tscn")

@onready var fire_audio: AudioStreamPlayer2D = $FireAudio

var current_target: EnemyBase = null
var _cooldown_timer: float = 0.0
var _is_active: bool = true

var ability_level: int = 1
const MAX_ABILITY_LEVEL: int = 7
var player_level: int = 1
var is_combined: bool = false
var attack_power_level: int = 0

## Ability level 1..7 base stats (rebased to start at 15.0, +2.0 dmg per level; interval 0.250s->0.150s)
const RAPID_LEVEL_STATS: Dictionary = {
	1: {"damage": 15.0, "fire_interval": 0.250},
	2: {"damage": 17.0, "fire_interval": 0.235},
	3: {"damage": 19.0, "fire_interval": 0.220},
	4: {"damage": 21.0, "fire_interval": 0.200},
	5: {"damage": 23.0, "fire_interval": 0.180},
	6: {"damage": 25.0, "fire_interval": 0.165},
	7: {"damage": 27.0, "fire_interval": 0.150},
}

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
	var stats = RAPID_LEVEL_STATS.get(ability_level, RAPID_LEVEL_STATS[1])
	var base_dmg: float = stats["damage"]
	var base_int: float = stats["fire_interval"]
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
			var los_ok: bool = true
			if space_state != null:
				los_ok = TargetingSystem.has_line_of_sight(space_state, global_position, current_target.global_position)
			
			if los_ok:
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
		var los_ok = false
		if in_range and space_state != null:
			los_ok = TargetingSystem.has_line_of_sight(space_state, global_position, focus.global_position)
		elif in_range and space_state == null:
			los_ok = true
			
		if in_range and los_ok:
			current_target = focus
		else:
			# Hold fire: focus target is blocked or out of range; do NOT switch to another enemy
			current_target = null
		return

	current_target = TargetingSystem.find_nearest_target(get_tree(), global_position, range_radius, space_state)

func fire(target: EnemyBase) -> void:
	if not _is_active or not is_instance_valid(target) or not target.is_alive() or not projectile_scene:
		return
	
	var space_state: PhysicsDirectSpaceState2D = null
	if is_inside_tree():
		space_state = get_world_2d().direct_space_state
	if space_state != null and not TargetingSystem.has_line_of_sight(space_state, global_position, target.global_position):
		return

	var fire_pos: Vector2 = global_position
	var target_pos: Vector2 = target.global_position
	var dir: Vector2 = (target_pos - fire_pos).normalized()
	
	var container = _get_projectile_container()
	var projectile = projectile_scene.instantiate() as PlayerProjectile
	if not projectile:
		return
	
	container.add_child(projectile)
	projectile.global_position = fire_pos
	projectile.setup(dir, projectile_speed, damage, range_radius)
	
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

