extends Node3D
enum Phase { DAY, NIGHT, DAWN, GAME_OVER }
const DAY_DURATION := 180.0
const NIGHT_DURATION := 150.0
const DAWN_DURATION := 10.0

@export var weather_system: Node
@export var tool_spawner: Node
@export var enemy_spawner: Node
@export var ground: Node3D

var current_phase: Phase = Phase.DAY
var night_count := 1
var phase_timer := 0.0
var is_player_alive := true
var game_running: bool = false
var game_over_displayed := false
var nights_survived := 0

func _ready() -> void:
	add_to_group("main")
	add_to_group("game_controller")
	start_game()

func start_game():
	visible = true
	game_running = true
	is_player_alive = true
	night_count = 1
	nights_survived = 0
	game_over_displayed = false
	
	if tool_spawner and tool_spawner.has_method("spawn_daily_tools"):
		await get_tree().create_timer(0.5).timeout
		tool_spawner.spawn_daily_tools()
	_start_phase(Phase.DAY)

func _reset_player_state():
	var player = get_tree().get_first_node_in_group("player")
	if player:
		if player.has_method("set_alive_state"):
			player.set_alive_state(true)
		player.global_position = Vector3.ZERO
		player.rotation = Vector3.ZERO
		var camera_pivot = player.get_node("CameraPivot")
		if camera_pivot:
			camera_pivot.rotation = Vector3.ZERO

func on_player_died():
	if game_over_displayed:
		return
	game_over_displayed = true
	is_player_alive = false
	nights_survived = night_count
	_stop_all_gameplay()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _stop_all_gameplay():
	if enemy_spawner and enemy_spawner.has_method("set_active"):
		enemy_spawner.set_active(false)
	var player = get_tree().get_first_node_in_group("player")
	if player and player.has_method("set_alive_state"):
		player.set_alive_state(false)

func stop_game():
	game_running = false
	visible = false
	if enemy_spawner and enemy_spawner.has_method("set_active"):
		enemy_spawner.set_active(false)

func _reset_game_state():
	current_phase = Phase.DAY
	phase_timer = 0.0
	night_count = 1
	nights_survived = 0
	game_over_displayed = false
	game_running = false
	is_player_alive = true
	
	if enemy_spawner and enemy_spawner.has_method("set_active"):
		enemy_spawner.set_active(false)
	
	if tool_spawner and tool_spawner.has_method("cleanup_tools"):
		tool_spawner.cleanup_tools()
	if tool_spawner and tool_spawner.has_method("reset_daily_spawn"):
		tool_spawner.reset_daily_spawn()
	if weather_system and weather_system.has_method("reset_weather"):
		weather_system.reset_weather()
	_reset_player_state()

func _process(delta: float) -> void:
	if not game_running:
		return
	if current_phase in [Phase.DAY, Phase.NIGHT, Phase.DAWN]:
		phase_timer -= delta
		if current_phase == Phase.DAY:
			_update_day_lighting()
		elif current_phase == Phase.NIGHT:
			_update_night_lighting()
		elif current_phase == Phase.DAWN:
			_update_dawn_lighting()
		if phase_timer <= 0:
			_advance_phase()

func _update_day_lighting() -> void:
	if weather_system and weather_system.has_method("update_day_lighting"):
		var day_progress = 1.0 - (phase_timer / DAY_DURATION)
		weather_system.update_day_lighting(day_progress)

func _update_night_lighting() -> void:
	if weather_system and weather_system.has_method("update_night_lighting"):
		var night_progress = 1.0 - (phase_timer / NIGHT_DURATION)
		weather_system.update_night_lighting(night_progress)

func _update_dawn_lighting() -> void:
	if weather_system and weather_system.has_method("update_dawn_lighting"):
		var dawn_progress = 1.0 - (phase_timer / DAWN_DURATION)
		weather_system.update_dawn_lighting(dawn_progress)

func _advance_phase() -> void:
	match current_phase:
		Phase.DAY:
			_start_phase(Phase.NIGHT)
		Phase.NIGHT:
			_start_phase(Phase.DAWN)			
		Phase.DAWN:
			night_count += 1
			_start_phase(Phase.DAY)
			if tool_spawner and tool_spawner.has_method("spawn_daily_tools"):
				tool_spawner.spawn_daily_tools()

func get_night_count() -> int:
	return night_count

func _start_phase(phase: Phase) -> void:
	current_phase = phase
	if phase == Phase.DAWN and tool_spawner and tool_spawner.has_method("reset_daily_spawn"):
		tool_spawner.reset_daily_spawn()
	
	_update_weather_for_phase(phase)
	
	match phase:
		Phase.DAY:
			phase_timer = DAY_DURATION
			if ground and ground.has_method("turn_off_light"):
				ground.turn_off_light() 
		Phase.NIGHT:
			phase_timer = NIGHT_DURATION
			if ground and ground.has_method("turn_on_light"):
				ground.turn_on_light() 
		Phase.DAWN:
			phase_timer = DAWN_DURATION

func _update_weather_for_phase(phase: Phase) -> void:
	if not weather_system:
		return
	if phase == Phase.DAY and weather_system.has_method("set_random_weather"):
		weather_system.set_random_weather()

func get_current_phase():
	return current_phase

func record_enemy_kill():
	pass

func record_tool_collected():
	pass

func record_damage_taken(damage: float):
	pass

func record_power_used(power: float):
	pass
