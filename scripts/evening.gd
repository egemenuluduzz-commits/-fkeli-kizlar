extends CanvasLayer
## Işık ve fotoğraf defteri. Saat ve hikâyeden bağımsız önizleme.
const Journal := preload("res://scripts/journal.gd")
const SafeArea := preload("res://scripts/safe_area.gd")
var light_index := 0
var clean := false
var mode := "title"
var ui: Control
var elapsed := 0.0
var sound := true
var chime := AudioStreamPlayer.new()
var zoom := 1.0
var _lamps: Array[OmniLight3D] = []
var _hud_state := []
@onready var cast := get_node("../Characters")
@onready var walker := get_node("../Walker")
@onready var talk := get_node("../Talk")
@onready var neighbour := get_node("../Neighbour")
@onready var clock := get_node("../ClockHud")
@onready var dialogue := get_node("../DialogueBox")
@onready var camera := get_node("../Camera")
@onready var house := get_node("../House")
@onready var sun: DirectionalLight3D = get_node("../Sun")
@onready var world: Environment = get_node("../WorldEnvironment").environment


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for lamp in house.get_children():
		if lamp is OmniLight3D:
			lamp.set_meta("day_energy", lamp.light_energy)
			_lamps.append(lamp)
	add_child(chime)
	ui = Journal.new()
	add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_light()
	var paper := ColorRect.new()
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paper_mat := ShaderMaterial.new()
	paper_mat.shader = preload("res://shaders/pulp.gdshader")
	paper.material = paper_mat
	add_child(paper)
	show_page("title")


func show_page(page: String) -> void:
	mode = page
	get_tree().paused = page != "play"
	ui.queue_redraw()


func _process(delta: float) -> void:
	elapsed += delta
	if mode != "play":
		ui.queue_redraw() # kapak ve defter canlı
		return
	# Oyunda arayüz yalnızca durumu değişince yeniden çizilir.
	var state := [clean, walker.is_processing(), dialogue.visible, ui.size]
	if state != _hud_state:
		_hud_state = state
		ui.queue_redraw()


func _light() -> void:
	var t: float = [0.0, 0.52, 1.0][light_index]
	sun.light_energy = lerpf(0.47, 0.09, t)
	sun.light_color = Color("ffdaae").lerp(Color("999bf8"), t)
	world.ambient_light_color = Color("ccc1ee").lerp(Color("8b91f1"), t)
	world.ambient_light_energy = lerpf(0.52, 0.36, t)
	world.fog_light_color = Color("c39aaa").lerp(Color("504886"), t)
	world.tonemap_exposure = 0.82
	for lamp in _lamps:
		lamp.light_energy = float(lamp.get_meta("day_energy")) * (1.12 + t * 1.7)
	clock.get_child(0).night = light_index == 2
	clock.get_child(0).queue_redraw()


func act(action: String) -> void:
	if action == "":
		return
	match action:
		"sound":
			sound = not sound
			if not sound:
				chime.stop()
		"begin", "back":
			show_page("play")
		"journal":
			show_page("journal")
		"light":
			light_index = (light_index + 1) % 3
			_light()
		"clean":
			clean = not clean
			clock.visible = not clean
			for owner_node in [walker, talk, neighbour]:
				for child in owner_node.get_children():
					if child is CanvasLayer:
						child.visible = not clean
			cast.set_names_visible(not clean)
			show_page("play")
	ring(1.25 if action == "begin" else 1.0)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if clean and mode == "play":
				act("clean")
				get_viewport().set_input_as_handled()
				return
			var action: String = ui.hit(event.position)
			if action != "" or mode != "play":
				get_viewport().set_input_as_handled()
				act(action)
		elif mode == "play" and walker.is_processing() and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			zoom = clampf(zoom + (-0.08 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.08), 0.78, 1.38)
			camera.zoom_factor = zoom
		return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: int = event.keycode
	if mode != "play":
		get_viewport().set_input_as_handled()
		if mode == "title" and key in [KEY_ENTER, KEY_SPACE]:
			act("begin")
		elif mode == "journal" and key in [KEY_ESCAPE, KEY_M, KEY_TAB]:
			act("back")
		return
	if clean and key in [KEY_ESCAPE, KEY_H, KEY_M, KEY_TAB, KEY_E]:
		act("clean")
	elif walker.is_processing() and key == KEY_L:
		act("light")
	elif walker.is_processing() and key == KEY_H:
		act("clean")
	elif key == KEY_E and dialogue.visible:
		dialogue._advance()
	elif walker.is_processing() and key in [KEY_M, KEY_TAB, KEY_ESCAPE]:
		act("journal")
	elif walker.is_processing() and key == KEY_E:
		if talk._button.visible:
			talk._start()
		elif neighbour._button.visible:
			neighbour.knock()
	else:
		return
	get_viewport().set_input_as_handled()


func ring(pitch: float) -> void:
	if not sound:
		return
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = 22050
	var data := PackedByteArray()
	data.resize(18000)
	for i in 9000:
		var t := i / 22050.0
		var note := sin(TAU * 440 * t) + 0.45 * sin(TAU * 660 * t)
		data.encode_s16(i * 2, int(4100 * note * minf(t * 80, 1.0) * exp(-11 * t)))
	wave.data = data
	chime.stream = wave
	chime.pitch_scale = pitch
	chime.play()
