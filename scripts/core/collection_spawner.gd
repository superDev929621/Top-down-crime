# ToolSpawner.gd
extends Node3D

@export var tool_scenes: Array[PackedScene] = []
@export var total_collectibles: int = 10
@export var player_start_markers: Array[Node3D] = []
@export var spawn_radius_min: float = 1
@export var spawn_radius_max: float = 3

var current_tools: Array[Node] = []
var has_spawned_today: bool = false

func _ready():
	pass  # No need for navigation in top-down

func spawn_daily_tools():
	if has_spawned_today:
		return
	cleanup_tools()
	
	if player_start_markers.is_empty() or tool_scenes.is_empty():
		return
	
	var spawned_count = 0
	
	# Spawn around each player position
	for player_index in range(player_start_markers.size()):
		if spawned_count >= total_collectibles:
			break
			
		var player_marker = player_start_markers[player_index]
		if not player_marker:
			continue
		
		# Calculate how many tools to spawn for this player
		var tools_for_player = _get_tools_for_player(player_index)
		for i in range(tools_for_player):
			var spawn_pos = _find_simple_position(player_marker)
			_spawn_tool(spawn_pos)
			spawned_count += 1
	
	has_spawned_today = true

func _find_simple_position(player_marker: Node3D) -> Vector3:
	var player_pos = player_marker.global_position
	
	# Simple circular spawning around player
	var angle = randf() * TAU
	var distance = randf_range(spawn_radius_min, spawn_radius_max)
	
	var spawn_pos = Vector3(
		player_pos.x + cos(angle) * distance,
		0,  # Start slightly above ground
		player_pos.z + sin(angle) * distance
	)
	
	# Let physics handle falling to ground
	return spawn_pos

func _get_tools_for_player(player_index: int) -> int:
	var base_tools = total_collectibles / player_start_markers.size()
	var remainder = total_collectibles % player_start_markers.size()
	
	if player_index < remainder:
		return base_tools + 1
	else:
		return base_tools

func _spawn_tool(position: Vector3):
	if tool_scenes.is_empty():
		return
	
	var random_scene = tool_scenes[randi() % tool_scenes.size()]
	var tool = random_scene.instantiate()
	get_parent().add_child(tool)
	
	# Position with slight height so it falls
	tool.global_position = position
	
	# Add slight random force for natural falling
	if tool is RigidBody3D:
		tool.linear_velocity = Vector3(
			randf_range(-0.5, 0.5),
			0,
			randf_range(-0.5, 0.5)
		)
	
	current_tools.append(tool)
	
	# Connect collection signal
	if tool.has_signal("collected"):
		if not tool.collected.is_connected(_on_tool_collected):
			tool.collected.connect(_on_tool_collected.bind(tool))

func _on_tool_collected(tool: Node):
	if current_tools.has(tool):
		current_tools.erase(tool)

func cleanup_tools():
	for tool in current_tools:
		if is_instance_valid(tool):
			tool.queue_free()
	current_tools.clear()

func reset_daily_spawn():
	has_spawned_today = false
