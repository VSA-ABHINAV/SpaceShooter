## WeaponData.gd
## Resource defining balance configuration for weapons.
class_name WeaponData
extends Resource

@export var weapon_name: String = "Basic Laser"
@export var damage: float = 20.0
@export var fire_interval: float = 2.0 / 3.0 ## Baseline 0.80s (1.25 shots/s); 20% rate increase to ~0.666667s (1.50 shots/s)
@export var range_radius: float = 520.0
@export var projectile_speed: float = 700.0
@export var projectile_count: int = 1
@export var projectile_scene: PackedScene
