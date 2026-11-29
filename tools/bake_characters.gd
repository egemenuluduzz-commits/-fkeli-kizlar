extends SceneTree
## Piksel karakter resimlerini üretir: basit bir 3D figürü düşük çözünürlükte
## 6 açıdan (60° arayla) çeker, dış çizgi ve yüz piksellerini ekler.
## Sonuç: assets/characters/<ad>/0.png ... 5.png (80x120) ve portrait.png (96x128)
## Kendi piksel çizimlerini aynı ad ve boyutla koyabilirsin; o zaman bu aracı çalıştırma.
##
## Çalıştırma: Godot.exe --path <proje> --script res://tools/bake_characters.gd

const PITCH := 25.0
const WALKERS := ["derya"] # yürüme resimleri üretilecek karakterler
const INK := Color("23141f")
const EYE := Vector3(0.088, 1.2, 0.218)

const LOOKS := {
	"derya": {"shirt": Color("c4384a"), "bottom": Color("34436b"), "hair": Color("4b2a22"),
		"skin": Color("f6c7a0"), "eyes": Color("8a5230"), "shoes": Color("4a2c30"),
		"style": "ponytail", "outfit": "blazer", "skirt": false, "glasses": false},
	"elif": {"shirt": Color("3f78cc"), "bottom": Color("59557e"), "hair": Color("c05a2a"),
		"skin": Color("fcd5b2"), "eyes": Color("3f8f6a"), "shoes": Color("6b4432"),
		"style": "long", "outfit": "apron", "skirt": true, "glasses": false},
	"zeynep": {"shirt": Color("4fa565"), "bottom": Color("3d4560"), "hair": Color("2a2638"),
		"skin": Color("e7b088"), "eyes": Color("5a3a28"), "shoes": Color("e8e4dc"),
		"style": "bun", "outfit": "hoodie_book", "skirt": false, "glasses": true},
	"melis": {"shirt": Color("a254c2"), "bottom": Color("f1e6d2"), "hair": Color("f0bc55"),
		"skin": Color("fddcbb"), "eyes": Color("4a78c8"), "shoes": Color("c2507a"),
		"style": "pigtails", "outfit": "phone", "skirt": true, "glasses": false},
	"nermin": {"shirt": Color("d89c34"), "bottom": Color("6d4c40"), "hair": Color("c8c3c8"),
		"skin": Color("edc0a0"), "eyes": Color("55525c"), "shoes": Color("3d2a2c"),
		"style": "bun", "outfit": "shawl", "skirt": true, "glasses": true},
	"kerem": {"shirt": Color("34a6a8"), "bottom": Color("3c4a6c"), "hair": Color("35221a"),
		"skin": Color("dea47a"), "eyes": Color("4a2e20"), "shoes": Color("ece9e2"),
		"style": "short", "outfit": "headphones", "skirt": false, "glasses": false},
}

# Dört tonlu düz gölgelendirme ve kenar ışığı; ışık kamerayla döner.
const SHADER := "shader_type spatial;
render_mode unshaded;
uniform vec3 base : source_color;
void fragment() {
	vec3 n = normalize(NORMAL);
	float light = dot(n, normalize(vec3(-0.5, 0.65, 0.6)));
	vec3 tone = base;
	if (light > 0.88) { tone = min(base * 1.3 + vec3(0.03), vec3(1.0)); }
	else if (light > 0.45) { tone = base; }
	else if (light > 0.05) { tone = base * vec3(0.76, 0.68, 0.76); }
	else { tone = base * vec3(0.52, 0.42, 0.58); }
	if (n.x > 0.82 && n.z < 0.5) { tone = mix(tone, vec3(1.0, 0.72, 0.45), 0.16); }
	ALBEDO = tone;
}"

var _shader := Shader.new()


