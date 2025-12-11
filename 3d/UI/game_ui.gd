extends CanvasLayer
signal open
signal close
signal close_window

@export var my_busket: Array[Button] = []
@export var Collectible: Array[Button] = []
@export var MediumPanels: Array[Panel] = []
@onready var displayInfo: RichTextLabel = $VBoxContainer/MediumBar/Panel2/VBoxContainer/RichTextLabel
@onready var water_bar:Control=$VBoxContainer/BottomBar/Water/TextureProgressBar
@onready var energy_bar:Control=$VBoxContainer/BottomBar/Energy/TextureProgressBar
@onready var health_bar:Control=$VBoxContainer/BottomBar/HealthBar/VBoxContainer/ProgressBar
@onready var armor_bar:Control=$VBoxContainer/BottomBar/HealthBar/VBoxContainer/ProgressBar2
@onready var health_label:Label=$VBoxContainer/BottomBar/HealthBar/VBoxContainer2/Label
@onready var armor_label:Label=$VBoxContainer/BottomBar/HealthBar/VBoxContainer2/Label2
@export var ActiveTools:Array[Button]=[]
@export var Static_Equipment:Array[Button]=[]
@export var keys:Array[Button]=[]
@onready var Score_bar:ProgressBar=$VBoxContainer/TopBar/VBoxContainer/HBoxContainer/ProgressBar
@onready var Score_badge:TextureRect=$VBoxContainer/TopBar/VBoxContainer/HBoxContainer/TextureRect
@onready var money_bar:ProgressBar=$VBoxContainer/TopBar/VBoxContainer/HBoxContainer2/moneybar
@onready var money_badge:TextureRect=$VBoxContainer/TopBar/VBoxContainer/HBoxContainer2/TextureRect
@onready var price_label:Label=$VBoxContainer/TopBar/VBoxContainer2/Price
@onready var kill_label:Label=$VBoxContainer/TopBar/VBoxContainer2/kill
@onready var buy_button:Button=$VBoxContainer/MediumBar/Panel2/VBoxContainer/Button
@onready var sell_button:Button=$VBoxContainer/MediumBar/Panel2/VBoxContainer/Button2
@onready var move_joystick:VirtualJoystick=$"Virtual Joystick"
@onready var rotate_joystick:VirtualJoystick=$"Virtual Joystick2"
@onready var Open_box:Button=$VBoxContainer/MediumBar/OpenBox
@onready var Audio_player:AudioStreamPlayer2D=$AudioStreamPlayer2D
@onready var Help_panel:Panel=$Panel
@onready var Help_button:Button=$VBoxContainer/TopBar/HelpButton
@onready var close_button:Button=$VBoxContainer/TopBar/CloseBox
@onready var minimap: Control=$VBoxContainer/MediumBar/quest/Minimap
@onready var questLayout1:HBoxContainer=$VBoxContainer/MediumBar/quest/HBoxContainer
@onready var questLayout2:HBoxContainer=$VBoxContainer/MediumBar/quest/HBoxContainer2
@onready var questLayout3:HBoxContainer=$VBoxContainer/MediumBar/quest/HBoxContainer3
@onready var close_quest:Button=$VBoxContainer/MediumBar/quest/close_quest
@onready var open_quest:Button=$VBoxContainer/MediumBar/quest/open_quest
@onready var quest_title:Label=$VBoxContainer/MediumBar/quest/HBoxContainer/quest_title
@onready var quest_content:Label=$VBoxContainer/MediumBar/quest/HBoxContainer2/quest_content
@export var quest_content_approved:Array[TextureRect]=[]
@onready var quest:VBoxContainer=$VBoxContainer/MediumBar/quest
@onready var fire_button:Button=$VBoxContainer/BottomBar/Fire_button
var current_static_equipment_selected: int = -1
var IsShop=false
var Amount = 8
var Bag_size = 8
var collect_data = []
var bucket_data = []
var buttons: Array[Button] = []
var current_index = -1
var bucket_index = -1
var texture_rect: TextureRect
var player: CharacterBody3D

# Track currently selected buttons
var current_collectible_selected: int = -1
var current_busket_selected: int = -1

# StyleBox for selected state
var selected_stylebox: StyleBoxFlat

# Double click detection
var last_click_time: float = 0.0
var double_click_threshold: float = 0.3  # 300ms for double click
var last_clicked_button: Button = null
var last_click_type: String = ""  # "collectible" or "busket"
var equipped_weapon_slots: Array = []  
var tempStylebox:StyleBoxFlat
var money_needed_for_victory=0
var needed_score=0
var quest_index=0
var data=[
	{"money":1000,"kill":10,  "description":"Kill 10 enemies \nEarn $1,000"},
	{"money":3000,"kill":30,  "description":"kill 30 enemies \nEarn $3000"},
	{"money":5000,"kill":50,  "description":"kill 50 enemies \nEarn $5000"},
	{"money":8000,"kill":80,  "description":"kill 80 enemies \nEarn $8000"},
	{"money":10000,"kill":100, "description":"kill 100 enemies \nEarn $10000"}
	]
	
func _init():
	current_static_equipment_selected= -1
	IsShop=false
	Amount = 8
	Bag_size = 8
	collect_data = []
	bucket_data = []
	current_index = -1
	bucket_index = -1
	current_collectible_selected = -1
	current_busket_selected = -1
	last_click_time = 0.0
	double_click_threshold = 0.3
	last_click_type = "" 
	equipped_weapon_slots = []  
	money_needed_for_victory=0
	needed_score=0
	quest_index=0
	load_data()
	initialize_bucket_data()
	money_needed_for_victory=0
	needed_score=0
	equipped_weapon_slots.resize(Static_Equipment.size())
	for i in range(equipped_weapon_slots.size()):
		equipped_weapon_slots[i] = -1
		
func set_visible_box(flag:bool,IsNotBox:bool,islock:bool):
	var texture_rect = Open_box.get_node_or_null("TextureRect")
	if not texture_rect:
		return
	if not flag:
		if ResourceLoader.exists("res://icons/_open.png"):
			texture_rect.texture = load("res://icons/box.png")
	else:
		if IsNotBox:
			if ResourceLoader.exists("res://icons/_exit.png"):
				texture_rect.texture = load("res://icons/_exit.png")
		else:
			if islock:
				if ResourceLoader.exists("res://icons/unlock.png"):
					texture_rect.texture = load("res://icons/unlock.png")				
			else:
				if ResourceLoader.exists("res://icons/_open.png"):
					texture_rect.texture = load("res://icons/_open.png")

