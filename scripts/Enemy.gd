extends CharacterBody3D

# Enemy settings
@export var move_speed: float = 3.0
@export var attack_range: float = 2.0
@export var attack_damage: float = 15.0
@export var attack_cooldown: float = 1.5
@export var detection_range: float = 10.0
@export var chase_speed: float = 4.5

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

var enemy_colors: Array[Color] = [
	Color("#ff0000"), # Red
	Color("#00ff00"), # Green
	Color("#000000"), # Black
]

# Get the gravity from the project settings
var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")


func _ready() -> void:
	# Connect health signals
	health_component.died.connect(_on_died)
	
	# Setup attack area
	if attack_area:
		attack_area.body_entered.connect(_on_attack_area_entered)
		attack_area.body_exited.connect(_on_attack_area_exited)
	
	# Find player in scene
	call_deferred("_find_player")
	
	# Initialize human animation state
	if human_node:
		human_node.set_surface_colors(enemy_colors)
		await human_node.ready
		human_node.transition_to(Human.States.IDLE)


func _find_player() -> void:
	# Try to find the player node
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		player = players[0]


func _physics_process(delta: float) -> void:
	# Apply gravity
	if not is_on_floor():
		velocity.y -= gravity * delta
	
	var movement_direction = Vector3.ZERO
	
	# AI behavior
	if player and is_instance_valid(player):
		var distance_to_player = global_position.distance_to(player.global_position)
		
		# Detection
		if distance_to_player <= detection_range:
			is_chasing = true
			
			# Look at player
			var look_direction = (player.global_position - global_position).normalized()
			look_direction.y = 0
			if look_direction.length() > 0.1:
				var target_transform = transform.looking_at(global_position + look_direction, Vector3.UP)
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
				if can_attack:
					perform_attack()
		else:
			is_chasing = false
			# Idle movement (could add patrol behavior here)
			velocity.x = move_toward(velocity.x, 0, move_speed * delta * 3)
			velocity.z = move_toward(velocity.z, 0, move_speed * delta * 3)
			movement_direction = Vector3.ZERO
	else:
		# No player found, idle
		velocity.x = move_toward(velocity.x, 0, move_speed * delta * 3)
		velocity.z = move_toward(velocity.z, 0, move_speed * delta * 3)
		movement_direction = Vector3.ZERO
		
		# Try to find player again
		if not player:
			_find_player()
	
	# Update human animations based on state
	if human_node:
		_update_animation_state(movement_direction)
	
	move_and_slide()
	
	# Check for landing
	if human_node:
		if is_on_floor() and not was_on_floor:
			human_node.transition_to(Human.States.LAND)
			current_animation_state = Human.States.LAND
		was_on_floor = is_on_floor()


func perform_attack() -> void:
	if not can_attack or not player:
		return
	
	can_attack = false
	
	# Trigger punch animation on the human node
	if human_node:
		human_node.transition_to(Human.States.FIGHT_PUNCH)
	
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
	if body.is_in_group("player"):
		# Player is in attack range
		pass


func _on_attack_area_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		# Player left attack range
		pass


func _on_died() -> void:
	print("Enemy died!")
	queue_free()


func take_damage(amount: float) -> void:
	health_component.apply_damage(amount)
	
	# Visual feedback for taking damage - flash red on human model
	if human_node:
		# Flash red on all surfaces
		for i in range(3):  # Human model typically has 3 surfaces
			human_node.set_surface_color(i, Color(1, 0.8, 0.8))
		
		await get_tree().create_timer(0.2).timeout
		
		human_node.set_surface_colors(enemy_colors)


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
