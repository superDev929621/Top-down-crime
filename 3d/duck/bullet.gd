extends Area3D

@export_category("Bullet Settings")
@export var speed: float = 30.0
@export var damage: int = 10
@export var max_distance: float = 30.0
@export var impact_force: float = 15.0

@export_category("Visual Effects")
@export var impact_particles: PackedScene
@export var bullet_tracer: PackedScene
@export var hit_sound: AudioStream

@export var muzzle_flash_scene: PackedScene
@export var bullet_arr:Array[MeshInstance3D]=[]
var velocity: Vector3 = Vector3.ZERO
var distance_traveled: float = 0.0
var start_position: Vector3
var is_active: bool = true
var gravity_: float = 9.8
var should_fall: bool = false
var tracer_instance: Node3D

# Add target position for direct aiming
var target_position: Vector3 = Vector3.ZERO

func _ready():
	start_position = global_position
	
	# Connect collision signal
	body_entered.connect(_on_body_entered)
	
	# Create bullet tracer effect
	create_bullet_tracer()
	
	# Calculate velocity towards target position
	if target_position != Vector3.ZERO:
		var direction = (target_position - global_position).normalized()
		velocity = direction * speed
		look_at(global_position + direction, Vector3.UP)

func _physics_process(delta):
	if not is_active:
		if should_fall:
			# Apply gravity to make bullet fall to ground
			velocity.y -= gravity_ * delta
			global_position += velocity * delta
			
			# Check if bullet hit the ground during falling
			check_ground_collision()
		return
		
	# Move bullet
	var movement = velocity * delta
	global_position += movement
	distance_traveled += movement.length()
	
	# Update tracer position
	if tracer_instance:
		tracer_instance.global_position = global_position
	
	# Remove if exceeded max distance
	if distance_traveled >= max_distance:
		create_miss_effect()
		queue_free()

func check_ground_collision():
	if should_fall:
		var space_state = get_world_3d().direct_space_state
		var query = PhysicsRayQueryParameters3D.create(global_position, global_position + Vector3.DOWN * 0.2)
		var result = space_state.intersect_ray(query)
		
		if result:
			# Hit ground - stop falling and remove shortly
			velocity = Vector3.ZERO
			await get_tree().create_timer(0.5).timeout
			queue_free()

# NEW: Set target position directly
func set_target_position(target: Vector3):
	target_position = target
	var direction = (target_position - global_position).normalized()
	velocity = direction * speed
	if velocity.length() > 0:
		look_at(global_position + velocity, Vector3.UP)

# Keep the old set_velocity for backward compatibility
func set_velocity(new_velocity: Vector3):
	velocity = new_velocity
	if velocity.length() > 0:
		look_at(global_position + velocity, Vector3.UP)
var isowner=false
func set_damage(new_damage: int, isplayer:bool):
	damage = new_damage
	isowner=isplayer

func set_bullet(id:int):
	if id<=-1 or id>=bullet_arr.size():
		id=0
	for bullet in bullet_arr:
		bullet.visible=false
	bullet_arr[id].visible=true

func _on_body_entered(body):
	if body is StaticBody3D:
		if isowner:
			return
		if body.has_method("take_damage"):
			body.take_damage(damage)
			is_active = false
			start_falling()
			if tracer_instance:
				tracer_instance.queue_free()
	# Remove bullet after it falls for a while
		await get_tree().create_timer(0.1).timeout
		queue_free()
	else:
		if not is_active:
			return
	# Don't collide with the shooter
		if body != get_tree().get_first_node_in_group("player")  and isowner==false:
			return
		#print("ME")
	
	# Stop the bullet's forward movement
		is_active = false
	
	# Create hit effect FIRST (before any movement changes)
		create_hit_effect(body)
	
	# Apply damage
		if body.has_method("take_damage"):
			body.take_damage(damage)
	
	
	# Start falling to ground
		start_falling()
	
	# Remove tracer
		if tracer_instance:
			tracer_instance.queue_free()
	
	# Remove bullet after it falls for a while
		await get_tree().create_timer(0.1).timeout
		queue_free()

func start_falling():
	should_fall = true
	# Keep only a small fraction of horizontal velocity for realistic drop
	velocity.x *= 0.1
	velocity.z *= 0.1
	# Start with slight downward velocity
	velocity.y = -10.0

func apply_impact_force(body):
	var force_direction = velocity.normalized()
	
	if body is RigidBody3D:
		#body.apply_central_impulse(force_direction * impact_force)
		#print("Applied force to RigidBody3D")
		pass
	elif body is CharacterBody3D:
		#body.velocity += force_direction * impact_force
		#print("Applied force to CharacterBody3D")
		pass
	else:
		# For Node3D objects, move them back
		#move_node3d_back(body, force_direction)
		#print("Moved Node3D object")
		pass

func move_node3d_back(body: Node3D, direction: Vector3):
	var knockback_distance = 0.01  # How far to push back
	var knockback_duration = 0.1  # How long the push takes
	
	# Calculate target position
	var target_position = body.global_position + (direction * knockback_distance)
	
	# Create a tween for smooth movement
	var tween = create_tween()
	tween.tween_property(body, "global_position", target_position, knockback_duration)
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_BACK)

func create_bullet_tracer():
	if bullet_tracer:
		tracer_instance = bullet_tracer.instantiate()
		get_parent().add_child(tracer_instance)
		tracer_instance.global_position = global_position
		if velocity.length() > 0:
			tracer_instance.look_at(global_position + velocity, Vector3.UP)

func create_hit_effect(body):
	if impact_particles:
		var hit_effect = impact_particles.instantiate()
		get_parent().add_child(hit_effect)
		hit_effect.global_position = global_position
		
		# Make the effect face the normal of the hit surface
		var hit_normal = velocity.normalized() * -1
		hit_effect.look_at(global_position + hit_normal, Vector3.UP)
		
		# Start the effect
		if hit_effect.has_method("play"):
			hit_effect.play()
		elif hit_effect is GPUParticles3D or hit_effect is CPUParticles3D:
			hit_effect.emitting = true
	
	# Play hit sound
	if hit_sound:
		var audio_player = AudioStreamPlayer3D.new()
		audio_player.stream = hit_sound
		get_parent().add_child(audio_player)
		audio_player.global_position = global_position
		audio_player.play()
		
		# Auto-remove audio player after sound finishes
		await get_tree().create_timer(hit_sound.get_length() + 0.1).timeout
		audio_player.queue_free()

func create_spark_effect():
	# Simple spark particles
	var spark_particles = GPUParticles3D.new()
	var material = ParticleProcessMaterial.new()
	
	# Configure material properties
	material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	material.spread = 90
	material.gravity = Vector3(0, -9.8, 0)
	material.initial_velocity_min = 2.0
	material.initial_velocity_max = 8.0
	
	# Configure particle system properties (on GPUParticles3D node)
	spark_particles.amount = 8
	spark_particles.lifetime = 0.5
	spark_particles.one_shot = true
	spark_particles.explosiveness = 1.0
	
	spark_particles.process_material = material
	
	add_child(spark_particles)
	spark_particles.global_position = global_position
	spark_particles.emitting = true
	
	await get_tree().create_timer(1.0).timeout
	spark_particles.queue_free()

func create_miss_effect():
	# Effect when bullet reaches max distance without hitting
	#print("Bullet missed - reached max distance")
	if impact_particles:
		var particles = impact_particles.instantiate()
		get_parent().add_child(particles)
		particles.global_position = global_position
