extends CanvasLayer

signal resume_game
signal return_to_main_menu
signal quit_game

@onready var resume_button: Button = $Panel/VBoxContainer/ResumeButton
@onready var main_menu_button: Button = $Panel/VBoxContainer/MainMenuButton
@onready var quit_button: Button = $Panel/VBoxContainer/QuitButton

func _ready():
	# Connect button signals
	if resume_button:
		resume_button.pressed.connect(_on_resume_pressed)
	if main_menu_button:
		main_menu_button.pressed.connect(_on_main_menu_pressed)
	if quit_button:
		quit_button.pressed.connect(_on_quit_pressed)

func _on_resume_pressed():
	print("resume")
	resume_game.emit()

func _on_main_menu_pressed():
	return_to_main_menu.emit()

func _on_quit_pressed():
	quit_game.emit()