func _initialize() -> void:
	_shader.code = SHADER
	for id: String in LOOKS:
		var look: Dictionary = LOOKS[id]
		var folder := "res://assets/characters/" + id
		DirAccess.make_dir_recursive_absolute(folder)
		var figure := _build(look)
		var viewport := _studio(figure)
		var camera: Camera3D = viewport.get_node("Camera")
		# 0 = karşıdan, 3 = arkadan.
		for i in 6:
			_aim(camera, i * 60.0, PITCH, Vector3(0, 0.85, 0), 2.0)
			await _save(viewport, look, i * 60.0, Vector2i(80, 120), "%s/%d.png" % [folder, i])
		if id in WALKERS:
			# Yürüme: 4 kare (adım, geçiş, diğer adım, geçiş).
			for frame in 4:
				_pose(figure, [1.0, 0.0, -1.0, 0.0][frame])
				for i in 6:
					_aim(camera, i * 60.0, PITCH, Vector3(0, 0.85, 0), 2.0)
					await _save(viewport, look, i * 60.0, Vector2i(80, 120),
						"%s/walk_%d_%d.png" % [folder, i, frame])
			_pose(figure, 0.0)
		_aim(camera, 0.0, 0.0, Vector3(0, 1.1, 0), 0.95)
		await _save(viewport, look, 0.0, Vector2i(96, 128), folder + "/portrait.png")
		viewport.free()
		print("hazir: ", id)
	quit()


func _studio(model: Node3D) -> SubViewport:
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.add_child(model)
	var camera := Camera3D.new()
	camera.name = "Camera"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	viewport.add_child(camera)
	root.add_child(viewport)
	return viewport


func _aim(camera: Camera3D, azimuth: float, pitch: float, target: Vector3, height: float) -> void:
	var basis := Basis(Vector3.UP, deg_to_rad(azimuth)) * Basis(Vector3.RIGHT, deg_to_rad(-pitch))
	camera.transform = Transform3D(basis, target + basis.z * 5.0)
	camera.size = height


func _save(viewport: SubViewport, look: Dictionary, azimuth: float, size: Vector2i, path: String) -> void:
	viewport.size = size
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	for y in size.y:
		for x in size.x:
			var pixel := image.get_pixel(x, y)
			pixel.a = 1.0 if pixel.a > 0.5 else 0.0
			image.set_pixel(x, y, pixel)
	_draw_face(image, viewport.get_node("Camera"), look, azimuth)
	_outline(image).save_png(path)


## Yüz ayrıntıları 3D'de kaybolduğu için piksel piksel çizilir.
func _draw_face(image: Image, camera: Camera3D, look: Dictionary, azimuth: float) -> void:
	var skin: Color = look.skin
	var iris: Color = look.eyes
	var brow: Color = look.hair.darkened(0.35)
	var view := deg_to_rad(azimuth)
	# Portre daha büyük çözünürlükte, yüz pikselleri de 2 kat.
	var s := 2 if image.get_width() >= 96 else 1
	var toward := Vector2(sin(view), cos(view))
	var drawn: Array[Vector2i] = []
	for side in [-1, 1]:
		var facing := Vector2(side * 0.4, 0.92).dot(toward)
		if facing < 0.3:
			continue
		var p := Vector2i(camera.unproject_position(Vector3(side * EYE.x, EYE.y, EYE.z)).floor())
		drawn.append(p)
		var width := 3 if facing > 0.75 else 2
		for x in width:
			var column := x - 1
			_block(image, p, column, -3, s, INK) # kirpik
			_block(image, p, column, -2, s, Color.WHITE)
			_block(image, p, column, -1, s, iris.darkened(0.35))
			_block(image, p, column, 0, s, iris.darkened(0.1))
			_block(image, p, column, 1, s, iris.lightened(0.3))
			_block(image, p, column, -6, s, brow)
		_block(image, p, 0, -1, s, INK) # göz bebeği
		_block(image, p, -1, -1, s, Color.WHITE)
		for x in [1, 2]:
			_block(image, p, side * x, 3, s, skin.lerp(Color("e8607a"), 0.45))
		if look.glasses:
			var frame := Color("6a6f92")
			for x in range(-2, 3):
				_block(image, p, x, -5, s, frame)
				_block(image, p, x, 3, s, frame)
			for y in range(-4, 3):
				_block(image, p, -3, y, s, frame)
				_block(image, p, 3, y, s, frame)
	if look.glasses and drawn.size() == 2:
		for x in range(mini(drawn[0].x, drawn[1].x) + 4 * s, maxi(drawn[0].x, drawn[1].x) - 3 * s):
			_dot(image, Vector2i(x, drawn[0].y - 3 * s), Color("6a6f92"))
	if cos(view) > 0.4:
		var mouth := Vector2i(camera.unproject_position(Vector3(0, 1.085, 0.215)).floor())
		for x in [-2, -1, 0, 1]:
			_block(image, mouth, x, 0, s, Color("a8485a"))
		for x in [-1, 0]:
			_block(image, mouth, x, 1, s, skin.lerp(Color("e8607a"), 0.55))
		_block(image, mouth, 0, -4, s, skin.darkened(0.18)) # burun


