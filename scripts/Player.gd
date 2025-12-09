extends CharacterBody3D
signal player_died
@export var walk_speed: float = 5.5
@export var acceleration: float = 10.0
@export var deceleration: float = 15.0
@export var jump_velocity: float = 4.5
@export var air_control: float = 0.3
@export var animation_player: AnimationPlayer
@export var muzzle_flash_scene: PackedScene
@export var equip_scene: PackedScene
@export var bullet_scene: PackedScene
@export var mine_scene: PackedScene
@export var current_grenade: PackedScene
@export var fire_rate: float = 0.1  # Time between shots
@export var bullet_speed: float = 50.0
@export var gun_damage: int = 10
@export var LeftWing:Array[MeshInstance3D]=[]
@export var RightWing:Array[MeshInstance3D]=[]

@onready var gun:Node3D=$Player/Body/Wing/Left/equipment
@onready var left_eye:MeshInstance3D=$Player/Body/Eye/EyeRight/e0
@onready var right_eye:MeshInstance3D=$Player/Body/Eye/EyeLeft/e0
@export var CrestArray:Array[MeshInstance3D]=[]
@export var BeakArray:Array[MeshInstance3D]=[]
@onready var Beak:Node3D=$Player/Body/Beak
@onready var Left_wing:Node3D=$Player/Body/Wing/Left
@onready var Right_wing:Node3D=$Player/Body/Wing/Right
@onready var Tail:Node3D=$Player/Body/Tail
@export var TailArray:Array[MeshInstance3D]=[]
@export var ClawArrayL:Array[MeshInstance3D]=[]
@export var ClawArrayR:Array[MeshInstance3D]=[]
@onready var body:MeshInstance3D=$Player/Body/DuckBody/SubMesh_0
@onready var Audio_player:AudioStreamPlayer3D=$AudioStreamPlayer3D
@export var Clothes: Array[Node3D] = []
@export var Weapones:Array[Node3D]=[]
@export var Caps:Array[MeshInstance3D]=[]
@export var LevelArray:Array[Node3D]=[]
@export var input_enabled: bool = false

@export var max_health:float =100.0
@export var health_bar_scene:PackedScene

# Energy and Water properties
@export var max_energy: float = 100.0
@export var max_water: float = 100.0

var character_node:Node3D
var character_data={
	"resource": "white_woman_shorts",
	"colors": {}
}
# Defense system
@export var base_defense: float = 0.0  # Base defense without equipment
@export var defense_power: float = 0.0  # Total defense power (base + equipment)

# Weapon and bullet system
var current_weapon: int =-1  # Empty means no weapon equipped
var current_damage:float = 0.0
var bullet_inventory: Dictionary = {}  # Format: {"bullet_type": count}
var weapon_data: Dictionary = {}  # Weapon requirements and stats

# Equipment defense bonuses
var vest_defense: float = 0.0
var cap_defense: float = 0.0
var is_open=true
var current_energy: float
var current_water: float

var current_health: float
var health_bar: Node3D
var equipment_data:Array=[]
var can_fire: bool = false
var fire_timer: float = 0.0

# Energy and Water timers
var energy_water_timer: float = 0.0
var water_damage_timer: float = 0.0

var is_moving: bool = false
var gravity: float = 9.8
var current_speed: float = walk_speed
var has_equipment: bool = false
var enable_next=false;
var multiplier_recoil:float = 1.0;  # Initialize with default value
var current_level=0
var parent;
var active_box: Area3D = null
var keys: Dictionary = {}
# Speed multipliers based on energy and water
var energy_speed_multiplier: float = 1.0
var water_speed_multiplier: float = 1.0

var current_bullet_amount: int = 0
var current_bullet_type: String = ""
var money:int=150
var auto_fire=false

func add_money(amount:int):
	money+=amount
func set_active_box(box: Area3D):
	if box==null:
		GameUI.set_visible_box(false,enable_next,false)
	else:
		GameUI.set_visible_box(true,enable_next,box.islock)
	active_box = box
	
func get_data()->Array:
	return equipment_data
	
func set_data(data:Array):
	equipment_data=data

