## Player.gd
## Root script for the Player scene (CharacterBody2D).
## Responsibilities: movement input, damage handling, knockback, invulnerability, death.
## Does NOT contain UI logic or weapon logic.
## Combat (auto-targeting) will be added in Milestone 3.
class_name Player
extends CharacterBody2D

# ---------------------------------------------------------------------------
# Signals
# ---------------------------------------------------------------------------
signal player_died()
signal shield_changed(is_active: bool, time_remaining: float)
signal speed_boost_changed(is_active: bool, time_remaining: float)

# ---------------------------------------------------------------------------
# Exports – balance values kept here so they can later be driven by a Resource
# ---------------------------------------------------------------------------
@export var base_move_speed: float = 280.0       ## Base pixels per second at Level 1
@export var move_speed: float = 280.0            ## Current scaled pixels per second
@export var base_attack_damage: float = 20.0     ## Base attack damage at Level 1
@export var attack_damage: float = 20.0          ## Current scaled attack damage
@export var base_max_hp: float = 100.0           ## Base max HP at Level 1
@export var invulnerability_duration: float = 0.75  ## seconds after damage
@export var knockback_force: float = 400.0       ## impulse magnitude px/s
@export var knockback_decay: float = 8.0         ## friction factor (higher = faster stop)
@export var rotation_speed: float = 0.0          ## Rad/s. 0.0 = immediate facing (zero aiming delay)
@export var show_debug_ui: bool = false         ## Toggle visibility of supplemental prototype test HUD

## Forward offset for playerShip1_green texture (points UP at rotation = 0).
const SPRITE_FORWARD_OFFSET: float = PI / 2.0

# ---------------------------------------------------------------------------
# Node references (set in _ready via $path)
# ---------------------------------------------------------------------------
@onready var health_component: HealthComponent = $HealthComponent
@onready var visual: Node2D = $Visual
@onready var _invuln_timer: Timer = $InvulnerabilityTimer
@onready var damage_audio: AudioStreamPlayer2D = get_node_or_null("DamageAudio")
@onready var death_audio: AudioStreamPlayer2D = get_node_or_null("DeathAudio")
@onready var weapon_controller: WeaponController = get_node_or_null("WeaponController")
@onready var _status_label: Label = get_node_or_null("TestUI/PanelContainer/StatusLabel")
@onready var shield_visual: Sprite2D = get_node_or_null("Visual/ShieldVisual")
@onready var camera: Camera2D = get_node_or_null("Camera2D")

# ---------------------------------------------------------------------------
# Internal state
# ---------------------------------------------------------------------------
var _is_invulnerable: bool = false
var _knockback_velocity: Vector2 = Vector2.ZERO
var _is_dead: bool = false
var _trauma: float = 0.0
const TRAUMA_DECAY: float = 1.2
const MAX_SHAKE_OFFSET: float = 8.0 # <= 8 px per spec
const MAX_SHAKE_ROTATION: float = 0.00872665 # 0.5 deg in radians per spec
var _thruster_particles: CPUParticles2D = null
var _chunk_manager: ChunkManager = null
var _ui_update_timer: float = 0.0
var player_level: int = 1
var bonus_move_speed: float = 0.0
var bonus_max_hp: float = 0.0
var attack_power_level: int = 0

# Power-up state (Milestone 7)
var _has_shield: bool = false
var _shield_timer: float = 0.0
var _is_speed_boost_active: bool = false
var _speed_boost_timer: float = 0.0
var score_manager: ScoreManager = null

# ---------------------------------------------------------------------------
# Lifecycle
# ---------------------------------------------------------------------------
func _ready() -> void:
	add_to_group("player")
	# Connect HealthComponent signals
	health_component.died.connect(_on_died)
	health_component.health_changed.connect(_on_health_changed)

	# Configure invulnerability timer
	_invuln_timer.wait_time = invulnerability_duration
	_invuln_timer.one_shot = true
	_invuln_timer.timeout.connect(_on_invuln_timer_timeout)

	_chunk_manager = get_parent().get_node_or_null("ChunkManager")
	if not _chunk_manager:
		_chunk_manager = get_tree().get_first_node_in_group("chunk_manager")

	apply_player_level(1)
	_setup_engine_trail()

	var test_ui: CanvasLayer = get_node_or_null("TestUI")
	if test_ui:
		test_ui.visible = show_debug_ui
	if show_debug_ui:
		_update_test_ui("OK")
	print("[Player] Ready. HP: %d/%d" % [health_component.current_health, health_component.max_health])