func update_score(current_score:int, score_needed_for_victory:int,money:int):
	Score_bar.max_value=score_needed_for_victory
	Score_bar.value=current_score
	kill_label.text="Kill:"+str(current_score)+"/"+str(score_needed_for_victory)
	money_needed_for_victory=money
	needed_score=score_needed_for_victory
	


func _ready():
	player = get_tree().get_first_node_in_group("player")
	create_selected_stylebox()
	connect_all_buttons()
	load_data()
	initialize_bucket_data()
	money_needed_for_victory=0
	needed_score=0
	clean_approved()
	quest_content.text=data[0].get("description","")
	if CommonFunctions.is_mobile() or CommonFunctions.is_mobile_web():
		move_joystick.visible=true
		move_joystick.process_mode=Node.PROCESS_MODE_INHERIT	
		rotate_joystick.visible=true
		rotate_joystick.process_mode=Node.PROCESS_MODE_INHERIT
		fire_button.visible=true
	else:
		move_joystick.visible=false
		move_joystick.process_mode=Node.PROCESS_MODE_DISABLED
		rotate_joystick.visible=false
		rotate_joystick.process_mode=Node.PROCESS_MODE_DISABLED		
		set_open_tip(true)		
		fire_button.visible=false
		#Open_box.visible=false
		
	equipped_weapon_slots.resize(Static_Equipment.size())
	for i in range(equipped_weapon_slots.size()):
		equipped_weapon_slots[i] = -1  # -1 means no weapon
	
#	setup_minimap()	
# Add this function to check if gun already exists in Static_Equipment




func set_minimap_visible(visible_flag: bool):
	if minimap:
		minimap.visible =visible_flag
		
func gun_already_exists(gun_id: int) -> bool:
	return equipped_weapon_slots.has(gun_id)	

# Add this function to get bullet amount from player
func get_bullet_amount_for_gun(gun_id: int) -> int:
	if not player or not player.has_method("get_bullet_count_for_weapon"):
		return 0
	
	return player.get_bullet_count_for_weapon(gun_id)
func set_shop(flag:bool):
	IsShop=flag
	buy_button.visible=flag
	sell_button.visible=flag
	if flag:
		Amount=55
	else:
		Amount=8

func apply_item_to_player(item_type: String, item_id: int, item_data: Dictionary) -> bool:
	if Audio_player.playing:
		Audio_player.stop()
	Audio_player.play(0.0)
	if not player or not is_instance_valid(player):
		return false
	match item_type:
		"gun":
			if player.has_method("equip_weapon"):
				player.equip_weapon(item_id,item_data.get("damage",0.0))
				add_gun_to_static_equipment(item_id, item_data)
				return true
		"cloth":
			# Apply defense from vest
			if player.has_method("set_vest_defense"):
				var defense_value = item_data.get("defense_power", 0.0)
				player.set_vest_defense(item_id,defense_value)
				return true	
		"cap":
			# Apply defense from cap
			if player.has_method("set_cap_defense"):
				var defense_value = item_data.get("defense_power", 0.0)
				player.set_cap_defense(item_id, defense_value)
				return true	
		"bullet":
			if player.has_method("add_bullets"):
				var bullet_type = item_data.get("size", "").replace("mm", "mm").strip_edges()
				var bullet_count = item_data.get("Amount", 1) * item_data.get("Capacity", 1)
				player.add_bullets(bullet_type, bullet_count)
				# Update all bullet amount displays after adding bullets
				update_all_bullet_amounts()
				return true
		"key":
			if player.has_method("add_keys"):
				var key_type = item_data.get("key_type", "")
				player.add_keys(key_type)
				update_key_amount()
				return true
		"Food":
			if player.has_method("add_energy"):
				var energy_amount = item_data.get("energy", 0.0)
				player.add_energy(energy_amount)
			if player.has_method("add_water"):
				var water_amount = item_data.get("water", 0.0)
				player.add_water(water_amount)
			return true
		"medicine":
			if player.has_method("add_health"):
				var health_amount = item_data.get("recovery", 0.0)
				player.add_health(health_amount)
				return true
		"bag":
			var itemsize=item_data.get("size")
			Bag_size=max(itemsize,Bag_size)
			return true
		"money":
			if player.has_method("add_money"):
				var money=item_data.get("price")
				player.add_money(money)
				money_bar.value+=money
			return true
	return false

func add_gun_to_static_equipment(gun_id: int, gun_data: Dictionary):
	
	if gun_already_exists(gun_id):
		displayInfo.text = "Gun already equipped!"
		return
	var available_slot = find_available_static_equipment_slot()
	
	if available_slot != -1:
		clean_stylebox()
		change_stylebox_effect(Static_Equipment[available_slot])
		change_static_equipment_texture(available_slot, "gun", gun_id)
		update_bullet_amount_display(available_slot, gun_id)
		equipped_weapon_slots[available_slot] = gun_id
		displayInfo.text = "Gun equipped and added to slot " + str(available_slot + 1)
	else:
		displayInfo.text = "No available equipment slots!"

func update_bullet_amount_display(slot_index: int, gun_id: int):
	if slot_index >= Static_Equipment.size():
		return
	
	var button = Static_Equipment[slot_index]
	if not button:
		return
	
	# Get or create bullet amount label
	var bullet_label = button.get_node_or_null("bullet_amount")
	var bullet_size=""
	# Get bullet amount from player
	var bullet_amount = get_bullet_amount_for_gun(gun_id)
	if player and player.has_method("get_bullet_size_for_weapon"):
		bullet_size=player.get_bullet_size_for_weapon(gun_id)
	bullet_label.text = str(player.get_temp_capacity(gun_id))+"/"+str(bullet_amount)+"\n"+bullet_size
		
func find_available_static_equipment_slot() -> int:
	# Look for empty slot in Static_Equipment
	#for i in range(Static_Equipment.size()):
		#var texture_rect = Static_Equipment[i].get_node_or_null("TextureRect")
		#if not has_texture(texture_rect):
			#return i
	#return -1
	# Look for empty slot in Static_Equipment (where value is -1)
	for i in range(equipped_weapon_slots.size()):
		if equipped_weapon_slots[i] == -1:
			return i
	return -1
	
