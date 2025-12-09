extends CharacterBody3D
signal enemy_died
@export var walk_speed: float = 5.0
@export var sprint_speed: float = 5.0
@export var acceleration: float = 8.0
@export var deceleration: float = 12.0
@export var animation_player: AnimationPlayer
@export var muzzle_flash_scene: PackedScene
@export var bullet_scene: PackedScene
@export var fire_rate: float = 1.5
@export var bullet_speed: float = 40.0
@export var gun_damage: int = 20

# Enemy components
@export var LeftWing: Array[MeshInstance3D] = []
@export var RightWing: Array[MeshInstance3D] = []
@onready var gun: Node3D = $Player/Body/Wing/Left/equipment
@onready var left_eye: MeshInstance3D = $Player/Body/Eye/EyeRight/e0
@onready var right_eye: MeshInstance3D = $Player/Body/Eye/EyeLeft/e0
@export var CrestArray: Array[MeshInstance3D] = []
@export var BeakArray: Array[MeshInstance3D] = []
@onready var Beak: Node3D = $Player/Body/Beak
@onready var Left_wing: Node3D = $Player/Body/Wing/Left
@onready var Right_wing: Node3D = $Player/Body/Wing/Right
@onready var Tail: Node3D = $Player/Body/Tail
@export var TailArray: Array[MeshInstance3D] = []
@export var ClawArrayL: Array[MeshInstance3D] = []
@export var ClawArrayR: Array[MeshInstance3D] = []
@export var Clothes: Array[Node3D] = []
@export var Weapones:Array[Node3D]=[]
@onready var body: MeshInstance3D = $Player/Body/DuckBody/SubMesh_0

@onready var player:Node3D=$Player
@onready var death:Node3D=$Death

# Enemy specific variables
@export var max_health: float = 100.0
@export var health_bar_scene: PackedScene
var current_health: float
var health_bar: Node3D

# Combat variables
var can_fire: bool = true
var fire_timer: float = 0.0
var is_firing: bool = false
var player_target: Node3D
var detection_range: float = 20
var attack_range: float = 15

# Movement states - REMOVED PATROL STATE
enum State { IDLE, CHASE, ATTACK, DODGE, INVESTIGATE }
var current_state: State = State.IDLE

# Difficulty multipliers
var health_multiplier: float = 1.0
var damage_multiplier: float = 1.0
var reaction_speed_multiplier: float = 1.0

# Randomized properties
var enemy_color: Color
var enemy_scale: float = 1.0
var enemy_type: int = 0

# Detection variables
@export var detection_angle: float = 120.0
var last_known_player_position: Vector3
var investigation_timer: float = 0.0
var max_investigation_time: float = 5.0

# Attack variables
@export var min_attack_range: float = 1
@export var max_attack_range: float = 15.0

# Dodging variables
var dodge_cooldown: float = 0.0
var dodge_timer: float = 0.0
var is_dodging: bool = false
@export var dodge_chance: float = 0.3
@export var dodge_speed: float = 8.0
@export var dodge_duration: float = 0.5
@export var dodge_cooldown_time: float = 2.0

# Obstacle avoidance
var obstacle_avoid_direction: Vector3 = Vector3.ZERO
var obstacle_avoid_timer: float = 0.0
var is_avoiding_obstacle: bool = false
@export var obstacle_detection_distance: float = 3.0

# Death flag
var is_dead: bool = false

# Material storage
var unique_materials: Dictionary = {}

func _ready():
	randomize_enemy_properties()
	
	last_known_player_position = global_position
	
	if not animation_player:
		animation_player = get_node("AnimationPlayer")
	
	find_player()
	current_weapon=-1
# NEW FUNCTION: Unlock nearby collectibles
func unlock_nearby_collectibles():
	var collectibles = get_tree().get_nodes_in_group("collects")
	var enemy_pos_2d = Vector2(global_position.x, global_position.z)

	for collectible in collectibles:
		if is_instance_valid(collectible):
			var collectible_pos_2d = Vector2(collectible.global_position.x, collectible.global_position.z)
			var horizontal_distance = enemy_pos_2d.distance_to(collectible_pos_2d)

			if horizontal_distance <= attack_range:  # Using 3.0 meters range
				if collectible.has_method("set_lockable"):
					collectible.set_lockable()

