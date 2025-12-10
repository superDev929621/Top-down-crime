extends Area3D

@onready var label: Label3D = $Label3D
@onready var anim_player: AnimationPlayer = $AnimationPlayer
@export var GameUI:CanvasLayer;
@onready var lock:MeshInstance3D=$lock
var circle_mesh_instance: MeshInstance3D
var islock = false

var key_type="delivery"
var player_in_range: bool = false
var data:Array=[]
var random_selection=[]
func _ready():
	GameUI = get_tree().get_first_node_in_group("game_ui")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	load_data()
	if randi_range(0,3)!=0:
		islock=false;
	else:
		islock=true
	label.visible = false
	add_to_group("collects")
	random_selection=get_random_food_items()

func load_data() -> void:
	var file = FileAccess.open("res://json/inventory.json", FileAccess.READ)
	if file:
		var json_string = file.get_as_text()
		file.close()
		
		var json = JSON.new()
		var parse_result = json.parse(json_string)
		if parse_result == OK:
			var temp_data = json.data
			if temp_data.has("money"):
				data = temp_data["money"]
			if temp_data.has("bag"):
				data += temp_data["bag"]
			
			if temp_data.has("key"):
				data += temp_data["key"]
			


func _process(delta: float) -> void:
	if islock:
		lock.visible=true
	else:
		lock.visible=false


func get_key_type()->String:
	return key_type
	

func get_random_food_items() -> Array:
	var random_array;
	var random_data;
	if islock:
		random_array=data.slice(0,data.size()/2)
		random_array.shuffle()
		random_data=random_array.slice(0,1)
	else:
		random_array=data.slice(data.size()/2,data.size())
		random_array.shuffle()
		random_data=random_array.slice(0,1)		
	return random_data

func set_lockable():
	islock=false

func interact():
	if not islock:
		if anim_player.has_animation("Animation"):
			anim_player.play("Animation")
		if GameUI and GameUI.has_method("open_menu"):
			GameUI.open_menu(random_selection)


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
		if anim_player.has_animation("Animation"):
			anim_player.play_backwards("Animation")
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
