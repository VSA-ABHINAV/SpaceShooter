class_name ChunkManager
extends Node2D

## ChunkManager manages the infinite 2D world around the player.
## Generates, tracks, and unloads 1024x1024 chunks on demand.
## Also maintains cumulative distance travelled.

signal distance_updated(total_meters: float)
signal chunk_loaded(coord: Vector2i)
signal chunk_unloaded(coord: Vector2i)

@export var target: Node2D
@export var run_seed: int = 1337

var active_chunks: Dictionary = {}  ## Vector2i -> Chunk
var total_distance_pixels: float = 0.0

var _last_chunk_coord: Vector2i = Vector2i(999999, 999999)
var _last_target_pos: Vector2 = Vector2.ZERO
var _has_last_pos: bool = false
var _chunk_scene: PackedScene = preload("res://Scenes/world/Chunk.tscn")

func _ready() -> void:
	if not target:
		target = get_tree().get_first_node_in_group("player")
		if not target:
			target = get_parent().get_node_or_null("Player")
	
	if target:
		_last_target_pos = target.global_position
		_has_last_pos = true
		var initial_coord = WorldConfig.world_to_chunk_coord(target.global_position)
		_update_chunks(initial_coord)
		_last_chunk_coord = initial_coord

func _physics_process(_delta: float) -> void:
	if not target:
		return

	# --- 1. Distance tracking ---
	if _has_last_pos:
		var step: float = target.global_position.distance_to(_last_target_pos)
		if step > 0.001 and step < 5000.0:
			total_distance_pixels += step
			distance_updated.emit(get_total_distance_meters())
	_last_target_pos = target.global_position
	_has_last_pos = true

	# --- 2. Chunk lifecycle check ---
	var current_coord: Vector2i = WorldConfig.world_to_chunk_coord(target.global_position)
	if current_coord != _last_chunk_coord or active_chunks.is_empty():
		_update_chunks(current_coord)
		_last_chunk_coord = current_coord

func _update_chunks(center_coord: Vector2i) -> void:
	# Load missing required chunks
	for x in range(center_coord.x - WorldConfig.LOAD_RADIUS, center_coord.x + WorldConfig.LOAD_RADIUS + 1):
		for y in range(center_coord.y - WorldConfig.LOAD_RADIUS, center_coord.y + WorldConfig.LOAD_RADIUS + 1):
			var coord: Vector2i = Vector2i(x, y)
			if not active_chunks.has(coord):
				_load_chunk(coord)

	# Unload distant chunks outside retention radius (hysteresis)
	var coords_to_remove: Array[Vector2i] = []
	for coord in active_chunks.keys():
		var dx: int = abs(coord.x - center_coord.x)
		var dy: int = abs(coord.y - center_coord.y)
		if dx > WorldConfig.UNLOAD_RADIUS or dy > WorldConfig.UNLOAD_RADIUS:
			coords_to_remove.append(coord)

	for coord in coords_to_remove:
		_unload_chunk(coord)

func _load_chunk(coord: Vector2i) -> void:
	var chunk: Chunk = _chunk_scene.instantiate() as Chunk
	add_child(chunk)
	chunk.setup(coord, run_seed)
	active_chunks[coord] = chunk
	chunk_loaded.emit(coord)

func _unload_chunk(coord: Vector2i) -> void:
	if active_chunks.has(coord):
		var chunk: Chunk = active_chunks[coord]
		active_chunks.erase(coord)
		chunk.queue_free()
		chunk_unloaded.emit(coord)

## Public accessors
func get_total_distance_meters() -> float:
	return total_distance_pixels / WorldConfig.PIXELS_PER_METER

func get_active_chunk_count() -> int:
	return active_chunks.size()

func get_player_chunk_coord() -> Vector2i:
	if target:
		return WorldConfig.world_to_chunk_coord(target.global_position)
	return Vector2i.ZERO

func is_chunk_active(coord: Vector2i) -> bool:
	return active_chunks.has(coord)
