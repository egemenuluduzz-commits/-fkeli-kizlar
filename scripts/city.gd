extends Node3D
## Evin çevresi: Ankara'dan esinlenen bir apartman mahallesi. Kamera hep yukarıdan baktığı
## için yalnızca yakın çevre kurulur (ufuk hiç görünmez).
## Daire 2. kattadır; sokak, salon ve mutfak balkonlarının hemen altından geçer.

const Clay := preload("res://scripts/clay.gd")

const FLOOR_HEIGHT := 3.0
const GROUND := -15.1 # daire 6. katta: beş kat aşağısı
const LEVELS_BELOW := 5
const STREETS := [-5.4, 19.9] # z boyunca uzanan iki sokağın x konumu
const CROSS_STREETS := [-14.0, 34.0] # x boyunca uzananların z konumu
const STREET_WIDTH := 5.6
const REACH := 70.0 # mahallenin yarıçapı

# Sokak, karakterlerin önüne geçmesin diye renkler az ve birbirine yakındır.
# Doygun renk karakterlere, sıcak parlaklık pencere ve lambalara kalır.
const FACADES := [Color("d6c8ae"), Color("cab39d"), Color("c0a797"), Color("cdc4b6")]
const ROOFS := [Color("935646"), Color("855044")]
const AWNINGS := [Color("5d746a"), Color("94615a"), Color("5b6c86")]
const CAR_COLORS := [Color("8a504a"), Color("53668a"), Color("c6c2ba"), Color("5a5c63"), Color("8a8e95"),
	Color("5f7a6e")]
const ASPHALT := Color("5c5a63")
const PAVEMENT := Color("8a8279")
const WARM := Color("ff9a3d")

var _materials := {}
var _cars := [] # [düğüm, hız]
var _random := RandomNumberGenerator.new()
var _facade_texture: ImageTexture
var _lit_texture: ImageTexture
var _shadow_material: StandardMaterial3D
var _pool_material: StandardMaterial3D


func _ready() -> void:
	_random.seed = 6 # plaka 06
	_shadow_material = _soft_spot(Color(0.05, 0.03, 0.09), 0.7, false)
	_pool_material = _soft_spot(WARM, 0.2, true)
	_make_facade_textures()
	_own_building()
	_ground()
	_blocks()
	_street_life()


func _process(delta: float) -> void:
	for car in _cars:
		var node: Node3D = car[0]
		node.position.z = wrapf(node.position.z + car[1] * delta, -REACH, REACH)


## Dairenin altındaki beş kat.
func _own_building() -> void:
	var color: Color = FACADES[1]
	# Dairelerin altındaki bloklar yumrusuzdur: yoksa zeminin içinden taşar.
	_smooth(Vector3(7.25, (GROUND - 0.12) / 2.0, 5.5), Vector3(14.6, -GROUND - 0.12, 11.1), _facade(color))
	var trim := _material(color.darkened(0.3))
	for level in LEVELS_BELOW:
		_smooth(Vector3(7.25, GROUND + (level + 1) * FLOOR_HEIGHT - 0.24, 5.5), Vector3(14.8, 0.14, 11.3), trim)
	# Sahanlık ve karşı dairenin altı; merdiven boşluğu çukur kalır.
	for part: Array in [[Rect2(5.2, 11.0, 6.2, 3.2), -0.12], [Rect2(3.0, 11.0, 2.2, 0.8), -0.12],
			[Rect2(3.0, 11.8, 2.2, 2.4), -3.15], [Rect2(-1.05, 14.2, 16.6, 11.1), -0.12]]:
		var area: Rect2 = part[0]
		var height: float = part[1] - GROUND
		# Merdiven boşluğunun dibi düz taş: cephe dokusu (pencereler) yukarıdan pencere gibi görünüyordu.
		var inside: bool = is_equal_approx(area.position.x, 3.0) # merdiven boşluğunun parçaları
		_smooth(Vector3(area.get_center().x, GROUND + height / 2.0, area.get_center().y),
			Vector3(area.size.x, height, area.size.y), _material(Color("8f8780")) if inside else _facade(color))
	# Apartman giriş kapısı ve saçağı
	_box(Vector3(6.1, GROUND + 1.15, 25.35), Vector3(1.5, 2.3, 0.08), _material(Color("4a2e24")))
	_box(Vector3(6.1, GROUND + 2.5, 25.75), Vector3(2.2, 0.12, 0.9), trim)
	# Alt kat balkonları
	for level in range(1, LEVELS_BELOW):
		for balcony: Rect2 in [Rect2(-1.5, 6.4, 1.5, 4.4), Rect2(14.5, 7.6, 1.5, 3.4)]:
			var center := balcony.get_center()
			var edge: float = balcony.position.x if balcony.position.x < 0.0 else balcony.end.x
			var y := -level * FLOOR_HEIGHT
			_box(Vector3(center.x, y - 0.06, center.y), Vector3(balcony.size.x, 0.12, balcony.size.y), trim)
			_box(Vector3(edge, y + 0.5, center.y), Vector3(0.08, 1.0, balcony.size.y),
				_material(color.lightened(0.2)))


