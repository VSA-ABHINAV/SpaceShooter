## WeaponController.gd
## Attached to Player to manage attack modes, mode-based weapon inventory,
## Tab cycling (Rapid <-> Spread), Combined mode, targeting queries, and firing loops.
class_name WeaponController
extends Node2D

signal mode_equipped(mode_id: String)
signal mode_changed(new_mode: String)
signal weapon_equipped(weapon_id: String, weapon_node: Node2D) # backward compatibility signal
signal focus_target_changed(target: EnemyBase)

const FocusReticleScript = preload("res://scripts/ui/FocusReticle.gd")

@onready var basic_laser: BasicLaser = get_node_or_null("BasicLaser")
var rapid_laser: RapidLaser = null
var spread_shot: SpreadShot = null
var focus_reticle: Node2D = null

var _available_modes: Array[String] = []
var _active_mode: String = "basic_laser"
var _is_basic_removed: bool = false
var _is_stopped: bool = false
var _player_level: int = 1
var attack_power_level: int = 0
var _focus_target: EnemyBase = null

func _ready() -> void:
	if not focus_reticle:
		focus_reticle = FocusReticleScript.new()
		focus_reticle.name = "FocusReticle"
		add_child(focus_reticle)
	_init_starter_mode()

func _init_starter_mode() -> void:
	if not basic_laser:
		var laser_scene = load("res://Scenes/weapons/BasicLaser.tscn") as PackedScene
		if laser_scene:
			basic_laser = laser_scene.instantiate() as BasicLaser
			add_child(basic_laser)
	
	if basic_laser and not _available_modes.has("basic_laser") and not _is_basic_removed:
		_available_modes.append("basic_laser")
		_active_mode = "basic_laser"
		_apply_active_mode()

func _unhandled_input(event: InputEvent) -> void:
	if _is_stopped:
		return
	if event.is_action_pressed("cycle_mode") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_TAB):
		if not _available_modes.has("basic_laser") and _available_modes.size() > 1:
			cycle_mode()
			get_viewport().set_input_as_handled()

## Returns the current active attack mode ID ("basic_laser", "rapid_laser", "spread_shot", "combined").
func active_mode() -> String:
	return _active_mode

## Returns list of currently available/selectable attack mode IDs.
func get_available_modes() -> Array[String]:
	return _available_modes.duplicate()

## Returns whether a specific mode is currently unlocked and available.
func has_mode(mode_id: String) -> bool:
	if mode_id == "combined":
		return _available_modes.has("combined")
	if _available_modes.has("combined"):
		return mode_id in ["rapid_laser", "spread_shot"]
	return _available_modes.has(mode_id)

## Equips and activates an attack mode.
## If equipping Rapid or Spread, Basic Laser is converted into the chosen ability for the remainder of the run.
## If equipping Combined, separate Rapid and Spread modes are merged, leaving only Combined.
func equip_mode(mode_id: String) -> bool:
	if _is_stopped:
		return false
	
	match mode_id:
		"basic_laser":
			if not _is_basic_removed and not _available_modes.has("basic_laser"):
				_ensure_weapon_node("basic_laser")
				_available_modes.append("basic_laser")
				_active_mode = "basic_laser"
				_apply_active_mode()
				mode_equipped.emit("basic_laser")
				mode_changed.emit(_active_mode)
				return true
			return false
			
		"rapid_laser":
			_remove_basic_laser_permanently()
			_ensure_weapon_node("rapid_laser")
			if not _available_modes.has("rapid_laser") and not _available_modes.has("combined"):
				_available_modes.append("rapid_laser")
			if not _available_modes.has("combined"):
				_active_mode = "rapid_laser"
			_apply_active_mode()
			print("[WeaponController] Equipped mode 'rapid_laser' (Basic converted). Available modes: %s" % str(_available_modes))
			mode_equipped.emit("rapid_laser")
			weapon_equipped.emit("rapid_laser", rapid_laser)
			mode_changed.emit(_active_mode)
			return true
			
		"spread_shot":
			_remove_basic_laser_permanently()
			_ensure_weapon_node("spread_shot")
			if not _available_modes.has("spread_shot") and not _available_modes.has("combined"):
				_available_modes.append("spread_shot")
			if not _available_modes.has("combined"):
				_active_mode = "spread_shot"
			_apply_active_mode()
			print("[WeaponController] Equipped mode 'spread_shot' (Basic converted). Available modes: %s" % str(_available_modes))
			mode_equipped.emit("spread_shot")
			weapon_equipped.emit("spread_shot", spread_shot)
			mode_changed.emit(_active_mode)
			return true
			
		"combined":
			_remove_basic_laser_permanently()
			_ensure_weapon_node("rapid_laser")
			_ensure_weapon_node("spread_shot")
			_available_modes.clear()
			_available_modes.append("combined")
			_active_mode = "combined"
			if is_instance_valid(rapid_laser):
				rapid_laser.set_combined_mode(true)
			if is_instance_valid(spread_shot):
				spread_shot.set_combined_mode(true)
			_apply_active_mode()
			print("[WeaponController] ACTIVATED COMBINED MODE! Separate modes merged. Components deal 60% (0.6x) damage.")
			mode_equipped.emit("combined")
			mode_changed.emit(_active_mode)
			return true

	return false

