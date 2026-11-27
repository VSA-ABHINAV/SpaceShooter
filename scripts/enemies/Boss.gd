## Boss.gd
## Boss enemy encounter controller extending EnemyBase for Milestone 8.
## Features entry movement, 70 px/s pursuit, 0.8s telegraphed 400 px/s charge,
## 12-projectile radial attack every 4.0s, meteor collision, and milestone HP scaling.
class_name Boss
extends EnemyBase

signal boss_health_changed(current_hp: float, max_hp: float)
signal boss_died_with_milestone(boss: Boss, milestone_diff: int)

enum State { ENTRY, PURSUIT, TELEGRAPH, CHARGE, DEAD }

const BossDataScript = preload("res://scripts/enemies/BossData.gd")
const EnemyProjectileScript = preload("res://scripts/projectiles/EnemyProjectile.gd")
const ProjectileScene = preload("res://Scenes/projectiles/EnemyProjectile.tscn")

@export var boss_data: Resource

@onready var contact_area: Area2D = get_node_or_null("ContactArea")
@onready var sprite: Sprite2D = get_node_or_null("Visual/Sprite2D")

var current_state: State = State.ENTRY
var milestone_difficulty: int = 5
var target_player: Player = null

var move_speed: float = 70.0
var contact_damage: float = 30.0
var charge_speed: float = 400.0
var charge_duration: float = 0.6
var charge_telegraph: float = 0.8
var pursuit_duration: float = 3.0
var radial_interval: float = 4.0
var radial_count: int = 12
var radial_damage: float = 10.0
var radial_speed: float = 180.0

var charge_direction: Vector2 = Vector2.DOWN
var _state_timer: float = 0.0
var _radial_timer: float = 0.0
var _flash_tween: Tween

func _ready() -> void:
	# Ensure default boss data resource if not assigned
	if not boss_data:
		boss_data = preload("res://resources/enemies/BossData.tres")
	enemy_data = boss_data
	
	super._ready()
	add_to_group("bosses")
	
	if contact_area:
		contact_area.body_entered.connect(_on_contact_area_body_entered)
	
	# Configure base parameters from boss_data
	if boss_data:
		move_speed = boss_data.move_speed
		contact_damage = boss_data.contact_damage
		charge_speed = boss_data.charge_speed
		charge_duration = boss_data.charge_duration
		charge_telegraph = boss_data.charge_telegraph
		pursuit_duration = boss_data.pursuit_duration
		radial_interval = boss_data.radial_interval
		radial_count = boss_data.radial_count
		radial_damage = boss_data.radial_damage
		radial_speed = boss_data.radial_speed
	
	setup_milestone(milestone_difficulty)

## Configures the boss for a specific difficulty milestone (Diff 5, 10, 15, etc.).
## Scaling formula per prompt.md §3:
## HP: round(1500 * (1 + 0.10 * (milestone_diff - 5)))
## Contact damage: 30 * (1 + 0.05 * (milestone_diff - 1))
func setup_milestone(milestone_diff: int, player_ref: Player = null) -> void:
	milestone_difficulty = milestone_diff
	if player_ref:
		target_player = player_ref
	elif not target_player:
		target_player = get_tree().get_first_node_in_group("player") as Player
	
	var base_hp: float = 1500.0
	if boss_data and boss_data.max_health > 0.0:
		base_hp = boss_data.max_health
	
	var hp_mult: float = 1.0 + 0.10 * float(maxi(5, milestone_difficulty) - 5)
	var total_hp: float = round(base_hp * hp_mult)
	
	if health_component:
		health_component.max_health = total_hp
		health_component.reset_health()
	
	var dmg_mult: float = 1.0 + 0.05 * float(maxi(1, milestone_difficulty) - 1)
	var base_dmg: float = 30.0
	if boss_data and boss_data.contact_damage > 0.0:
		base_dmg = boss_data.contact_damage
	contact_damage = base_dmg * dmg_mult
	
	move_speed = boss_data.move_speed if boss_data else 70.0
	charge_speed = boss_data.charge_speed if boss_data else 400.0

func _physics_process(delta: float) -> void:
	if _is_dead or current_state == State.DEAD:
		return
	
	if not target_player or not is_instance_valid(target_player):
		target_player = get_tree().get_first_node_in_group("player") as Player
		if not target_player:
			return
	
	if target_player._is_dead:
		stop()
		return
	
	match current_state:
		State.ENTRY:
			_process_entry(delta)
		State.PURSUIT:
			_process_pursuit(delta)
		State.TELEGRAPH:
			_process_telegraph(delta)
		State.CHARGE:
			_process_charge(delta)
	
	# Radial attack cycle runs independently of charge cycle
	_process_radial_attack(delta)

func _process_entry(delta: float) -> void:
	# Move toward player / downward into screen
	var to_player: Vector2 = target_player.global_position - global_position
	var dir: Vector2 = to_player.normalized()
	velocity = dir * move_speed
	move_and_slide()
	
	# Check if on screen or close enough to engage
	if to_player.length() <= 450.0:
		current_state = State.PURSUIT
		_state_timer = 0.0

