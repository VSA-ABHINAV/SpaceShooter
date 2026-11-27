## SpawnArcHelper.gd
## Helper utility for calculating spawn vectors within a directional arc.
## Default configuration targets a 140° upper arc (centered on Vector2.UP / -90°).
class_name SpawnArcHelper
extends RefCounted

## Center of the spawn arc in radians. In Godot 2D, Vector2.UP (0, -1) has angle -PI/2 (-90°).
const DEFAULT_ARC_CENTER: float = -PI / 2.0

## Total angular width of the arc in radians. 140° = deg_to_rad(140.0) ≈ 2.4435 rad (±70°).
const DEFAULT_ARC_WIDTH: float = deg_to_rad(140.0)

## Default minimum spawn distance in pixels (outside immediate collision range).
const DEFAULT_MIN_DISTANCE: float = 420.0

## Default maximum spawn distance in pixels (near/outside visible camera edge).
const DEFAULT_MAX_DISTANCE: float = 620.0

## Returns a randomized world position within the specified arc sector and distance range around origin_pos.
static func get_random_spawn_position(
	origin_pos: Vector2,
	arc_center: float = DEFAULT_ARC_CENTER,
	arc_width: float = DEFAULT_ARC_WIDTH,
	min_dist: float = DEFAULT_MIN_DISTANCE,
	max_dist: float = DEFAULT_MAX_DISTANCE
) -> Vector2:
	var half_width: float = arc_width * 0.5
	var angle: float = arc_center + randf_range(-half_width, half_width)
	var distance: float = randf_range(min_dist, max_dist)
	var offset: Vector2 = Vector2.from_angle(angle) * distance
	return origin_pos + offset

## Returns a deterministic position at a normalized offset [-1.0 .. +1.0] across the arc and specific distance.
## -1.0 corresponds to left boundary (-160°), 0.0 corresponds to straight up (-90°), +1.0 corresponds to right boundary (-20°).
static func get_arc_position(
	origin_pos: Vector2,
	normalized_offset: float,
	distance: float,
	arc_center: float = DEFAULT_ARC_CENTER,
	arc_width: float = DEFAULT_ARC_WIDTH
) -> Vector2:
	var half_width: float = arc_width * 0.5
	var angle: float = arc_center + (clampf(normalized_offset, -1.0, 1.0) * half_width)
	return origin_pos + (Vector2.from_angle(angle) * distance)

## Validates whether a target position lies within the specified arc around origin_pos.
static func is_in_spawn_arc(
	origin_pos: Vector2,
	target_pos: Vector2,
	arc_center: float = DEFAULT_ARC_CENTER,
	arc_width: float = DEFAULT_ARC_WIDTH
) -> bool:
	var diff: Vector2 = target_pos - origin_pos
	if diff.length_squared() < 0.01:
		return true
	var angle: float = diff.angle()
	# Calculate shortest angular delta wrapped between -PI and PI
	var diff_angle: float = absf(wrapf(angle - arc_center, -PI, PI))
	return diff_angle <= (arc_width * 0.5) + 0.001