## Cycles between unlocked modes (e.g. Rapid -> Spread -> Rapid).
## Only functional when Basic Laser has been removed and multiple modes are available.
func cycle_mode() -> String:
	if _is_stopped or _available_modes.size() <= 1:
		return _active_mode
	
	var cur_idx = _available_modes.find(_active_mode)
	if cur_idx == -1:
		cur_idx = 0
	var next_idx = (cur_idx + 1) % _available_modes.size()
	_active_mode = _available_modes[next_idx]
	_apply_active_mode()
	print("[WeaponController] Mode cycled to '%s'" % _active_mode)
	mode_changed.emit(_active_mode)
	return _active_mode

func _remove_basic_laser_permanently() -> void:
	if _available_modes.has("basic_laser"):
		_available_modes.erase("basic_laser")
	_is_basic_removed = true
	if is_instance_valid(basic_laser):
		basic_laser.stop()
		basic_laser.queue_free()
		basic_laser = null

func _physics_process(_delta: float) -> void:
	if _focus_target != null:
		if not is_instance_valid(_focus_target) or _focus_target.is_queued_for_deletion() or not _focus_target.is_alive():
			clear_focus_target()
		elif focus_reticle:
			focus_reticle.is_engaged = is_focus_target_engaged()

func _ensure_weapon_node(mode_id: String) -> void:
	match mode_id:
		"basic_laser":
			if not is_instance_valid(basic_laser):
				var scene = load("res://Scenes/weapons/BasicLaser.tscn") as PackedScene
				if scene:
					basic_laser = scene.instantiate() as BasicLaser
					add_child(basic_laser)
					if basic_laser.has_method("set_player_level"):
						basic_laser.set_player_level(_player_level)
					if basic_laser.has_method("set_attack_power_level"):
						basic_laser.set_attack_power_level(attack_power_level)
		"rapid_laser":
			if not is_instance_valid(rapid_laser):
				var scene = load("res://Scenes/weapons/RapidLaser.tscn") as PackedScene
				if scene:
					rapid_laser = scene.instantiate() as RapidLaser
					add_child(rapid_laser)
					if rapid_laser.has_method("set_player_level"):
						rapid_laser.set_player_level(_player_level)
					if rapid_laser.has_method("set_attack_power_level"):
						rapid_laser.set_attack_power_level(attack_power_level)
		"spread_shot":
			if not is_instance_valid(spread_shot):
				var scene = load("res://Scenes/weapons/SpreadShot.tscn") as PackedScene
				if scene:
					spread_shot = scene.instantiate() as SpreadShot
					add_child(spread_shot)
					if spread_shot.has_method("set_player_level"):
						spread_shot.set_player_level(_player_level)
					if spread_shot.has_method("set_attack_power_level"):
						spread_shot.set_attack_power_level(attack_power_level)

## Sets the player level across all equipped/active weapon modes (compounding base stat scaling).
func set_player_level(lvl: int) -> void:
	_player_level = maxi(1, lvl)
	if is_instance_valid(basic_laser) and basic_laser.has_method("set_player_level"):
		basic_laser.set_player_level(_player_level)
	if is_instance_valid(rapid_laser) and rapid_laser.has_method("set_player_level"):
		rapid_laser.set_player_level(_player_level)
	if is_instance_valid(spread_shot) and spread_shot.has_method("set_player_level"):
		spread_shot.set_player_level(_player_level)

