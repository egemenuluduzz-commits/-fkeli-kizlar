extends Control
## Parmakla ya da fareyle sürüklenen basit joystick. value: -1..1 arası yön.

var value := Vector2.ZERO


func _gui_input(event: InputEvent) -> void:
	# Telefonda dokunma da fare olayı olarak gelir.
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_set_value(event.position if event.pressed else size / 2.0)
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_set_value(event.position)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		value = Vector2.ZERO
		queue_redraw()


func _set_value(at: Vector2) -> void:
	value = ((at - size / 2.0) / (size.x * 0.35)).limit_length(1.0)
	queue_redraw()


func _draw() -> void:
	var center := size / 2.0
	draw_circle(center, size.x / 2.0, Color(0, 0, 0, 0.35), true, -1.0, true)
	draw_circle(center + value * size.x * 0.3, size.x * 0.2, Color(1, 1, 1, 0.75), true, -1.0, true)
