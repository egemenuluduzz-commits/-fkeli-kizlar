extends Camera3D
## Kameranın açısı sahnedeki ilk açıdır ve hiç eğilmez; kamera yalnızca yer değiştirir.
## - Konuşurken konuşanın odasına yaklaşır, seçim ekranında evin tamamına döner.
## - Yürürken karakteri izler; balkonda azıcık dışarı kayar ve sokak görünür.
## - Sağ üstteki düğmeler (istenirse) evin etrafında 60° döndürür; eğim aynı kalır.

const GreekStyle := preload("res://scripts/greek_style.gd")
const SafeArea := preload("res://scripts/safe_area.gd")

# Dikey ekranda görüş açısı yatayda sabittir; uzun iPhone'larda yalnızca yukarı-aşağı artar.
const HORIZONTAL_FOV := 30.0
const OVERVIEW_HALF_WIDTH := 9.4 # ekrana sığacak ev yarı genişliği (metre)
const ROOM_ZOOM := 1.4 # SPOTS uzaklıkları bununla çarpılır
const ROOM_LIFT := 0.11 # oda, ekran yüksekliğinin bu oranı kadar yukarıda durur

# karakter: [bakılan nokta (x, z), uzaklık]
const SPOTS := {
	"Demet": [Vector2(1.9, 2.0), 7.8], # Oda 1
	"Jale": [Vector2(12.6, 2.4), 7.5], # Oda 4, en büyük oda
	"Arda": [Vector2(12.6, 2.4), 7.5], # Jale'nin odası
	"Bilge": [Vector2(9.5, 2.1), 7.0], # Oda 3
	"Zerrin": [Vector2(9.5, 2.1), 7.0], # Bilge'nin odası
	"İrem": [Vector2(6.7, 1.9), 7.0], # Oda 2
	"Nermin Hanım": [Vector2(7.1, 15.3), 8.0], # karşı daire
}
const HOUSE_CENTER := Vector3(7.25, 0.5, 12.4) # sahanlık ve karşı daire de görünür
const MOVE_SECONDS := 0.9
const STEP := TAU / 6.0

const FOLLOW_DISTANCE := 14.0
const BALCONY_LEFT := -0.2 # karakter bunun solundaysa salon balkonunda
const BALCONY_RIGHT := 14.7 # sağındaysa mutfak balkonunda
const BALCONY_SLIDE := 1.8 # balkonda dışarı kayma (metre)
const BALCONY_SECONDS := 1.6

var _pitch: Basis
var _overview_target: Vector3
var _overview_distance: float

var _speaker := "" # boşsa evin tamamı
var _target: Vector3
var _distance: float
var _yaw := 0.0
var _yaw_goal := 0.0
var _move: Tween

var _followed: Node3D
## Yürürken konuşma açılınca karakter ekranda yukarıda dursun (metre).
var lift := 0.0
var zoom_factor := 1.0
var conversation_yaw := 0.0
var _slide := 0.0 # -1 sol balkon, 0 ev içi, +1 sağ balkon
var _buttons: CanvasLayer


# Kısa kenardaki görüş açısını koru. Geniş ekranda daha fazla oda görünür.
func _fit_view() -> void:
	var view := get_viewport().get_visible_rect().size
	keep_aspect = Camera3D.KEEP_HEIGHT if view.x > view.y else Camera3D.KEEP_WIDTH
	fov = HORIZONTAL_FOV


func _ready() -> void:
	# Genel görünüm sahnedeki kamera konumundan hesaplanır.
	_pitch = basis
	get_viewport().size_changed.connect(_fit_view)
	_fit_view()
	_overview_distance = OVERVIEW_HALF_WIDTH / tan(deg_to_rad(HORIZONTAL_FOV / 2.0))
	_overview_target = HOUSE_CENTER
	_target = _overview_target
	_distance = _overview_distance
	transform = Transform3D(_pitch, _target + _pitch.z * _distance)

	# Hafif derinlik bulanıklığı: odaklanılan yer net, uzağı ve yakını yumuşak.
	var lens := CameraAttributesPractical.new()
	lens.dof_blur_far_enabled = true
	lens.dof_blur_near_enabled = true
	lens.dof_blur_amount = 0.06
	attributes = lens
	_update_focus()

	var dialogue := get_node("../DialogueBox")
	dialogue.speaker_changed.connect(focus_on)
	dialogue.choices_shown.connect(show_overview)
	# Kamera döndürülmez; düğmeler yok.


## Kamerayı bir noktaya anında koyar (açılış sahnesi). Açı aynı kalır, yalnızca yer değişir.
func snap_to(target: Vector3, distance: float) -> void:
	if _move:
		_move.kill()
	_target = target
	_distance = distance
	_apply()


