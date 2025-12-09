extends Node

# Note: This is an autoload, so it's globally accessible as SoundManager

# Sound types enum for better organization
enum SoundType {
	PUNCH,
	GET_WEAPON,
	DIE,
	FOOTSTEP,
	SHOOT
}

# Sound file paths
const SOUND_PATHS = {
	SoundType.PUNCH: "res://audio/punch.wav",
	SoundType.GET_WEAPON: "res://audio/get_weapon.wav",
	SoundType.DIE: "res://audio/die.mp3",
	SoundType.FOOTSTEP: "res://audio/footstep.wav",
	SoundType.SHOOT: "res://audio/shoot.wav"
}

# Pool of AudioStreamPlayer3D nodes for reuse
var audio_pool: Array[AudioStreamPlayer3D] = []
var pool_size: int = 20
var active_sounds: Dictionary = {}  # Track active sounds by source

# Background music
@onready var music_player: AudioStreamPlayer = $MusicPlayer
var bg_music_stream: AudioStream

func _ready():
	# Initialize audio pool
	for i in range(pool_size):
		var player = AudioStreamPlayer3D.new()
		player.name = "PooledAudioPlayer" + str(i)
		player.bus = "SFX"  # Use SFX bus for 3D sounds
		add_child(player)
		audio_pool.append(player)
	
	# Load background music
	bg_music_stream = load("res://audio/bg_music.mp3")
	if bg_music_stream:
		music_player.stream = bg_music_stream
	
	# Load saved volumes from SaveData (wait for it to be ready)
	await get_tree().process_frame
	if SaveData:
		# Convert from 0-1 range to 0-100 percentage for our set methods
		set_sfx_volume(SaveData.sound_volume * 100.0)
		set_music_volume(SaveData.music_volume * 100.0)



# Main function to play sounds
func play_sound(sound_type: SoundType, position: Vector3, pitch: float = 1.0, volume_db: float = 0.0, 
				loop: bool = false, source_node: Node = null) -> AudioStreamPlayer3D:
	var audio_player = _get_available_player()
	if not audio_player:
		push_warning("No available audio players in pool")
		return null
	
	# Load the sound
	var sound_path = SOUND_PATHS.get(sound_type, "")
	if sound_path == "":
		push_error("Invalid sound type: " + str(sound_type))
		return null
	
	var audio_stream = load(sound_path)
	if not audio_stream:
		push_error("Failed to load sound: " + sound_path)
		return null
	
	# Configure looping if it's a WAV file
	if audio_stream is AudioStreamWAV and loop:
		audio_stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		audio_stream.loop_begin = 0
		audio_stream.loop_end = audio_stream.get_length() * audio_stream.mix_rate
	
	# Configure the audio player
	audio_player.stream = audio_stream
	audio_player.pitch_scale = pitch
	audio_player.volume_db = volume_db
	audio_player.global_position = position
	
	# Set appropriate spatial settings based on sound type
	match sound_type:
		SoundType.PUNCH:
			audio_player.unit_size = 5.0
			audio_player.max_distance = 30.0
		SoundType.GET_WEAPON:
			audio_player.unit_size = 10.0
			audio_player.max_distance = 50.0
		SoundType.DIE:
			audio_player.unit_size = 15.0
			audio_player.max_distance = 100.0
		SoundType.FOOTSTEP:
			audio_player.unit_size = 3.0
			audio_player.max_distance = 20.0
		SoundType.SHOOT:
			audio_player.unit_size = 7.0
			audio_player.max_distance = 50.0
	
	audio_player.bus = "SFX"
	
	# Track active sound if source provided
	if source_node:
		if source_node in active_sounds:
			stop_sound_for_source(source_node)
		active_sounds[source_node] = audio_player
	
	# Play the sound
	audio_player.play()
	
	# If not looping, return to pool when finished
	if not loop and not audio_player.finished.is_connected(_on_sound_finished):
		audio_player.finished.connect(_on_sound_finished.bind(audio_player), CONNECT_ONE_SHOT)
	
	return audio_player


# Stop a specific sound for a source node
func stop_sound_for_source(source_node: Node):
	if source_node in active_sounds:
		var player = active_sounds[source_node]
		if player and is_instance_valid(player):
			player.stop()
			active_sounds.erase(source_node)


# Get sound player for a specific source
func get_sound_for_source(source_node: Node) -> AudioStreamPlayer3D:
	if source_node in active_sounds:
		return active_sounds[source_node]
	return null


# Update position of a playing sound (useful for engine sounds)
func update_sound_position(source_node: Node, position: Vector3):
	if source_node in active_sounds:
		var player = active_sounds[source_node]
		if player and is_instance_valid(player):
			player.global_position = position


# Update pitch of a playing sound (useful for engine sounds)
func update_sound_pitch(source_node: Node, pitch: float):
	if source_node in active_sounds:
		var player = active_sounds[source_node]
		if player and is_instance_valid(player):
			player.pitch_scale = pitch


# Update volume of a playing sound
func update_sound_volume(source_node: Node, volume_db: float):
	if source_node in active_sounds:
		var player = active_sounds[source_node]
		if player and is_instance_valid(player):
			player.volume_db = volume_db


# Check if a sound is playing for a source
func is_sound_playing(source_node: Node) -> bool:
	if source_node in active_sounds:
		var player = active_sounds[source_node]
		return player and is_instance_valid(player) and player.playing
	return false


# Get an available player from the pool
func _get_available_player() -> AudioStreamPlayer3D:
	for player in audio_pool:
		if not player.playing:
			# Reset player state
			player.pitch_scale = 1.0
			player.volume_db = 0.0
			
			# Disconnect any existing finished signals
			if player.finished.is_connected(_on_sound_finished):
				player.finished.disconnect(_on_sound_finished)
			
			return player
	
	# If no available player, create a new one (expand pool)
	var new_player = AudioStreamPlayer3D.new()
	new_player.name = "PooledAudioPlayer_Extra" + str(audio_pool.size())
	add_child(new_player)
	audio_pool.append(new_player)
	print("Expanded audio pool to ", audio_pool.size(), " players")
	return new_player


# Called when a non-looping sound finishes
func _on_sound_finished(player: AudioStreamPlayer3D):
	# Remove from active sounds
	for source in active_sounds:
		if active_sounds[source] == player:
			active_sounds.erase(source)
			break
	
	# Reset the player
	player.stop()
	player.stream = null


# Clean up sounds for a source that's being freed
func cleanup_source(source_node: Node):
	stop_sound_for_source(source_node)


# Background music control methods
func play_background_music():
	if music_player and bg_music_stream:
		bg_music_stream.loop=true
		music_player.play()
		print("Background music started")


func stop_background_music():
	if music_player:
		music_player.stop()
		print("Background music stopped")


func is_music_playing() -> bool:
	return music_player and music_player.playing


func set_music_volume(volume_percent: float):
	if music_player:
		var db = linear_to_db(volume_percent / 100.0)
		music_player.volume_db = db


func set_sfx_volume(volume_percent: float):
	"""Set SFX volume from 0-100 percent by adjusting the SFX bus"""
	var db = linear_to_db(volume_percent / 100.0)
