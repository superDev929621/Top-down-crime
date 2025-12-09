extends Control
class_name QuestSystem

# Quest UI references
@onready var quest_panel: Panel = $QuestPanel
@onready var quest_title: Label = $QuestPanel/VBoxContainer/QuestTitle
@onready var quest_description: Label = $QuestPanel/VBoxContainer/QuestDescription
@onready var quest_progress: Label = $QuestPanel/VBoxContainer/QuestProgress
@onready var quest_reward: Label = $QuestPanel/VBoxContainer/QuestReward

# Quest data
var quests: Array = []
var current_quest: Dictionary = {}
var quest_progress_count: int = 0
var player_funds: int = 0
var last_quest_type: String = ""  # Track last quest type to avoid repetition

# Signals
signal funds_changed(new_amount: int)
signal quest_completed(quest_data: Dictionary, reward: int)
signal quest_started(quest_data: Dictionary)

# Quest types
enum QuestType {
	KILL_ENEMIES,
	STEAL_CARS,
	MEET_FRIENDS
}

# References
var player: Node3D = null
var npc_spawner: Node3D = null
var car_spawner: Node3D = null
var hud: Control = null

# Car tracking
var car_timer: Timer = null
var car_driving_start_time: float = 0.0
var is_driving_stolen_car: bool = false

func _ready() -> void:
	# Load quests from JSON
	_load_quests()
	
	# Connect to game systems
	call_deferred("_setup_connections")
	
	# Start first quest
	call_deferred("_start_random_quest")

func _load_quests() -> void:
	var file = FileAccess.open("res://json/quests.json", FileAccess.READ)
	if file:
		var json_string = file.get_as_text()
		file.close()
		
		var json = JSON.new()
		var parse_result = json.parse(json_string)
		if parse_result == OK:
			var data = json.data
			if data.has("quests"):
				quests = data["quests"]
				print("Loaded ", quests.size(), " quests")
		else:
			push_error("Failed to parse quests.json")
	else:
		push_error("Failed to open quests.json")

func _setup_connections() -> void:
	# Find player
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		player = players[0]
		# Connect to player's car interaction
		if player.has_signal("entered_vehicle"):
			player.entered_vehicle.connect(_on_player_entered_vehicle)
		if player.has_signal("exited_vehicle"):
			player.exited_vehicle.connect(_on_player_exited_vehicle)
	
	# Find NPC spawner
	npc_spawner = get_tree().get_first_node_in_group("npc_spawner")
	
	# Find HUD
	hud = get_parent()
	
	# Create timer for car driving tracking
	car_timer = Timer.new()
	car_timer.wait_time = 1.0
	car_timer.timeout.connect(_check_car_driving_time)
	add_child(car_timer)

func _start_random_quest() -> void:
	if quests.is_empty():
		push_error("No quests available")
		return
	
	# Pick random quest, but make sure it's different from the last one
	var available_quests = []
	for quest in quests:
		if quest["type"] != last_quest_type or quests.size() == 1:
			available_quests.append(quest)
	
	# If all quests are the same type (edge case), use all quests
	if available_quests.is_empty():
		available_quests = quests
	
	# Pick random quest from available ones
	current_quest = available_quests[randi() % available_quests.size()].duplicate()
	quest_progress_count = 0
	last_quest_type = current_quest["type"]
	
	# If it's a meet_friends quest, ensure a friend is spawned
	if current_quest["type"] == "meet_friends" and npc_spawner:
		if npc_spawner.has_method("spawn_friend_for_quest"):
			npc_spawner.spawn_friend_for_quest()
	
	# Update UI
	_update_quest_display()
	
	# Show quest started message
	if hud and hud.has_method("show_message"):
		hud.show_message("New Quest: " + current_quest["title"], 3.0)
	
	quest_started.emit(current_quest)
	print("Started quest: ", current_quest["title"])

