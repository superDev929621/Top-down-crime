extends Node3D

@export var enemy_scene: PackedScene
@export var spawn_locations: Array[Node3D] = []
@export var max_enemies: int = 18
@export var respawn_delay: float = 2.0  # Delay between respawns
@export var initial_spawn_delay: float = 1.0  # Delay before first spawn

# Difficulty settings
var enemy_health_multiplier: float = 1.0
var enemy_damage_multiplier: float = 1.0
var enemy_reaction_multiplier: float = 1.0

# Spawn management
var current_enemies: int = 0
var respawn_timer: float = 0.0
var is_active: bool = false
var waiting_for_respawn: bool = false
var spawn_cooldown: float = 0.5  # Minimum time between individual spawns
var last_spawn_time: float = 0.0

func _ready():
	add_to_group("enemy_spawner")
	set_active(false)

func _process(delta):
	if not is_active:
		return
	
	# Update last spawn time
	last_spawn_time += delta
	# Always try to maintain max_enemies
	if current_enemies < max_enemies:
		if not waiting_for_respawn:
			# Start respawn timer
			waiting_for_respawn = true
			respawn_timer = 0.0
		
		# Handle respawn after delay
		if waiting_for_respawn:
			respawn_timer += delta
			if respawn_timer >= respawn_delay and last_spawn_time >= spawn_cooldown:
				# Spawn one enemy at a time
				if can_spawn_enemy():
					spawn_single_enemy()
					last_spawn_time = 0.0
					# If we still need more enemies, reset timer for next spawn
					if current_enemies < max_enemies:
						waiting_for_respawn = true
						respawn_timer = 0.0
					else:
						waiting_for_respawn = false

func set_active(active: bool):
	is_active = active
	if active:
		waiting_for_respawn = false
		respawn_timer = 0.0
		last_spawn_time = -initial_spawn_delay
	else:
		current_enemies = 0
		respawn_timer = 0.0
		waiting_for_respawn = false
		cleanup_zombies()

func set_difficulty_multipliers(health_mult: float, damage_mult: float, reaction_mult: float):
	enemy_health_multiplier = health_mult
	enemy_damage_multiplier = damage_mult
	enemy_reaction_multiplier = reaction_mult

func spawn_single_enemy():
	if spawn_locations.is_empty():
		return
	
	var valid_locations = get_valid_spawn_locations()
	
	if valid_locations.is_empty():
		return
	
	# Randomly select from valid spawn locations
	var spawn_location = valid_locations.pick_random()
	spawn_enemy_at_location(spawn_location.global_position)

func get_valid_spawn_locations() -> Array[Node3D]:
	var player = get_tree().get_first_node_in_group("player")
	var valid_locations: Array[Node3D] = []
	
	for location in spawn_locations:
		if is_instance_valid(location):
			# Check distance to player if player exists
			if player and is_instance_valid(player):
				var distance_to_player = location.global_position.distance_to(player.global_position)
				if distance_to_player >= 8.0:  # Only spawn if not too close
					valid_locations.append(location)
			else:
				valid_locations.append(location)
	
	return valid_locations

func can_spawn_enemy() -> bool:
	return current_enemies < max_enemies && !spawn_locations.is_empty()

func spawn_enemy_at_location(position: Vector3):
	if not enemy_scene:
		push_error("Enemy scene not assigned!")
		return
	
	var enemy = enemy_scene.instantiate()
	get_parent().add_child(enemy)
	enemy.global_position = position+Vector3(0,1,0)
	
	# Apply difficulty settings
	if enemy.has_method("set_difficulty_multipliers"):
		enemy.set_difficulty_multipliers(
			enemy_health_multiplier,
			enemy_damage_multiplier,
			enemy_reaction_multiplier
		)
	
	# Connect to track enemy death
	if enemy.has_signal("enemy_died"):
		enemy.enemy_died.connect(_on_enemy_died)
	else:
		# Fallback: use tree_exiting if enemy_died signal doesn't exist
		enemy.tree_exiting.connect(_on_enemy_exited.bind(enemy))
	if enemy.has_method("unlock_nearby_collectibles"):
		enemy.unlock_nearby_collectibles()
	current_enemies += 1

func _on_enemy_died():
	# Enemy was killed - mark for respawn
	current_enemies = max(0, current_enemies - 1)
	
	# Immediately start respawn process for the next enemy
	waiting_for_respawn = true
	respawn_timer = 0.0

func _on_enemy_exited(enemy: Node):
	# Fallback for when enemy is removed
	current_enemies = max(0, current_enemies - 1)
	waiting_for_respawn = true
	respawn_timer = 0.0

func cleanup_zombies():
	var enemies = get_tree().get_nodes_in_group("enemy")
	for enemy in enemies:
		if is_instance_valid(enemy):
			enemy.queue_free()
	
	current_enemies = 0

func reset_spawner():
	current_enemies = 0
	respawn_timer = 0.0
	waiting_for_respawn = false
	is_active = false
	cleanup_zombies()

func get_enemy_count() -> int:
	return current_enemies

func force_respawn():
	cleanup_zombies()
	current_enemies = 0
	waiting_for_respawn = false
	respawn_timer = 0.0
	last_spawn_time = -initial_spawn_delay

func set_max_zombies(new_max: int):
	max_enemies = new_max
	# If we increased max enemies, start spawning the new ones
	if is_active and current_enemies < max_enemies:
		waiting_for_respawn = true
		respawn_timer = 0.0

# Manual spawn functions for external control
func spawn_immediate(count: int = 1):
	for i in range(count):
		if can_spawn_enemy():
			spawn_single_enemy()

func spawn_over_time(total_count: int, interval: float = 1.0):
	for i in range(total_count):
		if can_spawn_enemy():
			await get_tree().create_timer(interval).timeout
			spawn_single_enemy()
