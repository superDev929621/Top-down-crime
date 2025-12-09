extends CharacterBody3D

# NPC Types
enum NPCType { ENEMY, FRIEND, CIVILIAN }

const CIVILIAN_SPEED_MODIFIER: float = 0.4 # Civilians move at 40% speed.

# NPC settings
@export var npc_type: NPCType = NPCType.ENEMY
@export var move_speed: float = 3.0
@export var attack_range: float = 2.0
@export var attack_damage: float = 15.0
@export var attack_cooldown: float = 1.5
@export var detection_range: float = 10.0
@export var chase_speed: float = 4.5
@export var wander_radius: float = 15.0  # For civilian wandering
@export var interaction_range: float = 2.5  # For friend interaction

# Node references
@onready var health_component: Health = $Health
@onready var human_node: Human = $Human
@onready var attack_area: Area3D = $AttackArea

# State variables
var player: Node3D = null
var can_attack: bool = true
var is_chasing: bool = false
var current_animation_state = Human.States.IDLE
var was_on_floor: bool = true
var is_dying: bool = false  # Flag for when hit by car and dying
var has_been_met: bool = false  # For tracking if a friend has been met
var wander_target: Vector3  # For civilian wandering
var wander_timer: float = 0.0

# Color data loaded from JSON
var character_colors_data: Dictionary = {}

# Get the gravity from the project settings
var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")


func _ready() -> void:
	# Add to npcs group for car collision detection
	add_to_group("npcs")
	
	# Add to type-specific groups
	match npc_type:
		NPCType.ENEMY:
			add_to_group("enemies")
		NPCType.FRIEND:
			add_to_group("friends")
		NPCType.CIVILIAN:
			add_to_group("civilians")
	
	# Connect health signals
	health_component.died.connect(_on_died)
	
	# Setup attack area (only for enemies)
	if attack_area and npc_type == NPCType.ENEMY:
		attack_area.body_entered.connect(_on_attack_area_entered)
		attack_area.body_exited.connect(_on_attack_area_exited)
	elif attack_area and npc_type != NPCType.ENEMY:
		attack_area.set_deferred("monitoring", false)
		attack_area.visible = false
	
	# Find player in scene
	call_deferred("_find_player")
	
	# Initialize human animation state and colors based on NPC type
	if human_node:
		# Load and apply colors from JSON
		_load_and_apply_colors()
		
		# Initialize wander target for civilians
		if npc_type == NPCType.CIVILIAN:
			_set_new_wander_target()
		
		await human_node.ready
		human_node.transition_to(Human.States.IDLE)


func _find_player() -> void:
	# Try to find the player node
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		player = players[0]


func _load_and_apply_colors() -> void:
	# Load the character colors from JSON file
	var file_path = "res://json/character_colors.json"
	if not FileAccess.file_exists(file_path):
		push_error("character_colors.json not found!")
		# Apply default colors as fallback
		_apply_default_colors()
		return
	
	var file = FileAccess.open(file_path, FileAccess.READ)
	if file == null:
		push_error("Failed to open character_colors.json!")
		_apply_default_colors()
		return
	
	var json_string = file.get_as_text()
	file.close()
	
	var json = JSON.new()
	var parse_result = json.parse(json_string)
	
	if parse_result != OK:
		push_error("Failed to parse character_colors.json: " + json.get_error_message())
		_apply_default_colors()
		return
	
	character_colors_data = json.data
	
	# Apply random colors based on NPC type
	var selected_colors: Array[Color] = []
	var color_key: String = ""
	
	match npc_type:
		NPCType.ENEMY:
			color_key = "enemy_colors"
		NPCType.FRIEND:
			color_key = "friend_colors"
		NPCType.CIVILIAN:
			color_key = "civilian_colors"
	
	if color_key in character_colors_data:
		var available_color_sets = character_colors_data[color_key]
		if available_color_sets.size() > 0:
			# Pick a random color set
			var random_index = randi() % available_color_sets.size()
			var color_set = available_color_sets[random_index]
			
			# Convert hex strings to Color objects using numbered keys
			if color_set.has("1"):
				selected_colors.append(Color(color_set["1"]))
			if color_set.has("2"):
				selected_colors.append(Color(color_set["2"]))
			if color_set.has("3"):
				selected_colors.append(Color(color_set["3"]))
			
			# Apply the colors to the human model
			if selected_colors.size() > 0:
				human_node.set_surface_colors(selected_colors)
				print("Applied %s colors: %s" % [color_key, selected_colors])
			else:
				_apply_default_colors()
		else:
			push_error("No color sets available for " + color_key)
			_apply_default_colors()
	else:
		push_error("Color key '" + color_key + "' not found in JSON")
		_apply_default_colors()


