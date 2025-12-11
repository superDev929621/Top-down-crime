extends CharacterBody3D
signal player_died

@export var walk_speed: float = 6
@export var acceleration: float = 10.0
@export var deceleration: float = 15.0
@export var jump_velocity: float = 4.5
@export var air_control: float = 0.3
@export var muzzle_flash_scene: PackedScene
@export var equip_scene: PackedScene
@export var bullet_scene: PackedScene
@export var mine_scene: PackedScene
@export var current_grenade: PackedScene
@export var fire_rate: float = 0.1  # Time between shots
@export var bullet_speed: float = 50.0
@export var gun_damage: int = 10
@onready var Audio_player:AudioStreamPlayer3D=$AudioStreamPlayer3D
@export var Clothes: Array[Node3D] = []
@export var Weapones:Array[Node3D]=[]
@export var Caps:Array[MeshInstance3D]=[]
@export var input_enabled: bool = false

@export var max_health:float =100.0
@export var health_bar_scene:PackedScene

# Energy and Water properties
@export var max_energy: float = 100.0
@export var max_water: float = 100.0

var character_node:Character
var character_data={
	"resource": "white_woman_shorts",
	"target_name": "red and blue",
	"colors": {
		"top": "#2D65A6", "bottom": "#A7DAFF", "shoes": "#F7EADA", "skin": "#FFAC00", "hair": "#333333"
	}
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

var circle_mesh_instance:MeshInstance3D;
var is_loading:bool=false
var temp_capacity:Array[int]=[0,0,0,0,0,0,0,0,0,0,0]
var capacity:Array[int]=[0,0,0,0,0,0,0,0,0,0,0]
var Reload_Time:float=0.0

@export var GameUI:CanvasLayer;
var last_click_time: float = 0.0
var double_click_threshold: float = 0.3
var click_count: int = 0

var is_mouse_held = true
var mouse_hold_timer = 0.0
var mouse_hold_duration = 0.5

var input_vector := Vector2.ZERO
var was_in_air := false
var is_paused:bool=true
var is_edit:bool=false

func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	# Start with input disabled
	input_enabled = false
	money=150
	# Get animation player if not assigned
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
	_create_character()
	
func _create_character():
	# Create character model
	character_data=Character.get_character_for_role("player")
	if character_data.has("resource"):
		var char_name=character_data["resource"]
		var character_resource := "res://characters/characters/%s/%s.tscn" % [char_name, char_name]
		var _node=load(character_resource).instantiate()
		add_child(_node)
		character_node = _node
	
	# Wait for next frame to ensure character is fully initialized
	await get_tree().process_frame
	
	# Now initialize character
	if character_node:
		character_node._initialize_animation_tree()
		character_node.scale=Vector3(1.3,1.3,1.3)
		character_node.rotate(Vector3(0,1,0),-PI)
		character_node.load_and_apply_colors(character_data)
		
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
	circle_mesh_instance.global_position = global_position-transform.basis.z * 8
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


func cleanWeapon():
	character_node.clean_weapon()

func cleanClothes():
	character_node.clear_cloth()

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
		0: {"bullet_type": "5.45mm", "capacity": 30,"damage":16,"Reload_Time": 3, "Shoot_Speed":1,"bullet_speed":118,"auto_fire":true},      # refer_id: ?
		1: {"bullet_type": "10mm", "capacity": 18,"damage":11,"Reload_Time": 1.2, "Shoot_Speed":0.7,"bullet_speed":75,"auto_fire":true},       # refer_id: 1
		2: {"bullet_type": "5.44mm", "capacity": 20,"damage":14,"Reload_Time": 4, "Shoot_Speed":1.25,"bullet_speed":107,"auto_fire":true},      # refer_id: 2
		3: {"bullet_type": "12.25mm", "capacity": 30,"damage":15,"Reload_Time": 2, "Shoot_Speed":1.3,"bullet_speed":110,"auto_fire":true},     # refer_id: 3
		4: {"bullet_type": "7.62mm", "capacity": 10,"damage":38,"Reload_Time": 3.5, "Shoot_Speed":0.83,"bullet_speed":93,"auto_fire":false},      # refer_id: 4
		5: {"bullet_type": "9mm", "capacity": 8,"damage":10,"Reload_Time": 1.8, "Shoot_Speed":0.6,"bullet_speed":79,"auto_fire":false},      # refer_id: 4
		6: {"bullet_type": "9mm", "capacity": 8,"damage":10,"Reload_Time": 1.8, "Shoot_Speed":0.6,"bullet_speed":79,"auto_fire":false},         # refer_id: 6
		7: {"bullet_type": "6.4mm", "capacity": 30,"damage":12.5,"Reload_Time": 2.7, "Shoot_Speed":1.4,"bullet_speed":102,"auto_fire":true},       # refer_id: 7
		8: {"bullet_type": "11mm", "capacity": 32,"damage":10,"Reload_Time": 3.3, "Shoot_Speed":1.42,"bullet_speed":75,"auto_fire":true},      # refer_id: 8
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
		fire_rate=1/(3*weapon_data[weapon_id].get("Shoot_Speed",1))
		bullet_speed=weapon_data[weapon_id].get("bullet_speed",10)
		auto_fire=weapon_data[weapon_id].get("auto_fire",false)
		# Update visual representation
		character_node.set_weapon(current_weapon)
		has_equipment = true
		if circle_mesh_instance!=null:
			remove_circle_effect()
		if weapon_id==10:
			create_circle_effect()

		# Update bullet information
		update_current_bullet_amount()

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
	character_node.set_cloth(id)
	update_defense_power()

func set_cap_defense(id:int,value: float):
	cap_defense = value
	character_node.set_cap(id)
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
	#changeType(7,current_weapon)// change weapon
	character_node.set_weapon(current_weapon)
	has_equipment=true
	var bullet_type = weapon_data[current_weapon]["bullet_type"]
	var capacity = weapon_data[current_weapon]["capacity"]
	bullet_inventory[bullet_type]+=capacity
	fire_rate=1/(3*weapon_data[current_weapon].get("Shoot_Speed",1))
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
		health_bar.position = Vector3(0, 3, 0)  # Adjust based on character height
		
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

func die():	
	character_node.transition_to(Character.States.DYING)
	get_tree().create_timer(5.0).timeout
	player_died.emit()
	#player_died.emit()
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



func get_health_percentage() -> float:
	return current_health

func get_energy_percentage() -> float:
	return current_energy

func get_water_percentage() -> float:
	return current_water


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
	if Audio_player.playing:
		Audio_player.stop()
	Audio_player.play(0.0)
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


var preserve_location=Vector3.ZERO
func open_box():
	character_node.transition_to(character_node.States.IDLE)
	if enable_next:
		parent = get_parent()
		if parent:
			is_paused=false
			parent.position=CommonFunctions.temp_location
			global_position=CommonFunctions.temp_location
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
	if defense_power<=40 and defense_power>10:
		character_node.clean_cap()
	elif defense_power<10:
		character_node.clean_cloth()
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

func get_money()->int:
	return money

func set_profile_edit(flag:bool):
	is_edit=flag

func toggle_mouse_capture():
	if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	else:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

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
	if character_node:
		character_node.transition_to(character_node.States.ATTACK)
	add_recoil()

func set_mine_position(mine:Node3D):
	mine.global_position=global_position

func set_grenade_position(grenade:Node3D):
	var target_position = global_position + (-transform.basis.z * 8)
	target_position.y = 0
	grenade.global_position=target_position

func get_bullet_size_for_weapon(weapon_id: int)->String:
	if weapon_id in weapon_data:
		var bullet_type = weapon_data[weapon_id]["bullet_type"]
		return bullet_type
	return ""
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
		#else
		var target_position = get_exact_mouse_world_position(mouse_pos, camera, fire_position.y-1)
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
	return character_node.get_firepoint()
	##if gun and gun.visible:
		### Look for specific fire point nodes
		##var fire_point_names = ["FirePoint", "Muzzle", "Barrel"]
		##for point_name in fire_point_names:
			##var point = gun.find_child(point_name)
			##if point:
				##return point.global_position
		##
		### If no fire point found, use gun position with forward offset
		##var gun_forward = -gun.global_transform.basis.z
		##return gun.global_position + (gun_forward * 0.5)
	##else:
		### No gun model - use player's position with forward offset
		#var player_forward = -transform.basis.z
		#return global_position + Vector3(0, 1.5, 0) + (player_forward * 1.0)
		#pass
func enable_nextlevel(isenable:bool):
	enable_next=isenable
	GameUI.set_visible_box(isenable,enable_next,false)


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


func add_recoil():
	var recoil_force = transform.basis.z * -2.0 * multiplier_recoil  # Opposite of firing direction
	velocity += recoil_force

func _physics_process(delta: float) -> void:
	if not character_node:
		return
	
	# Update current speed based on energy and water
	current_speed = get_effective_speed()
	
	if input_enabled and is_open:
		handle_movement(delta)
		# handle_jump() - Commented out as it might conflict with character animation
		apply_gravity(delta)
		# update_animations() - Not needed for human character
		handle_animation_state()
		move_and_slide()

func apply_gravity(delta):
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = max(velocity.y, -gravity * delta)

func handle_input() -> void:
	input_vector = Input.get_vector("move_left", "move_right", "move_forward", "move_back")

func rotate_player_toward_mouse():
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
				rotation.y = target_angle+PI


func handle_movement(delta: float) -> void:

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

	# --- 3. SMOOTH ACCEL/DECEL ---
	var control := air_control if not is_on_floor() else 1.0
	var target_velocity = input_dir * current_speed

	velocity.x = move_toward(velocity.x, target_velocity.x, acceleration * delta * control)
	velocity.z = move_toward(velocity.z, target_velocity.z, acceleration * delta * control)

	# --- 4. GRAVITY ---
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		if velocity.y < 0:
			velocity.y = 0

	# --- 5. JUMP ---
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = 7
		character_node.transition_to(Character.States.JUMP)

	 #--- 6. SEND CLEAN ANIMATION DIRECTION ---
	if character_node:
		character_node.set_move_direction(input_dir, current_speed)




func handle_animation_state() -> void:
	if not character_node or not character_node.has_method("transition_to"):
		return
	if not character_node._playback:
		return
	var on_floor = is_on_floor()
	var horizontal_speed = Vector3(velocity.x, 0, velocity.z).length()

	# --- 1. Handle air state ---
	if not on_floor:
		was_in_air = true
		character_node.transition_to(Character.States.AIR)
		return

	# --- 2. Landing detection ---
	if was_in_air and on_floor:
		was_in_air = false
		character_node.transition_to(Character.States.LAND)
		return

	# --- 3. Ground states ---
	if horizontal_speed > 0.1:
		character_node.transition_to(Character.States.RUN)
	else:
		character_node.transition_to(Character.States.IDLE)
