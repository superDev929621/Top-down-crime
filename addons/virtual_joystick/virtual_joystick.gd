class_name VirtualJoystick

extends Control

## A simple virtual joystick for touchscreens, with useful options.
## Github: https://github.com/MarcoFazioRandom/Virtual-Joystick-Godot

# EXPORTED VARIABLE

## The color of the entire joystick control.
@export var joystick_color := Color(1.0, 1.0, 1.0, 0.5)

## The color of the button when the joystick is pressed.
@export var pressed_color := Color(0.75, 0.75, 0.75, 0.5)

## If the input is inside this range, the output is zero.
@export_range(0, 200, 1) var deadzone_size : float = 25

## The max distance the tip can reach.
@export_range(0, 500, 1) var clampzone_size : float = 75

enum JoystickLocation {
	FULL_SCREEN,
	LEFT,
	RIGHT,
	TOP_LEFT,
	BOTTOM_LEFT,
	TOP_RIGHT,
	BOTTOM_RIGHT,
	CUSTOM, # This won't override your custom presets.
}

## The location of joystick tappable area on the screen.
@export var joystick_location: JoystickLocation = JoystickLocation.FULL_SCREEN

enum Joystick_mode {
	FIXED, ## The joystick doesn't move.
	DYNAMIC, ## Every time the joystick area is pressed, the joystick position is set on the touched position.
	FOLLOWING ## When the finger moves outside the joystick area, the joystick will follow it.
}

## If the joystick stays in the same position or appears on the touched position when touch is started
@export var joystick_mode := Joystick_mode.DYNAMIC

enum Visibility_mode {
	ALWAYS, ## Always visible
	TOUCHSCREEN_ONLY, ## Visible on touch screens only
	WHEN_TOUCHED ## Visible only when touched
}

## If the joystick is always visible, or is shown only if there is a touchscreen
@export var visibility_mode := Visibility_mode.WHEN_TOUCHED

## If true, the joystick will only be shown if the game state is Playing.
@export var only_show_while_playing := true

## If true, only one action can be active at a time.
@export var only_one_action := true

## If true, the joystick uses Left, Right, Up, Down Input Actions (Project -> Project Settings -> Input Map)
@export var use_input_actions := true

@export var action_left := "player1_move_left" # was ui_left
@export var action_right := "player1_move_right" # was ui_right
@export var action_up := "player1_move_up" # was ui_up
@export var action_down := "player1_move_down" # was ui_down
## This action triggers as soon as the player touches the joystick, even if it's in the deadzone.
@export var action_touch := ""

# PUBLIC VARIABLES
## If the joystick is receiving inputs.
var is_pressed := false

# The joystick output.
var output := Vector2.ZERO

# Allows its parent to temporarily disable the joystick.
var dont_show: bool = false

# PRIVATE VARIABLES
var _touch_index : int = -1
var _was_available: bool = false # True if this control was available during the previous frame.
var debug_touch_enabled: bool = false

@onready var _base := $Base
@onready var _tip := $Base/Tip

@onready var _base_default_position : Vector2 = _base.position
@onready var _tip_default_position : Vector2 = _tip.position

#@onready var _default_color : Color = _tip.modulate


# FUNCTIONS
func _ready() -> void:
	if ProjectSettings.get_setting("input_devices/pointing/emulate_mouse_from_touch"):
		printerr("The Project Setting 'emulate_mouse_from_touch' should be set to False")
	if not ProjectSettings.get_setting("input_devices/pointing/emulate_touch_from_mouse"):
		printerr("The Project Setting 'emulate_touch_from_mouse' should be set to True")
	else:
		debug_touch_enabled = true
	
	print("virtual_joystick is_touchscreen_available = " + str(DisplayServer.is_touchscreen_available()))
	reset()


