extends CharacterBody3D

# Movement settings
@export var move_speed: float = 5.0
@export var sprint_speed: float = 8.0
@export var jump_velocity: float = 8.0
@export var rotation_speed: float = 10.0
@export var camera_sensitivity: float = 0.005

# Combat settings
@export var melee_damage: float = 25.0
@export var melee_cooldown: float = 0.5
@export var melee_range: float = 1.5
@export var show_melee_debug: bool = false
@export var bullet_scene: PackedScene
@export var fire_rate: float = 0.3
@export var bullet_spawn_offset: float = 1.5

# Ammo and survival settings
@export var max_ammo: int = 100
@export var current_ammo: int = 30
@export var magazine_size: int = 10
@export var current_magazine: int = 10
@export var reload_time: float = 2.0

# Node references
@onready var spring_arm: SpringArm3D = $SpringArm3D
@onready var camera: Camera3D = $SpringArm3D/Camera3D
@onready var ground_ray: RayCast3D = $GroundRay
@onready var melee_hitbox: Area3D = $MeleeHitbox
@onready var health_component: Health = $Health
@onready var human_node: Human = $Human

# State variables
var is_sprinting: bool = false
var is_aiming: bool = false
var can_melee: bool = true
var can_fire: bool = true
var is_reloading: bool = false
var mouse_delta: Vector2 = Vector2.ZERO
var camera_rotation: Vector2 = Vector2.ZERO
var frames_till_mouse_capture: int = 3 # Capture mouse on 3rd frame.
var was_on_floor: bool = true
var current_animation_state = Human.States.IDLE

var player_colors: Array[Color] = [
	Color("#0000ff"), # Blue
	Color("#000000"), # Black
	Color("#ffffff"), # White
]

# Get the gravity from the project settings
var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")

# Signals for UI updates
signal ammo_changed(current_mag: int, total_ammo: int)
signal reload_started()
signal reload_finished()


func _ready() -> void:
	# Capture mouse
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	
	# Connect health signals
	health_component.died.connect(_on_died)
	
	# Setup melee hitbox
	melee_hitbox.body_entered.connect(_on_melee_hit)
	melee_hitbox.set_deferred("monitoring", false)

	# Emit initial ammo state
	ammo_changed.emit(current_magazine, current_ammo)
	
	# Wait for Human to be ready
	if human_node:
		human_node.set_surface_colors(player_colors)
		await human_node.ready
		# Set initial idle state
		human_node.transition_to(Human.States.IDLE)


func _process(delta: float) -> void:
	if frames_till_mouse_capture == 1:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if frames_till_mouse_capture > 0:
		frames_till_mouse_capture -= 1


func _input(event: InputEvent) -> void:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		# Handle mouse movement for camera
		if event is InputEventMouseMotion:
			mouse_delta = event.relative * camera_sensitivity
			
			# Rotate camera horizontally
			rotate_y(-mouse_delta.x)
			
			# Rotate camera vertically (with limits)
			camera_rotation.y -= mouse_delta.y
			camera_rotation.y = clamp(camera_rotation.y, -1.2, 0.8)
			spring_arm.rotation.x = camera_rotation.y
	else:
		if event is InputEventMouseButton && event.button_index == MouseButton.MOUSE_BUTTON_LEFT && !get_tree().paused:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(delta: float) -> void:
	# Handle gravity
	if not is_on_floor():
		velocity.y -= gravity * delta
	
	# Handle jump
	if Input.is_action_just_pressed("jump") and is_on_ground():
		velocity.y = jump_velocity
		if human_node:
			human_node.transition_to(Human.States.AIR)
			current_animation_state = Human.States.AIR
	
	# Handle sprint
	is_sprinting = Input.is_action_pressed("sprint")
	is_aiming = Input.is_action_pressed("aim")
	
	# Get input direction
	var input_dir = Vector2()
	input_dir.x = Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	input_dir.y = Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	
	# Handle controller camera input
	var camera_input = Vector2()
	camera_input.x = Input.get_action_strength("camera_right") - Input.get_action_strength("camera_left")
	camera_input.y = Input.get_action_strength("camera_down") - Input.get_action_strength("camera_up")
	
	if camera_input.length() > 0.1:
		rotate_y(-camera_input.x * 0.05)
		camera_rotation.y -= camera_input.y * 0.03
		camera_rotation.y = clamp(camera_rotation.y, -1.2, 0.8)
		spring_arm.rotation.x = camera_rotation.y
	
	# Calculate movement direction relative to camera
	# Get the camera's forward and right vectors (ignoring vertical rotation)
	var cam_transform = camera.get_global_transform()
	var forward = -cam_transform.basis.z
	var right = cam_transform.basis.x
	
	# Project onto horizontal plane
	forward.y = 0
	forward = forward.normalized()
	right.y = 0 
	right = right.normalized()
	
	# Calculate final movement direction based on input and camera orientation
	var direction = Vector3.ZERO
	direction += forward * -input_dir.y  # Forward/back (negative because forward is -Z)
	direction += right * input_dir.x      # Left/right
	direction = direction.normalized()
	
	# Apply movement
	if direction.length() > 0:
		var current_speed = sprint_speed if is_sprinting else move_speed
		velocity.x = direction.x * current_speed
		velocity.z = direction.z * current_speed
	else:
		velocity.x = move_toward(velocity.x, 0, move_speed * delta * 3)
		velocity.z = move_toward(velocity.z, 0, move_speed * delta * 3)
	
	# Update Human animations based on state
	if human_node:
		_update_animation_state(direction)
	
	# Handle melee attack
	if Input.is_action_just_pressed("melee") and can_melee and not is_reloading:
		perform_melee_attack()
	
	# Handle fire action
	if Input.is_action_just_pressed("fire") and can_fire and not is_reloading:
		fire_bullet()
	
	# Handle interact
	if Input.is_action_just_pressed("interact"):
		print("Interact!")
	
	# Handle reload
	if Input.is_action_just_pressed("reload") and not is_reloading:
		reload_weapon()
	
	move_and_slide()
	
	# Check for landing
	if human_node:
		if is_on_floor() and not was_on_floor:
			human_node.transition_to(Human.States.LAND)
			current_animation_state = Human.States.LAND
		was_on_floor = is_on_floor()


