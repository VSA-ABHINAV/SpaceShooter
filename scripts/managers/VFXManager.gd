## VFXManager.gd
## Autoload managing particle pooling, visual effects, and screen shake delegation.
## Respects reduced_motion setting and enforces enemy faction color rules (enemies never green).
extends Node

const POOL_SIZE: int = 32
var _particle_pool: Array[CPUParticles2D] = []
var _pool_index: int = 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_init_pool()

func _init_pool() -> void:
	for i in range(POOL_SIZE):
		var p = CPUParticles2D.new()
		p.name = "PooledVFX_%d" % i
		p.process_mode = Node.PROCESS_MODE_PAUSABLE
		p.emitting = false
		p.one_shot = true
		p.explosiveness = 0.9
		p.lifetime = 0.4
		p.amount = 16
		p.spread = 180.0
		p.gravity = Vector2.ZERO
		p.initial_velocity_min = 60.0
		p.initial_velocity_max = 140.0
		p.scale_amount_min = 2.0
		p.scale_amount_max = 4.0
		p.color = Color(1, 1, 1, 1)
		add_child(p)
		_particle_pool.append(p)

func _get_available_emitter() -> CPUParticles2D:
	for p in _particle_pool:
		if not p.emitting:
			return p
	# Steal round-robin emitter if all are active (prevents unbounded memory growth)
	var stolen = _particle_pool[_pool_index]
	_pool_index = (_pool_index + 1) % POOL_SIZE
	stolen.emitting = false
	return stolen

## Generic burst particle emitter from the pool.
func spawn_burst(global_pos: Vector2, color: Color, count: int = 16, speed: float = 140.0, lifetime_sec: float = 0.4) -> CPUParticles2D:
	var p = _get_available_emitter()
	if not p:
		return null
		
	var red_motion = SaveManager.is_reduced_motion() if SaveManager else false
	var final_count = maxi(4, int(count * (0.4 if red_motion else 1.0)))
	var final_speed = speed * (0.6 if red_motion else 1.0)
	
	p.global_position = global_pos
	p.amount = final_count
	p.color = color
	p.spread = 180.0
	p.initial_velocity_min = final_speed * 0.5
	p.initial_velocity_max = final_speed
	p.lifetime = lifetime_sec
	p.scale_amount_min = 2.0
	p.scale_amount_max = 4.0
	p.emitting = true
	return p

## Impact spark on projectile collision.
func spawn_impact(global_pos: Vector2, _normal: Vector2 = Vector2.ZERO, color: Color = Color(1.0, 0.9, 0.5)) -> CPUParticles2D:
	return spawn_burst(global_pos, color, 12, 110.0, 0.25)

## Enemy death burst with strict faction tinting. Invariant: enemies are NEVER green!
func spawn_enemy_death(global_pos: Vector2, enemy_type: String) -> CPUParticles2D:
	var color: Color
	match enemy_type.to_lower():
		"chaser":
			color = Color(1.0, 0.35, 0.15) # Fierce Orange-Red
		"swarm":
			color = Color(1.0, 0.85, 0.15) # Amber Yellow
		"shooter":
			color = Color(0.2, 0.7, 1.0)   # Cyan Blue
		"tank":
			color = Color(0.85, 0.25, 0.95) # Neon Magenta
		_:
			color = Color(1.0, 0.6, 0.2)   # Generic Orange
			
	trigger_shake(0.12)
	return spawn_burst(global_pos, color, 20, 160.0, 0.35)

## Epic multi-burst for boss defeat.
func spawn_boss_death(global_pos: Vector2) -> void:
	trigger_shake(0.60)
	spawn_burst(global_pos, Color(1.0, 0.4, 0.1), 32, 220.0, 0.6)
	spawn_burst(global_pos + Vector2(25, -20), Color(0.9, 0.2, 0.9), 24, 180.0, 0.5)
	spawn_burst(global_pos + Vector2(-25, 20), Color(1.0, 0.85, 0.2), 24, 180.0, 0.5)

## Power-up pickup sparkles (cyan-teal).
func spawn_powerup_sparkle(global_pos: Vector2, color: Color = Color(0.2, 1.0, 0.8)) -> CPUParticles2D:
	return spawn_burst(global_pos, color, 14, 100.0, 0.3)

## XP orb collection sparkle.
func spawn_xp_sparkle(global_pos: Vector2) -> CPUParticles2D:
	return spawn_burst(global_pos, Color(0.3, 0.9, 1.0), 10, 80.0, 0.25)

## Player muzzle flash (cyan/green energy flash).
func spawn_muzzle_flash(global_pos: Vector2, dir: Vector2, color: Color = Color(0.3, 1.0, 0.5)) -> CPUParticles2D:
	var p = _get_available_emitter()
	if not p:
		return null
	p.global_position = global_pos
	p.amount = 8
	p.color = color
	p.direction = Vector3(dir.x, dir.y, 0)
	p.spread = 45.0
	p.initial_velocity_min = 80.0
	p.initial_velocity_max = 160.0
	p.lifetime = 0.15
	p.emitting = true
	return p

## Delegates screen shake to the active player's camera.
func trigger_shake(amount: float) -> void:
	var player = get_tree().get_first_node_in_group("player")
	if is_instance_valid(player) and player.has_method("add_trauma"):
		player.add_trauma(amount)

func get_pool_size() -> int:
	return _particle_pool.size()

func get_active_count() -> int:
	var count = 0
	for p in _particle_pool:
		if p.emitting:
			count += 1
	return count
