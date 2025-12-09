extends Node3D

@onready var game_world = $Gameworld
@onready var start_menu = $UI/StartDialog
@onready var player = $Player/PlayerHuman
@onready var player_parent:Node3D=$Player
@onready var camera:Camera3D=$Player/Camera3D
@onready var setting_menu = $UI/SettingDialog
@onready var pause_menu = $UI/PauseMenu
@onready var Crosshair=$UI/Crosshair
@onready var GameOver=$UI/GameOver
@onready var Victory=$UI/Victory
@onready var GameUI=$UI/GameUI
@onready var ground=$Gameworld/Terrain/Ground
@onready var CharacterPanel=$UI/CharacterPanel
@onready var Loading=$UI/Loading
@export var target_position:Node3D
@export var start_position:Node3D
var current_difficulty_config: Dictionary
var is_game_paused: bool = false
var is_opened:bool=false
var current_score: int = 0
var score_needed_for_victory: int = 100
var enemies_killed: int = 0

func _ready():
	# Show start menu initially

	if is_instance_valid(start_menu):
		start_menu.visible = true
	if is_instance_valid(game_world):
		game_world.visible = false
	if is_instance_valid(setting_menu):
		setting_menu.visible = false
	if is_instance_valid(pause_menu):
		pause_menu.visible = false
	if is_instance_valid(Loading):
		Loading.visible=false
	if ground and ground.has_method("clear_stages"):
		ground.clear_stages()
	var enemy_spawner = get_node_or_null("Gameworld/enemy_spawner")
	if is_instance_valid(enemy_spawner):
		if enemy_spawner.has_method("set_active"):
			enemy_spawner.set_active(false)
	
	# Connect start menu signals
	if is_instance_valid(start_menu):
		if start_menu.has_signal("game_started"):
			start_menu.game_started.connect(start_game)
		if start_menu.has_signal("settings_opened"):
			start_menu.settings_opened.connect(open_settings)
		if start_menu.has_signal("game_quit"):
			start_menu.game_quit.connect(quit_game)
	if is_instance_valid(player):
		if player.has_signal("player_died"):
			player.player_died.connect(game_over)

	if is_instance_valid(Loading):
		if Loading.has_signal("loading_completed"):
			Loading.loading_completed.connect(end_loading)
			
	if is_instance_valid(setting_menu):
		if setting_menu.has_signal("difficulty_selected"):
			setting_menu.difficulty_selected.connect(_on_difficulty_selected)
	# Connect pause menu signals
	if is_instance_valid(pause_menu):
		if pause_menu.has_signal("resume_game"):
			pause_menu.resume_game.connect(resume_game)
		if pause_menu.has_signal("return_to_main_menu"):
			pause_menu.return_to_main_menu.connect(return_to_main_menu_from_pause)
		if pause_menu.has_signal("quit_game"):
			pause_menu.quit_game.connect(quit_game)
		pause_menu.process_mode = Node.PROCESS_MODE_ALWAYS

	if is_instance_valid(GameOver):
		if GameOver.has_signal("return_to_main_menu"):
			GameOver.return_to_main_menu.connect(return_to_main_menu_from_pause)
		if GameOver.has_signal("quit_game"):
			GameOver.quit_game.connect(quit_game)
		GameOver.process_mode = Node.PROCESS_MODE_ALWAYS
	if is_instance_valid(game_world):
		if game_world.has_signal("victory"):
			game_world.victory.connect(victory_UI)
	if is_instance_valid(Victory):
		if Victory.has_signal("return_to_main_menu"):
			Victory.return_to_main_menu.connect(return_to_main_menu_from_pause)
	if is_instance_valid(CharacterPanel):
		if CharacterPanel.has_signal("face_change_open"):
			CharacterPanel.face_change_open.connect(on_face_change)	
		CharacterPanel.process_mode = Node.PROCESS_MODE_ALWAYS	
	if is_instance_valid(Crosshair):
		Crosshair.visible=false	
	if is_instance_valid(GameUI):
		if GameUI.has_signal("open"):
			GameUI.open.connect(UI_Opened);
		if GameUI.has_signal("close"):
			GameUI.close.connect(UI_Closed);
		if GameUI.has_signal("close_window"):
			GameUI.close_window.connect(close_window);
	SoundManager.play_background_music()
	player.set_paused(true)


func on_face_change():
	if is_instance_valid(player) and player.has_method("disable_input"):
		player.disable_input()
		player.set_profile_edit(true)
	get_tree().paused=true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func return_base():
	if target_position:
		var global_position = target_position.global_position
		player_parent.global_position = global_position
		player.global_position=global_position
		player.set_paused(true)

