## TouchControls.gd
## On-screen virtual joystick and touch pause button for mobile and touch devices.
## Feeds Player.input_override and Player._use_input_override without duplicating movement code.
class_name TouchControls
extends CanvasLayer

signal pause_requested

@export var base_radius: float = 70.0 # ~140 px diameter
@export var knob_radius: float = 30.0 # ~60 px diameter
@export var deadzone: float = 0.15

var player_ref: Node = null
var is_touch_active: bool = false
var force_touch_mode: bool = false

var _touch_id: int = -1
var _joystick_center: Vector2 = Vector2.ZERO
var _knob_offset: Vector2 = Vector2.ZERO
var _is_dragging: bool = false
var _output_vector: Vector2 = Vector2.ZERO

@onready var joystick_container: Control = $JoystickContainer
@onready var joystick_base: Control = $JoystickContainer/Base
@onready var joystick_knob: Control = $JoystickContainer/Base/Knob
@onready var pause_button: Button = $PauseButton

func _ready() -> void:
	layer = 40 # Below overlays (50) and above HUD (10)
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	# Check CLI arguments for --touch-demo
	for arg in OS.get_cmdline_args():
		if arg == "--touch-demo":
			force_touch_mode = true
			break
			
	# Determine initial visibility
	var touch_available = DisplayServer.is_touchscreen_available() or force_touch_mode
	visible = touch_available
	
	if pause_button:
		pause_button.pressed.connect(_on_pause_button_pressed)
		
	get_viewport().size_changed.connect(_update_layout_positions)
	_update_layout_positions()

func set_player(player: Node) -> void:
	player_ref = player
	if not is_instance_valid(player_ref) or not _is_dragging:
		_reset_joystick()

func _update_layout_positions() -> void:
	var vp_size = get_viewport().get_visible_rect().size
	var safe_area = DisplayServer.get_display_safe_area()
	
	# Safe area insets relative to window
	var inset_left = 0.0
	var inset_top = 0.0
	var inset_right = 0.0
	var inset_bottom = 0.0
	
	var win_size = Vector2(DisplayServer.window_get_size())
	if win_size.x > 0 and win_size.y > 0 and safe_area.size.x > 0 and safe_area.size.y > 0:
		var scale_x = vp_size.x / win_size.x
		var scale_y = vp_size.y / win_size.y
		inset_left = safe_area.position.x * scale_x
		inset_top = safe_area.position.y * scale_y
		inset_right = (win_size.x - (safe_area.position.x + safe_area.size.x)) * scale_x
		inset_bottom = (win_size.y - (safe_area.position.y + safe_area.size.y)) * scale_y
	
	# Position Joystick in bottom-left
	var margin_left = maxf(40.0, inset_left + 30.0)
	var margin_bottom = maxf(40.0, inset_bottom + 30.0)
	_joystick_center = Vector2(margin_left + base_radius, vp_size.y - margin_bottom - base_radius)
	
	if joystick_container:
		joystick_container.position = _joystick_center - Vector2(base_radius, base_radius)
		joystick_container.custom_minimum_size = Vector2(base_radius * 2, base_radius * 2)
		joystick_container.size = joystick_container.custom_minimum_size
	
	# Position Pause Button in top-right
	if pause_button:
		var margin_right = maxf(30.0, inset_right + 20.0)
		var margin_top = maxf(30.0, inset_top + 20.0)
		pause_button.position = Vector2(vp_size.x - margin_right - pause_button.size.x, margin_top)

func _process(_delta: float) -> void:
	if get_tree().paused:
		return
	if _is_dragging and is_instance_valid(player_ref):
		player_ref.input_override = _output_vector
		player_ref._use_input_override = true

func _input(event: InputEvent) -> void:
	if not visible:
		return
		
	# Touch screen events
	if event is InputEventScreenTouch:
		if event.pressed:
			_handle_touch_down(event.position, event.index)
		elif event.index == _touch_id:
			_handle_touch_up(event.index)
	elif event is InputEventScreenDrag:
		if event.index == _touch_id:
			_handle_touch_drag(event.position)
			
	# Desktop mouse fallback for --touch-demo or tests
	elif force_touch_mode:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_handle_touch_down(event.position, 999)
			elif _touch_id == 999:
				_handle_touch_up(999)
		elif event is InputEventMouseMotion and _touch_id == 999:
			_handle_touch_drag(event.position)

func _handle_touch_down(pos: Vector2, id: int) -> void:
	if _touch_id != -1:
		return # Already tracking a primary movement finger
		
	var dist = pos.distance_to(_joystick_center)
	# Allow touching anywhere within base or bottom-left region
	var vp_size = get_viewport().get_visible_rect().size
	var in_touch_zone = (pos.x <= vp_size.x * 0.4 and pos.y >= vp_size.y * 0.5) or (dist <= base_radius * 1.5)
	
	if in_touch_zone:
		_touch_id = id
		_is_dragging = true
		is_touch_active = true
		_update_knob(pos)
		get_viewport().set_input_as_handled()

func _handle_touch_drag(pos: Vector2) -> void:
	if not _is_dragging:
		return
	_update_knob(pos)
	get_viewport().set_input_as_handled()

func _handle_touch_up(id: int = -1) -> void:
	if id != -1 and _touch_id != -1 and id != _touch_id:
		return
	_reset_joystick()
	get_viewport().set_input_as_handled()

func _update_knob(touch_pos: Vector2) -> void:
	var diff = touch_pos - _joystick_center
	var dist = diff.length()
	
	if dist > base_radius:
		diff = diff.normalized() * base_radius
		dist = base_radius
		
	_knob_offset = diff
	
	# Apply deadzone and normalisation
	var norm = dist / base_radius
	if norm < deadzone:
		_output_vector = Vector2.ZERO
	else:
		var scaled = (norm - deadzone) / (1.0 - deadzone)
		_output_vector = diff.normalized() * scaled
		
	if is_instance_valid(player_ref):
		player_ref.input_override = _output_vector
		player_ref._use_input_override = true
		
	if joystick_knob:
		joystick_knob.position = Vector2(base_radius, base_radius) + _knob_offset - Vector2(knob_radius, knob_radius)

func _reset_joystick() -> void:
	_touch_id = -1
	_is_dragging = false
	is_touch_active = false
	_knob_offset = Vector2.ZERO
	_output_vector = Vector2.ZERO
	
	if joystick_knob:
		joystick_knob.position = Vector2(base_radius, base_radius) - Vector2(knob_radius, knob_radius)
		
	if is_instance_valid(player_ref):
		player_ref.input_override = Vector2.ZERO
		player_ref._use_input_override = false

func _on_pause_button_pressed() -> void:
	pause_requested.emit()

func get_output_vector() -> Vector2:
	return _output_vector

func is_dragging() -> bool:
	return _is_dragging
