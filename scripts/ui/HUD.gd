extends Control

# UI element references
@onready var health_bar: ProgressBar = $HealthBar
@onready var health_label: Label = $HealthBar/HealthLabel
@onready var ammo_label: Label = $AmmoLabel
@onready var score_label: Label = $ScoreLabel
@onready var enemy_count_label: Label = $EnemyCountLabel
@onready var funds_label: Label = $FundsLabel
@onready var quest_system: QuestSystem = $QuestSystem
@onready var death_popup: CanvasLayer = $DeathPopup
@onready var death_panel: Panel = $DeathPopup/DeathPanel
@onready var restart_button: Button = $DeathPopup/DeathPanel/RestartButton
@onready var settings_button: Button = $ActionButtons/VBoxContainer/SettingsButton
@onready var fire_button: Button = $ActionButtons/VBoxContainer/FireButton
@onready var punch_button: Button = $ActionButtons/VBoxContainer/PunchButton
@onready var jump_button: Button = $ActionButtons/VBoxContainer/JumpButton
@onready var interact_button: Button = $ActionButtons/VBoxContainer/InteractButton

# Game state
var player: Node3D = null
var health_component: Health = null
var score: int = 0
var npc_spawner: Node3D = null
var enemy_count: int = 0
var friends_met: int = 0

# Track which tap indices are currently pressing each button
var active_fire_touches: Dictionary = {}

# Message tracking
var active_messages: Array = []


func _ready() -> void:
	# Add to HUD group for easy finding
	add_to_group("hud")
	
	# Find player and connect to health
	call_deferred("_setup_player_connection")
	
	# Find NPC spawner
	call_deferred("_find_npc_spawner")
	
	# Initialize UI
	update_score(0)
	update_enemy_count(0)
	update_ammo(30, 120)
	update_funds(0)
	
	# Connect restart button
	if restart_button:
		restart_button.pressed.connect(_on_restart_button_pressed)
	
	# Connect action buttons
	if settings_button:
		settings_button.pressed.connect(func(): _simulate_action_press("pause"))
	
	if fire_button:
		fire_button.button_down.connect(func(): if player: player.fire_button_pressed = true)
		fire_button.button_up.connect(func(): if player: player.fire_button_pressed = false)
	
	if punch_button:
		punch_button.pressed.connect(func(): _simulate_action_press("melee"))
	
	if jump_button:
		jump_button.pressed.connect(func(): _simulate_action_press("jump"))
	
	if interact_button:
		interact_button.pressed.connect(func(): _simulate_action_press("interact"))


func _input(event: InputEvent):
	# Handle multi-touch input for buttons (tap indices other than 0)
	if event is InputEventScreenTouch:
		# Skip tap index 0 as it's already handled by mouse emulation
		if event.index == 0:
			return
		
		var touch_index = event.index
		var touch_pos = event.position
		
		# Handle touch press
		if event.pressed:
			# Check if touch is within Settings button
			if settings_button and settings_button.visible:
				var button_rect = _get_button_global_rect(settings_button)
				if button_rect.has_point(touch_pos):
					_simulate_action_press("pause")
					return
			
			# Check if touch is within Fire button
			if fire_button and fire_button.visible:
				var button_rect = _get_button_global_rect(fire_button)
				if button_rect.has_point(touch_pos):
					active_fire_touches[touch_index] = true
					if player:
						player.fire_button_pressed = true
					return
			
			# Check if touch is within Punch button
			if punch_button and punch_button.visible:
				var button_rect = _get_button_global_rect(punch_button)
				if button_rect.has_point(touch_pos):
					_simulate_action_press("melee")
					return
			
			# Check if touch is within Jump button
			if jump_button and jump_button.visible:
				var button_rect = _get_button_global_rect(jump_button)
				if button_rect.has_point(touch_pos):
					_simulate_action_press("jump")
					return
			
			# Check if touch is within Interact button
			if interact_button and interact_button.visible:
				var button_rect = _get_button_global_rect(interact_button)
				if button_rect.has_point(touch_pos):
					_simulate_action_press("interact")
					return
		
		# Handle touch release or cancel
		elif not event.pressed:
			# Check if this touch was pressing Fire button
			if active_fire_touches.has(touch_index):
				active_fire_touches.erase(touch_index)
				# Only trigger release if no other touches are still pressing the fire button
				if active_fire_touches.is_empty():
					if player:
						player.fire_button_pressed = false


func _get_button_global_rect(button: Button) -> Rect2:
	# Get button's global rectangle for touch detection
	var global_pos = button.get_global_rect().position
	var size = button.get_global_rect().size
	return Rect2(global_pos, size)


func _setup_player_connection() -> void:
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		player = players[0]
		if player.has_node("Health"):
			health_component = player.get_node("Health")
			health_component.health_changed.connect(_on_health_changed)
			# Connect to died signal to show death popup
			if not health_component.is_connected("died", _on_player_died):
				health_component.died.connect(_on_player_died)
			# Initialize health display
			_on_health_changed(health_component.current_health, health_component.current_health)


func _find_npc_spawner() -> void:
	npc_spawner = get_tree().get_first_node_in_group("npc_spawner")
	if npc_spawner:
		# Connect to NPC spawner signals
		if not npc_spawner.is_connected("npc_spawned", _on_npc_spawned):
			npc_spawner.npc_spawned.connect(_on_npc_spawned)
		if not npc_spawner.is_connected("npc_died", _on_npc_died):
			npc_spawner.npc_died.connect(_on_npc_died)
		
		# Initialize enemy count
		if npc_spawner.has_method("get_enemy_count"):
			enemy_count = npc_spawner.get_enemy_count()
			update_enemy_count(enemy_count)


