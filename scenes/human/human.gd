extends Node3D
class_name Human
# Controls the animation tree's transitions for this animated character.

# # It has a signal connected to the player state machine, and uses the resulting
# state names to translate them into the states for the animation tree.


enum States {IDLE, RUN, AIR, LAND, FIGHT_PUNCH}

@onready var animation_tree: AnimationTree = $AnimationTree
@onready var animation_player: AnimationPlayer = $AnimationPlayer

var _playback: AnimationNodeStateMachinePlayback
var is_in_run_state: bool = false
var move_direction: = Vector3.ZERO: set = set_move_direction
var is_moving: = false: set = set_is_moving
var rotation_speed: float = 10.0  # Speed for character rotation

# Footstep sound timing
var footstep_timer: float = 0.0
var last_footstep: int = 0  # 0 = none, 1 = first step, 2 = second step
const FOOTSTEP_TIMING_1: float = 0.17  # First footstep at 170ms
const FOOTSTEP_TIMING_2: float = 0.45  # Second footstep at 450ms
const FOOTSTEP_CYCLE_TIME: float = 0.6  # Total cycle time for run animation
const FOOTSTEP_VOLUME_DB: float = -1.0  # Reduced volume for footsteps

@onready var root_node: Node3D = $root  # Get reference to the root node for rotation
@onready var body_001: MeshInstance3D = $root/Skeleton3D/body_001


func _ready() -> void:
	# Ensure animation tree is properly activated
	animation_tree.active = true
	# Wait a frame for the tree to initialize
	await get_tree().process_frame
	# Get the playback object after the tree is active
	_playback = animation_tree.get("parameters/playback")
	# Start with idle animation
	if _playback:
		_playback.start("idle")
	# Disable automatic advance conditions initially
	animation_tree.set("parameters/conditions/is_moving", false)
	animation_tree.set("parameters/conditions/!is_moving", true)
	
	# Ensure run animation loops
	if animation_player and animation_player.has_animation("run"):
		var run_anim = animation_player.get_animation("run")
		if run_anim:
			run_anim.loop_mode = Animation.LOOP_LINEAR


func set_move_direction(direction: Vector3) -> void:
	move_direction = direction
	if animation_tree.active:
		# Calculate blend value based on movement speed/intensity
		# The direction length represents the movement speed (0.8 for walk, 1.0 for sprint)
		var blend_value = clamp(direction.length(), 0.0, 1.0)
		animation_tree.set("parameters/move_ground/blend_position", blend_value)


func set_is_moving(value: bool) -> void:
	is_moving = value
	if animation_tree.active:
		animation_tree.set("parameters/conditions/is_moving", value)
		animation_tree.set("parameters/conditions/!is_moving", not value)


func _physics_process(delta: float) -> void:
	# Handle footstep sounds when in run state
	if is_in_run_state and is_moving:
		footstep_timer += delta
		
		# Check if we should play the first footstep
		if footstep_timer >= FOOTSTEP_TIMING_1 and last_footstep == 0:
			_play_footstep()
			last_footstep = 1
		# Check if we should play the second footstep
		elif footstep_timer >= FOOTSTEP_TIMING_2 and last_footstep == 1:
			_play_footstep()
			last_footstep = 2
		# Reset the cycle
		elif footstep_timer >= FOOTSTEP_CYCLE_TIME:
			footstep_timer = 0.0
			last_footstep = 0
	else:
		# Reset footstep tracking when not moving
		footstep_timer = 0.0
		last_footstep = 0
	
	# Face movement direction when moving on land
	if is_moving and move_direction.length() > 0.1:
		# Convert world-space movement direction to local space
		# Since the human is a child of the player, and the player rotates with camera,
		# we need to compensate for the parent's rotation
		var parent_transform = get_parent().global_transform
		var local_direction = parent_transform.basis.inverse() * move_direction
		
		# Calculate target rotation based on local movement direction
		var target_rotation = atan2(local_direction.x, local_direction.z)
		
		# Smoothly rotate the root node towards the target direction
		if root_node:
			root_node.rotation.y = lerp_angle(root_node.rotation.y, target_rotation, rotation_speed * delta)


