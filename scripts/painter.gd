extends Node
## Yağlı boya görünümü ve pastel palet. Ev, eşya ve şehrin malzemelerini çalışırken
## boyalı malzemeyle değiştirir; ışığı da pastele çeker. Eski görünüme dönmek için
## main.tscn içindeki Painter düğümünü silmek yeterlidir.

const SURFACE := preload("res://shaders/paint_surface.gdshader")
const SCREEN := preload("res://shaders/paint_screen.gdshader")
const WORLD := ["../House", "../Furniture", "../City"]

var _brush: ImageTexture
var _cache := {}
var _screen_material: ShaderMaterial


func _ready() -> void:
	_brush = _make_brush()
	for path in WORLD:
		_repaint(get_node(path))
	_relight()
	_add_screen_filter()


func _process(_delta: float) -> void:
	# Karakterlerin ekrandaki yerini filtreye bildir.
	var camera := get_viewport().get_camera_3d()
	var cast := get_node("../Characters")
	if camera == null:
		return
	var view := get_viewport().get_visible_rect().size
	var areas := PackedVector4Array()
	for speaker: String in cast.CAST:
		var feet: Vector3 = cast.position_of(speaker)
		var bottom := camera.unproject_position(feet)
		var top := camera.unproject_position(feet + camera.global_basis.y * 1.55)
		var half := absf(bottom.y - top.y) * 0.27
		areas.append(Vector4((top.x - half) / view.x, top.y / view.y,
			(top.x + half) / view.x, (bottom.y + 3.0) / view.y))
	_screen_material.set_shader_parameter("keep", areas)


## Rengi pastele çeker: koyuları açar, aşırı doygunluğu kısar, tonu korur.
func pastel(color: Color) -> Color:
	var hue := color.h
	var saturation := minf(color.s * 0.8, 0.5)
	var value := 0.43 + color.v * 0.5
	# Turuncu ahşap tonları pembeye-şeftaliye doğru yumuşar.
	if hue > 0.04 and hue < 0.12:
		hue -= 0.018
		saturation *= 0.85
	if color.s < 0.12:
		# Griler leylağa çalar.
		hue = 0.74 if color.v < 0.7 else 0.07
		saturation = 0.22 if color.v < 0.7 else 0.1
	return Color.from_hsv(hue, saturation, value, color.a)


func _repaint(node: Node) -> void:
	if node is MeshInstance3D and node.mesh != null:
		var moving := _is_moving(node)
		for i in node.mesh.get_surface_count():
			var original := node.get_active_material(i) as StandardMaterial3D
			# Gölge/ışık lekeleri ve cam olduğu gibi kalır.
			if original == null or original.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED \
					or original.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA:
				continue
			node.set_surface_override_material(i, _painted(original, moving))
	for child in node.get_children():
		_repaint(child)


func _is_moving(node: Node) -> bool:
	while node != null:
		if node.is_in_group("moving"):
			return true
		node = node.get_parent()
	return false


func _painted(original: StandardMaterial3D, moving: bool) -> ShaderMaterial:
	var key := [original.get_instance_id(), moving]
	if _cache.has(key):
		return _cache[key]
	var material := ShaderMaterial.new()
	material.shader = SURFACE
	material.set_shader_parameter("brush", _brush)
	material.set_shader_parameter("base", pastel(original.albedo_color))
	material.set_shader_parameter("object_space", moving)
	var facade := original.albedo_texture != null and original.emission_enabled
	if facade:
		material.set_shader_parameter("use_map", true)
		material.set_shader_parameter("albedo_map", original.albedo_texture)
		material.set_shader_parameter("emission_map", original.emission_texture)
		material.set_shader_parameter("map_scale", original.uv1_scale)
		material.set_shader_parameter("map_offset", original.uv1_offset)
		material.set_shader_parameter("map_glow", 0.9)
	elif original.emission_enabled:
		material.set_shader_parameter("glow", pastel(original.emission))
		material.set_shader_parameter("glow_energy", original.emission_energy_multiplier * 0.75)
	_cache[key] = material
	return material


func _relight() -> void:
	var environment: Environment = get_node("../WorldEnvironment").environment.duplicate()
	environment.background_color = Color("8f7fae")
	# Gölgeler serin leylak, ışık sıcak şeftali.
	environment.ambient_light_color = Color("a99ae6")
	environment.ambient_light_energy = 0.4
	environment.fog_light_color = Color("9d86bd")
	environment.fog_height_density = 0.035
	environment.tonemap_exposure = 0.95
	environment.glow_intensity = 0.55
	get_node("../WorldEnvironment").environment = environment

	var sun: DirectionalLight3D = get_node("../Sun")
	sun.light_color = Color("ffc294")
	sun.light_energy = 0.85
	for light in get_node("../House").get_children():
		if light is OmniLight3D:
			light.light_color = Color("ffb58a")
			light.light_energy *= 0.55


func _add_screen_filter() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -1 # isimlerin ve arayüzün altında
	add_child(layer)
	var filter := ColorRect.new()
	filter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	filter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen_material = ShaderMaterial.new()
	_screen_material.shader = SCREEN
	_screen_material.set_shader_parameter("brush", _brush)
	filter.material = _screen_material
	layer.add_child(filter)


## Döşenebilir fırça dokusu: uzun, yarı saydam darbeler. Üç kanal birbirinden bağımsızdır.
func _make_brush() -> ImageTexture:
	const SIZE := 256
	var random := RandomNumberGenerator.new()
	random.seed = 21
	var channels := []
	for channel in 3:
		var values := PackedFloat32Array()
		values.resize(SIZE * SIZE)
		values.fill(0.5)
		for stroke in 260:
			var center := Vector2(random.randf() * SIZE, random.randf() * SIZE)
			var angle := random.randfn(0.6, 0.45)
			var along := Vector2.from_angle(angle)
			var length := random.randf_range(18.0, 44.0)
			var width := random.randf_range(6.0, 13.0)
			var tone := random.randf()
			var reach := int(length) + 1
			for dy in range(-reach, reach + 1):
				for dx in range(-reach, reach + 1):
					var u := (dx * along.x + dy * along.y) / length
					var v := (dy * along.x - dx * along.y) / width
					var edge := u * u + v * v
					if edge >= 1.0:
						continue
					var index := posmod(int(center.y) + dy, SIZE) * SIZE + posmod(int(center.x) + dx, SIZE)
					# Kıl izi: darbe boyunca ince çizgiler
					var bristle := 0.85 + 0.15 * sin(v * 11.0)
					var cover := clampf((1.0 - edge) * 3.0, 0.0, 1.0) * 0.8 * bristle
					values[index] = lerpf(values[index], tone, cover)
		channels.append(values)
	var image := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	for y in SIZE:
		for x in SIZE:
			var i := y * SIZE + x
			image.set_pixel(x, y, Color(channels[0][i], channels[1][i], channels[2][i]))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