var circle_mesh_instance:MeshInstance3D;
func create_circle_effect():
	# Create circle mesh using code
	var circle_mesh = CylinderMesh.new()
	circle_mesh.top_radius = 3
	circle_mesh.bottom_radius = 3
	circle_mesh.height = 0.05
	circle_mesh.material = StandardMaterial3D.new()
	circle_mesh.material.albedo_color = Color(0, 0.8, 1.0, 0.3)  # Blue transparent
	circle_mesh.material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	circle_mesh.material.flags_unshaded = true
	circle_mesh_instance = MeshInstance3D.new()
	circle_mesh_instance.mesh = circle_mesh
	add_child(circle_mesh_instance)
	# Position the circle at the base of the box
	circle_mesh_instance.global_position = global_position+transform.basis.z * 8
	circle_mesh_instance.global_position.y = 0  # Slightly above ground
	
	# Optional: Add pulsing animation
	var tween = create_tween()
	tween.set_loops()
	tween.tween_property(circle_mesh_instance.mesh.material, "albedo_color", Color(0.2, 1.0, 1.0, 0.6), 0.8)
	tween.tween_property(circle_mesh_instance.mesh.material, "albedo_color", Color(0, 0.8, 1.0, 0.3), 0.8)

func remove_circle_effect():
	if circle_mesh_instance:
		# Stop any ongoing tweens
		var tweens = get_tree().get_processed_tweens()
		for tween in tweens:
			if tween.is_valid():
				tween.kill()
		circle_mesh_instance.queue_free()
		circle_mesh_instance = null

func _init():
	# Initialize player status to beginning values
	current_health = max_health
	current_energy = max_energy
	current_water = max_water
	current_weapon = -1
	has_equipment = false
	is_moving = false
	can_fire = false
	input_enabled = false
	is_open = true
	enable_next = false
	is_paused = false
	money = 150
	multiplier_recoil = 1.0
	current_level = 0
	base_defense = 0.0
	defense_power = 0.0
	vest_defense = 0.0
	cap_defense = 0.0
	fire_timer = 0.0
	energy_water_timer = 0.0
	water_damage_timer = 0.0
	energy_speed_multiplier = 1.0
	water_speed_multiplier = 1.0
	current_bullet_amount = 0
	current_bullet_type = ""
	last_click_time = 0.0
	click_count = 0
	equipment_data.clear()
	#clean_claw()
	#clean_tail()
	#clean_beak()
	#clean_crest()
	#cleanwing()
	#clean_claw()
	cleanClothes()
	cleanWeapon()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	# Start with input disabled
	input_enabled = false
	money=150
	# Get animation player if not assigned
	current_health = max_health
	current_energy = max_energy
	current_water = max_water
	initialize_bullet_inventory()
	initialize_weapon_data()
	create_health_bar()
	parent=get_parent()

func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	# Start with input disabled
	input_enabled = false
	money=150
	# Get animation player if not assigned
	if not animation_player:
		animation_player = get_node("AnimationPlayer")
	if not muzzle_flash_scene:
		muzzle_flash_scene = preload("res://3d/duck/MuzzleFlash.tscn")
	if not mine_scene:
		mine_scene = preload("res://3d/Tools/equipment/box/Mine.tscn")
	if not current_grenade:
		current_grenade = preload("res://3d/Tools/equipment/box/Grenade.tscn")
	
	GameUI = get_tree().get_first_node_in_group("game_ui")
	# Initialize health, energy and water
	current_health = max_health
	current_energy = max_energy
	current_water = max_water
	initialize_bullet_inventory()
	initialize_weapon_data()
	create_health_bar()
	parent=get_parent()
	
func initialize_bullet_inventory():
	# Initialize empty bullet inventory for all bullet types
	bullet_inventory = {
		"9mm": 0,
		"10mm": 0,
		"11mm": 0,
		"6.4mm": 0,
		"12.25mm": 0,
		"7.62mm": 0,
		"5.44mm": 0,
		"5.45mm": 0,
		"mine":0,
		"grenade":0
	}
	keys={
		"ammo":0,
		"food":0,
		"cloth":0,
		"medical":0,
		"delivery":0,
		"toolbox":0,
	}