func _ground() -> void:
	_box(Vector3(7, GROUND - 0.5, 6), Vector3(REACH * 2.6, 1.0, REACH * 2.6), _material(Color("6c675f")))
	var asphalt := _material(ASPHALT)
	var pavement := _material(PAVEMENT)
	var curb := _material(Color("aaa296"))
	var paint := _material(Color("c4bfb2"))
	for x: float in STREETS:
		_box(Vector3(x, GROUND + 0.02, 6), Vector3(STREET_WIDTH, 0.04, REACH * 2.0), asphalt)
		for side: float in [-1.0, 1.0]:
			_box(Vector3(x + side * (STREET_WIDTH / 2.0 + 0.9), GROUND + 0.09, 6), Vector3(1.8, 0.18, REACH * 2.0), pavement)
			_box(Vector3(x + side * (STREET_WIDTH / 2.0 + 0.06), GROUND + 0.11, 6), Vector3(0.14, 0.2, REACH * 2.0), curb)
		var z := -REACH
		while z < REACH:
			_box(Vector3(x, GROUND + 0.05, z), Vector3(0.12, 0.02, 1.5), paint)
			z += 3.6
		# Yaya geçidi
		for i in 8:
			_box(Vector3(x - 2.45 + i * 0.7, GROUND + 0.055, -6.0), Vector3(0.4, 0.02, 2.4), paint)
	for z: float in CROSS_STREETS:
		_box(Vector3(7, GROUND + 0.03, z), Vector3(REACH * 2.0, 0.04, STREET_WIDTH), asphalt)


## Sokaklar arasındaki adaları apartmanlarla doldurur.
func _blocks() -> void:
	var z_bands := [Vector2(-60, -18), Vector2(-9.5, 29.5), Vector2(38, 66)]
	# Karşı kaldırımdaki sıra sokağa yakındır: balkondan dükkânlar ve evler görünür.
	var x_bands := [Vector2(-40, -27), Vector2(-21, -9.6), Vector2(-1, 16), Vector2(24.2, 35.6), Vector2(42, 55)]
	for column in x_bands.size():
		var xs: Vector2 = x_bands[column]
		for row in z_bands.size():
			var zs: Vector2 = z_bands[row]
			# Orta ada bizim binamız: yalnızca bahçe.
			if column == 2 and row == 1:
				_garden(Rect2(xs.x, zs.x, xs.y - xs.x, zs.y - zs.x))
				continue
			var z := zs.x
			while z < zs.y - 6.0:
				var depth := minf(_random.randf_range(8.0, 11.0), zs.y - z)
				var floors := _random.randi_range(4, 6)
				# Evin önündeki sıra alçak kalır, kamera içeriyi rahat görsün.
				if row == 2 and column == 2:
					floors = 2
				var width := xs.y - xs.x - _random.randf_range(0.0, 1.6)
				# Cepheler eve bakan kenarda hizalı durur.
				var front := signf(7.0 - (xs.x + xs.y) / 2.0)
				var center := Vector2(xs.y - width / 2.0 if front > 0.0 else xs.x + width / 2.0, z + depth / 2.0)
				_apartment(center, Vector2(width, depth - 0.8), floors, front)
				z += depth + _random.randf_range(0.4, 1.6)


