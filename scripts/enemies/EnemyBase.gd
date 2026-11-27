## EnemyBase.gd
## Reusable base class for all enemy variants.
## Handles health integration, damage response, hit flash, and lifecycle.
class_name EnemyBase
extends CharacterBody2D

signal enemy_died(enemy: EnemyBase)
signal enemy_damaged(amount: float, current_hp: float, max_hp: float)

@export var enemy_data: EnemyData

@onready var health_component: HealthComponent = $HealthComponent
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var visual: Node2D = $Visual

var _is_dead: bool = false
var _hit_flash_tween: Tween
var hp_multiplier: float = 1.0
var speed_multiplier: float = 1.0
var damage_multiplier: float = 1.0

func _ready() -> void:
	add_to_group("enemies")
	_setup_collision()
	_setup_health()

## Applies difficulty scaling multipliers (Milestone 7).
func apply_difficulty_scaling(hp_mult: float, spd_mult: float, dmg_mult: float) -> void:
	hp_multiplier = hp_mult
	speed_multiplier = spd_mult
	damage_multiplier = dmg_mult
	if health_component and enemy_data:
		health_component.max_health = enemy_data.max_health * hp_multiplier
		health_component.reset_health()
	elif health_component:
		health_component.max_health = health_component.max_health * hp_multiplier
		health_component.reset_health()
	if "move_speed" in self and enemy_data:
		self.move_speed = enemy_data.move_speed * speed_multiplier
	if "contact_damage" in self and enemy_data:
		self.contact_damage = enemy_data.contact_damage * damage_multiplier
	if "projectile_damage" in self and enemy_data:
		self.projectile_damage = enemy_data.contact_damage * damage_multiplier

func _setup_collision() -> void:
	# Layer 3: Enemies (bit 3 -> value 4)
	collision_layer = 4
	# Mask: Layer 1 (World, bit 1 -> 1) + Layer 2 (Player, bit 2 -> 2) = 3
	collision_mask = 3

func _setup_health() -> void:
	if not health_component:
		push_error("[%s] HealthComponent missing!" % name)
		return
	if enemy_data:
		health_component.max_health = enemy_data.max_health * hp_multiplier
		health_component.reset_health()
	health_component.died.connect(_on_health_died)
	health_component.damaged.connect(_on_health_damaged)

func take_damage(amount: float, _source_pos: Vector2 = Vector2.ZERO) -> void:
	if _is_dead:
		return
	if health_component:
		health_component.take_damage(amount)
	_play_hit_flash()

func _play_hit_flash() -> void:
	if not visual:
		return
	if _hit_flash_tween and _hit_flash_tween.is_valid():
		_hit_flash_tween.kill()
	visual.modulate = Color(2.5, 2.5, 2.5, 1.0)
	_hit_flash_tween = create_tween()
	_hit_flash_tween.tween_property(visual, "modulate", Color.WHITE, 0.08)

func _on_health_damaged(amount: float) -> void:
	if health_component:
		enemy_damaged.emit(amount, health_component.current_health, health_component.max_health)

func _on_health_died() -> void:
	if _is_dead:
		return
	_is_dead = true
	remove_from_group("enemies")
	enemy_died.emit(self)
	
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	
	_on_death()

func _on_death() -> void:
	# Clean removal; subclasses can override for death effects/sound
	queue_free()

func is_alive() -> bool:
	return not _is_dead and health_component != null and health_component.is_alive()
