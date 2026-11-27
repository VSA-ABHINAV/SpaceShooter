## EnemyProjectile.gd
## Projectile fired by enemy units (e.g. Shooter).
## Travels straight, hits player or solid obstacles, applies damage and frees itself.
## Strictly enforces active projectile cap (40), max lifetime, and post-mortem protection.
class_name EnemyProjectile
extends Area2D

const MAX_ACTIVE_PROJECTILES: int = 40
static var _active_projectiles: Array[EnemyProjectile] = []

@export var default_speed: float = 320.0
@export var default_damage: float = 8.0
@export var default_lifetime: float = 3.0
@export var default_range: float = 1200.0

var _direction: Vector2 = Vector2.UP
var _speed: float = 320.0
var _damage: float = 8.0
var max_lifetime: float = 3.0
var _max_range: float = 1200.0
var _lifetime: float = 0.0
var _distance_travelled: float = 0.0
var _has_hit: bool = false

func _ready() -> void:
	# Layer 5: EnemyProjectiles (bit 5 -> value 16)
	collision_layer = 16
	# Mask: Layer 1 (World, bit 1 -> 1) + Layer 2 (Player, bit 2 -> 2) = 3
	collision_mask = 3
	
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	
	_prune_and_register()

func _prune_and_register() -> void:
	var valid: Array[EnemyProjectile] = []
	for p in _active_projectiles:
		if is_instance_valid(p) and not p.is_queued_for_deletion():
			valid.append(p)
	_active_projectiles = valid
	
	# If cap reached, free oldest active projectile
	if _active_projectiles.size() >= MAX_ACTIVE_PROJECTILES:
		var oldest = _active_projectiles.pop_front()
		if is_instance_valid(oldest) and not oldest.is_queued_for_deletion():
			oldest.queue_free()
	
	_active_projectiles.append(self)

func _exit_tree() -> void:
	_active_projectiles.erase(self)

static func get_active_count() -> int:
	var count: int = 0
	for p in _active_projectiles:
		if is_instance_valid(p) and not p.is_queued_for_deletion():
			count += 1
	return count

static func clear_all_projectiles() -> void:
	for p in _active_projectiles:
		if is_instance_valid(p) and not p.is_queued_for_deletion():
			p.queue_free()
	_active_projectiles.clear()

func setup(direction: Vector2, speed: float = default_speed, damage: float = default_damage, lifetime: float = default_lifetime, max_range: float = default_range) -> void:
	_direction = direction.normalized()
	_speed = speed
	_damage = damage
	max_lifetime = lifetime
	_max_range = max_range
	_lifetime = 0.0
	_distance_travelled = 0.0
	_has_hit = false
	
	# Point projectile in travel direction (laser texture points UP at rotation=0)
	rotation = _direction.angle() + (PI / 2.0)

func _physics_process(delta: float) -> void:
	if _has_hit:
		return
	
	_lifetime += delta
	if _lifetime >= max_lifetime:
		queue_free()
		return
	
	var move_delta: float = _speed * delta
	global_position += _direction * move_delta
	_distance_travelled += move_delta
	
	if _distance_travelled >= _max_range:
		queue_free()

func _on_body_entered(body: Node2D) -> void:
	if _has_hit:
		return
	
	# Check for player collision
	if body.is_in_group("player") or body.has_method("receive_damage"):
		_has_hit = true
		if VFXManager:
			VFXManager.spawn_impact(global_position, -_direction, Color(1.0, 0.4, 0.4))
		# No damage if player is already dead
		if ("_is_dead" in body and body._is_dead) or (body.has_method("is_dead") and body.is_dead()):
			queue_free()
			return
		if body.has_method("receive_damage"):
			body.receive_damage(_damage, global_position)
		queue_free()
		return
	
	# Check for solid obstacle/world collision (Layer 1)
	if body.collision_layer & 1:
		_has_hit = true
		if VFXManager:
			VFXManager.spawn_impact(global_position, -_direction, Color(0.9, 0.3, 0.3))
		queue_free()

func _on_area_entered(area: Area2D) -> void:
	if _has_hit:
		return
	var parent_body = area.get_parent()
	if parent_body and (parent_body.is_in_group("player") or parent_body.has_method("receive_damage")):
		_has_hit = true
		if VFXManager:
			VFXManager.spawn_impact(global_position, -_direction, Color(1.0, 0.4, 0.4))
		if ("_is_dead" in parent_body and parent_body._is_dead) or (parent_body.has_method("is_dead") and parent_body.is_dead()):
			queue_free()
			return
		if parent_body.has_method("receive_damage"):
			parent_body.receive_damage(_damage, global_position)
		queue_free()

