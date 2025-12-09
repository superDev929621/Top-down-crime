extends Control

@export var player_icon: Texture2D
@export var enemy_icon: Texture2D
@export var collectible_icon: Texture2D
@export var locked_collectible_icon: Texture2D
@export var map_size: Vector2 = Vector2(200, 200)
@export var map_margin: Vector2 = Vector2(10, 10)

# Manual map area configuration - set these in the inspector
@export var map_world_center: Vector3 = Vector3(0, 0, 0)  # Center of your 500x500 area
@export var map_world_size: Vector2 = Vector2(600, 600)   # Size of your play area

var player: CharacterBody3D
var enemies: Array[Node] = []
var collectibles: Array[Node] = []
var map_rect: Rect2

func _ready():
	custom_minimum_size = map_size
	size = map_size
	map_rect = Rect2(map_margin, map_size - map_margin * 2)
	
	player = get_tree().get_first_node_in_group("player")
	
	# Create default icons if none provided
	if not player_icon:
		player_icon = create_circle_texture(Color.GREEN, 8)
	if not enemy_icon:
		enemy_icon = create_circle_texture(Color.RED, 6)
	if not collectible_icon:
		collectible_icon = create_circle_texture(Color.YELLOW, 4)
	
	if not locked_collectible_icon:
		locked_collectible_icon=create_circle_texture(Color.SIENNA, 4)

func _process(_delta):
	update_minimap()

func update_minimap():
	if not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player")
		return
	
	enemies = get_tree().get_nodes_in_group("enemy")
	collectibles = get_tree().get_nodes_in_group("collects")
	queue_redraw()

func _draw():
	# Draw background
	draw_map_background()
	
	# Draw collectibles first (underneath)
	draw_collectibles()
	
	# Draw enemies
	draw_enemies()
	
	# Draw player last (on top)
	draw_player()

func draw_map_background():
	# Draw black background
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	
	# Draw map area boundary
	draw_rect(map_rect, Color(0.2, 0.2, 0.2, 0.9), true)
	
	# Draw border around minimap
	draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE, false, 2.0)
	
	# Draw center cross for reference
	var center = map_rect.position + map_rect.size / 2
	var cross_color = Color(0.5, 0.5, 0.5, 0.8)
	draw_line(Vector2(center.x, map_rect.position.y), 
			 Vector2(center.x, map_rect.position.y + map_rect.size.y), 
			 cross_color, 1.0)
	draw_line(Vector2(map_rect.position.x, center.y), 
			 Vector2(map_rect.position.x + map_rect.size.x, center.y), 
			 cross_color, 1.0)

func draw_player():
	if is_instance_valid(player):
		var player_pos = world_to_minimap(player.global_position)
		if is_position_in_map(player_pos):
			draw_texture(player_icon, player_pos - player_icon.get_size() / 2)
			
			# Draw player direction indicator
			var direction = Vector2(-sin(player.rotation.y), -cos(player.rotation.y)) * 12
			draw_line(player_pos, player_pos-direction, Color.GREEN, 2.0)

func draw_enemies():
	for enemy in enemies:
		if is_instance_valid(enemy):
			# Safe check for enemy death status
			var enemy_is_dead = false
			if enemy.has_method("has_dead"):
				enemy_is_dead = enemy.has_dead()
				if not enemy_is_dead:
					var enemy_pos = world_to_minimap(enemy.global_position)
					if is_position_in_map(enemy_pos):
						draw_texture(enemy_icon, enemy_pos - enemy_icon.get_size() / 2)
						var direction = Vector2(-sin(enemy.rotation.y), -cos(enemy.rotation.y)) * 12
						draw_line(enemy_pos, enemy_pos+direction, Color.RED, 2.0)

func draw_collectibles():
	for collectible in collectibles:
		if is_instance_valid(collectible):
			var collectible_pos = world_to_minimap(collectible.global_position)
			if is_position_in_map(collectible_pos):
				if collectible.islock:
					draw_texture(locked_collectible_icon, collectible_pos - collectible_icon.get_size() / 2)
				else:
					draw_texture(collectible_icon, collectible_pos - collectible_icon.get_size() / 2)

func world_to_minimap(world_pos: Vector3) -> Vector2:
	# Convert world position to minimap position relative to the defined area
	var world_x = world_pos.x - map_world_center.x
	var world_z = world_pos.z - map_world_center.z
	
	# Normalize to -1 to 1 range based on map_world_size
	var normalized_x = world_x / (map_world_size.x / 2)
	var normalized_z = world_z / (map_world_size.y / 2)
	
	# Convert to minimap coordinates
	var map_center = Vector2(map_rect.size.x / 2, map_rect.size.y / 2)
	var minimap_x = map_center.x + (normalized_x * map_center.x)
	var minimap_y = map_center.y + (normalized_z * map_center.y)
	
	return Vector2(minimap_x, minimap_y) + map_rect.position

func is_position_in_map(minimap_pos: Vector2) -> bool:
	# Check if the position is within the map boundaries
	return (minimap_pos.x >= map_rect.position.x and 
			minimap_pos.x <= map_rect.position.x + map_rect.size.x and
			minimap_pos.y >= map_rect.position.y and 
			minimap_pos.y <= map_rect.position.y + map_rect.size.y)

func create_circle_texture(color: Color, radius: int) -> ImageTexture:
	var size = radius * 2
	var image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	
	var center = Vector2(radius, radius)
	
	for x in range(size):
		for y in range(size):
			var distance = Vector2(x, y).distance_to(center)
			if distance <= radius:
				image.set_pixel(x, y, color)
	
	var texture = ImageTexture.create_from_image(image)
	return texture

# Public API functions
func set_map_area(center: Vector3, size: Vector2):
	map_world_center = center
	map_world_size = size

func set_map_visibility(is_visible: bool):
	visible = is_visible

func toggle_visibility():
	visible = !visible

func set_map_size(new_size: Vector2):
	map_size = new_size
	custom_minimum_size = map_size
	size = map_size
	map_rect = Rect2(map_margin, map_size - map_margin * 2)
