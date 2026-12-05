extends Node
## Oyunun başı: başlık ekranı -> kafe (Demet barista, öğleden akşama) -> 17:00 devir ->
## canlı öğrenci sokağı, iki barın arasındaki apartman kapısı -> lobi ve asansör ->
## 6. kat sahanlığı. Demet asansörden çıkınca "arrived" yayınlanır, Opening devam eder.
## Ses yok (sonra eklenecek). Kamera açısı hiç değişmez, yalnızca yer değiştirir.

signal arrived

const Extra := preload("res://scripts/extra.gd")
const Sets := preload("res://scripts/sets.gd")
const TitleScreen := preload("res://scripts/title_screen.gd")
const Fonts := preload("res://scripts/fonts.gd")
const GreekStyle := preload("res://scripts/greek_style.gd")
const SafeArea := preload("res://scripts/safe_area.gd")

const AFTERNOON := Color("ffe2a0")
const SUNSET := Color("ff9a5c")
const DUSK := Color("8a74c4")

var _skipping := false
var _done := false
var _time := 0.0
var _follow: Node3D
var _follow_distance := 11.0
var _drift := false # başlık ekranında kamera yavaşça kayar

var _fade: ColorRect
var _caption: Label
var _skip: Button
var _stage: Node3D # duman, parıltı gibi geçici şeyler

@onready var _sets := get_node("../Sets")
@onready var _cast := get_node("../Characters")
@onready var _camera := get_node("../Camera")
@onready var _walker := get_node("../Walker")
@onready var _clock := get_node("../ClockHud")
@onready var _dialogue := get_node("../DialogueBox")
@onready var _house := get_node("../House")


func _ready() -> void:
	_build_ui()
	_stage = Node3D.new()
	get_node("..").add_child.call_deferred(_stage)
	_start.call_deferred()


func _start() -> void:
	# Oyun arayüzü açılış bitene kadar gizli
	_clock.visible = false
	_camera.set_buttons_visible(false)
	_camera.set_process(false)
	_walker.show_mode_button(false)
	_dialogue.visible = false
	_dialogue.process_mode = Node.PROCESS_MODE_DISABLED
	_cast.set_names_visible(false)
	_street_life()
	# Başlık ekranının arkasında akşam sokağı
	_drift = true
	for sign: Label3D in _sets.signs:
		sign.visible = false # başlığın arkasında yazı karmaşası olmasın
	var title: CanvasLayer = TitleScreen.new()
	add_child(title)
	_fade.color.a = 1.0
	await _fade_to(0.0, 1.2)
	await title.started
	_drift = false
	await _fade_to(1.0, 0.8)
	title.queue_free()
	for sign: Label3D in _sets.signs:
		sign.visible = true
	_skip.visible = true
	await _cafe()
	if not _skipping:
		await _street()
	if not _skipping:
		await _lobby()
	if not _skipping:
		await _landing()


func _process(delta: float) -> void:
	_time += delta
	if _drift:
		var target := Sets.STREET + Vector3(-1.4 + 2.2 * sin(_time * 0.12), 1.6, 1.4)
		_camera.snap_to(target, 13.0)
	elif _follow and is_instance_valid(_follow):
		var goal := _follow.global_position + Vector3(0, 0.5, 0)
		var current: Vector3 = _camera._target
		_camera.snap_to(current.lerp(goal, 1.0 - exp(-5.0 * delta)), _follow_distance)


# --- Kafe ---------------------------------------------------------------------

