extends Control

@export var crosshair_color: Color = Color.RED
@export var crosshair_outline_color: Color = Color.BLACK
@export var crosshair_size: float = 25.0
@export var thickness: float = 2.0

func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	size = get_viewport().size

func _process(_delta):
	queue_redraw()

func _draw():
	var mouse_pos = get_global_mouse_position()
	
	# Draw crosshair with outline effect
	# Horizontal line
	draw_line(
		mouse_pos - Vector2(crosshair_size, 0),
		mouse_pos - Vector2(5, 0),
		crosshair_outline_color,
		thickness + 2
	)
	draw_line(
		mouse_pos + Vector2(5, 0),
		mouse_pos + Vector2(crosshair_size, 0),
		crosshair_outline_color,
		thickness + 2
	)
	
	# Vertical line
	draw_line(
		mouse_pos - Vector2(0, crosshair_size),
		mouse_pos - Vector2(0, 5),
		crosshair_outline_color,
		thickness + 2
	)
	draw_line(
		mouse_pos + Vector2(0, 5),
		mouse_pos + Vector2(0, crosshair_size),
		crosshair_outline_color,
		thickness + 2
	)
	
	# Main crosshair (thinner)
	draw_line(
		mouse_pos - Vector2(crosshair_size, 0),
		mouse_pos - Vector2(5, 0),
		crosshair_color,
		thickness
	)
	draw_line(
		mouse_pos + Vector2(5, 0),
		mouse_pos + Vector2(crosshair_size, 0),
		crosshair_color,
		thickness
	)
	draw_line(
		mouse_pos - Vector2(0, crosshair_size),
		mouse_pos - Vector2(0, 5),
		crosshair_color,
		thickness
	)
	draw_line(
		mouse_pos + Vector2(0, 5),
		mouse_pos + Vector2(0, crosshair_size),
		crosshair_color,
		thickness
	)
	
	# Center dot
	draw_circle(mouse_pos, 4, crosshair_outline_color)
	draw_circle(mouse_pos, 2, crosshair_color)

func _exit_tree():
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