func initialize_weapon_data():
	# Map weapon IDs to bullet types based on the refer_id from your bullet data
	weapon_data = {
		0: {"bullet_type": "5.45mm", "capacity": 30,"damage":16,"Reload_Time": 3, "Shoot_Speed":1,"bullet_speed":59,"auto_fire":true},      # refer_id: ?
		1: {"bullet_type": "10mm", "capacity": 18,"damage":11,"Reload_Time": 1.2, "Shoot_Speed":0.2,"bullet_speed":37.5,"auto_fire":true},       # refer_id: 1
		2: {"bullet_type": "5.44mm", "capacity": 20,"damage":14,"Reload_Time": 4, "Shoot_Speed":1.25,"bullet_speed":53.5,"auto_fire":true},      # refer_id: 2
		3: {"bullet_type": "12.25mm", "capacity": 30,"damage":15,"Reload_Time": 2, "Shoot_Speed":1.3,"bullet_speed":55,"auto_fire":true},     # refer_id: 3
		4: {"bullet_type": "7.62mm", "capacity": 10,"damage":38,"Reload_Time": 3.5, "Shoot_Speed":0.83,"bullet_speed":93,"auto_fire":false},      # refer_id: 4
		5: {"bullet_type": "9mm", "capacity": 8,"damage":10,"Reload_Time": 1.8, "Shoot_Speed":0.6,"bullet_speed":39.5,"auto_fire":false},      # refer_id: 4
		6: {"bullet_type": "9mm", "capacity": 8,"damage":10,"Reload_Time": 1.8, "Shoot_Speed":0.6,"bullet_speed":39.5,"auto_fire":false},         # refer_id: 6
		7: {"bullet_type": "6.4mm", "capacity": 30,"damage":12.5,"Reload_Time": 2.7, "Shoot_Speed":1.4,"bullet_speed":51,"auto_fire":true},       # refer_id: 7
		8: {"bullet_type": "11mm", "capacity": 32,"damage":10,"Reload_Time": 3.3, "Shoot_Speed":1.42,"bullet_speed":37.5,"auto_fire":true},      # refer_id: 8
		9: {"bullet_type":"mine","capacity": 1,"damage":100,"Reload_Time": 0.1,"Shoot_Speed":0.1,"bullet_speed":118,"auto_fire":false},
		10: {"bullet_type":"grenade","capacity": 1,"damage":60,"Reload_Time":0.1,"Shoot_Speed":0.1,"bullet_speed":118,"auto_fire":false}
	}

# Add bullet management functions
func add_bullets(bullet_type: String, count: int):
	if bullet_type in bullet_inventory:
		bullet_inventory[bullet_type] += count
		if current_weapon != -1 and weapon_data[current_weapon]["bullet_type"] == bullet_type:
			update_current_bullet_amount()

func add_keys(key_type:String):
	if key_type in keys:
		keys[key_type]+=1

func add_health(value:float):
	current_health=min(100,current_health+value)
	if health_bar:
		health_bar.update_health(current_health)
	
func get_current_weapon() -> int:
	return current_weapon

# Add function to unequip weapon
func unequip_weapon():
	current_weapon = -1
	gun_damage = 0
	has_equipment = false
	cleanWeapon()
	current_bullet_amount = 0
	current_bullet_type = ""

func equip_weapon_by_id(weapon_id: int):
	if weapon_id in weapon_data:
		current_weapon = weapon_id
		gun_damage = weapon_data[weapon_id].get("damage", 10.0)
		fire_rate=1/(2*weapon_data[weapon_id].get("Shoot_Speed",1))
		bullet_speed=weapon_data[weapon_id].get("bullet_speed",10)
		auto_fire=weapon_data[weapon_id].get("auto_fire",false)
		# Update visual representation
		changeType(7, weapon_id)
		has_equipment = true
		if circle_mesh_instance!=null:
			remove_circle_effect()
		if weapon_id==10:
			create_circle_effect()

		# Update bullet information
		update_current_bullet_amount()

var is_loading:bool=false
func use_bullet() -> bool:
	if current_weapon == -1:
		return false
	
	var bullet_type = weapon_data[current_weapon]["bullet_type"]
	
	if bullet_inventory[bullet_type] > 0:
		bullet_inventory[bullet_type] -= 1
		current_bullet_amount -= 1
		temp_capacity[current_weapon]=max(0, temp_capacity[current_weapon]-1)
		return true
	return false
var temp_capacity:Array[int]=[0,0,0,0,0,0,0,0,0,0,0]
var capacity:Array[int]=[0,0,0,0,0,0,0,0,0,0,0]
var Reload_Time:float=0.0
func update_current_bullet_amount():
	if current_weapon == -1:
		current_bullet_amount = 0
		current_bullet_type = ""
		return
		
	var bullet_type = weapon_data[current_weapon]["bullet_type"]
	capacity[current_weapon] = weapon_data[current_weapon]["capacity"]
	Reload_Time = weapon_data[current_weapon]["Reload_Time"]
	temp_capacity[current_weapon] = min(bullet_inventory[bullet_type], capacity[current_weapon])
	current_bullet_type = bullet_type
	current_bullet_amount = bullet_inventory[bullet_type]
func get_temp_capacity(index:int)->int:
	return temp_capacity[index]

func get_key_amount(index:String)->int:
	return keys[index]
	
func get_bullet_count(bullet_type: String) -> int:
	return bullet_inventory.get(bullet_type, 0)

func has_ammo_for_current_weapon() -> bool:
	if current_weapon == -1:
		return false
	
	var bullet_type = weapon_data[current_weapon]["bullet_type"]
	return bullet_inventory[bullet_type] > 0
	
func update_defense_power():
	# Calculate total defense from base + equipment
	defense_power = base_defense + vest_defense + cap_defense
	# Clamp between 0 and 100
	defense_power = clamp(defense_power, 0.0, 100.0)
	health_bar.update_armor(defense_power)