## front: dükkân ve balkonların baktığı yön (+1 / -1, x ekseninde).
func _apartment(at: Vector2, size: Vector2, floors: int, front: float) -> void:
	var color: Color = FACADES[_random.randi() % FACADES.size()]
	var height := floors * FLOOR_HEIGHT
	var top := GROUND + height
	# Bina dibindeki koyuluk, binayı zemine oturtur.
	_flat(Vector3(at.x, GROUND + 0.2, at.y), size * 1.5, _shadow_material)
	_box(Vector3(at.x, GROUND + height / 2.0, at.y), Vector3(size.x, height, size.y), _facade(color))
	_box(Vector3(at.x, top + 0.1, at.y), Vector3(size.x + 0.5, 0.2, size.y + 0.5), _material(color.darkened(0.25)))
	if _random.randf() < 0.7:
		_roof(Vector3(at.x, top + 0.2, at.y), size)
		_box(Vector3(at.x + size.x * 0.2, top + 1.4, at.y + size.y * 0.1), Vector3(0.6, 1.3, 0.6),
			_material(color.darkened(0.1)))
	else:
		_flat_roof(Vector3(at.x, top + 0.2, at.y), size, color)

	var face := at.x + front * size.x / 2.0
	for level in range(1, floors):
		var y := GROUND + level * FLOOR_HEIGHT
		for offset: float in [-0.24, 0.24]:
			var z := at.y + offset * size.y
			_box(Vector3(face + front * 0.5, y, z), Vector3(1.0, 0.14, size.y * 0.34), _material(color.darkened(0.2)))
			_box(Vector3(face + front * 0.97, y + 0.55, z), Vector3(0.07, 0.95, size.y * 0.34),
				_material(color.lightened(0.25)))
	# Zemin katta dükkân, tente ve tabela
	if _random.randf() < 0.6:
		var awning: Color = AWNINGS[_random.randi() % AWNINGS.size()]
		_box(Vector3(face + front * 0.06, GROUND + 1.1, at.y), Vector3(0.1, 2.2, size.y * 0.7),
			_material(Color("ffd08c"), 0.9))
		# Vitrinden kaldırıma vuran ışık
		_flat(Vector3(face + front * 0.7, GROUND + 0.21, at.y), Vector2(2.0, size.y * 0.8), _pool_material)
		_box(Vector3(face + front * 0.55, GROUND + 2.45, at.y), Vector3(1.1, 0.14, size.y * 0.75), _material(awning))
		_box(Vector3(face + front * 0.1, GROUND + 2.85, at.y), Vector3(0.12, 0.45, size.y * 0.5),
			_material(awning.lightened(0.45)))


## Dört eğimli kiremit çatı.
func _roof(at: Vector3, size: Vector2) -> void:
	var w := size.x / 2.0 + 0.3
	var d := size.y / 2.0 + 0.3
	var along_x := w > d
	var half := maxf(absf(w - d), 0.3)
	var rise := minf(w, d) * 0.38
	var a := Vector3(-w, 0, -d)
	var b := Vector3(w, 0, -d)
	var c := Vector3(w, 0, d)
	var e := Vector3(-w, 0, d)
	var p := Vector3(-half, rise, 0) if along_x else Vector3(0, rise, -half)
	var q := Vector3(half, rise, 0) if along_x else Vector3(0, rise, half)
	var faces := [[a, b, q], [a, q, p], [c, e, p], [c, p, q], [b, c, q], [e, a, p]]
	if not along_x:
		faces = [[a, b, p], [b, c, q], [b, q, p], [c, e, q], [e, a, p], [e, p, q]]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for face: Array in faces:
		for vertex: Vector3 in face:
			tool.add_vertex(vertex)
	tool.generate_normals()
	var mesh := tool.commit()
	var material: StandardMaterial3D = _material(ROOFS[_random.randi() % ROOFS.size()]).duplicate()
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, material)
	_mesh(mesh, at)


