extends Area3D

var circle_mesh_instance: MeshInstance3D
@onready var fire_effect:GPUParticles3D=$GPUParticles3D2

func _ready():
	body_entered.connect(_on_body_entered)


func _on_body_entered(body):
	fire_effect.emitting=true
	if body.is_in_group("enemy"):
		if body.has_method("take_damage"):
			body.take_damage(60)
	await get_tree().create_timer(0.6).timeout
	queue_free()