func change_static_equipment_texture(index: int, item_type: String, item_id: int):
	if index >= Static_Equipment.size():
		return
	
	var target_button = Static_Equipment[index]
	if not target_button:
		return
	
	var texture_rect = target_button.get_node_or_null("TextureRect")
	if not texture_rect:
		return
	
	var texture_path: String
	match item_type:
		"gun":
			texture_path = "res://icons/gun/%d.png" % item_id
		_:
			return
	
	if ResourceLoader.exists(texture_path):
		texture_rect.texture = load(texture_path)
	else:
		texture_rect.texture = null

func update_all_bullet_amounts():
	for i in range(Static_Equipment.size()):
		var button = Static_Equipment[i]
		var texture_rect = button.get_node_or_null("TextureRect")
		
		if texture_rect and texture_rect.texture:
			# Extract gun ID from texture path
			var texture_path = texture_rect.texture.resource_path
			if "gun" in texture_path:
				var gun_id = extract_gun_id_from_path(texture_path)
				if gun_id != -1:
					update_bullet_amount_display(i, gun_id)

func update_key_amount():
	var arr=["ammo","food","cloth","medical","delivery","toolbox"]
	for i in range(0,arr.size()):
		update_key_display(arr[i],i)

func update_key_display(slot_index: String, key_id: int):
	if slot_index =="":
		return
	
	var button = keys[key_id]
	if not button:
		return
	
	# Get or create bullet amount label
	var key_label = button.get_node_or_null("Label")
	
	key_label.text = str(player.get_key_amount(slot_index))
	
func extract_gun_id_from_path(texture_path: String) -> int:
	# Path format: "res://icons/gun/X.png"
	var parts = texture_path.split("/")
	if parts.size() >= 2:
		var filename = parts[parts.size() - 1]  # "X.png"
		var id_str = filename.split(".")[0]     # "X"
		return id_str.to_int()
	return -1

func alert(id:String):
	var arr=["ammo","food","cloth","medical","delivery","toolbox"]
	for i in range(0,arr.size()):
		if arr[i]==id:
			var button=keys[i]
			var tween = get_tree().create_tween()
			tween.tween_property(button.get_node_or_null("TextureRect"),"visible",false,0.2)
			tween.tween_property(button.get_node_or_null("TextureRect"),"visible",true,0.2)
			tween.tween_property(button.get_node_or_null("TextureRect"),"visible",false,0.2)
			tween.tween_property(button.get_node_or_null("TextureRect"),"visible",true,0.2)
			tween.tween_property(button.get_node_or_null("TextureRect"),"visible",false,0.2)
			tween.tween_property(button.get_node_or_null("TextureRect"),"visible",true,0.2)
		
func create_selected_stylebox():
	# Create a red border stylebox for selected state
	selected_stylebox = StyleBoxFlat.new()
	selected_stylebox.bg_color = Color.TRANSPARENT
	selected_stylebox.border_color = Color.RED
	selected_stylebox.border_width_left = 3
	selected_stylebox.border_width_top = 3
	selected_stylebox.border_width_right = 3
	selected_stylebox.border_width_bottom = 3
	selected_stylebox.corner_radius_top_left = 5
	selected_stylebox.corner_radius_top_right = 5
	selected_stylebox.corner_radius_bottom_right = 5
	selected_stylebox.corner_radius_bottom_left = 5
	
	tempStylebox=StyleBoxFlat.new()
	tempStylebox.bg_color=Color.TRANSPARENT
	tempStylebox.border_color = Color.WHITE
	tempStylebox.border_width_left = 3
	tempStylebox.border_width_top = 3
	tempStylebox.border_width_right = 3
	tempStylebox.border_width_bottom = 3
	tempStylebox.corner_radius_top_left = 5
	tempStylebox.corner_radius_top_right = 5
	tempStylebox.corner_radius_bottom_right = 5
	tempStylebox.corner_radius_bottom_left = 5

func _process(delta):
	# Update water and energy display every frame
	update_resource_display()
	update_all_bullet_amounts()
	update_key_amount()

func handle_double_click(button: Button, button_type: String, button_index: int):
	var current_time = Time.get_ticks_msec() / 1000.0
	
	# Check if this is a double click
	if (current_time - last_click_time < double_click_threshold and 
		last_clicked_button == button and 
		last_click_type == button_type):
		
		# Double click detected - perform action based on button type
		match button_type:
			"collectible":
				# Purchase to basket (like U key)
				var available_slot = find_available_button()
				if available_slot != -1:
					if IsShop==false:
						purchase_to_my_bucket(button_index, available_slot)
					else:
						displayInfo.text = "Please make purchases using only the Buy button.\n Automated purchases are not permitted."
				else:
					displayInfo.text = "Inventory full! No space available."
			
			"busket":
				# Apply to player and remove (like U key)
				add_to_toolbar(button_index)
		
		# Reset double click tracking
		last_click_time = 0.0
		last_clicked_button = null
		last_click_type = ""
	else:
		# First click - store information for potential double click
		last_click_time = current_time
		last_clicked_button = button
		last_click_type = button_type
func set_difficulty(health:float,damage:float):
	quest_title.text="Enemy Health:"+str(health*100)+"%\n"+"Enemy Damage:"+str(damage*100)+"%"
	
func update_resource_display():
	if player and is_instance_valid(player):
		check_approved()
		if water_bar:
			water_bar.value = player.get_water_percentage()
		if price_label:
			price_label.text="Cash:$"+str(player.get_money())
		if energy_bar:
			energy_bar.value =player.get_energy_percentage()
		if health_bar:
			health_bar.value=player.current_health
			health_label.text=str(player.current_health)+"/100"
		if armor_bar:
			armor_bar.value=player.defense_power
			armor_label.text=str(player.defense_power)+"/100"
		if money_badge:
			money_badge.visible=(player.get_money()>=money_needed_for_victory)
		
		if money_bar:
			money_bar.value=player.get_money()
		if Score_badge:
			Score_badge.visible=(Score_bar.value>=needed_score)



	
func clean_approved():
	for k in range(max(0,data.size())):
		quest_content_approved[k].visible=false
		