func is_on_ground() -> bool:
	return is_on_floor() or (ground_ray.is_colliding() and ground_ray.get_collision_normal().y > 0.7)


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
			# Moving - transition to move_ground state only if not already running
			if current_animation_state != Human.States.RUN:
				human_node.transition_to(Human.States.RUN)
				current_animation_state = Human.States.RUN
			
			# Update movement parameters without retriggering animation
			var speed_ratio = 1.0 if is_sprinting else 0.8
			# Pass the world-space direction to the human for proper facing
			human_node.set_move_direction(direction * speed_ratio)
			human_node.set_is_moving(true)
		else:
			# Not moving - transition to idle only if not already idle
			if current_animation_state != Human.States.IDLE:
				human_node.transition_to(Human.States.IDLE)
				current_animation_state = Human.States.IDLE
			
			# Update movement parameters
			human_node.set_is_moving(false)
			human_node.set_move_direction(Vector3.ZERO)


func perform_melee_attack() -> void:
	if not can_melee:
		return
	
	can_melee = false
	
	# Trigger punch animation on the human node
	if human_node:
		human_node.transition_to(Human.States.FIGHT_PUNCH)
	
	# Enable hitbox for a short duration
	melee_hitbox.set_deferred("monitoring", true)
	
	# Visual feedback - lunge forward animation
	var tween = create_tween()
	tween.set_parallel(true)
	
	# Get human's facing direction
	var human_forward = get_human_forward()
	
	# Forward lunge motion - move hitbox forward during attack
	# Position the hitbox in the direction the human is facing
	var original_pos = melee_hitbox.position
	var forward_offset = human_forward * 0.5
	var forward_pos = original_pos + forward_offset
	tween.tween_property(melee_hitbox, "position", forward_pos, 0.1)
	
	# Also move the player slightly forward for better feel
	var player_forward = human_forward * 0.2
	tween.tween_property(self, "global_position", global_position + player_forward, 0.1)
	
	# Create visual indicator for attack direction
	if show_melee_debug:
		_show_attack_indicator()
	
	# Return to normal
	await get_tree().create_timer(0.1).timeout
	var return_tween = create_tween()
	return_tween.tween_property(melee_hitbox, "position", original_pos, 0.15)
	
	# Disable hitbox after attack duration
	await get_tree().create_timer(0.1).timeout
	melee_hitbox.set_deferred("monitoring", false)
	
	# Cooldown
	await get_tree().create_timer(melee_cooldown).timeout
	can_melee = true


func _show_attack_indicator() -> void:
	# Create a temporary visual indicator for the attack
	var indicator = MeshInstance3D.new()
	var box_mesh = BoxMesh.new()
	box_mesh.size = Vector3(1.5, 1, 1.5)
	indicator.mesh = box_mesh
	
	# Create semi-transparent red material
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(1, 0.2, 0.2, 0.3)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	indicator.set_surface_override_material(0, material)
	
	# Position it at the melee hitbox location
	add_child(indicator)
	indicator.position = melee_hitbox.position
	
	# Fade out and remove
	var tween = create_tween()
	tween.tween_property(material, "albedo_color:a", 0.0, 0.3)
	tween.tween_callback(indicator.queue_free)


