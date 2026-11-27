## ObstacleAvoidance.gd
## Reusable local obstacle avoidance and routing helper for enemies.
## Detects blocking Layer 1 World obstacles (meteors) using full body clearance
## and computes a smooth detour around circular obstacle footprints.
## Preserves side choice to prevent oscillation and resumes direct pursuit
## once the direct path to the target is clear.
class_name ObstacleAvoidance
extends RefCounted

## Body clearance radius of the navigating entity (Chaser body radius = 22.4 px + margin).
var body_radius: float = 23.0
## Additional safety clearance margin in pixels.
var safety_margin: float = 6.0
## Maximum distance to look ahead for obstacle collisions.
var lookahead_distance: float = 140.0

## Latched avoidance side: 0 = none / direct pursuit, -1 = left, 1 = right.
var avoidance_side: int = 0
## Time spent with minimal progress (used to recover from corners or physical wedging).
var stuck_timer: float = 0.0
## Position tracked in previous frame to detect stall.
var last_position: Vector2 = Vector2.ZERO

func _init(p_body_radius: float = 23.0, p_safety_margin: float = 6.0) -> void:
	body_radius = p_body_radius
	safety_margin = p_safety_margin

## Computes the normalized movement direction towards target_pos,
## routing smoothly around any blocking circular meteor obstacles.
func compute_navigation_direction(
	current_pos: Vector2,
	target_pos: Vector2,
	space_state: PhysicsDirectSpaceState2D,
	delta: float
) -> Vector2:
	if space_state == null:
		return (target_pos - current_pos).normalized()

	var to_target: Vector2 = target_pos - current_pos
	var dist_to_target: float = to_target.length()
	if dist_to_target < 5.0:
		avoidance_side = 0
		stuck_timer = 0.0
		return Vector2.ZERO

	var direct_dir: Vector2 = to_target / dist_to_target

	# Track stuck condition if position did not change significantly
	if last_position != Vector2.ZERO:
		var moved_dist: float = current_pos.distance_to(last_position)
		if moved_dist < (20.0 * delta):
			stuck_timer += delta
			if stuck_timer > 0.4:
				# Stuck against an obstacle: invert avoidance side to break deadlocks
				if avoidance_side == 0:
					avoidance_side = -1
				else:
					avoidance_side = -avoidance_side
				stuck_timer = 0.0
		else:
			stuck_timer = maxf(0.0, stuck_timer - delta * 2.0)
	last_position = current_pos

	# 1. Query nearby Layer 1 (World) obstacles within local lookahead radius
	var query_radius: float = minf(dist_to_target, lookahead_distance) + 50.0
	var nearby_obstacles: Array = _query_nearby_obstacles(current_pos, query_radius, space_state)

	if nearby_obstacles.is_empty():
		avoidance_side = 0
		return direct_dir

	# 2. Check if any obstacle blocks the direct line of travel to the target
	var blocking_obstacle = _find_primary_blocking_obstacle(current_pos, target_pos, nearby_obstacles)

	if blocking_obstacle.is_empty():
		# Direct line is completely clear
		avoidance_side = 0
		return direct_dir

	# 3. Obstacle is blocking. Compute tangential detour direction
	var obs_pos: Vector2 = blocking_obstacle["pos"]
	var obs_radius: float = blocking_obstacle["radius"]
	var eff_radius: float = obs_radius + body_radius + safety_margin

	var detour_dir: Vector2 = _compute_detour_direction(
		current_pos,
		target_pos,
		obs_pos,
		eff_radius,
		space_state,
		direct_dir
	)

	return detour_dir

## Queries the physics engine for Layer 1 World colliders within query_radius of origin.
func _query_nearby_obstacles(
	origin: Vector2,
	query_radius: float,
	space_state: PhysicsDirectSpaceState2D
) -> Array:
	var shape_query = PhysicsShapeQueryParameters2D.new()
	var circle = CircleShape2D.new()
	circle.radius = query_radius
	shape_query.shape = circle
	shape_query.transform = Transform2D(0.0, origin)
	shape_query.collision_mask = 1 # Layer 1: World
	shape_query.collide_with_areas = false
	shape_query.collide_with_bodies = true

	var hits: Array[Dictionary] = space_state.intersect_shape(shape_query, 16)
	var obstacles: Array = []

	for hit in hits:
		var collider = hit.get("collider")
		if collider is StaticBody2D:
			var obs_pos: Vector2 = collider.global_position
			var obs_radius: float = 42.0 # Standard big meteor radius fallback
			
			if collider is Obstacle:
				var col_shape = collider.get_node_or_null("CollisionShape2D")
				if col_shape and col_shape.shape is CircleShape2D:
					obs_radius = col_shape.shape.radius
			elif collider.has_node("CollisionShape2D"):
				var cs = collider.get_node("CollisionShape2D")
				if cs and cs.shape is CircleShape2D:
					obs_radius = cs.shape.radius

			obstacles.append({
				"pos": obs_pos,
				"radius": obs_radius,
				"collider": collider
			})

	return obstacles