func set_vest_defense(id:int, value: float):
	vest_defense = min(100,vest_defense+value)
	changeType(8,id)
	update_defense_power()

func set_cap_defense(id:int,value: float):
	cap_defense = value
	cleanCap()
	Caps[id].visible=true
	update_defense_power()


func cleanCap():
	for i in range(Caps.size()):
		Caps[i].visible=false

func set_base_defense(value: float):
	base_defense = value
	update_defense_power()
	
func equip_weapon(id:int,damage:float):
	current_weapon=id
	gun_damage=damage
	changeType(7,current_weapon)
	has_equipment=true
	var bullet_type = weapon_data[current_weapon]["bullet_type"]
	var capacity = weapon_data[current_weapon]["capacity"]
	bullet_inventory[bullet_type]+=capacity
	fire_rate=(weapon_data[current_weapon].get("Shoot_Speed",1))/2
	bullet_speed=weapon_data[current_weapon].get("bullet_speed",10)
	auto_fire=weapon_data[current_weapon].get("auto_fire",false)
	if circle_mesh_instance!=null:
		remove_circle_effect()
	if current_weapon==10:
		create_circle_effect()
	update_current_bullet_amount()

func enable_input():
	input_enabled = true
	#Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

# Add this function to disable player input
func disable_input():
	input_enabled = false
	#Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func set_recoil_multiplier(multiplier: float):
	multiplier_recoil=multiplier

func create_health_bar():
	if health_bar_scene:
		health_bar = health_bar_scene.instantiate()
		add_child(health_bar)
		# Position above head
		health_bar.position = Vector3(0, 1.8, 0)  # Adjust based on character height
		
		# Initialize health bar
		health_bar.max_health = max_health
		health_bar.current_health = current_health
		health_bar.current_armor=defense_power
		health_bar.update_health_display()

func take_damage(damage: float):
	var damage_reduction = damage * (defense_power / 100.0)
	var actual_damage = damage - damage_reduction
	
	# Ensure at least 1 damage is taken (optional)
	actual_damage = max(actual_damage, 1.0)
	current_health -= actual_damage
	current_health = max(0, current_health)
	
	defense_power=max(defense_power-5,0);	
	health_bar.update_armor(defense_power)
	# Update health bar
	if health_bar:
		health_bar.update_health(current_health)
	
	# Check for death
	if current_health <= 0:
		die()
		
func heal(heal_amount: float):
	current_health += heal_amount
	current_health = min(current_health, max_health)
	
	if health_bar:
		health_bar.update_health(current_health)

# Energy and Water management
func use_energy(amount: float):
	current_energy -= amount
	current_energy = max(0, current_energy)
	update_speed_multipliers()

func use_water(amount: float):
	current_water -= amount
	current_water = max(0, current_water)
	update_speed_multipliers()

func add_energy(amount: float):
	current_energy += amount
	current_energy = min(current_energy, max_energy)
	update_speed_multipliers()

func add_water(amount: float):
	current_water += amount
	current_water = min(current_water, max_water)
	update_speed_multipliers()

func update_speed_multipliers():
	# Energy effect: more energy = faster movement
	if current_energy > 0:
		energy_speed_multiplier = 1.5  # 20% faster with energy
	else:
		energy_speed_multiplier = 1.0  # Normal speed without energy
	
	# Water effect: low water = slower movement
	if current_water <= 0:
		water_speed_multiplier = 0.5  # 50% slower when no water
	elif current_water < 30:  # Low water warning
		water_speed_multiplier = 0.7  # 30% slower when low water
	else:
		water_speed_multiplier = 1.0  # Normal speed with sufficient water

func get_effective_speed() -> float:
	return walk_speed * energy_speed_multiplier * water_speed_multiplier

func die():
	player_died.emit()
	# Add death logic here
	# Example: play death animation, respawn, etc.

func get_health_percentage() -> float:
	return current_health

func get_energy_percentage() -> float:
	return current_energy

func get_water_percentage() -> float:
	return current_water

@export var GameUI:CanvasLayer;
var last_click_time: float = 0.0
var double_click_threshold: float = 0.3
var click_count: int = 0

var is_mouse_held = true
var mouse_hold_timer = 0.0
var mouse_hold_duration = 0.5