func check_approved():
	for i in range(max(0,data.size())):
		if data[i].get("kill",0)<=Score_bar.value and data[i].get("money",0)<=player.get_money():
			for k in range(i+1):
				quest_content_approved[k].visible=true
			quest_content.text=data[min(data.size()-1,i+1)].get("description","")
	
func initialize_bucket_data():
	if bucket_data.is_empty():
		for i in range(32):
			bucket_data.append({})

func load_data():
	if player and player.has_method("get_data"):
		var player_data = player.get_data()
		if player_data is Array:
			bucket_data = player_data
	update_bucket_ui()

func update_bucket_ui():
	for i in range(min(my_busket.size(), bucket_data.size())):
		var item = bucket_data[i]
		if item and item.has("type") and item.has("id"):
			change_texture(i, item.get("type", "unknown"), item.get("id", -1), true)
			
@onready var Reloading_ProgressBar:TextureProgressBar=$VBoxContainer/MediumBar/Reloading
func reload(duration:float):
	Reloading_ProgressBar.visible=true
	var tween = get_tree().create_tween()
	tween.tween_property(Reloading_ProgressBar,"value",100,duration-0.01)
	tween.tween_property(Reloading_ProgressBar,"value",0,0.01)
	get_tree().create_timer(duration).timeout
	
	
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:		# Number keys 1-8 for weapon selection
		if event.keycode >= KEY_1 and event.keycode <= KEY_8:
			var slot_index = event.keycode - KEY_1  # Convert to 0-7
			select_weapon_from_static_equipment(slot_index)
		if event.keycode == KEY_U:
			# If busket item is selected, add to ActiveToolBar/Static_Equipment
			if current_busket_selected != -1:
				add_to_toolbar(current_busket_selected)
			# If collectible is selected, purchase to basket
			elif current_index != -1:
				var available_slot = find_available_button()
				if available_slot != -1 and IsShop==false:
					purchase_to_my_bucket(current_index, available_slot)
				else:
					displayInfo.text = "Inventory full! No space available."
		
		elif event.keycode == KEY_X:
			#if current_static_equipment_selected != -1:
				#remove_from_static_equipment(current_static_equipment_selected)
			if current_busket_selected != -1:
				remove_from_basket(current_busket_selected)
			elif current_collectible_selected != -1:
				if IsShop==false:
					remove_from_collectible(current_collectible_selected)

func change_stylebox_effect(button:Button):
	if button:
		button.add_theme_stylebox_override("normal",selected_stylebox)
	else:
		button.add_theme_stylebox_override("normal",tempStylebox)

func clean_stylebox():
	for i in range(Static_Equipment.size()):
		Static_Equipment[i].add_theme_stylebox_override("normal",tempStylebox)

func select_weapon_from_static_equipment(slot_index: int):
	if slot_index < 0 or slot_index >= Static_Equipment.size():
		return
	current_static_equipment_selected=slot_index
	# Check if there's a weapon in this slot
	if equipped_weapon_slots[slot_index] != -1:
		var weapon_id = equipped_weapon_slots[slot_index]
		clean_stylebox()
		change_stylebox_effect(Static_Equipment[slot_index])
		# Tell player to equip this weapon
		if player and player.has_method("equip_weapon_by_id"):
			player.equip_weapon_by_id(weapon_id)
			displayInfo.text = "Selected weapon in slot " + str(slot_index + 1)
			
			# Visual feedback - highlight the selected weapon
			highlight_selected_weapon(slot_index)
		else:
			displayInfo.text = "Cannot equip weapon - player method missing"
	else:
		displayInfo.text = "No weapon in slot " + str(slot_index + 1)

	
func remove_mine():
	if current_static_equipment_selected!=-1:
		remove_from_static_equipment(current_static_equipment_selected)

func remove_from_static_equipment(slot_index: int):
	if slot_index < 0 or slot_index >= Static_Equipment.size():
		return
	
	if equipped_weapon_slots[slot_index] == -1:
		displayInfo.text = "Slot already empty!"
		return
	
	var weapon_id = equipped_weapon_slots[slot_index]
	
	# Remove from equipped weapons tracking
	equipped_weapon_slots[slot_index] = -1
	
	# Clear texture
	var button = Static_Equipment[slot_index]
	if button:
		var texture_rect = button.get_node_or_null("TextureRect")
		if texture_rect:
			texture_rect.texture = null
		
		# Clear bullet amount label
		var bullet_label = button.get_node_or_null("bullet_amount")
		if bullet_label:
			bullet_label.visible=false
		
		# Clear selection highlight
		clear_button_selection(button)
	
	# If player has this weapon equipped, unequip it
	if player and player.has_method("get_current_weapon"):
		if player.get_current_weapon() == weapon_id:
			player.unequip_weapon()
	
	# Clear selection tracking
	current_static_equipment_selected = -1
	
	displayInfo.text = "Weapon removed from equipment slot " + str(slot_index + 1)

func highlight_selected_weapon(slot_index: int):
	# Clear highlights from all Static_Equipment buttons
	for i in range(Static_Equipment.size()):
		var button = Static_Equipment[i]
		if button:
			clear_button_selection(button)
	
	# Highlight the selected weapon
	if slot_index < Static_Equipment.size():
		var selected_button = Static_Equipment[slot_index]
		if selected_button:
			set_button_selected(selected_button)
					
func add_to_toolbar(basket_index: int):
	if basket_index >= bucket_data.size():
		return
	
	var item = bucket_data[basket_index]
	if item.is_empty() or not item.has("type"):
		displayInfo.text = "No item selected or item is empty!"
		return
	
	var item_type = item.get("type", "unknown")
	var item_id = item.get("id", -1)
	
	# Apply item to player based on type
	if apply_item_to_player(item_type, item_id, item):
		if item_type!="tool":
			remove_from_basket(basket_index)
			displayInfo.text = "Item applied to player: " + item.get("description", "")
		else:
			displayInfo.text = "This item cannot be equipped by player."
	else:
		displayInfo.text = "Failed to apply item to player!"