## Teras çatı: parapet, güneş enerjisi su ısıtıcıları ve çanak anten.
func _flat_roof(at: Vector3, size: Vector2, color: Color) -> void:
	var wall := _material(color.darkened(0.1))
	for side: float in [-1.0, 1.0]:
		_box(at + Vector3(side * size.x / 2.0, 0.3, 0), Vector3(0.18, 0.6, size.y), wall)
		_box(at + Vector3(0, 0.3, side * size.y / 2.0), Vector3(size.x, 0.6, 0.18), wall)
	for i in _random.randi_range(1, 3):
		var spot := at + Vector3(-size.x * 0.25 + i * 2.2, 0, -size.y * 0.15)
		_box(spot + Vector3(0, 0.3, 0.35), Vector3(1.5, 0.1, 1.2), _material(Color("2b3c5c")))
		_box(spot + Vector3(0, 0.75, -0.4), Vector3(1.5, 0.55, 0.55), _material(Color("e9e7e2")))
	var dish := CylinderMesh.new()
	dish.top_radius = 0.45
	dish.bottom_radius = 0.45
	dish.height = 0.08
	dish.material = _material(Color("d8d5cf"))
	_mesh(dish, at + Vector3(size.x * 0.25, 0.7, size.y * 0.25)).rotation_degrees.x = 50


func _garden(area: Rect2) -> void:
	_box(Vector3(area.get_center().x, GROUND + 0.04, area.get_center().y), Vector3(area.size.x, 0.08, area.size.y),
		_material(Color("6f8255")))
	for i in 26:
		var at := Vector2(_random.randf_range(area.position.x + 1, area.end.x - 1),
			_random.randf_range(area.position.y + 1, area.end.y - 1))
		if not Rect2(-2.5, -1.5, 19.5, 28.5).has_point(at):
			_tree(Vector3(at.x, GROUND, at.y), _random.randf_range(0.7, 1.1))


func _street_life() -> void:
	for x: float in STREETS:
		# Akan trafik: iki şerit, sağdan.
		for lane: float in [-1.0, 1.0]:
			for i in 7:
				var kind := "taksi" if i == 2 else ("dolmus" if i == 5 else "araba")
				var z := -REACH + i * REACH * 2.0 / 7.0 + _random.randf_range(-5, 5)
				var speed := 5.0 * -lane
				var car := _car(Vector3(x + lane * 1.25, GROUND + 0.05, z), kind,
					CAR_COLORS[_random.randi() % CAR_COLORS.size()], 0.0 if speed > 0.0 else PI)
				_cars.append([car, speed])
		# Kaldırım: seyrek ağaç ve sokak lambası (dükkânlar kapanmasın)
		for i in range(-5, 6):
			for side: float in [-1.0, 1.0]:
				_tree(Vector3(x + side * 3.7, GROUND, i * 13.0 + (2.0 if side > 0.0 else 8.0)), _random.randf_range(0.55, 0.75))
			var post := Vector3(x - 3.2, GROUND, i * 13.0 + 1.0)
			_box(post + Vector3(0, 2.1, 0), Vector3(0.1, 4.2, 0.1), _material(Color("55555c")))
			_box(post + Vector3(0.45, 4.2, 0), Vector3(1.0, 0.07, 0.07), _material(Color("55555c")))
			_box(post + Vector3(0.85, 4.12, 0), Vector3(0.32, 0.1, 0.22), _material(Color("ffd08a"), 2.0))
			_flat(Vector3(post.x + 1.0, GROUND + 0.22, post.z), Vector2(3.4, 3.4), _pool_material)