func set_difficulty_multipliers(health_mult: float, damage_mult: float, reaction_mult: float):
	health_multiplier = health_mult
	damage_multiplier = damage_mult
	reaction_speed_multiplier = reaction_mult
	
	current_health = max_health * health_multiplier
	gun_damage = int(gun_damage * damage_multiplier)
	fire_rate*=reaction_mult	
	current_health = max_health * health_multiplier	
	create_health_bar()

func randomize_enemy_properties():
	var rng = RandomNumberGenerator.new()
	
	enemy_color = Color(
		rng.randf_range(0.3, 1.0),
		rng.randf_range(0.3, 1.0),
		rng.randf_range(0.3, 1.0)
	)
	
	enemy_scale = rng.randf_range(0.8, 1.2)
	enemy_type = rng.randi_range(0, 3)
	
	apply_randomized_properties()

func apply_randomized_properties():
	changeColor(0,Color.RED)
	changeColor(6, enemy_color)
	changeColor(3, enemy_color)
	
	var rng = RandomNumberGenerator.new()
	
	changeType(2, rng.randi_range(0, BeakArray.size() - 1))
	changeType(1, rng.randi_range(0, CrestArray.size() - 1))
	changeType(3, rng.randi_range(0, LeftWing.size() - 1))
	changeType(4, rng.randi_range(0, TailArray.size() - 1))
	changeType(5, rng.randi_range(0, ClawArrayL.size() - 1))
	changeType(8,rng.randi_range(0,Clothes.size()-1))
	changeType(7,rng.randi_range(0,Weapones.size()-1))

func create_health_bar():
	if health_bar_scene:
		health_bar = health_bar_scene.instantiate()
		add_child(health_bar)
		health_bar.position = Vector3(0, 2.0, 0)
		health_bar.current_health = current_health
		health_bar.set_max_health(max_health * health_multiplier)
		health_bar.update_health_display()

func find_player():
	player_target = get_tree().get_first_node_in_group("player")
	if not player_target:
		await get_tree().create_timer(1.0).timeout
		find_player()

func _physics_process(delta):
	if is_dead:
		return
		
	if not is_instance_valid(player_target):
		find_player()
		return
	
	# ALWAYS face player when in detection range
	face_player_continuously(delta)
	
	handle_state_machine(delta)
	handle_fire_cooldown(delta)
	handle_dodge_cooldown(delta)
	handle_obstacle_avoidance(delta)
	apply_gravity(delta)
	update_animations()
	
	if player_target.is_open:
		move_and_slide()
	


func face_player_continuously(delta):
	if not is_instance_valid(player_target):
		return
	
	var distance_to_player = global_position.distance_to(player_target.global_position)
	var can_see_player = can_see_player()
	
	# Always face player when in detection range and can see player
	if distance_to_player <= detection_range and can_see_player:
		var direction_to_player = (player_target.global_position - global_position).normalized()
		direction_to_player.y = 0
		var target_angle = atan2(-direction_to_player.x, -direction_to_player.z)
		rotation.y = lerp_angle(rotation.y, target_angle, delta * 10.0)

func handle_state_machine(delta):
	var distance_to_player = global_position.distance_to(player_target.global_position)
	var can_see_player = can_see_player()
	
	if can_see_player:
		last_known_player_position = player_target.global_position
		investigation_timer = 0.0
	
	# Handle obstacle avoidance as highest priority
	if is_avoiding_obstacle and current_state != State.DODGE:
		handle_obstacle_avoidance_state(delta, distance_to_player, can_see_player)
		return
	
	match current_state:
		State.IDLE:
			handle_idle_state(delta, distance_to_player, can_see_player)
		State.CHASE:
			handle_chase_state(delta, distance_to_player, can_see_player)
		State.ATTACK:
			handle_attack_state(delta, distance_to_player, can_see_player)
		State.DODGE:
			handle_dodge_state(delta, distance_to_player, can_see_player)
		State.INVESTIGATE:
			handle_investigate_state(delta, distance_to_player, can_see_player)