## Sets the Weapon Overclock attack power tier (0..5, +5% damage per stack, M10 Rework R2).
func set_attack_power_level(lvl: int) -> void:
	attack_power_level = clampi(lvl, 0, 5)
	if is_instance_valid(basic_laser) and basic_laser.has_method("set_attack_power_level"):
		basic_laser.set_attack_power_level(attack_power_level)
	if is_instance_valid(rapid_laser) and rapid_laser.has_method("set_attack_power_level"):
		rapid_laser.set_attack_power_level(attack_power_level)
	if is_instance_valid(spread_shot) and spread_shot.has_method("set_attack_power_level"):
		spread_shot.set_attack_power_level(attack_power_level)

# ---------------------------------------------------------------------------
# Focus Targeting API (M10 Rework R3)
# ---------------------------------------------------------------------------
func set_focus_target(enemy: EnemyBase) -> void:
	if _focus_target == enemy:
		return
	if is_instance_valid(_focus_target):
		if _focus_target.enemy_died.is_connected(_on_focus_target_died):
			_focus_target.enemy_died.disconnect(_on_focus_target_died)
		if _focus_target.tree_exiting.is_connected(_on_focus_target_died):
			_focus_target.tree_exiting.disconnect(_on_focus_target_died)
	_focus_target = enemy
	if is_instance_valid(_focus_target):
		if not _focus_target.enemy_died.is_connected(_on_focus_target_died):
			_focus_target.enemy_died.connect(_on_focus_target_died)
		if not _focus_target.tree_exiting.is_connected(_on_focus_target_died):
			_focus_target.tree_exiting.connect(_on_focus_target_died)
	if focus_reticle:
		focus_reticle.set_target(_focus_target)
	focus_target_changed.emit(_focus_target)

func clear_focus_target() -> void:
	if is_instance_valid(_focus_target):
		if _focus_target.enemy_died.is_connected(_on_focus_target_died):
			_focus_target.enemy_died.disconnect(_on_focus_target_died)
		if _focus_target.tree_exiting.is_connected(_on_focus_target_died):
			_focus_target.tree_exiting.disconnect(_on_focus_target_died)
	_focus_target = null
	if focus_reticle:
		focus_reticle.set_target(null)
	focus_target_changed.emit(null)

func get_focus_target() -> EnemyBase:
	if _focus_target != null:
		if not is_instance_valid(_focus_target) or _focus_target.is_queued_for_deletion() or not _focus_target.is_alive():
			clear_focus_target()
	return _focus_target

func has_focus_target() -> bool:
	return get_focus_target() != null

func is_focus_target_engaged() -> bool:
	var ft = get_focus_target()
	if not ft:
		return false
	match _active_mode:
		"basic_laser":
			return is_instance_valid(basic_laser) and basic_laser.current_target == ft
		"rapid_laser":
			return is_instance_valid(rapid_laser) and rapid_laser.current_target == ft
		"spread_shot":
			return is_instance_valid(spread_shot) and spread_shot.current_target == ft
		"combined":
			var r_eng = is_instance_valid(rapid_laser) and rapid_laser.current_target == ft
			var s_eng = is_instance_valid(spread_shot) and spread_shot.current_target == ft
			return r_eng or s_eng
	return false

func _on_focus_target_died(_dummy = null) -> void:
	clear_focus_target()

## Sets the ability level (1..7) for an unlocked ability mode.
func set_ability_level(ability_id: String, lvl: int) -> void:
	match ability_id:
		"rapid_laser":
			_ensure_weapon_node("rapid_laser")
			if is_instance_valid(rapid_laser):
				rapid_laser.set_ability_level(lvl)
		"spread_shot":
			_ensure_weapon_node("spread_shot")
			if is_instance_valid(spread_shot):
				spread_shot.set_ability_level(lvl)

## Gets the ability level for an ability mode (0 if locked or N/A).
func get_ability_level(ability_id: String) -> int:
	match ability_id:
		"rapid_laser":
			return rapid_laser.get_ability_level() if is_instance_valid(rapid_laser) else 0
		"spread_shot":
			return spread_shot.get_ability_level() if is_instance_valid(spread_shot) else 0
		"basic_laser":
			return 0
	return 0

