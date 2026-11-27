## BasicLaser.gd
## Starter player weapon.
## Automatically detects nearest valid enemy within range and fires straight laser bolts.
class_name BasicLaser
extends Node2D

signal laser_fired(target: EnemyBase, fire_position: Vector2)

@export var base_damage: float = 20.0
@export var damage: float = 20.0
@export var fire_interval: float = 2.0 / 3.0 ## Baseline 0.80s (1.25 shots/s); 20% rate increase to ~0.666667s (1.50 shots/s)
@export var range_radius: float = 520.0
@export var projectile_speed: float = 700.0
@export var projectile_scene: PackedScene = preload("res://Scenes/projectiles/PlayerProjectile.tscn")
@export var upgrade_level: int = 1
@export var projectiles_count: int = 1

@onready var fire_audio: AudioStreamPlayer2D = $FireAudio

var current_target: EnemyBase = null
var _cooldown_timer: float = 0.0
var _is_active: bool = true
var player_level: int = 1
var attack_power_level: int = 0

## Scales Basic Laser base damage compounding at 2.5% per player level (M6 rework)
## and applying Weapon Overclock additive bonus (+5% per stack, M10 rework).
func set_player_level(lvl: int) -> void:
	player_level = maxi(1, lvl)
	_recalculate_damage()

func set_attack_power_level(lvl: int) -> void:
	attack_power_level = clampi(lvl, 0, 5)
	_recalculate_damage()

func _recalculate_damage() -> void:
	var mult: float = pow(1.025, float(player_level - 1))
	var overclock_mult: float = 1.0 + 0.05 * float(attack_power_level)
	damage = base_damage * mult * overclock_mult

## Basic Laser has no ability levels.
func get_ability_level() -> int:
	return 0

func _physics_process(delta: float) -> void:
	if not _is_active:
		return

	if _cooldown_timer > 0.0:
		_cooldown_timer -= delta
	
	# Keep target updated for debug / visualization / facing
	_update_target()
	
	if _cooldown_timer <= 0.0:
		if is_instance_valid(current_target) and not current_target.is_queued_for_deletion() and current_target.is_alive():
			var space_state: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state if is_inside_tree() else null
			var los_ok: bool = true
			if space_state != null:
				if projectiles_count == 1:
					los_ok = TargetingSystem.has_line_of_sight(space_state, global_position, current_target.global_position)
				else:
					var dir: Vector2 = (current_target.global_position - global_position).normalized()
					var perp: Vector2 = Vector2(-dir.y, dir.x) * 12.0
					los_ok = TargetingSystem.has_line_of_sight(space_state, global_position + perp, current_target.global_position) or TargetingSystem.has_line_of_sight(space_state, global_position - perp, current_target.global_position)
			if los_ok:
				fire(current_target)
				_cooldown_timer = fire_interval
			else:
				# Target became occluded at the moment of firing; immediately clear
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
			if projectiles_count == 1:
				los_ok = TargetingSystem.has_line_of_sight(space_state, global_position, focus.global_position)
			else:
				var dir: Vector2 = (focus.global_position - global_position).normalized()
				var perp: Vector2 = Vector2(-dir.y, dir.x) * 12.0
				los_ok = TargetingSystem.has_line_of_sight(space_state, global_position + perp, focus.global_position) or TargetingSystem.has_line_of_sight(space_state, global_position - perp, focus.global_position)
		elif in_range and space_state == null:
			los_ok = true
			
		if in_range and los_ok:
			current_target = focus
		else:
			# Hold fire: focus target is blocked or out of range; do NOT switch to another enemy
			current_target = null
		return

	current_target = TargetingSystem.find_nearest_target(get_tree(), global_position, range_radius, space_state)

## Sets the weapon upgrade level and updates balance parameters accordingly (M5-02 legacy compatibility).
func set_upgrade_level(lvl: int) -> void:
	upgrade_level = clampi(lvl, 1, 5)
	match upgrade_level:
		1:
			base_damage = 20.0
			fire_interval = 2.0 / 3.0
			projectiles_count = 1
		2:
			base_damage = 28.0 # +40% damage
			fire_interval = 2.0 / 3.0
			projectiles_count = 1
		3:
			base_damage = 28.0
			fire_interval = 0.50 # 2.00 shots/s (+33% fire rate)
			projectiles_count = 1
		4:
			base_damage = 28.0
			fire_interval = 0.50
			projectiles_count = 2 # Dual parallel projectiles
		5:
			base_damage = 36.0 # +28% damage
			fire_interval = 0.40 # 2.50 shots/s (+25% fire rate)
			projectiles_count = 2
	_recalculate_damage()

func fire(target: EnemyBase) -> void:
	if not _is_active:
		return
	if not is_instance_valid(target) or not target.is_alive():
		return
	if not projectile_scene:
		push_error("[BasicLaser] No projectile scene assigned!")
		return
	
	# M5-LOS-01: Recheck line of sight at the actual firing moment.
	# Block direct fire() calls when occluded by Layer 1 World obstacles.
	var space_state: PhysicsDirectSpaceState2D = null
	if is_inside_tree():
		space_state = get_world_2d().direct_space_state
	if projectiles_count == 1 and space_state != null and not TargetingSystem.has_line_of_sight(space_state, global_position, target.global_position):
		return

	var base_fire_pos: Vector2 = global_position
	var target_pos: Vector2 = target.global_position
	var base_direction: Vector2 = (target_pos - base_fire_pos).normalized()
	var perp: Vector2 = Vector2(-base_direction.y, base_direction.x)
	var container = _get_projectile_container()
	
	var offsets: Array[float] = [0.0]
	if projectiles_count == 2:
		offsets = [-12.0, 12.0]
	
	var any_projectile_fired: bool = false
	for offset_d in offsets:
		var fire_pos: Vector2 = base_fire_pos + perp * offset_d
		# Authoritative line of sight recheck for this projectile's actual origin
		if space_state != null and not TargetingSystem.has_line_of_sight(space_state, fire_pos, target_pos):
			continue
		
		var projectile = projectile_scene.instantiate() as PlayerProjectile
		if not projectile:
			continue
		
		container.add_child(projectile)
		projectile.global_position = fire_pos
		var proj_dir: Vector2 = (target_pos - fire_pos).normalized()
		projectile.setup(proj_dir, projectile_speed, damage, range_radius)
		any_projectile_fired = true
	
	if any_projectile_fired:
		if fire_audio and AudioManager.is_playback_available():
			fire_audio.play()
		laser_fired.emit(target, base_fire_pos)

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

## Stops weapon processing, clears targeting, and rejects any subsequent firing attempts.
func stop() -> void:
	_is_active = false
	current_target = null
	set_physics_process(false)
	set_process(false)

func is_active() -> bool:
	return _is_active
