extends CanvasLayer
## Diyaloğun görünümü: içinde konuşanın ayrıntılı çizimi olan konuşma balonu, isim ve seçimler.
## Hikâye burada yok; DEMO sadece görünümü denemek için örnek metindir.

signal speaker_changed(speaker: String)
signal choices_shown

const Characters := preload("res://scripts/characters.gd")
const GreekPanel := preload("res://scripts/greek_panel.gd")
const Fonts := preload("res://scripts/fonts.gd")
const GreekStyle := preload("res://scripts/greek_style.gd")
const SafeArea := preload("res://scripts/safe_area.gd")

# Dikey ekran ölçüleri (arayüz birimi)
const BOX_HEIGHT := 224.0
const PORTRAIT_SIZE := Vector2(125, 158)

const CHARACTERS := {
	"Demet": Color("d9645f"),
	"Jale": Color("5f8fd9"),
	"Bilge": Color("63b36b"),
	"İrem": Color("b06fc9"),
	"Nermin Hanım": Color("d9a441"),
	"Arda": Color("4fb3b3"),
	"Zerrin": Color("e0708f"),
}

# [konuşan, sol mu, metin]
const DEMO := [
	["Demet", true, "Bu bir örnek diyalog satırı. Konuşan karakterin adı yukarıda yazar."],
	["Jale", false, "Konuşanın çizimi balonun içinde görünür. Uzun cümleler alt satıra geçer."],
	["Zerrin", true, "Ben Zerrin. Ablam Bilge'nin odasında kalıyorum. (örnek satır)"],
	["İrem", true, "Sırada seçim ekranı var."],
]
const DEMO_CHOICES := ["Birinci seçenek", "İkinci seçenek", "Üçüncü seçenek"]

const LETTERS_PER_SECOND := 45.0

var _script: Array = DEMO
var _line := 0
var _done := Callable() # ara konuşma bitince çağrılır
var _saved := {}
var _typing: Tween

var _bubble: Control
var _row: HBoxContainer
var _frame: PanelContainer
var _portrait: TextureRect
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
	visible = true
	process_mode = Node.PROCESS_MODE_INHERIT
	_show_line(0)


func _finish() -> void:
	var done := _done
	_done = Callable()
	_script = DEMO
	_line = _saved.line
	_choices.visible = _saved.choices
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED
	done.call()


var _breath_time := 0.0


## Balondaki çizim de hafifçe nefes alır.
func _process(delta: float) -> void:
	_breath_time += delta
	_portrait.pivot_offset = Vector2(_portrait.size.x / 2.0, _portrait.size.y)
	_portrait.scale = Vector2(1.0, 1.0 + 0.014 * (0.5 - 0.5 * cos(_breath_time * TAU / 3.2)))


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

	# Konuşanın çizimi kendi tarafında, balonun içinde.
	_portrait.texture = Characters.picture(speaker, "portrait")
	var backdrop := GreekStyle.plate(color.lightened(0.72))
	for side in ["content_margin_left", "content_margin_right", "content_margin_bottom"]:
		backdrop.set(side, 0.0)
	_frame.add_theme_stylebox_override("panel", backdrop)
	_row.move_child(_frame, 0 if on_left else 1)
	_bubble.tail = 0.52 if on_left else 0.48

	var anchor := 0.0 if on_left else 1.0
	_name_panel.anchor_left = anchor
	_name_panel.anchor_right = anchor
	_name_panel.grow_horizontal = Control.GROW_DIRECTION_END if on_left else Control.GROW_DIRECTION_BEGIN
	_name_panel.offset_left = 30.0 if on_left else -30.0
	_name_panel.offset_right = _name_panel.offset_left
	_name_label.text = speaker
	_name_panel.add_theme_stylebox_override("panel", GreekStyle.plate(color.darkened(0.60).lerp(Color("382139"), 0.45)))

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
	_show_line(0)


func _build_ui() -> void:
	var screen := Control.new()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.gui_input.connect(_on_screen_input)
	add_child(screen)

	# Geniş monitörlerde yazı ve portreyi yan yana, ortada tut.
	var column := Control.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fit := func() -> void:
		var inset := maxf(0.0, (screen.size.x - 720.0) * 0.5)
		column.offset_left = inset
		column.offset_right = -inset
	screen.resized.connect(fit)
	fit.call()

	# Kutunun alt kenarı ana ekran çizgisinin üstünde kalır.
	var floor_line := SafeArea.bottom(self) + 6.0
	var box_top := floor_line + BOX_HEIGHT

	var panel: Control = GreekPanel.new()
	_bubble = panel
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 12.0
	panel.offset_right = -12.0
	panel.offset_top = -box_top
	panel.offset_bottom = -floor_line
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(panel)

	_row = HBoxContainer.new()
	_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_row.offset_left = 20.0
	_row.offset_right = -20.0
	_row.offset_top = 31.0 # İsim levhasına yer bırak.
	_row.offset_bottom = -22.0
	_row.add_theme_constant_override("separation", 14)
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(_row)

	_frame = PanelContainer.new()
	_frame.custom_minimum_size = PORTRAIT_SIZE
	_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_child(_frame)
	_portrait = TextureRect.new()
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(_portrait)

	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_child(box)

	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text.add_theme_font_override("font", Fonts.classic())
	_text.add_theme_font_size_override("font_size", 19)
	_text.add_theme_color_override("font_color", GreekPanel.INK)
	box.add_child(_text)

	_hint = Label.new()
	_hint.text = "Devam et"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.add_theme_font_override("font", Fonts.classic())
	_hint.add_theme_font_size_override("font_size", 16)
	_hint.add_theme_color_override("font_color", GreekPanel.TERRACOTTA)
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_hint)
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# İsim etiketi kutunun sol üst kenarına oturur.
	_name_panel = PanelContainer.new()
	_name_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_name_panel.offset_left = 30.0
	_name_panel.offset_top = -box_top - 30.0
	_name_panel.offset_bottom = -box_top + 20.0
	_name_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_name_panel)

	_name_label = Label.new()
	_name_label.add_theme_font_override("font", Fonts.fancy())
	_name_label.add_theme_font_size_override("font_size", 22)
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
