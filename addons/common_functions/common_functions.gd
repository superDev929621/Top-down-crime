class_name CommonFunctions extends Node
## A set of static helper functions that every game could take advantage of.

const GOOD_COLOR := "[color=DARK_GREEN][outline_color=WHITE]"
const BAD_COLOR := "[color=DARK_RED][outline_color=WHITE]"

static var got_web_flags := false
static var mobileapp: bool = false
static var game_host: String = "" # app, web, editor
static var game_device: String = "" # web_ios, web_ipados
static var show_on_screen_controls: bool = true # Can be overridden to false from iOS App.
static var is_demo_flag: bool = false # If this is a demo token we'll let them play for limited time without saving LLM context.
static var temp_location:Vector3=Vector3.ZERO



static func set_temp_location(location:Vector3):
	temp_location=location
	
## Converts a string to integer representation. Very useful for saving String keys.
static func hash_str(string_to_hash: String):
	const offset_basis: int = 2166136261
	const fnv_prime: int = 16777619 # 2^24 + 2^8 + 0x93
	var result: int = offset_basis
	
	for char_int: int in string_to_hash.to_ascii_buffer():
		result *= fnv_prime
		result ^= char_int
	
	return result


## Returns the key stored after the current key in the dictionary
static func get_next_key(dict: Dictionary, current_key: Variant) -> Variant:
	var found_key = true
	for key in dict.keys():
		if found_key:
			return key
		if key == current_key:
			found_key = true
	return null


static func get_all_control_children(node: Node) -> Array:
	var all_controls = []
	for child in node.get_children():
		if child is Control:
			all_controls.append(child)
		all_controls += get_all_control_children(child) # Recursive call
	return all_controls


## Returns the bounding box for that node based the bounding boxes of all its children.
## NOTE: currently it does not handle rotation unless it's a 90 degree rotation.
static func get_bounding_box(node: Node) -> Rect2:
	var is_first = true
	var bounding_box = Rect2(Vector2.ZERO, Vector2.ZERO) # Vector2.INF
	if node is Control:
		bounding_box = Rect2(node.global_position, node.size * node.scale)
		is_first = false
	
	for child in get_all_control_children(node): # node.get_children():
		if child is Control:
			# Calculate the child's absolute bounding box
			var child_rect = Rect2(child.global_position, child.size * child.scale)
			if roundi(child.rotation_degrees) == 90: # Instead of handling arbitrary rotations, we'll just handle this special case to keep things simple since we don't use any other rotations for now.
				child_rect.position.x -= child.size.y
				child_rect.size.x = child.size.y
				child_rect.size.y = child.size.x
			
			if is_first:
				bounding_box = child_rect # We need this because we don't want (0, 0) coordinates to interfere with our calculations.
				is_first = false
			else:
				bounding_box = bounding_box.merge(child_rect)
	
	# Adjust the control's size and position to fit the bounding box
	#node.custom_minimum_size = bounding_box.size # Uncomment for debugging purposes.
	return bounding_box


## This will make the node invisible and unresponsive without affecting its positioning inside the container.
## If keep_hidden is true, then we won't unhide it so that we can fade in that node instead.
static func change_visibility(node: Node, new_visibility: bool, keep_hidden: bool = false):
	if node is not CanvasItem:
		return
	
	if new_visibility:
		if !keep_hidden:
			node.modulate.a = 1.0 # Make it visible
		node.process_mode = Node.PROCESS_MODE_INHERIT # Make it responsive again
	else:
		node.modulate.a = 0.0 # Make it invisible
		node.process_mode = Node.PROCESS_MODE_DISABLED # Make it unresponsive
	
	# NOTE: This does not always work
	if node is TabBar:
		var tab_container = node.get_parent()
		if tab_container:
			var tab_index = tab_container.get_tab_idx_from_control(node)
			tab_container.set_tab_disabled(tab_index, !new_visibility)


