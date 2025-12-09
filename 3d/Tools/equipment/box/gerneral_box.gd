extends Area3D

@onready var label: Label3D = $Label3D
var circle_mesh_instance: MeshInstance3D
var ispickable = false
var player_in_range: bool = false

func _ready():
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	# Hide label initially
	label.visible = false

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_F:
			# Only interact if this is the active box (player is in range)
			if player_in_range:
				if ispickable == false:
						ispickable = true
				else:
						ispickable = false

func _on_body_entered(body: Node3D):
	if body.is_in_group("player"):
		player_in_range = true
		# Show label only for this box
		label.visible = true
		# Create circle effect
		create_circle_effect()
		
		# Notify player that this is the active box
		if body.has_method("set_active_box"):
			body.set_active_box(self)

func _on_body_exited(body: Node3D):
	if body.is_in_group("player"):
		player_in_range = false
		# Hide label
		label.visible = false
		# Remove circle effect
		remove_circle_effect()
		
		# Notify player that no box is active
		if body.has_method("set_active_box"):
			body.set_active_box(null)

func create_circle_effect():
	# Create circle mesh using code
	var circle_mesh = CylinderMesh.new()
	circle_mesh.top_radius = 2
	circle_mesh.bottom_radius = 2
	circle_mesh.height = 0.05
	circle_mesh.material = StandardMaterial3D.new()
	circle_mesh.material.albedo_color = Color(0, 0.8, 1.0, 0.3)  # Blue transparent
	circle_mesh.material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	circle_mesh.material.flags_unshaded = true
	
	circle_mesh_instance = MeshInstance3D.new()
	circle_mesh_instance.mesh = circle_mesh
	add_child(circle_mesh_instance)
	
	# Position the circle at the base of the box
	circle_mesh_instance.global_position = global_position
	circle_mesh_instance.global_position.y = 0  # Slightly above ground
	
	# Optional: Add pulsing animation
	var tween = create_tween()
	tween.set_loops()
	tween.tween_property(circle_mesh_instance.mesh.material, "albedo_color", Color(0.2, 1.0, 1.0, 0.6), 0.8)
	tween.tween_property(circle_mesh_instance.mesh.material, "albedo_color", Color(0, 0.8, 1.0, 0.3), 0.8)

func remove_circle_effect():
	if circle_mesh_instance:
		# Stop any ongoing tweens
		var tweens = get_tree().get_processed_tweens()
		for tween in tweens:
			if tween.is_valid():
				tween.kill()
		
		# Remove the circle
		circle_mesh_instance.queue_free()
		circle_mesh_instance = null

# Method to check if this box is currently active
func is_active() -> bool:
	return player_in_range