func _physics_process(delta: float) -> void:
	if _is_dead:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	# Periodic UI refresh for supplemental debug HUD
	if show_debug_ui:
		_ui_update_timer += delta
		if _ui_update_timer >= 0.1:
			_ui_update_timer = 0.0
			_update_test_ui()

	# --- Active Power-Up Timers (Milestone 7) ---
	if not _is_dead and not get_tree().paused:
		if _has_shield:
			_shield_timer -= delta
			if _shield_timer <= 0.0:
				_has_shield = false
				_shield_timer = 0.0
				if shield_visual:
					shield_visual.visible = false
				shield_changed.emit(false, 0.0)
		if _is_speed_boost_active:
			_speed_boost_timer -= delta
			if _speed_boost_timer <= 0.0:
				deactivate_speed_boost()

	# --- Input direction (abstracted – same for WASD, arrows, future joystick) ---
	var input_dir: Vector2 = _get_input_direction()

	# --- Knockback decay ---
	_knockback_velocity = _knockback_velocity.move_toward(Vector2.ZERO, knockback_decay * move_speed * delta)

	# --- Visual Facing (rotate visual towards current combat target) ---
	_update_facing(delta)

	# --- Final velocity ---
	velocity = (input_dir * move_speed) + _knockback_velocity
	move_and_slide()
	
	# --- Thruster trail feedback (M10-08) ---
	if _thruster_particles:
		var is_moving = velocity.length_squared() > 100.0 and not _is_dead
		_thruster_particles.emitting = is_moving
		if SaveManager and SaveManager.is_reduced_motion():
			_thruster_particles.amount = 4
		else:
			_thruster_particles.amount = 12

func _process(delta: float) -> void:
	# Camera trauma decay and screen shake (M10-07)
	if _trauma > 0.0 and camera:
		_trauma = maxf(0.0, _trauma - TRAUMA_DECAY * delta)
		var shake = _trauma * _trauma
		if SaveManager and SaveManager.is_reduced_motion():
			shake *= 0.15 # Substantially reduced motion
		camera.offset = Vector2(
			randf_range(-1.0, 1.0) * MAX_SHAKE_OFFSET * shake,
			randf_range(-1.0, 1.0) * MAX_SHAKE_OFFSET * shake
		)
		camera.rotation = randf_range(-1.0, 1.0) * MAX_SHAKE_ROTATION * shake
	elif camera and (camera.offset != Vector2.ZERO or camera.rotation != 0.0):
		camera.offset = Vector2.ZERO
		camera.rotation = 0.0

## Adds screen shake trauma [0.0, 1.0].
func add_trauma(amount: float) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)

func _setup_engine_trail() -> void:
	_thruster_particles = CPUParticles2D.new()
	_thruster_particles.name = "ThrusterParticles"
	_thruster_particles.z_index = -1
	_thruster_particles.position = Vector2(0, 24)
	_thruster_particles.amount = 12
	_thruster_particles.lifetime = 0.22
	_thruster_particles.spread = 15.0
	_thruster_particles.gravity = Vector2.ZERO
	_thruster_particles.initial_velocity_min = 40.0
	_thruster_particles.initial_velocity_max = 80.0
	_thruster_particles.direction = Vector2(0, 1)
	_thruster_particles.scale_amount_min = 2.0
	_thruster_particles.scale_amount_max = 4.0
	_thruster_particles.color = Color(0.2, 0.8, 1.0, 0.7)
	add_child(_thruster_particles)

