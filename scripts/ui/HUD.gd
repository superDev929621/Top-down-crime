extends Control

# UI element references
@onready var health_bar: ProgressBar = $HealthBar
@onready var health_label: Label = $HealthBar/HealthLabel
@onready var ammo_label: Label = $AmmoLabel
@onready var score_label: Label = $ScoreLabel
@onready var enemy_count_label: Label = $EnemyCountLabel

# Game state
var player: Node3D = null
var health_component: Health = null
var score: int = 0
var enemy_spawner: Node3D = null
var enemy_count: int = 0

func _ready() -> void:
	# Find player and connect to health
	call_deferred("_setup_player_connection")
	
	# Find enemy spawner
	call_deferred("_find_enemy_spawner")
	
	# Initialize UI
	update_score(0)
	update_enemy_count(0)
	update_ammo(30, 120)

func _setup_player_connection() -> void:
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		player = players[0]
		if player.has_node("Health"):
			health_component = player.get_node("Health")
			health_component.health_changed.connect(_on_health_changed)
			# Initialize health display
			_on_health_changed(health_component.current_health, health_component.current_health)

func _find_enemy_spawner() -> void:
	enemy_spawner = get_tree().get_first_node_in_group("enemy_spawner")
	if enemy_spawner:
		# Connect to enemy spawner signals
		if not enemy_spawner.is_connected("enemy_spawned", _on_enemy_spawned):
			enemy_spawner.enemy_spawned.connect(_on_enemy_spawned)
		if not enemy_spawner.is_connected("enemy_died", _on_enemy_died):
			enemy_spawner.enemy_died.connect(_on_enemy_died)
		
		# Initialize enemy count
		if enemy_spawner.has_method("get_enemy_count"):
			enemy_count = enemy_spawner.get_enemy_count()
			update_enemy_count(enemy_count)

func _process(_delta: float) -> void:
	# Update enemy count from spawner if available
	if enemy_spawner and enemy_spawner.has_method("get_enemy_count"):
		var current_count = enemy_spawner.get_enemy_count()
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

func _on_enemy_spawned(enemy: Node3D) -> void:
	# Update enemy count when a new enemy spawns
	enemy_count += 1
	update_enemy_count(enemy_count)

func _on_enemy_died(enemy: Node3D) -> void:
	# Update enemy count and add score when an enemy dies
	enemy_count -= 1
	update_enemy_count(enemy_count)
	
	# Add 10 points for killing an enemy
	add_score(10)
	
	# Optional: Show a message
	show_message("+10 points!", 1.0)

func show_message(text: String, duration: float = 2.0) -> void:
	# Create temporary message label
	var message = Label.new()
	message.text = text
	message.add_theme_font_size_override("font_size", 24)
	message.modulate = Color.WHITE
	message.position = Vector2(get_viewport().size.x / 2 - 100, 100)
	add_child(message)
	
	# Fade out and remove
	var tween = create_tween()
	tween.tween_interval(duration)
	tween.tween_property(message, "modulate:a", 0.0, 0.5)
	tween.tween_callback(message.queue_free)