## A getter function to get the status of the nodes modified using change_visibility.
static func get_visibility(node: Node) -> bool:
	if node is not CanvasItem:
		return false
	if !node.visible || node.process_mode == Node.PROCESS_MODE_DISABLED:
		return false
	return true


## Very useful for adding timestamps to debug lines, for example:
## print(CommonFunctions.get_timestamp() + "some debug line")
## would output something like this:
## 0:00:12.12817  some debug line
static func get_timestamp() -> String:
	var tick = Time.get_ticks_msec() #OS.get_ticks_msec()
	var hours: int = tick / 3600000
	tick -= hours * 3600000
	var minutes: int = tick / 60000
	tick -= minutes * 60000
	var seconds: int = tick / 1000
	tick -= seconds * 1000
	var timestamp: String = str(hours) + ":" + str(minutes).pad_zeros(2) + ":" + str(seconds).pad_zeros(2) + "." + str(tick).pad_zeros(3) + "  "
	return timestamp


static func unsigned16_to_signed(unsigned):
	const MAX_15B = 1 << 15
	const MAX_16B = 1 << 16
	return (unsigned + MAX_15B) % MAX_16B - MAX_15B


## If we only want to return a specific node, we can specify node_name
static func get_json_dict(gamejson: String, node_name: String = ""):
	var json_as_text = FileAccess.get_file_as_string(gamejson)
	if (!json_as_text):
		push_error("Unable to parse %s file" % [gamejson])
		return null
	
	var json_as_dict = JSON.parse_string(json_as_text)
	if !json_as_dict:
		push_error("Json Parse Error on %s" % [gamejson])
		return null
	
	if !node_name.is_empty() && json_as_dict.has(node_name):
		return json_as_dict[node_name]
	
	return json_as_dict


## Returns num_random unique random numbers in the range of 0 to total_numbers - 1.
## Those numbers will be arranged in random order.
static func get_random_numbers(total_numbers: int, num_random: int, random_seed: int = 0) -> Array[int]:
	if random_seed:
		seed(random_seed) # In case we want to seed the random number generator to always output the same result.
	
	var result: Array[int] = []
	if num_random > total_numbers: # This won't be random, but at least we'll somewhat handle this edge case.
		printerr("get_random_numbers - num_random = " + str(num_random) + ", total_numbers = " + str(total_numbers))
		for i in range(total_numbers):
			result.append(i)
		return result
	
	for i in range(num_random):
		var random_number : int = randi() % total_numbers
		while result.has(random_number):
			random_number = randi() % total_numbers
		result.append(random_number)
	
	return result


static func open_url(url: String):
	# In order to make URL work on web we'll just need to make sure to add https:// in front of the link,
	#  otherwise it seems to assume that it's just a part of the current link.
	if false: # OS.has_feature('web'):
		JavaScriptBridge.eval('window.open("' + url + '", "_blank");')
	else:
		OS.shell_open(url)


static func is_full_screen() -> bool:
	if OS.has_feature('web'):
		var is_fullscreen: bool = JavaScriptBridge.eval("document.fullscreenElement != null;") # && document.webkitFullscreenElement != null
		return is_fullscreen
	else:
		var is_fullscreen: bool = (DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN)
		return is_fullscreen