func return_start_position():
	if start_position:
		var global_position = start_position.global_position
		player_parent.global_position = global_position
		player.global_position=global_position

func _process(delta: float) -> void:
	if current_score >= score_needed_for_victory:
		if player.get_money()>=10000:
			victory_UI()

func record_enemy_kill():
	enemies_killed += 1
	current_score += 1
	update_score_display()

func update_score_display():
	# If you have a score label in your GameUI, update it here
	if is_instance_valid(GameUI) and GameUI.has_method("update_score"):
		GameUI.update_score(current_score, score_needed_for_victory,10000)

# Add this function to get current score (useful for UI)
func get_current_score() -> int:
	return current_score

# Add this function to get enemies killed count
func get_enemies_killed() -> int:
	return enemies_killed

# Add this function to reset score (when starting new game)
func reset_score():
	current_score = 0
	enemies_killed = 0

func UI_Opened():
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	Crosshair.visible=false
	is_opened=true
	if camera and camera.has_method("has_equipment"):
		camera.has_equipment()

func UI_Closed():
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	Crosshair.visible=true
	is_opened=false
	if camera and camera.has_method("restore"):
		camera.restore()
	
func victory_UI():
	if is_instance_valid(Victory):
		Victory.visible = true
		
		# Pass score information to victory screen
		if Victory.has_method("set_final_score"):
			Victory.set_final_score(current_score, enemies_killed)
	
	# Hide other UI elements
	if is_instance_valid(Crosshair):
		Crosshair.visible = false
	if is_instance_valid(pause_menu):
		pause_menu.visible = false
	if is_instance_valid(GameUI):
		GameUI.visible = false

	get_tree().paused = true
	is_game_paused = true
	
	# Show mouse cursor
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	
func game_over():	
	# Show GameOver UI
	if is_instance_valid(GameOver):
		GameOver.visible = true
	if is_instance_valid(GameUI):
		GameUI.visible = false	
	# Hide other UI elements
	if is_instance_valid(Crosshair):
		Crosshair.visible = false
	if is_instance_valid(pause_menu):
		pause_menu.visible = false
	
	# Pause the game
	get_tree().paused = true
	is_game_paused = true
	
	# Show mouse cursor
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	

func _input(event):
	if event.is_action_pressed("ui_cancel"):
		if is_instance_valid(game_world) and game_world.visible and is_instance_valid(start_menu) and not start_menu.visible:
			toggle_pause()
func close_window():
	if is_instance_valid(game_world) and game_world.visible and is_instance_valid(start_menu) and not start_menu.visible:
		pause_game()

func toggle_pause():
	if is_opened:
		GameUI.close_menu()
		GameUI.set_shop(false)
		Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
		Crosshair.visible=true
		is_opened=false
		if camera and camera.has_method("restore"):
			camera.restore()
	else:
		if is_game_paused:
			resume_game()
		else:
			pause_game()

func pause_game():
	is_game_paused = true
	get_tree().paused = true
	if is_instance_valid(pause_menu):
		pause_menu.visible = true
	
	# Show mouse cursor
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	
	Crosshair.visible=false

func resume_game():
	is_game_paused = false
	get_tree().paused = false
	
	if is_instance_valid(pause_menu):
		pause_menu.visible = false
	
	# Hide mouse cursor for gameplay
	#Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	Crosshair.visible=true

func start_game():
	if ground and ground.has_method("spawn_stages"):
		ground.spawn_stages()
	reset_score()
	if current_difficulty_config.is_empty():
		current_difficulty_config = {
			"enemy_damage_multiplier": 0.4,
			"enemy_health_multiplier": 0.4,
			"recoil_multiplier": 1.0,
			"enemy_reaction_speed": 0.5,
			"permanent_gear_loss": false
		}
	
	# FIX: Clean up any existing enemies first
	var enemy_spawner = get_node_or_null("/root/Main/Gameworld/enemy_spawner")
	if is_instance_valid(enemy_spawner):
		if enemy_spawner.has_method("cleanup_zombies"):
			enemy_spawner.cleanup_zombies()
		if enemy_spawner.has_method("reset_spawner"):
			enemy_spawner.reset_spawner()
	
	# Hide start menu, show game world
	if is_instance_valid(start_menu):
		start_menu.visible = false
	if is_instance_valid(game_world):
		game_world.visible = true
	if is_instance_valid(setting_menu):
		setting_menu.visible = false
	if is_instance_valid(pause_menu):
		pause_menu.visible = false
	if is_instance_valid(GameOver):
		GameOver.visible = false	
	if is_instance_valid(Victory):
		Victory.visible = false	

	player.set_paused(false)	
	# Ensure game is not paused when starting
	get_tree().paused = false
	is_game_paused = false
	
	if is_instance_valid(player) and player.has_method("enable_input"):
		player.enable_input()
		player.is_open=false
	
	# Start the game loop
	if is_instance_valid(game_world) and game_world.has_method("start_game"):
		game_world.start_game()
		apply_difficulty_config()
	
	# FIX: Activate enemy spawner ONLY AFTER everything else is ready
	if is_instance_valid(enemy_spawner) and enemy_spawner.has_method("set_active"):
		enemy_spawner.set_active(true)
		
	if is_instance_valid(Loading):
		Loading.visible=true
		Loading.start_loading()
	await get_tree().create_timer(20).timeout
	Crosshair.visible = true
	update_score_display()
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	
func end_loading():
	if is_instance_valid(Loading):
		Loading.visible=false
		Loading.stop_loading()
		player.is_open=true
	if is_instance_valid(GameUI):
		GameUI.visible = true