# We will try fixing iPhone mobile web by calling it when we start a new game again.
func reset():
	_base.modulate = joystick_color
	_tip.modulate = joystick_color
	
	if joystick_location != JoystickLocation.CUSTOM:
		self.offset_left = 0.0
		self.offset_top = 0.0
		self.offset_right = 0.0
		self.offset_bottom = 0.0
	
	if joystick_location == JoystickLocation.FULL_SCREEN:
		self.anchors_preset = Control.PRESET_FULL_RECT
	elif joystick_location == JoystickLocation.LEFT:
		self.anchor_left = 0.0
		self.anchor_top = 0.0
		self.anchor_right = 0.5
		self.anchor_bottom = 1.0
	elif joystick_location == JoystickLocation.RIGHT:
		self.anchor_left = 0.5
		self.anchor_top = 0.0
		self.anchor_right = 1.0
		self.anchor_bottom = 1.0
	elif joystick_location == JoystickLocation.TOP_LEFT:
		self.anchor_left = 0.0
		self.anchor_top = 0.0
		self.anchor_right = 0.5
		self.anchor_bottom = 0.5
	elif joystick_location == JoystickLocation.BOTTOM_LEFT:
		self.anchor_left = 0.0
		self.anchor_top = 0.5
		self.anchor_right = 0.5
		self.anchor_bottom = 1.0
	elif joystick_location == JoystickLocation.TOP_RIGHT:
		self.anchor_left = 0.5
		self.anchor_top = 0.0
		self.anchor_right = 1.0
		self.anchor_bottom = 0.5
	elif joystick_location == JoystickLocation.BOTTOM_RIGHT:
		self.anchor_left = 0.5
		self.anchor_top = 0.5
		self.anchor_right = 1.0
		self.anchor_bottom = 1.0
	
	is_pressed = false
	output = Vector2.ZERO
	dont_show = false
	_touch_index = -1
	_was_available = is_availabile()
	if !_was_available:
		hide()
	
	if not has_touchscreen() and visibility_mode == Visibility_mode.TOUCHSCREEN_ONLY:
		hide()
	
	if visibility_mode == Visibility_mode.WHEN_TOUCHED:
		hide()


func _process(_delta):
	if is_availabile():
		if !_was_available:
			show()
			if not has_touchscreen() and visibility_mode == Visibility_mode.TOUCHSCREEN_ONLY:
				hide()
			if visibility_mode == Visibility_mode.WHEN_TOUCHED:
				hide()
			_was_available = true
	else:
		if _was_available:
			hide()
			_was_available = false


func has_touchscreen() -> bool:
	return debug_touch_enabled || CommonFunctions.is_mobile_web() || CommonFunctions.is_mobile() || DisplayServer.is_touchscreen_available()


func is_availabile() -> bool:
	if !has_touchscreen():
		return false
	
	if only_show_while_playing && has_node("/root/GameManager"):
		var gm = get_node("/root/GameManager")
		var game_state = gm.get("high_level_game_state")
		if game_state != null:
			if gm.high_level_game_state != gm.HighLevelGameState.Playing:
				return false
	
	if dont_show:
		return false
	
	return true


func _input(event: InputEvent) -> void:
	if !is_availabile():
		return
	
	if event is InputEventScreenTouch:
		#print("InputEventScreenTouch pressed = " + str(event.pressed))
		if event.pressed:
			if _is_point_inside_joystick_area(event.position) and _touch_index == -1:
				if joystick_mode == Joystick_mode.DYNAMIC or joystick_mode == Joystick_mode.FOLLOWING or (joystick_mode == Joystick_mode.FIXED and _is_point_inside_base(event.position)):
					if joystick_mode == Joystick_mode.DYNAMIC or joystick_mode == Joystick_mode.FOLLOWING:
						_move_base(event.position)
					if visibility_mode == Visibility_mode.WHEN_TOUCHED:
						show()
					_touch_index = event.index
					_tip.modulate = pressed_color
					_update_joystick(event.position)
					get_viewport().set_input_as_handled()
					if !action_touch.is_empty():
						Input.action_press(action_touch)
		elif event.index == _touch_index:
			_reset()
			if visibility_mode == Visibility_mode.WHEN_TOUCHED:
				hide()
			get_viewport().set_input_as_handled()
			if !action_touch.is_empty() && Input.is_action_pressed(action_touch):
				Input.action_release(action_touch)
	elif event is InputEventScreenDrag:
		#print("InputEventScreenDrag index = " + str(event.index))
		if event.index == _touch_index:
			_update_joystick(event.position)
			get_viewport().set_input_as_handled()