func _block(image: Image, origin: Vector2i, x: int, y: int, size: int, color: Color) -> void:
	for i in size:
		for j in size:
			_dot(image, origin + Vector2i(x * size + i, y * size + j), color)


## Yalnızca figürün üzerindeki pikselleri boyar.
func _dot(image: Image, at: Vector2i, color: Color) -> void:
	if Rect2i(Vector2i.ZERO, image.get_size()).has_point(at) and image.get_pixelv(at).a > 0.0:
		image.set_pixelv(at, color)


func _outline(image: Image) -> Image:
	var result := image.duplicate() as Image
	var area := Rect2i(Vector2i.ZERO, image.get_size())
	for y in image.get_height():
		for x in image.get_width():
			if image.get_pixel(x, y).a > 0.0:
				continue
			for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var next: Vector2i = Vector2i(x, y) + step
				if area.has_point(next) and image.get_pixelv(next).a > 0.0:
					result.set_pixel(x, y, image.get_pixelv(next).lerp(INK, 0.82))
					break
	return result


## swing: -1..1, bacaklar ve kollar ters yönde sallanır.
func _pose(figure: Node3D, swing: float) -> void:
	for side in [-1, 1]:
		figure.get_node("Leg%d" % side).rotation_degrees.x = side * swing * 30.0
		figure.get_node("Arm%d" % side).rotation_degrees.x = -side * swing * 28.0


