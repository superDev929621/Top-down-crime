extends Area3D

@onready var label: Label3D = $Label3D
@onready var anim_player: AnimationPlayer = $AnimationPlayer
@export var GameUI:CanvasLayer;

var circle_mesh_instance: MeshInstance3D
var ispickable = false
var islock=false

var data = [
	{"id":6,"type":"gun","damage":11,"price":80,"auto_fire":false, "description":"TT-33 \n DMG: 11 \n Magazine Capacity: 8\n Reload Time: 1.8 \n Shoot Speed:0.6\n Bullet speed: 79\n 9mm"},
	{"type": "bullet", "id": 0,"price":15, "description": "9mm(TT-33)","size":"9mm","Capacity":8,"Amount":1,"refer_id":6}
]


func remove_item(id:int):
	data.remove_at(id)
	
func get_key_type()->String:
	return "donation"
	
func _ready():
	GameUI = get_tree().get_first_node_in_group("game_ui")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	label.visible = false


func interact():
		if anim_player.has_animation("Box_Open"):
			anim_player.play("Box_Open")
		if GameUI and GameUI.has_method("open_menu"):
			GameUI.open_menu(data)
			ispickable = true
		
func _on_body_entered(body: Node3D):
	if body.is_in_group("player"):
		# Show label
		label.visible = true
		# Create circle effect
		create_circle_effect()
		if body.has_method("set_active_box"):
			body.set_active_box(self)

func _on_body_exited(body: Node3D):
	if body.is_in_group("player"):
		# Hide label
		label.visible = false
		if anim_player.has_animation("Box_Open") and ispickable:
			anim_player.play_backwards("Box_Open")
			ispickable = false
		remove_circle_effect()
		if body.has_method("set_active_box"):
			body.set_active_box(null)

func create_circle_effect():
	# Create circle mesh using code
	var circle_mesh = CylinderMesh.new()
	circle_mesh.top_radius = 5
	circle_mesh.bottom_radius = 5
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