## Shows a message in the middle of the screen using RichTextLabel (i.e. it accepts BB code like [b]bold text[/b]).
## It'll make this message a child of the parent_node.
static func show_message(message_text: String, parent_node: Node, message_delay: float = 5.0):
	# Add background to the message to make it more visible.
	var panel = Panel.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if is_portrait():
		panel.anchor_left = 0.02
		panel.anchor_top = 0.35
		panel.anchor_right = 0.98
		panel.anchor_bottom = 0.65
	else:
		panel.anchor_left = 0.2
		panel.anchor_top = 0.25
		panel.anchor_right = 0.8
		panel.anchor_bottom = 0.75
	#panel.z_index = 100 # Trying to make sure it's drawn on top of everything.
	#panel.z_as_relative = false
	
	# Set background color via StyleBoxFlat
	var bg = StyleBoxFlat.new()
	bg.bg_color = Color.GRAY
	bg.content_margin_left = 20
	bg.content_margin_right = 20
	bg.content_margin_top = 20
	bg.content_margin_bottom = 20
	bg.corner_radius_bottom_left = 20
	bg.corner_radius_bottom_right = 20
	bg.corner_radius_top_left = 20
	bg.corner_radius_top_right = 20
	panel.add_theme_stylebox_override("panel", bg)
	
	# Create and configure RichTextLabel with the message.
	var label: RichTextLabel = RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.text = message_text
	var resize_v: Vector2 = get_resize_ratio()
	var resize_ratio = minf(resize_v.x, resize_v.y)
	if is_mobile() || is_mobile_web():
		resize_ratio *= 1.8 # Make all fonts 80% larger on mobile
	var font_size = int(24.0 * resize_ratio)
	var outline_size = int(8.0 * resize_ratio)
	label.add_theme_font_size_override("normal_font_size", font_size)
	label.add_theme_font_size_override("bold_font_size", font_size)
	label.add_theme_constant_override("outline_size", outline_size)
	label.add_theme_color_override("default_color", Color.WHITE)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.anchor_left = 0.0
	label.anchor_top = 0.0
	label.anchor_right = 1.0
	label.anchor_bottom = 1.0
	#label.custom_minimum_size.x = 800
	panel.add_child(label)
	parent_node.add_child(panel)
	#panel.move_to_front() # Trying to make sure it's drawn on top of everything.
	await parent_node.get_tree().create_timer(message_delay).timeout
	panel.queue_free()


## Switches to full screen if not already in full screen and returns back to windowed mode otherwise.
## If parent_node is specified and expanding to full screen fails, it'll add a label to it explaining how to enable full screen on iPhones.
static func switch_full_screen(parent_node: Node = null):
	# NOTE: Even though requestFullscreen is not supported on iOS Safari, it might be possible to
	#    enable it like this: Settings | Safari | Advanced | Feature Flags | Fullscreen API
	if OS.has_feature('web'):
		# AK: We have to do it this way on Android, otherwise the virtual keyboard does not show in full screen mode.
		# On my iPad it brings full screen, but as soon as the virtual keyboard shows, it immediately leaves full screen.
		# On iPhones it will not work unless the player enables it by doing the following on Safari 17.2 or higher:
		#   Settings → Apps → Safari - then scroll to the bottom, Advanced → Feature Flags → then scroll to the bottom and turn Fullscreen API on.
		var was_full_screen = is_full_screen()
		JavaScriptBridge.eval("""
			if (!document.fullscreenElement) {
				if (document.documentElement.requestFullscreen) {
					document.documentElement.requestFullscreen(); //Element.ALLOW_KEYBOARD_INPUT);
				}
				else if (document.documentElement.webkitRequestFullscreen) { // Safari
					document.documentElement.webkitRequestFullscreen(); //Element.ALLOW_KEYBOARD_INPUT);
				}
				else if (document.documentElement.msRequestFullscreen) { // IE11
					document.documentElement.msRequestFullscreen();
				}
			}
			else {
				if (document.exitFullscreen) {
					document.exitFullscreen();
				}
				else if (document.webkitExitFullscreen) { // Safari
					document.webkitExitFullscreen();
				}
				else if (document.msExitFullscreen) { // IE11
					document.msExitFullscreen();
				}
			}
			""")
		if parent_node != null:
			await parent_node.get_tree().create_timer(0.2).timeout
			if OS.has_feature("web_ios") && !was_full_screen && !is_full_screen():
				show_message("To enable full-screen on iPhone:\n[b]Settings -> Apps -> Safari[/b] - then scroll to the bottom, [b]Advanced -> Feature Flags ->[/b] then scroll to the bottom and turn [b]Fullscreen API[/b] on.", parent_node)
	else:
		if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		else:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


