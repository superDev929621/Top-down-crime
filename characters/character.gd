extends Node3D
class_name Character
# Controls the animation tree's transitions for this animated character.

# Player uses those state names to translate them into the states for the animation tree.
enum States {IDLE, RUN, JUMP, AIR, LAND, ATTACK, DYING}

@onready var animation_tree: AnimationTree = $AnimationTree
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var Death:Node3D=$Skeleton3D/BoneAttachment3D/Death
var _playback: AnimationNodeStateMachinePlayback
var move_direction := Vector3.ZERO
var rotation_speed: float = 10.0  # Speed for character rotation

# Footstep sound timing
var footstep_timer: float = 0.0
var last_footstep: int = 0  # 0 = none, 1 = first step, 2 = second step
const FOOTSTEP_TIMING_1: float = 0.17  # First footstep at 170ms
const FOOTSTEP_TIMING_2: float = 0.45  # Second footstep at 450ms
const FOOTSTEP_CYCLE_TIME: float = 0.6  # Total cycle time for run animation
const FOOTSTEP_VOLUME_DB: float = -1.0  # Reduced volume for footsteps

var current_colors: Dictionary = {}

@onready var skeleton_3d: Skeleton3D = $Skeleton3D
@onready var weapon_attachment: BoneAttachment3D = $Skeleton3D/weapon_attachment

var default_rotation: float = 0.0
var current_animation_state = States.IDLE
var player_controlled := true # player strafes while always looking forward while NPCs walk around randomly.

var start_attack_frames: int = 0 # It does not start attack animation right away, so this is to flag character as attacking for a few frames before animation begins.

var adjust_bone_name: String = "" # Defines bone that will be used to adjust character's position.
var last_anim_pos: float = 0.0 # Used to determine when the animation has looped.
var current_weapon:int=-1
var current_cap:int=-1
var current_cloth:int=-1
@export var weapons_arr:Array[Node3D]=[]
@export var cloth_arr:Array[Node3D]=[]
@export var cap_arr:Array[Node3D]=[]

static var anim_library_names: Array[String] = []
static var anim_libraries: Array[AnimationLibrary] = []


static func get_character_for_role(behavior_name: String) -> Dictionary:
	var character_dict = CommonFunctions.get_json_dict("res://json/characters.json")
	if !character_dict:
		return {}
	
	if !character_dict.has(behavior_name):
		return {}
	
	var available_characters = character_dict[behavior_name]
	if available_characters.size() < 1:
		return {}
	
	var char_index: int = randi_range(0, available_characters.size() - 1)
	var char_data = available_characters[char_index].duplicate() # Save it to set colours and other things later
	return char_data


func _ready() -> void:
	if !player_controlled:
		self.rotation.y = 0 # NPCs will not have -180 degrees rotation by default.
	default_rotation = self.rotation.y # Save it to be able to rotate properly while strafing and after
	
	# Load all animations from the anims folder
	load_animations()
	
	# Ensure animation tree is properly activated
	animation_tree.active = true
	
	# Defer the initialization to ensure the node is fully in the scene tree
	# This is crucial for dynamically instantiated characters (NPCs)
	#call_deferred("_initialize_animation_tree")
	set_animation_tree("unarmed_pack")
	
	# Ensure all movement animations loop
	if animation_player:
		var all_anim_names = animation_player.get_animation_list()
		# Keywords to identify animations that should loop
		var keywords = ["idle", "walk", "run", "strafe", "loop"]
		
		# Set all identified animations to loop
		for anim_name in all_anim_names:
			var anim_name_lower = anim_name.to_lower()
			if "idle_to" in anim_name_lower or "to_idle" in anim_name_lower:
				continue # We don't want those transition animations to loop
			for keyword in keywords:
				if keyword in anim_name_lower:
					var anim = animation_player.get_animation(anim_name)
					if anim:
						anim.loop_mode = Animation.LOOP_LINEAR
					break  # Move to next animation once we find a match
	call_deferred("_initialize_animation_tree")