func find_available_toolbar_slot(item_type: String) -> int:
	# Determine which toolbar to use based on item type
	if item_type == "gun" or item_type == "tool":
		# Look for empty slot in ActiveTools
		#for i in range(ActiveTools.size()):
			#var texture_rect = ActiveTools[i].get_node_or_null("TextureRect")
			#if not has_texture(texture_rect):
				#return i
	#else:
		# Look for empty slot in Static_Equipment
		for i in range(Static_Equipment.size()):
			var texture_rect = Static_Equipment[i].get_node_or_null("TextureRect")
			if not has_texture(texture_rect):
				return i
	return -1

func change_toolbar_texture(index: int, item_type: String, item_id: int, is_active_tool: bool):
	var target_button: Button
	var texture_path: String
	
	if is_active_tool:
		#if index < ActiveTools.size():
			#target_button = ActiveTools[index]
	#else:
		if index < Static_Equipment.size():
			target_button = Static_Equipment[index]
	
	if not target_button:
		return
	
	var toolbar_texture_rect = target_button.get_node_or_null("TextureRect")
	if not toolbar_texture_rect:
		return
	
	match item_type:
		"gun":
			texture_path = "res://icons/gun/%d.png" % item_id
		"bullet":
			texture_path = "res://icons/bullet/%d.png" % item_id
		"cloth":
			texture_path = "res://icons/clothes/%d.png" % item_id
		"cap":
			texture_path = "res://icons/cap/%d.png" % item_id
		"medicine":
			texture_path = "res://icons/medicine/%d.png" % item_id
		"bag":
			texture_path = "res://icons/bag/%d.png" % item_id
		"tool":
			texture_path = "res://icons/equipment/%d.png" % item_id
		"money":
			texture_path = "res://icons/currency/%d.png" % item_id
		_:
			return
	
	if ResourceLoader.exists(texture_path):
		toolbar_texture_rect.texture = load(texture_path)
	else:
		toolbar_texture_rect.texture = null

func remove_from_basket(basket_index: int):
	if basket_index >= bucket_data.size():
		return
	
	var item = bucket_data[basket_index]
	if item.is_empty():
		displayInfo.text = "Slot already empty!"
		return
	
	# Remove from basket data
	bucket_data[basket_index] = {}
	
	# Clear texture
	var texture_rect = my_busket[basket_index].get_node_or_null("TextureRect")
	if texture_rect:
		texture_rect.texture = null
	
	# Clear selection
	clear_button_selection(my_busket[basket_index])
	current_busket_selected = -1
	bucket_index = -1
	
	displayInfo.text = "Item removed from basket"

func remove_from_collectible(collectible_index: int):
	if collectible_index >= collect_data.size():
		return
	
	var item = collect_data[collectible_index]
	if item.is_empty():
		displayInfo.text = "Slot already empty!"
		return
	
	# Remove from collect data
	collect_data[collectible_index] = {}
	
	# Clear texture
	var texture_rect = Collectible[collectible_index].get_node_or_null("TextureRect")
	if texture_rect:
		texture_rect.texture = null
	
	# Clear selection
	clear_button_selection(Collectible[collectible_index])
	current_collectible_selected = -1
	current_index = -1
	
	displayInfo.text = "Item removed from collectibles"

func purchase_to_my_bucket(collect_index: int, bucket_index: int):
	if collect_index >= collect_data.size() or bucket_index >= my_busket.size():
		return
	
	var item = collect_data[collect_index]
	if item.is_empty() or not item.has("type"):
		displayInfo.text = "No item selected or item is empty!"
		return
	
	bucket_data[bucket_index] = item.duplicate()
	change_texture(bucket_index, item.get("type", "unknown"), item.get("id", -1), true)
	if IsShop==false:
		collect_data[collect_index] = {}
		var collect_texture_rect = Collectible[collect_index].get_node_or_null("TextureRect")
		if collect_texture_rect:
			collect_texture_rect.texture = null
	# Clear selection after purchase
	clear_all_selections()
	displayInfo.text = "Item purchased successfully!"

func find_available_button() -> int:
	for i in range(min(my_busket.size(),Bag_size)):
		var texture_rect = my_busket[i].get_node_or_null("TextureRect")
		if not has_texture(texture_rect):
			if i < bucket_data.size() and bucket_data[i].is_empty():
				return i
	return -1

func has_texture(texture_rect: TextureRect) -> bool:
	return texture_rect != null and texture_rect.texture != null

func connect_all_buttons():
	for i in range(Collectible.size()):
		var button = Collectible[i]
		if button:
			if button.pressed.is_connected(_on_collectible_button_pressed.bind(i)):
				button.pressed.disconnect(_on_collectible_button_pressed.bind(i))
			button.pressed.connect(_on_collectible_button_pressed.bind(i))
	
	for i in range(my_busket.size()):
		var button = my_busket[i]
		if button:
			if button.pressed.is_connected(_on_busket_button_pressed.bind(i)):
				button.pressed.disconnect(_on_busket_button_pressed.bind(i))
			button.pressed.connect(_on_busket_button_pressed.bind(i))
	for i in range(8):
		var button =Static_Equipment[i]
		if button:
			if button.pressed.is_connected(equipment_button_press.bind(i)):
				button.pressed.disconnect(equipment_button_press.bind(i))
			button.pressed.connect(equipment_button_press.bind(i))

func equipment_button_press(index:int):
	select_weapon_from_static_equipment(index)
@onready var PurchaseBtn=$VBoxContainer/MediumBar/Panel3/VBoxContainer/PurchaseButton
@onready var ApplyBtn=$VBoxContainer/MediumBar/Panel/VBoxContainer/ApplyButton

func _on_busket_button_pressed(button_index: int):
	buy_button.disabled=true
	if current_collectible_selected != -1:
		clear_button_selection(Collectible[current_collectible_selected])
		current_collectible_selected = -1
	
	# Handle busket selection
	if current_busket_selected == button_index:
		# Clicking same button again - deselect
		clear_button_selection(my_busket[button_index])
		current_busket_selected = -1
		bucket_index = -1
		displayInfo.text = ""
	else:
		# Select new busket button
		if current_busket_selected != -1:
			clear_button_selection(my_busket[current_busket_selected])
		
		set_button_selected(my_busket[button_index])
		current_busket_selected = button_index
		bucket_index = button_index
		
		if button_index < bucket_data.size():
			var item = bucket_data[button_index]
			if item and not item.is_empty():
				sell_button.disabled=false
				ApplyBtn.disabled=false
				displayInfo.text = "Inventory: " + item.get("description", "Inventory Item")+"\n$"+str(item.get("price",0))
			else:
				sell_button.disabled=true
				ApplyBtn.disabled=true
				displayInfo.text = "Empty inventory slot"
	
	# Check for double click
	if Audio_player.playing:
		Audio_player.stop()
	Audio_player.play(0.0)
	handle_double_click(my_busket[button_index], "busket", button_index)
	