static func get_web_flag(flag_name: String, default_val: String) -> String:
	if OS.has_feature("web"):
		var js_code: String = "new URLSearchParams(window.location.search).get('" + flag_name + "')"
		var raw_value := JavaScriptBridge.eval(js_code, true) # true = use the global window scope
		if typeof(raw_value) == TYPE_STRING:
			return raw_value.to_lower()
	return default_val


static func get_web_flags():
	if got_web_flags:
		return
	mobileapp = (get_web_flag("mobileapp", "false") == "true")
	var default_host = ""
	var default_device = ""
	if mobileapp: # If the other flags are not implemented yet, we'll use mobileapp flag to define host and device.
		default_host = "app"
		default_device = "web_ios"
	game_host = get_web_flag("host", default_host) # app, web, editor
	game_device = get_web_flag("device", default_device) # web_ios, web_ipados
	show_on_screen_controls = (get_web_flag("showOnScreenControls", "true") == "true") # Can be overridden to false from iOS App.
	is_demo_flag = (get_web_flag("demo", "false") == "true") # If this is a demo token we'll let them play for limited time without saving LLM context.
	var debug_line = "game_host = " + game_host
	debug_line += ", game_device = " + game_device
	debug_line += ", show_on_screen_controls = " + str(show_on_screen_controls)
	debug_line += ", is_demo_flag = " + str(is_demo_flag)
	debug_line += ", mobileapp = " + str(mobileapp)
	print(debug_line)
	got_web_flags = true


static func is_app() -> bool:
	get_web_flags()
	return game_host == "app"


static func can_show_on_screen_controls() -> bool:
	get_web_flags()
	return show_on_screen_controls


static func is_demo() -> bool:
	get_web_flags()
	return is_demo_flag


static func is_web_ios() -> bool:
	get_web_flags()
	return (OS.has_feature("web_ios") || game_device == "web_ios" || game_device == "web_ipados")


static func is_mobile() -> bool:
	if OS.get_name() == "Android" || OS.get_name() == "iOS":
		return true
	return false


static func is_mobile_web() -> bool:
	if is_web_ios() || OS.has_feature("web_android") || is_app():
		return true
	return false


static func is_safari() -> bool:
	var result = JavaScriptBridge.eval("/^((?!chrome|android).)*safari/i.test(navigator.userAgent)")
	return result


static func has_virtual_keyboard() -> bool:
	#return DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD) # This does not seem to work on mobile web for some reason.
	return is_mobile() || is_mobile_web()


