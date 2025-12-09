extends Area3D

var circle_mesh_instance: MeshInstance3D
var ispickable = false
var player_in_range: bool = false
@export var GameUI:CanvasLayer;

var data=[]
var Gamedata=[]
var islock=false
func _ready():
	GameUI = get_tree().get_first_node_in_group("game_ui")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	load_data()
	Gamedata=get_random_food_items()

func load_data() -> void:
	var file = FileAccess.open("res://json/inventory.json", FileAccess.READ)
	if file:
		var json_string = file.get_as_text()
		file.close()
		
		var json = JSON.new()
		var parse_result = json.parse(json_string)
		if parse_result == OK:
			var temp_data = json.data
			if temp_data.has("gun"):
				data = temp_data["gun"]
			
			if temp_data.has("bullet"):
				data += temp_data["bullet"]
			if temp_data.has("food"):
				data += temp_data["food"]
			if temp_data.has("cloth"):
				data += temp_data["cloth"]
			if temp_data.has("money"):
				data += temp_data["money"]
			if temp_data.has("bag"):
				data += temp_data["bag"]
			if temp_data.has("key"):
				data += temp_data["key"]
			if temp_data.has("medical"):
				data += temp_data["medical"]

func get_key_type()->String:
	return "enemy_collectibles"

func get_random_food_items() -> Array:
	var all_items = data.duplicate()
	all_items.shuffle()
	var random_items = all_items.slice(0, 3)
	return random_items

func interact():
		if GameUI and GameUI.has_method("open_menu"):
			GameUI.open_menu(Gamedata)
		
func _on_body_entered(body: Node3D):
	if body.is_in_group("player"):
		player_in_range = true
		# Create circle effect
		create_circle_effect()
		
		# Notify player that this is the active box
		if body.has_method("set_active_box"):
			body.set_active_box(self)

func _on_body_exited(body: Node3D):
	if body.is_in_group("player"):
		player_in_range = false
		# Remove circle effect
		remove_circle_effect()
		ispickable = false
		# Notify player that no box is active
		if body.has_method("set_active_box"):
			body.set_active_box(null)

func create_circle_effect():
	# Create circle mesh using code
	var circle_mesh = SphereMesh.new()
	circle_mesh.radius=2
	circle_mesh.height = 4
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
