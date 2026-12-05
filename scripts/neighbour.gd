extends Node
## Karşı dairenin kapısı: yürürken yanına gelince "Kapıyı çal" çıkar. Kapı açılır,
## Nermin Hanım ile kısa bir ara konuşma olur. Her bölümde bir kez konuşulabilir.
## Replikler ÖRNEKTİR; gerçek hikâye yazılınca değişecek.

const GreekStyle := preload("res://scripts/greek_style.gd")
const SafeArea := preload("res://scripts/safe_area.gd")

const REACH := 1.0 # kapıya bu kadar yaklaşınca düğme çıkar (metre)
const LIFT := 3.0
const HOST := "Nermin Hanım"
const GUEST := "Demet"

# bölüm: [konuşan, sol mu, metin]
const TALKS := [
	[[HOST, false, "Demet? İşten yeni mi geldin kızım?"], [GUEST, true, "Evet Nermin Hanım, şimdi geldim."],
		[HOST, false, "İyi, iyi. Akşam bir uğrarım size."]],
	[[HOST, false, "Demet? Mesajımı gördün herhalde."], [GUEST, true, "Gördüm Nermin Hanım. Zammı konuşabilir miyiz?"],
		[HOST, false, "Konuşuruz kızım ama rakam belli. Akşam uğrarım."]],
	[[HOST, false, "Hayırdır, daha hesap yapmadınız mı?"], [GUEST, true, "Yapıyoruz. Biraz süre isteyecektik."],
		[HOST, false, "Süre olur da, sözleşme bekler mi bilmem."]],
	[[HOST, false, "Geçen ayın kirası eksik yattı, haberin var mı?"], [GUEST, true, "...Eksik mi? Ben tamamlamıştım."],
		[HOST, false, "Sor bakalım arkadaşlarına."]],
	[[HOST, false, "Ben de tam size geliyordum."], [GUEST, true, "Kızlar biraz gergin, yumuşak girelim mi?"],
		[HOST, false, "Bakarız. Çayınız varsa olur."]],
	[[HOST, false, "Bu saatte kapı çalınır mı yavrum?"], [GUEST, true, "Son bir şey soracaktım. Kalırsak indirim olur mu?"],
		[HOST, false, "Yarın sabah söylerim. İyi geceler."]],
]
const AGAIN := [[HOST, false, "Bu saat için konuşacağımızı konuştuk kızım."]]

var _visiting := false
var _talked := {}
var _button: Button
var _knock: Label

@onready var _house := get_node("../House")
@onready var _cast := get_node("../Characters")
@onready var _camera := get_node("../Camera")
@onready var _dialogue := get_node("../DialogueBox")
@onready var _walker := get_node("../Walker")
@onready var _clock := get_node("../ClockHud")


func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 3
	add_child(layer)
	var floor_line := SafeArea.bottom(self)

	_button = Button.new()
	_button.text = "Kapıyı çal"
	GreekStyle.dress_button(_button, 22)
	_button.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_button.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_button.offset_left = -100.0
	_button.offset_right = 100.0
	_button.offset_top = -floor_line - 286.0
	_button.offset_bottom = -floor_line - 226.0
	_button.visible = false
	_button.pressed.connect(knock)
	layer.add_child(_button)

	_knock = Label.new()
	_knock.text = "Tık tık tık..."
	_knock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_knock.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_knock.offset_top = SafeArea.top(self) + 280.0
	_knock.offset_bottom = _knock.offset_top + 40.0
	_knock.add_theme_font_size_override("font_size", 30)
	_knock.add_theme_constant_override("outline_size", 10)
	_knock.add_theme_color_override("font_outline_color", Color("2a1420"))
	_knock.visible = false
	layer.add_child(_knock)


func _process(_delta: float) -> void:
	var near := false
	if _walker.walking and not _visiting:
		var at: Vector3 = _cast.position_of(GUEST)
		var door: Vector3 = _house.NEIGHBOUR_DOOR
		near = Vector2(at.x - door.x, at.z - door.z).length() < REACH
	_button.visible = near


func knock() -> void:
	if _visiting:
		return
	_visiting = true
	_button.visible = false
	_walker.set_busy(true)
	# Kapıda karşılıklı dururlar.
	var guest := Vector3(7.85, 0.02, 13.7)
	var host := Vector3(6.85, 0.02, 14.1)
	var toward := host - guest
	_cast.place(GUEST, guest, atan2(toward.x, toward.z))
	_camera.lift = LIFT
	_knock.visible = true
	await get_tree().create_timer(1.0, false).timeout
	_knock.visible = false
	_house.open_neighbour_door(true)
	_cast.place(HOST, host, atan2(-toward.x, -toward.z))
	await get_tree().create_timer(0.5, false).timeout

	var chapter: int = _clock.chapter()
	var lines: Array = AGAIN if _talked.has(chapter) else TALKS[chapter]
	_talked[chapter] = true
	_dialogue.play(lines, _leave)


func _leave() -> void:
	_house.open_neighbour_door(false)
	_cast.stop(HOST, true)
	_camera.lift = 0.0
	_walker.set_busy(false)
	_visiting = false