## Returns the height of the virtual keyboard.
## On mobile web it returns the height of the virtual keyboard minus the height of the bottom browser bar.
static func get_virtual_keyboard_height() -> int:
	if is_app():
		var is_visible: bool = JavaScriptBridge.eval("window.appBridge.virtualKeyboardVisible")
		if !is_visible:
			return 0
		var keyboard_height = JavaScriptBridge.eval("window.appBridge.virtualKeyboardHeight")
		#var pixel_ratio = JavaScriptBridge.eval("window.devicePixelRatio") # This also seemed to work, but getting it from the App is safer.
		var pixel_ratio = JavaScriptBridge.eval("window.appBridge.pixelScale")
		return int(float(keyboard_height) * float(pixel_ratio))
	elif is_mobile_web():
		var screen_height: int = maxi(DisplayServer.screen_get_size().y, DisplayServer.screen_get_size().x) # On some phones screen height and width stays the same instead of switching even if we turn the device.
		var screen_width: int = mini(DisplayServer.screen_get_size().y, DisplayServer.screen_get_size().x) # On some phones screen height and width stays the same instead of switching even if we turn the device.
		var is_wide: bool = (float(screen_height) / float(screen_width)) < 1.5
		var keyboard_ratio: float = 0.5 # Since there does not seem to be a way to find the virtual keyboard height on mobile web browsers, we'll have to assume it's approximately 50% of the entire screen height.
		var approx_height: int = 0
		
		if is_portrait():
			# We'll assume that on devices with higher resolution the virtual keyboard will take smaller percentage of the screen.
			if screen_height > 2000 && is_wide: # This is probably an iPad, so it has plenty of horizontal space to fit all keys.
				keyboard_ratio = 0.35
			elif screen_height > 2100:
				if OS.has_feature("web_android"):
					keyboard_ratio = 0.44
				elif screen_height > 2500:
					keyboard_ratio = 0.45 # On very large iPhone resolutions like 2622 or 2532 keyboard does take a bit less.
				else:
					keyboard_ratio = 0.477 # keyboard seems to take more space on iPhones despite larger resolution.
			elif screen_height > 1800:
				keyboard_ratio = 0.46
			elif screen_height > 1500:
				keyboard_ratio = 0.48
			
			if !is_full_screen():
				if OS.has_feature("web_android"):
					keyboard_ratio -= 0.035 # Bottom Android bar size takes either 3.5% of the screen for a bar with a horizontal line, or 7% with the actual bar with 3 buttons.
				elif is_web_ios(): # Apparently, Chrome also has huge bottom bar on iOS, and new safari version does not detect Safari using is_safari(), so we'll use one common formula for all iOS browsers.
					var window_height: float = float(DisplayServer.window_get_size().y)
					var ui_ratio: float = (1.0 - window_height / float(screen_height))
					var bottom_ui_ratio: float = ui_ratio / 3.0 # Assume that the bottom UI on Safari and other iOS browsers is at least 1/3 of the total UI + our top bar.
					keyboard_ratio -= bottom_ui_ratio
			approx_height = int(float(screen_height) * keyboard_ratio)
		else:
			keyboard_ratio = 0.55 # We should be safe if we assume that it takes 55% of the screen on mobile web in landscape mode.
			approx_height = int(float(screen_width) * keyboard_ratio)
		
		var tag_name: String = JavaScriptBridge.eval("document.activeElement.tagName")
		if tag_name == "TEXTAREA":
			return approx_height
		elif tag_name == "CANVAS":
			return 0
		else:
			print("Warning in virtual_keyboard_get_height: tag_name = " + tag_name)
			return 0
	elif is_mobile():
		DisplayServer.virtual_keyboard_get_height()
	return 0


static func is_portrait() -> bool:
	var size = DisplayServer.window_get_size() # Game window
	#var size = DisplayServer.screen_get_size() # The entire screen
	return size.y > size.x


static func get_resize_ratio() -> Vector2:
	var default_width: float = ProjectSettings.get_setting("display/window/size/viewport_width")
	var default_height: float = ProjectSettings.get_setting("display/window/size/viewport_height")
	var current_size: Vector2 = DisplayServer.window_get_size() # Convert to float
	var high_ratio: float = maxf(current_size.x, current_size.y) / maxf(default_width, default_height)
	var low_ratio: float = minf(current_size.x, current_size.y) / minf(default_width, default_height)
	if is_portrait(): # current_size.y > current_size.x:
		return Vector2(low_ratio, high_ratio)
	else:
		return Vector2(high_ratio, low_ratio)


static func get_resize_ratio_avg(is_font: bool = false) -> float:
	var resize_v: Vector2 = get_resize_ratio()
	var resize_ratio = (resize_v.x + resize_v.y) * 0.5
	#if is_font && (is_mobile() || is_mobile_web()):
		#resize_ratio *= 1.4 # Make all fonts 40% larger on mobile
	return resize_ratio


