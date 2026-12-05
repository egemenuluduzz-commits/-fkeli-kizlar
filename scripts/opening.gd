extends Node
## Oyunun açılışı: Demet eve girer, aklından geçenler başının üstünde düşünce balonunda
## görünür. Minik bir ok bir sonraki gidilecek yeri gösterir; oyuncu oktan sapıp evde
## dolaşabilir ama kızların oda kapıları kapalıdır. Sıra:
## sahanlık -> kilitli kapıyı anahtarla aç -> içeri gir -> anahtarı ayakkabılığa bırak -> odadan pijamaları al -> banyo kapısı ->
## mutfaktan sesler gelir, "Kulak ver".

const Cutout := preload("res://scripts/cutout.gd")
const Fonts := preload("res://scripts/fonts.gd")
const GreekStyle := preload("res://scripts/greek_style.gd")
const SafeArea := preload("res://scripts/safe_area.gd")
const Sounds := preload("res://scripts/sounds.gd")

const PLAYER := "Demet"
const START := Vector3(7.1, 0.02, 12.5) # sahanlıkta, kapının karşısı
const REACH := 0.55 # hedefe bu kadar yaklaşınca adım tamamlanır (metre)

# [tür, ...]. think: düşünce; go: hedef (x, z), yönerge; diğerleri bir iş yapar.
const STEPS := [
	["go", Vector2(7.1, 11.5), "Kapıyı anahtarınla aç"],
	["unlock"],
	["go", Vector2(7.1, 10.15), "İçeri gir"],
	["chase"], # İrem elinde böcekle Bilge'yi kovalıyor
	["think", "Acaba Jale kirayı attı mı?"],
	["go", Vector2(7.72, 7.7), "Anahtarını ayakkabılığa bırak"],
	["key"],
	["think", "Atmadıysa nasıl konuşacağım?"],
	["go", Vector2(2.45, 1.85), "Odana git, pijamalarını al"],
	["pajamas"],
	["go", Vector2(4.4, 3.35), "Duş almak için banyoya git"],
	["voices"],
]
const INK := Color("4a2a22")
const LINE := Color("6b2230")
const TOAST_SECONDS := 2.6 # "Pijamalarını aldın." gibi yazılar
const THOUGHT_SECONDS := 6.0 # düşünce balonu en az bu kadar kalır
const HELP_AFTER := 60.0 # hedefe bu kadar süre gidilmezse başın üstünde yön oku çıkar
const SHOW_OBJECTIVE := false # yönerge yazısı; şimdilik yalnızca yerdeki halka ima eder

var _step := -1
var _target := Vector2.INF
var _goal_since := 0.0
var _time := 0.0
var _arrow_texture: ImageTexture

var _objective: PanelContainer
var _objective_label: Label
var _thought: Control
var _thought_label: Label
var _thought_until := 0.0
var _pointer: TextureRect # oyuncunun yanında hedefi gösteren minik ok
var _marker: Node3D # hedefin üstünde zıplayan ok ve yerdeki halka
var _ring: MeshInstance3D
var _sound: Label
var _listen: Button
var _pajamas: Node3D
var _key: Node3D
var _audio: AudioStreamPlayer
var _sounds := {}

@onready var _cast := get_node("../Characters")
@onready var _walker := get_node("../Walker")
@onready var _camera: Camera3D = get_node("../Camera")
@onready var _house := get_node("../House")


func _ready() -> void:
	_arrow_texture = ImageTexture.create_from_image(_arrow_image())
	_build_ui()
	_build_props()
	_build_marker()
	_audio = AudioStreamPlayer.new()
	add_child(_audio)
	_sounds = {"unlock": Sounds.unlock(), "creak": Sounds.door_creak(), "key": Sounds.key_drop()}
	_prepare.call_deferred()


## Açılış sahnesi (Prologue) Demet'i asansörden sahanlığa çıkarınca başlar.
func _prepare() -> void:
	var prologue := get_node_or_null("../Prologue")
	if prologue:
		prologue.arrived.connect(_begin)
	else:
		_cast.place(PLAYER, START, PI)
		_begin()


func _begin() -> void:
	if not _walker.walking:
		_walker.toggle()
	_walker.set_busy(false)
	_walker.show_mode_button(false)
	await get_tree().create_timer(0.6, false).timeout
	_next()


