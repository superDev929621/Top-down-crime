extends Node

# Consts are not saved
const SAVE_NAME := "user://crime_save.tres"

# Game configuration
var sound_volume: float = 0.8
var music_volume: float = 0.6
var buildings_seed: int = 134353434

# The following vars are not saved:
var save_needed := false


func _ready():
	# Try to load saved data
	load_game()


func _process(delta: float) -> void:
	if save_needed:
		save_game(true)
		save_needed = false


func save_game(actually_save: bool = false):
	if actually_save:
		save_needed = false
	else:
		save_needed = true # Flag to save it during _process to avoid back to back saves.
		return
	
	var save_dict = {
		"sound_volume": sound_volume,
		"music_volume": music_volume,
		"buildings_seed": buildings_seed
	}
	
	# Save to file
	var save_file = FileAccess.open(SAVE_NAME, FileAccess.WRITE)
	if save_file:
		var json_string = JSON.stringify(save_dict, "\t")
		save_file.store_string(json_string)
		save_file.close()
		print("Game saved successfully to " + SAVE_NAME)
	else:
		push_error("Failed to save game data")


func load_game():
	if not FileAccess.file_exists(SAVE_NAME):
		print("No save file found, using defaults")
		return
	
	var save_file = FileAccess.open(SAVE_NAME, FileAccess.READ)
	if not save_file:
		push_error("Failed to load game data")
		return
	
	var json_string = save_file.get_as_text()
	save_file.close()
	
	var json = JSON.new()
	var parse_result = json.parse(json_string)
	
	if parse_result != OK:
		push_error("Failed to parse save file: " + str(parse_result))
		return
	
	var save_dict = json.data
	
	# Load game configuration
	if save_dict.has("sound_volume"):
		sound_volume = save_dict.sound_volume
	
	if save_dict.has("music_volume"):
		music_volume = save_dict.music_volume
	
	if save_dict.has("buildings_seed"):
		buildings_seed = save_dict.buildings_seed
	
	print("Game loaded successfully from " + SAVE_NAME)
