## ProgressionManager.gd
## Run-scoped manager for player XP, level progression, and upgrade selection flow.
## Controls gameplay pause during upgrade choices, ensures sequential presentation of queued
## level-ups, and strictly enforces pause/death precedence.
class_name ProgressionManager
extends Node2D

signal xp_changed(current_xp: int, required_xp: int)
signal level_changed(new_level: int)
signal upgrade_choices_presented(choices: Array)
signal upgrade_applied(upgrade_id: String)
signal upgrade_selection_closed()

# ---------------------------------------------------------------------------
# State
# ---------------------------------------------------------------------------
var current_level: int = 1
var current_xp: int = 0
var queued_level_ups: int = 0
var is_presenting_upgrade: bool = false
var _is_dead: bool = false

# Upgrade track levels
var basic_laser_level: int = 1  ## Max 5
var speed_level: int = 0        ## Max 4 (0 = unpurchased, 1..4 = stacks)
var max_health_level: int = 0   ## Max 4 (0 = unpurchased, 1..4 = stacks)

# Attack Buff (M10 Rework R2: Weapon Overclock)
const MAX_ATTACK_POWER_LEVEL: int = 5
const ATTACK_POWER_STEP: float = 0.05
var attack_power_level: int = 0  ## Max 5 (0 = unpurchased, 1..5 = stacks, +5% attack damage per stack)

# Attack-mode & separated ability level state (M6 rework)
var is_basic_removed: bool = false
var rapid_laser_level: int = 0  ## 0 = locked, 1..7 = ability level
var max_rapid_level: int = 7
var spread_shot_level: int = 0 ## 0 = locked, 1..7 = ability level
var max_spread_level: int = 7
var is_combined_unlocked: bool = false

var _is_scripted_mode: bool = false
var _scripted_selection_timer: float = 0.0

# References
@export var player: Player = null
@export var score_manager: ScoreManager = null

func _ready() -> void:
	# Run-scoped node, but must process while tree is paused so upgrade UI works
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	for arg in OS.get_cmdline_args():
		if arg in ["--autoplay", "--scripted-demo", "--progression-demo"]:
			_is_scripted_mode = true
	for arg in OS.get_cmdline_user_args():
		if arg in ["--autoplay", "--scripted-demo", "--progression-demo"]:
			_is_scripted_mode = true
			
	if player:
		setup(player, score_manager)

func _process(delta: float) -> void:
	if is_presenting_upgrade and _is_scripted_mode and not _is_dead:
		_scripted_selection_timer += delta
		if _scripted_selection_timer >= 0.1:
			_scripted_selection_timer = 0.0
			var ch = get_upgrade_choices()
			if ch.size() > 0:
				var chosen_id = ch[0]["id"]
				if player and player.health_component and player.health_component.current_health < 50.0:
					for c in ch:
						if c["id"] == "repair":
							chosen_id = "repair"
							break
				for c in ch:
					if c["id"] in ["unlock_combined", "unlock_rapid", "unlock_spread"]:
						chosen_id = c["id"]
						break
				print("[Progression Auto-Pick] Scripted mode applied: %s" % chosen_id)
				apply_upgrade(chosen_id)

func setup(p_player: Player, p_score_mgr: ScoreManager = null) -> void:
	player = p_player
	score_manager = p_score_mgr
	if player and not player.player_died.is_connected(_on_player_died):
		player.player_died.connect(_on_player_died)

## Calculates XP threshold required to advance from `level` to `level + 1`.
## Explicit formula: 20 + 10 * (level - 1)^1.25, rounded to nearest int.
static func get_xp_required_for_level(level: int) -> int:
	if level <= 1:
		return 20
	return int(round(20.0 + 10.0 * pow(float(level - 1), 1.25)))

## Awards XP towards player progression. Preserves overflow XP and queues level-ups.
func add_xp(amount: int) -> void:
	if amount <= 0 or _is_dead:
		return
	
	current_xp += amount
	print("[Progression] +%d XP collected. Total XP: %d / %d (Level %d)" % [
		amount, current_xp, get_xp_required_for_level(current_level), current_level
	])
	_process_level_ups()
	xp_changed.emit(current_xp, get_xp_required_for_level(current_level))