func load_and_apply_colors(character_data: Dictionary) -> bool:
	if !character_data.has("colors"):
		return false
	
	var selected_colors: Dictionary = {}
	if character_data.has("colors") && character_data.has("resource"):
		var customize_colors: Array = CommonFunctions.get_json_dict("res://characters/characters/" + character_data["resource"] + "/character.json", "customize_colors")
		selected_colors = {}
		for color_key in customize_colors:
			if character_data["colors"].has(color_key):
				selected_colors[color_key] = Color(character_data["colors"][color_key])
			else:
				selected_colors[color_key] = Color.WHITE
	
	# Apply the colors to the loaded character model
	if selected_colors.size() < 1:
		return false
	set_surface_colors(selected_colors)
	return true


## Dynamically loads all animation .res files from res://characters/anims/ directory.
## Creates animation libraries based on subfolder names and adds animations to them.
## Skips animations and libraries that already exist in the AnimationPlayer.
## Uses ResourceLoader system for proper resource management.
func load_animations() -> void:
	if anim_library_names.size() > 0: # Use cached anim libraries to avoid searching the file system again. 
		for i in anim_library_names.size():
			var library_name: String = anim_library_names[i]
			var new_anim_library: AnimationLibrary = anim_libraries[i] # Cached animation library
			var old_anim_library: AnimationLibrary # This character's animation library with the same name
			if animation_player.has_animation_library(library_name):
				old_anim_library = animation_player.get_animation_library(library_name)
			else:
				old_anim_library = AnimationLibrary.new()
				animation_player.add_animation_library(library_name, old_anim_library)
			
			# Ensure that this animation library has all of the animations in the cached library.
			for anim_name in new_anim_library.get_animation_list():
				if old_anim_library.has_animation(anim_name):
					continue
				
				var anim: Animation = new_anim_library.get_animation(anim_name)
				var new_anim: Animation = anim.duplicate() # Duplicate so we’re not sharing the same resource
				old_anim_library.add_animation(anim_name, new_anim)
		return
	
	var anims_path := "res://characters/anims/"
	
	# Get all subdirectories in the anims folder using DirAccess
	var directories := DirAccess.get_directories_at(anims_path)
	
	if directories.is_empty():
		return
	
	# Process each subdirectory as an animation library
	for folder_name in directories:
		# Skip hidden folders and the "new" folder if it's empty
		if folder_name.begins_with(".") or folder_name == "new":
			continue
		
		var folder_path := anims_path + folder_name
		var library_name := folder_name
		var anim_library: AnimationLibrary
		
		# Check if library already exists
		if animation_player.has_animation_library(library_name):
			anim_library = animation_player.get_animation_library(library_name)
		else:
			# Create new animation library
			anim_library = AnimationLibrary.new()
			animation_player.add_animation_library(library_name, anim_library)
		
		# Load all .res animation files from this subfolder
		_load_animations_from_folder(folder_path, anim_library, library_name)
		anim_library_names.append(library_name)
		anim_libraries.append(anim_library)


func _load_animations_from_folder(folder_path: String, library: AnimationLibrary, library_name: String) -> void:
	"""
	Helper function to load all .res animation files from a specific folder
	and add them to the given animation library using ResourceLoader.
	"""
	# Get all files in the directory
	var files := DirAccess.get_files_at(folder_path)
	
	if files.is_empty():
		return
	
	# Process each .res file as an animation
	for file_name in files:
		# Only process .res files (animation resources), skip .tres files
		if not file_name.ends_with(".res"):
			continue
		
		# Build full resource path
		var resource_path := folder_path + "/" + file_name
		
		# Extract animation name from filename (remove .res extension)
		var anim_name := file_name.get_basename()
		
		# Check if animation already exists in this library
		if library.has_animation(anim_name):
			continue
		
		# Check if resource exists before attempting to load
		if not ResourceLoader.exists(resource_path):
			push_error("Animation resource not found: " + resource_path)
			continue
		
		# Load the animation resource using ResourceLoader
		var animation := ResourceLoader.load(resource_path, "Animation") as Animation
		
		if animation != null:
			# Add animation to the library
			library.add_animation(anim_name, animation)
		else:
			push_error("Failed to load animation: " + resource_path)


