extends Control
class_name CharacterCustomization

# UI references
@onready var character_viewport: SubViewport = $MarginContainer/HBoxContainer/LeftPanel/ViewportContainer/CharacterViewport
@onready var character_container: Node3D = $MarginContainer/HBoxContainer/LeftPanel/ViewportContainer/CharacterViewport/CharacterContainer
@onready var camera: Camera3D = $MarginContainer/HBoxContainer/LeftPanel/ViewportContainer/CharacterViewport/Camera3D
@onready var directional_light: DirectionalLight3D = $MarginContainer/HBoxContainer/LeftPanel/ViewportContainer/CharacterViewport/DirectionalLight3D

@onready var character_index_label: Label = $MarginContainer/HBoxContainer/RightPanel/VBoxContainer/CharacterSelection/IndexLabel
@onready var prev_button: Button = $MarginContainer/HBoxContainer/RightPanel/VBoxContainer/CharacterSelection/PrevButton
@onready var next_button: Button = $MarginContainer/HBoxContainer/RightPanel/VBoxContainer/CharacterSelection/NextButton

@onready var colors_container: VBoxContainer = $MarginContainer/HBoxContainer/RightPanel/VBoxContainer/ScrollContainer/ColorsContainer
@onready var cancel_button: Button = $MarginContainer/HBoxContainer/RightPanel/VBoxContainer/ButtonsPanel/CancelButton
@onready var confirm_button: Button = $MarginContainer/HBoxContainer/RightPanel/VBoxContainer/ButtonsPanel/ConfirmButton
@export var Crosshair:CanvasLayer
# Character data
var available_characters: Array[Dictionary] = []
var current_character_index: int = 0
var current_character_node: Character = null
var current_colors: Dictionary = {}
var color_pickers: Array[ColorPickerButton] = []

# Mouse rotation
var is_mouse_over_character: bool = false
var mouse_rotation_speed: float = 0.005
var character_rotation: float = 0.0

# Reference to the player
var player: CharacterBody3D = null


func _ready() -> void:
	# Pause the game
	get_tree().paused = true
	
	# Ensure mouse is visible
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	
	# Find the player
	player = get_tree().get_first_node_in_group("player")
	Crosshair=get_tree().get_first_node_in_group("crosshair")
	if not player or not Crosshair:
		push_error("CharacterCustomization: Player not found")
		return
	
	# Setup UI connections
	prev_button.pressed.connect(_on_prev_character)
	next_button.pressed.connect(_on_next_character)
	cancel_button.pressed.connect(_on_cancel)
	confirm_button.pressed.connect(_on_confirm)
	
	# Load available player characters
	_load_available_characters()
	
	if available_characters.is_empty():
		push_error("CharacterCustomization: No available characters found")
		return
	
	# Find current player character in the list
	_find_current_character()
	
	# Load first character
	_load_character(current_character_index)


func _load_available_characters() -> void:
	"""Load all characters that can be used as player (have equipment_position = standard)"""
	var characters_path := "res://characters/characters/"
	var directories := DirAccess.get_directories_at(characters_path)
	
	for dir_name in directories:
		if dir_name.begins_with("."):
			continue
		
		var char_json_path := characters_path + dir_name + "/character.json"
		if not FileAccess.file_exists(char_json_path):
			continue
		
		# Read character.json
		var file := FileAccess.open(char_json_path, FileAccess.READ)
		if not file:
			continue
		
		var json_text := file.get_as_text()
		file.close()
		
		var json := JSON.new()
		var error := json.parse(json_text)
		if error != OK:
			push_error("CharacterCustomization: Failed to parse " + char_json_path)
			continue
		
		var char_data := json.data as Dictionary
		if not char_data:
			continue
		
		# Only include characters with equipment_position = "standard"
		if char_data.get("equipment_position", "") == "standard":
			char_data["resource"] = dir_name
			available_characters.append(char_data)
	
	print("CharacterCustomization: Found %d available characters" % available_characters.size())