func _move_base(new_position: Vector2) -> void:
	_base.global_position = new_position - _base.pivot_offset * get_global_transform_with_canvas().get_scale()


func _move_tip(new_position: Vector2) -> void:
	_tip.global_position = new_position - _tip.pivot_offset * _base.get_global_transform_with_canvas().get_scale()


func _is_point_inside_joystick_area(point: Vector2) -> bool:
	var x: bool = point.x >= global_position.x and point.x <= global_position.x + (size.x * get_global_transform_with_canvas().get_scale().x)
	var y: bool = point.y >= global_position.y and point.y <= global_position.y + (size.y * get_global_transform_with_canvas().get_scale().y)
	return x and y


func _get_base_radius() -> Vector2:
	return _base.size * _base.get_global_transform_with_canvas().get_scale() / 2


func _is_point_inside_base(point: Vector2) -> bool:
	var _base_radius = _get_base_radius()
	var center : Vector2 = _base.global_position + _base_radius
	var vector : Vector2 = point - center
	if vector.length_squared() <= _base_radius.x * _base_radius.x:
		return true
	else:
		return false


func _update_joystick(touch_position: Vector2) -> void:
	var _base_radius = _get_base_radius()
	var center : Vector2 = _base.global_position + _base_radius
	var vector : Vector2 = touch_position - center
	vector = vector.limit_length(clampzone_size)
	
	if joystick_mode == Joystick_mode.FOLLOWING and touch_position.distance_to(center) > clampzone_size:
		_move_base(touch_position - vector)
	
	_move_tip(center + vector)
	
	if vector.length_squared() > deadzone_size * deadzone_size:
		is_pressed = true
		output = (vector - (vector.normalized() * deadzone_size)) / (clampzone_size - deadzone_size)
	else:
		is_pressed = false
		output = Vector2.ZERO
	
	#var debug_string = "update_joystick vector = " + str(vector) + ", output = " + str(output) + " "
	#debug_string += "L" if Input.is_action_pressed(action_left) else ""
	#debug_string += "R" if Input.is_action_pressed(action_right) else ""
	#debug_string += "U" if Input.is_action_pressed(action_up) else ""
	#debug_string += "D" if Input.is_action_pressed(action_down) else ""
	#print(debug_string)
	if use_input_actions:
		# Release actions
		if output.x >= 0 and Input.is_action_pressed(action_left):
			Input.action_release(action_left)
		if output.x <= 0 and Input.is_action_pressed(action_right):
			Input.action_release(action_right)
		if output.y >= 0 and Input.is_action_pressed(action_up):
			Input.action_release(action_up)
		if output.y <= 0 and Input.is_action_pressed(action_down):
			Input.action_release(action_down)
		
		var is_horizontal = absf(output.x) > absf(output.y)
		if only_one_action:
			if !is_horizontal and Input.is_action_pressed(action_left):
				Input.action_release(action_left)
			if !is_horizontal and Input.is_action_pressed(action_right):
				Input.action_release(action_right)
			if is_horizontal and Input.is_action_pressed(action_up):
				Input.action_release(action_up)
			if is_horizontal and Input.is_action_pressed(action_down):
				Input.action_release(action_down)
		
		# Press actions
		if !only_one_action || is_horizontal:
			if output.x < 0:
				Input.action_press(action_left, -output.x)
			if output.x > 0:
				Input.action_press(action_right, output.x)
		if !only_one_action || !is_horizontal:
			if output.y < 0:
				Input.action_press(action_up, -output.y)
			if output.y > 0:
				Input.action_press(action_down, output.y)


func _reset():
	is_pressed = false
	output = Vector2.ZERO
	_touch_index = -1
	_tip.modulate = joystick_color #_default_color
	_base.position = _base_default_position
	_tip.position = _tip_default_position
	# Release actions
	if use_input_actions:
		for action in [action_left, action_right, action_down, action_up, action_touch]:
			if !action.is_empty() && Input.is_action_pressed(action):
				Input.action_release(action)