func _next() -> void:
	_step += 1
	_target = Vector2.INF
	_marker.visible = false
	if _step >= STEPS.size():
		return
	var step: Array = STEPS[_step]
	match step[0]:
		"think":
			think(step[1])
			await get_tree().create_timer(1.3, false).timeout
			_next()
		"go":
			_target = step[1]
			_goal_since = _time
			_objective_label.text = step[2]
			_objective.visible = SHOW_OBJECTIVE
			_marker.position = Vector3(_target.x, 0, _target.y)
			_marker.visible = true
		"unlock":
			await _pause_facing(Vector2(0, -1))
			_play("unlock")
			await get_tree().create_timer(1.0, false).timeout
			_house.set_front_door(true)
			_play("creak")
			await _toast("Kapıyı açtın.")
			_next()
		"key":
			await _pause_facing(Vector2(1, 0))
			_key.visible = true
			_play("key")
			await _toast("Anahtarını kâseye bıraktın.")
			_next()
		"pajamas":
			await _pause_facing(Vector2(0.2, -1))
			_pajamas.visible = false
			await _toast("Pijamalarını aldın.")
			_next()
		"chase":
			await _chase()
			_next()
		"voices":
			_objective.visible = false
			_walker.set_busy(true)
			_walker.show_mode_button(false)
			_face(Vector2(1, 0.4)) # mutfağa doğru
			_sound.text = "Mutfaktan konuşma sesleri geliyor..."
			_sound.visible = true
			_listen.visible = true


## Demet'in başının üstünde düşünce balonu (yürümeyi durdurmaz).
func think(text: String) -> void:
	_thought_label.text = text
	_thought.visible = true
	_thought.modulate.a = 1.0
	_thought_until = _time + maxf(THOUGHT_SECONDS, text.length() * 0.16)


func _on_listen() -> void:
	_listen.visible = false
	_sound.visible = false
	# Mutfaktaki konuşma henüz yazılmadı; yazılınca burada oynayacak.
	think("(Mutfaktaki konuşma henüz yazılmadı.)")
	await get_tree().create_timer(THOUGHT_SECONDS, false).timeout
	_walker.set_busy(false)
	_walker.show_mode_button(true)


func _process(delta: float) -> void:
	_time += delta
	_update_chase(delta)
	var at: Vector3 = _cast.position_of(PLAYER)

	if _target != Vector2.INF and Vector2(at.x, at.z).distance_to(_target) < REACH:
		_target = Vector2.INF
		_objective.visible = false
		_next()

	# Hedefi yalnızca yerde nefes alan halka ima eder.
	if _marker.visible:
		var pulse := 1.0 + 0.12 * sin(_time * 3.0)
		_ring.scale = Vector3(pulse, 1.0, pulse)

	var top: float = _cast.top_of(PLAYER)
	var head: Vector3 = at + _camera.global_basis.y * (top + 0.05)
	var head_screen := _camera.unproject_position(head)

	# Düşünce balonu ekranın altında; küçük kabarcıklar Demet'e doğru yükselir.
	if _thought.visible:
		var cloud: Control = _thought.get_child(0)
		var from := Vector2(cloud.position.x + cloud.size.x * 0.5, cloud.position.y)
		var toward := head_screen + Vector2(0, 70)
		for i in [1, 2]:
			var dot: Control = _thought.get_child(i)
			var spot := from.lerp(toward, 0.16 * i + 0.05)
			dot.position = spot - dot.size / 2.0
		var left := _thought_until - _time
		_thought.modulate.a = clampf(left / 0.5, 0.0, 1.0)
		if left <= 0.0:
			_thought.visible = false

	# Bir dakika gidilmezse başın üstünde minik ok: yerinden oynamaz, yalnızca yön gösterir.
	var lost := _target != Vector2.INF and _time - _goal_since > HELP_AFTER
	_pointer.visible = lost and not _camera.is_position_behind(at)
	if _pointer.visible:
		var feet := _camera.unproject_position(at)
		var goal := _camera.unproject_position(Vector3(_target.x, 0.0, _target.y))
		_pointer.rotation = (goal - feet).angle()
		_pointer.position = head_screen + Vector2(0, -40) - _pointer.size / 2.0


# --- Kovalamaca: İrem elinde böcekle Bilge'yi antrede kovalar ---------------

const CHASE_LOOP := [Vector2(7.55, 9.1), Vector2(7.55, 6.2), Vector2(6.5, 6.2), Vector2(6.5, 9.1)]
const CHASE_SPEED := 2.7
const PARK := {"Bilge": [Vector2(6.3, 9.55), Vector2(5.2, 9.6), Vector2(3.2, 6.9)],
	"İrem": [Vector2(6.3, 9.55), Vector2(5.2, 9.6), Vector2(2.3, 6.9)]}