func _find_current_character() -> void:
	"""Find the index of the current player character"""
	if not player or not player.character_node:
		current_character_index = 0
		return
	
	# Get current character resource name from player
	var current_resource := ""
	if player.character_data and player.character_data.has("resource"):
		current_resource = player.character_data["resource"]
	
	# Find matching character in available list
	for i in range(available_characters.size()):
		if available_characters[i]["resource"] == current_resource:
			current_character_index = i
			return
	# Default to first character if not found
	current_character_index = 0


func _load_character(index: int) -> void:
	"""Load and display a character in the preview"""
	if index < 0 or index >= available_characters.size():
		return
	
	# Clear existing character
	if current_character_node:
		current_character_node.queue_free()
		current_character_node = null
	
	var char_data := available_characters[index]
	var char_name: String = char_data["resource"]
	var character_resource := "res://characters/characters/%s/%s.tscn" % [char_name, char_name]
	
	if not ResourceLoader.exists(character_resource):
		push_error("CharacterCustomization: Character resource not found: " + character_resource)
		return
	
	# Load and instantiate character
	current_character_node = load(character_resource).instantiate()
	current_character_node.player_controlled = false
	character_container.add_child(current_character_node)
	
	# Position and rotate character for preview
	current_character_node.position = Vector3.ZERO
	current_character_node.rotation.y = character_rotation
	
	# Get customize_colors from character.json
	var customize_colors: Array = char_data.get("customize_colors", [])
	
	# Load current colors from player if it's the same character
	if index == _find_player_character_index():
		if player.character_node:
			current_colors = player.character_node.get_surface_colors().duplicate()
	else:
		# Use default colors for new character
		_load_default_colors(char_name, customize_colors)
	
	# Apply colors to character
	if current_colors.size() > 0:
		current_character_node.set_surface_colors(current_colors)
	
	# Update UI
	_update_character_index_label()
	_create_color_pickers(customize_colors)


func _find_player_character_index() -> int:
	"""Find index of player's current character"""
	if not player or not player.character_data or not player.character_data.has("resource"):
		return -1
	
	var current_resource: String = player.character_data["resource"]
	for i in range(available_characters.size()):
		if available_characters[i]["resource"] == current_resource:
			return i
	return -1


func _load_default_colors(char_name: String, customize_colors: Array) -> void:
	"""Load default colors from characters.json"""
	var characters_json = CommonFunctions.get_json_dict("res://json/characters.json")
	if not characters_json or not characters_json.has("player"):
		_create_default_colors(customize_colors)
		return
	
	var player_chars: Array = characters_json["player"]
	for char_config in player_chars:
		if char_config.get("resource", "") == char_name:
			if char_config.has("colors"):
				current_colors.clear()
				for color_key in customize_colors:
					if char_config["colors"].has(color_key):
						current_colors[color_key] = Color(char_config["colors"][color_key])
					else:
						current_colors[color_key] = Color.WHITE
				return
	
	# Fallback to default colors
	_create_default_colors(customize_colors)


func _create_default_colors(customize_colors: Array) -> void:
	"""Create default white colors"""
	current_colors = {}
	for value in customize_colors:
		current_colors[value] = Color.WHITE


func _update_character_index_label() -> void:
	"""Update the character index display"""
	character_index_label.text = "%d" % (current_character_index + 1)


func _create_color_pickers(customize_colors: Array) -> void:
	"""Create color picker controls for each customizable color"""
	# Clear existing pickers
	for child in colors_container.get_children():
		child.queue_free()
	color_pickers.clear()
	
	# Create a picker for each color
	for i in range(customize_colors.size()):
		var color_name: String = customize_colors[i]
		
		# Create container for this color
		var hbox := HBoxContainer.new()
		colors_container.add_child(hbox)
		
		# Create label
		var label := Label.new()
		label.text = color_name.capitalize() + ":"
		label.custom_minimum_size.x = 100
		hbox.add_child(label)
		
		# Create color picker button
		var picker := ColorPickerButton.new()
		picker.custom_minimum_size = Vector2(100, 40)
		if i < current_colors.size():
			picker.color = current_colors.values()[i]
		else:
			picker.color = Color.WHITE
		picker.edit_alpha = false
		hbox.add_child(picker)
		
		# Connect to color changed signal
		var color_index := i
		picker.color_changed.connect(func(new_color: Color):
			_on_color_changed(color_index, new_color)
		)
		
		color_pickers.append(picker)