func _initialize_animation_tree() -> void:
	# Ensure AnimationTree is properly configured for state machine transitions
	# This is especially important for dynamically instantiated characters
	if animation_tree:
		# Make sure the animation tree is active
		animation_tree.active = true
		
		# Ensure the animation player is properly linked
		if animation_player:
			animation_tree.anim_player = animation_tree.get_path_to(animation_player)
		
		# Reset the AnimationTree to ensure clean state
		animation_tree.advance(0.0)
	
	# Get the playback object after the tree is active and node is in scene tree
	_playback = animation_tree.get("parameters/playback")
	
	if not _playback:
		push_error("Failed to get AnimationTree playback for " + str(get_parent().name if get_parent() else "unknown"))
		return
	
	# Connect to AnimationTree's animation_finished signal (not AnimationPlayer's)
	# Note: AnimationTree is the one controlling playback, so use its signals
	if animation_tree and not animation_tree.animation_finished.is_connected(_on_anim_finished):
		animation_tree.animation_finished.connect(_on_anim_finished)
	
	# Start with the idle animation using travel mode
	transition_to(States.IDLE)


func set_animation_tree(pack_name: String = "unarmed_pack"):
	var resource_name = "res://characters/anims/%s/%s.tres" % [pack_name, pack_name]
	if !ResourceLoader.exists(resource_name):
		return
	
	var state_machine: AnimationNodeStateMachine = animation_tree.tree_root as AnimationNodeStateMachine
	if state_machine.resource_name == resource_name:
		return
	
	var new_root := load(resource_name) #.duplicate(true)
	animation_tree.tree_root = new_root


func set_move_direction(direction: Vector3, movement_speed: float = 1.0) -> void:
	if move_direction != direction:
		self.position = Vector3.ZERO # To try to remove a frame with the incorrect position while changing the direction.
	
	move_direction = direction
	if animation_tree.active:
		# Convert world-space direction to parent (player) local space
		# to get camera-relative movement for proper animation
		var parent_transform = get_parent().global_transform
		var local_direction = parent_transform.basis.inverse() * direction
		var anim_direction: float = 1.0
		if player_controlled && local_direction.z > 0.01:
			anim_direction = -1.0
		elif !player_controlled && local_direction.z < 0.01:
			anim_direction = -1.0
		# blend_value.y = movement speed (controls animation playback speed/forward-back)
		# blend_value.x = strafe direction (negative = left, positive = right from camera view)
		var blend_value = Vector2(local_direction.x, movement_speed * anim_direction)
		animation_tree.set("parameters/move/blend_position", blend_value)


func get_current_clip_length() -> float:
	return _playback.get_current_length()


func _physics_process(delta: float) -> void:
	if !_playback:
		return
	
	if start_attack_frames > 0:
		start_attack_frames -= 1
	
	# Handle footstep sounds when in run state
	if current_animation_state == States.RUN:
		footstep_timer += delta * FOOTSTEP_CYCLE_TIME / get_current_clip_length() # Make it slower for walking, etc
		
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
	if current_animation_state == States.RUN && move_direction.length() > 0.1 && !is_jumping():
		# Convert world-space movement direction to local space
		# Since the human is a child of the player, and the player rotates with camera,
		# we need to compensate for the parent's rotation
		var parent_transform = get_parent().global_transform
		var local_direction = parent_transform.basis.inverse() * move_direction
		
		if !player_controlled:
			# Face in the movement direction (forward/back or diagonal)
			var target_rotation: float = atan2(local_direction.x, local_direction.z)
			
			# Smoothly rotate the root node towards the target direction
			self.rotation.y = lerp_angle(self.rotation.y, target_rotation, rotation_speed * delta)
	#else:
		#self.rotation.y = default_rotation # Face forward
	
	adjust_position()
	update_animation_tree()

func update_animation_tree():
	if current_weapon==-1:
		set_animation_tree("unarmed_pack")
	elif current_weapon==1 or current_weapon==5 or current_weapon==6:
		set_animation_tree("pistol_pack")
	else:
		set_animation_tree("pro_rifle_pack")
		


