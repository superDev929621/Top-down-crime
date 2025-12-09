extends CanvasLayer

# UI element references
@onready var pause_panel: Panel = $PausePanel
@onready var settings_panel: Panel = $SettingsPanel
@onready var resume_button: Button = $PausePanel/VBoxContainer/ResumeButton
@onready var settings_button: Button = $PausePanel/VBoxContainer/SettingsButton
@onready var quit_button: Button = $PausePanel/VBoxContainer/QuitButton
@onready var back_button: Button = $SettingsPanel/VBoxContainer/BackButton
@onready var master_slider: HSlider = $SettingsPanel/VBoxContainer/MasterVolume/Slider
@onready var master_label: Label = $SettingsPanel/VBoxContainer/MasterVolume/ValueLabel
@onready var sfx_slider: HSlider = $SettingsPanel/VBoxContainer/SFXVolume/Slider
@onready var sfx_label: Label = $SettingsPanel/VBoxContainer/SFXVolume/ValueLabel
@onready var music_slider: HSlider = $SettingsPanel/VBoxContainer/MusicVolume/Slider
@onready var music_label: Label = $SettingsPanel/VBoxContainer/MusicVolume/ValueLabel
@onready var sensitivity_slider: HSlider = $SettingsPanel/VBoxContainer/MouseSensitivity/Slider
@onready var sensitivity_label: Label = $SettingsPanel/VBoxContainer/MouseSensitivity/ValueLabel

var is_paused: bool = false

func _ready() -> void:
	# Hide menus initially
	pause_panel.hide()
	settings_panel.hide()
	
	# Connect button signals
	if resume_button:
		resume_button.pressed.connect(_on_resume_pressed)
	if settings_button:
		settings_button.pressed.connect(_on_settings_pressed)
	if quit_button:
		quit_button.pressed.connect(_on_quit_pressed)
	if back_button:
		back_button.pressed.connect(_on_back_pressed)
	
	# Connect slider signals and initialize with saved values
	if master_slider:
		master_slider.value_changed.connect(_on_master_volume_changed)
		master_slider.value = 80
	if sfx_slider:
		sfx_slider.value_changed.connect(_on_sfx_volume_changed)
		# Load saved SFX volume (convert from 0-1 to 0-100)
		sfx_slider.value = SaveData.sound_volume * 100.0
	if music_slider:
		music_slider.value_changed.connect(_on_music_volume_changed)
		# Load saved music volume (convert from 0-1 to 0-100)
		music_slider.value = SaveData.music_volume * 100.0
	if sensitivity_slider:
		sensitivity_slider.value_changed.connect(_on_sensitivity_changed)
		sensitivity_slider.value = 50

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		toggle_pause()

func toggle_pause() -> void:
	is_paused = !is_paused
	
	if is_paused:
		pause_panel.show()
		settings_panel.hide()
		get_tree().paused = true
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	else:
		pause_panel.hide()
		settings_panel.hide()
		get_tree().paused = false
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _on_resume_pressed() -> void:
	toggle_pause()

func _on_settings_pressed() -> void:
	pause_panel.hide()
	settings_panel.show()

func _on_quit_pressed() -> void:
	get_tree().quit()

func _on_back_pressed() -> void:
	settings_panel.hide()
	pause_panel.show()

func _on_master_volume_changed(value: float) -> void:
	if master_label:
		master_label.text = str(int(value)) + "%"
	# Set actual audio bus volume
	var db = linear_to_db(value / 100.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), db)

func _on_sfx_volume_changed(value: float) -> void:
	if sfx_label:
		sfx_label.text = str(int(value)) + "%"
	# Update SFX volume via SoundManager
	SoundManager.set_sfx_volume(value)
	# Save to SaveData (convert from 0-100 to 0-1)
	SaveData.sound_volume = value / 100.0
	SaveData.save_game()

func _on_music_volume_changed(value: float) -> void:
	if music_label:
		music_label.text = str(int(value)) + "%"
	# Update music volume via SoundManager
	SoundManager.set_music_volume(value)
	# Save to SaveData (convert from 0-100 to 0-1)
	SaveData.music_volume = value / 100.0
	SaveData.save_game()

func _on_sensitivity_changed(value: float) -> void:
	if sensitivity_label:
		sensitivity_label.text = str(int(value)) + "%"
	
	# Update player sensitivity
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		var player = players[0]
		if player.has_method("set_camera_sensitivity"):
			player.camera_sensitivity = value / 10000.0  # Convert to appropriate range