func _process_pursuit(delta: float) -> void:
	var to_player: Vector2 = target_player.global_position - global_position
	var dir: Vector2 = to_player.normalized()
	velocity = dir * move_speed
	move_and_slide()
	
	# Orient visual toward target
	if visual and dir.length_squared() > 0.001:
		visual.rotation = dir.angle() + (PI / 2.0)
	
	_state_timer += delta
	if _state_timer >= pursuit_duration:
		_state_timer = 0.0
		current_state = State.TELEGRAPH
		# Lock charge direction at telegraph start (does not home during charge)
		charge_direction = (target_player.global_position - global_position).normalized()
		if charge_direction.length_squared() < 0.001:
			charge_direction = Vector2.DOWN
		_set_telegraph_visual(true)
		if AudioManager:
			AudioManager.play_sfx("boss_telegraph", 0.7)

func _process_telegraph(delta: float) -> void:
	# Decelerate / drift during telegraph; direction remains strictly locked
	velocity = velocity.move_toward(Vector2.ZERO, 300.0 * delta)
	move_and_slide()
	
	_state_timer += delta
	if _state_timer >= charge_telegraph:
		_state_timer = 0.0
		_set_telegraph_visual(false)
		current_state = State.CHARGE
		if AudioManager:
			AudioManager.play_sfx("boss_charge", 0.65)
		if VFXManager:
			VFXManager.trigger_shake(0.35)
		velocity = charge_direction * charge_speed
		move_and_slide()

func _process_charge(delta: float) -> void:
	# Dash at 400 px/s in locked direction
	velocity = charge_direction * charge_speed
	move_and_slide()
	
	_state_timer += delta
	if _state_timer >= charge_duration:
		_state_timer = 0.0
		current_state = State.PURSUIT

func _process_radial_attack(delta: float) -> void:
	if current_state == State.ENTRY or current_state == State.DEAD:
		return
	
	_radial_timer += delta
	if _radial_timer >= radial_interval:
		_radial_timer = 0.0
		if _is_on_screen():
			fire_radial_projectiles()

## Fires 12 evenly spaced projectiles in a 360-degree ring per prompt.md §5.
func fire_radial_projectiles() -> void:
	if not ProjectileScene or not is_inside_tree():
		return
	
	if AudioManager:
		AudioManager.play_sfx("boss_radial", 0.8)
	if VFXManager:
		VFXManager.trigger_shake(0.35)
	
	var proj_container: Node = get_parent()
	if not proj_container or not is_instance_valid(proj_container):
		proj_container = self
	
	var count: int = radial_count
	var angle_step: float = (2.0 * PI) / float(count)
	
	for i in range(count):
		var angle: float = float(i) * angle_step
		var dir: Vector2 = Vector2(cos(angle), sin(angle)).normalized()
		var p = ProjectileScene.instantiate()
		if not p:
			continue
		
		# Offset slightly from boss body center (75 px)
		p.global_position = global_position + (dir * 75.0)
		proj_container.add_child(p)
		if p.has_method("setup"):
			p.setup(dir, radial_speed, radial_damage, 4.0, 900.0)

func _is_on_screen() -> bool:
	if not target_player or not is_instance_valid(target_player):
		return false
	return global_position.distance_to(target_player.global_position) <= 750.0

func _set_telegraph_visual(active: bool) -> void:
	if not visual:
		return
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
	
	if active:
		# Bright red-orange warning pulse during telegraph
		visual.modulate = Color(2.5, 0.4, 0.2, 1.0)
		_flash_tween = create_tween().set_loops()
		_flash_tween.tween_property(visual, "modulate", Color(2.8, 1.2, 0.4, 1.0), 0.2)
		_flash_tween.tween_property(visual, "modulate", Color(2.2, 0.3, 0.2, 1.0), 0.2)
	else:
		visual.modulate = Color.WHITE

func _on_contact_area_body_entered(body: Node2D) -> void:
	if _is_dead or current_state == State.ENTRY or current_state == State.DEAD:
		return
	if body is Player:
		var p = body as Player
		if not p._is_dead:
			p.receive_damage(contact_damage, global_position)

func _on_health_damaged(amount: float) -> void:
	super._on_health_damaged(amount)
	if health_component:
		boss_health_changed.emit(health_component.current_health, health_component.max_health)

func _on_health_died() -> void:
	if _is_dead or current_state == State.DEAD:
		return
	current_state = State.DEAD
	
	# Milestone 8: Clear all boss and enemy projectiles immediately on death
	EnemyProjectileScript.clear_all_projectiles()
	
	boss_died_with_milestone.emit(self, milestone_difficulty)
	super._on_health_died()

func stop() -> void:
	velocity = Vector2.ZERO
	current_state = State.DEAD
	_set_telegraph_visual(false)
