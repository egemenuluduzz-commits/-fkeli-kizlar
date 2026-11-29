extends CanvasLayer
## Diyaloğun görünümü: karakter yer tutucuları, isim etiketi, metin kutusu ve seçimler.
## Hikâye burada yok; DEMO sadece görünümü denemek için örnek metindir.

signal speaker_changed(speaker: String)
signal choices_shown

const Characters := preload("res://scripts/characters.gd")
const GreekPanel := preload("res://scripts/greek_panel.gd")
const Fonts := preload("res://scripts/fonts.gd")
const GreekStyle := preload("res://scripts/greek_style.gd")
const SafeArea := preload("res://scripts/safe_area.gd")

# Dikey ekran ölçüleri (arayüz birimi)
const BOX_HEIGHT := 230.0
const PORTRAIT_SIZE := Vector2(210, 280)

const CHARACTERS := {
	"Derya": Color("d9645f"),
	"Elif": Color("5f8fd9"),
	"Zeynep": Color("63b36b"),
	"Melis": Color("b06fc9"),
	"Nermin Hanım": Color("d9a441"),
	"Kerem": Color("4fb3b3"),
}

# [konuşan, sol mu, metin]
const DEMO := [
	["Derya", true, "Bu bir örnek diyalog satırı. Konuşan karakterin adı yukarıda yazar."],
	["Elif", false, "Karşıdaki karakter konuşunca o parlar, diğeri kararır. Uzun cümleler kutunun içinde alt satıra geçer."],
	["Melis", true, "Sırada seçim ekranı var."],
]
const DEMO_CHOICES := ["Birinci seçenek", "İkinci seçenek", "Üçüncü seçenek"]

const LETTERS_PER_SECOND := 45.0

var _script: Array = DEMO
var _line := 0
var _done := Callable() # ara konuşma bitince çağrılır
var _saved := {}
var _typing: Tween

var _left: TextureRect
var _right: TextureRect
var _name_panel: PanelContainer
var _name_label: Label
var _text: Label
var _hint: Label
var _choices: VBoxContainer


func _ready() -> void:
	_build_ui()
	_show_line(0)


## Kamerayı yeniden o anki konuşmaya çevirir (yürüme modundan dönünce).
func refocus() -> void:
	if _choices.visible:
		choices_shown.emit()
	else:
		_show_line(_line)


## Ana konuşmayı bekletip kısa bir ara konuşma oynatır. lines: DEMO ile aynı biçimde.
func play(lines: Array, done: Callable) -> void:
	_saved = {"line": _line, "choices": _choices.visible}
	_script = lines
	_done = done
	_choices.visible = false
	_left.visible = false
	_right.visible = false
	visible = true
	process_mode = Node.PROCESS_MODE_INHERIT
	_show_line(0)


func _finish() -> void:
	var done := _done
	_done = Callable()
	_script = DEMO
	_line = _saved.line
	_choices.visible = _saved.choices
	_left.visible = false
	_right.visible = false
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED
	done.call()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		_advance()


func _on_screen_input(event: InputEvent) -> void:
	# Telefonda dokunma da sol tık olarak gelir.
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_advance()


func _advance() -> void:
	if _choices.visible:
		return
	if _typing and _typing.is_running():
		# İlk dokunuş yazıyı tamamlar, ikincisi sonraki satıra geçer.
		_typing.kill()
		_text.visible_ratio = 1.0
		_hint.visible = true
	elif _line + 1 < _script.size():
		_show_line(_line + 1)
	elif _done.is_valid():
		_finish()
	else:
		_show_choices(DEMO_CHOICES)