func _apply_default_colors() -> void:
	# Fallback colors if JSON loading fails
	var default_colors: Array[Color] = []
	
	match npc_type:
		NPCType.ENEMY:
			default_colors = [
				Color("#ff0000"), # Red
				Color("#800000"), # Dark Red
				Color("#000000"), # Black
			]
		NPCType.FRIEND:
			default_colors = [
				Color("#00ff00"), # Green
				Color("#008000"), # Dark Green
				Color("#00ff00"), # Green
			]
		NPCType.CIVILIAN:
			default_colors = [
				Color("#ffff00"), # Yellow
				Color("#ff00ff"), # Magenta
				Color("#00ffff"), # Cyan
			]
	
	human_node.set_surface_colors(default_colors)
	print("Applied default colors for NPC type: ", npc_type)


func _physics_process(delta: float) -> void:
	# Check if NPC has fallen off the map
	if global_position.y < -1.0:
		_respawn_npc()
		return
	
	# Apply gravity
	if not is_on_floor():
		velocity.y -= gravity * delta
	
	var movement_direction = Vector3.ZERO
	
	# Uncomment to stop all movement if NPC is dying
	#if is_dying:
		#velocity.x = move_toward(velocity.x, 0, move_speed * delta * 3)
		#velocity.z = move_toward(velocity.z, 0, move_speed * delta * 3)
		#move_and_slide()
		## Keep animations in idle state while dying
		#if human_node and current_animation_state != Human.States.IDLE:
			#human_node.transition_to(Human.States.IDLE)
			#current_animation_state = Human.States.IDLE
			#human_node.set_is_moving(false)
			#human_node.set_move_direction(Vector3.ZERO)
		#return
	
	# Different AI behavior based on NPC type
	match npc_type:
		NPCType.ENEMY:
			_process_enemy_behavior(delta, movement_direction)
		NPCType.FRIEND:
			_process_friend_behavior(delta, movement_direction)
		NPCType.CIVILIAN:
			_process_civilian_behavior(delta, movement_direction)
	
	move_and_slide()
	
	# Check for landing
	if human_node:
		if is_on_floor() and not was_on_floor:
			human_node.transition_to(Human.States.LAND)
			current_animation_state = Human.States.LAND
		was_on_floor = is_on_floor()


func _process_enemy_behavior(delta: float, movement_direction: Vector3) -> void:
	# Enemy AI - attack player
	if player and is_instance_valid(player) and player.visible:
		var distance_to_player = global_position.distance_to(player.global_position)
		
		# Detection
		if distance_to_player <= detection_range:
			is_chasing = true
			
			# Look at player
			var look_direction = (player.global_position - global_position).normalized()
			look_direction.y = 0
			if look_direction.length() > 0.1:
				# Fix: Invert the look direction so the NPC faces towards the player
				var target_transform = transform.looking_at(global_position - look_direction, Vector3.UP)
				transform.basis = transform.basis.slerp(target_transform.basis, 10.0 * delta)
			
			# Move towards player if not in attack range
			if distance_to_player > attack_range:
				movement_direction = look_direction
				velocity.x = movement_direction.x * chase_speed
				velocity.z = movement_direction.z * chase_speed
			else:
				# Stop and attack
				velocity.x = move_toward(velocity.x, 0, move_speed * delta * 3)
				velocity.z = move_toward(velocity.z, 0, move_speed * delta * 3)
				movement_direction = Vector3.ZERO
				
				# Attack if possible
				if can_attack and not is_dying:
					perform_attack()
		else:
			is_chasing = false
			velocity.x = move_toward(velocity.x, 0, move_speed * delta * 3)
			velocity.z = move_toward(velocity.z, 0, move_speed * delta * 3)
			movement_direction = Vector3.ZERO
	else:
		velocity.x = move_toward(velocity.x, 0, move_speed * delta * 3)
		velocity.z = move_toward(velocity.z, 0, move_speed * delta * 3)
		movement_direction = Vector3.ZERO
		
		if not player:
			_find_player()
	
	# Update animations
	if human_node:
		_update_animation_state(movement_direction)


