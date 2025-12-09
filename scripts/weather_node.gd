extends Node3D
@export var world_environment: WorldEnvironment
@export var directional_light: DirectionalLight3D
@export var rain_particles: GPUParticles3D
@export var rain_audio: AudioStreamPlayer3D

# Phase constants to match game.gd
enum Phase { DAY, NIGHT, DAWN}

# Updated Lighting configurations - DARKER dawn and NIGHT
var lighting_configs = {
	Phase.DAY: {"light_energy": 1.0, "light_color": Color(1, 1, 0.9), "fog_density": 0.0, "shadows_enabled": true},
	Phase.NIGHT: {"light_energy": 0.05, "light_color": Color(0.2, 0.2, 0.4), "fog_density": 0.1, "shadows_enabled": false},  # MUCH DARKER
	Phase.DAWN: {"light_energy": 0.15, "light_color": Color(0.3, 0.2, 0.2), "fog_density": 0.08, "shadows_enabled": false},  # DARKER dawn
}

# Weather types - only used during DAY phase
var weather_types = {
	"sunny": {"light_modifier": 1.0, "fog_modifier": 1.0, "rain_enabled": false},
	"cloudy": {"light_modifier": 0.6, "fog_modifier": 1.5, "rain_enabled": false},
	"rainy": {"light_modifier": 0.3, "fog_modifier": 2.0, "rain_enabled": true}
}

var current_phase: Phase = Phase.DAY
var current_weather: String = "sunny"
var is_raining: bool = false

# Variables to match game.gd structure
var current_day_phase: String = ""
var current_night_phase: String = ""
var current_dawn_phase: String = ""

func _ready():
	reset_weather()

func reset_weather() -> void:
	current_phase = Phase.DAY
	current_weather = "sunny"
	is_raining = false
	current_day_phase = ""
	current_night_phase = ""
	current_dawn_phase = ""
	_update_lighting()

func set_random_weather() -> void:
	if current_phase == Phase.DAY:
		var weather_options = ["sunny", "cloudy", "rainy"]
		var new_weather = weather_options[randi() % weather_options.size()]
		set_weather(new_weather)

func set_weather(weather_type: String) -> void:
	if weather_types.has(weather_type):
		current_weather = weather_type
		_update_lighting()

func stop_rain() -> void:
	if is_raining:
		is_raining = false
		_update_lighting()

# Progress-based lighting updates (called from game.gd _process)
func update_day_lighting(day_progress: float) -> void:
	#if current_phase == Phase.DAY:
		# Update phase tracking to match game.gd
		current_day_phase = _get_day_phase_from_progress(day_progress)
		
		# Bright day lighting progression
		var light_energy = lerp(0.8, 1.2, day_progress)  # Brighter during peak day
		var light_color = Color(1, lerp(0.9, 1.0, day_progress), lerp(0.7, 0.8, day_progress))
		
		if directional_light:
			directional_light.light_energy = light_energy * weather_types[current_weather]["light_modifier"]
			directional_light.light_color = light_color

func update_night_lighting(night_progress: float) -> void:
		var light_energy = lerp(0.05, 0.02, night_progress)  # Start dark, get even darker
		var light_color = Color(0.2,0.2,0.4)
		
		if directional_light:
			directional_light.light_energy = light_energy
			directional_light.light_color = light_color
		
		# Increase fog density for extra darkness effect
		if world_environment and world_environment.environment:
			var fog_density = 0.1
			world_environment.environment.fog_density = fog_density

func update_dawn_lighting(dawn_progress: float) -> void:
		current_dawn_phase = _get_dawn_phase_from_progress(dawn_progress)
		
		# DARK dawn that gradually gets brighter
		var light_energy = lerp(0.02, 0.15, dawn_progress)  # Start very dark
		var light_color = Color(0.3,0.2,0.2)
		
		if directional_light:
			directional_light.light_energy = light_energy
			directional_light.light_color = light_color
		
		# Reduce fog as dawn progresses
		if world_environment and world_environment.environment:
			var fog_density = 0.08
			world_environment.environment.fog_density = fog_density

# Phase change handler (called from game.gd _start_phase)
func update_phase(phase: Phase) -> void:
	current_phase = phase
	
	# Reset phase tracking (matches game.gd behavior)
	current_day_phase = ""
	current_night_phase = ""
	current_dawn_phase = ""
	
	# Stop rain during DAWN phase (matches game.gd logic)
	if phase == Phase.DAWN and is_raining:
		stop_rain()
	
	# Set random weather only during DAY phase start
	if phase == Phase.DAY:
		set_random_weather()
	else:
		_update_lighting()

func _update_lighting() -> void:
	var phase_config = lighting_configs[current_phase].duplicate()
	
	# Apply weather modifiers only during DAY phase
	if current_phase == Phase.DAY:
		var weather_config = weather_types[current_weather]
		phase_config["light_energy"] *= weather_config["light_modifier"]
		phase_config["fog_density"] *= weather_config["fog_modifier"]
		phase_config["rain_enabled"] = weather_config["rain_enabled"]
	else:
		# No rain during night/dawn phases
		phase_config["rain_enabled"] = false
	
	_apply_lighting(phase_config)
	_apply_fog(phase_config)
	_apply_rain(phase_config)

func _apply_lighting(config: Dictionary) -> void:
	if directional_light:
		directional_light.light_energy = config["light_energy"]
		directional_light.light_color = config["light_color"]
		directional_light.shadow_enabled = config["shadows_enabled"]

func _apply_fog(config: Dictionary) -> void:
	if world_environment and world_environment.environment:
		var env = world_environment.environment
		env.fog_enabled = config["fog_density"] > 0.0
		env.fog_density = config["fog_density"]
		env.fog_light_color = config["light_color"] * 0.5  # Darker fog
		env.fog_light_energy = config["light_energy"] * 0.3

func _apply_rain(config: Dictionary) -> void:
	var rain_enabled = config["rain_enabled"]
	is_raining = rain_enabled
	
	if rain_particles:
		rain_particles.visible = rain_enabled
		rain_particles.emitting = rain_enabled
	
	if rain_audio:
		if rain_enabled and not rain_audio.playing:
			rain_audio.play()
		elif not rain_enabled and rain_audio.playing:
			rain_audio.stop()

# Helper functions for phase tracking (to match game.gd structure)
func _get_day_phase_from_progress(progress: float) -> String:
	if progress < 0.25: return "morning"
	elif progress < 0.5: return "midday"
	elif progress < 0.75: return "afternoon"
	else: return "evening"

func _get_night_phase_from_progress(progress: float) -> String:
	if progress < 0.33: return "early_night"
	elif progress < 0.66: return "midnight"
	else: return "late_night"

func _get_dawn_phase_from_progress(progress: float) -> String:
	if progress < 0.33: return "early_dawn"
	elif progress < 0.66: return "sunrise"
	else: return "morning_glow"

# Simple direct control functions
func set_sunny() -> void:
	set_weather("sunny")

func set_cloudy() -> void:
	set_weather("cloudy")

func set_rainy() -> void:
	set_weather("rainy")