func transition_to(state_id: int) -> void:
	if not _playback:
		_playback = animation_tree.get("parameters/playback")
		if not _playback:
			push_error("AnimationTree playback not available")
			return
	
	# Get current state to avoid redundant transitions
	var current_state = _playback.get_current_node()
	
	match state_id:
		States.IDLE:
			is_in_run_state = false
			if current_state == "fight_punch" || current_state == "idle_to_fight" || current_state == "idle_to_fight back":
				_playback.travel("fight_idle")
			elif current_state != "idle":
				_playback.travel("idle")
		States.LAND:
			is_in_run_state = false
			if current_state != "land":
				_playback.travel("land")
		States.RUN:
			if current_state != "move_ground":
				is_in_run_state = true
				_playback.travel("move_ground")
				# Force the animation to restart if needed
				if _playback.get_current_node() == "move_ground":
					_playback.start("move_ground")
		States.AIR:
			is_in_run_state = false
			if current_state != "jump":
				_playback.travel("jump")
		States.FIGHT_PUNCH:
			is_in_run_state = false
			if current_state != "fight_punch":
				_playback.travel("fight_punch")
		_:
			is_in_run_state = false
			if current_state == "fight_punch" || current_state == "idle_to_fight" || current_state == "idle_to_fight back":
				_playback.travel("fight_idle")
			elif current_state != "idle":
				_playback.travel("idle")


func set_surface_colors(colors_array: Array[Color]):
	for i in range(3):
		if i >= colors_array.size():
			break
		set_surface_color(i, colors_array[i])


func set_surface_color(surface_index: int, new_color: Color):
	# Safety: make sure the surface exists
	if body_001.mesh == null or surface_index >= body_001.mesh.get_surface_count():
		push_error("body_001 doesn't have surface number " + str(surface_index))
		return
	
	# Get or create the override material for that surface
	var mat := body_001.get_surface_override_material(surface_index)
	if mat == null:
		# start from the existing material if there is one, otherwise make a fresh StandardMaterial3D
		var base := body_001.mesh.surface_get_material(surface_index)
		mat = base.duplicate() if (base != null) else StandardMaterial3D.new()
		body_001.set_surface_override_material(surface_index, mat)
	
	# Set the albedo color (StandardMaterial3D)
	if mat is StandardMaterial3D:
		(mat as StandardMaterial3D).albedo_color = new_color
	elif mat is ShaderMaterial:
		# If it's a ShaderMaterial, set the appropriate uniform your shader uses
		(mat as ShaderMaterial).set_shader_parameter("albedo_color", new_color)


func get_surface_color(surface_index: int) -> Color:
	# Safety: make sure the surface exists
	if body_001.mesh == null or surface_index >= body_001.mesh.get_surface_count():
		push_error("body_001 doesn't have surface number " + str(surface_index))
		return Color.TRANSPARENT
	
	# Get or create the override material for that surface
	var mat := body_001.get_surface_override_material(surface_index)
	if mat == null:
		return Color.TRANSPARENT
	
	# Set the albedo color (StandardMaterial3D)
	if mat is StandardMaterial3D:
		return (mat as StandardMaterial3D).albedo_color
	elif mat is ShaderMaterial:
		# If it's a ShaderMaterial, set the appropriate uniform your shader uses
		return (mat as ShaderMaterial).get_shader_parameter("albedo_color")
	
	return Color.TRANSPARENT


func _play_footstep() -> void:
	# Play footstep sound using SoundManager
	# Get the parent's global position (player or NPC)
	var parent = get_parent()
	if parent:
		var foot_position = parent.global_position
		# Play with slight pitch variation for variety
		var pitch = randf_range(0.9, 1.1)
		SoundManager.play_sound(SoundManager.SoundType.FOOTSTEP, foot_position, pitch, FOOTSTEP_VOLUME_DB, false, null)