## Ön tarafı +z. kind: "araba", "taksi" ya da "dolmus".
func _car(at: Vector3, kind: String, color: Color, heading: float) -> Node3D:
	var car := Node3D.new()
	car.position = at
	car.rotation.y = heading
	car.add_to_group("moving") # boya dokusu arabayla birlikte gitsin
	add_child(car)
	var long := 3.3
	var cabin := 1.7
	if kind == "taksi":
		color = Color("c9a345")
	elif kind == "dolmus":
		color = Color("4c76a0")
		long = 4.4
		cabin = 3.4
	# Altındaki yumuşak gölge ve farların yola vuran ışığı
	_flat(Vector3(0, 0.03, 0), Vector2(2.6, long + 1.2), _shadow_material, car)
	_flat(Vector3(0, 0.04, long / 2.0 + 1.3), Vector2(1.7, 2.8), _pool_material, car)
	# Elle yoğrulmuş gibi tombul araba: gövde, burun, kubbe kabin, simit tekerlekler.
	var paint := _material(color)
	var glass := _material(Color("4a5a7c"))
	var tall := 0.85 if kind == "dolmus" else 0.58
	var lumps := absi(hash(at)) % 3
	_blob(Vector3(0, 0.6, 0), Vector3(1.55, 0.6, long), 0.29, paint, car, lumps)
	_blob(Vector3(0, 0.72, long * 0.27), Vector3(1.32, 0.46, long * 0.42), 0.23, paint, car, lumps + 1)
	_blob(Vector3(0, 0.78 + tall / 2.0, -0.22), Vector3(1.36, tall, cabin), minf(tall * 0.48, 0.36), glass, car, lumps)
	_blob(Vector3(0, 0.78 + tall, -0.26), Vector3(1.3, 0.24, cabin * 0.8), 0.12, paint, car, lumps + 2)
	if kind == "taksi":
		_blob(Vector3(0, 1.48, -0.26), Vector3(0.52, 0.24, 0.3), 0.11, _material(Color("fff3c0"), 1.0), car, 0)
	var tyre := TorusMesh.new()
	tyre.inner_radius = 0.09
	tyre.outer_radius = 0.34
	tyre.rings = 12
	tyre.ring_segments = 8
	tyre.material = _material(Color("2b2a33"))
	for x: float in [-0.74, 0.74]:
		for z: float in [-long * 0.31, long * 0.31]:
			_mesh(tyre, Vector3(x, 0.32, z), car).rotation_degrees.z = 90
			_ball(Vector3(x * 1.06, 0.32, z), 0.11, _material(Color("cfc9c0")), car)
	for x: float in [-0.46, 0.46]:
		_ball(Vector3(x, 0.66, long / 2.0 - 0.02), 0.14, _material(Color("fff0b8"), 2.0), car)
		_ball(Vector3(x, 0.66, -long / 2.0 + 0.03), 0.1, _material(Color("ff5a4a"), 1.4), car)
	return car


## Köşeleri hafif yuvarlak ama yumrusuz blok.
func _smooth(at: Vector3, size: Vector3, material: Material) -> void:
	var instance := _mesh(Clay.rounded_box(size, 0.07, 2.0, 0.0), at)
	instance.set_surface_override_material(0, material)
	instance.set_meta("clay", true)


## Hazır yuvarlatılmış parça (Clay tekrar işlemez).
func _blob(at: Vector3, size: Vector3, radius: float, material: Material, parent: Node3D, variant: int) -> void:
	var instance := _mesh(Clay.rounded_box(size, radius, 0.7, 0.07, variant), at, parent)
	instance.set_surface_override_material(0, material)
	instance.set_meta("clay", true)


func _ball(at: Vector3, radius: float, material: Material, parent: Node3D) -> void:
	var ball := SphereMesh.new()
	ball.radius = radius
	ball.height = radius * 2.0
	ball.radial_segments = 12
	ball.rings = 6
	ball.material = material
	_mesh(ball, at, parent).set_meta("clay", true)


## Yere yatık, kenarları yumuşayan leke (gölge ya da ışık).
func _flat(at: Vector3, size: Vector2, material: Material, parent: Node3D = self) -> void:
	var mesh := PlaneMesh.new()
	mesh.size = size
	mesh.material = material
	var instance := _mesh(mesh, at, parent)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## light: true ise altındakini aydınlatır, değilse karartır.
