extends Node
## Yürüme modu: "Yürü" düğmesine basınca Demet'i klavyeyle (WASD / ok tuşları)
## ya da ekrandaki joystick ile gezdirirsin. Duvarların ve eşyaların içinden geçilmez.

const Joystick := preload("res://scripts/joystick.gd")
const GreekStyle := preload("res://scripts/greek_style.gd")
const SafeArea := preload("res://scripts/safe_area.gd")

const PLAYER := "Demet"
const SPEED := 2.2 # metre/saniye
const RADIUS := 0.23 # omuzlar yan duvara girmesin
## Eşya engelleri görünenden bu kadar dar (her kenardan, metre): eşyaların arasından geçmek
## kolaylaşır. İnce parçalar en çok çeyreği kadar daralır, hiçbiri yok olmaz; içinden geçilmez.
## Duvarlar ve evin kendi parçaları olduğu gibi kalır.
const GRACE := 0.06
## Karton ekranda yandan RADIUS'tan geniş görünür (saç ve kollar). Ekranda dikey uzanan duvarlara
## (z boyunca uzun) yandan bu kadar yaklaşılır; yoksa karton duvarın içine girmiş gibi görünür.
## Kapı kasaları gibi kısa parçalar bu kurala girmez, kapılar dar kalmasın.
const SIDE_HALF := 0.42
const SIDE_WALL_LENGTH := 0.6

var walking := false

var _time := 0.0
var _yaw := 0.0
var _blocked: Array[Rect2] = []
var _side_walls: Array[Rect2] = []
var _floors: Array[Rect2] = []
var _button: Button
var _joystick: Control
var _hint: Label

@onready var _cast := get_node("../Characters")
@onready var _house := get_node("../House")
@onready var _camera := get_node("../Camera")
@onready var _dialogue := get_node("../DialogueBox")


func _ready() -> void:
	_build_ui()
	# Test için oyun doğrudan yürüyerek başlar; konuşmaya dönme düğmesi yok.
	_start_walking.call_deferred()


func _start_walking() -> void:
	if not walking:
		toggle()
	_button.visible = false


func toggle() -> void:
	walking = not walking
	if walking and _floors.is_empty():
		_collect_obstacles()
	_dialogue.visible = not walking
	_dialogue.process_mode = Node.PROCESS_MODE_DISABLED if walking else Node.PROCESS_MODE_INHERIT
	_joystick.visible = walking and SafeArea.touch_controls()
	_hint.visible = false # "Joystick ile yürü" yazısı gösterilmez
	_button.text = "Konuşmaya dön" if walking else "Yürü"
	if walking:
		_camera.follow(_cast.node_of(PLAYER))
	else:
		_cast.stop(PLAYER, true)
		_camera.follow(null)
		_dialogue.refocus()


## Komşuyla konuşurken yürüme durur ve yürüme düğmeleri saklanır.
## Açılıştaki gibi yönlendirmeli yürüyüşte "Konuşmaya dön" düğmesi saklanır.
func show_mode_button(show: bool) -> void:
	_button.visible = show


func set_busy(busy: bool) -> void:
	set_process(not busy)
	_time = 0.0
	_cast.stop(PLAYER)
	_joystick.visible = not busy and walking and SafeArea.touch_controls()
	_hint.visible = false


func _process(delta: float) -> void:
	if not walking:
		return
	var input := _input_direction()
	if input == Vector2.ZERO:
		_time = 0.0
		_cast.stop(PLAYER)
		return
	# Yukarı = kameradan uzağa. Yön, tuşa basılan andaki kameraya göre sabit kalır; yoksa
	# balkonda kamera dönerken karakter de yön değiştirip içeri geri girerdi.
	if _time == 0.0:
		var toward_camera: Vector3 = _camera.global_basis.z
		_yaw = atan2(toward_camera.x, toward_camera.z)
	_time += delta
	var direction := Vector3(input.x, 0, input.y).rotated(Vector3.UP, _yaw)
	var at: Vector3 = _cast.position_of(PLAYER)
	var move := direction * SPEED * delta
	# Eksenler ayrı denenir: duvara çapraz gidince kayarak ilerler.
	if is_free(Vector2(at.x + move.x, at.z)):
		at.x += move.x
	if is_free(Vector2(at.x, at.z + move.z)):
		at.z += move.z
	_cast.walk(PLAYER, at, atan2(direction.x, direction.z), _time)


