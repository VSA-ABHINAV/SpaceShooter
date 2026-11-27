## TargetingSystem.gd
## Shared targeting utility for weapons.
## Selects the nearest valid, living enemy within range with direct line of sight (M5-LOS-01).
class_name TargetingSystem
extends RefCounted

## Projectile half-width / radius clearance margin (matches PlayerProjectile radius 6.0 px).
const PROJECTILE_CLEARANCE_MARGIN: float = 6.0

## Checks whether there is an unobstructed line of sight between from_pos and to_pos against solid World obstacles (Layer 1).
## If clearance_margin > 0, checks both the center ray and lateral offset rays matching projectile width.
static func has_line_of_sight(
	space_state: PhysicsDirectSpaceState2D,
	from_pos: Vector2,
	to_pos: Vector2,
	clearance_margin: float = PROJECTILE_CLEARANCE_MARGIN,
	ignored_bodies: Array = []
) -> bool:
	if space_state == null:
		return true
	
	if from_pos.distance_squared_to(to_pos) < 1.0:
		return true

	# 1. Primary center ray
	var query := PhysicsRayQueryParameters2D.create(from_pos, to_pos, 1) # Layer 1: World
	query.collide_with_areas = false
	query.collide_with_bodies = true
	if not ignored_bodies.is_empty():
		query.exclude = ignored_bodies

	var hit := space_state.intersect_ray(query)
	if not hit.is_empty():
		return false

	# 2. If clearance margin is requested, check lateral offset rays to ensure projectile corridor clearance
	if clearance_margin > 0.0:
		var dir := (to_pos - from_pos).normalized()
		var perp := Vector2(-dir.y, dir.x) * clearance_margin
		
		var query_left := PhysicsRayQueryParameters2D.create(from_pos + perp, to_pos + perp, 1)
		query_left.collide_with_areas = false
		query_left.collide_with_bodies = true
		if not ignored_bodies.is_empty():
			query_left.exclude = ignored_bodies
		if not space_state.intersect_ray(query_left).is_empty():
			return false
			
		var query_right := PhysicsRayQueryParameters2D.create(from_pos - perp, to_pos - perp, 1)
		query_right.collide_with_areas = false
		query_right.collide_with_bodies = true
		if not ignored_bodies.is_empty():
			query_right.exclude = ignored_bodies
		if not space_state.intersect_ray(query_right).is_empty():
			return false

	return true

## Finds the nearest alive enemy in group "enemies" within max_range of origin with direct line of sight.
static func find_nearest_target(
	tree: SceneTree,
	origin: Vector2,
	max_range: float,
	space_state: PhysicsDirectSpaceState2D = null,
	clearance_margin: float = PROJECTILE_CLEARANCE_MARGIN,
	ignored_bodies: Array = []
) -> EnemyBase:
	if not tree:
		return null
	
	if space_state == null and tree.root:
		var w2d = tree.root.get_world_2d()
		if w2d:
			space_state = w2d.direct_space_state
	
	var enemies: Array[Node] = tree.get_nodes_in_group("enemies")
	var candidates: Array[Dictionary] = []
	var max_range_sq: float = max_range * max_range
	
	for node in enemies:
		if not is_instance_valid(node) or node.is_queued_for_deletion():
			continue
		var enemy = node as EnemyBase
		if not enemy or not enemy.is_alive():
			continue
		
		var dist_sq: float = origin.distance_squared_to(enemy.global_position)
		if dist_sq <= max_range_sq:
			candidates.append({
				"enemy": enemy,
				"dist_sq": dist_sq
			})
	
	if candidates.is_empty():
		return null
	
	# Sort ascending by distance: nearest candidate checked first
	candidates.sort_custom(func(a, b): return a["dist_sq"] < b["dist_sq"])
	
	if space_state == null:
		return candidates[0]["enemy"]
	
	# Find nearest candidate with direct line of sight
	for cand in candidates:
		var enemy: EnemyBase = cand["enemy"]
		if has_line_of_sight(space_state, origin, enemy.global_position, clearance_margin, ignored_bodies):
			return enemy
	
	return null
