extends CanvasLayer
## Açılış menüsü: oyunun adı, başlangıç saati ve "Başla". Basınca saat işlemeye ve
## açılış sahnesi (Opening) oynamaya başlar.

const Fonts := preload("res://scripts/fonts.gd")
const GreekStyle := preload("res://scripts/greek_style.gd")

signal started

var _screen: Control

@onready var _clock := get_node("../ClockHud")


func _ready() -> void:
	layer = 10
	_screen = ColorRect.new()
	_screen.color = Color(0.09, 0.07, 0.14, 0.82)
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.mouse_filter = Control.MOUSE_FILTER_STOP # arkadaki düğmelere basılmasın
	add_child(_screen)

	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	column.grow_horizontal = Control.GROW_DIRECTION_BOTH
	column.grow_vertical = Control.GROW_DIRECTION_BOTH
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 18)
	_screen.add_child(column)

	column.add_child(_label("4 Öfkeli Kız", 40, Color("fbe7ae")))
	column.add_child(_label("Saat " + _clock.time_text(), 28, Color("f3e9da")))
	var gap := Control.new()
	gap.custom_minimum_size.y = 24.0
	column.add_child(gap)

	var button := Button.new()
	button.text = "Başla"
	button.custom_minimum_size = Vector2(220, 64)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	GreekStyle.dress_button(button, 26)
	button.pressed.connect(_on_start)
	column.add_child(button)


func _on_start() -> void:
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fade := create_tween()
	fade.tween_property(_screen, "modulate:a", 0.0, 0.6)
	fade.tween_callback(queue_free)
	_clock.start()
	started.emit()


func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", Fonts.classic())
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color("2a1420"))
	label.add_theme_constant_override("outline_size", 6)
	return label
