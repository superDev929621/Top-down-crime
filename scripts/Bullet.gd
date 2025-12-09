extends Area3D

# Bullet settings
@export var speed: float = 20.0
@export var damage: float = 10.0
@export var lifetime: float = 3.0
@export var gravity_affected: bool = false

# Runtime variables
var velocity: Vector3 = Vector3.ZERO
var time_alive: float = 0.0

func _ready() -> void:
	# Connect collision detection
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	
	# Set collision layers
	collision_layer = 16  # Projectile layer
	collision_mask = 5  # Collide with World and NPCs

func initialize(direction: Vector3, spawn_position: Vector3) -> void:
	global_position = spawn_position
	velocity = direction.normalized() * speed
	
	# Point the bullet in the direction of travel
	if direction.length() > 0:
		look_at(global_position + direction, Vector3.UP)

func _physics_process(delta: float) -> void:
	# Apply gravity if enabled
	if gravity_affected:
		velocity.y -= 9.8 * delta
	
	# Move the bullet
	global_position += velocity * delta
	
	# Check lifetime
	time_alive += delta
	if time_alive >= lifetime:
		queue_free()

func _on_body_entered(body: Node3D) -> void:
	# Check if hit NPC (any type: enemy, friend, or civilian) or world
	if body.is_in_group("npcs"):
		# Apply damage if NPC has health
		if body.has_method("take_damage"):
			body.take_damage(damage)
		queue_free()
	elif body.collision_layer == 1:  # World layer
		queue_free()

func _on_area_entered(area: Area3D) -> void:
	# Additional area collision handling if needed
	pass