## Finds the closest obstacle whose inflated footprint intersects the travel segment to the target.
func _find_primary_blocking_obstacle(
	current_pos: Vector2,
	target_pos: Vector2,
	obstacles: Array
) -> Dictionary:
	var seg_v: Vector2 = target_pos - current_pos
	var seg_len_sq: float = seg_v.length_squared()
	if seg_len_sq < 1.0:
		return {}

	var blocking: Array = []

	for obs in obstacles:
		var obs_pos: Vector2 = obs["pos"]
		var obs_radius: float = obs["radius"]
		var eff_radius: float = obs_radius + body_radius + safety_margin

		# Project obstacle center onto travel segment
		var w: Vector2 = obs_pos - current_pos
		var t: float = clampf(w.dot(seg_v) / seg_len_sq, 0.0, 1.0)
		var closest_pt: Vector2 = current_pos + seg_v * t
		var dist_to_seg: float = obs_pos.distance_to(closest_pt)

		# Check if segment passes within body-width clearance of obstacle
		if dist_to_seg < eff_radius:
			# Verify the obstacle is in front of the entity (not behind)
			if w.dot(seg_v) > -eff_radius * 0.25:
				var dist_sq: float = current_pos.distance_squared_to(obs_pos)
				blocking.append({
					"pos": obs_pos,
					"radius": obs_radius,
					"dist_sq": dist_sq,
					"eff_radius": eff_radius
				})

	if blocking.is_empty():
		return {}

	# Sort by proximity to entity; route around closest obstacle first
	blocking.sort_custom(func(a, b): return a["dist_sq"] < b["dist_sq"])
	return blocking[0]

## Computes detour direction around the blocking obstacle circle.
func _compute_detour_direction(
	current_pos: Vector2,
	target_pos: Vector2,
	obs_pos: Vector2,
	eff_radius: float,
	space_state: PhysicsDirectSpaceState2D,
	direct_dir: Vector2
) -> Vector2:
	var v_to_obs: Vector2 = obs_pos - current_pos
	var dist_to_obs: float = v_to_obs.length()

	var dir_left: Vector2
	var dir_right: Vector2

	if dist_to_obs > eff_radius:
		# Entity is outside the inflated clearance boundary: calculate tangents to the circle
		var angle_to_obs: float = v_to_obs.angle()
		var alpha: float = asin(clampf(eff_radius / dist_to_obs, 0.0, 0.999))
		# Add 5° outward margin to prevent scraping the perimeter
		var buffer_angle: float = deg_to_rad(6.0)
		dir_left = Vector2.from_angle(angle_to_obs - alpha - buffer_angle)
		dir_right = Vector2.from_angle(angle_to_obs + alpha + buffer_angle)
	else:
		# Entity is already close or touching the obstacle: steer along perimeter with outward push
		var norm_out: Vector2 = (current_pos - obs_pos).normalized()
		if norm_out == Vector2.ZERO:
			norm_out = -direct_dir
		var tang_left: Vector2 = Vector2(-norm_out.y, norm_out.x)
		var tang_right: Vector2 = Vector2(norm_out.y, -norm_out.x)
		dir_left = (tang_left * 0.85 + norm_out * 0.45).normalized()
		dir_right = (tang_right * 0.85 + norm_out * 0.45).normalized()

	# Determine side if not yet latched
	if avoidance_side == 0:
		# Check if either candidate direction hits a secondary obstacle
		var ray_len: float = 65.0
		var hit_l: Dictionary = _cast_probe(current_pos, dir_left * ray_len, space_state)
		var hit_r: Dictionary = _cast_probe(current_pos, dir_right * ray_len, space_state)

		if hit_l.is_empty() and not hit_r.is_empty():
			avoidance_side = -1 # Left is clear, right is blocked
		elif hit_r.is_empty() and not hit_l.is_empty():
			avoidance_side = 1 # Right is clear, left is blocked
		else:
			# Both clear or both blocked: compare progress towards target
			var score_l: float = dir_left.dot(direct_dir)
			var score_r: float = dir_right.dot(direct_dir)

			if absf(score_l - score_r) > 0.05:
				avoidance_side = -1 if score_l > score_r else 1
			else:
				# Exact collinear / symmetrical case (Requirement 3):
				# Deterministic choice: break tie consistently to left (-1)
				avoidance_side = -1

	# Follow latched side
	var chosen_dir: Vector2 = dir_left if avoidance_side == -1 else dir_right

	# Verify chosen direction does not immediately collide with adjacent geometry
	var immediate_probe: Dictionary = _cast_probe(current_pos, chosen_dir * 30.0, space_state)
	if not immediate_probe.is_empty():
		# Rotate further outward
		var extra_rot: float = deg_to_rad(15.0) * (-1.0 if avoidance_side == -1 else 1.0)
		chosen_dir = chosen_dir.rotated(extra_rot)

	return chosen_dir

## Helper to cast a ray probe against Layer 1 World obstacles.
func _cast_probe(from_pos: Vector2, motion: Vector2, space_state: PhysicsDirectSpaceState2D) -> Dictionary:
	var query = PhysicsRayQueryParameters2D.create(from_pos, from_pos + motion, 1)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	return space_state.intersect_ray(query)

## Clears avoidance state (used on reset or target switch).
func reset() -> void:
	avoidance_side = 0
	stuck_timer = 0.0
	last_position = Vector2.ZERO
