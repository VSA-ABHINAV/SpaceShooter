class_name WorldConfig
extends RefCounted

## Authoritative Configuration for Infinite World Generation & Coordinates.
## Centralizes balance values to prevent magic numbers across scripts.

const CHUNK_SIZE: Vector2i = Vector2i(1024, 1024)
const LOAD_RADIUS: int = 2          ## 5x5 chunks active around player (25 chunks)
const UNLOAD_RADIUS: int = 3        ## Chunks beyond this radius are unloaded (hysteresis)
const PIXELS_PER_METER: float = 50.0
const SAFE_SPAWN_RADIUS: float = 250.0  ## Safe zone around world spawn (0, 0)
const OBSTACLE_COUNT_MIN: int = 4
const OBSTACLE_COUNT_MAX: int = 7
const OBSTACLE_MIN_DISTANCE: float = 120.0 ## Min distance between obstacles in chunk
const OBSTACLE_MARGIN: float = 70.0        ## Margin from chunk edge

## Converts any continuous world position to integer chunk coordinates.
## Handles negative coordinates cleanly via floor division.
static func world_to_chunk_coord(world_pos: Vector2, chunk_size: Vector2i = CHUNK_SIZE) -> Vector2i:
	return Vector2i(
		floori(world_pos.x / float(chunk_size.x)),
		floori(world_pos.y / float(chunk_size.y))
	)

## Converts integer chunk coordinates to top-left world origin position.
static func chunk_coord_to_world_origin(coord: Vector2i, chunk_size: Vector2i = CHUNK_SIZE) -> Vector2:
	return Vector2(coord.x * chunk_size.x, coord.y * chunk_size.y)

## Generates a stable 64-bit integer hash from chunk coordinates and run seed.
static func get_chunk_seed(coord: Vector2i, run_seed: int) -> int:
	return hash(Vector3i(coord.x, coord.y, run_seed))
