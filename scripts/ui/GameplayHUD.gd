## GameplayHUD.gd
## Minimal sci-fi gameplay HUD displaying live player health, run score, survival time,
## player level, XP progress bar, and interactive 3-card upgrade selection panel.
class_name GameplayHUD
extends CanvasLayer

signal upgrade_selected(choice_id: String)

@onready var health_bar: ProgressBar = get_node_or_null("%HealthBar")
@onready var health_label: Label = get_node_or_null("%HealthLabel")
@onready var level_label: Label = get_node_or_null("%LevelLabel")
@onready var xp_bar: ProgressBar = get_node_or_null("%XPBar")
@onready var xp_label: Label = get_node_or_null("%XPLabel")
@onready var weapons_label: Label = get_node_or_null("%WeaponsLabel")
@onready var score_label: Label = get_node_or_null("%ScoreLabel")
@onready var time_label: Label = get_node_or_null("%TimeLabel")
@onready var powerups_panel: PanelContainer = get_node_or_null("%PowerUpsPanel")
@onready var powerups_label: Label = get_node_or_null("%PowerUpsLabel")
@onready var boss_panel: PanelContainer = get_node_or_null("%BossPanel")
@onready var boss_hp_bar: ProgressBar = get_node_or_null("%BossHPBar")
@onready var boss_hp_label: Label = get_node_or_null("%BossHPLabel")

# Upgrade Selection Panel references
@onready var upgrade_overlay: Control = get_node_or_null("%UpgradeOverlay")
@onready var card_buttons: Array[Button] = [
	get_node_or_null("%UpgradeCard1") as Button,
	get_node_or_null("%UpgradeCard2") as Button,
	get_node_or_null("%UpgradeCard3") as Button
]
@onready var card_titles: Array[Label] = [
	get_node_or_null("%CardTitle1") as Label,
	get_node_or_null("%CardTitle2") as Label,
	get_node_or_null("%CardTitle3") as Label
]
@onready var card_descs: Array[Label] = [
	get_node_or_null("%CardDesc1") as Label,
	get_node_or_null("%CardDesc2") as Label,
	get_node_or_null("%CardDesc3") as Label
]
@onready var card_tags: Array[Label] = [
	get_node_or_null("%CardTag1") as Label,
	get_node_or_null("%CardTag2") as Label,
	get_node_or_null("%CardTag3") as Label
]

var _current_choices: Array = []
var _progression_manager: ProgressionManager = null
var _player: Player = null
var _score_manager: ScoreManager = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	update_health(100.0, 100.0)
	update_score(0)
	update_time(0.0)
	update_level(1)
	update_xp(0, 20)
	if weapons_label:
		weapons_label.text = "MODE: BASIC"
	if powerups_panel:
		powerups_panel.visible = false
	if boss_panel:
		boss_panel.visible = false
	if upgrade_overlay:
		upgrade_overlay.visible = false
	
	for i in range(card_buttons.size()):
		var btn = card_buttons[i]
		if btn:
			btn.pressed.connect(_on_card_pressed.bind(i))

func _physics_process(_delta: float) -> void:
	_update_powerups_hud()

func _update_powerups_hud() -> void:
	if not powerups_panel or not powerups_label:
		return
	
	var buffs: Array[String] = []
	if is_instance_valid(_player) and not _player._is_dead:
		if _player._has_shield and _player._shield_timer > 0.0:
			buffs.append("SHIELD: %.1fs" % _player._shield_timer)
		if _player._is_speed_boost_active and _player._speed_boost_timer > 0.0:
			buffs.append("SPEED: %.1fs" % _player._speed_boost_timer)
	
	if is_instance_valid(_score_manager) and _score_manager._is_double_score_active and _score_manager._double_score_timer > 0.0:
		buffs.append("2X SCORE: %.1fs" % _score_manager._double_score_timer)
	
	if buffs.is_empty():
		powerups_panel.visible = false
		powerups_label.text = ""
	else:
		powerups_panel.visible = true
		powerups_label.text = "  |  ".join(buffs)

## Binds signals from the player, score manager, and progression manager.
func setup(player: Player, score_manager: ScoreManager, prog_manager: ProgressionManager = null) -> void:
	_player = player
	_score_manager = score_manager
	if player and player.health_component:
		player.health_component.health_changed.connect(update_health)
		update_health(player.health_component.current_health, player.health_component.max_health)
	
	if player:
		player.player_died.connect(func():
			hide_boss_bar()
		)
	
	if player and player.weapon_controller:
		var wc = player.weapon_controller
		wc.mode_changed.connect(func(_new_mode):
			update_mode(wc)
		)
		wc.mode_equipped.connect(func(_mode_id):
			update_mode(wc)
		)
		wc.weapon_equipped.connect(func(_id, _node):
			update_mode(wc)
		)
		update_mode(wc)
	
	if score_manager:
		score_manager.score_changed.connect(update_score)
		score_manager.time_updated.connect(update_time)
		update_score(score_manager.get_total_score())
		update_time(score_manager.get_elapsed_time())
	
	if prog_manager:
		_progression_manager = prog_manager
		prog_manager.level_changed.connect(update_level)
		prog_manager.xp_changed.connect(update_xp)
		prog_manager.upgrade_choices_presented.connect(show_upgrade_choices)
		prog_manager.upgrade_selection_closed.connect(hide_upgrade_panel)
		update_level(prog_manager.current_level)
		update_xp(prog_manager.current_xp, ProgressionManager.get_xp_required_for_level(prog_manager.current_level))

