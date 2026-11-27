## ScoreManager.gd
## Run-scoped manager tracking survival time, distance, and enemy kill scoring.
## Ensures fractional accumulation, bounded reward bookkeeping, and exactly-once reward emission.
class_name ScoreManager
extends Node

signal score_changed(new_score: int)
signal time_updated(elapsed_seconds: float)
signal enemy_killed(enemy: EnemyBase, total_kills: int)
signal double_score_changed(is_active: bool, time_remaining: float)

# ---------------------------------------------------------------------------
# Configuration Exports
# ---------------------------------------------------------------------------
@export var survival_points_per_second: float = 5.0  ## 5 points per second
@export var distance_meters_per_point: float = 5.0   ## 1 point per 5 meters
@export var default_kill_points: int = 20            ## Fallback kill points if enemy_data missing

# ---------------------------------------------------------------------------
# State
# ---------------------------------------------------------------------------
var _elapsed_time: float = 0.0
var _survival_score_float: float = 0.0
var _cumulative_distance_meters: float = 0.0
var _kill_count: int = 0
var _kill_score: int = 0
var _kills_by_type: Dictionary = {}
var _is_active: bool = true
var _last_emitted_score: int = 0
var _last_emitted_second: int = -1

# Double Score power-up state (Milestone 7)
var _is_double_score_active: bool = false
var _double_score_timer: float = 0.0

## Lifecycle-scoped tracking of rewarded enemy IDs.
## Protects against duplicate rewards during death/deferred cleanup,
## while binding to tree_exited to purge IDs and prevent memory growth in endless runs.
var _rewarded_enemy_ids: Dictionary = {}  ## InstanceID (int) -> bool

func _ready() -> void:
	reset()

func start() -> void:
	_is_active = true

func stop() -> void:
	_is_active = false

func reset() -> void:
	_elapsed_time = 0.0
	_survival_score_float = 0.0
	_cumulative_distance_meters = 0.0
	_kill_count = 0
	_kill_score = 0
	_kills_by_type.clear()
	_is_active = true
	_last_emitted_score = 0
	_last_emitted_second = -1
	_rewarded_enemy_ids.clear()
	_is_double_score_active = false
	_double_score_timer = 0.0
	score_changed.emit(0)
	time_updated.emit(0.0)

func activate_double_score(duration: float = 15.0) -> void:
	_is_double_score_active = true
	_double_score_timer = duration
	double_score_changed.emit(true, _double_score_timer)

func deactivate_double_score() -> void:
	_is_double_score_active = false
	_double_score_timer = 0.0
	double_score_changed.emit(false, 0.0)

func is_double_score_active() -> bool:
	return _is_double_score_active

func get_double_score_time_remaining() -> float:
	return _double_score_timer

func _physics_process(delta: float) -> void:
	if not _is_active or (get_tree() != null and get_tree().paused):
		return
	
	_elapsed_time += delta
	var current_sec: int = int(_elapsed_time)
	if current_sec != _last_emitted_second:
		_last_emitted_second = current_sec
		time_updated.emit(_elapsed_time)
	
	if _is_double_score_active:
		_double_score_timer -= delta
		if _double_score_timer <= 0.0:
			_is_double_score_active = false
			_double_score_timer = 0.0
			double_score_changed.emit(false, 0.0)
	
	var rate: float = survival_points_per_second * (2.0 if _is_double_score_active else 1.0)
	_survival_score_float += rate * delta
	
	_check_score_update()

## Updates the cumulative distance in meters (called from ChunkManager.distance_updated).
func update_distance(total_meters: float) -> void:
	if not _is_active or (get_tree() != null and get_tree().paused):
		return
	# Accumulate monotonic cumulative distance; ignore equal or backward steps
	if total_meters > _cumulative_distance_meters:
		_cumulative_distance_meters = total_meters
		_check_score_update()

## Records an enemy death and awards kill points exactly once per enemy instance.
func register_kill(enemy: EnemyBase) -> void:
	if not _is_active or (get_tree() != null and get_tree().paused) or not is_instance_valid(enemy):
		return
	
	var inst_id: int = enemy.get_instance_id()
	if _rewarded_enemy_ids.has(inst_id):
		return  # Already rewarded
	_rewarded_enemy_ids[inst_id] = true
	
	# Release ID bookkeeping when the enemy leaves the scene tree to keep memory bounded in endless runs.
	# Binding primitive inst_id ensures no closure holds an object reference to the enemy.
	if enemy.is_inside_tree():
		enemy.tree_exited.connect(_on_rewarded_enemy_tree_exited.bind(inst_id), CONNECT_ONE_SHOT)
	
	# Nonnegative explicit scores (including 0) are honored; fallback is strictly for missing data
	var pts: int = default_kill_points
	if enemy.enemy_data != null and enemy.enemy_data.score_value >= 0:
		pts = enemy.enemy_data.score_value
	
	if _is_double_score_active:
		pts *= 2
	
	_kill_count += 1
	_kill_score += pts
	
	var enemy_type: String = "Enemy"
	if enemy.enemy_data != null and not enemy.enemy_data.enemy_name.is_empty():
		enemy_type = enemy.enemy_data.enemy_name
	elif enemy is Chaser:
		enemy_type = "Chaser"
	_kills_by_type[enemy_type] = _kills_by_type.get(enemy_type, 0) + 1
	
	enemy_killed.emit(enemy, _kill_count)
	_check_score_update()

## Adds bonus score directly (e.g. from upgrade choices or special events).
func add_bonus_score(amount: int) -> void:
	if amount <= 0:
		return
	_kill_score += amount
	_check_score_update()

func _on_rewarded_enemy_tree_exited(inst_id: int) -> void:
	_rewarded_enemy_ids.erase(inst_id)

func _check_score_update() -> void:
	var current_total: int = get_total_score()
	if current_total != _last_emitted_score:
		_last_emitted_score = current_total
		score_changed.emit(current_total)

## Public calculation & accessors
func get_survival_score() -> int:
	return int(floor(_survival_score_float + 1e-6))

func get_distance_score() -> int:
	if distance_meters_per_point <= 0.0:
		return 0
	return int(floor((_cumulative_distance_meters / distance_meters_per_point) + 1e-6))

func get_kill_score() -> int:
	return _kill_score

func get_total_score() -> int:
	return get_survival_score() + get_distance_score() + get_kill_score()

func get_elapsed_time() -> float:
	return _elapsed_time

func get_cumulative_distance() -> float:
	return _cumulative_distance_meters

func get_kill_count() -> int:
	return _kill_count

func get_kills_by_type() -> Dictionary:
	return _kills_by_type.duplicate()

func on_player_died() -> void:
	deactivate_double_score()
	stop()
