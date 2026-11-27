## PowerUp.gd
## Collectible power-up entity for Milestone 7.
## Spawns on enemy death, exists on Layer 6 (PowerUps), and awards Shield, Health,
## Double Score, or Speed Boost upon player contact.
## Despawns after 12 seconds or when >2400 px from player. Single-collection guarded.
class_name PowerUp
extends Area2D

signal power_up_collected(type_name: String)

enum Type {
	SHIELD,
	HEALTH,
	DOUBLE_SCORE,
	SPEED
}

@export var power_up_type: Type = Type.SHIELD
@export var despawn_time: float = 12.0       ## Despawns after 12.0s uncollected (prompt.md §6)
@export var despawn_distance: float = 2400.0   ## Despawns if player exceeds 2400px

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var pickup_audio: AudioStreamPlayer2D = $PickupAudio

var _is_collected: bool = false
var _lifetime: float = 0.0
var target_player: Player = null

const TEXTURE_SHIELD = preload("res://SpaceShooterRedux/PNG/Power-ups/powerupBlue_shield.png")
const TEXTURE_HEALTH = preload("res://SpaceShooterRedux/PNG/Power-ups/powerupGreen.png")
const TEXTURE_DOUBLE_SCORE = preload("res://SpaceShooterRedux/PNG/Power-ups/powerupYellow_star.png")
const TEXTURE_SPEED = preload("res://SpaceShooterRedux/PNG/Power-ups/powerupBlue_bolt.png")

func _ready() -> void:
	add_to_group("powerups")
	
	# Layer 6: PowerUps (bit 6 -> value 32)
	collision_layer = 32
	# Mask 2: Player (bit 2 -> value 2)
	collision_mask = 2
	
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	
	_update_visual()
	
	if not target_player:
		target_player = get_tree().get_first_node_in_group("player") as Player

func set_type(type: Type) -> void:
	power_up_type = type
	_update_visual()

func set_type_by_name(type_name: String) -> void:
	match type_name.to_lower():
		"shield": power_up_type = Type.SHIELD
		"health": power_up_type = Type.HEALTH
		"double_score", "score": power_up_type = Type.DOUBLE_SCORE
		"speed", "speed_boost": power_up_type = Type.SPEED
	_update_visual()

func get_type_name() -> String:
	match power_up_type:
		Type.SHIELD: return "shield"
		Type.HEALTH: return "health"
		Type.DOUBLE_SCORE: return "double_score"
		Type.SPEED: return "speed"
	return "shield"

func _update_visual() -> void:
	if not sprite:
		sprite = get_node_or_null("Sprite2D") as Sprite2D
	if not sprite:
		return
	
	match power_up_type:
		Type.SHIELD:
			sprite.texture = TEXTURE_SHIELD
		Type.HEALTH:
			sprite.texture = TEXTURE_HEALTH
		Type.DOUBLE_SCORE:
			sprite.texture = TEXTURE_DOUBLE_SCORE
		Type.SPEED:
			sprite.texture = TEXTURE_SPEED

func _physics_process(delta: float) -> void:
	if _is_collected:
		return
	
	_lifetime += delta
	if _lifetime >= despawn_time:
		queue_free()
		return
	
	if not target_player:
		target_player = get_tree().get_first_node_in_group("player") as Player
	
	if is_instance_valid(target_player):
		if global_position.distance_to(target_player.global_position) >= despawn_distance:
			queue_free()

func _on_body_entered(body: Node2D) -> void:
	_try_collect(body)

func _on_area_entered(area: Area2D) -> void:
	var parent_body = area.get_parent()
	if parent_body is Node2D:
		_try_collect(parent_body)

func _try_collect(collector: Node2D) -> void:
	if _is_collected:
		return
	
	var player_node: Player = null
	if collector is Player:
		player_node = collector
	elif collector.is_in_group("player"):
		player_node = collector as Player
	
	if not player_node or player_node._is_dead:
		return
	
	# Single collection guard
	_is_collected = true
	var type_str: String = get_type_name()
	
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	
	player_node.collect_power_up(type_str)
	power_up_collected.emit(type_str)
	
	if AudioManager:
		AudioManager.play_sfx("powerup_pickup")
	if VFXManager:
		VFXManager.spawn_powerup_sparkle(global_position)
	
	# Minimal pickup feedback
	if pickup_audio:
		if AudioManager.is_playback_available():
			pickup_audio.play()
		# Deferred release after audio finishes or minimal wait
		visible = false
		await get_tree().create_timer(0.2).timeout
	
	queue_free()

func is_collected() -> bool:
	return _is_collected
