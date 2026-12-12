extends RefCounted
## Arayüzün ortak tarzı: ince altın çerçeveli krem levhalar.
## assets/ui/button.png konursa düğmeler onu kullanır.

const BUTTON_SKIN := "res://assets/ui/button.png"
const GreekPanel := preload("res://scripts/greek_panel.gd")
const Fonts := preload("res://scripts/fonts.gd")


static func plate(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(18)
	style.set_border_width_all(1)
	style.border_color = GreekPanel.GOLD
	style.shadow_color = Color("29152e55")
	style.shadow_size = 3
	style.content_margin_left = 24.0
	style.content_margin_right = 24.0
	style.content_margin_top = 4.0
	style.content_margin_bottom = 4.0
	return style


static func dress_button(button: Button, font_size: int) -> void:
	button.add_theme_font_override("font", Fonts.classic())
	button.add_theme_font_size_override("font_size", font_size)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, Color("ffefd1"))
	button.add_theme_stylebox_override("normal", plate(Color("402944")))
	button.add_theme_stylebox_override("hover", plate(Color("61395a")))
	button.add_theme_stylebox_override("pressed", plate(Color("872f50")))
	button.focus_mode = Control.FOCUS_NONE
	if ResourceLoader.exists(BUTTON_SKIN):
		var skin := StyleBoxTexture.new()
		skin.texture = load(BUTTON_SKIN)
		skin.set_texture_margin_all(GreekPanel.SKIN_MARGIN)
		for state in ["normal", "hover", "pressed"]:
			button.add_theme_stylebox_override(state, skin)