func _process_friend_behavior(delta: float, movement_direction: Vector3) -> void:
	# Friend AI - stand idle, wave when player is near
	velocity.x = move_toward(velocity.x, 0, move_speed * delta * 3)
	velocity.z = move_toward(velocity.z, 0, move_speed * delta * 3)
	movement_direction = Vector3.ZERO
	
	if player and is_instance_valid(player):
		var distance_to_player = global_position.distance_to(player.global_position)
		
		# Look at player when they're close
		if distance_to_player <= interaction_range * 2:
			var look_direction = (player.global_position - global_position).normalized()
			look_direction.y = 0
			if look_direction.length() > 0.1:
				# Fix: Invert the look direction so the NPC faces towards the player
				var target_transform = transform.looking_at(global_position - look_direction, Vector3.UP)
				transform.basis = transform.basis.slerp(target_transform.basis, 5.0 * delta)
	
	# Update animations
	if human_node:
		_update_animation_state(movement_direction)


func _process_civilian_behavior(delta: float, movement_direction: Vector3) -> void:
	# Civilian AI - wander around randomly (slower than other NPCs)
	wander_timer -= delta
	
	if wander_timer <= 0:
		_set_new_wander_target()
		wander_timer = randf_range(3.0, 8.0)
	
	# Move towards wander target
	var to_target = wander_target - global_position
	to_target.y = 0
	
	if to_target.length() > 1.0:
		movement_direction = to_target.normalized()
		# Civilians walk at 40% of normal speed
		velocity.x = movement_direction.x * move_speed * CIVILIAN_SPEED_MODIFIER
		velocity.z = movement_direction.z * move_speed * CIVILIAN_SPEED_MODIFIER
		
		# Look in movement direction
		if movement_direction.length() > 0.1:
			# Fix: Invert the movement direction for proper facing
			var target_transform = transform.looking_at(global_position - movement_direction, Vector3.UP)
			transform.basis = transform.basis.slerp(target_transform.basis, 5.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0, move_speed * CIVILIAN_SPEED_MODIFIER * delta * 3)
		velocity.z = move_toward(velocity.z, 0, move_speed * CIVILIAN_SPEED_MODIFIER * delta * 3)
		movement_direction = Vector3.ZERO
		_set_new_wander_target()
	
	# Update animations
	if human_node:
		_update_animation_state(movement_direction)