func adjust_position():
	# For grounded jump animations, use RightFoot to keep feet on the ground
	# For move animations, use Hips for overall body movement
	var adjust_bone_name: String = ""
	var adjust_height := false
	var current_anim: StringName = _playback.get_current_node()
	if current_anim == "move" && current_animation_state == States.RUN:
		adjust_bone_name = "mixamorig_Hips"
	#elif current_anim == "jump_up" || current_anim == "jump_down":
		#adjust_bone_name = "mixamorig_RightFoot"
		#adjust_height = true
	
	if !adjust_bone_name.is_empty():
		var adjust_bone_idx = skeleton_3d.find_bone(adjust_bone_name)
		if adjust_bone_idx != -1:
			var bone_pose_position: Vector3 = skeleton_3d.get_bone_pose_position(adjust_bone_idx)
			bone_pose_position = Basis(Vector3.UP, rotation.y) * bone_pose_position # Adjust for rotation (player is rotated -180 degrees)
			var anim_length: float = get_current_clip_length()
			var anim_pos: float = _playback.get_current_play_position()
			var just_looped := false
			if anim_pos < last_anim_pos: # Animation has just looped
				just_looped = true
			last_anim_pos = anim_pos
			
			# Detect if we're near the end of the animation (within 1-2 frames at 30fps)
			# This is where LOOP_LINEAR starts blending with the first frame
			# Restart the animation and set position to what it should be during the 1st frame if we are in the blended region
			# This prevents the "ghost frame" from the interpolation between last and first frame
			var time_till_end: float = anim_length - anim_pos
			if time_till_end < 0.07:
				if time_till_end > 0.035:
					#_playback.stop()
					_playback.start(_playback.get_current_node(), true) # Try to reset it early to prevent blending 1st and last frame positions.
				# Keep current position, don't update from the blended frame
				bone_pose_position.x = 0.0
				bone_pose_position.z = 0.0
				#skeleton_3d.set_bone_pose_position(adjust_bone_idx, bone_pose_position)
			
			if adjust_height:
				self.position.y = -bone_pose_position.y
			else:
				self.position.x = -bone_pose_position.x
				self.position.z = -bone_pose_position.z
	else:
		self.position = Vector3.ZERO
		#var hip_bone_idx = skeleton_3d.find_bone("mixamorig_Hips")
		#if hip_bone_idx != -1:
			#skeleton_3d.set_bone_pose_position(hip_bone_idx, Vector3.ZERO)


func _on_anim_finished(anim_name: StringName):
	if "jump_up" in anim_name or "jump up" in anim_name:
		transition_to(States.AIR)
	elif "jump_down" in anim_name or "jump down" in anim_name:
		transition_to(States.IDLE)


func is_jumping() -> bool:
	if current_animation_state == States.JUMP || current_animation_state == States.AIR || current_animation_state == States.LAND:
		return true
	return false


func is_attacking(all_states: bool = false) -> bool:
	if start_attack_frames > 0:
		return true # Flag it as attacking before the attack animations actually trigger as that can take a couple of frames.
	if not _playback:
		return false
	var current_anim_state = _playback.get_current_node()
	if ("attack" in current_anim_state or current_anim_state == "idle_to_fight"):
		return true
	if all_states and ("fight_idle" in current_anim_state):
		return true
	return false


func has_anim_node(state_name: String) -> bool:
	var state_machine: AnimationNodeStateMachine = animation_tree.tree_root as AnimationNodeStateMachine
	if !state_machine:
		return false
	return state_machine.has_node(state_name)


func transition_to(state_id: int) -> void:
	if not _playback:
		# Try to get playback object if not available
		_playback = animation_tree.get("parameters/playback")
		if not _playback:
			# If still null, try to initialize
			_initialize_animation_tree()
			_playback = animation_tree.get("parameters/playback")
			if not _playback:
				return
	
	# Store previous state to detect transitions out of jump states
	var previous_state = current_animation_state
	if previous_state == States.DYING:
		return # Once they die, that's it.
	
	current_animation_state = state_id
	
	# Get current state to avoid redundant transitions
	var current_anim_state = _playback.get_current_node()
	
	match state_id:
		States.IDLE:
			if current_anim_state != "idle" && current_anim_state != "fight_idle":
				if has_anim_node("fight_idle") and (current_anim_state == "idle_to_fight" or "attack" in current_anim_state):
					_playback.travel("fight_idle")
				else:
					_playback.travel("idle")
		States.RUN:
			if current_anim_state != "move":
				_playback.travel("move")
		States.JUMP:
			if current_anim_state != "jump_up":
				_playback.travel("jump_up")
		States.AIR:
			if current_anim_state != "jump_loop":
				_playback.travel("jump_loop")
		States.LAND:
			if current_anim_state != "jump_down":
				_playback.travel("jump_down")
		States.DYING:
			if current_anim_state != "dying":
				_playback.travel("dying")
		States.ATTACK:
			start_attack_frames = 2
			if current_anim_state != "attack1":
				_playback.travel("attack1")
		_:
			if current_anim_state != "idle" && current_anim_state != "fight_idle":
				if has_anim_node("fight_idle") and (current_anim_state == "idle_to_fight" or "attack" in current_anim_state):
					_playback.travel("fight_idle")
				else:
					_playback.travel("idle")
	
	adjust_position()


