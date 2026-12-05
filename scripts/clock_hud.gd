extends CanvasLayer
## Üstteki saat. 5 bölüm vardır, her bölüm 1 oyun saati = 10 gerçek dakikadır.
## Oyuncu bölümleri görmez; ekranda yalnızca saat vardır. Saat, açılış menüsünde "Başla"ya
## basılınca (start()) işlemeye başlar.

signal chapter_started(index: int)
signal story_finished

const GreekPanel := preload("res://scripts/greek_panel.gd")
const GreekStyle := preload("res://scripts/greek_style.gd")
const Fonts := preload("res://scripts/fonts.gd")
const SafeArea := preload("res://scripts/safe_area.gd")

const START_HOUR := 17 # 17:00 açılış (kafeden eve), sonra 18:00 - 23:00 beş bölüm
const SECONDS_PER_CHAPTER := 600.0
const CHAPTERS := ["Başlangıç", "Zam Mesajı", "Hesap Kitap", "Saklananlar", "Kapı Çalıyor", "Son Söz"]

## Denemek için büyüt: 60 yaparsan her bölüm 10 saniye sürer.
@export var time_scale := 1.0

var running := false
var _elapsed := 0.0
var _chapter := -1

var _time_label: Label
var _chapter_label: Label
var _progress: ProgressBar
var _banner: Label
var _banner_tween: Tween


func _ready() -> void:
	# Oyun duraklatılınca da düğme çalışsın.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_update()


func _process(delta: float) -> void:
	if not running or get_tree().paused or _elapsed >= total_seconds():
		return
	_elapsed = minf(_elapsed + delta * time_scale, total_seconds())
	_update()
	if _elapsed >= total_seconds():
		_show_banner("Gece 23:00. Gün bitti.")
		story_finished.emit()


func start() -> void:
	running = true


## Saatin gösterdiği yazı, ör. "18:00".
func time_text() -> String:
	return _time_label.text


## Şu anki bölüm (0'dan başlar).
func chapter() -> int:
	return maxi(_chapter, 0)


func total_seconds() -> float:
	return SECONDS_PER_CHAPTER * CHAPTERS.size()


func _update() -> void:
	var game_minutes := int(_elapsed / SECONDS_PER_CHAPTER * 60.0)
	_time_label.text = "%02d:%02d" % [START_HOUR + game_minutes / 60, game_minutes % 60]

	var chapter := mini(int(_elapsed / SECONDS_PER_CHAPTER), CHAPTERS.size() - 1)
	_progress.value = (_elapsed - chapter * SECONDS_PER_CHAPTER) / SECONDS_PER_CHAPTER
	if chapter != _chapter:
		_chapter = chapter
		var title := "Bölüm %d/%d: %s" % [chapter + 1, CHAPTERS.size(), CHAPTERS[chapter]]
		_chapter_label.text = title # gizli; bölüm adları oyuncuya gösterilmez
		chapter_started.emit(chapter)


func _show_banner(text: String) -> void:
	_banner.text = text
	_banner.modulate.a = 1.0
	if _banner_tween:
		_banner_tween.kill()
	_banner_tween = create_tween()
	_banner_tween.tween_interval(3.0)
	_banner_tween.tween_property(_banner, "modulate:a", 0.0, 1.0)


func _build_ui() -> void:
	var panel: Control = GreekPanel.new()
	panel.skin = "clock"
	panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	var top := SafeArea.top(self)
	panel.offset_left = -130.0
	panel.offset_right = 130.0
	panel.offset_top = top + 4.0
	panel.offset_bottom = top + 74.0
	add_child(panel)

	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 30.0
	box.offset_right = -30.0
	box.offset_top = 6.0
	box.offset_bottom = -12.0
	box.add_theme_constant_override("separation", 0)
	panel.add_child(box)

	_time_label = _make_label(36)
	_time_label.add_theme_color_override("font_color", GreekPanel.INK)
	box.add_child(_time_label)
	_chapter_label = _make_label(17)
	_chapter_label.add_theme_color_override("font_color", GreekPanel.TERRACOTTA)
	_chapter_label.visible = false
	box.add_child(_chapter_label)

	_progress = ProgressBar.new()
	_progress.max_value = 1.0
	_progress.step = 0.0
	_progress.show_percentage = false
	_progress.custom_minimum_size = Vector2(0, 6)
	for part in [["background", Color("d6c8a8")], ["fill", GreekPanel.TERRACOTTA]]:
		var style := StyleBoxFlat.new()
		style.bg_color = part[1]
		_progress.add_theme_stylebox_override(part[0], style)
	_progress.visible = false # bölüm ilerlemesi de gizli
	box.add_child(_progress)

	var pause_button := Button.new()
	pause_button.text = "Duraklat"
	pause_button.position = Vector2(14, top + 108.0)
	pause_button.custom_minimum_size = Vector2(120, 50)
	GreekStyle.dress_button(pause_button, 19)
	pause_button.pressed.connect(func() -> void:
		get_tree().paused = not get_tree().paused
		pause_button.text = "Devam et" if get_tree().paused else "Duraklat")
	add_child(pause_button)

	_banner = _make_label(28)
	_banner.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_banner.offset_top = top + 232.0
	_banner.offset_bottom = top + 280.0
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.add_theme_constant_override("outline_size", 10)
	_banner.add_theme_color_override("font_outline_color", Color("2a1420"))
	_banner.add_theme_color_override("font_color", Color("fbe7ae"))
	add_child(_banner)


func _make_label(font_size: int) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", Fonts.classic())
	label.add_theme_font_size_override("font_size", font_size)
	return label