func _on_collectible_button_pressed(button_index: int):
	# Clear previous busket selection

	sell_button.disabled=true
	if current_busket_selected != -1:
		clear_button_selection(my_busket[current_busket_selected])
		current_busket_selected = -1
		bucket_index = -1
	
	# Handle collectible selection
	if current_collectible_selected == button_index:
		# Clicking same button again - deselect
		clear_button_selection(Collectible[button_index])
		current_collectible_selected = -1
		current_index = -1
		displayInfo.text = ""
	else:
		# Select new collectible button
		if current_collectible_selected != -1:
			clear_button_selection(Collectible[current_collectible_selected])
				
		set_button_selected(Collectible[button_index])
		current_collectible_selected = button_index
		current_index = button_index
		
		if button_index < collect_data.size():
			var item = collect_data[button_index]
			if item and not item.is_empty():
				if IsShop:
					PurchaseBtn.disabled=true
					var price=collect_data[button_index].get("price",0)
					if player.get_money()>=price:
						buy_button.disabled=false
					else:
						buy_button.disabled=true
					displayInfo.text = "Shop: " + item.get("description", "")+": $"+str(item.get("price",0))
				else:
					PurchaseBtn.disabled=false
					displayInfo.text = "Shop: " + item.get("description", "")+"\n$"+str(item.get("price",0))
			else:
				PurchaseBtn.disabled=true
				displayInfo.text = "Empty slot - no item available"
				current_index = -1
	if Audio_player.playing:
		Audio_player.stop()
	Audio_player.play(0.0)
	handle_double_click(Collectible[button_index], "collectible", button_index)
# Button selection functions that work with existing themes
func reset_double_click_tracking():
	last_click_time = 0.0
	last_clicked_button = null
	last_click_type = ""
	
func set_button_selected(button: Button):
	if button:
		button.add_theme_stylebox_override("focus", selected_stylebox)

func clear_button_selection(button: Button):
	if button:
		button.remove_theme_stylebox_override("focus")
func clear_all_selections():
	# Clear collectible selections
	if current_collectible_selected != -1:
		clear_button_selection(Collectible[current_collectible_selected])
		current_collectible_selected = -1
	
	# Clear busket selections
	if current_busket_selected != -1:
		clear_button_selection(my_busket[current_busket_selected])
		current_busket_selected = -1
	
	current_index = -1
	bucket_index = -1
	
	# Reset double click tracking
	reset_double_click_tracking()
func _show():
	for j in range(min(Amount, Collectible.size())):
		Collectible[j].visible = true
	for k in range(min(Bag_size, my_busket.size())):
		my_busket[k].visible = true
	for i in range(MediumPanels.size()):
		MediumPanels[i].visible = true

func update_ui(data: Array):
	collect_data = data
	for i in range(Collectible.size()):
		var texture_rect = Collectible[i].get_node_or_null("TextureRect")
		if texture_rect:
			texture_rect.texture = null
	
	for i in range(min(data.size(), Collectible.size())):
		var item = data[i]
		if item and not item.is_empty():
			change_texture(i, item.get("type", "unknown"), item.get("id", -1), false)

func change_texture(index: int, collect_type: String, collect_id: int, purchase_mode: bool):
	var target_button: Button
	var texture_path: String
	
	if purchase_mode:
		if index < my_busket.size():
			target_button = my_busket[index]
	else:
		if index < Collectible.size():
			target_button = Collectible[index]
	
	if not target_button:
		return
	
	texture_rect = target_button.get_node_or_null("TextureRect")
	if not texture_rect:
		return
	
	match collect_type:
		"gun":
			texture_path = "res://icons/gun/%d.png" % collect_id
		"bullet":
			texture_path = "res://icons/bullet/%d.png" % collect_id
		"Food":
			texture_path = "res://icons/food/%d.png" % collect_id
		"cloth":
			texture_path = "res://icons/clothes/%d.png" % collect_id
		"cap":
			texture_path = "res://icons/cap/%d.png" % collect_id
		"medicine":
			texture_path = "res://icons/medicine/%d.png" % collect_id
		"bag":
			texture_path = "res://icons/bag/%d.png" % collect_id
		"tool":
			texture_path = "res://icons/equipment/%d.png" % collect_id
		"money":
			texture_path = "res://icons/currency/%d.png" % collect_id
		"key":
			texture_path = "res://icons/key/%d.png" % collect_id
		_:
			return
	
	if ResourceLoader.exists(texture_path):
		texture_rect.texture = load(texture_path)
	else:
		texture_rect.texture = null
@onready var map_button:Button=$VBoxContainer/BottomBar/Button10
@onready var base_button:Button=$VBoxContainer/BottomBar/Button9
func open_menu(data: Array):
	_show()
	collect_data = data
	update_ui(collect_data)
	# Clear any previous selections
	
	if CommonFunctions.is_mobile() or CommonFunctions.is_mobile_web():
		move_joystick.visible=false
		move_joystick.process_mode=Node.PROCESS_MODE_DISABLED	
		rotate_joystick.visible=false
		rotate_joystick.process_mode=Node.PROCESS_MODE_DISABLED
	clear_all_selections()
	set_open_tip(false)
	displayInfo.text = "Select an item to purchase (Press U) or remove (Press X)"
	player.is_open=false
	minimap.visible=false
	map_button.visible=false
	close_button.visible=false
	Help_button.visible=false
	base_button.visible=false
	Reloading_ProgressBar.visible=false
	quest.visible=false
	open.emit()

var temp_data;

func set_open_tip(flag:bool):
	Open_box.visible=flag


