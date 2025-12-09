extends CanvasLayer

signal game_started
signal settings_opened
signal game_quit

@onready var startBtn:Button=$VBoxContainer/StartButton
@onready var settingBtn:Button=$VBoxContainer/SettingButton
@onready var quitBtn:Button=$VBoxContainer/QuitButton

func _ready():
	# Connect button signals
	startBtn.pressed.connect(_on_start_pressed)
	settingBtn.pressed.connect(_on_settings_pressed)
	quitBtn.pressed.connect(_on_quit_pressed)

func _on_start_pressed():
	game_started.emit()
	visible=false

func _on_settings_pressed():
	settings_opened.emit()

func _on_quit_pressed():
	game_quit.emit()