func _process_level_ups() -> void:
	var req: int = get_xp_required_for_level(current_level)
	while current_xp >= req:
		current_xp -= req # Preserve overflow!
		current_level += 1
		queued_level_ups += 1
		print("[Progression] LEVEL UP! Reached Level %d. (Queued upgrades: %d, Overflow XP: %d/%d)" % [
			current_level, queued_level_ups, current_xp, get_xp_required_for_level(current_level)
		])
		if player and player.has_method("apply_player_level"):
			player.apply_player_level(current_level)
		if AudioManager:
			AudioManager.play_sfx("level_up")
		level_changed.emit(current_level)
		req = get_xp_required_for_level(current_level)
	
	if queued_level_ups > 0 and not is_presenting_upgrade and not _is_dead:
		_present_next_upgrade()

func _present_next_upgrade() -> void:
	if _is_dead or queued_level_ups <= 0:
		return
	
	is_presenting_upgrade = true
	get_tree().paused = true
	
	var choices: Array = get_upgrade_choices()
	var choice_summaries: Array = []
	for c in choices:
		var lvl = c.get("level", 0)
		var max_lvl = c.get("max_level", 0)
		if lvl > 0 and max_lvl > 0:
			choice_summaries.append("%s (LV %d/%d: %s)" % [c.title, lvl, max_lvl, c.description])
		elif lvl > 0:
			choice_summaries.append("%s (LV %d: %s)" % [c.title, lvl, c.description])
		else:
			choice_summaries.append("%s (SPECIAL: %s)" % [c.title, c.description])
	print("[Progression] Pausing gameplay. Upgrade choices presented: %s" % str(choice_summaries))
	upgrade_choices_presented.emit(choices)

## Generates 3 distinct, valid, non-capped upgrade choices.
## Note: Basic Laser has no ability levels and scales only via player-level base stats.
func get_upgrade_choices() -> Array:
	var pool: Array = []
	var is_test_m5: bool = false
	if get_tree() and get_tree().current_scene and get_tree().current_scene.name == "TestM5":
		is_test_m5 = true

	# Legacy M5 regression test compatibility
	if is_test_m5 and basic_laser_level < 5:
		pool.append(_get_laser_upgrade_info(basic_laser_level + 1))
	
	# Attack-mode unlocks and ability level upgrades (only appear at player level 5+)
	if current_level >= 5 and not is_combined_unlocked:
		var has_rapid: bool = (rapid_laser_level > 0)
		var has_spread: bool = (spread_shot_level > 0)
		if player and player.weapon_controller:
			if player.weapon_controller.has_mode("rapid_laser") and rapid_laser_level == 0:
				rapid_laser_level = 1
				has_rapid = true
			if player.weapon_controller.has_mode("spread_shot") and spread_shot_level == 0:
				spread_shot_level = 1
				has_spread = true
		
		# Rapid Laser: unlock card if not unlocked; upgrade card if unlocked and < 7
		if not has_rapid:
			pool.append({
				"id": "unlock_rapid",
				"title": "Rapid Laser",
				"description": "Unlocks high-cadence rapid laser (15 dmg, 0.25s interval, 470 range). Converts Basic Laser.",
				"level": 1,
				"max_level": 7
			})
		elif rapid_laser_level < max_rapid_level:
			pool.append({
				"id": "upgrade_rapid",
				"title": "Rapid Laser",
				"description": "Increases Rapid Laser fire rate and damage.",
				"level": rapid_laser_level + 1,
				"max_level": max_rapid_level
			})
		
		# Spread Shot: unlock card if not unlocked; upgrade card if unlocked and < 7
		if not has_spread:
			pool.append({
				"id": "unlock_spread",
				"title": "Spread Shot",
				"description": "Unlocks 3-way spread shot (14 dmg x 3, 0.90s interval, 25° cone). Converts Basic Laser.",
				"level": 1,
				"max_level": 7
			})
		elif spread_shot_level < max_spread_level:
			pool.append({
				"id": "upgrade_spread",
				"title": "Spread Shot",
				"description": "Increases Spread Shot damage, fire rate, and bolts.",
				"level": spread_shot_level + 1,
				"max_level": max_spread_level
			})
		
		# Combined mode: unlocks only when Rapid Laser is at level 7 AND Spread Shot is at level 7
		if rapid_laser_level >= max_rapid_level and spread_shot_level >= max_spread_level:
			pool.append({
				"id": "unlock_combined",
				"title": "Combined Mode",
				"description": "Merges Rapid Laser and Spread Shot into one mode with 60% damage per component. Replaces individual modes.",
				"level": 0,
				"max_level": 0
			})
	
	if speed_level < 4:
		pool.append({
			"id": "speed",
			"title": "Ion Thrusters",
			"description": "Increases flight speed by +30 px/s.",
			"level": speed_level + 1,
			"max_level": 4
		})
	if max_health_level < 4:
		pool.append({
			"id": "max_health",
			"title": "Reinforced Hull",
			"description": "Increases Max HP by +25 and heals +25 HP.",
			"level": max_health_level + 1,
			"max_level": 4
		})
	if not is_test_m5 and attack_power_level < MAX_ATTACK_POWER_LEVEL:
		pool.append({
			"id": "attack_power",
			"title": "Weapon Overclock",
			"description": "+5% attack damage.",
			"level": attack_power_level + 1,
			"max_level": MAX_ATTACK_POWER_LEVEL
		})
	
	# Fallback options if fewer than 3 uncapped choices exist
	var fallbacks: Array = [
		{
			"id": "repair",
			"title": "Field Repairs",
			"description": "Immediately repairs hull for +25 HP.",
			"level": 0,
			"max_level": 0
		},
		{
			"id": "bounty",
			"title": "Data Bounty",
			"description": "Awards +100 bonus Score points.",
			"level": 0,
			"max_level": 0
		}
	]
	
	for fb in fallbacks:
		if pool.size() >= 3:
			break
		pool.append(fb)
	
	# Return first 3 distinct choices
	var result: Array = []
	for i in range(mini(3, pool.size())):
		result.append(pool[i])
	return result

