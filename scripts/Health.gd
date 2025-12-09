class_name Health
extends Node

signal health_changed(old_value: float, new_value: float)
signal damage_taken(amount: float)
signal healed(amount: float)
signal died()

@export var max_health: float = 100.0
@export var current_health: float = 100.0

var is_dead: bool = false

func _ready() -> void:
	current_health = max_health

func apply_damage(amount: float) -> void:
	if is_dead:
		return
	
	var old_health = current_health
	current_health = max(0, current_health - amount)
	
	damage_taken.emit(amount)
	health_changed.emit(old_health, current_health)
	
	if current_health <= 0 and not is_dead:
		is_dead = true
		died.emit()

func heal(amount: float) -> void:
	if is_dead:
		return
	
	var old_health = current_health
	current_health = min(max_health, current_health + amount)
	
	healed.emit(amount)
	health_changed.emit(old_health, current_health)

func reset() -> void:
	is_dead = false
	current_health = max_health
	health_changed.emit(0, current_health)

func get_health_percentage() -> float:
	return current_health / max_health