func _process(_delta: float) -> void:
	# Update enemy count from spawner if available
	if npc_spawner and npc_spawner.has_method("get_enemy_count"):
		var current_count = npc_spawner.get_enemy_count()
		if current_count != enemy_count:
			enemy_count = current_count
			update_enemy_count(enemy_count)


func _on_health_changed(old_value: float, new_value: float) -> void:
	if health_component:
		var percentage = health_component.get_health_percentage() * 100
		health_bar.value = percentage
		health_label.text = str(int(new_value)) + " / " + str(int(health_component.max_health))
		
		# Change color based on health
		if percentage > 60:
			health_bar.modulate = Color.GREEN
		elif percentage > 30:
			health_bar.modulate = Color.YELLOW
		else:
			health_bar.modulate = Color.RED


func update_score(value: int) -> void:
	score = value
	score_label.text = "Score: " + str(score)


func add_score(amount: int) -> void:
	update_score(score + amount)


func update_ammo(current: int, reserve: int) -> void:
	ammo_label.text = "Ammo: " + str(current) + " / " + str(reserve)


func update_enemy_count(count: int) -> void:
	enemy_count = count
	if enemy_count_label:
		enemy_count_label.text = "Enemies: " + str(count)


func _on_npc_spawned(npc: Node3D, npc_type: int) -> void:
	# Update count based on NPC type
	if npc_type == 0:  # NPCType.ENEMY
		enemy_count += 1
		update_enemy_count(enemy_count)


func _on_npc_died(npc: Node3D, npc_type: int) -> void:
	# Update count and score based on NPC type
	if npc_type == 0:  # NPCType.ENEMY
		enemy_count -= 1
		update_enemy_count(enemy_count)
		
		# Add 10 points for killing an enemy
		add_score(10)
		
		# Optional: Show a message
		show_message("+10 points!", 1.0)
		
		# Notify quest system about enemy kill
		if quest_system and quest_system.has_method("on_enemy_killed"):
			quest_system.on_enemy_killed()


func show_message(text: String, duration: float = 2.0) -> void:
	# Create temporary message label
	var message = Label.new()
	message.text = text
	message.add_theme_font_size_override("font_size", 24)
	message.modulate = Color.WHITE
	
	# Calculate vertical position based on existing messages
	var y_offset = 100
	for existing_msg in active_messages:
		if is_instance_valid(existing_msg):
			y_offset += 35  # Space between messages
		else:
			# Remove invalid messages from tracking
			active_messages.erase(existing_msg)
	
	message.position = Vector2(get_viewport().size.x / 2 - 100, y_offset)
	add_child(message)
	
	# Track this message
	active_messages.append(message)
	
	# Fade out and remove
	var tween = create_tween()
	tween.tween_interval(duration)
	tween.tween_property(message, "modulate:a", 0.0, 0.5)
	tween.tween_callback(func(): 
		active_messages.erase(message)
		message.queue_free()
	)


func update_funds(amount: int) -> void:
	if funds_label:
		funds_label.text = "Funds: $" + str(amount)


func on_friend_met() -> void:
	# Called when player successfully interacts with a friend
	friends_met += 1
	show_message("Friend met! (" + str(friends_met) + " total)", 2.0)
	
	# Notify quest system
	if quest_system and quest_system.has_method("on_friend_met"):
		quest_system.on_friend_met()


func _on_player_died() -> void:
	# Show the death popup
	if death_popup:
		death_popup.visible = true
		# Pause the game but keep UI active
		get_tree().paused = true
		# Make sure the death popup can still process
		death_popup.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
		# Make mouse visible so player can click restart button
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _on_restart_button_pressed() -> void:
	# Unpause the game first
	get_tree().paused = false
	
	# Hide the death popup
	if death_popup:
		death_popup.visible = false
	
	# Capture mouse for gameplay
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	
	# Reset the game
	_reset_game_state()


func _reset_game_state() -> void:
	# Get the main scene
	var main_scene = get_tree().current_scene
	
	# 1. Destroy all NPCs
	var npc_spawner_node = get_tree().get_first_node_in_group("npc_spawner")
	if npc_spawner_node and npc_spawner_node.has_method("clear_all_npcs"):
		npc_spawner_node.clear_all_npcs()
	else:
		# Manual cleanup if the method doesn't exist
		var npcs = get_tree().get_nodes_in_group("enemies")
		for npc in npcs:
			if is_instance_valid(npc):
				npc.queue_free()
		var friends = get_tree().get_nodes_in_group("friends")
		for friend in friends:
			if is_instance_valid(friend):
				friend.queue_free()
	
	# 2. Reset funds and score
	update_funds(0)
	update_score(0)
	friends_met = 0
	enemy_count = 0
	update_enemy_count(0)
	
	# 3. Respawn the player
	var player_scene = preload("res://scenes/Player.tscn")
	
	# Remove old player if it exists
	if is_instance_valid(player):
		player.queue_free()
		player = null
		health_component = null
	
	# Create new player
	var new_player = player_scene.instantiate()
	new_player.name = "Player"
	main_scene.add_child(new_player)
	new_player.global_position = Vector3(9, 1, 0)  # Original spawn position
	
	# Wait a frame then reconnect to the new player
	await get_tree().process_frame
	_setup_player_connection()
	
	# Reset quest system if it exists
	if quest_system and quest_system.has_method("reset_quests"):
		quest_system.reset_quests()


# Helper functions for button actions
func _simulate_action(action_name: String, pressed: bool) -> void:
	# Create an input event for the action
	var event = InputEventAction.new()
	event.action = action_name
	event.pressed = pressed
	Input.parse_input_event(event)


func _simulate_action_press(action_name: String) -> void:
	# Simulate a press and release for single-press actions
	_simulate_action(action_name, true)
	await get_tree().process_frame
	_simulate_action(action_name, false)