func _set_new_wander_target() -> void:
	# Use the spawner's position validation logic for consistency
	var spawner = get_tree().get_first_node_in_group("npc_spawner")
	if spawner and spawner.has_method("get_random_spawn_position"):
		# Temporarily store current position
		var original_pos = global_position
		
		# Try to get a valid position from the spawner
		# The spawner will handle building avoidance and map bounds
		var new_position = spawner.get_random_spawn_position()
		
		if new_position != Vector3.ZERO:
			# Use the valid position as wander target, but limit distance from current position
			var to_new_pos = new_position - original_pos
			to_new_pos.y = 0
			
			# Limit wander distance to wander_radius
			if to_new_pos.length() > wander_radius:
				to_new_pos = to_new_pos.normalized() * wander_radius
				wander_target = original_pos + to_new_pos
			else:
				wander_target = new_position
			wander_target.y = original_pos.y  # Keep same Y level
		else:
			# Fallback: stay in place if no valid position found
			wander_target = original_pos
	else:
		# Simple fallback if spawner not available
		var angle = randf() * TAU
		var distance = randf_range(2.0, wander_radius * 0.5)
		wander_target = global_position
		wander_target.x += cos(angle) * distance
		wander_target.z += sin(angle) * distance
		
		# Get map bounds from Main scene
		var main_scene = get_tree().current_scene
		var map_bounds = 23.0  # Default fallback
		
		if main_scene and main_scene.has_method("get_map_bounds"):
			map_bounds = main_scene.get_map_bounds()
		
		wander_target.x = clamp(wander_target.x, -map_bounds, map_bounds)
		wander_target.z = clamp(wander_target.z, -map_bounds, map_bounds)


func perform_attack() -> void:
	if not can_attack or not player or is_dying or npc_type != NPCType.ENEMY:
		return
	
	can_attack = false
	
	# Trigger punch animation on the human node
	if human_node:
		human_node.transition_to(Human.States.FIGHT_PUNCH)
	
	# Play punch sound using SoundManager
	var pitch = randf_range(0.85, 1.05)  # Slightly different pitch for enemy punches
	SoundManager.play_sound(SoundManager.SoundType.PUNCH, global_position, pitch, 0.0, false, null)
	
	# Deal damage to player if in range
	await get_tree().create_timer(0.15).timeout
	
	if player and is_instance_valid(player):
		var distance_to_player = global_position.distance_to(player.global_position)
		if distance_to_player <= attack_range:
			if player.has_method("take_damage"):
				player.take_damage(attack_damage)
				print("Enemy attacked player for ", attack_damage, " damage!")
	
	# Return to idle after attack
	if human_node:
		human_node.transition_to(Human.States.IDLE)
		current_animation_state = Human.States.IDLE
	
	# Cooldown
	await get_tree().create_timer(attack_cooldown).timeout
	can_attack = true


func _on_attack_area_entered(body: Node3D) -> void:
	if body.is_in_group("player") and npc_type == NPCType.ENEMY:
		# Player is in attack range
		pass


func _on_attack_area_exited(body: Node3D) -> void:
	if body.is_in_group("player") and npc_type == NPCType.ENEMY:
		# Player left attack range
		pass


func _on_died() -> void:
	match npc_type:
		NPCType.ENEMY:
			print("Enemy died!")
		NPCType.FRIEND:
			print("Friend died!")
		NPCType.CIVILIAN:
			print("Civilian died!")
	queue_free()


func take_damage(amount: float) -> void:
	health_component.apply_damage(amount)
	
	# Visual feedback for taking damage - flash red on human model
	if human_node:
		# Store current colors
		var current_colors: Array[Color] = []
		for i in range(3):
			current_colors.append(human_node.get_surface_color(i))
		
		# Flash red on all surfaces
		for i in range(3):  # Human model typically has 3 surfaces
			human_node.set_surface_color(i, Color(1, 0.8, 0.8))
		
		await get_tree().create_timer(0.2).timeout
		
		# Restore original colors
		human_node.set_surface_colors(current_colors)


func _update_animation_state(direction: Vector3) -> void:
	if not human_node:
		return
	
	# Check if we're in the air
	if not is_on_floor():
		if current_animation_state != Human.States.AIR and velocity.y > 0:
			human_node.transition_to(Human.States.AIR)
			current_animation_state = Human.States.AIR
	else:
		# On ground - check if moving or idle
		if direction.length() > 0.1:
			# Moving - transition to run state only if not already running
			if current_animation_state != Human.States.RUN:
				human_node.transition_to(Human.States.RUN)
				current_animation_state = Human.States.RUN
			
			# Update movement parameters
			
			if npc_type != NPCType.ENEMY:
				human_node.set_move_direction(direction * CIVILIAN_SPEED_MODIFIER)
			else:
				human_node.set_move_direction(direction)
			human_node.set_is_moving(true)
		else:
			# Not moving - transition to idle only if not already idle or attacking
			if current_animation_state != Human.States.IDLE and current_animation_state != Human.States.FIGHT_PUNCH:
				human_node.transition_to(Human.States.IDLE)
				current_animation_state = Human.States.IDLE
			
			# Update movement parameters
			human_node.set_is_moving(false)
			human_node.set_move_direction(Vector3.ZERO)