func _input(event):
	if input_enabled:
		if CommonFunctions.is_mobile() or CommonFunctions.is_mobile_web():
			if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
				handle_mouse_click()
		else:
			if event is InputEventMouseMotion:
				rotate_player_toward_mouse()
			if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
				if event.pressed:
					is_mouse_held = true
				else:
					if current_weapon==4:
						fire_gun()
					if can_fire:
						fire_gun()
					is_mouse_held = false
			if event is InputEventKey and event.pressed:
				if event.keycode ==KEY_F:
					open_box()
				if event.keycode ==KEY_R:
					reload()
		if is_mouse_held and can_fire and auto_fire:
			fire_gun()

	else:
		if CommonFunctions.is_mobile() or CommonFunctions.is_mobile_web():
			pass
		else:
			if event is InputEventMouseMotion:
				rotate_player_toward_mouse()

func reload():
	if current_weapon==-1:
		return
	GameUI.reload(Reload_Time)
	temp_capacity[current_weapon]=min(current_bullet_amount,capacity[current_weapon]-1)
	get_tree().create_timer(Reload_Time).timeout
	
func mobile_continue_fire():
	if can_fire and auto_fire:
		fire_gun()
	
func handle_mouse_click():
	var current_time = Time.get_ticks_msec() / 1000.0
	
	if current_time - last_click_time > double_click_threshold:
		# First click or too much time passed - reset counter
		click_count = 1
	else:
		# Second click within threshold
		click_count += 1
	
	last_click_time = current_time
	
	# Handle single click immediately
	if click_count == 1 and can_fire:
		rotate_player_toward_mouse()
	
	# Check for double click after a short delay
	await get_tree().create_timer(double_click_threshold).timeout
	
	if click_count >= 2:
		fire_gun()
		click_count = 0  # Reset after handling double click



func open_box():
	if enable_next:
		parent = get_parent()
		if parent:
			is_paused=false
			parent.position=Vector3(0,0,0)
	else:
		if active_box and active_box.has_method("interact") and active_box.has_method("get_key_type"):
			if active_box.islock:
				unlock(active_box.get_key_type())
				return
			active_box.interact()
		else:
			GameUI.open_menu([])

func unlock(key_type:String):
	if key_type=="shop" or  key_type=="donation" or  key_type=="enemy_collectibles" or key_type=="character":
		return
	if keys[key_type]<=0:
		GameUI.alert(key_type)
	else:
		active_box.set_lockable()
		keys[key_type]=max(keys[key_type]-1,0)
	

func return_base():
		parent = get_parent()
		if parent:
			parent.set_physics_process(false)
			parent.set_process(false)
			#parent.global_position=Vector3(28,0,160)

var is_paused:bool=true

func set_paused(value:bool):
	is_paused=value

func _process(delta):
	# Handle fire rate cooldown
		
	if not can_fire:
		fire_timer += delta
		if fire_timer >= fire_rate:
			can_fire = true
			fire_timer = 0.0
	handle_camera_rotation(delta)
	
	if is_paused or not is_open:
		return
	# Handle energy and water depletion
	handle_energy_water_depletion(delta)
	handle_water_damage(delta)
	
		#if bullet_inventory[weapon_data[current_weapon]["bullet_type"]]==0:
			#current_weapon=-1
			#has_equipment=false
			#cleanWeapon()
			#if GameUI and GameUI.has_method("remove_mine"):
				#GameUI.remove_mine()
	# Handle water damage when water is 0

func handle_camera_rotation(delta):
	var camera_input = Vector2.ZERO
	
	# Get camera joystick input
	if Input.is_action_pressed("camera_right"):
		camera_input.x += 1
	if Input.is_action_pressed("camera_left"):
		camera_input.x -= 1
	if Input.is_action_pressed("camera_up"):
		camera_input.y += 1
	if Input.is_action_pressed("camera_down"):
		camera_input.y -= 1
	
	# Only rotate if there's input
	if camera_input.length() > 0:
		rotate_player_toward_direction(camera_input)

func rotate_player_toward_direction(direction: Vector2):
	var camera = get_viewport().get_camera_3d()
	if not camera:
		return
	
	# Convert 2D input direction to 3D world direction
	var camera_forward = -camera.global_transform.basis.z
	var camera_right = camera.global_transform.basis.x
	
	# Create a direction vector based on camera orientation
	var world_direction = (camera_forward * direction.y + camera_right * direction.x)
	world_direction.y = 0  # Keep it horizontal
	world_direction = world_direction.normalized()
	
	if world_direction.length() > 0.1:
		# Calculate target angle
		var target_angle = atan2(world_direction.x, world_direction.z)
		
		# Smoothly rotate toward target direction
		var rotation_speed = 8.0  # Adjust for faster/slower rotation
		rotation.y = lerp_angle(rotation.y, target_angle, rotation_speed * get_process_delta_time())

