extends Node3D

# Signals
signal enemy_spawned(enemy: Node3D)
signal enemy_died(enemy: Node3D)

# Spawn settings
@export var enemy_scene: PackedScene
@export var spawn_interval: float = 5.0
@export var initial_spawn_delay: float = 8.0
@export var max_enemies: int = 10
@export var spawn_radius: float = 20.0
@export var min_spawn_distance: float = 10.0
@export var spawn_height: float = 1.0

# Runtime variables
var current_enemies: Array = []
var spawn_timer: float = 0.0
var player: Node3D = null

func _ready() -> void:
	# Add to enemy_spawner group for HUD to find
	add_to_group("enemy_spawner")
	
	# Find player
	call_deferred("_find_player")
	
	# Start spawn timer with initial delay
	spawn_timer = initial_spawn_delay

func _find_player() -> void:
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		player = players[0]

func _process(delta: float) -> void:
	# Clean up dead enemies
	current_enemies = current_enemies.filter(func(enemy): return is_instance_valid(enemy))
	
	# Spawn timer
	spawn_timer -= delta
	if spawn_timer <= 0.0:
		spawn_timer = spawn_interval
		if current_enemies.size() < max_enemies:
			spawn_enemy()

func spawn_enemy() -> void:
	if not enemy_scene:
		push_error("Enemy scene not set in EnemySpawner!")
		return
	
	# Calculate spawn position
	var spawn_position = get_random_spawn_position()
	if spawn_position == Vector3.ZERO:
		return
	
	# Instance enemy
	var enemy = enemy_scene.instantiate()
	enemy.global_position = spawn_position
	get_tree().current_scene.add_child(enemy)
	
	# Add to tracking array
	current_enemies.append(enemy)
	
	# Connect to enemy's death signal
	if enemy.has_node("Health"):
		var health_component = enemy.get_node("Health")
		health_component.died.connect(_on_enemy_died.bind(enemy))
	
	# Emit spawned signal
	enemy_spawned.emit(enemy)
	
	print("Spawned enemy at ", spawn_position)

func get_random_spawn_position() -> Vector3:
	if not player:
		_find_player()
		if not player:
			return Vector3.ZERO
	
	# Try multiple times to find a valid spawn position
	for i in range(10):
		# Random angle
		var angle = randf() * TAU
		
		# Random distance between min and max
		var distance = randf_range(min_spawn_distance, spawn_radius)
		
		# Calculate position
		var spawn_pos = player.global_position
		spawn_pos.x += cos(angle) * distance
		spawn_pos.z += sin(angle) * distance
		spawn_pos.y = global_position.y + spawn_height
		
		# Ensure minimum distance is actually maintained
		var actual_distance = spawn_pos.distance_to(player.global_position)
		if actual_distance < min_spawn_distance:
			continue
		
		# Check if position is valid (you could add raycasting here for terrain)
		return spawn_pos
	
	return Vector3.ZERO

func clear_all_enemies() -> void:
	for enemy in current_enemies:
		if is_instance_valid(enemy):
			enemy.queue_free()
	current_enemies.clear()

func set_spawn_enabled(enabled: bool) -> void:
	set_process(enabled)
	if not enabled:
		spawn_timer = spawn_interval
	else:
		# When re-enabling, use initial delay if no enemies exist
		if current_enemies.is_empty():
			spawn_timer = initial_spawn_delay

func _on_enemy_died(enemy: Node3D) -> void:
	# Remove from tracking array
	current_enemies.erase(enemy)
	# Emit died signal
	enemy_died.emit(enemy)

func get_enemy_count() -> int:
	# Clean up invalid references before counting
	current_enemies = current_enemies.filter(func(enemy): return is_instance_valid(enemy))
	return current_enemies.size()