static func get_resized_texture(old_texture: Texture2D, scale_x: float = -1.0) -> Texture2D:
	var img: Image = old_texture.get_image()
	if img:
		var resize_ratio = get_resize_ratio()
		if scale_x > 0.01:
			resize_ratio *= scale_x
		var old_texture_size = old_texture.get_size()
		var new_texture_size = old_texture_size * resize_ratio
		img.resize(new_texture_size.x, new_texture_size.y, Image.INTERPOLATE_LANCZOS)  # High-quality resize
		var new_texture = ImageTexture.create_from_image(img)
		return new_texture
	return null


## Returns the scene name depending on whether we're in portrait, or landscape.
static func get_asset_name(asset_name: String) -> String:
	if is_portrait():
		var portrait_name = asset_name.replace(".tscn", "_portrait.tscn")
		if ResourceLoader.exists(portrait_name):
			return portrait_name
	
	return asset_name


static func find_parent_with_script(node):
	while node:  # Keep going up the hierarchy
		if node.get_script():  # Check if the parent has a script
			return node  # Return the first matching parent
		node = node.get_parent()  # Move to the next parent
	return null  # No parent with a script found


## Returns how many points are required to reach the specified level.
## level_1_threshold - how many points are required to reach level 2.
## next_level_modifier - after level 2 each following level will need next_level_modifier * <points to reach the previous level>.
static func get_level_threshold(level: int, level_1_threshold: int, next_level_modifier: float) -> int:
	if level < 1:
		return 0
	
	# Math explanation for the sum of exponentially higher thresholds for reaching the next level:
	# Sum of 1 + x + x ^ 2 + x ^ 3 + ... + x ^ lvl = (1 - x ^ (lvl + 1)) / (1 - x)
	# Since we start our level with 1 as opposed to 0, we need to subtract 1 from the lvl
	var threshold_float : float = float(level_1_threshold) * (1.0 - pow(next_level_modifier, float(level))) / (1.0 - next_level_modifier)
	return ceili(threshold_float)


## Returns the current level for current_value of a levelable attribute.
## level_1_threshold - how many points are required to reach level 2.
## next_level_modifier - after level 2 each following level will need next_level_modifier * <points to reach the previous level>.
static func get_level(current_value: int, level_1_threshold: int, next_level_modifier: float) -> int:
	if current_value < level_1_threshold:
		return 1
	
	# Math explanation: see the math in get_level_threshold, solve for lvl
	var level_modifier : float = 1.0 - float(current_value) * (1.0 - next_level_modifier) / float(level_1_threshold)
	# Godot only has natural log function, so this is how we can use it to get a log with an arbitrary base:
	var level_float : float = log(level_modifier) / log(next_level_modifier) # next_level_modifier is the base
	return int(level_float) + 1


static func unassign_left_click_from_action(action_name: String) -> void:
	var events = InputMap.action_get_events(action_name)
	for event in events:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			InputMap.action_erase_event(action_name, event)


## When true on mobile web, we'll need to fix having to double tap the chat button while virtual keyboard is open.
static func needs_double_tap_fix() -> bool:
	return OS.has_feature("web_android")


