## HealthComponent.gd
## Reusable health management component.
## Attach as a child node. Works for Player, Enemies, Bosses, Destructibles.
## Emits signals — do not poll health directly from external systems.
class_name HealthComponent
extends Node

# ---------------------------------------------------------------------------
# Signals
# ---------------------------------------------------------------------------
signal health_changed(current: float, maximum: float)
signal damaged(amount: float)
signal healed(amount: float)
signal died()

# ---------------------------------------------------------------------------
# Exports (configurable per-instance via Inspector or Resource)
# ---------------------------------------------------------------------------
@export var max_health: float = 100.0

# ---------------------------------------------------------------------------
# Internal state
# ---------------------------------------------------------------------------
var _current_health: float = 0.0

# ---------------------------------------------------------------------------
# Accessors
# ---------------------------------------------------------------------------
var current_health: float:
	get:
		return _current_health

# ---------------------------------------------------------------------------
# Lifecycle
# ---------------------------------------------------------------------------
func _ready() -> void:
	reset_health()

# ---------------------------------------------------------------------------
# Public API
# ---------------------------------------------------------------------------

## Reset health to max_health. Safe to call at run-start or respawn.
func reset_health() -> void:
	_current_health = max_health
	emit_signal("health_changed", _current_health, max_health)

## Apply damage. Clamped so health never falls below 0.
## Does NOT check invulnerability — caller is responsible.
func take_damage(amount: float) -> void:
	if amount <= 0.0:
		return
	if _current_health <= 0.0:
		return  # Already dead, prevent duplicate died signals
	_current_health = clampf(_current_health - amount, 0.0, max_health)
	emit_signal("health_changed", _current_health, max_health)
	emit_signal("damaged", amount)
	if _current_health <= 0.0:
		emit_signal("died")

## Restore health. Clamped so health never exceeds max_health.
func heal(amount: float) -> void:
	if amount <= 0.0:
		return
	var prev: float = _current_health
	_current_health = clampf(_current_health + amount, 0.0, max_health)
	var actual: float = _current_health - prev
	if actual > 0.0:
		emit_signal("health_changed", _current_health, max_health)
		emit_signal("healed", actual)

## Returns true if the entity is alive.
func is_alive() -> bool:
	return _current_health > 0.0

## Returns health as a 0..1 ratio (useful for health bars).
func get_ratio() -> float:
	if max_health <= 0.0:
		return 0.0
	return _current_health / max_health