var _chasing := false
var _chase_distance := 0.0
var _bug: Node3D


func _chase() -> void:
	_walker.set_busy(true)
	_walker.show_mode_button(false)
	_face(Vector2(0, -1))
	_bug = _make_bug()
	_chasing = true
	await get_tree().create_timer(1.6, false).timeout
	var talked := [false]
	var dialogue := get_node("../DialogueBox")
	dialogue.play([["İrem", false, "KAÇMAA!"], ["Demet", true, "...."]], func() -> void: talked[0] = true)
	while not talked[0]:
		await get_tree().process_frame
	_chasing = false
	# Salona koşup orada dururlar.
	for speaker: String in PARK:
		_run_to(speaker, PARK[speaker]) # ikisi aynı anda koşar
	await get_tree().create_timer(2.4, false).timeout
	_walker.set_busy(false)
	_walker.show_mode_button(false)


func _run_to(speaker: String, points: Array) -> void:
	var time := 0.0
	for point: Vector2 in points:
		var goal := Vector3(point.x, 0.02, point.y)
		while true:
			var at: Vector3 = _cast.position_of(speaker)
			var gap := goal - at
			if gap.length() < 0.05:
				break
			var delta := get_process_delta_time()
			time += delta
			var move := gap.normalized() * minf(CHASE_SPEED * delta, gap.length())
			_cast.walk(speaker, at + move, atan2(gap.x, gap.z), time)
			await get_tree().process_frame
	_cast.stop(speaker)
	_cast.turn_to(speaker, 0.0)


## Kare döngüsü üzerinde mesafeye göre nokta ve yön.
func _loop_point(distance: float) -> Array:
	var lengths := []
	var total := 0.0
	for i in CHASE_LOOP.size():
		var length: float = CHASE_LOOP[i].distance_to(CHASE_LOOP[(i + 1) % CHASE_LOOP.size()])
		lengths.append(length)
		total += length
	var left := fposmod(distance, total)
	for i in CHASE_LOOP.size():
		if left <= lengths[i]:
			var from: Vector2 = CHASE_LOOP[i]
			var to: Vector2 = CHASE_LOOP[(i + 1) % CHASE_LOOP.size()]
			return [from.lerp(to, left / lengths[i]), to - from]
		left -= lengths[i]
	return [CHASE_LOOP[0], Vector2.UP]


func _update_chase(delta: float) -> void:
	if _chasing:
		_chase_distance += CHASE_SPEED * delta
		for runner: Array in [["Bilge", 1.9], ["İrem", 0.0]]:
			var spot: Array = _loop_point(_chase_distance + runner[1])
			var at: Vector2 = spot[0]
			var heading: Vector2 = spot[1]
			_cast.walk(runner[0], Vector3(at.x, 0.02, at.y), atan2(heading.x, heading.y), _chase_distance)
	if _bug:
		# Böcek İrem'in elinde, kameraya doğru uzatılmış
		var hand: Vector3 = _cast.position_of("İrem")
		_bug.position = hand + _camera.global_basis.x * 0.32 + Vector3(0, 0.78 + 0.03 * sin(_time * 18.0), 0)


## 7x5 piksel kara böcek; bacakları kıpırdar.
func _make_bug() -> Node3D:
	var frames := []
	for wiggle in 2:
		var image := Image.create(7, 5, false, Image.FORMAT_RGBA8)
		var rows := ["..o.o..", ".ooooo.", "ogGgGgo", ".ooooo.", "o.o.o.o"] if wiggle == 0 \
			else [".o...o.", ".ooooo.", "ogGgGgo", ".ooooo.", ".o.o.o."]
		for y in 5:
			for x in 7:
				var key: String = rows[y][x]
				if key != ".":
					image.set_pixel(x, y, {"o": Color("2a2230"), "g": Color("4a6a3a"), "G": Color("7aa05a")}[key])
		frames.append(ImageTexture.create_from_image(image))
	var bug := Node3D.new()
	get_node("..").add_child(bug)
	var body := Cutout.create(Vector2(7, 5) * 0.045, 0.0, Color(1, 0.95, 0.95))
	Cutout.show_picture(body, frames[0])
	bug.add_child(body)
	var timer := Timer.new()
	timer.wait_time = 0.12
	timer.autostart = true
	var flip := [0]
	timer.timeout.connect(func() -> void:
		flip[0] = 1 - flip[0]
		Cutout.show_picture(body, frames[flip[0]]))
	bug.add_child(timer)
	return bug