## Call this to make sure virtual keyboard works properly on mobile.
static func setup_virtual_keyboard() -> void:
	# Try to propagate touch event to the chat button while the virtual keyboard is open. Otherwise the player will have to tap it again on Android in Chrome.
	if needs_double_tap_fix():
		JavaScriptBridge.eval("""
			if (!window.godotKeyboardTouchListenerAdded) {
				console.log("godotKeyboardTouchListenerAdded is false");
				window.godotKeyboardTouchListenerAdded = true;
				window.godotPreventDoubleTapSpam = false;
				document.addEventListener("touchend", function(event) {
					console.log("touchend event detected:", event);
					console.log("Touch Position:", event.changedTouches[0]?.clientX, event.changedTouches[0]?.clientY);
					console.log("Event Target:", event.target);
					let active = document.activeElement;
					let canvasElement = document.querySelector("canvas");
					if (active && active.tagName == "TEXTAREA" && !window.godotPreventDoubleTapSpam) {
						console.log("TEXTAREA active during tap");
						let tapEvent = new TouchEvent("touchend", event);
						window.godotPreventDoubleTapSpam = true; // A hack to prevent this event from generating yet another tapEvent.
						tapEvent.preventDefault();
						setTimeout(() => {
							console.log("Trigger tapEvent:", tapEvent);
							console.log("tapEvent Touch Position:", tapEvent.changedTouches[0]?.clientX, event.changedTouches[0]?.clientY);
							console.log("tapEvent Target:", tapEvent.target);
							canvasElement.dispatchEvent(tapEvent);  // Replay tap
						}, 50);
						setTimeout(() => {
							window.godotPreventDoubleTapSpam = true; // Allow again propagating taps to the chat button next time the player types something.
						}, 500);
					}
				}, true);
			}
		""")
	
	# Try to fix TextEdit zooming in Safari on iOS
	if is_web_ios():
		JavaScriptBridge.eval("""
			let meta = document.querySelector('meta[name="viewport"]');
			if (!meta) {
				meta = document.createElement('meta');
				meta.name = "viewport";
				document.head.appendChild(meta);
			}
			meta.content = "width=device-width, initial-scale=1, maximum-scale=1, user-scalable=no";
		""")
	
	# Font size above 16 ensures that iOS won't try to zoom in when the player taps into TextEdit.
	# On iOS misplaced caret that we see comes from GodotDisplayVK.textarea and not from Godot's TextEdit box.
	# Trying to make the caret transparent using caret-color can cause the rest of the game to turn black while we type anything.
	# We use style.transform to position GodotDisplayVK.textarea completely offscreen so that misplaced textarea selection also won't be visible.
	if is_web_ios():
		JavaScriptBridge.eval("""
		(function() {
			let ta = document.querySelector("textarea");
			if (ta) {
				let style = ta.style;
				style.fontSize = "32px";
				style.lineHeight = "36px";
				style.position = "absolute";
				style.top = "0px";
				style.left = "0px";
				style.transform = "translate(-9999px, -9999px)";
				style.width = "100px";
				style.height = "100px";
			}
		})();
		""")
	
	# The App will be passing keyboard data using this event, so lets listen to it and set up our local window.appBridge 
	print("is_app = " + str(is_app()))
	if is_app():
		JavaScriptBridge.eval("""
			if (!window.godotAppBridgeListenerAdded) {
				console.log("godotAppBridgeListenerAdded is false");
				window.godotAppBridgeListenerAdded = true;
				window.appBridge = window.appBridge || {};
				window.addEventListener("message", function(event) {
					if (event.data?.type === "appBridge") {
						const bridge = event.data.data;
						window.appBridge.virtualKeyboardHeight = bridge.virtualKeyboardHeight;
						window.appBridge.virtualKeyboardVisible = bridge.virtualKeyboardVisible;
						window.appBridge.pixelScale = bridge.pixelScale;
						console.log("appBridge update", bridge);
					}
				}, true);
			}
		""")


## Convert names like "Amaro Valen\u00e7a" into "Amaro Valença".
static func decode_unicode_escapes(original_string: String) -> String:
	var wrapped := "\"" + original_string + "\"" # Note: extra quotes to simulate a JSON string
	var json := JSON.new()
	if json.parse(wrapped) == OK:
		return json.get_data()
	else:
		return original_string  # fallback


## For something like "engine12", "engine", 0.1, it'll return 2.2 (i.e. engine power is amplified by 120%)
static func get_mod_value(input_string: String, mod_name: String, point_value: float) -> float:
	if !input_string.begins_with(mod_name):
		return -1.0
	
	var number_string: String = input_string.substr(mod_name.length())
	if number_string.is_empty():
		return 1.0
	
	var mod_value: int = int(number_string)
	return 1.0 + float(number_string) * point_value