func _update_quest_display() -> void:
	if current_quest.is_empty():
		quest_panel.visible = false
		return
	
	quest_panel.visible = true
	quest_title.text = current_quest["title"]
	quest_description.text = current_quest["description"]
	quest_progress.text = "Progress: %d / %d" % [quest_progress_count, current_quest["amount"]]
	quest_reward.text = "Reward: $%d" % current_quest["reward"]

# Called from HUD when an enemy is killed
func on_enemy_killed() -> void:
	if current_quest.is_empty():
		return
	
	# Check if current quest is to kill enemies
	if current_quest["type"] == "kill_enemies":
		quest_progress_count += 1
		_update_quest_display()
		
		# Check if quest completed
		if quest_progress_count >= current_quest["amount"]:
			_complete_quest()
	
	print("Enemy killed. Progress: ", quest_progress_count, "/", current_quest.get("amount", 0))

# Called from HUD when a friend is met
func on_friend_met() -> void:
	if current_quest.is_empty():
		return
	
	# Check if current quest is to meet friends
	if current_quest["type"] == "meet_friends":
		quest_progress_count += 1
		_update_quest_display()
		
		# Check if quest completed
		if quest_progress_count >= current_quest["amount"]:
			_complete_quest()
	
	print("Friend met. Progress: ", quest_progress_count, "/", current_quest.get("amount", 0))

func _on_player_entered_vehicle(vehicle: Node3D) -> void:
	if current_quest.is_empty():
		return
	
	# Check if current quest is to steal cars
	if current_quest["type"] == "steal_cars":
		is_driving_stolen_car = true
		car_driving_start_time = Time.get_ticks_msec() / 1000.0
		car_timer.start()
		print("Started driving stolen car")

func _on_player_exited_vehicle(vehicle: Node3D) -> void:
	is_driving_stolen_car = false
	car_timer.stop()
	print("Exited vehicle")

func _check_car_driving_time() -> void:
	if not is_driving_stolen_car:
		return
	
	var current_time = Time.get_ticks_msec() / 1000.0
	var driving_duration = current_time - car_driving_start_time
	
	# Check if driven for 10 seconds
	if driving_duration >= 10.0:
		quest_progress_count += 1
		_update_quest_display()
		
		# Stop timer and reset
		is_driving_stolen_car = false
		car_timer.stop()
		
		# Check if quest completed
		if quest_progress_count >= current_quest["amount"]:
			_complete_quest()
		
		print("Car driven for 10 seconds. Progress: ", quest_progress_count, "/", current_quest.get("amount", 0))

func _complete_quest() -> void:
	if current_quest.is_empty():
		return
	
	# Award reward
	var reward = current_quest["reward"]
	player_funds += reward
	funds_changed.emit(player_funds)
	
	# Show completion message
	if hud and hud.has_method("show_message"):
		hud.show_message("Quest Complete! +$" + str(reward), 3.0)
	
	# Update HUD funds if it has the method
	if hud and hud.has_method("update_funds"):
		hud.update_funds(player_funds)
	
	quest_completed.emit(current_quest, reward)
	print("Quest completed: ", current_quest["title"], " Reward: $", reward)
	
	# Keep showing completed quest for 2 seconds
	await get_tree().create_timer(2.0).timeout
	
	# Clear quest display
	quest_panel.visible = false
	current_quest = {}
	
	# Wait another 2 seconds before starting new quest
	await get_tree().create_timer(2.0).timeout
	
	# Start new quest
	_start_random_quest()

func get_funds() -> int:
	return player_funds

func add_funds(amount: int) -> void:
	player_funds += amount
	funds_changed.emit(player_funds)
	if hud and hud.has_method("update_funds"):
		hud.update_funds(player_funds)

func spend_funds(amount: int) -> bool:
	if player_funds >= amount:
		player_funds -= amount
		funds_changed.emit(player_funds)
		if hud and hud.has_method("update_funds"):
			hud.update_funds(player_funds)
		return true
	return false