func _pause_facing(direction: Vector2) -> void:
	_walker.set_busy(true)
	_face(direction)
	await get_tree().create_timer(0.45, false).timeout


func _play(sound: String) -> void:
	_audio.stream = _sounds[sound]
	_audio.play()


func _face(direction: Vector2) -> void:
	_cast.place(PLAYER, _cast.position_of(PLAYER), atan2(direction.x, direction.y))


## Kısa bilgi yazısı; oyuncu hemen yürümeye devam edebilir, yazı bir süre ekranda kalır.
func _toast(text: String) -> void:
	_sound.text = text
	_sound.visible = true
	_walker.set_busy(false)
	_walker.show_mode_button(false)
	get_tree().create_timer(TOAST_SECONDS, false).timeout.connect(func() -> void:
		if _sound.text == text and not _listen.visible:
			_sound.visible = false)
	await get_tree().create_timer(0.6, false).timeout


# --- Görünüm -----------------------------------------------------------------

## Aşağıyı gösteren 9x9 piksel ok (karakterlerle aynı kızıl çizgi).
func _arrow_image() -> Image:
	var rows := [
		"..ooooo..",
		"..owppo..",
		"..owppo..",
		"ooowppooo",
		"owwpppppo",
		".opppppo.",
		"..opppo..",
		"...opo...",
		"....o....",
	]
	var colors := {"o": LINE, "p": Color("ff8fb1"), "w": Color("ffd9e4")}
	var image := Image.create(9, 9, false, Image.FORMAT_RGBA8)
	for y in 9:
		for x in 9:
			var key: String = rows[y][x]
			if key != ".":
				image.set_pixel(x, y, colors[key])
	return image


func _build_marker() -> void:
	_marker = Node3D.new()
	_marker.visible = false
	get_node("..").add_child.call_deferred(_marker)
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.24
	ring_mesh.outer_radius = 0.31
	ring_mesh.rings = 24
	ring_mesh.ring_segments = 6
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.0, 0.7, 0.8, 0.6)
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mesh.material = glow
	_ring = MeshInstance3D.new()
	_ring.mesh = ring_mesh
	_ring.position.y = 0.03
	_ring.scale.y = 0.15
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marker.add_child(_ring)


## Demet'in anahtarı (kâseye bırakınca görünür) ve masasındaki katlı pijamalar.
func _build_props() -> void:
	var world := get_node("..")
	_key = Node3D.new()
	_key.position = Vector3(8.2, 0.93, 7.92) # ayakkabılıktaki kâsenin içi
	_key.visible = false
	world.add_child.call_deferred(_key)
	_key.add_child(_piece(TorusMesh, Vector3.ZERO, Vector3.ONE, Color("e0c060")))
	_key.add_child(_piece(BoxMesh, Vector3(-0.06, 0, 0.01), Vector3(0.08, 0.01, 0.018), Color("c9ced6")))
	_key.add_child(_piece(SphereMesh, Vector3(0.04, 0.01, -0.03), Vector3(0.05, 0.05, 0.05), Color("ff8fb1")))

	_pajamas = Node3D.new()
	_pajamas.position = Vector3(2.5, 0.67, 0.45) # Demet'in masası
	world.add_child.call_deferred(_pajamas)
	_pajamas.add_child(_piece(BoxMesh, Vector3(0, 0.025, 0), Vector3(0.34, 0.05, 0.26), Color("f2a7c0")))
	_pajamas.add_child(_piece(BoxMesh, Vector3(0.01, 0.07, -0.01), Vector3(0.3, 0.04, 0.22), Color("f7d2df")))
	for x: float in [-0.08, 0.0, 0.08]:
		_pajamas.add_child(_piece(SphereMesh, Vector3(x, 0.092, 0.0), Vector3(0.03, 0.01, 0.03), Color("ffffff")))