func handle_obstacle_avoidance_state(delta, distance_to_player: float, can_see_player: bool):
	# Move in avoid direction for short time
	obstacle_avoid_timer += delta
	if obstacle_avoid_timer > 1.0:
		is_avoiding_obstacle = false
		obstacle_avoid_timer = 0.0
		return
	
	velocity = velocity.move_toward(obstacle_avoid_direction * walk_speed, acceleration * delta)
	# Can still fire while avoiding obstacles if in range
	if can_see_player and distance_to_player <= max_attack_range and distance_to_player >= min_attack_range:
		fire_gun()

func handle_idle_state(delta, distance_to_player: float, can_see_player: bool):
	velocity = Vector3.ZERO
	
	# Start chasing when player is in detection range
	if distance_to_player <= detection_range:
		current_state = State.CHASE

func handle_chase_state(delta, distance_to_player: float, can_see_player: bool):
	# If we can't see player, investigate last known position
	if not can_see_player:
		current_state = State.INVESTIGATE
		return
	
	# Track player's current position continuously during chase
	var player_current_position = player_target.global_position
	var direction = (player_current_position - global_position).normalized()
	direction.y = 0
	
	# Apply obstacle avoidance
	direction = apply_obstacle_avoidance(direction)
	
	# Use sprint speed when chasing
	velocity = velocity.move_toward(direction * sprint_speed, acceleration * delta)
	
	# CONTINUOUSLY FIRE while chasing if in range
	if can_see_player and distance_to_player <= max_attack_range and distance_to_player >= min_attack_range:
		fire_gun()
	
	# If in attack range while chasing, switch to attack state
	if distance_to_player <= max_attack_range and distance_to_player >= min_attack_range:
		current_state = State.ATTACK

func handle_attack_state(delta, distance_to_player: float, can_see_player: bool):
	# If we lose sight of player or player leaves attack range, stop attacking
	if not can_see_player or distance_to_player > max_attack_range * 1.5:
		if not can_see_player:
			current_state = State.INVESTIGATE
		else:
			current_state = State.CHASE
		return
	
	# MINIMAL MOVEMENT: Only move if absolutely necessary
	if distance_to_player < min_attack_range:
		# Too close, back up slowly while firing
		var move_direction = -global_transform.basis.z  # Use current forward direction
		move_direction = apply_obstacle_avoidance(move_direction)
		velocity = velocity.move_toward(move_direction * walk_speed * 0.3, acceleration * delta)
		fire_gun()
	elif distance_to_player > max_attack_range:
		# Too far, move closer slowly while firing
		var move_direction = -global_transform.basis.z  # Use current forward direction
		move_direction = apply_obstacle_avoidance(move_direction)
		velocity = velocity.move_toward(move_direction * walk_speed * 0.3, acceleration * delta)
		fire_gun()
	else:
		# In perfect range - stand still and fire continuously
		velocity = velocity.move_toward(Vector3.ZERO, deceleration * delta)
		fire_gun()

func handle_investigate_state(delta, distance_to_player: float, can_see_player: bool):
	if can_see_player:
		current_state = State.ATTACK
		return
	
	investigation_timer += delta
	
	var distance_to_last_known = global_position.distance_to(last_known_player_position)
	
	if distance_to_last_known > 2.0:
		var direction = (last_known_player_position - global_position).normalized()
		direction.y = 0
		
		# Apply obstacle avoidance
		direction = apply_obstacle_avoidance(direction)
		
		velocity = velocity.move_toward(direction * walk_speed, acceleration * delta)
		
		# Only face investigation direction if we can't see player
		if direction.length() > 0.1 and not can_see_player:
			var target_angle = atan2(-direction.x, -direction.z)
			rotation.y = lerp_angle(rotation.y, target_angle, delta * 6.0)
	else:
		velocity = Vector3.ZERO
		# Look around while investigating (only if can't see player)
		if not can_see_player:
			rotation.y += delta * 1.5
		
		if randf() < 0.02:
			var random_offset = Vector3(
				randf_range(-3.0, 3.0),
				0,
				randf_range(-3.0, 3.0)
			)
			last_known_player_position = last_known_player_position + random_offset
	
	if investigation_timer > max_investigation_time:
		current_state = State.IDLE
		investigation_timer = 0.0