func _show_line(index: int) -> void:
	_line = index
	var speaker: String = _script[index][0]
	var on_left: bool = _script[index][1]
	var color: Color = CHARACTERS[speaker]
	speaker_changed.emit(speaker)

	var active := _left if on_left else _right
	var other := _right if on_left else _left
	active.texture = Characters.picture(speaker, "portrait")
	active.visible = true
	active.modulate = Color.WHITE
	other.modulate = Color(0.45, 0.45, 0.5)

	_name_label.text = speaker
	_name_panel.add_theme_stylebox_override("panel", GreekStyle.plate(color.darkened(0.55)))

	_text.text = _script[index][2]
	_text.visible_ratio = 0.0
	_hint.visible = false
	if _typing:
		_typing.kill()
	_typing = create_tween()
	_typing.tween_property(_text, "visible_ratio", 1.0, _text.text.length() / LETTERS_PER_SECOND)
	_typing.tween_callback(func() -> void: _hint.visible = true)


func _show_choices(options: Array) -> void:
	for child in _choices.get_children():
		child.queue_free()
	for option: String in options:
		var button := Button.new()
		button.text = option
		button.custom_minimum_size = Vector2(390, 62)
		GreekStyle.dress_button(button, 22)
		button.pressed.connect(_on_choice)
		_choices.add_child(button)
	_hint.visible = false
	_choices.visible = true
	choices_shown.emit()


func _on_choice() -> void:
	# Örnek baştan başlar.
	_choices.visible = false
	_left.visible = false
	_right.visible = false
	_show_line(0)


func _build_ui() -> void:
	var screen := Control.new()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.gui_input.connect(_on_screen_input)
	add_child(screen)

	# Kutunun alt kenarı ana ekran çizgisinin üstünde kalır.
	var floor_line := SafeArea.bottom(self) + 6.0
	var box_top := floor_line + BOX_HEIGHT

	_left = _make_portrait(screen, 0.25, box_top - 24.0)
	_right = _make_portrait(screen, 0.75, box_top - 24.0)

	var panel: Control = GreekPanel.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 12.0
	panel.offset_right = -12.0
	panel.offset_top = -box_top
	panel.offset_bottom = -floor_line
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(panel)

	# Yazılar sütunların ve meander şeritlerinin içinde kalır.
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 26.0
	box.offset_right = -26.0
	box.offset_top = 36.0 # İsim levhasına yer bırak.
	box.offset_bottom = -18.0
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(box)

	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text.add_theme_font_override("font", Fonts.classic())
	_text.add_theme_font_size_override("font_size", 23)
	_text.add_theme_color_override("font_color", GreekPanel.INK)
	box.add_child(_text)

	_hint = Label.new()
	_hint.text = "Devam etmek için dokun ▶"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.add_theme_font_override("font", Fonts.classic())
	_hint.add_theme_font_size_override("font_size", 16)
	_hint.add_theme_color_override("font_color", GreekPanel.TERRACOTTA)
	box.add_child(_hint)

	# İsim etiketi kutunun sol üst kenarına oturur.
	_name_panel = PanelContainer.new()
	_name_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_name_panel.offset_left = 30.0
	_name_panel.offset_top = -box_top - 26.0
	_name_panel.offset_bottom = -box_top + 24.0
	_name_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(_name_panel)

	_name_label = Label.new()
	_name_label.add_theme_font_override("font", Fonts.fancy())
	_name_label.add_theme_font_size_override("font_size", 32)
	_name_label.add_theme_color_override("font_color", Color("fbe7ae"))
	_name_panel.add_child(_name_label)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_top = SafeArea.top(self) + 230.0 # üstteki düğmelerin altı
	center.offset_bottom = -box_top - 20.0
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(center)

	_choices = VBoxContainer.new()
	_choices.add_theme_constant_override("separation", 14)
	_choices.visible = false
	center.add_child(_choices)


func _make_portrait(parent: Control, anchor_x: float, above: float) -> TextureRect:
	var portrait := TextureRect.new()
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait.anchor_left = anchor_x
	portrait.anchor_right = anchor_x
	portrait.anchor_top = 1.0
	portrait.anchor_bottom = 1.0
	portrait.offset_left = -PORTRAIT_SIZE.x / 2.0
	portrait.offset_right = PORTRAIT_SIZE.x / 2.0
	portrait.offset_top = -above - PORTRAIT_SIZE.y
	portrait.offset_bottom = -above
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.visible = false
	parent.add_child(portrait)
	return portrait
