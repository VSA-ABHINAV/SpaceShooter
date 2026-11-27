## BossData.gd
## Configuration resource for Boss encounters extending EnemyData.
class_name BossData
extends EnemyData

@export var charge_speed: float = 400.0
@export var charge_duration: float = 0.6
@export var charge_telegraph: float = 0.8
@export var pursuit_duration: float = 3.0
@export var radial_interval: float = 4.0
@export var radial_count: int = 12
@export var radial_damage: float = 10.0
@export var radial_speed: float = 180.0
@export var boss_scale: float = 2.2