func close_menu():
	if player and player.has_method("set_data"):
		player.set_data(bucket_data)
	
	# Clear selections when closing
	clear_all_selections()
	
	for i in range(MediumPanels.size()):
		MediumPanels[i].visible = false
	for button in Collectible:
		if button:
			button.visible = false
	for button in my_busket:
		if button:
			button.visible = false
	player.is_open=true
	# Reset double click tracking
	reset_double_click_tracking()
	if CommonFunctions.is_mobile() or CommonFunctions.is_mobile_web():
		move_joystick.visible=true
		move_joystick.process_mode=Node.PROCESS_MODE_ALWAYS
		rotate_joystick.visible=true
		rotate_joystick.process_mode=Node.PROCESS_MODE_ALWAYS
	set_shop(false)
	minimap.visible=true
	map_button.visible=true
	set_open_tip(true)
	close.emit()
	close_button.visible=true
	Help_button.visible=true
	base_button.visible=true
	quest.visible=true
	Reloading_ProgressBar.visible=false
# Utility function to clear inventory
func clear_inventory():
	for i in range(bucket_data.size()):
		bucket_data[i] = {}
	
	for i in range(my_busket.size()):
		var texture_rect = my_busket[i].get_node_or_null("TextureRect")
		if texture_rect:
			texture_rect.texture = null
			
func debug_current_state():
	pass


func _on_button_9_pressed() -> void:
	var Main = get_tree().current_scene
	if Main and Main.has_method("return_base"):
		Main.return_base()


func _on_button_pressed() -> void:
	if current_collectible_selected==-1:
		return
	if IsShop:
		var price=collect_data[current_collectible_selected].get("price",0)
		if player.get_money()>=price:
			var available_slot = find_available_button()
			if available_slot != -1:
				purchase_to_my_bucket(current_collectible_selected, available_slot)
				player.add_money(price*-1.0)


func _on_button_2_pressed() -> void:
	if current_busket_selected==-1:
		return
	if IsShop:
		var price=bucket_data[current_busket_selected].get("price",0)
		if price>=0:
			player.add_money(price)
			remove_from_basket(current_busket_selected)


func _on_fire_button_pressed() -> void:
	if player and player.has_method("fire_gun") and player.can_fire:
		player.fire_gun()


func _on_close_btn_pressed() -> void:
	close_menu()


func _on_open_box_pressed() -> void:
	if player and player.has_method("open_box"):
		player.open_box()


func _on_apply_button_pressed() -> void:
	if current_busket_selected != -1:
		add_to_toolbar(current_busket_selected)

func _on_purchase_button_pressed() -> void:
	if current_index != -1:
		var available_slot = find_available_button()
		if available_slot != -1 and IsShop==false:
			purchase_to_my_bucket(current_index, available_slot)
		else:
			displayInfo.text = "Inventory full! No space available."


func _on_exit_button_pressed() -> void:
	if Help_panel:
		Help_panel.visible=false;
	if player and is_instance_valid(player):
		player.is_open=true

func _on_help_button_pressed() -> void:
	if Help_panel:
		Help_panel.visible=true;
	if player and is_instance_valid(player):
		player.is_open=false


func _on_close_box_pressed() -> void:
	close_window.emit()

func _on_button_10_pressed() -> void:
	minimap.visible=!minimap.visible
	


func _on_help_button_mouse_entered() -> void:
	if not player or not is_instance_valid(player):
		return
	player.is_open=false


func _on_button_9_mouse_entered() -> void:
	if not player or not is_instance_valid(player):
		return
	player.is_open=false


func _on_button_9_mouse_exited() -> void:
	if not player or not is_instance_valid(player):
		return
	if Open_box.visible:
		player.is_open=true


func _on_button_10_mouse_entered() -> void:
	if not player or not is_instance_valid(player):
		return
	player.is_open=false


func _on_button_10_mouse_exited() -> void:
	if not player or not is_instance_valid(player):
		return
	if Open_box.visible:
		player.is_open=true


func _on_button_5_mouse_entered() -> void:
	if not player or not is_instance_valid(player):
		return
	player.is_open=false


func _on_button_5_mouse_exited() -> void:
	if not player or not is_instance_valid(player):
		return
	if Open_box.visible:
		player.is_open=true


func _on_button_6_mouse_entered() -> void:
	if not player or not is_instance_valid(player):
		return
	player.is_open=false


func _on_button_6_mouse_exited() -> void:
	if not player or not is_instance_valid(player):
		return
	if Open_box.visible:
		player.is_open=true


func _on_button_7_mouse_entered() -> void:
	if not player or not is_instance_valid(player):
		return
	player.is_open=false


func _on_button_7_mouse_exited() -> void:
	if not player or not is_instance_valid(player):
		return
	if Open_box.visible:
		player.is_open=true


func _on_button_8_mouse_entered() -> void:
	if not player or not is_instance_valid(player):
		return
	player.is_open=false


func _on_button_8_mouse_exited() -> void:
	if not player or not is_instance_valid(player):
		return
	if Open_box.visible:
		player.is_open=true


func _on_button_mouse_entered() -> void:
	if not player or not is_instance_valid(player):
		return
	player.is_open=false


func _on_button_mouse_exited() -> void:
	if not player or not is_instance_valid(player):
		return
	if Open_box.visible:
		player.is_open=true


func _on_button_2_mouse_entered() -> void:
	if not player or not is_instance_valid(player):
		return
	player.is_open=false


func _on_button_2_mouse_exited() -> void:
	if not player or not is_instance_valid(player):
		return
	if Open_box.visible:
		player.is_open=true


func _on_button_3_mouse_entered() -> void:
	if not player or not is_instance_valid(player):
		return
	player.is_open=false



func _on_button_3_mouse_exited() -> void:
	if not player or not is_instance_valid(player):
		return
	if Open_box.visible:
		player.is_open=true


func _on_button_4_mouse_entered() -> void:
	if not player or not is_instance_valid(player):
		return
	player.is_open=false


func _on_button_4_mouse_exited() -> void:
	if not player or not is_instance_valid(player):
		return
	if Open_box.visible:
		player.is_open=true


func _on_open_box_mouse_entered() -> void:
	if not player or not is_instance_valid(player):
		return
	player.is_open=false


func _on_open_box_mouse_exited() -> void:
	if not player or not is_instance_valid(player):
		return
	player.is_open=true


func _on_minimap_mouse_entered() -> void:
	if not player or not is_instance_valid(player):
		return
	player.is_open=false


func _on_minimap_mouse_exited() -> void:
	if not player or not is_instance_valid(player):
		return
	player.is_open=true