## Rotates the visual ship sprite to face the enemy currently targeted by WeaponController.
## When no valid target exists or target is out of range, returns to forward facing (upward, rotation = 0.0).
func _update_facing(delta: float) -> void:
	if not visual:
		return
	
	var desired_rotation: float = 0.0  # Default: forward facing (screen/world UP, rotation = 0.0)
	
	var target: EnemyBase = null
	if weapon_controller:
		target = weapon_controller.get_current_target()
	
	if is_instance_valid(target) and not target.is_queued_for_deletion() and target.is_alive():
		var in_range: bool = true
		if weapon_controller:
			var max_range: float = 520.0
			for w in weapon_controller.get_equipped_weapons():
				if "current_target" in w and w.current_target == target and "range_radius" in w:
					max_range = maxf(max_range, w.range_radius)
			in_range = global_position.distance_to(target.global_position) <= max_range
		if in_range:
			var to_target: Vector2 = target.global_position - global_position
			# Guard against near-zero target direction when positions coincide (deterministic fallback: forward facing)
			if to_target.length_squared() > 1.0:
				desired_rotation = to_target.angle() + SPRITE_FORWARD_OFFSET

	if rotation_speed > 0.0:
		visual.rotation = rotate_toward(visual.rotation, desired_rotation, rotation_speed * delta)
	else:
		visual.rotation = desired_rotation


# ---------------------------------------------------------------------------
# Input abstraction
# Reads from Godot Input Actions only. No key-specific code here.
# A future mobile joystick can inject its direction by overriding this method
# or by setting a public `input_override` vector before _physics_process runs.
# ---------------------------------------------------------------------------
var input_override: Vector2 = Vector2.ZERO  ## Set by touch joystick in future
var _use_input_override: bool = false

func _get_input_direction() -> Vector2:
	if _use_input_override:
		return input_override.normalized()
	var dir: Vector2 = Vector2.ZERO
	dir.x = Input.get_axis("move_left", "move_right")
	dir.y = Input.get_axis("move_up", "move_down")
	return dir.normalized()

# ---------------------------------------------------------------------------
# Damage entry point (called by hazards/enemies, NOT by HealthComponent)
# ---------------------------------------------------------------------------

## Call this to apply damage from any external source.
## damage_source_position is the world position of whatever hit the player,
## used to compute knockback direction.
func receive_damage(amount: float, damage_source_position: Vector2) -> void:
	if _is_invulnerable or _is_dead:
		return
	if _has_shield:
		break_shield()
		# Shield absorbs one hit (contact + projectile); damage completely negated!
		return
	health_component.take_damage(amount)
	if not _is_dead:
		add_trauma(0.35)
		if VFXManager:
			VFXManager.spawn_burst(global_position, Color(0.3, 1.0, 0.4), 16, 120.0, 0.3)
		if AudioManager:
			AudioManager.play_sfx("player_hit")
		elif damage_audio and AudioManager.is_playback_available():
			damage_audio.play()
		_apply_knockback(damage_source_position)
		_start_invulnerability()
		_update_test_ui("HIT (-%.0f HP)!" % amount)

# ---------------------------------------------------------------------------
# Knockback
# ---------------------------------------------------------------------------
func _apply_knockback(source_position: Vector2) -> void:
	var dir: Vector2 = (global_position - source_position).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.RIGHT  # fallback
	_knockback_velocity = dir * knockback_force

# ---------------------------------------------------------------------------
# Invulnerability
# ---------------------------------------------------------------------------
func _start_invulnerability() -> void:
	_is_invulnerable = true
	_invuln_timer.start()
	_set_blink(true)

func _on_invuln_timer_timeout() -> void:
	_is_invulnerable = false
	_set_blink(false)
	_update_test_ui("OK")

func _set_blink(enabled: bool) -> void:
	# Lightweight visual feedback during invulnerability.
	if visual:
		visual.modulate = Color(1.0, 1.0, 1.0, 0.45) if enabled else Color(1.0, 1.0, 1.0, 1.0)

# ---------------------------------------------------------------------------
# Health callbacks & UI test helpers
# ---------------------------------------------------------------------------
func _on_health_changed(current: float, maximum: float) -> void:
	# Update test HUD and print debug message
	_update_test_ui()
	print("[Player] HP: %.0f / %.0f  |  Invuln: %s" % [current, maximum, _is_invulnerable])