func _cafe() -> void:
	var c := Sets.CAFE
	var demet: Node3D = _extra("demet_cafe", c + Vector3(1.3, 0, 1.1), PI)
	var customer: Node3D = _extra("customer_a", c + Vector3(2.6, 0, 2.8), PI)
	_extra("customer_b", c + Vector3(7.1, 0, 3.0), PI)
	_extra("customer_c", c + Vector3(7.65, 0, 5.4), -PI / 2.0)
	_camera.snap_to(c + Vector3(4.1, 0.5, 1.6), 13.0)
	_sets.cafe_window.emission = AFTERNOON
	_sets.cafe_window.albedo_color = AFTERNOON
	# Öğleden akşama: camın rengi kızıla sonra mora döner, lambalar yanar.
	var evening := create_tween()
	evening.tween_method(_light_cafe, 0.0, 1.0, 22.0)
	_show_caption("16:40")
	await _fade_to(0.0, 1.0)
	if _skipping: return

	# Espresso: makineden buhar
	await _steam(2.4)
	if _skipping: return
	await demet.walk_path([Vector2(c.x + 2.6, c.z + 1.15)], 1.2)
	demet.face(Vector2(0, 1))
	_sets.cafe_cup.visible = true
	await _wait(1.2)
	if _skipping: return
	# Müşteri kahvesini alır ve çıkar
	_sets.cafe_cup.visible = false
	customer.walk_path([Vector2(c.x + 2.6, c.z + 3.0), Vector2(c.x + 4.9, c.z + 2.9), Vector2(c.x + 6.4, c.z + 4.3),
		Vector2(c.x + 8.8, c.z + 4.5)], 1.3)
	# Bardak parlatma
	await demet.walk_path([Vector2(c.x + 3.75, c.z + 1.1)], 1.2)
	demet.face(Vector2(0, -1))
	await _sparkle(c + Vector3(3.75, 1.25, 0.4), 2.2)
	customer.visible = false
	if _skipping: return
	# Masa silme
	await demet.walk_path([Vector2(c.x + 4.9, c.z + 1.1), Vector2(c.x + 4.9, c.z + 2.9), Vector2(c.x + 5.6, c.z + 3.0)], 1.3)
	demet.face(Vector2(0, 1))
	await _wipe(c + Vector3(5.6, 0.77, 3.6), 2.0)
	if _skipping: return
	# Akşam olur: iş arkadaşı gelir, 17:00'de günü devreder
	while evening.is_running() and not _skipping:
		await get_tree().process_frame
	_show_caption("17:00")
	var coworker: Node3D = _extra("coworker", c + Vector3(8.8, 0, 4.5), -PI / 2.0)
	await coworker.walk_path([Vector2(c.x + 6.6, c.z + 4.4), Vector2(c.x + 6.0, c.z + 3.2)], 1.3)
	coworker.face(Vector2(-1, -0.1))
	demet.face(Vector2(1, 0.1))
	await _wait(1.4)
	if _skipping: return
	# Önlüğünü çıkarır
	var leaving: Node3D = _extra("derya", demet.position, demet.facing)
	demet.queue_free()
	coworker.walk_path([Vector2(c.x + 4.9, c.z + 2.6), Vector2(c.x + 4.9, c.z + 1.1), Vector2(c.x + 1.6, c.z + 1.1)], 1.2)
	await _wait(0.5)
	_follow = leaving
	_follow_distance = 13.0
	await leaving.walk_path([Vector2(c.x + 6.9, c.z + 4.4), Vector2(c.x + 8.9, c.z + 4.5)], 1.3)
	await _fade_to(1.0, 0.7)
	_follow = null


func _light_cafe(t: float) -> void:
	var glass := AFTERNOON.lerp(SUNSET, minf(t * 1.6, 1.0)).lerp(DUSK, clampf(t * 1.6 - 0.6, 0.0, 1.0))
	_sets.cafe_window.emission = glass
	_sets.cafe_window.albedo_color = glass
	_sets.cafe_window.emission_energy_multiplier = lerpf(1.3, 0.7, t)
	_sets.cafe_bulbs.emission_energy_multiplier = lerpf(0.2, 2.4, t)
	for light: OmniLight3D in _sets.cafe_lamps:
		light.light_energy = lerpf(0.15, 1.1, t)


func _steam(seconds: float) -> void:
	var end := _time + seconds
	while _time < end and not _skipping:
		var puff := _ball(Color(1, 1, 1, 0.7), 0.05)
		puff.position = _sets.steam_spot + Vector3(randf_range(-0.05, 0.05), 0, 0)
		var rise := create_tween().set_parallel()
		rise.tween_property(puff, "position:y", puff.position.y + 0.6, 1.2)
		rise.tween_property(puff, "scale", Vector3.ONE * 2.4, 1.2)
		rise.tween_property(puff.material_override, "albedo_color:a", 0.0, 1.2)
		rise.chain().tween_callback(puff.queue_free)
		await _wait(0.18)