func handle_energy_water_depletion(delta):
	energy_water_timer += delta
	
	# Decrease energy and water by 2% per second
	if energy_water_timer >= 15.0:  # Every 15 second
		var energy_depletion = max_energy * 0.02  # 2% of max energy
		var water_depletion = max_water * 0.02    # 2% of max water
		
		use_energy(energy_depletion)
		use_water(water_depletion)
		
		energy_water_timer = 0.0
	if defense_power<=0:
		changeType(8,100)
		Caps[0].visible=false
		# Debug output (optional)
		#print("Energy: ", current_energy, " Water: ", current_water)

func handle_water_damage(delta):
	if current_water <= 0:
		water_damage_timer += delta
		
		# Take 3 damage per second when water is 0
		if water_damage_timer >= 1.0:
			take_damage(3)
			water_damage_timer = 0.0
	else:
		water_damage_timer = 0.0

func toggle_mouse_capture():
	if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	else:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _physics_process(delta):
	# Update current speed based on energy and water
	current_speed = get_effective_speed()
	if input_enabled and is_open:
		handle_movement(delta)
		handle_jump()
		apply_gravity(delta)
		update_animations()
		move_and_slide()

func get_money()->int:
	return money


func update_animations():
	if not animation_player:
		return
	
	# Check if currently playing roll animation
	var current_anim = animation_player.current_animation
	if (current_anim == "Anim_lib/roll" or current_anim == "Anim_lib/rollwithequipment") and animation_player.is_playing():
		return
	if is_moving:
		if has_equipment:
			play_animation("Anim_lib/runwithequipment")
		else: 
			play_animation("Anim_lib/run")
	else:		
		if has_equipment: 
			play_animation("Anim_lib/idlewithequipment")
		else: 
			play_animation("Anim_lib/idle")

func play_animation(animation_name: String):
	if not animation_player:
		return
		
	if animation_player.has_animation(animation_name):
		var current_animation = animation_player.current_animation
		
		if current_animation != animation_name:
			# Crossfade between animations (0.1 second blend)
			animation_player.play(animation_name)
			animation_player.advance(0.0)  # Reset to start

func handle_movement(delta):
	var input_dir = Vector3.ZERO
	
	# Get input direction relative to player's facing direction
	if Input.is_action_pressed("move_forward"):
		input_dir += Vector3.FORWARD  # Forward in player's direction
	if Input.is_action_pressed("move_back"):
		input_dir += Vector3.BACK   # Backward in player's direction
	if Input.is_action_pressed("move_left"):
		input_dir += Vector3.LEFT   # Left in player's direction
	if Input.is_action_pressed("move_right"):
		input_dir += Vector3.RIGHT   # Right in player's direction
	
	input_dir = input_dir.normalized()
	
	# Check if player is moving
	is_moving = input_dir != Vector3.ZERO and is_on_floor()
	
	# Calculate target velocity
	var target_velocity = input_dir * current_speed
	
	# Apply acceleration/deceleration
	var control = air_control if not is_on_floor() else 1.0
	
	if input_dir != Vector3.ZERO:
		# Accelerate
		velocity.x = move_toward(velocity.x, target_velocity.x, acceleration * delta * control)
		velocity.z = move_toward(velocity.z, target_velocity.z, acceleration * delta * control)
	else:
		# Decelerate
		velocity.x = move_toward(velocity.x, 0, deceleration * delta * control)
		velocity.z = move_toward(velocity.z, 0, deceleration * delta * control)

func handle_jump():
	if Input.is_action_just_pressed("jump") and is_on_floor():
		# Play roll animation instead of regular jump
		if has_equipment:
			play_animation("Anim_lib/rollwithequipment")
		else:
			play_animation("Anim_lib/roll")
		# Move forward while rolling
		var roll_force = transform.basis.z * current_speed * 1.5
		velocity.x = roll_force.x
		velocity.z = roll_force.z
		if Audio_player.playing:
			Audio_player.stop()
		Audio_player.play()
		# Small upward force for the roll
		velocity.y = jump_velocity * 0.3

func apply_gravity(delta):
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = max(velocity.y, -gravity * delta)
func set_profile_edit(flag:bool):
	is_edit=flag
var is_edit:bool=false
func rotate_player_toward_mouse():
	if not is_open:
		return
	var mouse_pos = get_viewport().get_mouse_position()
	var camera = get_viewport().get_camera_3d()
	
	if camera:
		# Create a horizontal plane at player's height
		var plane = Plane(Vector3.UP, global_position.y)
		
		# Cast ray from camera through mouse position
		var from = camera.project_ray_origin(mouse_pos)
		var ray_dir = camera.project_ray_normal(mouse_pos)
		var to = from + ray_dir * 1000.0
		
		# Find intersection with horizontal plane
		var intersection = plane.intersects_ray(from, to)
		
		if intersection:
			# Calculate direction from player to intersection point
			var look_direction = intersection - global_position
			look_direction.y = 0  # Keep it horizontal
			
			if look_direction.length() > 0.1:
				# Calculate angle using atan2
				var target_angle = atan2(look_direction.x, look_direction.z)
				
				# Apply rotation
				rotation.y = target_angle
				if is_edit:
					if transform.basis.z.z < 0:
						rotation.y += PI

