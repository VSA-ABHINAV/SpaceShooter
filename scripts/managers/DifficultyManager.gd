## DifficultyManager.gd
## Run-scoped hidden difficulty progression manager for Milestone 7.
## Steps every 45 seconds of active survival time, applying multipliers to
## enemy HP, speed, damage, spawn cadence, active cap, and roster weights.
## Strictly hidden from HUD per prompt.md.
class_name DifficultyManager
extends Node2D

signal difficulty_changed(new_difficulty: int)

# ---------------------------------------------------------------------------
# Configuration & State
# ---------------------------------------------------------------------------
@export var step_interval: float = 45.0  ## Seconds per difficulty step

var current_difficulty: int = 1
var _elapsed_survival_time: float = 0.0
var _is_active: bool = true

func _ready() -> void:
	reset()

## Resets manager to initial baseline for a clean fresh run.
func reset() -> void:
	current_difficulty = 1
	_elapsed_survival_time = 0.0
	_is_active = true

func stop() -> void:
	_is_active = false

func on_player_died() -> void:
	stop()

func _physics_process(delta: float) -> void:
	if not _is_active or get_tree().paused:
		return
	
	_elapsed_survival_time += delta
	var target_diff: int = 1 + int(_elapsed_survival_time / step_interval)
	while current_difficulty < target_diff:
		current_difficulty += 1
		print("[DifficultyManager] Stepped to Difficulty %d at %.1fs" % [current_difficulty, _elapsed_survival_time])
		difficulty_changed.emit(current_difficulty)

# ---------------------------------------------------------------------------
# Scaling Getters (per prompt.md §3, §4, §5)
# ---------------------------------------------------------------------------

## HP multiplier: x(1 + 0.10 * (diff - 1))
func get_hp_multiplier(diff: int = -1) -> float:
	var d: int = current_difficulty if diff < 0 else diff
	return 1.0 + 0.10 * float(maxi(1, d) - 1)

## Speed multiplier: x(1 + 0.05 * (diff - 1))
func get_speed_multiplier(diff: int = -1) -> float:
	var d: int = current_difficulty if diff < 0 else diff
	return 1.0 + 0.05 * float(maxi(1, d) - 1)

## Contact damage multiplier: x(1 + 0.05 * (diff - 1))
func get_damage_multiplier(diff: int = -1) -> float:
	var d: int = current_difficulty if diff < 0 else diff
	return 1.0 + 0.05 * float(maxi(1, d) - 1)

## Spawn cadence: x(1 - 0.08 * (diff - 1)), floored at 0.60s
func get_spawn_cadence(diff: int = -1) -> float:
	var d: int = current_difficulty if diff < 0 else diff
	return maxf(0.60, 1.2 * (1.0 - 0.08 * float(maxi(1, d) - 1)))

## Active enemy cap: 25 + 5 * (diff - 1), capped at 45
func get_active_cap(diff: int = -1) -> int:
	var d: int = current_difficulty if diff < 0 else diff
	return mini(45, 25 + 5 * (maxi(1, d) - 1))

## Swarm group size bonus: +1 per 2 difficulty levels (+0 at diff 1-2, +1 at diff 3-4, +2 at diff 5-6, ...)
func get_swarm_difficulty_bonus(diff: int = -1) -> int:
	var d: int = current_difficulty if diff < 0 else diff
	return int((maxi(1, d) - 1) / 2)

## Enemy spawn weights by difficulty:
## Diff 1: Chaser 30, Swarm 45, Shooter 20, Tank 5
## Diff 2: Chaser 25, Swarm 45, Shooter 22, Tank 8
## Diff 3: Chaser 20, Swarm 45, Shooter 25, Tank 10
## Diff 4: Chaser 15, Swarm 45, Shooter 30, Tank 10
## Diff 5+: Chaser 10, Swarm 45, Shooter 35, Tank 10
func get_enemy_weights(diff: int = -1) -> Dictionary:
	var d: int = current_difficulty if diff < 0 else diff
	match d:
		1: return {"Chaser": 30, "Swarm": 45, "Shooter": 20, "Tank": 5}
		2: return {"Chaser": 25, "Swarm": 45, "Shooter": 22, "Tank": 8}
		3: return {"Chaser": 20, "Swarm": 45, "Shooter": 25, "Tank": 10}
		4: return {"Chaser": 15, "Swarm": 45, "Shooter": 30, "Tank": 10}
		_: return {"Chaser": 10, "Swarm": 45, "Shooter": 35, "Tank": 10}

func get_elapsed_survival_time() -> float:
	return _elapsed_survival_time