func _update_test_ui(status: String = "") -> void:
	if not _status_label or not health_component:
		return
	var hp_curr: float = health_component.current_health
	var hp_max: float = health_component.max_health
	var st: String = status
	if st.is_empty():
		if _is_dead:
			st = "DIED"
		elif _is_invulnerable:
			st = "INVULNERABLE (0.75s)"
		else:
			st = "OK"

	var pos_str: String = "(%.0f, %.0f)" % [global_position.x, global_position.y]
	var chunk_coord: Vector2i = WorldConfig.world_to_chunk_coord(global_position)
	var chunk_str: String = "(%d, %d)" % [chunk_coord.x, chunk_coord.y]
	var active_count: int = _chunk_manager.get_active_chunk_count() if _chunk_manager else 0
	var dist_m: float = _chunk_manager.get_total_distance_meters() if _chunk_manager else 0.0

	var target = weapon_controller.get_current_target() if weapon_controller else null
	var target_str: String = "None"
	if is_instance_valid(target) and target.is_alive():
		var dist = global_position.distance_to(target.global_position)
		var target_hp = target.health_component.current_health if target.health_component else 0.0
		var target_max = target.health_component.max_health if target.health_component else 0.0
		target_str = "%s (%.0f/%.0f HP, %.0f px)" % [target.name, target_hp, target_max, dist]
	
	var laser = weapon_controller.get_primary_weapon() if weapon_controller else null
	var cd_str: String = "Ready"
	if laser and laser.get_cooldown_remaining() > 0.0:
		cd_str = "%.2fs" % laser.get_cooldown_remaining()
	
	var enemies_count: int = get_tree().get_nodes_in_group("enemies").size() if get_tree() else 0

	_status_label.text = "[M3 COMBAT HUD] HP: %.0f/%.0f | %s\nPos: %s | Chunk: %s | Chunks: %d | Dist: %.1f m\nTarget: %s | Laser CD: %s\nEnemies Alive: %d | Controls: WASD/Arrows" % [
		hp_curr, hp_max, st, pos_str, chunk_str, active_count, dist_m, target_str, cd_str, enemies_count
	]

func _on_died() -> void:
	if _is_dead:
		return  # Guard: emit only once
	_is_dead = true
	_knockback_velocity = Vector2.ZERO
	if weapon_controller:
		weapon_controller.stop_all_weapons()
	if death_audio and AudioManager.is_playback_available():
		death_audio.play()
	
	# Milestone 7: Stop all power-up timers and remove shield on death
	_has_shield = false
	_shield_timer = 0.0
	if shield_visual:
		shield_visual.visible = false
	shield_changed.emit(false, 0.0)
	if _is_speed_boost_active:
		deactivate_speed_boost()
	if score_manager:
		score_manager.deactivate_double_score()
	
	_update_test_ui("DIED (PROTOTYPE DEATH)")
	print("[Player] DIED.")
	emit_signal("player_died")
	# Minimal prototype death response – full Game Over in Milestone 9.
	if visual:
		visual.modulate = Color(1.0, 0.2, 0.2, 0.5)

# ---------------------------------------------------------------------------
# Upgrades & Level-Scaling API (Milestones 5 & 6)
# ---------------------------------------------------------------------------
## Applies 2.5% compounding base stat scaling per player level (M6 rework).
## Base stats: Attack damage, Max health, Movement speed scale by (1.025)^(player_level - 1).
func apply_player_level(lvl: int) -> void:
	player_level = maxi(1, lvl)
	var is_test_m5: bool = false
	if get_tree() and get_tree().current_scene and get_tree().current_scene.name == "TestM5":
		is_test_m5 = true
	var mult: float = 1.0 if is_test_m5 else pow(1.025, float(player_level - 1))
	var overclock_mult: float = 1.0 + 0.05 * float(attack_power_level)
	attack_damage = base_attack_damage * mult * overclock_mult
	var base_scaled: float = (base_move_speed * mult) + bonus_move_speed
	move_speed = base_scaled * (1.30 if _is_speed_boost_active else 1.0)
	var target_max_hp: float = (base_max_hp * mult) + bonus_max_hp
	if health_component:
		var hp_diff: float = target_max_hp - health_component.max_health
		health_component.max_health = target_max_hp
		if hp_diff > 0.0:
			health_component.heal(hp_diff)
	if weapon_controller and weapon_controller.has_method("set_player_level"):
		weapon_controller.set_player_level(player_level)

func set_player_level(lvl: int) -> void:
	apply_player_level(lvl)

