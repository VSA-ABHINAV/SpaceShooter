## PlayerProjectile.gd
## Projectile fired by player weapons (e.g. Basic Laser).
## Travels straight, hits enemies or solid obstacles, applies damage and frees itself.
class_name PlayerProjectile
extends Area2D

@export var default_speed: float = 700.0
@export var default_damage: float = 20.0
@export var default_range: float = 520.0

var _direction: Vector2 = Vector2.UP
var _speed: float = 700.0
var _damage: float = 20.0
var _max_range: float = 520.0
var _distance_travelled: float = 0.0
var _has_hit: bool = false

func _ready() -> void:
	# Layer 4: PlayerProjectiles (bit 4 -> value 8)
	collision_layer = 8
	# Mask: Layer 1 (World, bit 1 -> 1) + Layer 3 (Enemies, bit 3 -> 4) = 5
	collision_mask = 5
	
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)

func setup(direction: Vector2, speed: float = default_speed, damage: float = default_damage, max_range: float = default_range) -> void:
	_direction = direction.normalized()
	_speed = speed
	_damage = damage
	_max_range = max_range
	_distance_travelled = 0.0
	_has_hit = false
	
	# Point projectile in travel direction (lasers point UP at rotation=0)
	rotation = _direction.angle() + (PI / 2.0)

func _physics_process(delta: float) -> void:
	if _has_hit:
		return
	
	var move_delta: float = _speed * delta
	global_position += _direction * move_delta
	_distance_travelled += move_delta
	
	if _distance_travelled >= _max_range:
		queue_free()

func _on_body_entered(body: Node2D) -> void:
	if _has_hit:
		return
	
	# Check for enemy collision
	if body.is_in_group("enemies") or body.has_method("take_damage"):
		_has_hit = true
		if VFXManager:
			VFXManager.spawn_impact(global_position, -_direction, Color(1.0, 0.9, 0.5))
		if body.has_method("take_damage"):
			body.take_damage(_damage, global_position)
		queue_free()
		return
	
	# Check for solid obstacle/world collision (Layer 1)
	if body.collision_layer & 1:
		_has_hit = true
		if VFXManager:
			VFXManager.spawn_impact(global_position, -_direction, Color(1.0, 0.8, 0.4))
			VFXManager.trigger_shake(0.08)
		queue_free()

func _on_area_entered(area: Area2D) -> void:
	if _has_hit:
		return
	var parent_body = area.get_parent()
	if parent_body and (parent_body.is_in_group("enemies") or parent_body.has_method("take_damage")):
		_has_hit = true
		if VFXManager:
			VFXManager.spawn_impact(global_position, -_direction, Color(1.0, 0.9, 0.5))
		if parent_body.has_method("take_damage"):
			parent_body.take_damage(_damage, global_position)
		queue_free()
