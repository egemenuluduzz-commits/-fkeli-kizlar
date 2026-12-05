extends CanvasLayer
## Başlık ekranı: arkada akşam sokağı (kamera yavaşça kayar), üstte oyunun adı,
## altta dört kız ve kedi piksel hâlleriyle, "Başla" düğmesi. Basınca started yayınlanır.

signal started

const Fonts := preload("res://scripts/fonts.gd")
const GreekStyle := preload("res://scripts/greek_style.gd")
const SafeArea := preload("res://scripts/safe_area.gd")
const Cat := preload("res://scripts/cat.gd")

const INK := Color("2a1420")
const GOLD := Color("fbe7ae")
const ROSE := Color("ff8fb1")
# Demet, Jale, Bilge, İrem (resim klasörleri eski adlarla)
const GIRLS := ["derya", "elif", "zeynep", "melis"]
const SCALE := 5.0

var _title: Control
var _girls: Array[TextureRect] = []
var _frames := []
var _button: Button
var _time := 0.0


func _ready() -> void:
	layer = 15
	var screen := Control.new()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(screen)
	var top := SafeArea.top(self)
	var bottom := SafeArea.bottom(self)

	# Üstte ve altta koyulaşan perde: yazılar sahnenin üstünde rahat okunur.
	for edge: Array in [[Control.PRESET_TOP_WIDE, 520.0, true], [Control.PRESET_BOTTOM_WIDE, 640.0, false]]:
		var shade := TextureRect.new()
		var gradient := Gradient.new()
		gradient.colors = PackedColorArray([Color(0.08, 0.05, 0.12, 0.92), Color(0.08, 0.05, 0.12, 0.0)])
		var texture := GradientTexture2D.new()
		texture.gradient = gradient
		texture.fill_from = Vector2(0, 0) if edge[2] else Vector2(0, 1)
		texture.fill_to = Vector2(0, 1) if edge[2] else Vector2(0, 0)
		shade.texture = texture
		shade.stretch_mode = TextureRect.STRETCH_SCALE
		shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shade.set_anchors_and_offsets_preset(edge[0])
		if edge[2]:
			shade.offset_bottom = edge[1]
		else:
			shade.offset_top = -edge[1]
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		screen.add_child(shade)

	# Oyunun adı: iri pembe "4" ve altın "Öfkeli Kız", koyu kalın kontur ve gölge
	_title = VBoxContainer.new()
	_title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_title.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_title.offset_top = top + 120.0
	_title.add_theme_constant_override("separation", -26)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(_title)
	_title.add_child(_big("4", 120, ROSE))
	_title.add_child(_big("Öfkeli Kız", 64, GOLD))
	var line := ColorRect.new()
	line.color = Color(GOLD, 0.7)
	line.custom_minimum_size = Vector2(150, 2)
	line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var gap := Control.new()
	gap.custom_minimum_size.y = 40.0
	_title.add_child(gap)
	_title.add_child(line)

	# Dört kız ve kedi, yan yana
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	row.offset_bottom = -bottom - 250.0
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", -12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(row)
	for id: String in GIRLS:
		var frames := []
		for file in ["0", "0_b", "0_k", "0_bk"]:
			frames.append(load("res://assets/characters/%s/%s.png" % [id, file]))
		_frames.append(frames)
		var girl := TextureRect.new()
		girl.texture = frames[0]
		girl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		girl.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		girl.custom_minimum_size = Vector2(18, 30) * SCALE
		girl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(girl)
		_girls.append(girl)
	var cat_holder := Control.new()
	cat_holder.custom_minimum_size = Vector2(18 * 3.0, 30 * SCALE)
	cat_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(cat_holder)
	var cat := TextureRect.new()
	var painter: Node = Cat.new()
	cat.texture = ImageTexture.create_from_image(painter._draw(false, false))
	painter.free()
	cat.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cat.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cat.size = Vector2(18, 14) * 3.0
	cat.position = Vector2(0, 30 * SCALE - cat.size.y - 6.0)
	cat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cat_holder.add_child(cat)

	_button = Button.new()
	_button.text = "Başla"
	_button.custom_minimum_size = Vector2(240, 66)
	GreekStyle.dress_button(_button, 28)
	_button.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_button.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_button.offset_left = -120.0
	_button.offset_right = 120.0
	_button.offset_top = -bottom - 190.0
	_button.offset_bottom = -bottom - 124.0
	_button.pivot_offset = Vector2(120, 33)
	_button.pressed.connect(_on_start)
	screen.add_child(_button)

	var version := Label.new()
	version.text = "v0.1"
	version.add_theme_font_override("font", Fonts.classic())
	version.add_theme_font_size_override("font_size", 14)
	version.add_theme_color_override("font_color", Color(GOLD, 0.55))
	version.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	version.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	version.grow_vertical = Control.GROW_DIRECTION_BEGIN
	version.offset_right = -14.0
	version.offset_bottom = -bottom - 10.0
	screen.add_child(version)

	# Açılırken yazı yukarıdan süzülür
	_title.modulate.a = 0.0
	var intro := create_tween().set_parallel()
	intro.tween_property(_title, "modulate:a", 1.0, 1.4).set_delay(0.6)
	intro.tween_property(_title, "offset_top", top + 150.0, 1.6).from(top + 110.0).set_delay(0.6) \
		.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_time += delta
	# Kızlar nefes alıp göz kırpar; düğme hafifçe nabız atar.
	for i in _girls.size():
		var phase := i * 0.83
		var breath := int(fmod(_time + phase, 3.2) > 1.76)
		var blink := int(fmod(_time + phase * 1.7, 4.1) < 0.14)
		_girls[i].texture = _frames[i][breath + blink * 2]
	if not _button.disabled:
		_button.scale = Vector2.ONE * (1.0 + 0.025 * sin(_time * 2.6))


func _on_start() -> void:
	_button.disabled = true
	started.emit()


func _big(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", Fonts.classic())
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", INK)
	label.add_theme_constant_override("outline_size", int(font_size * 0.18))
	label.add_theme_color_override("font_shadow_color", Color(0.05, 0.02, 0.08, 0.7))
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", int(font_size * 0.08))
	label.add_theme_constant_override("shadow_outline_size", int(font_size * 0.18))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
