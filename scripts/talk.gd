extends Node
## Odalardaki karakterlerle konuşma: yürürken birinin yanına gelince "Konuş" düğmesi çıkar.
## Basınca ikisi birbirine döner ve kısa bir örnek konuşma oynar. Metinler ÖRNEKTİR.

const GreekStyle := preload("res://scripts/greek_style.gd")
const SafeArea := preload("res://scripts/safe_area.gd")

const PLAYER := "Demet"
const REACH := 1.3 # bu kadar yaklaşınca düğme çıkar (metre)
const LIFT := 2.25 # konuşurken kamera karakterleri diyalog kutusunun üstünde tutar
# Nermin Hanım kapıdan konuşulur (neighbour.gd), burada yok.
const SKIP := ["Demet", "Nermin Hanım"]

var _talking := false
var _near := ""
var _button: Button

@onready var _cast := get_node("../Characters")
@onready var _camera := get_node("../Camera")
@onready var _dialogue := get_node("../DialogueBox")
@onready var _walker := get_node("../Walker")


func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 3
	add_child(layer)
	var floor_line := SafeArea.bottom(self)
	_button = Button.new()
	GreekStyle.dress_button(_button, 22)
	_button.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_button.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_button.offset_left = -120.0
	_button.offset_right = 120.0
	_button.offset_bottom = -floor_line - (226.0 if SafeArea.touch_controls() else 18.0)
	_button.offset_top = _button.offset_bottom - 60.0
	_button.visible = false
	_button.pressed.connect(_start)
	layer.add_child(_button)


func _process(_delta: float) -> void:
	_near = ""
	if _walker.walking and not _talking and _walker.is_processing():
		var at: Vector3 = _cast.position_of(PLAYER)
		var best := REACH
		for speaker: String in _cast.CAST:
			if speaker in SKIP:
				continue
			var other: Vector3 = _cast.position_of(speaker)
			var gap := Vector2(other.x - at.x, other.z - at.z).length()
			if gap < best:
				best = gap
				_near = speaker
	_button.visible = _near != ""
	if _near != "":
		_button.text = "Konuş: " + _near


func _start() -> void:
	if _near == "" or _talking:
		return
	var speaker := _near
	_talking = true
	_cast.conversation_partner = speaker
	_button.visible = false
	_walker.set_busy(true)
	var me: Vector3 = _cast.position_of(PLAYER)
	var other: Vector3 = _cast.position_of(speaker)
	var toward := other - me
	_cast.place(PLAYER, me, atan2(toward.x, toward.z))
	_cast.turn_to(speaker, rad_to_deg(atan2(-toward.x, -toward.z)))
	# İki yüzü de görebilmek için kamerayı konuşma ekseninin yanına kaydır.
	var relative := toward.rotated(Vector3.UP, -_camera.rotation.y)
	_camera.conversation_yaw = clampf(wrapf(atan2(-relative.z, relative.x), -PI/2, PI/2), -0.85, 0.85)
	_camera.lift = LIFT
	_dialogue.play([
		[speaker, false, "Selam Demet! Bu bir örnek konuşma, gerçek metin sonra yazılacak."],
		[PLAYER, true, "Tamam, sonra yine gelirim."],
	], _end.bind(speaker))


func _end(speaker: String) -> void:
	_cast.turn_to(speaker, _cast.CAST[speaker][2])
	_camera.lift = 0.0
	_camera.conversation_yaw = 0.0
	_walker.set_busy(false)
	_talking = false
	_cast.conversation_partner = ""