func _on_help_button_mouse_exited() -> void:
	if not player or not is_instance_valid(player):
		return
	if Help_panel.visible==false:
		player.is_open=true


func _on_close_box_mouse_entered() -> void:
	if not player or not is_instance_valid(player):
		return
	player.is_open=false





func _on_progress_bar_mouse_entered() -> void:
	if not player or not is_instance_valid(player):
		return
	player.is_open=false


func _on_progress_bar_mouse_exited() -> void:
	if not player or not is_instance_valid(player):
		return
	if Open_box.visible:
		player.is_open=true


func _on_texture_rect_mouse_entered() -> void:
	if not player or not is_instance_valid(player):
		return
	player.is_open=false


func _on_texture_rect_mouse_exited() -> void:
	if not player or not is_instance_valid(player):
		return
	if Open_box.visible:
		player.is_open=true


func _on_moneybar_mouse_entered() -> void:
	if not player or not is_instance_valid(player):
		return
	player.is_open=false


func _on_moneybar_mouse_exited() -> void:
	if not player or not is_instance_valid(player):
		return
	if Open_box.visible:
		player.is_open=true


func _on_health_bar_mouse_entered() -> void:
	if not player or not is_instance_valid(player):
		return
	player.is_open=false


func _on_health_bar_mouse_exited() -> void:
	if not player or not is_instance_valid(player):
		return
	if Open_box.visible:
		player.is_open=true


func _on_close_box_mouse_exited() -> void:
	if not player or not is_instance_valid(player):
		return
	player.is_open=true


func _on_open_quest_pressed() -> void:
	questLayout1.visible=true
	questLayout2.visible=true
	questLayout3.visible=true
	close_quest.visible=true
	open_quest.visible=false

func _on_close_quest_pressed() -> void:
	questLayout1.visible=false
	questLayout2.visible=false
	questLayout3.visible=false
	close_quest.visible=false
	open_quest.visible=true


func _on_h_box_container_mouse_entered() -> void:	
	if not player or not is_instance_valid(player):
		return
	player.is_open=false


func _on_h_box_container_2_mouse_entered() -> void:
	if not player or not is_instance_valid(player):
		return
	player.is_open=false


func _on_h_box_container_mouse_exited() -> void:
	if not player or not is_instance_valid(player):
		return
	player.is_open=true


func _on_h_box_container_2_mouse_exited() -> void:
	if not player or not is_instance_valid(player):
		return
	player.is_open=true


func _on_open_quest_mouse_entered() -> void:
	if not player or not is_instance_valid(player):
		return
	player.is_open=false


func _on_open_quest_mouse_exited() -> void:
	if not player or not is_instance_valid(player):
		return
	player.is_open=true


func _on_close_quest_mouse_entered() -> void:
	if not player or not is_instance_valid(player):
		return
	player.is_open=false


func _on_close_quest_mouse_exited() -> void:
	if not player or not is_instance_valid(player):
		return
	player.is_open=true


func _on_reload_button_mouse_entered() -> void:
	if not player or not is_instance_valid(player):
		return
	player.is_open=false


func _on_reload_button_mouse_exited() -> void:
	if not player or not is_instance_valid(player):
		return
	if Open_box.visible:
		player.is_open=true


func _on_reload_button_pressed() -> void:
	if not player or not is_instance_valid(player):
		return
	if player.has_method("reload"):
		player.reload()




func _on_fire_button_button_down() -> void:
	if player and player.has_method("mobile_continue_fire"):
		player.mobile_continue_fire()


func _on_fire_button_mouse_entered() -> void:
	if not player or not is_instance_valid(player):
		return
	player.is_open=false


func _on_fire_button_mouse_exited() -> void:
	if not player or not is_instance_valid(player):
		return
	if Open_box.visible:
		player.is_open=true


func _on_ammo_pressed() -> void:
	if not player or not is_instance_valid(player):
		return
	if player.has_method("unlock"):
		player.unlock("ammo")


func _on_ammo_mouse_entered() -> void:
	if not player or not is_instance_valid(player):
		return
	player.is_open=false


func _on_ammo_mouse_exited() -> void:
	if not player or not is_instance_valid(player):
		return
	if Open_box.visible:
		player.is_open=true


func _on_food_pressed() -> void:
	if not player or not is_instance_valid(player):
		return
	if player.has_method("unlock"):
		player.unlock("food")

func _on_food_mouse_entered() -> void:
	if not player or not is_instance_valid(player):
		return
	player.is_open=false


func _on_food_mouse_exited() -> void:
	if not player or not is_instance_valid(player):
		return
	if Open_box.visible:
		player.is_open=true


func _on_cloth_pressed() -> void:
	if not player or not is_instance_valid(player):
		return
	if player.has_method("unlock"):
		player.unlock("cloth")

func _on_cloth_mouse_entered() -> void:
	if not player or not is_instance_valid(player):
		return
	player.is_open=false


func _on_cloth_mouse_exited() -> void:
	if not player or not is_instance_valid(player):
		return
	if Open_box.visible:
		player.is_open=true


func _on_medical_pressed() -> void:
	if not player or not is_instance_valid(player):
		return
	if player.has_method("unlock"):
		player.unlock("medical")

func _on_medical_mouse_entered() -> void:
	if not player or not is_instance_valid(player):
		return
	player.is_open=false


func _on_medical_mouse_exited() -> void:
	if not player or not is_instance_valid(player):
		return
	if Open_box.visible:
		player.is_open=true
		



func _on_delivery_pressed() -> void:
	if not player or not is_instance_valid(player):
		return
	if player.has_method("unlock"):
		player.unlock("delivery")
func _on_delivery_mouse_entered() -> void:
	if not player or not is_instance_valid(player):
		return
	player.is_open=false


func _on_delivery_mouse_exited() -> void:
	if not player or not is_instance_valid(player):
		return
	if Open_box.visible:
		player.is_open=true


func _on_toolbox_pressed() -> void:
	if not player or not is_instance_valid(player):
		return
	if player.has_method("unlock"):
		player.unlock("delivery")


func _on_toolbox_mouse_entered() -> void:
	if not player or not is_instance_valid(player):
		return
	player.is_open=false


func _on_toolbox_mouse_exited() -> void:
	if not player or not is_instance_valid(player):
		return
	if Open_box.visible:
		player.is_open=true
