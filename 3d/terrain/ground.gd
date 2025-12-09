extends Node3D

@onready var light: Node3D = $light
@onready var light1: Node3D = $light1
@onready var light2: Node3D = $light2

# Arrays to be set from external scripts
@export var stage_scenes: Array[PackedScene] = []  # Array of PackedScene objects
@export var location_nodes: Array[Node3D] = []     # Array of Node3D location markers
var current_stages: Array[Node3D] = []

func _ready():
	# Don't auto-spawn, wait for external setup
	pass

# Call this from external script to set stages and location nodes
func set_stage_data(stages: Array[PackedScene], locations: Array[Node3D]):
	stage_scenes = stages
	location_nodes = locations

# Spawn stages randomly at assigned Node3D locations
func spawn_stages():
	if stage_scenes.is_empty() or location_nodes.is_empty():
		return
	
	clear_stages()
	
	# Create shuffled copies
	var shuffled_locations = location_nodes.duplicate()
	shuffled_locations.shuffle()
	
	var shuffled_stages = stage_scenes.duplicate()
	shuffled_stages.shuffle()
	
	# Spawn stages at Node3D positions
	var num_to_spawn = min(shuffled_stages.size(), shuffled_locations.size())
	
	for i in range(num_to_spawn):
		var stage_scene = shuffled_stages[i]
		var location_node = shuffled_locations[i]
		spawn_single_stage(stage_scene, location_node.global_position)

# Spawn a stage at a specific position
func spawn_single_stage(stage_scene: PackedScene, position: Vector3):
	var stage_instance = stage_scene.instantiate()
	add_child(stage_instance)
	stage_instance.global_position = position
	current_stages.append(stage_instance)

# Clear all spawned stages
func clear_stages():
	for stage in current_stages:
		if is_instance_valid(stage):
			stage.queue_free()
	current_stages.clear()

# Reshuffle stages to new random locations
func reshuffle_stages():
	if stage_scenes.is_empty() or location_nodes.is_empty():
		return
	spawn_stages()

# Get all currently spawned stages
func get_current_stages() -> Array[Node3D]:
	return current_stages.duplicate()

func turn_on_light():
	light.visible = true
	light1.visible = true
	light2.visible = true

func turn_off_light():
	light.visible = false
	light1.visible = false
	light2.visible = false
