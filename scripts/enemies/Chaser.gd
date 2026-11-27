## Chaser.gd
## Chaser enemy variant.
## Relentlessly pursues the player at a steady speed and deals contact damage.
class_name Chaser
extends EnemyBase

@export var move_speed: float = 105.0
@export var contact_damage: float = 10.0

@onready var contact_area: Area2D = $ContactArea
@onready var death_audio: AudioStreamPlayer2D = $DeathAudio

var target_player: Node2D = null
var _avoidance: ObstacleAvoidance = ObstacleAvoidance.new()

func _ready() -> void:
	super._ready()
	if enemy_data:
		move_speed = enemy_data.move_speed * speed_multiplier
		contact_damage = enemy_data.contact_damage * damage_multiplier
	elif health_component:
		health_component.max_health = 40.0 * hp_multiplier
		health_component.reset_health()
	
	if contact_area:
		contact_area.body_entered.connect(_on_contact_area_body_entered)

func _physics_process(delta: float) -> void:
	if _is_dead:
		return
	
	_update_target()
	if is_instance_valid(target_player):
		var to_target: Vector2 = target_player.global_position - global_position
		var distance: float = to_target.length()
		
		if distance > 10.0:
			var space_state: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
			var nav_direction: Vector2 = _avoidance.compute_navigation_direction(
				global_position,
				target_player.global_position,
				space_state,
				delta
			)
			if nav_direction != Vector2.ZERO:
				velocity = nav_direction * move_speed
				# Point spaceship nose toward movement direction (SpaceShooterRedux ships point UP at rotation=0)
				rotation = nav_direction.angle() + (PI / 2.0)
			else:
				velocity = Vector2.ZERO
		else:
			velocity = Vector2.ZERO
		
		move_and_slide()
		_check_ongoing_contact()
	else:
		velocity = Vector2.ZERO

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
