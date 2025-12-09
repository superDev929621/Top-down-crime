extends Control

@onready var progress_bar = $TextureProgressBar
# referencing a Label node
@onready var label = $Label

func _ready():
	# reset the value property of the TextureProgress node to 0
	progress_bar.value = 0


func _process(delta):
	# call a method to update the Label node's Text property
	update_label()

# Method to update the text property of the Label node
func update_label():
	# Display the value of the Value property of the TextureProgress node with a %
	label.text = str(progress_bar.value) + "%"
