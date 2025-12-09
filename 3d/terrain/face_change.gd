extends Area3D
signal face_change_open
var circle_mesh_instance: MeshInstance3D
var islock = false
var player_in_range: bool = false
@export var Character_Setting_Panel:CanvasLayer;
var custom_control:Control=null

func _ready():
	Character_Setting_Panel = get_tree().get_first_node_in_group("Characterpanel")
	
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	
func interact():
	var character_resource := "res://characters/character_customization.tscn"
	if not ResourceLoader.exists(character_resource):
		push_error("CharacterCustomization: Character resource not found: " + character_resource)
		return
	custom_control = load(character_resource).instantiate()
	Character_Setting_Panel.add_child(custom_control)
func get_key_type()->String:
	return "character"
func close():
	queue_free()
func _on_body_entered(body: Node3D):
	if body.is_in_group("player"):
		player_in_range = true
		# Create circle effect
		create_circle_effect()
		if body.has_method("set_active_box"):
			body.set_active_box(self)

func _on_body_exited(body: Node3D):
	if body.is_in_group("player"):
		player_in_range = false
		# Remove circle effect
		remove_circle_effect()
		# Notify player that no box is active
		if body.has_method("set_active_box"):
			body.set_active_box(null)

func create_circle_effect():
	# Create circle mesh using code
	var circle_mesh = BoxMesh.new()
	circle_mesh.material = StandardMaterial3D.new()
	circle_mesh.material.albedo_color = Color(0, 0.8, 1.0, 0.3)  # Blue transparent
	circle_mesh.material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	circle_mesh.material.flags_unshaded = true
	
	circle_mesh_instance = MeshInstance3D.new()
	circle_mesh_instance.mesh = circle_mesh
	add_child(circle_mesh_instance)
	circle_mesh_instance.global_scale(Vector3(30,40,90))
	circle_mesh_instance.position=Vector3(-2.848,0,-8.718)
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
