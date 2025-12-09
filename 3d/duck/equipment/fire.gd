extends Node3D

func _ready():
	play()

func play():
	$GPUParticles3D.emitting = true