func _input_direction() -> Vector2:
	var result: Vector2 = _joystick.value
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		result.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		result.x += 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		result.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		result.y += 1.0
	return result.limit_length(1.0)


## Oyuncu (x, z) noktasında durabilir mi?
func is_free(at: Vector2) -> bool:
	if not _floors.any(func(area: Rect2) -> bool: return area.has_point(at)):
		return false
	# Kapı kanatları burada değil: doors.gd itilen kapıyı döndürür ya da oyuncuyu geri iter.
	for area in _blocked + _people():
		var nearest := at.clamp(area.position, area.end)
		if at.distance_squared_to(nearest) < RADIUS * RADIUS:
			return false
	for area in _side_walls:
		var gap := (at.clamp(area.position, area.end) - at) / Vector2(SIDE_HALF, RADIUS)
		if gap.length_squared() < 1.0:
			return false
	return true


## Diğer karakterler o an neredeyse orası (yürüyüp yer değiştirebilirler).
func _people() -> Array[Rect2]:
	var areas: Array[Rect2] = []
	for speaker: String in _cast.CAST:
		if speaker != PLAYER:
			var at: Vector3 = _cast.position_of(speaker)
			areas.append(Rect2(at.x - 0.15, at.z - 0.15, 0.3, 0.3))
	return areas


## Engeller sahnedeki duvar ve eşyalardan çıkarılır; plan değişince kendiliğinden uyar.
func _collect_obstacles() -> void:
	var house := get_node("../House")
	for room in house.ROOMS:
		if room[0].begins_with(house.NEIGHBOUR):
			continue
		_floors.append(Rect2(room[1], room[2], room[3], room[4]).grow(0.01))
	_add_meshes(house, 0.0)
	_add_meshes(get_node("../Furniture"), GRACE)


func _add_meshes(node: Node, grace: float) -> void:
	if node is MeshInstance3D and not node.has_meta("door") and not node.has_meta("batch"): # birleşik ağlar (batcher.gd) engel sayılmaz
		var box: AABB = node.global_transform * node.get_aabb()
		# Halı ve zemin (çok alçak) ile duvara asılı şeyler (yüksek) engel değildir.
		if box.end.y > 0.15 and box.position.y < 1.0:
			var area := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
			var trim := Vector2(minf(grace, area.size.x * 0.25), minf(grace, area.size.y * 0.25))
			_blocked.append(Rect2(area.position + trim, area.size - trim * 2.0))
			if grace == 0.0 and area.size.y >= SIDE_WALL_LENGTH and area.size.y > area.size.x * 2.0:
				_side_walls.append(area)
	for child in node.get_children():
		_add_meshes(child, grace)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 3
	add_child(layer)

	_button = Button.new()
	_button.text = "Yürü"
	GreekStyle.dress_button(_button, 19)
	_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_button.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var top := SafeArea.top(self)
	var floor_line := SafeArea.bottom(self)
	_button.offset_left = -164.0
	_button.offset_right = -14.0
	_button.offset_top = top + 168.0
	_button.offset_bottom = top + 218.0
	_button.pressed.connect(toggle)
	layer.add_child(_button)

	_joystick = Joystick.new()
	_joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_joystick.offset_left = 30.0
	_joystick.offset_right = 190.0
	_joystick.offset_top = -floor_line - 200.0
	_joystick.offset_bottom = -floor_line - 40.0
	_joystick.visible = false
	layer.add_child(_joystick)

	_hint = Label.new()
	_hint.text = "Joystick ile yürü" if OS.has_feature("mobile") else "Joystick ya da WASD ile yürü"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_hint.offset_top = -floor_line - 30.0
	_hint.offset_bottom = -floor_line - 4.0
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.add_theme_constant_override("outline_size", 6)
	_hint.add_theme_color_override("font_outline_color", Color.BLACK)
	_hint.visible = false
	layer.add_child(_hint)