# Called when hit by a vehicle - triggers delayed death
func hit_by_vehicle(vehicle_speed: float):
	if is_dying:
		return  # Already dying
		
	is_dying = true
	can_attack = false  # Disable attacking
	
	match npc_type:
		NPCType.ENEMY:
			print("Enemy hit by vehicle, dying in 2 seconds...")
		NPCType.FRIEND:
			print("Friend hit by vehicle, dying in 2 seconds...")
		NPCType.CIVILIAN:
			print("Civilian hit by vehicle, dying in 2 seconds...")
	
	# Visual feedback - make them flash red rapidly
	if human_node:
		# Start flashing effect
		_flash_dying_effect()
	
	# Stop chasing (for enemies)
	is_chasing = false
	
	# Wait 1.0 seconds then die
	await get_tree().create_timer(1.0).timeout
	
	# Apply fatal damage
	if health_component:
		health_component.apply_damage(999.0)


# Flash effect for dying state
func _flash_dying_effect():
	if not human_node or not is_dying:
		return
	
	# Store current colors before flashing
	var original_colors: Array[Color] = []
	for i in range(3):
		original_colors.append(human_node.get_surface_color(i))
	
	# Flash between red and normal colors
	for i in range(8):  # 8 flashes over 2 seconds (4 cycles)
		if not is_dying or not is_instance_valid(self):
			break
			
		# Flash to bright red
		for j in range(3):
			human_node.set_surface_color(j, Color(1, 0.2, 0.2))
		
		await get_tree().create_timer(0.125).timeout
		
		if not is_dying or not is_instance_valid(self):
			break
			
		# Flash back to original colors
		human_node.set_surface_colors(original_colors)
		
		await get_tree().create_timer(0.125).timeout


# Method for friend interaction (called by Player)
func interact_as_friend() -> bool:
	if npc_type != NPCType.FRIEND or has_been_met:
		return false
	
	has_been_met = true
	print("Friend met! Quest requirement fulfilled.")
	
	# Visual feedback - wave or celebration animation
	if human_node:
		# Store current colors
		var current_colors: Array[Color] = []
		for i in range(3):
			current_colors.append(human_node.get_surface_color(i))
		
		# Flash green briefly
		for i in range(3):
			human_node.set_surface_color(i, Color(0.5, 1, 0.5))
		
		await get_tree().create_timer(0.25).timeout
		
		# Restore original colors
		human_node.set_surface_colors(current_colors)
	
	return true


# Respawn NPC when it falls off the map
func _respawn_npc() -> void:
	print("NPC fell off map, respawning...")
	
	# Get spawner to calculate new position
	var spawner = get_tree().get_first_node_in_group("npc_spawner")
	if spawner and spawner.has_method("get_random_spawn_position"):
		var new_position = spawner.get_random_spawn_position()
		if new_position != Vector3.ZERO:
			global_position = new_position
			velocity = Vector3.ZERO
			
			# Reset wander target for civilians
			if npc_type == NPCType.CIVILIAN:
				_set_new_wander_target()
			
			print("NPC respawned at ", new_position)
		else:
			# If we can't find a good position, just move to a safe default
			global_position = Vector3(0, 2, 0)
			velocity = Vector3.ZERO
	else:
		# Fallback: respawn at center
		global_position = Vector3(0, 2, 0)
		velocity = Vector3.ZERO
