## BossEncounterManager.gd
## Manages Boss encounter lifecycle for Milestone 8:
## - Triggers boss spawn at every 5 hidden difficulty levels (Diff 5, 10, 15, ...)
## - Enforces single active boss rule
## - Queues missed milestones if a boss is already active
## - Runs 2.0s grace period between queued bosses (spawner cadence returns to normal)
## - Halves normal enemy spawn cadence (spawn_interval * 2.0) while a boss is alive
## - Resets encounter state cleanly on new run
class_name BossEncounterManager
extends Node2D

signal boss_spawned(boss: Node2D)
signal boss_defeated(boss: Node2D, milestone: int)

const BossScene = preload("res://Scenes/enemies/Boss.tscn")
const BossScript = preload("res://scripts/enemies/Boss.gd")
const EnemyProjectileScript = preload("res://scripts/projectiles/EnemyProjectile.gd")

@export var boss_scene: PackedScene = BossScene

var active_boss: Node2D = null
var queued_milestones: Array[int] = []
var grace_timer: float = 0.0
var is_in_grace_period: bool = false
var _processed_milestones: Array[int] = []
var _is_active: bool = true

var world: Node = null
var difficulty_manager: Node = null
var spawn_manager: EnemySpawnManager = null
var gameplay_hud: GameplayHUD = null
var player: Player = null

func _ready() -> void:
	reset()

func setup(p_world: Node = null, p_diff_mgr: Node = null, p_spawner: EnemySpawnManager = null, p_hud: GameplayHUD = null, p_player: Player = null) -> void:
	world = p_world
	difficulty_manager = p_diff_mgr
	spawn_manager = p_spawner
	gameplay_hud = p_hud
	player = p_player
	
	if difficulty_manager and difficulty_manager.has_signal("difficulty_changed"):
		if not difficulty_manager.difficulty_changed.is_connected(_on_difficulty_changed):
			difficulty_manager.difficulty_changed.connect(_on_difficulty_changed)
	
	if player:
		if not player.player_died.is_connected(on_player_died):
			player.player_died.connect(on_player_died)

func reset() -> void:
	_is_active = true
	if is_instance_valid(active_boss):
		active_boss.queue_free()
	active_boss = null
	queued_milestones.clear()
	_processed_milestones.clear()
	grace_timer = 0.0
	is_in_grace_period = false
	if spawn_manager:
		spawn_manager.is_boss_alive = false
	if gameplay_hud:
		gameplay_hud.hide_boss_bar()

func stop() -> void:
	_is_active = false
	if is_instance_valid(active_boss):
		active_boss.stop()
	if spawn_manager:
		spawn_manager.is_boss_alive = false
	if gameplay_hud:
		gameplay_hud.hide_boss_bar()
	queued_milestones.clear()
	is_in_grace_period = false

func on_player_died() -> void:
	stop()
	EnemyProjectileScript.clear_all_projectiles()

func _physics_process(delta: float) -> void:
	if not _is_active or get_tree().paused:
		return
	
	if is_instance_valid(player) and player._is_dead:
		stop()
		return
	
	if is_in_grace_period:
		grace_timer -= delta
		if grace_timer <= 0.0:
			is_in_grace_period = false
			if queued_milestones.size() > 0:
				var next_diff: int = queued_milestones.pop_front()
				spawn_boss(next_diff)

func _on_difficulty_changed(new_diff: int) -> void:
	if not _is_active:
		return
	if new_diff % 5 == 0 and not _processed_milestones.has(new_diff):
		_processed_milestones.append(new_diff)
		if is_boss_active() or is_in_grace_period:
			queued_milestones.append(new_diff)
			print("[BossEncounterManager] Queued boss for Milestone Diff %d (active boss=%s, grace=%s)" % [
				new_diff, str(is_boss_active()), str(is_in_grace_period)
			])
		else:
			spawn_boss(new_diff)

func spawn_boss(milestone_diff: int) -> Node2D:
	if not boss_scene:
		boss_scene = BossScene
	var b = boss_scene.instantiate()
	if not b:
		return null
	
	var spawn_pos: Vector2 = Vector2(0.0, -900.0)
	if is_instance_valid(player):
		spawn_pos = player.global_position + Vector2(0.0, -900.0)
	b.global_position = spawn_pos
	
	var container: Node2D = null
	if world and "enemies_container" in world and world.enemies_container:
		container = world.enemies_container
	elif world:
		container = world
	else:
		container = self
	
	container.add_child(b)
	b.setup_milestone(milestone_diff, player)
	active_boss = b
	
	if spawn_manager:
		spawn_manager.is_boss_alive = true
	
	if gameplay_hud:
		gameplay_hud.show_boss_bar(b)
		b.boss_health_changed.connect(gameplay_hud.update_boss_health)
	
	b.boss_died_with_milestone.connect(on_boss_died)
	
	# Wire score and rewards through world
	if world and world.has_method("_on_boss_defeated"):
		b.boss_died_with_milestone.connect(world._on_boss_defeated)
	
	print("[BossEncounterManager] Spawned Boss for Milestone Diff %d (HP: %.0f, Damage: %.1f) at %s" % [
		milestone_diff,
		b.health_component.max_health if b.health_component else 1500.0,
		b.contact_damage,
		str(spawn_pos)
	])
	
	boss_spawned.emit(b)
	return b

func on_boss_died(boss: Node2D, milestone_diff: int) -> void:
	active_boss = null
	if spawn_manager:
		spawn_manager.is_boss_alive = false
	if gameplay_hud:
		gameplay_hud.hide_boss_bar()
	
	boss_defeated.emit(boss, milestone_diff)
	
	if queued_milestones.size() > 0:
		is_in_grace_period = true
		grace_timer = 2.0
		print("[BossEncounterManager] Boss defeated! Starting 2.0s grace period. Next queued milestone: Diff %d" % queued_milestones[0])
	else:
		print("[BossEncounterManager] Boss defeated! All queued milestones clear.")

func is_boss_active() -> bool:
	return is_instance_valid(active_boss) and active_boss.is_alive()