func fire_gun():
	if not is_open:
		return
	if not has_equipment:
		return
	if not can_fire:
		return
	
	if not has_ammo_for_current_weapon():
		return
	# Use one bullet
	if not use_bullet():
		return
	can_fire = false
	if current_weapon==9:
		var mine=mine_scene.instantiate()
		get_parent().add_child(mine)
		set_mine_position(mine)
		return
	elif current_weapon==10:
		var grenade=current_grenade.instantiate()
		get_parent().add_child(grenade)
		set_grenade_position(grenade)
		return
		
	if temp_capacity[current_weapon]<=0:
		reload()
		return
	# Start fire cooldown

	
	# Create muzzle flash effect
	create_muzzle_flash()
	
	# Create bullet

	
	if bullet_scene:
		var bullet = bullet_scene.instantiate()
		get_parent().add_child(bullet)
		bullet.set_bullet(current_weapon)
		# Set bullet to go exactly where mouse points
		set_bullet_to_crosshair(bullet)
		
		# Set bullet damage
		if bullet.has_method("set_damage"):
			bullet.set_damage(gun_damage,true)
			
	SoundManager.play_sound(SoundManager.SoundType.SHOOT, global_position, 1.0, 0.0, false, null)
	# Add recoil effect
	add_recoil()

func set_mine_position(mine:Node3D):
	mine.global_position=global_position

func set_grenade_position(grenade:Node3D):
	var target_position = global_position + (transform.basis.z * 8)
	target_position.y = 0
	grenade.global_position=target_position

func get_bullet_count_for_weapon(weapon_id: int) -> int:
	if weapon_id in weapon_data:
		var bullet_type = weapon_data[weapon_id]["bullet_type"]
		return bullet_inventory.get(bullet_type, 0)
	return 0

func set_bullet_to_crosshair(bullet: Node3D):
	var mouse_pos = get_viewport().get_mouse_position()
	var camera = get_viewport().get_camera_3d()
	
	if camera:
		# Get the gun's firepoint position
		var fire_position = get_bullet_start_position()
		bullet.global_position = fire_position
		var fire_direction;
		#if CommonFunctions.is_mobile() or CommonFunctions.is_mobile_web():
			#fire_direction=transform.basis.z
		#else:
		var target_position = get_exact_mouse_world_position(mouse_pos, camera, fire_position.y)
		fire_direction= (target_position - fire_position).normalized()
		
		# Set bullet velocity towards the target point
		bullet.set_velocity(fire_direction * bullet_speed)
		
		# Make bullet face the firing direction
		bullet.look_at(fire_position + fire_direction, Vector3.UP)

func get_exact_mouse_world_position(mouse_pos: Vector2, camera: Camera3D, target_height: float) -> Vector3:
	# Method 1: Use camera's distance to calculate proper scaling
	var from = camera.project_ray_origin(mouse_pos)
	var ray_dir = camera.project_ray_normal(mouse_pos)
	
	# Calculate how far along the ray we need to go to reach the target height
	var height_diff = target_height - from.y
	var distance_to_plane = height_diff / ray_dir.y
	
	# If ray is pointing downward (negative Y), use absolute value
	if ray_dir.y != 0:
		var intersection_distance = abs(distance_to_plane)
		var target_point = from + (ray_dir * intersection_distance)
		return target_point
	else:
		# If ray is horizontal, use a point far away at target height
		var distance = 1000.0
		var far_point = from + ray_dir * distance
		return Vector3(far_point.x, target_height, far_point.z)

func get_bullet_start_position() -> Vector3:
	if gun and gun.visible:
		# Look for specific fire point nodes
		var fire_point_names = ["FirePoint", "Muzzle", "Barrel"]
		for point_name in fire_point_names:
			var point = gun.find_child(point_name)
			if point:
				return point.global_position
		
		# If no fire point found, use gun position with forward offset
		var gun_forward = -gun.global_transform.basis.z
		return gun.global_position + (gun_forward * 0.5)
	else:
		# No gun model - use player's position with forward offset
		var player_forward = -transform.basis.z
		return global_position + Vector3(0, 1.5, 0) + (player_forward * 1.0)
		
