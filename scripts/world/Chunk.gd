class_name Chunk
extends Node2D

## Reusable Chunk node representing a 1024x1024 segment of the infinite world.
## Manages tiled background and deterministic obstacle generation.

const METEOR_VARIANTS: Array[Dictionary] = [
	{
		"path": "res://SpaceShooterRedux/PNG/Meteors/meteorBrown_big1.png",
		"radius": 42.0,
		"damage": 15.0
	},
	{
		"path": "res://SpaceShooterRedux/PNG/Meteors/meteorBrown_big2.png",
		"radius": 42.0,
		"damage": 15.0
	},
	{
		"path": "res://SpaceShooterRedux/PNG/Meteors/meteorBrown_med1.png",
		"radius": 24.0,
		"damage": 10.0
	},
	{
		"path": "res://SpaceShooterRedux/PNG/Meteors/meteorBrown_small1.png",
		"radius": 15.0,
		"damage": 5.0
	},
	{
		"path": "res://SpaceShooterRedux/PNG/Meteors/meteorGrey_big1.png",
		"radius": 42.0,
		"damage": 15.0
	},
	{
		"path": "res://SpaceShooterRedux/PNG/Meteors/meteorGrey_med1.png",
		"radius": 24.0,
		"damage": 10.0
	}
]

var chunk_coord: Vector2i = Vector2i.ZERO
var run_seed: int = 1337

@onready var background: TextureRect = $Background
@onready var obstacles_container: Node2D = $Obstacles

var _obstacle_scene: PackedScene = preload("res://Scenes/world/obstacles/Obstacle.tscn")
var _cached_textures: Dictionary = {}

func setup(coord: Vector2i, p_seed: int) -> void:
	chunk_coord = coord
	run_seed = p_seed
	global_position = WorldConfig.chunk_coord_to_world_origin(coord)
	_generate_chunk()

func _generate_chunk() -> void:
	# Deterministic PRNG seeded strictly by coord and run_seed
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = WorldConfig.get_chunk_seed(chunk_coord, run_seed)

	var target_count: int = rng.randi_range(WorldConfig.OBSTACLE_COUNT_MIN, WorldConfig.OBSTACLE_COUNT_MAX)
	var placed_local_positions: Array[Vector2] = []
	var max_attempts: int = target_count * 5

	for attempt in range(max_attempts):
		if placed_local_positions.size() >= target_count:
			break

		var local_pos = Vector2(
			rng.randf_range(WorldConfig.OBSTACLE_MARGIN, WorldConfig.CHUNK_SIZE.x - WorldConfig.OBSTACLE_MARGIN),
			rng.randf_range(WorldConfig.OBSTACLE_MARGIN, WorldConfig.CHUNK_SIZE.y - WorldConfig.OBSTACLE_MARGIN)
		)

		var world_pos = global_position + local_pos

		# Safe spawn zone around world origin
		if world_pos.distance_to(Vector2.ZERO) < WorldConfig.SAFE_SPAWN_RADIUS:
			continue

		# Spacing validation against other obstacles in chunk
		var too_close: bool = false
		for existing_pos in placed_local_positions:
			if local_pos.distance_to(existing_pos) < WorldConfig.OBSTACLE_MIN_DISTANCE:
				too_close = true
				break

		if too_close:
			continue

		placed_local_positions.append(local_pos)

		# Select random variant deterministically
		var variant_idx: int = rng.randi_range(0, METEOR_VARIANTS.size() - 1)
		var variant: Dictionary = METEOR_VARIANTS[variant_idx]

		_spawn_obstacle(local_pos, variant)

	# Generate decorative background stars for subtle parallax / depth (M10-08)
	var star_paths: Array[String] = [
		"res://SpaceShooterRedux/PNG/Effects/star1.png",
		"res://SpaceShooterRedux/PNG/Effects/star2.png",
		"res://SpaceShooterRedux/PNG/Effects/star3.png"
	]
	var star_count: int = rng.randi_range(6, 12)
	for i in range(star_count):
		var sp_path = star_paths[rng.randi() % star_paths.size()]
		if not _cached_textures.has(sp_path):
			_cached_textures[sp_path] = load(sp_path)
		var star_sprite = Sprite2D.new()
		star_sprite.texture = _cached_textures[sp_path]
		star_sprite.position = Vector2(rng.randf_range(20.0, 1004.0), rng.randf_range(20.0, 1004.0))
		star_sprite.modulate = Color(0.7, 0.85, 1.0, rng.randf_range(0.25, 0.6))
		star_sprite.scale = Vector2.ONE * rng.randf_range(0.5, 0.9)
		star_sprite.z_index = -1
		add_child(star_sprite)

func _spawn_obstacle(local_pos: Vector2, variant: Dictionary) -> void:
	var obs: Obstacle = _obstacle_scene.instantiate() as Obstacle
	obs.position = local_pos
	
	var tex_path: String = variant["path"]
	if not _cached_textures.has(tex_path):
		_cached_textures[tex_path] = load(tex_path)
	
	obstacles_container.add_child(obs)
	obs.setup(_cached_textures[tex_path], variant["radius"], variant["damage"])
