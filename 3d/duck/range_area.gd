extends Area3D

func _ready():
	body_entered.connect(_on_body_entered)


func _on_body_entered(body):
	print(body.has_method("get_key_type"))
