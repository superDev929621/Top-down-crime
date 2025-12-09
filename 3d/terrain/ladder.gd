# TransitionLadder.gd
extends Area3D
@onready var label:Label3D=$Label3D
func _ready():
	label.visible=false
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node3D):
	label.visible=true
	if body.has_method("enable_nextlevel"):
		body.enable_nextlevel(true)

func _on_body_exited(body: Node3D):
	label.visible=false
	if body.has_method("enable_nextlevel"):
		body.enable_nextlevel(false)