func _on_melee_hit(body: Node3D) -> void:
	if body.has_node("Health") and body != self:
		var health = body.get_node("Health") as Health
		health.apply_damage(melee_damage)
		print("Melee hit: ", body.name)


func _on_died() -> void:
	print("Player died!")
	# Respawn logic can be added here
	queue_free()


func take_damage(amount: float) -> void:
	health_component.apply_damage(amount)


func fire_bullet() -> void:
	if not bullet_scene or not can_fire or is_reloading:
		return
	
	# Check if we have ammo in magazine
	if current_magazine <= 0:
		print("Out of ammo in magazine! Reload!")
		# Play empty click sound here
		return
	
	can_fire = false
	
	# Consume ammo
	current_magazine -= 1
	ammo_changed.emit(current_magazine, current_ammo)
	
	# Create bullet instance
	var bullet = bullet_scene.instantiate()
	get_tree().current_scene.add_child(bullet)
	
	# Get firing direction - use camera direction for shooting
	var fire_direction = get_human_forward(true)  # true = use camera direction
	
	# Calculate spawn position (in front of player at chest height)
	var spawn_position = global_position + Vector3(0, 1.2, 0)
	spawn_position += fire_direction * bullet_spawn_offset
	
	# Fire in the direction the camera is facing
	var direction = fire_direction
	
	# Initialize bullet
	if bullet.has_method("initialize"):
		bullet.initialize(direction, spawn_position)
	else:
		bullet.global_position = spawn_position
	
	print("Fired bullet! Ammo: ", current_magazine, "/", current_ammo)
	
	# Auto-reload if magazine empty
	if current_magazine <= 0 and current_ammo > 0:
		reload_weapon()
	
	# Fire rate cooldown
	await get_tree().create_timer(fire_rate).timeout
	can_fire = true


func reload_weapon() -> void:
	# Check if already reloading or magazine is full
	if is_reloading or current_magazine >= magazine_size:
		return
	
	# Check if we have ammo to reload
	if current_ammo <= 0:
		print("No ammo left to reload!")
		return
	
	is_reloading = true
	reload_started.emit()
	print("Reloading...")
	
	# Wait for reload time
	await get_tree().create_timer(reload_time).timeout
	
	# Calculate how many bullets to reload
	var ammo_needed = magazine_size - current_magazine
	var ammo_to_reload = min(ammo_needed, current_ammo)
	
	# Transfer ammo from reserve to magazine
	current_magazine += ammo_to_reload
	current_ammo -= ammo_to_reload
	
	is_reloading = false
	reload_finished.emit()
	ammo_changed.emit(current_magazine, current_ammo)
	print("Reload complete! Ammo: ", current_magazine, "/", current_ammo)


func add_ammo(amount: int) -> void:
	current_ammo += amount
	current_ammo = min(current_ammo, max_ammo)
	ammo_changed.emit(current_magazine, current_ammo)
	print("Picked up ", amount, " ammo. Total: ", current_ammo)


## Get forward direction - either human's facing or camera's facing
func get_human_forward(use_camera_direction: bool = false) -> Vector3:
	if use_camera_direction:
		# Return camera's forward direction
		if camera:
			# Get the camera's forward vector (ignoring vertical rotation for horizontal shooting)
			var cam_transform = camera.get_global_transform()
			var camera_forward = -cam_transform.basis.z
			
			# Project onto horizontal plane for horizontal-only shooting
			camera_forward.y = 0
			camera_forward = camera_forward.normalized()
			
			return camera_forward.normalized()
		else:
			# Fallback to player's forward if camera not available
			return -transform.basis.z
	else:
		# Return human's facing direction (original behavior)
		var human_forward = Vector3.ZERO
		if human_node and human_node.root_node:
			# Get the human's local rotation (relative to player)
			var human_local_rotation = human_node.root_node.rotation.y
			
			# Create a forward vector in the human's local space
			# In Godot, forward is typically -Z, but based on the rotation calculation
			# we need to use sin/cos to get the direction from the Y rotation
			var local_forward = Vector3(sin(human_local_rotation), 0, cos(human_local_rotation))
			
			# Convert the local forward direction to world space
			# Since the human is a child of the player, and the player rotates with the camera,
			# we need to apply the player's global transform to get the world direction
			human_forward = global_transform.basis * local_forward
			human_forward = human_forward.normalized()
		else:
			# Fallback to player's forward if human node not available
			human_forward = -transform.basis.z
		
		return human_forward
