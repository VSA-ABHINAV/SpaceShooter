## XPOrb.gd
## Collectable experience orb dropped by defeated enemies.
## Picked up by the player to grant XP towards run progression.
class_name XPOrb
extends Area2D

signal collected(amount: int)

@export var xp_value: int = 10
@export var pickup_radius: float = 16.0
@export var despawn_distance: float = 2400.0 ## Cleanly despawns if player travels >2400px away (matches EnemySpawnManager)
@export var max_lifetime: float = 120.0      ## Maximum lifespan in seconds to prevent unbounded accumulation

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var audio_player: AudioStreamPlayer2D = get_node_or_null("AudioPlayer")

var _is_collected: bool = false
var _progression_manager: Node = null
var _age: float = 0.0
var _cleanup_timer: float = 0.0

func _ready() -> void:
	# Layer 6 (PowerUps / Collectibles = 32), detects Layer 2 (Player = 2)
	collision_layer = 32
	collision_mask = 2
	body_entered.connect(_on_body_entered)
	
	# Gentle scale pulse effect
	if sprite:
		var tween = create_tween().set_loops()
		tween.tween_property(sprite, "scale", Vector2(1.15, 1.15), 0.4).set_trans(Tween.TRANS_SINE)
		tween.tween_property(sprite, "scale", Vector2(0.9, 0.9), 0.4).set_trans(Tween.TRANS_SINE)

func _physics_process(delta: float) -> void:
	if _is_collected:
		return
	
	_age += delta
	if _age >= max_lifetime:
		queue_free()
		return
	
	_cleanup_timer += delta
	if _cleanup_timer >= 0.5:
		_cleanup_timer = 0.0
		var p_pos: Vector2 = Vector2.ZERO
		var has_player: bool = false
		if _progression_manager and "player" in _progression_manager and is_instance_valid(_progression_manager.player):
			p_pos = _progression_manager.player.global_position
			has_player = true
		elif get_tree():
			var p = get_tree().get_first_node_in_group("player") as Node2D
			if is_instance_valid(p):
				p_pos = p.global_position
				has_player = true
		
		if has_player and check_far_despawn(p_pos):
			queue_free()

## Checks if the orb is beyond the safe despawn radius from the player.
func check_far_despawn(player_pos: Vector2) -> bool:
	return global_position.distance_to(player_pos) > despawn_distance

func set_progression_manager(pm: Node) -> void:
	_progression_manager = pm

func _on_body_entered(body: Node2D) -> void:
	if _is_collected:
		return
	if not body.is_in_group("player"):
		return
	
	_is_collected = true
	# Disable collisions immediately to prevent secondary triggers
	collision_shape.set_deferred("disabled", true)
	
	collected.emit(xp_value)
	
	if _progression_manager and _progression_manager.has_method("add_xp"):
		_progression_manager.add_xp(xp_value)
	
	if AudioManager:
		AudioManager.play_sfx("xp_pickup")
	if VFXManager:
		VFXManager.spawn_xp_sparkle(global_position)
	
	# Play collection audio detached if present
	if audio_player and audio_player.stream:
		audio_player.reparent(get_parent())
		if AudioManager.is_playback_available():
			audio_player.play()
		audio_player.finished.connect(audio_player.queue_free)
	
	queue_free()

func is_collected() -> bool:
	return _is_collected