func set_flash_color(flash_color: Color):
	var flash_colors: Dictionary = {
		"top": flash_color,
		"bottom": flash_color,
		"shoes": flash_color,
		"skin": flash_color,
		"hair": flash_color,
	}
	set_surface_colors(flash_colors)


func set_surface_colors(selected_colors: Dictionary):
	current_colors = selected_colors.duplicate()
	for child_node in skeleton_3d.get_children():
		if child_node is not MeshInstance3D:
			continue
		
		if child_node.name.contains("top"):
			set_surface_color(child_node, 0, "top")
			set_surface_color(child_node, 1, "bottom") # In case it has 2nd surface, color it in bottom color
			set_surface_color(child_node, 2, "shoes") # In case it has 3rd surface, color it in shoe color
		elif child_node.name.contains("bottom"):
			set_surface_color(child_node, 0, "bottom")
			set_surface_color(child_node, 1, "shoes") # In case it has 2nd surface, color it in shoe color
		elif child_node.name.contains("shoes"):
			set_surface_color(child_node, 0, "shoes")
		elif child_node.name.contains("skin"):
			set_surface_color(child_node, 0, "skin")
		elif child_node.name.contains("hair"):
			set_surface_color(child_node, 0, "hair")


func set_surface_color(mesh_node: MeshInstance3D, surface_index: int, color_name: String):
	if mesh_node.mesh == null:
		push_error("%s doesn't have mesh" % [mesh_node.name])
		return
	
	if surface_index >= mesh_node.mesh.get_surface_count():
		return
	
	if !current_colors.has(color_name):
		return
	
	var new_color: Color = current_colors[color_name]
	
	# Use the override materials to allow every character to have their own colors.
	var mat := mesh_node.get_surface_override_material(surface_index)
	if mat == null:
		# start from the existing material if there is one, otherwise make a fresh StandardMaterial3D
		var base := mesh_node.mesh.surface_get_material(surface_index)
		mat = base.duplicate() if (base != null) else StandardMaterial3D.new()
		mesh_node.set_surface_override_material(surface_index, mat)
	
	# Set the albedo color (StandardMaterial3D)
	if mat is StandardMaterial3D:
		(mat as StandardMaterial3D).albedo_color = new_color
	elif mat is ShaderMaterial:
		# If it's a ShaderMaterial, set the appropriate uniform your shader uses
		(mat as ShaderMaterial).set_shader_parameter("albedo_color", new_color)


func get_surface_colors() -> Dictionary:
	return current_colors

func set_weapon(id:int):
	clean_weapon()
	if id!=-1:
		weapons_arr[id].visible=true
	current_weapon=id
	
func clean_weapon():
	for i in range(weapons_arr.size()):
		weapons_arr[i].visible=false
	
func clean_cloth():
	for i in range(cloth_arr.size()):
		cloth_arr[i].visible=false
func set_cloth(id:int):
	if id==-1:
		return
	clean_cloth()
	cloth_arr[id].visible=true
	current_cloth=id
	
func get_firepoint()->Vector3:
	if current_weapon!=-1:
		var firepoint:Node3D=weapons_arr[current_weapon].find_child("FirePoint")
		if firepoint:
			return firepoint.global_position
	return Vector3.ZERO

func clean_cap():
	for i in range(cap_arr.size()):
		cap_arr[i].visible=false
func set_cap(id:int):
	if id==-1:
		return
	clean_cap()
	cap_arr[id].visible=true
	current_cap=id

func set_death():
	Death.visible=true
	transition_to(States.DYING)

func _play_footstep() -> void:
	# Play footstep sound using SoundManager
	# Get the parent's global position (player or NPC)
	var parent = get_parent()
	if parent:
		var foot_position = parent.global_position
		# Play with slight pitch variation for variety
		var pitch = randf_range(0.9, 1.1)
		SoundManager.play_sound(SoundManager.SoundType.FOOTSTEP, foot_position, pitch, FOOTSTEP_VOLUME_DB, false, null)