func handle_dodge_state(delta, distance_to_player: float, can_see_player: bool):
	dodge_timer += delta
	if dodge_timer >= dodge_duration:
		is_dodging = false
		dodge_timer = 0.0
		current_state = State.ATTACK
		return
	
	velocity = velocity.move_toward(velocity.normalized() * dodge_speed, acceleration * delta)

func handle_obstacle_avoidance(delta):
	# Check for obstacles in front
	var space_state = get_world_3d().direct_space_state
	var forward = -transform.basis.z
	var query = PhysicsRayQueryParameters3D.create(
		global_position + Vector3.UP * 0.5,
		global_position + Vector3.UP * 0.5 + forward * obstacle_detection_distance
	)
	query.exclude = [self]
	
	var result = space_state.intersect_ray(query)
	
	if result:
		# Obstacle detected, calculate avoid direction
		var obstacle_normal = result.normal
		var avoid_dir = Vector3.ZERO
		
		# Choose avoid direction (prefer right side)
		var right = transform.basis.x
		var left = -right
		
		# Check which side is clearer
		var right_query = PhysicsRayQueryParameters3D.create(
			global_position + Vector3.UP * 0.5,
			global_position + Vector3.UP * 0.5 + right * obstacle_detection_distance
		)
		right_query.exclude = [self]
		
		var left_query = PhysicsRayQueryParameters3D.create(
			global_position + Vector3.UP * 0.5,
			global_position + Vector3.UP * 0.5 + left * obstacle_detection_distance
		)
		left_query.exclude = [self]
		
		var right_result = space_state.intersect_ray(right_query)
		var left_result = space_state.intersect_ray(left_query)
		
		# Choose the clearer path
		if not right_result and not left_result:
			avoid_dir = right if randf() > 0.5 else left
		elif not right_result:
			avoid_dir = right
		elif not left_result:
			avoid_dir = left
		else:
			# Both sides blocked, try to go around
			avoid_dir = (right + Vector3.UP * 0.3).normalized()
		
		# Set obstacle avoidance
		is_avoiding_obstacle = true
		obstacle_avoid_direction = avoid_dir
		obstacle_avoid_timer = 0.0

func apply_obstacle_avoidance(direction: Vector3) -> Vector3:
	if not is_avoiding_obstacle:
		return direction
	
	# Blend the original direction with avoid direction
	var blended_direction = (direction + obstacle_avoid_direction * 0.7).normalized()
	return blended_direction

func can_see_player() -> bool:
	if not is_instance_valid(player_target):
		return false
	
	var direction_to_player = (player_target.global_position - global_position).normalized()
	
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(
		global_position + Vector3.UP * 1.0,
		player_target.global_position + Vector3.UP * 1.0
	)
	query.exclude = [self]
	
	var result = space_state.intersect_ray(query)
	
	if result:
		var hit_object = result.collider
		if hit_object != player_target and not hit_object.is_in_group("player_bullet"):
			return false
	
	return true

func handle_fire_cooldown(delta):
	if not can_fire:
		fire_timer += delta
		if fire_timer >= fire_rate:
			can_fire = true
			fire_timer = 0.0

func handle_dodge_cooldown(delta):
	if dodge_cooldown > 0:
		dodge_cooldown -= delta

func apply_gravity(delta):
	if not is_on_floor():
		velocity.y -= 9.8 * delta
	else:
		velocity.y = max(velocity.y, -9.8 * delta)

