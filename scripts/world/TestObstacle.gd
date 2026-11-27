## TestObstacle.gd
## PROTOTYPE / MILESTONE 1 ONLY — not intended as final obstacle implementation.
## A static hazard that damages the Player on contact.
## Demonstrates: collision detection, damage, knockback, invulnerability.
## The DamageArea child's body_entered signal is connected in _ready().
class_name TestObstacle
extends StaticBody2D

@export var damage_amount: float = 15.0

func _ready() -> void:
	var damage_area: Area2D = $DamageArea
	damage_area.body_entered.connect(_on_damage_area_body_entered)

func _on_damage_area_body_entered(body: Node2D) -> void:
	if body is Player:
		body.receive_damage(damage_amount, global_position)