func _sparkle(at: Vector3, seconds: float) -> void:
	var end := _time + seconds
	while _time < end and not _skipping:
		var star := _ball(Color(1, 0.97, 0.8, 1.0), 0.025)
		star.position = at + Vector3(randf_range(-0.15, 0.15), randf_range(-0.1, 0.12), 0.1)
		var twinkle := create_tween()
		twinkle.tween_property(star, "scale", Vector3.ONE * 1.8, 0.2)
		twinkle.tween_property(star, "scale", Vector3.ZERO, 0.25)
		twinkle.tween_callback(star.queue_free)
		await _wait(0.22)


func _wipe(at: Vector3, seconds: float) -> void:
	var cloth: Node3D = _sets.cafe_cloth
	cloth.visible = true
	var end := _time + seconds
	while _time < end and not _skipping:
		cloth.global_position = at + Vector3(0.18 * sin(_time * 9.0), 0, 0.06 * cos(_time * 4.5))
		await get_tree().process_frame
	cloth.visible = false


# --- Sokak ----------------------------------------------------------------------

var _street_ready := false


## Barların önünde sohbet eden gruplar ve kaldırımda yürüyenler (başlıkta da görünür).
func _street_life() -> void:
	if _street_ready:
		return
	_street_ready = true
	var s := Sets.STREET
	for person: Array in [["street_c", Vector3(-7.9, 0, 1.6), 0.6], ["street_d", Vector3(-7.2, 0, 1.9), -2.3],
			["street_e", Vector3(1.9, 0, 1.5), 1.2], ["street_f", Vector3(2.6, 0, 1.9), -2.0],
			["customer_b", Vector3(4.5, 0, 1.4), 0.0], ["customer_c", Vector3(-11.5, 0, 2.2), 0.4]]:
		_extra(person[0], s + person[1], person[2])
	_loop_walker("street_a", s + Vector3(14, 0, 2.55), -1.0)
	_loop_walker("street_b", s + Vector3(-15, 0, 2.75), 1.0)


func _loop_walker(id: String, at: Vector3, direction: float) -> void:
	var walker: Node3D = _extra(id, at, direction * PI / 2.0)
	while is_instance_valid(walker):
		var goal := Sets.STREET.x - direction * -17.0
		await walker.walk_path([Vector2(goal, at.z)], 1.1)
		walker.position.x = Sets.STREET.x - direction * 17.0


func _street() -> void:
	var s := Sets.STREET
	var demet: Node3D = _extra("derya", s + Vector3(-13.5, 0, 1.75), PI / 2.0)
	_follow = demet
	_follow_distance = 11.5
	_camera.snap_to(demet.global_position + Vector3(0, 0.5, 0), _follow_distance)
	await _fade_to(0.0, 0.8)
	if _skipping: return
	await demet.walk_path([Vector2(s.x - 1.4, s.z + 1.75), Vector2(s.x - 1.4, s.z + 0.75)], 1.3)
	demet.face(Vector2(0, -1))
	if _skipping: return
	create_tween().tween_property(_sets.street_door, "rotation:y", deg_to_rad(-100.0), 0.8) \
		.set_trans(Tween.TRANS_SINE)
	await _wait(0.6)
	await demet.walk_path([Vector2(s.x - 1.4, s.z + 0.05)], 1.0)
	await _fade_to(1.0, 0.6)
	_follow = null
	demet.queue_free()
	_sets.street_door.rotation.y = 0.0


# --- Lobi ve asansör ----------------------------------------------------------------

func _lobby() -> void:
	var l := Sets.LOBBY
	var demet: Node3D = _extra("derya", l + Vector3(5.6, 0, 2.45), -PI / 2.0)
	_camera.snap_to(l + Vector3(2.7, 0.5, 2.0), 8.0)
	_sets.lobby_floor.text = "6"
	await _fade_to(0.0, 0.7)
	if _skipping: return
	await demet.walk_path([Vector2(l.x + 4.2, l.z + 2.4), Vector2(l.x + 2.6, l.z + 1.2)], 1.2)
	demet.face(Vector2(0, -1))
	await _wait(0.4)
	# Asansör aşağı iner: 6, 5, ... 0; kapılar açılır
	for floor_number in range(5, -1, -1):
		_sets.lobby_floor.text = str(floor_number)
		await _wait(0.32)
	if _skipping: return
	_slide_lobby_doors(true)
	await _wait(0.9)
	await demet.walk_path([Vector2(l.x + 2.6, l.z + 0.4)], 1.0)
	demet.face(Vector2(0, 1))
	await _wait(0.3)
	demet.visible = false # kabine girdi
	_slide_lobby_doors(false)
	await _wait(1.0)
	# Yukarı: 0'dan 6'ya
	for floor_number in range(1, 7):
		_sets.lobby_floor.text = str(floor_number)
		await _wait(0.4)
	await _fade_to(1.0, 0.6)
	demet.queue_free()