func set_buttons_visible(show: bool) -> void:
	if _buttons:
		_buttons.visible = show


func focus_on(speaker: String) -> void:
	_speaker = speaker if SPOTS.has(speaker) else ""
	if _followed == null:
		_go()


func show_overview() -> void:
	focus_on("")


## direction: +1 ya da -1, her seferinde 60°.
func turn(direction: int) -> void:
	_yaw_goal += direction * STEP
	if _followed == null:
		_go()


## Yürüme modunda kamera karakteri izler; null verilince izleme biter.
func follow(node: Node3D) -> void:
	_followed = node
	_slide = 0.0
	if node and _move:
		_move.kill()
	_update_focus()


func _process(delta: float) -> void:
	if _followed == null:
		return
	var at := _followed.position
	var side := 0.0
	if at.x < BALCONY_LEFT:
		side = -1.0
	elif at.x > BALCONY_RIGHT:
		side = 1.0
	_slide = move_toward(_slide, side, delta / BALCONY_SECONDS)

	var weight := 1.0 - exp(-6.0 * delta)
	var outward := signf(_slide) * smoothstep(0.0, 1.0, absf(_slide)) * BALCONY_SLIDE
	var framing := minf(lift, 1.25) if keep_aspect == Camera3D.KEEP_HEIGHT else lift
	var raised := Basis(Vector3.UP, _yaw) * Vector3(0, 0, framing)
	_target = _target.lerp(at + Vector3(outward, 0.5, 0) + raised, weight)
	_distance = lerpf(_distance, FOLLOW_DISTANCE * (zoom_factor if lift == 0.0 else 1.0) - lift * 0.68, weight)
	_yaw = lerpf(_yaw, _yaw_goal + conversation_yaw, weight)
	_apply()


func _go() -> void:
	var target := _overview_target
	var distance := _overview_distance
	if _speaker != "":
		var spot: Vector2 = SPOTS[_speaker][0]
		distance = SPOTS[_speaker][1] * ROOM_ZOOM
		# Diyalog altı kapattığı için oda ekranın üst yarısında durur.
		var view := get_viewport().get_visible_rect().size
		var screen_height := 2.0 * distance * tan(deg_to_rad(HORIZONTAL_FOV / 2.0)) * view.y / view.x
		var shift := screen_height * ROOM_LIFT / _pitch.z.y
		target = Vector3(spot.x, 0.5, spot.y) + Basis(Vector3.UP, _yaw_goal) * Vector3(0, 0, shift)
	elif absf(sin(_yaw_goal / 2.0)) > 0.1:
		# Yandan bakınca ev ekrana sığsın diye biraz uzaklaşılır.
		target = HOUSE_CENTER
		distance = _overview_distance * 1.38

	var from_target := _target
	var from_distance := _distance
	var from_yaw := _yaw
	if _move:
		_move.kill()
	_move = create_tween()
	_move.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_move.tween_method(func(t: float) -> void:
		_target = from_target.lerp(target, t)
		_distance = lerpf(from_distance, distance, t)
		_yaw = lerpf(from_yaw, _yaw_goal, t)
		_apply(), 0.0, 1.0, MOVE_SECONDS)


func _apply() -> void:
	var turned := Basis(Vector3.UP, _yaw) * _pitch
	# basis.z kameranın arkasını gösterir.
	transform = Transform3D(turned, _target + turned.z * _distance)
	_update_focus()


func _update_focus() -> void:
	# Yakınlaşınca net alan daralır; genel görünümde bütün ev neredeyse net kalır.
	var lens := attributes as CameraAttributesPractical
	var depth := _distance * 0.3
	lens.dof_blur_far_enabled = absf(_slide) < 0.2 # balkonda aşağıdaki sokak da net
	lens.dof_blur_far_distance = _distance + depth
	lens.dof_blur_far_transition = depth
	lens.dof_blur_near_distance = _distance - depth
	lens.dof_blur_near_transition = depth * 0.6


func _add_buttons() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	_buttons = layer

	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	row.offset_right = -14.0
	row.offset_left = -14.0
	row.offset_top = SafeArea.top(self) + 108.0
	row.add_theme_constant_override("separation", 10)
	layer.add_child(row)

	for item in [["◀", -1], ["▶", 1]]:
		var button := Button.new()
		button.text = item[0]
		button.custom_minimum_size = Vector2(70, 50)
		# Odak almaz: boşluk tuşu diyaloğu ilerletir, düğmeyi tetiklemez.
		GreekStyle.dress_button(button, 19)
		button.pressed.connect(turn.bind(item[1]))
		row.add_child(button)