func create_muzzle_flash():
	if not muzzle_flash_scene:
		push_error("Muzzle flash scene not loaded!")
		return
	var muzzle_flash = muzzle_flash_scene.instantiate()
	get_parent().add_child(muzzle_flash)
	# Position at gun barrel
	muzzle_flash.global_position = get_bullet_start_position()
	
	# Play the effect
	if muzzle_flash.has_method("play"):
		muzzle_flash.play()
	else:
		# Fallback: manually start particles
		var particles = muzzle_flash.find_child("GPUParticles3D")
		if particles:
			particles.emitting = true

func create_equip_flash():
	pass

		
func add_recoil():
	var recoil_force = transform.basis.z * -2.0 * multiplier_recoil  # Opposite of firing direction
	velocity += recoil_force

func play_gun_sound():
	# Add your sound effect logic here
	pass


func changeColor(type:int,color:Color):
	match type:
		0:
			var eye_material = left_eye.get_surface_override_material(0)
			if eye_material:
				eye_material.albedo_color=color
			var right_eye_material = right_eye.get_surface_override_material(0)
			if right_eye_material and right_eye_material != eye_material:
				right_eye_material.albedo_color = color
		1:
			if CrestArray.size() > 1:
				var crest_material=CrestArray[1].get_surface_override_material(0)
				if crest_material:
					crest_material.albedo_color=color
		2:
			if BeakArray.size() > 0:
				var beak_material=BeakArray[0].get_surface_override_material(0)
				if beak_material:
					beak_material.albedo_color=color
		3:
			if LeftWing.size() > 0:
				var wing_material=LeftWing[0].get_surface_override_material(0)
				if wing_material:
					wing_material.albedo_color=color
		4:
			if TailArray.size() > 0:
				var tail_material=TailArray[0].get_surface_override_material(0)
				if tail_material:
					tail_material.albedo_color=color
		6:
			var body_material=body.get_surface_override_material(0)
			if body_material:
				body_material.albedo_color=color

func cleanWeapon():
	for weapon in Weapones:
		weapon.visible = false	

func cleanClothes():
	for cloth in Clothes:
		cloth.visible = false
		
func changeSize(type:int, value:float):
	match type:
		0:
			left_eye.scale.x=value;
			left_eye.scale.y=value;
			right_eye.scale.x=value;
			right_eye.scale.y=value;
		3:
			Left_wing.scale.x=value;
			Left_wing.scale.y=value;
			Right_wing.scale.x=value;
			Right_wing.scale.y=value;
		4:
			Tail.scale.x=value;
			Tail.scale.y=value;

func changeHeight(type:int,value:float):
	match type:
		0:
			left_eye.position.z=value;
			right_eye.position.z=value;
		2:
			Beak.position.y=value
			
func changeSpacing(type:int,value:float):
	match type:
		0:
			left_eye.rotation.z=value/100;
			right_eye.rotation.z=-1.0*value/100

func cleanwing():
	for i in range(LeftWing.size()):
		if i < LeftWing.size():
			LeftWing[i].visible=false
	for i in range(RightWing.size()):
		if i < RightWing.size():
			RightWing[i].visible=false
		
func clean_crest():
	for i in range(CrestArray.size()):
		if i < CrestArray.size():
			CrestArray[i].visible=false

func clean_beak():
	for i in range(BeakArray.size()):
		if i < BeakArray.size():
			BeakArray[i].visible=false

func clean_tail():
	for i in range(TailArray.size()):
		if i < TailArray.size():
			TailArray[i].visible=false

func clean_claw():
	for i in range(ClawArrayL.size()):
		if i < ClawArrayL.size():
			ClawArrayL[i].visible=false
	for i in range(ClawArrayR.size()):
		if i < ClawArrayR.size():
			ClawArrayR[i].visible=false
		
func changeType(type:int,value:float):
	match type:
		1:
			clean_crest()
			if value >= 0 and value < CrestArray.size():
				CrestArray[value].visible=true
		2:
			clean_beak()
			if value >= 0 and value < BeakArray.size():
				BeakArray[value].visible=true
		3:
			cleanwing()
			if value >= 0 and value < LeftWing.size():
				LeftWing[value].visible=true
				RightWing[value].visible=true
		4:
			clean_tail()
			if value >= 0 and value < TailArray.size():
				TailArray[value].visible=true
		5:
			clean_claw()
			if value >= 0 and value < ClawArrayL.size():
				ClawArrayL[value].visible=true
				ClawArrayR[value].visible=true
		8:
			cleanClothes()
			if value >= 0 and value < Clothes.size() and value<100:
				Clothes[value].visible=true
		7:
			cleanWeapon()
			if value >= 0 and value < Weapones.size():
				Weapones[value].visible=true


func enable_nextlevel(isenable:bool):
	enable_next=isenable
	GameUI.set_visible_box(isenable,enable_next,false)