func _slide_lobby_doors(open: bool) -> void:
	var tween := create_tween().set_parallel()
	for i in _sets.lobby_doors.size():
		var side := -1.0 if i == 0 else 1.0
		tween.tween_property(_sets.lobby_doors[i], "position:x", 2.6 + side * (0.7 if open else 0.24), 0.9) \
			.set_trans(Tween.TRANS_SINE)


# --- 6. kat sahanlığı ---------------------------------------------------------------

func _landing() -> void:
	if _done:
		return
	_done = true
	_skip.visible = false
	_caption.visible = false
	var inside := Vector3(10.65, 0.02, 12.35)
	_cast.place("Demet", inside, 0.0)
	_camera.snap_to(inside + Vector3(-1.0, 0.5, 0.5), 14.0)
	await _fade_to(0.0, 0.8)
	_house.set_elevator_doors(true)
	await get_tree().create_timer(1.0, false).timeout
	var time := 0.0
	for point: Vector2 in [Vector2(10.65, 12.9), Vector2(10.2, 13.35)]:
		var goal := Vector3(point.x, 0.02, point.y)
		while true:
			var at: Vector3 = _cast.position_of("Demet")
			var gap := goal - at
			if gap.length() < 0.04:
				break
			var delta := get_process_delta_time()
			time += delta
			_cast.walk("Demet", at + gap.normalized() * minf(1.4 * delta, gap.length()), atan2(gap.x, gap.z), time)
			await get_tree().process_frame
	_cast.stop("Demet")
	_house.set_elevator_doors(false)
	# Oyun arayüzü geri gelir, saat işlemeye başlar.
	_camera.set_process(true)
	_camera.set_buttons_visible(true)
	_clock.visible = true
	_clock.start()
	_cast.set_names_visible(true)
	arrived.emit()


func _on_skip() -> void:
	if _skipping:
		return
	_skipping = true
	_skip.visible = false
	_follow = null
	await _fade_to(1.0, 0.4)
	_landing()


# --- Yardımcılar ----------------------------------------------------------------

func _extra(id: String, at: Vector3, heading: float) -> Node3D:
	var extra: Node3D = Extra.create(id, at, heading)
	_stage.add_child(extra)
	return extra


func _ball(color: Color, radius: float) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 8
	mesh.rings = 4
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	var ball := MeshInstance3D.new()
	ball.mesh = mesh
	ball.material_override = material
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stage.add_child(ball)
	return ball


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout


func _fade_to(alpha: float, seconds: float) -> void:
	var tween := create_tween()
	tween.tween_property(_fade, "color:a", alpha, seconds)
	await tween.finished


## Köşede küçük saat yazısı ("16:40", "17:00"): belirir, bir süre durur, söner.
func _show_caption(text: String) -> void:
	_caption.text = text
	_caption.visible = true
	_caption.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(_caption, "modulate:a", 1.0, 0.6)
	tween.tween_interval(3.0)
	tween.tween_property(_caption, "modulate:a", 0.0, 0.8)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	_fade = ColorRect.new()
	_fade.color = Color(0.05, 0.04, 0.08, 1.0)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade)

	var top := SafeArea.top(self)
	_caption = Label.new()
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_caption.offset_top = top + 40.0
	_caption.offset_bottom = top + 100.0
	_caption.add_theme_font_override("font", Fonts.classic())
	_caption.add_theme_font_size_override("font_size", 40)
	_caption.add_theme_color_override("font_color", Color("fbe7ae"))
	_caption.add_theme_color_override("font_outline_color", Color("2a1420"))
	_caption.add_theme_constant_override("outline_size", 8)
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption.visible = false
	layer.add_child(_caption)

	_skip = Button.new()
	_skip.text = "Geç  ▶"
	GreekStyle.dress_button(_skip, 18)
	_skip.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_skip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_skip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_skip.offset_right = -16.0
	_skip.offset_bottom = -SafeArea.bottom(self) - 16.0
	_skip.modulate.a = 0.8
	_skip.visible = false
	_skip.pressed.connect(_on_skip)
	layer.add_child(_skip)
