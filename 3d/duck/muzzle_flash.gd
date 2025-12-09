# MuzzleFlash.gd - Attach to the root Node3D
extends Node3D

func _ready():
	# Auto-remove after duration
	await get_tree().create_timer(0.2).timeout
	queue_free()

func play():
	$GPUParticles3D.emitting = true
