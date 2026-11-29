extends Control
## Gerçek çizim gelene kadar karakter yerine duran basit siluet.

var color := Color.WHITE:
	set(value):
		color = value
		queue_redraw()


func _draw() -> void:
	var middle := size.x / 2.0
	var body := StyleBoxFlat.new()
	body.bg_color = color
	body.corner_radius_top_left = 90
	body.corner_radius_top_right = 90
	draw_style_box(body, Rect2(middle - 100.0, 130.0, 200.0, size.y - 130.0))
	draw_circle(Vector2(middle, 75.0), 62.0, color.lightened(0.25), true, -1.0, true)