func update_health(current: float, maximum: float) -> void:
	if health_bar:
		health_bar.max_value = maximum
		health_bar.value = current
	if health_label:
		health_label.text = "HP %d / %d" % [int(round(current)), int(round(maximum))]

func update_score(score: int) -> void:
	if score_label:
		score_label.text = "SCORE: %d" % score

func update_time(seconds: float) -> void:
	if time_label:
		time_label.text = "TIME: %s" % format_time(seconds)

func update_level(lvl: int) -> void:
	if level_label:
		level_label.text = "LV %d" % lvl

func update_xp(curr: int, req: int) -> void:
	if xp_bar:
		xp_bar.max_value = maxf(1.0, float(req))
		xp_bar.value = float(curr)
	if xp_label:
		xp_label.text = "XP %d / %d" % [curr, req]

func show_boss_bar(boss: Node = null) -> void:
	if not boss_panel:
		return
	boss_panel.visible = true
	if is_instance_valid(boss) and "health_component" in boss and boss.health_component:
		update_boss_health(boss.health_component.current_health, boss.health_component.max_health)
	else:
		update_boss_health(1500.0, 1500.0)

func hide_boss_bar() -> void:
	if boss_panel:
		boss_panel.visible = false

func update_boss_health(current: float, maximum: float) -> void:
	if not boss_panel:
		return
	if boss_hp_bar:
		boss_hp_bar.max_value = maximum
		boss_hp_bar.value = current
	if boss_hp_label:
		boss_hp_label.text = "%d / %d" % [int(round(maxf(0.0, current))), int(round(maximum))]

func update_mode(wc: WeaponController) -> void:
	if not weapons_label or not is_instance_valid(wc):
		return
	var active = wc.active_mode()
	var text_str: String = ""
	match active:
		"basic_laser":
			text_str = "MODE: BASIC"
		"rapid_laser":
			if wc.has_mode("spread_shot"):
				text_str = "MODE: RAPID  [Tab: SPREAD]"
			else:
				text_str = "MODE: RAPID"
		"spread_shot":
			if wc.has_mode("rapid_laser"):
				text_str = "MODE: SPREAD  [Tab: RAPID]"
			else:
				text_str = "MODE: SPREAD"
		"combined":
			text_str = "MODE: COMBINED"
		_:
			text_str = "MODE: %s" % active.to_upper()
	weapons_label.text = text_str

func update_weapons(weapon_ids: Array) -> void:
	if _player and _player.weapon_controller:
		update_mode(_player.weapon_controller)
	elif weapons_label:
		var tags: Array[String] = []
		for id in weapon_ids:
			match id:
				"basic_laser": tags.append("BASIC")
				"rapid_laser": tags.append("RAPID")
				"spread_shot": tags.append("SPREAD")
				"combined": tags.append("COMBINED")
				_: tags.append(str(id).to_upper())
		if tags.is_empty():
			tags.append("BASIC")
		weapons_label.text = "MODE: [%s]" % " | ".join(tags)

func show_upgrade_choices(choices: Array) -> void:
	_current_choices = choices
	for i in range(3):
		if i < choices.size():
			var choice = choices[i]
			if card_titles[i]:
				card_titles[i].text = choice.get("title", "Upgrade")
			if card_descs[i]:
				card_descs[i].text = choice.get("description", "")
			if card_tags[i]:
				var lvl = choice.get("level", 0)
				var max_lvl = choice.get("max_level", 0)
				if lvl > 0 and max_lvl > 0:
					card_tags[i].text = "LV %d/%d" % [lvl, max_lvl]
				elif lvl > 0:
					card_tags[i].text = "LV %d" % lvl
				else:
					card_tags[i].text = "SPECIAL"
			if card_buttons[i]:
				card_buttons[i].visible = true
				card_buttons[i].disabled = false
		else:
			if card_buttons[i]:
				card_buttons[i].visible = false
	
	if upgrade_overlay:
		upgrade_overlay.visible = true

func hide_upgrade_panel() -> void:
	_current_choices.clear()
	if upgrade_overlay:
		upgrade_overlay.visible = false

func _on_card_pressed(index: int) -> void:
	if index >= 0 and index < _current_choices.size():
		var choice = _current_choices[index]
		var choice_id = choice.get("id", "")
		upgrade_selected.emit(choice_id)
		if _progression_manager:
			_progression_manager.apply_upgrade(choice_id)

func _unhandled_input(event: InputEvent) -> void:
	if not upgrade_overlay or not upgrade_overlay.visible:
		return
	
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		match event.keycode:
			KEY_1:
				_on_card_pressed(0)
			KEY_2:
				_on_card_pressed(1)
			KEY_3:
				_on_card_pressed(2)

static func format_time(seconds: float) -> String:
	var total_sec: int = int(floor(seconds))
	if total_sec < 3600:
		var mins: int = total_sec / 60
		var secs: int = total_sec % 60
		return "%02d:%02d" % [mins, secs]
	else:
		var hrs: int = total_sec / 3600
		var mins: int = (total_sec % 3600) / 60
		var secs: int = total_sec % 60
		return "%02d:%02d:%02d" % [hrs, mins, secs]
