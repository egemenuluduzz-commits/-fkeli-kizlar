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
	var radius := size.x * 0.35
	var knob := center + value * radius * 0.80
	draw_circle(center, radius, Color("301b3a77"), true, -1, true)
	draw_circle(center, radius, Color("ffe2acd9"), false, 1.6, true)
	for i in 4:
		var axis := Vector2.UP.rotated(i * PI / 2.0)
		var point := center + axis * (radius - 8)
		var base := point - axis * 5
		draw_polyline(PackedVector2Array([base - axis.orthogonal()*5, point,
			base + axis.orthogonal()*5]), Color("fff1d9"), 2.5, true)
	draw_circle(knob + Vector2(0,3), 25, Color("25152d88"), true, -1, true)
	draw_circle(knob, 24, Color("ffe6bcf5"), true, -1, true)
	draw_circle(knob, 19, Color("a85556"), false, 1.5, true)
	for i in 4:
		var axis := Vector2.RIGHT.rotated(PI * i / 2.0)
		draw_circle(knob + axis * 7, 4.4, Color("b6545b"), true, -1, true)
	draw_circle(knob, 3, Color("623851"), true, -1, true)
