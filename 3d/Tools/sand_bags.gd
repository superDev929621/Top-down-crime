extends StaticBody3D

var health:float=100
@onready var bags:MeshInstance3D=$bags4
@onready var collisionbody:CollisionShape3D=$CollisionShape3D
@onready var Broken:Node3D=$Broken
@onready var explosion:GPUParticles3D=$GPUParticles3D2
func take_damage(damage:float):
	health=max(health-damage, 0)
	if health<=0:
		destroy()

func destroy():
	explosion.emitting=true
	get_tree().create_timer(1).timeout
	bags.visible=false
	collisionbody.position.y=-6
	Broken.visible=true