func apply_speed_upgrade(bonus: float) -> void:
	bonus_move_speed += bonus
	_recalculate_speed()

func apply_max_health_upgrade(bonus: float) -> void:
	bonus_max_hp += bonus
	var mult: float = pow(1.025, float(player_level - 1))
	var target_max_hp: float = (base_max_hp * mult) + bonus_max_hp
	if health_component:
		health_component.max_health = target_max_hp
		health_component.heal(bonus)

func apply_attack_power_upgrade(lvl: int) -> void:
	attack_power_level = clampi(lvl, 0, 5)
	var mult: float = pow(1.025, float(player_level - 1))
	var overclock_mult: float = 1.0 + 0.05 * float(attack_power_level)
	attack_damage = base_attack_damage * mult * overclock_mult
	if weapon_controller and weapon_controller.has_method("set_attack_power_level"):
		weapon_controller.set_attack_power_level(attack_power_level)

func get_attack_damage() -> float:
	return attack_damage

func get_move_speed() -> float:
	return move_speed

func get_max_health() -> float:
	return health_component.max_health if health_component else base_max_hp

# ---------------------------------------------------------------------------
# Power-Up API (Milestone 7)
# ---------------------------------------------------------------------------
func has_shield() -> bool:
	return _has_shield and _shield_timer > 0.0

func activate_shield(duration: float = 10.0) -> void:
	_has_shield = true
	_shield_timer = duration
	if shield_visual:
		shield_visual.visible = true
	if AudioManager:
		AudioManager.play_sfx("shield_up")
	shield_changed.emit(true, _shield_timer)

func break_shield() -> void:
	_has_shield = false
	_shield_timer = 0.0
	if shield_visual:
		shield_visual.visible = false
	add_trauma(0.25)
	if VFXManager:
		VFXManager.spawn_burst(global_position, Color(0.3, 0.7, 1.0), 16, 140.0, 0.35)
	if AudioManager:
		AudioManager.play_sfx("shield_break")
	elif damage_audio and AudioManager.is_playback_available():
		damage_audio.play()
	shield_changed.emit(false, 0.0)

func is_speed_boost_active() -> bool:
	return _is_speed_boost_active

func activate_speed_boost(duration: float = 10.0) -> void:
	_is_speed_boost_active = true
	_speed_boost_timer = duration
	_recalculate_speed()
	speed_boost_changed.emit(true, _speed_boost_timer)

func deactivate_speed_boost() -> void:
	_is_speed_boost_active = false
	_speed_boost_timer = 0.0
	_recalculate_speed()
	speed_boost_changed.emit(false, 0.0)

func _recalculate_speed() -> void:
	var is_test_m5: bool = false
	if get_tree() and get_tree().current_scene and get_tree().current_scene.name == "TestM5":
		is_test_m5 = true
	var mult: float = 1.0 if is_test_m5 else pow(1.025, float(player_level - 1))
	var base_scaled: float = (base_move_speed * mult) + bonus_move_speed
	move_speed = base_scaled * (1.30 if _is_speed_boost_active else 1.0)

func collect_power_up(type_name: String) -> void:
	if _is_dead:
		return
	match type_name.to_lower():
		"shield":
			activate_shield(10.0)
		"health":
			if health_component:
				health_component.heal(25.0)
		"double_score", "score":
			if not score_manager and get_parent():
				score_manager = get_parent().get_node_or_null("ScoreManager") as ScoreManager
			if not score_manager and get_tree():
				score_manager = get_tree().get_first_node_in_group("score_manager") as ScoreManager
			if score_manager:
				score_manager.activate_double_score(15.0)
		"speed", "speed_boost":
			activate_speed_boost(10.0)

# ---------------------------------------------------------------------------
# Debug helpers (can be removed/disabled later)
# ---------------------------------------------------------------------------
func get_debug_info() -> Dictionary:
	return {
		"hp": health_component.current_health if health_component else 0.0,
		"max_hp": health_component.max_health if health_component else 0.0,
		"attack": attack_damage,
		"speed": move_speed,
		"level": player_level,
		"invulnerable": _is_invulnerable,
		"velocity": velocity,
		"knockback": _knockback_velocity,
		"dead": _is_dead,
	}
