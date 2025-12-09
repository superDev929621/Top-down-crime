extends CanvasLayer

@onready var progress_bar: ProgressBar = $Panel/VBoxContainer/ProgressBar
@onready var percentage_label: Label = $Panel/VBoxContainer/Label

var max_value: float = 20.0  # 20 seconds total
var current_value: float = 0.0
var is_active: bool = false

func _ready():
	visible = false
	progress_bar.max_value = max_value
	progress_bar.value = 0
	update_percentage()

func start_loading(total_seconds: float = 20.0):
	max_value = total_seconds
	current_value = 0.0
	progress_bar.max_value = max_value
	progress_bar.value = 0
	visible = true
	is_active = true
	update_percentage()
	
func stop_loading():
	is_active = false
	visible = false

func _process(delta):
	if not is_active:
		return
	
	current_value += delta  # Increase by time elapsed
	progress_bar.value = min(current_value, max_value)
	update_percentage()
	
	if current_value >= max_value:
		stop_loading()
		loading_completed.emit()

func update_percentage():
	var percentage = int((progress_bar.value / max_value) * 100)
	percentage_label.text =str(percentage) + "% Loading..."

signal loading_completed