func _on_color_changed(color_index: int, new_color: Color) -> void:
	"""Handle color picker changes"""
	if color_index < current_colors.size():
		var key = current_colors.keys()[color_index]
		current_colors[key] = new_color
		
		# Apply to character immediately
		if current_character_node:
			current_character_node.set_surface_colors(current_colors)


func _on_prev_character() -> void:
	"""Navigate to previous character"""
	current_character_index -= 1
	if current_character_index < 0:
		current_character_index = available_characters.size() - 1
	_load_character(current_character_index)


func _on_next_character() -> void:
	"""Navigate to next character"""
	current_character_index += 1
	if current_character_index >= available_characters.size():
		current_character_index = 0
	_load_character(current_character_index)


func _on_cancel() -> void:
	"""Cancel customization and return to game"""
	# Unpause the game
	get_tree().paused = false
	# Restore mouse capture
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	Crosshair.visible=true
	queue_free()


func _on_confirm() -> void:
	"""Apply customization to player and return to game"""
	if not player or available_characters.is_empty():
		# Unpause the game
		get_tree().paused = false
		# Restore mouse capture
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		queue_free()
		return
	
	var selected_char_data := available_characters[current_character_index]
	var char_name: String = selected_char_data["resource"]
	var temp_current_weapon=-1
	var temp_current_cap=-1
	var temp_current_cloth=-1
	# Remove old character
	if player.character_node:
		temp_current_weapon=player.character_node.current_weapon
		temp_current_cap=player.character_node.current_cap
		temp_current_cloth=player.character_node.current_cloth
		player.character_node.queue_free()
	
	# Load new character
	var character_resource := "res://characters/characters/%s/%s.tscn" % [char_name, char_name]
	if ResourceLoader.exists(character_resource):
		player.character_node = load(character_resource).instantiate()
		player.character_node.player_controlled = true
		player.add_child(player.character_node)
		player.character_node.rotation_degrees.y = -180
		
		# Apply colors
		player.character_node.set_surface_colors(current_colors)
		
		# Update player character data
		player.character_data = {
			"resource": char_name,
			"colors": {}
		}
		
		# Store colors in character_data
		player.character_data["colors"] = current_colors
		player.character_node.set_cloth(temp_current_cloth)
		player.character_node.set_weapon(temp_current_weapon)
		player.character_node.set_cap(temp_current_cap)
		print("CharacterCustomization: Applied character %s with custom colors" % char_name)
	
	# Unpause the game
	get_tree().paused = false
	# Restore mouse capture
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	Crosshair.visible=true
	queue_free()


func _input(event: InputEvent) -> void:
	"""Handle mouse input for character rotation"""
	if event is InputEventMouseMotion:
		# Check if mouse is over the left panel (character area)
		var mouse_pos := get_viewport().get_mouse_position()
		var left_panel: PanelContainer = $MarginContainer/HBoxContainer/LeftPanel
		var left_rect := left_panel.get_global_rect()
		
		is_mouse_over_character = left_rect.has_point(mouse_pos)
		
		if is_mouse_over_character:
			# Rotate character based on mouse movement
			var motion := event as InputEventMouseMotion
			character_rotation -= motion.relative.x * mouse_rotation_speed
			
			if current_character_node:
				current_character_node.rotation.y = character_rotation


func _process(_delta: float) -> void:
	"""Update character rotation"""
	if current_character_node and is_mouse_over_character:
		Input.set_default_cursor_shape(Input.CURSOR_MOVE)
	else:
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
