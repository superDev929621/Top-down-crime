extends Node3D

@onready var viewport = $SubViewport
@onready var health_bar = $SubViewport/Control/HealthBar
@onready var armor_bar = $SubViewport/Control/ArmorBar  # New reference
@onready var health_bar_bg = $SubViewport/Control/HealthBarBg
@onready var armor_bar_bg = $SubViewport/Control/ArmorBarBg  # New reference
@onready var background = $SubViewport/Control/Background
@onready var health_text = $SubViewport/Control/HealthText

@export var max_health: float = 100.0
@export var current_health: float = 100.0
@export var max_armor: float = 100.0    # New armor variable
@export var current_armor: float = 0.0  # New armor variable

# Bar settings
@export var bar_width: int = 120
@export var bar_height: int = 16
@export var bar_spacing: int = 2  # Space between health and armor bars

func _ready():
	setup_health_bar()
	update_health_display()

func setup_health_bar():
	# Calculate total height needed for both bars and spacing
	var total_height = (bar_height * 2) + bar_spacing + 25
	
	# Viewport size - increased height to accommodate both bars
	viewport.size = Vector2i(bar_width + 20, total_height)
	
	# Background - increased height
	background.size = Vector2(bar_width + 4, (bar_height * 2) + bar_spacing + 4)
	background.position = Vector2(8, 5)
	background.color = Color(0, 0, 0, 0.7)
	
	# Health bar background
	health_bar_bg.size = Vector2(bar_width, bar_height)
	health_bar_bg.position = Vector2(10, 7)
	health_bar_bg.color = Color(0.3, 0.3, 0.3, 0.8)
	
	# Health bar
	health_bar.size = Vector2(bar_width, bar_height)
	health_bar.position = Vector2(10, 7)
	health_bar.color = Color.GREEN
	
	# Armor bar background - positioned below health bar
	armor_bar_bg.size = Vector2(bar_width, bar_height)
	armor_bar_bg.position = Vector2(10, 7 + bar_height + bar_spacing)
	armor_bar_bg.color = Color(0.3, 0.3, 0.3, 0.8)
	
	# Armor bar
	armor_bar.size = Vector2(bar_width, bar_height)
	armor_bar.position = Vector2(10, 7 + bar_height + bar_spacing)
	armor_bar.color = Color.BLUE
	
	# Health text - positioned below both bars
	health_text.position = Vector2(10, 7 + (bar_height * 2) + bar_spacing + 5)
	health_text.size = Vector2(bar_width, 15)
	health_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	health_text.add_theme_font_size_override("font_size", 12)

func update_health(new_health: float):
	current_health = clamp(new_health, 0, max_health)
	update_health_display()

func update_armor(new_armor: float):
	current_armor = clamp(new_armor, 0, max_armor)
	update_health_display()

func update_health_display():
	var health_percentage = current_health / max_health
	var armor_percentage = current_armor / max_armor
	
	# Update health bar width
	health_bar.size.x = bar_width * health_percentage
	
	# Update health bar color based on health
	if health_percentage > 0.6:
		health_bar.color = Color.GREEN
	elif health_percentage > 0.3:
		health_bar.color = Color.YELLOW
	else:
		health_bar.color = Color.RED
	
	# Update armor bar width
	armor_bar.size.x = bar_width * armor_percentage
	
	# Update armor bar color (you can add color variations for armor too)
	armor_bar.color = Color.ROYAL_BLUE
	
	# Update text to show both health and armor
	health_text.text = "HP: %d/%d  ARM: %d/%d" % [current_health, max_health, current_armor, max_armor]

func set_max_health(new_max_health: float):
	max_health = new_max_health
	current_health = min(current_health, max_health)
	update_health_display()

func set_max_armor(new_max_armor: float):
	max_armor = new_max_armor
	current_armor = min(current_armor, max_armor)
	update_health_display()

# Make health bar always face camera
func _process(_delta):
	var camera = get_viewport().get_camera_3d()
	if camera:
		look_at(camera.global_position, Vector3.UP)