func open_settings():
	if is_instance_valid(start_menu):
		start_menu.visible = false
	if is_instance_valid(setting_menu):
		setting_menu.visible = true
	if is_instance_valid(pause_menu):
		pause_menu.visible = false
	if is_instance_valid(GameUI):
		GameUI.visible = false

func _on_difficulty_selected(config: Dictionary):
	current_difficulty_config = config
	#return_to_main_menu_from_pause()
	if is_instance_valid(start_menu):
		start_menu.visible = true
	if is_instance_valid(setting_menu):
		setting_menu.visible = false
	if is_instance_valid(pause_menu):
		pause_menu.visible = false
	if is_instance_valid(GameUI):
		GameUI.visible = false
	if is_instance_valid(GameOver):
		GameOver.visible = false
	if is_instance_valid(Victory):
		Victory.visible = false
	player.set_paused(false)

func apply_difficulty_config():
	# Apply to enemy spawner
	var enemy_spawner = get_node_or_null("/root/Main/Gameworld/enemy_spawner")
	if is_instance_valid(enemy_spawner) and enemy_spawner.has_method("set_difficulty_multipliers"):
		enemy_spawner.set_difficulty_multipliers(
			current_difficulty_config["enemy_health_multiplier"],
			current_difficulty_config["enemy_damage_multiplier"],
			current_difficulty_config["enemy_reaction_speed"]
		)
	
	if is_instance_valid(player) and player.has_method("set_recoil_multiplier"):
		player.set_recoil_multiplier(current_difficulty_config["recoil_multiplier"])
	
	# Apply permanent gear loss setting to game loop
	if is_instance_valid(game_world) and game_world.has_method("set_permanent_gear_loss"):
		game_world.set_permanent_gear_loss(current_difficulty_config["permanent_gear_loss"])
	if is_instance_valid(GameUI) and GameUI.has_method("set_difficulty"):
		GameUI.set_difficulty(current_difficulty_config["enemy_health_multiplier"],current_difficulty_config["enemy_damage_multiplier"])
	#print("Applied difficulty config to game systems")

func return_to_main_menu_from_pause():
	# Resume game first to avoid issues with paused tree
	get_tree().paused = false
	#is_game_paused = false
	
	# Then return to main menu
	#return_to_main_menu()
	get_tree().reload_current_scene()

func return_to_main_menu():
	# Return to main menu
	if is_instance_valid(game_world):
		game_world.visible = false
	if is_instance_valid(start_menu):
		start_menu.visible = true
	if is_instance_valid(pause_menu):
		pause_menu.visible = false
	if is_instance_valid(setting_menu):
		setting_menu.visible = false
	if is_instance_valid(GameOver):
		GameOver.visible = false
	if is_instance_valid(Victory):
		Victory.visible = false
	if is_instance_valid(GameUI):
		GameUI.visible = false
	
	var enemy_spawner = get_node_or_null("Gameworld/enemy_spawner")
	if is_instance_valid(enemy_spawner):
		if enemy_spawner.has_method("set_active"):
			enemy_spawner.set_active(false)
		if enemy_spawner.has_method("reset_spawner"):
			enemy_spawner.reset_spawner()

	# Disable player input
	if is_instance_valid(player) and player.has_method("disable_input"):
		player.disable_input()
		player.set_paused(true)	
		return_start_position()
		if player.has_method("_init"):
			player._init()
	# Stop game world
	if is_instance_valid(game_world) and game_world.has_method("stop_game"):
		game_world.stop_game()
	if ground and ground.has_method("clear_stages"):
		ground.clear_stages()
	if is_instance_valid(GameUI) and GameUI.has_method("_init"):
		GameUI._init()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	
	Crosshair.visible=false

func quit_game():
	if CommonFunctions.is_mobile_web():
		get_tree().reload_current_scene()
	else:
		get_tree().quit()
