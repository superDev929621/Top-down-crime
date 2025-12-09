extends CanvasLayer

signal face_change
signal face_change_closed

@onready var EyeButton:Button=$HBoxContainer/VBoxContainer/EyeButton

@onready var EyeLabel:Label=$HBoxContainer/VBoxContainer2/Labels/Eye
@onready var EyebrowLabel:Label=$HBoxContainer/VBoxContainer2/Labels/Eyebrow
@onready var CrestLabel:Label=$HBoxContainer/VBoxContainer2/Labels/Crest
@onready var BeakLabel:Label=$HBoxContainer/VBoxContainer2/Labels/Beak
@onready var WingLabel:Label=$HBoxContainer/VBoxContainer2/Labels/Wing
@onready var TailLabel:Label=$HBoxContainer/VBoxContainer2/Labels/Tail
@onready var ClawLabel:Label=$HBoxContainer/VBoxContainer2/Labels/Claw

@onready var TypeLayout:HBoxContainer=$HBoxContainer/VBoxContainer2/Type
@onready var ColorLayout:HBoxContainer=$HBoxContainer/VBoxContainer2/Color
@onready var SpacingLayout:HBoxContainer=$HBoxContainer/VBoxContainer2/Spacing
@onready var HeightLayout:HBoxContainer=$HBoxContainer/VBoxContainer2/Height
@onready var SizeLayout:HBoxContainer=$HBoxContainer/VBoxContainer2/Size
@onready var RotationLayout:HBoxContainer=$HBoxContainer/VBoxContainer2/Rotation
@onready var BodyColorLayout:HBoxContainer=$HBoxContainer/VBoxContainer2/BodyColor

@onready var TypeControl:SpinBox=$HBoxContainer/VBoxContainer2/Type/Type
@onready var ColorControl:ColorPickerButton=$HBoxContainer/VBoxContainer2/Color/Color
@onready var SpacingControl:HSlider=$HBoxContainer/VBoxContainer2/Spacing/Spacing
@onready var HeightControl:HSlider=$HBoxContainer/VBoxContainer2/Height/Height
@onready var SizeControl:HSlider=$HBoxContainer/VBoxContainer2/Size/Size
@onready var RotationControl:HSlider=$HBoxContainer/VBoxContainer2/Rotation/Rotation
@onready var bodycolorControl:ColorPickerButton=$HBoxContainer/VBoxContainer2/BodyColor/Color

@export var player:Node;
var type:int=0;
# Add this to your CharacterPanel.gd
func setup(player_node: CharacterBody3D):
	player = player_node
	load_current_settings()

func load_current_settings():
	if player and player.has_method("get_character_data"):
		# Load current player settings into UI
		var data = player.get_character_data()
		# Update your UI controls with data
		#color_picker.color = data.eye_color
		#size_slider.value = data.eye_size
		# ... etc
func open():
	face_change.emit()
	
func _on_color_color_changed(color: Color) -> void:
	if player.has_method("changeColor"):
		player.changeColor(type,color)


func _on_size_value_changed(value: float) -> void:
	if player.has_method("changeSize"):
		player.changeSize(type,value)


func _on_height_value_changed(value: float) -> void:
	if player.has_method("changeHeight"):
		player.changeHeight(type,value)


func _on_spacing_value_changed(value: float) -> void:
	if player.has_method("changeSpacing"):
		player.changeSpacing(type,value)


func _on_rotation_value_changed(value: float) -> void:
	if player.has_method("changeRotate"):
		player.changeSpacing(type,value)

func show_eye_ui():
	EyeLabel.visible=true
	TypeLayout.visible=true
	ColorLayout.visible=true
	SpacingLayout.visible=true
	HeightLayout.visible=true
	SizeLayout.visible=true

func clean_ui():
	TypeControl.max_value=10
	TypeControl.value=0
	ColorControl.color=Color.BLACK
	bodycolorControl.color=Color.YELLOW
	EyeLabel.visible=false
	EyebrowLabel.visible=false
	CrestLabel.visible=false
	BeakLabel.visible=false
	WingLabel.visible=false
	TailLabel.visible=false
	ClawLabel.visible=false
	TypeLayout.visible=false
	ColorLayout.visible=false
	SpacingLayout.visible=false
	HeightLayout.visible=false
	SizeLayout.visible=false
	RotationLayout.visible=false
	BodyColorLayout.visible=false

func _on_eye_button_pressed() -> void:
	#if isvisible:
		#isvisible=false
	#else:
		#isvisible=true	
	type=0
	clean_ui()
	show_eye_ui();


func _on_crest_button_pressed() -> void:
	type=1
	clean_ui()
	show_crest_ui();

func show_crest_ui():
	CrestLabel.visible=true
	TypeControl.max_value=3
	TypeLayout.visible=true
	ColorLayout.visible=true

func show_beak_ui():
	TypeControl.max_value=16
	BeakLabel.visible=true
	TypeLayout.visible=true
	ColorLayout.visible=true
	HeightLayout.visible=true

func _on_beak_button_pressed() -> void:
	type=2
	clean_ui()
	show_beak_ui();


func _on_wing_button_pressed() -> void:
	type=3
	clean_ui()
	show_wing_ui();

func show_wing_ui():
	WingLabel.visible=true
	TypeLayout.visible=true
	TypeControl.max_value=3
	ColorLayout.visible=true
	BodyColorLayout.visible=true
	SizeLayout.visible=true
	

func show_tail_ui():
	TailLabel.visible=true;
	TypeLayout.visible=true;
	TypeControl.max_value=2
	ColorLayout.visible=true
	SizeLayout.visible=true

func show_claw_ui():
	ClawLabel.visible=true;
	TypeLayout.visible=true;
	TypeControl.max_value=3
	SizeLayout.visible=true
	
func _on_type_value_changed(value: float) -> void:
	if player.has_method("changeType"):
		player.changeType(type,value)


func _on_tail_button_pressed() -> void:
	type=4
	clean_ui()
	show_tail_ui()

func _on_claw_button_pressed() -> void:
	type=5
	clean_ui()
	show_claw_ui()


func _on_feather_color_changed(color: Color) -> void:
	if player.has_method("changeColor"):
		player.changeColor(6,color)


func _on_closed_button_pressed() -> void:
	face_change_closed.emit()