func _pivot(parent: Node3D, node_name: String, at: Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = node_name
	pivot.position = at
	parent.add_child(pivot)
	return pivot


## Figür +z yönüne bakar.
func _build(look: Dictionary) -> Node3D:
	var shirt: Color = look.shirt
	var bottom: Color = look.bottom
	var hair: Color = look.hair
	var skin: Color = look.skin
	var figure := Node3D.new()

	for side in [-1.0, 1.0]:
		# Bacak ve kol parçaları kalça/omuz eklemine bağlıdır (konumlar ekleme göre).
		var leg := _pivot(figure, "Leg%d" % int(side), Vector3(0, 0.55, 0))
		_capsule(leg, Vector3(side * 0.088, -0.24, 0), 0.07, 0.52, skin if look.skirt else bottom)
		if look.skirt:
			_cylinder(leg, Vector3(side * 0.088, -0.38, 0), 0.076, 0.076, 0.18, Color("f2eee6")) # çorap
		_ball(leg, Vector3(side * 0.094, -0.485, 0.045), Vector3(0.17, 0.13, 0.26), look.shoes)
		_ball(leg, Vector3(side * 0.094, -0.525, 0.05), Vector3(0.18, 0.05, 0.27), look.shoes.darkened(0.45))
		var shoulder := _pivot(figure, "Arm%d" % int(side), Vector3(0, 0.93, 0))
		var arm := _capsule(shoulder, Vector3(side * 0.218, -0.19, 0), 0.06, 0.44, shirt.darkened(0.14))
		arm.rotation_degrees.z = side * 13.0
		_ball(shoulder, Vector3(side * 0.264, -0.37, 0), Vector3(0.115, 0.06, 0.115), shirt.lightened(0.3)) # manşet
		_ball(shoulder, Vector3(side * 0.275, -0.43, 0), Vector3(0.1, 0.11, 0.1), skin)

	if look.skirt:
		_cylinder(figure, Vector3(0, 0.49, 0), 0.15, 0.27, 0.27, bottom)
		_cylinder(figure, Vector3(0, 0.37, 0), 0.265, 0.278, 0.035, bottom.darkened(0.25))
	else:
		_cylinder(figure, Vector3(0, 0.55, 0), 0.155, 0.165, 0.16, bottom)
	_capsule(figure, Vector3(0, 0.78, 0), 0.165, 0.48, shirt)
	_cylinder(figure, Vector3(0, 0.62, 0), 0.17, 0.17, 0.045, Color("4a3030")) # kemer
	_cylinder(figure, Vector3(0, 1.0, 0), 0.06, 0.065, 0.09, skin.darkened(0.08))

	_outfit(figure, look)
	_head(figure, look)
	return figure


func _outfit(figure: Node3D, look: Dictionary) -> void:
	var shirt: Color = look.shirt
	var cream := Color("f4ecda")
	match look.outfit:
		"blazer":
			_ball(figure, Vector3(0, 0.89, 0.14), Vector3(0.13, 0.22, 0.07), cream)
			for side in [-1.0, 1.0]:
				_ball(figure, Vector3(side * 0.072, 0.9, 0.152), Vector3(0.05, 0.22, 0.055),
					shirt.darkened(0.35)).rotation_degrees.z = side * -20.0
			_ball(figure, Vector3(0, 0.73, 0.165), Vector3(0.04, 0.04, 0.03), Color("f0c348"))
		"apron":
			_ball(figure, Vector3(0, 0.66, 0.13), Vector3(0.25, 0.42, 0.11), Color("e8d4ac"))
			for dot in [[-0.05, 0.72, "e2564f"], [0.06, 0.62, "47a86a"], [-0.03, 0.55, "f0b93c"]]:
				_ball(figure, Vector3(dot[0], dot[1], 0.187), Vector3(0.055, 0.045, 0.03), Color(dot[2]))
		"hoodie_book":
			_ball(figure, Vector3(0, 0.94, -0.13), Vector3(0.3, 0.18, 0.17), shirt.darkened(0.12))
			_box(figure, Vector3(0.25, 0.6, 0.09), Vector3(0.07, 0.2, 0.16), Color("b8433f"))
			_box(figure, Vector3(0.25, 0.6, 0.095), Vector3(0.05, 0.17, 0.165), cream)
		"phone":
			_ball(figure, Vector3(0, 0.95, 0.13), Vector3(0.17, 0.06, 0.07), cream)
			_ball(figure, Vector3(0, 0.89, 0.167), Vector3(0.045, 0.05, 0.03), Color("5fd0d8"))
			_box(figure, Vector3(-0.29, 0.52, 0.065), Vector3(0.075, 0.13, 0.025), Color("ff7fae"))
		"shawl":
			_cylinder(figure, Vector3(0, 0.9, 0), 0.1, 0.245, 0.18, Color("7d5c8c"))
			_ball(figure, Vector3(0, 0.89, 0.19), Vector3(0.05, 0.05, 0.03), Color("f0c348"))
			_box(figure, Vector3(0.33, 0.39, 0), Vector3(0.1, 0.14, 0.17), Color("80382f"))
		"headphones":
			_ball(figure, Vector3(0, 0.95, -0.13), Vector3(0.3, 0.17, 0.16), shirt.darkened(0.12))
			_box(figure, Vector3(0, 0.69, 0.145), Vector3(0.2, 0.1, 0.05), shirt.darkened(0.3))
			for side in [-1.0, 1.0]:
				_box(figure, Vector3(side * 0.04, 0.87, 0.162), Vector3(0.016, 0.15, 0.016), cream)
				_ball(figure, Vector3(side * 0.13, 0.98, 0.08), Vector3(0.09, 0.11, 0.09), Color("33333f"))


func _head(figure: Node3D, look: Dictionary) -> void:
	var hair: Color = look.hair
	var skin: Color = look.skin
	_ball(figure, Vector3(0, 1.22, 0), Vector3(0.48, 0.47, 0.46), skin)
	for side in [-1.0, 1.0]:
		_ball(figure, Vector3(side * 0.238, 1.19, 0), Vector3(0.06, 0.09, 0.07), skin) # kulak

	var cap := SphereMesh.new()
	cap.radius = 0.265
	cap.height = 0.265
	cap.is_hemisphere = true
	_add(figure, cap, Vector3(0, 1.26, -0.012), hair).rotation_degrees.x = -40
	_ball(figure, Vector3(0, 1.23, -0.07), Vector3(0.51, 0.48, 0.4), hair)
	# Kâkül: birkaç tutam
	for tuft in [[-0.15, 1.355, 0.15, -28.0], [-0.07, 1.385, 0.18, -40.0], [0.03, 1.39, 0.185, -55.0],
			[0.13, 1.365, 0.16, 30.0]]:
		_ball(figure, Vector3(tuft[0], tuft[1], tuft[2]), Vector3(0.09, 0.17, 0.11),
			hair).rotation_degrees.z = tuft[3]

	match look.style:
		"ponytail":
			_ball(figure, Vector3(0, 1.37, -0.27), Vector3(0.16, 0.13, 0.16), Color("f0c348"))
			_capsule(figure, Vector3(0, 1.14, -0.32), 0.085, 0.48, hair).rotation_degrees.x = 18
			_ball(figure, Vector3(0, 0.94, -0.36), Vector3(0.1, 0.18, 0.1), hair.darkened(0.15))
		"long":
			_ball(figure, Vector3(0, 0.98, -0.13), Vector3(0.5, 0.6, 0.24), hair)
			for side in [-1.0, 1.0]:
				_ball(figure, Vector3(side * 0.23, 1.08, 0.03), Vector3(0.12, 0.42, 0.19), hair)
			_ball(figure, Vector3(0.17, 1.37, 0.16), Vector3(0.07, 0.04, 0.05), Color("5fd0d8")) # toka
		"bun":
			_ball(figure, Vector3(0, 1.52, -0.11), Vector3(0.22, 0.2, 0.22), hair)
			_cylinder(figure, Vector3(0, 1.46, -0.1), 0.085, 0.085, 0.035, Color("d8604f"))
		"pigtails":
			for side in [-1.0, 1.0]:
				_ball(figure, Vector3(side * 0.27, 1.26, -0.06), Vector3(0.09, 0.09, 0.09), Color("ff7fae"))
				_ball(figure, Vector3(side * 0.31, 1.11, -0.06), Vector3(0.16, 0.32, 0.17), hair)
		"short":
			_ball(figure, Vector3(0.02, 1.43, 0.06), Vector3(0.26, 0.13, 0.24), hair)


func _ball(parent: Node3D, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	var instance := _add(parent, mesh, at, color)
	instance.scale = size
	return instance


func _box(parent: Node3D, at: Vector3, size: Vector3, color: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_add(parent, mesh, at, color)


func _capsule(parent: Node3D, at: Vector3, radius: float, height: float, color: Color) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	return _add(parent, mesh, at, color)


func _cylinder(parent: Node3D, at: Vector3, top: float, low: float, height: float, color: Color) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = low
	mesh.height = height
	_add(parent, mesh, at, color)


func _add(parent: Node3D, mesh: PrimitiveMesh, at: Vector3, color: Color) -> MeshInstance3D:
	var material := ShaderMaterial.new()
	material.shader = _shader
	material.set_shader_parameter("base", color)
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	parent.add_child(instance)
	return instance