func _soft_spot(color: Color, strength: float, light: bool) -> StandardMaterial3D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	gradient.colors = PackedColorArray([Color(color, strength), Color(color, strength * 0.6), Color(color, 0.0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_texture = texture
	if light:
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return material


func _tree(at: Vector3, scale_by: float) -> void:
	_flat(at + Vector3(0, 0.23, 0), Vector2(2.6, 2.6) * scale_by, _shadow_material)
	_box(at + Vector3(0, 0.7, 0) * scale_by, Vector3(0.18, 1.4, 0.18) * scale_by, _material(Color("5a4030")))
	var green: Color = [Color("4c7040"), Color("5b7c3e"), Color("3f6544")][_random.randi() % 3]
	for part in [[Vector3(0, 2.0, 0), 1.0], [Vector3(0.45, 2.5, 0.2), 0.7], [Vector3(-0.4, 2.45, -0.25), 0.65]]:
		var crown := SphereMesh.new()
		crown.radius = part[1] * 0.85 * scale_by
		crown.height = crown.radius * 2.0
		crown.radial_segments = 7
		crown.rings = 4
		crown.material = _material(green)
		_mesh(crown, at + part[0] * scale_by)


## 12x12 metrelik cephe deseni: 3 metrelik katlarda çerçeveli pencereler.
func _make_facade_textures() -> void:
	var facade := Image.create(256, 256, false, Image.FORMAT_RGB8)
	var lit := Image.create(256, 256, false, Image.FORMAT_RGB8)
	facade.fill(Color.WHITE)
	lit.fill(Color.BLACK)
	for row in 4:
		facade.fill_rect(Rect2i(0, row * 64, 256, 3), Color(0.78, 0.78, 0.78)) # kat silmesi
		for column in 4:
			var origin := Vector2i(column * 64, row * 64)
			# Her pencere biraz farklı ve yuvarlak köşeli: elle yapılmış gibi.
			var glass := Rect2i(origin + Vector2i(17 + _random.randi_range(-2, 2), 15 + _random.randi_range(-2, 2)),
				Vector2i(28 + _random.randi_range(-2, 2), 32 + _random.randi_range(-3, 2)))
			_round_rect(facade, glass.grow(4), 11, Color(0.92, 0.92, 0.92))
			_round_rect(facade, glass, 9, Color(0.36, 0.44, 0.58))
			_round_rect(facade, Rect2i(glass.position + Vector2i(glass.size.x / 2 - 1, 1), Vector2i(3, glass.size.y - 2)), 1,
				Color(0.88, 0.88, 0.88))
			_round_rect(facade, Rect2i(glass.position + Vector2i(-5, glass.size.y + 2), Vector2i(glass.size.x + 10, 5)), 2,
				Color(0.72, 0.72, 0.72)) # denizlik
			if _random.randf() < 0.25:
				_round_rect(lit, glass, 9, Color(1.0, 0.72, 0.4) * _random.randf_range(0.6, 1.0))
				_round_rect(lit, Rect2i(glass.position + Vector2i(glass.size.x / 2 - 1, 0), Vector2i(3, glass.size.y)), 0,
					Color.BLACK)
	facade.generate_mipmaps()
	lit.generate_mipmaps()
	_facade_texture = ImageTexture.create_from_image(facade)
	_lit_texture = ImageTexture.create_from_image(lit)


func _round_rect(image: Image, area: Rect2i, radius: int, color: Color) -> void:
	var r := mini(radius, mini(area.size.x, area.size.y) / 2)
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var dx := maxi(maxi(area.position.x + r - x, x - (area.end.x - 1 - r)), 0)
			var dy := maxi(maxi(area.position.y + r - y, y - (area.end.y - 1 - r)), 0)
			if dx * dx + dy * dy <= r * r and x >= 0 and y >= 0 and x < image.get_width() and y < image.get_height():
				image.set_pixel(x, y, color)


func _facade(color: Color) -> StandardMaterial3D:
	var key := "facade " + color.to_html()
	if not _materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.albedo_texture = _facade_texture
		material.roughness = 0.95
		material.emission_enabled = true
		material.emission_texture = _lit_texture
		material.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
		material.emission = Color.BLACK
		material.emission_energy_multiplier = 1.5
		material.uv1_triplanar = true
		material.uv1_world_triplanar = true
		material.uv1_scale = Vector3.ONE / 12.0
		# Kat silmeleri zemine otursun.
		material.uv1_offset = Vector3(0, fposmod(GROUND / 12.0, 1.0), 0)
		_materials[key] = material
	return _materials[key]


func _material(color: Color, glow := 0.0) -> StandardMaterial3D:
	var key := "%s %.2f" % [color.to_html(), glow]
	if not _materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.95
		if glow > 0.0:
			material.emission_enabled = true
			material.emission = color
			material.emission_energy_multiplier = glow
		_materials[key] = material
	return _materials[key]


func _box(at: Vector3, size: Vector3, material: Material, parent: Node3D = self) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	_mesh(mesh, at, parent)


func _mesh(mesh: Mesh, at: Vector3, parent: Node3D = self) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	parent.add_child(instance)
	return instance
