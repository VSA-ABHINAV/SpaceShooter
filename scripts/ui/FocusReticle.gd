## FocusReticle.gd
## Visual reticle drawing 4 corner brackets around the player's focus target.
## Strictly non-green (white/cyan brackets). Dims when blocked by meteor or out of range.
## Display-only: no collider, no gameplay effects, no difficulty display.
class_name FocusReticle
extends Node2D

var target: EnemyBase = null
var is_engaged: bool = false ## True when target is in range and line of sight is clear
var base_color: Color = Color(0.35, 0.9, 1.0)
var current_alpha: float = 0.95
var draw_color: Color = Color(0.35, 0.9, 1.0, 0.95)

func _ready() -> void:
	z_index = 25 # Above world entities and meteors, below HUD CanvasLayers
	top_level = true # Renders in global world space, independent of player position/rotation
	visible = false
	current_alpha = 0.95 if is_engaged else 0.35
	draw_color = Color(base_color.r, base_color.g, base_color.b, current_alpha)

func set_target(p_target: EnemyBase) -> void:
	target = p_target
	if not is_instance_valid(target) or not target.is_alive():
		visible = false
		target = null
	else:
		visible = true
		global_position = target.global_position
	queue_redraw()

func _process(_delta: float) -> void:
	if not is_instance_valid(target) or not target.is_alive():
		visible = false
		target = null
		return
		
	visible = true
	global_position = target.global_position
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(target) or not visible:
		return
		
	var radius: float = 34.0
	if target.collision_shape and target.collision_shape.shape is CircleShape2D:
		radius = maxf(28.0, target.collision_shape.shape.radius + 10.0)
			
	# Bright white/cyan when in range and unobstructed; dimmed when blocked by meteor or out of range
	# Strictly non-green!
	current_alpha = 0.95 if is_engaged else 0.35
	draw_color = Color(base_color.r, base_color.g, base_color.b, current_alpha)
	var bracket_len: float = 10.0
	var line_width: float = 2.0
	
	# Draw 4 corner brackets around target bounding radius
	# Top-Left corner
	draw_line(Vector2(-radius, -radius + bracket_len), Vector2(-radius, -radius), draw_color, line_width)
	draw_line(Vector2(-radius, -radius), Vector2(-radius + bracket_len, -radius), draw_color, line_width)
	# Top-Right corner
	draw_line(Vector2(radius - bracket_len, -radius), Vector2(radius, -radius), draw_color, line_width)
	draw_line(Vector2(radius, -radius), Vector2(radius, -radius + bracket_len), draw_color, line_width)
	# Bottom-Left corner
	draw_line(Vector2(-radius, radius - bracket_len), Vector2(-radius, radius), draw_color, line_width)
	draw_line(Vector2(-radius, radius), Vector2(-radius + bracket_len, radius), draw_color, line_width)
	# Bottom-Right corner
	draw_line(Vector2(radius - bracket_len, radius), Vector2(radius, radius), draw_color, line_width)
	draw_line(Vector2(radius, radius), Vector2(radius, radius - bracket_len), draw_color, line_width)
