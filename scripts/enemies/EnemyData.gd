## EnemyData.gd
## Resource defining balance and configuration data for enemy types.
class_name EnemyData
extends Resource

@export var enemy_name: String = "Enemy"
@export var max_health: float = 40.0
@export var move_speed: float = 105.0
@export var contact_damage: float = 10.0
@export var score_value: int = 10
@export var xp_value: int = 1
