extends Camera3D

@export var target: Node3D
@export var distance: float = 15.0
@export var height: float = 10.0
@export var follow_speed: float = 5.0
func _process(delta):
	if target:
		# Keep current Y position, only follow X and Z
		var target_xz = Vector3(target.global_position.x, global_position.y, target.global_position.z)
		var camera_offset = Vector3(0, 4.896, distance)
		
		var desired_position = target_xz + camera_offset
		
		# Smoothly move camera to desired position (X and Z only)
		global_position.x = lerp(global_position.x, desired_position.x, follow_speed * delta)
		global_position.z = lerp(global_position.z, desired_position.z, follow_speed * delta)
		
		# Always look at the target
		look_at(target.global_position)
func init_view():
	position.y=2
	distance=3

func has_equipment():
	position.y=3
	distance=2
func restore():
	position.y=10
	distance=7