func _piece(kind: Variant, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh: Mesh = kind.new()
	if mesh is TorusMesh:
		mesh.inner_radius = 0.012
		mesh.outer_radius = 0.026
	elif mesh is BoxMesh:
		mesh.size = size
	elif mesh is SphereMesh:
		mesh.radius = size.x / 2.0
		mesh.height = size.y
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.set_meta("true_color", true)
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	instance.set_meta("clay", true)
	return instance


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 1 # diyalog kutusunun altında, isimlerin üstünde
	add_child(layer)
	var top := SafeArea.top(self)
	var floor_line := SafeArea.bottom(self)

	# Yönerge: saatin altında küçük levha
	_objective = PanelContainer.new()
	_objective.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_objective.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_objective.offset_top = top + 172.0 # yürürken "Konuşmaya dön" düğmesinin yeri boş
	_objective.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var plate := GreekStyle.plate(Color(0.98, 0.94, 0.86, 0.92))
	plate.content_margin_left = 16.0
	plate.content_margin_right = 16.0
	plate.content_margin_top = 6.0
	plate.content_margin_bottom = 6.0
	_objective.add_theme_stylebox_override("panel", plate)
	_objective.visible = false
	layer.add_child(_objective)
	_objective_label = Label.new()
	_objective_label.add_theme_font_override("font", Fonts.classic())
	_objective_label.add_theme_font_size_override("font_size", 17)
	_objective_label.add_theme_color_override("font_color", INK)
	_objective.add_child(_objective_label)

	# Düşünce balonu ekranın altında (joystick'in üstünde); iki kabarcık Demet'e doğru çıkar.
	_thought = Control.new()
	_thought.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_thought.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_thought.visible = false
	layer.add_child(_thought)
	var cloud := PanelContainer.new()
	cloud.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	cloud.grow_vertical = Control.GROW_DIRECTION_BEGIN
	cloud.offset_left = 22.0
	cloud.offset_right = -22.0
	cloud.offset_bottom = -floor_line - 214.0
	cloud.offset_top = cloud.offset_bottom
	var style := StyleBoxFlat.new()
	style.bg_color = Color("fff8ec")
	style.border_color = LINE
	style.set_border_width_all(3)
	style.set_corner_radius_all(34)
	style.content_margin_left = 26.0
	style.content_margin_right = 26.0
	style.content_margin_top = 18.0
	style.content_margin_bottom = 20.0
	cloud.add_theme_stylebox_override("panel", style)
	cloud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_thought.add_child(cloud)
	_thought_label = Label.new()
	_thought_label.add_theme_font_override("font", Fonts.classic())
	_thought_label.add_theme_font_size_override("font_size", 23)
	_thought_label.add_theme_color_override("font_color", INK)
	_thought_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_thought_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cloud.add_child(_thought_label)
	for bubble: Array in [[Vector2.ZERO, 20.0], [Vector2.ZERO, 12.0]]:
		var dot := Panel.new()
		var circle := StyleBoxFlat.new()
		circle.bg_color = style.bg_color
		circle.border_color = LINE
		circle.set_border_width_all(2)
		circle.set_corner_radius_all(int(bubble[1]))
		dot.add_theme_stylebox_override("panel", circle)
		dot.size = Vector2.ONE * bubble[1]
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_thought.add_child(dot)

	_pointer = TextureRect.new()
	_pointer.texture = ImageTexture.create_from_image(_rotated(_arrow_image()))
	_pointer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_pointer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pointer.size = Vector2(27, 27)
	_pointer.pivot_offset = _pointer.size / 2.0
	_pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pointer.visible = false
	layer.add_child(_pointer)

	var front := CanvasLayer.new()
	front.layer = 3
	add_child(front)
	_sound = Label.new()
	_sound.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sound.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_sound.offset_top = top + 236.0
	_sound.offset_bottom = _sound.offset_top + 40.0
	_sound.add_theme_font_override("font", Fonts.classic())
	_sound.add_theme_font_size_override("font_size", 22)
	_sound.add_theme_constant_override("outline_size", 6)
	_sound.add_theme_color_override("font_outline_color", Color("2a1420"))
	_sound.visible = false
	front.add_child(_sound)

	_listen = Button.new()
	_listen.text = "Kulak ver"
	GreekStyle.dress_button(_listen, 22)
	_listen.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_listen.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_listen.offset_left = -100.0
	_listen.offset_right = 100.0
	_listen.offset_top = -floor_line - 400.0 # düşünce balonunun üstünde
	_listen.offset_bottom = -floor_line - 340.0
	_listen.visible = false
	_listen.pressed.connect(_on_listen)
	front.add_child(_listen)


## Aşağı bakan oku sağa çevirir (köşegene göre aynalar).
func _rotated(image: Image) -> Image:
	var turned := Image.create(image.get_height(), image.get_width(), false, Image.FORMAT_RGBA8)
	for y in image.get_height():
		for x in image.get_width():
			turned.set_pixel(y, x, image.get_pixel(x, y))
	return turned