func update_animations():
	if not animation_player:
		return
	
	var animation_name = "Anim_lib/idlewithequipment"
	
	match current_state:
		State.DODGE:
			animation_name = "Anim_lib/rollwithequipment"
		State.CHASE:
			animation_name = "Anim_lib/runwithequipment"
		State.ATTACK:
			if velocity.length() > 0.1:
				animation_name = "Anim_lib/runwithequipment"
			else:
				animation_name = "Anim_lib/runwithequipment"
		State.INVESTIGATE:
			if velocity.length() > 0.1:
				animation_name = "Anim_lib/runwithequipment"
			else:
				animation_name = "Anim_lib/runwithequipment"
		_:
			animation_name = "Anim_lib/runwithequipment"
	
	if animation_player.has_animation(animation_name):
		if animation_player.current_animation != animation_name:
			animation_player.play(animation_name)
			
func fire_gun():
	if not can_fire or not is_instance_valid(player_target):
		return
	if not player_target.is_open:
		return
	can_fire = false
	is_firing = true
	
	create_muzzle_flash()
	
	if bullet_scene:
		var bullet = bullet_scene.instantiate()
		get_tree().current_scene.add_child(bullet)
		bullet.set_bullet(current_weapon)
		bullet.global_position = get_bullet_start_position()
		
		# Fire in the direction enemy is facing (we're always facing player now)
		var fire_direction = -global_transform.basis.z
		
		bullet.set_velocity(fire_direction * bullet_speed)
		bullet.global_rotation = global_rotation
		
		if bullet.has_method("set_damage"):
			bullet.set_damage(gun_damage, false)
		
		if bullet.has_method("set_shooter"):
			bullet.set_shooter(self)
		
		setup_bullet_collision(bullet)
	
	SoundManager.play_sound(SoundManager.SoundType.SHOOT, global_position, 1.0, 0.0, false, null)
	add_recoil()
	
	await get_tree().create_timer(0.1).timeout
	is_firing = false

func setup_bullet_collision(bullet: Node3D):
	if bullet is Area3D:
		if bullet.has_method("add_exception"):
			bullet.add_exception(self)

func get_bullet_start_position() -> Vector3:
	if gun and gun.visible:
		var fire_point = gun.find_child("FirePoint")
		if fire_point:
			return fire_point.global_position
		return gun.global_position + (-transform.basis.z * 1.5)
	else:
		return global_position + Vector3(0, 0.1, 0) + (-transform.basis.z * 1.0)

func create_muzzle_flash():
	if not muzzle_flash_scene:
		return
	var muzzle_flash = muzzle_flash_scene.instantiate()
	get_parent().add_child(muzzle_flash)
	muzzle_flash.global_position = get_bullet_start_position()
	
	if muzzle_flash.has_method("play"):
		muzzle_flash.play()
	else:
		var particles = muzzle_flash.find_child("GPUParticles3D")
		if particles:
			particles.emitting = true

func add_recoil():
	var recoil_force = transform.basis.z * -0.05
	velocity += recoil_force

func take_damage(damage: float, from_direction: Vector3 = Vector3.ZERO):
	if is_dead:
		return

	current_health = max(0, current_health-damage)
	if health_bar:
		health_bar.update_health(current_health)
	
	var distance_to_player = global_position.distance_to(player_target.global_position)
	var can_see_player = can_see_player()
		
	if can_see_player:
		if distance_to_player <= max_attack_range and distance_to_player >= min_attack_range:
			current_state = State.ATTACK
		else:
			current_state = State.CHASE
	else:
		last_known_player_position = player_target.global_position
		current_state = State.INVESTIGATE
			
	if current_health <= 0:
		die()
	
	var recoil_force = transform.basis.z * -0.3
	velocity += recoil_force

func initiate_dodge(direction: Vector3):
	if is_dodging or dodge_cooldown > 0:
		return
	
	is_dodging = true
	dodge_cooldown = dodge_cooldown_time
	current_state = State.DODGE

	var dodge_dir = Vector3.ZERO
	if direction != Vector3.ZERO:
		var right = transform.basis.x
		var dot = right.dot(direction)
		dodge_dir = right if dot < 0 else -right
	else:
		dodge_dir = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
	velocity = dodge_dir * dodge_speed
