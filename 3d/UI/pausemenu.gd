extends CanvasLayer

signal resume_game
signal return_to_main_menu
signal quit_game

@onready var resume_button: Button = $Panel/VBoxContainer/ResumeButton
@onready var main_menu_button: Button = $Panel/VBoxContainer/MainMenuButton
@onready var custom_button: Button = $Panel/VBoxContainer/Custom_Character_Btn
@export var Character_Setting_Panel:CanvasLayer;
var custom_control:Control=null
func _ready():
	Character_Setting_Panel = get_tree().get_first_node_in_group("Characterpanel")
	if resume_button:
		resume_button.pressed.connect(_on_resume_pressed)
	if main_menu_button:
		main_menu_button.pressed.connect(_on_main_menu_pressed)
	if custom_button:
		custom_button.pressed.connect(_on_quit_pressed)

func _on_resume_pressed():
	resume_game.emit()

func _on_main_menu_pressed():
	return_to_main_menu.emit()

func _on_quit_pressed():
	visible=false
	var character_resource := "res://characters/character_customization.tscn"
	if not ResourceLoader.exists(character_resource):
		push_error("CharacterCustomization: Character resource not found: " + character_resource)
		return
	custom_control = load(character_resource).instantiate()
	Character_Setting_Panel.add_child(custom_control)