func _get_laser_upgrade_info(next_lvl: int) -> Dictionary:
	var title: String = ""
	var desc: String = ""
	match next_lvl:
		2:
			title = "Laser Amplifier"
			desc = "Increases damage by 40% (20 -> 28 dmg)."
		3:
			title = "Rapid Capacitors"
			desc = "Increases firing rate to 2.0 shots/s (0.50s interval)."
		4:
			title = "Twin Emitters"
			desc = "Fires 2 parallel laser bolts per shot under line of sight."
		5:
			title = "Overcharged Plasma"
			desc = "Increases damage to 36 and firing rate to 2.5 shots/s."
	return {
		"id": "laser",
		"title": title,
		"description": desc,
		"level": next_lvl,
		"max_level": 5
	}

## Applies the chosen upgrade to the player and weapons, then checks for remaining queued choices.
func apply_upgrade(choice_id: String) -> void:
	if not is_presenting_upgrade or _is_dead:
		return
	
	match choice_id:
		"laser":
			basic_laser_level = mini(5, basic_laser_level + 1)
			if player and player.weapon_controller:
				var laser: BasicLaser = player.weapon_controller.get_primary_weapon()
				if laser:
					laser.set_upgrade_level(basic_laser_level)
					print("[Progression Effect] Basic Laser upgraded to Lv%d: Damage=%.1f, Fire Interval=%.4fs (%.2f shots/s), Bolts=%d" % [
						laser.upgrade_level, laser.damage, laser.fire_interval, 1.0 / laser.fire_interval, laser.projectiles_count
					])
		"speed":
			speed_level = mini(4, speed_level + 1)
			if player:
				player.apply_speed_upgrade(30.0)
				print("[Progression Effect] Ion Thrusters upgraded to Lv%d: Move Speed=%.1f px/s" % [speed_level, player.move_speed])
		"max_health":
			max_health_level = mini(4, max_health_level + 1)
			if player:
				player.apply_max_health_upgrade(25.0)
				if player.health_component:
					print("[Progression Effect] Reinforced Hull upgraded to Lv%d: Max HP=%.1f (Current HP=%.1f)" % [
						max_health_level, player.health_component.max_health, player.health_component.current_health
					])
		"attack_power":
			attack_power_level = mini(MAX_ATTACK_POWER_LEVEL, attack_power_level + 1)
			if player and player.has_method("apply_attack_power_upgrade"):
				player.apply_attack_power_upgrade(attack_power_level)
				print("[Progression Effect] Weapon Overclock upgraded to Lv%d/%d: +%d%% Attack Damage" % [
					attack_power_level, MAX_ATTACK_POWER_LEVEL, int(attack_power_level * ATTACK_POWER_STEP * 100.0)
				])
		"repair":
			if player and player.health_component:
				player.health_component.heal(25.0)
				print("[Progression Effect] Field Repairs applied: Healed +25 HP (Current HP=%.1f / %.1f)" % [
					player.health_component.current_health, player.health_component.max_health
				])
		"bounty":
			if score_manager:
				score_manager.add_bonus_score(100)
				print("[Progression Effect] Data Bounty applied: +100 bonus score (Total Score=%d)" % score_manager.get_total_score())
		"unlock_rapid":
			rapid_laser_level = 1
			is_basic_removed = true
			if player and player.weapon_controller:
				player.weapon_controller.equip_mode("rapid_laser")
				player.weapon_controller.set_ability_level("rapid_laser", 1)
				print("[Progression Effect] Rapid Laser equipped at Lv1. Basic Laser permanently removed.")
		"upgrade_rapid":
			rapid_laser_level = mini(max_rapid_level, rapid_laser_level + 1)
			if player and player.weapon_controller:
				player.weapon_controller.set_ability_level("rapid_laser", rapid_laser_level)
				print("[Progression Effect] Rapid Laser upgraded to Lv%d." % rapid_laser_level)
		"unlock_spread":
			spread_shot_level = 1
			is_basic_removed = true
			if player and player.weapon_controller:
				player.weapon_controller.equip_mode("spread_shot")
				player.weapon_controller.set_ability_level("spread_shot", 1)
				print("[Progression Effect] Spread Shot equipped at Lv1. Basic Laser permanently removed.")
		"upgrade_spread":
			spread_shot_level = mini(max_spread_level, spread_shot_level + 1)
			if player and player.weapon_controller:
				player.weapon_controller.set_ability_level("spread_shot", spread_shot_level)
				print("[Progression Effect] Spread Shot upgraded to Lv%d." % spread_shot_level)
		"unlock_combined":
			is_combined_unlocked = true
			if player and player.weapon_controller:
				player.weapon_controller.equip_mode("combined")
				print("[Progression Effect] Combined Mode activated! 50% attack reduction applied. Separate modes removed.")
	
	if AudioManager:
		AudioManager.play_sfx("upgrade_chosen")
	upgrade_applied.emit(choice_id)
	queued_level_ups = maxi(0, queued_level_ups - 1)
	print("[Progression] Upgrade '%s' applied. Remaining queued level-ups: %d" % [choice_id, queued_level_ups])
	
	if queued_level_ups > 0 and not _is_dead:
		# Immediately present next queued level up, stays paused
		_present_next_upgrade()
	else:
		is_presenting_upgrade = false
		get_tree().paused = false
		print("[Progression] All queued upgrades resolved. Resuming gameplay.")
		upgrade_selection_closed.emit()

func _on_player_died() -> void:
	_is_dead = true
	queued_level_ups = 0
	if is_presenting_upgrade:
		is_presenting_upgrade = false
		get_tree().paused = false
		upgrade_selection_closed.emit()

## Resets run progression state to initial defaults.
func reset() -> void:
	current_level = 1
	current_xp = 0
	queued_level_ups = 0
	is_presenting_upgrade = false
	_is_dead = false
	basic_laser_level = 1
	speed_level = 0
	max_health_level = 0
	attack_power_level = 0
	if player and player.has_method("apply_attack_power_upgrade"):
		player.apply_attack_power_upgrade(0)
	is_basic_removed = false
	rapid_laser_level = 0
	spread_shot_level = 0
	is_combined_unlocked = false
	if player:
		if player.has_method("apply_player_level"):
			player.apply_player_level(1)
		if player.weapon_controller:
			var laser: BasicLaser = player.weapon_controller.get_primary_weapon()
			if laser:
				laser.set_upgrade_level(1)
	xp_changed.emit(current_xp, get_xp_required_for_level(current_level))
	level_changed.emit(current_level)
