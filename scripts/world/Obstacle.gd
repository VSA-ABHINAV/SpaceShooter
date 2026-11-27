class_name Obstacle
extends StaticBody2D

## Obstacle / Hazard entity.
## Solid static body that deals damage to the Player on contact.

@export var damage_amount: float = 15.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var damage_area: Area2D = $DamageArea
@onready var damage_area_shape: CollisionShape2D = $DamageArea/DamageAreaShape

func _ready() -> void:
	if damage_area:
		damage_area.body_entered.connect(_on_damage_area_body_entered)

func setup(texture: Texture2D, radius: float, damage: float) -> void:
	damage_amount = damage
	if sprite:
		sprite.texture = texture
	
	var body_shape = CircleShape2D.new()
	body_shape.radius = radius
	collision_shape.shape = body_shape
	
	var area_shape = CircleShape2D.new()
	area_shape.radius = radius + 4.0
	damage_area_shape.shape = area_shape

func _on_damage_area_body_entered(body: Node2D) -> void:
	if body is Player:
		body.receive_damage(damage_amount, global_position)
