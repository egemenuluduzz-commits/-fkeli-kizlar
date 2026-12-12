extends Node
## Pastel oyun hamuru görünümü: ev, eşya ve şehrin malzemelerini çalışırken kil
## malzemesiyle değiştirir ve ışığı pastele çeker. Şekilleri yuvarlayan clay.gd'dir.

const SURFACE := preload("res://shaders/clay_surface.gdshader")
const WORLD := ["../House", "../Furniture", "../City", "../Doors"]

var _grain: NoiseTexture2D
var _cache := {}


func _ready() -> void:
	add_child(preload("res://scripts/window_dressing.gd").new())
	_grain = _make_grain()
	for path in WORLD:
		_repaint(get_node(path))
	_relight()
	var roots := WORLD.map(func(path: String) -> Node: return get_node(path))
	preload("res://scripts/batcher.gd").start(self, roots)


## Rengi pastele çeker: koyuları açar, aşırı doygunluğu kısar, tonu korur.
func pastel(color: Color) -> Color:
	var hue := color.h
	var saturation := minf(color.s * 0.82, 0.52)
	var value := 0.4 + color.v * 0.52
	# Turuncu ahşap tonları pembeye-şeftaliye doğru yumuşar.
	if hue > 0.04 and hue < 0.12:
		hue -= 0.016
		saturation *= 0.85
	if color.s < 0.12:
		# Griler leylağa çalar.
		hue = 0.74 if color.v < 0.7 else 0.07
		saturation = 0.18 if color.v < 0.7 else 0.08
	return Color.from_hsv(hue, saturation, value, color.a)


func _repaint(node: Node) -> void:
	if node is MeshInstance3D and node.mesh != null:
		var moving := _is_moving(node)
		for i in node.mesh.get_surface_count():
			var original := node.get_active_material(i) as StandardMaterial3D
			# Gölge/ışık lekeleri ve cam olduğu gibi kalır.
			if original == null or original.has_meta("keep") \
					or original.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED \
					or original.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA:
				continue
			node.set_surface_override_material(i, _clay(original, moving))
	for child in node.get_children():
		_repaint(child)


func _is_moving(node: Node) -> bool:
	while node != null:
		if node.is_in_group("moving"):
			return true
		node = node.get_parent()
	return false


func _clay(original: StandardMaterial3D, moving: bool) -> ShaderMaterial:
	var key := [original.get_instance_id(), moving]
	if _cache.has(key):
		return _cache[key]
	var material := ShaderMaterial.new()
	material.shader = SURFACE
	material.set_shader_parameter("grain", _grain)
	var color := pastel(original.albedo_color)
	if original.has_meta("true_color"):
		# Fotoğraftaki ahşap, seramik ve boya tonları büyük ölçüde korunur.
		color = original.albedo_color.lerp(color, 0.25)
	material.set_shader_parameter("base", color)
	material.set_shader_parameter("pattern", original.get_meta("pattern", 0))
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
		material.set_shader_parameter("glow_energy", original.emission_energy_multiplier * 0.7)
	_cache[key] = material
	return material


func _relight() -> void:
	var environment: Environment = get_node("../WorldEnvironment").environment.duplicate()
	environment.background_color = Color("8f7fae")
	environment.ambient_light_color = Color("bfb8eb")
	environment.ambient_light_energy = 0.53
	environment.fog_light_color = Color("a48fb4")
	environment.fog_height_density = 0.015
	environment.tonemap_exposure = 0.87
	environment.glow_intensity = 0.5
	get_node("../WorldEnvironment").environment = environment

	var sun: DirectionalLight3D = get_node("../Sun")
	sun.light_color = Color("ffd2a4")
	sun.light_energy = 0.70
	sun.shadow_blur = 2.5
	for light in get_node("../House").get_children():
		if light is OmniLight3D:
			light.light_color = Color("ffb98e")
			light.light_energy *= 0.48


## Döşenebilir yumuşak gürültü; üç kanal farklı yerlerden okunur.
func _make_grain() -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.03
	noise.fractal_octaves = 3
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.33, 0.66, 1.0])
	ramp.colors = PackedColorArray([Color(0.1, 0.5, 0.9), Color(0.7, 0.2, 0.5),
		Color(0.3, 0.8, 0.2), Color(0.9, 0.5, 0.7)])
	var texture := NoiseTexture2D.new()
	texture.width = 256
	texture.height = 256
	texture.seamless = true
	texture.generate_mipmaps = true
	texture.color_ramp = ramp
	texture.noise = noise
	return texture
