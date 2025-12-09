# HealthBarUI.gd - Attach to the Control node in SubViewport
extends Control

func _ready():
	# Make sure we fill the viewport
	size = get_parent().size
