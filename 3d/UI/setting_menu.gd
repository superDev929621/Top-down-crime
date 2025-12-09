extends CanvasLayer

@onready var DescriptionLabel=$Panel/VBoxContainer/DescriptionLabel

# Difficulty config data
var selected_difficulty: String = "balanced"
var difficulty_config: Dictionary = {
	"scavenge": {
		"enemy_damage_multiplier": 0.4,
		"enemy_health_multiplier": 0.4,
		"recoil_multiplier": 0.1,
		"enemy_reaction_speed": 0.5,
		"permanent_gear_loss": false
	},
	"relaxed": {
		"enemy_damage_multiplier": 0.6,
		"enemy_health_multiplier": 0.6,
		"recoil_multiplier": 0.3,
		"enemy_reaction_speed": 0.7,
		"permanent_gear_loss": false
	},
	"balanced": {
		"enemy_damage_multiplier": 0.8,
		"enemy_health_multiplier": 0.8,
		"recoil_multiplier": 1.0,
		"enemy_reaction_speed": 1.0,
		"permanent_gear_loss": false
	},
	"survival": {
		"enemy_damage_multiplier": 1.0,
		"enemy_health_multiplier": 1.0,
		"recoil_multiplier": 1.0,
		"enemy_reaction_speed": 1.2,
		"permanent_gear_loss": false
	},
	"extreme": {
		"enemy_damage_multiplier": 1.5,
		"enemy_health_multiplier": 1.0,
		"recoil_multiplier": 1.0,
		"enemy_reaction_speed": 1.5,
		"permanent_gear_loss": true
	}
}

signal difficulty_selected(difficulty_config: Dictionary)

func _ready():
	# Connect button signals (assuming you have back/apply buttons)
	var back_button = $Panel/HBoxContainer2/BackButton  # Adjust path
	var apply_button = $Panel/HBoxContainer2/ApplyButton  # Adjust path
	
	if back_button:
		back_button.pressed.connect(_on_back_button_pressed)
	if apply_button:
		apply_button.pressed.connect(_on_apply_button_pressed)

func _on_scanvenge_button_pressed() -> void:
	DescriptionLabel.text="For Player who prefer focusing on scavenging with minimal combat intensity
 - Enemies deal 40% DMG
 - Enemies have 40% HP
 - Very low recoil
 - Enemies react very slowly"
	selected_difficulty = "scavenge"


func _on_relaxed_button_pressed() -> void:
	DescriptionLabel.text="For Player who want some challenge but not too much pressure
 - Enemies deal 60% DMG
 - Enemies have 60% HP
 - lower recoil
 - Enemies react more slowly"
	selected_difficulty = "relaxed"

func _on_balanced_button_pressed() -> void:
	DescriptionLabel.text="Suitable for player with some experience in shooter and survival game
 - Enemies deal 80% DMG
 - Enemies have 80% HP
 "
	selected_difficulty = "balanced"


func _on_survival_button_pressed() -> void:
	DescriptionLabel.text="Suitable for players familar with this game.
 - Enemies deal 100% DMG
 - Enemies have 100% HP
 - Enemies reaction speedis lightly increased"
	selected_difficulty = "survival"

func _on_extreme_button_pressed() -> void:
	DescriptionLabel.text="Want to challenge the limits?
 - Enemies deal 150% DMG
 - Lost gear will be gone for good"
	selected_difficulty = "extreme"

func _on_back_button_pressed() -> void:
	# Emit signal with selected difficulty config and go back
	difficulty_selected.emit(difficulty_config[selected_difficulty])
	visible = false

func _on_apply_button_pressed() -> void:
	# Apply and start game with selected difficulty
	difficulty_selected.emit(difficulty_config[selected_difficulty])
	visible = false

func get_difficulty_config() -> Dictionary:
	return difficulty_config[selected_difficulty]
