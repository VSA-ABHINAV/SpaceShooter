## Shooter.gd
## Shooter enemy variant.
## Maintains a standoff distance band (240–380 px) from the player and fires
## line-of-sight-gated projectiles.
class_name Shooter
extends EnemyBase

@export var move_speed: float = 85.0
@export var contact_damage: float = 8.0
@export var fire_interval: float = 1.8
@export var standoff_min: float = 240.0
@export var standoff_max: float = 380.0
@export var projectile_speed: float = 320.0
@export var projectile_damage: float = 8.0
@export var projectile_scene: PackedScene = preload("res://Scenes/projectiles/EnemyProjectile.tscn")

@onready var contact_area: Area2D = $ContactArea
@onready var fire_audio: AudioStreamPlayer2D = $FireAudio
@onready var death_audio: AudioStreamPlayer2D = $DeathAudio

var target_player: Node2D = null
var _avoidance: ObstacleAvoidance = ObstacleAvoidance.new()
var _fire_timer: float = 0.0

func _ready() -> void:
	super._ready()
	if enemy_data:
		move_speed = enemy_data.move_speed * speed_multiplier
		contact_damage = enemy_data.contact_damage * damage_multiplier
		projectile_damage = enemy_data.contact_damage * damage_multiplier
	elif health_component:
		health_component.max_health = 30.0 * hp_multiplier
		health_component.reset_health()
	
	# Start with a slight random initial cooldown offset to prevent synchronized bursts
	_fire_timer = randf_range(0.2, fire_interval * 0.8)
	
	if contact_area:
		contact_area.body_entered.connect(_on_contact_area_body_entered)

func _physics_process(delta: float) -> void:
	if _is_dead:
		return
	
	_update_target()
	if not is_instance_valid(target_player) or (target_player.has_method("is_dead") and target_player.is_dead()) or ("_is_dead" in target_player and target_player._is_dead):
		velocity = Vector2.ZERO
		return
	
	var to_player: Vector2 = target_player.global_position - global_position
	var distance: float = to_player.length()
	
	# Rotate nose towards player (SpaceShooterRedux ships point UP at rotation=0)
	if distance > 1.0:
		rotation = to_player.angle() + (PI / 2.0)
	
	# Standoff movement logic
	var space_state: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state if is_inside_tree() else null
	if distance > standoff_max:
		# Too far: pursue with avoidance
		var nav_dir: Vector2 = _avoidance.compute_navigation_direction(
			global_position,
			target_player.global_position,
			space_state,
			delta
		)
		velocity = nav_dir * move_speed if nav_dir != Vector2.ZERO else Vector2.ZERO
	elif distance < standoff_min:
		# Too close: back up away from player
		var retreat_dir: Vector2 = -to_player.normalized()
		velocity = retreat_dir * move_speed
	else:
		# In standoff band: slow down / hover
		velocity = velocity.move_toward(Vector2.ZERO, move_speed * 4.0 * delta)
	
	move_and_slide()
	_check_ongoing_contact()
	
	# Firing logic (LOS-gated)
	_fire_timer -= delta
	if _fire_timer <= 0.0:
		_fire_timer = fire_interval
		_try_fire()

func _try_fire() -> void:
	if _is_dead or not is_instance_valid(target_player) or not projectile_scene:
		return
	if ("_is_dead" in target_player and target_player._is_dead) or (target_player.has_method("is_dead") and target_player.is_dead()):
		return
	
	var space_state: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state if is_inside_tree() else null
	if space_state != null:
		# Must have unobstructed LOS to player (Layer 1 World obstacles block)
		if not TargetingSystem.has_line_of_sight(space_state, global_position, target_player.global_position):
			return
	
	var to_player: Vector2 = (target_player.global_position - global_position).normalized()
	var proj = projectile_scene.instantiate() as EnemyProjectile
	if not proj:
		return
	
	var container = _get_projectile_container()
	container.add_child(proj)
	proj.global_position = global_position
	proj.setup(to_player, projectile_speed, projectile_damage, 3.0, 1200.0)
	
	if fire_audio and AudioManager.is_playback_available():
		fire_audio.play()

func _get_projectile_container() -> Node:
	var tree = get_tree()
	if not tree or not tree.current_scene:
		return self
	var proj_node = tree.current_scene.get_node_or_null("Entities/Projectiles")
	if proj_node:
		return proj_node
	return tree.current_scene

func _update_target() -> void:
	if is_instance_valid(target_player):
		return
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0 and is_instance_valid(players[0]):
		target_player = players[0]

func _check_ongoing_contact() -> void:
	if not contact_area or _is_dead:
		return
	for body in contact_area.get_overlapping_bodies():
		if body.is_in_group("player") and body.has_method("receive_damage"):
			body.receive_damage(contact_damage, global_position)

func _on_contact_area_body_entered(body: Node2D) -> void:
	if _is_dead:
		return
	if body.is_in_group("player") and body.has_method("receive_damage"):
		body.receive_damage(contact_damage, global_position)

func _on_death() -> void:
	if death_audio:
		death_audio.reparent(get_parent())
		if AudioManager.is_playback_available():
			death_audio.play()
		death_audio.finished.connect(death_audio.queue_free)
	queue_free()