func _apply_active_mode() -> void:
	if _is_stopped:
		return
	
	match _active_mode:
		"basic_laser":
			if is_instance_valid(basic_laser):
				basic_laser.set_physics_process(true)
			if is_instance_valid(rapid_laser):
				rapid_laser.set_physics_process(false)
			if is_instance_valid(spread_shot):
				spread_shot.set_physics_process(false)
		"rapid_laser":
			if is_instance_valid(basic_laser):
				basic_laser.set_physics_process(false)
			if is_instance_valid(rapid_laser):
				rapid_laser.set_physics_process(true)
			if is_instance_valid(spread_shot):
				spread_shot.set_physics_process(false)
		"spread_shot":
			if is_instance_valid(basic_laser):
				basic_laser.set_physics_process(false)
			if is_instance_valid(rapid_laser):
				rapid_laser.set_physics_process(false)
			if is_instance_valid(spread_shot):
				spread_shot.set_physics_process(true)
		"combined":
			if is_instance_valid(basic_laser):
				basic_laser.set_physics_process(false)
			if is_instance_valid(rapid_laser):
				rapid_laser.set_physics_process(true)
			if is_instance_valid(spread_shot):
				spread_shot.set_physics_process(true)

func get_current_target() -> EnemyBase:
	if _is_stopped:
		return null
	
	match _active_mode:
		"basic_laser":
			if is_instance_valid(basic_laser) and is_instance_valid(basic_laser.current_target) and basic_laser.current_target.is_alive():
				return basic_laser.current_target
		"rapid_laser":
			if is_instance_valid(rapid_laser) and is_instance_valid(rapid_laser.current_target) and rapid_laser.current_target.is_alive():
				return rapid_laser.current_target
		"spread_shot":
			if is_instance_valid(spread_shot) and is_instance_valid(spread_shot.current_target) and spread_shot.current_target.is_alive():
				return spread_shot.current_target
		"combined":
			var t1 = rapid_laser.current_target if is_instance_valid(rapid_laser) else null
			var t2 = spread_shot.current_target if is_instance_valid(spread_shot) else null
			var valid1 = is_instance_valid(t1) and t1.is_alive()
			var valid2 = is_instance_valid(t2) and t2.is_alive()
			if valid1 and valid2:
				var d1 = global_position.distance_to(t1.global_position)
				var d2 = global_position.distance_to(t2.global_position)
				return t1 if d1 <= d2 else t2
			elif valid1:
				return t1
			elif valid2:
				return t2
	return null

func get_target_distance() -> float:
	var target = get_current_target()
	if is_instance_valid(target):
		return global_position.distance_to(target.global_position)
	return 0.0

## Stops all equipped weapons and disables weapon processing.
func stop_all_weapons() -> void:
	_is_stopped = true
	clear_focus_target()
	if is_instance_valid(basic_laser):
		basic_laser.stop()
	if is_instance_valid(rapid_laser):
		rapid_laser.stop()
	if is_instance_valid(spread_shot):
		spread_shot.stop()
	for child in get_children():
		if is_instance_valid(child) and child.has_method("stop"):
			child.stop()

func is_stopped() -> bool:
	return _is_stopped

func is_basic_removed() -> bool:
	return _is_basic_removed

# ---------------------------------------------------------------------------
# Compatibility Accessors for legacy tests / systems
# ---------------------------------------------------------------------------
func equip_weapon(weapon_id: String) -> bool:
	return equip_mode(weapon_id)

func has_weapon(weapon_id: String) -> bool:
	return has_mode(weapon_id)

func get_slot_count() -> int:
	return _available_modes.size()

func is_slot_available() -> bool:
	return not _available_modes.has("combined") and not (_available_modes.has("rapid_laser") and _available_modes.has("spread_shot"))

func get_equipped_weapon_ids() -> Array[String]:
	return _available_modes.duplicate()

func get_equipped_weapons() -> Array[Node2D]:
	var list: Array[Node2D] = []
	match _active_mode:
		"basic_laser":
			if is_instance_valid(basic_laser): list.append(basic_laser)
		"rapid_laser":
			if is_instance_valid(rapid_laser): list.append(rapid_laser)
		"spread_shot":
			if is_instance_valid(spread_shot): list.append(spread_shot)
		"combined":
			if is_instance_valid(rapid_laser): list.append(rapid_laser)
			if is_instance_valid(spread_shot): list.append(spread_shot)
	return list

func get_primary_weapon() -> BasicLaser:
	return basic_laser