func has_dead():
	return is_dead
func die():
	if is_dead:
		return
	SoundManager.play_sound(SoundManager.SoundType.DIE, global_position, 1.0, 0.0, false, null)
	
	is_dead = true
	
	if is_in_group("enemy"):
		var Main = get_tree().current_scene
		if Main and Main.has_method("record_enemy_kill"):
			Main.record_enemy_kill()
	
	player.visible = false
	death.visible = true
	
	velocity = Vector3.ZERO
	current_state = State.IDLE
	
	collision_layer = 0
	collision_mask = 0
	enemy_died.emit()
	if health_bar:
		health_bar.visible = false
	
	if animation_player and animation_player.is_playing():
		animation_player.stop()
	
	await get_tree().create_timer(30.0).timeout
	queue_free()

# ... (keep all the appearance modification functions the same)
func changeColor(type: int, color: Color):
	match type:
		0: # Eyes
			_set_material_color(left_eye, Color.DARK_RED)
			_set_material_color(right_eye, Color.DARK_RED)
		1: # Crest
			for crest in CrestArray:
				_set_material_color(crest, color)
		2: # Beak
			for beak in BeakArray:
				_set_material_color(beak, color)
		3: # Wings
			for wing in LeftWing:
				_set_material_color(wing, color)
			for wing in RightWing:
				_set_material_color(wing, color)
		4: # Tail
			for tail in TailArray:
				_set_material_color(tail, color)
		5: # Claws
			for claw in ClawArrayL:
				_set_material_color(claw, color)
			for claw in ClawArrayR:
				_set_material_color(claw, color)
		6: # Body
			_set_material_color(body, color)

func _set_material_color(mesh_instance: MeshInstance3D, color: Color):
	if not mesh_instance:
		return
	var material = mesh_instance.get_surface_override_material(0)
	if not material:
		return
	var material_key = str(mesh_instance.get_path()) + "_material"
	if not unique_materials.has(material_key):
		unique_materials[material_key] = material.duplicate()
	var unique_material = unique_materials[material_key]
	unique_material.albedo_color = color
	mesh_instance.set_surface_override_material(0, unique_material)
var current_weapon=-1
func changeType(type: int, value: float):
	match type:
		1:
			clean_crest()
			if value >= 0 and value < CrestArray.size():
				CrestArray[value].visible = true
		2:
			clean_beak()
			if value >= 0 and value < BeakArray.size():
				BeakArray[value].visible = true
		3:
			cleanwing()
			if value >= 0 and value < LeftWing.size():
				LeftWing[value].visible = true
				RightWing[value].visible = true
		4:
			clean_tail()
			if value >= 0 and value < TailArray.size():
				TailArray[value].visible = true
		5:
			clean_claw()
			if value >= 0 and value < ClawArrayL.size():
				ClawArrayL[value].visible = true
				ClawArrayR[value].visible = true
		8:
			cleanClothes()
			if value >= 0 and value < Clothes.size():
				Clothes[value].visible=true
		7:
			cleanWeapon()
			current_weapon=value
			if value >= 0 and value < Weapones.size():
				Weapones[value].visible=true
				

func cleanWeapon():
	for weapon in Weapones:
		weapon.visible = false	

func cleanClothes():
	for cloth in Clothes:
		cloth.visible = false			

func cleanwing():
	for wing in LeftWing:
		wing.visible = false
	for wing in RightWing:
		wing.visible = false

func clean_crest():
	for crest in CrestArray:
		crest.visible = false

func clean_beak():
	for beak in BeakArray:
		beak.visible = false

func clean_tail():
	for tail in TailArray:
		tail.visible = false

func clean_claw():
	for claw in ClawArrayL:
		claw.visible = false
	for claw in ClawArrayR:
		claw.visible = false
