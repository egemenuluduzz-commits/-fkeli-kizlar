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
const SIDEWALK := 1.8
const STOP_BACK := 3.0 # durma çizgisinin kavşak kenarından uzaklığı (yaya geçidinin önü)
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
# --- Trafik ---------------------------------------------------------------------
# Her şeritte araçlar önündekini izler (IDM sürüş modeli: istenen hıza doğru hızlanır,
# öndekine yaklaşınca yavaşlar), kavşaklarda ışıkta, yaya geçidinde kırmızıda durur;
# dolmuşlar durakta bekler. Herkesin istediği hız farklıdır, böylece kuyruklar ve boşluklar oluşur.
const ACCEL := 1.6 # m/s²
const BRAKE := 3.0 # rahat fren, m/s²
const MIN_GAP := 1.8 # dururken öndekiyle arası (m)
const HEADWAY := 1.3 # takip süresi (s)
const SIGNAL_CYCLE := 32.0 # kavşak ışığı: 11 s yeşil, 3 s sarı, 2 s herkese kırmızı, sonra öbür yön
const CROSSING_CYCLE := 26.0 # yaya geçidi: arabalara 13 s kırmızı (yayalar o sırada geçer)
const CROSSING_Z := 10.0 # ara blokta, iki kavşağın ortasına yakın (kavşak geçitlerine bitişik olmasın)
const BUS_STOPS := [20.0, 50.0, -40.0] # dolmuş durakları (şerit boyunca)

var _lanes := [] # {axis: 0 z boyunca / 1 x boyunca, at: şeridin sabit koordinatı, dir: ±1, cars: [], stops: []}
var _signals := [] # {at: Vector2, offset, heads: [[kırmızı, sarı, yeşil] x boyunca, z boyunca]}
var _crossings := [] # {at: Vector2, offset, lamps: [kırmızı, sarı, yeşil]}
var _traffic_time := 0.0

# --- Yayalar ----------------------------------------------------------------------
# Kaldırımın bina tarafında yürürler (ağaç çukurları ve direkler bordür tarafındadır), yaya
# geçidine gelince arabalara kırmızı yanıyorsa ve karşıya varacak kadar süre varsa geçerler.
const Pedestrian := preload("res://scripts/pedestrian.gd")
const WALK_LINE := 4.15 # yürüme çizgisi: cadde ortasından uzaklık (kaldırım 2.8 - 4.6)
const PED_LOOKS := ["ped_a", "ped_b", "ped_c", "ped_d", "ped_e", "ped_f"]
var _walkers := [] # {node, route: [[nokta, geçiş]], leg, speed, waiting}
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
	for lane: Dictionary in _lanes:
		_drive(lane, 0.0) # İlk karede de arabalar sokakta.
	_spawn_pedestrians.call_deferred() # kil ve boya işlemlerinden sonra (kartonlar bozulmasın)


func _process(delta: float) -> void:
	_traffic_time += delta
	_update_lamps()
	for walker: Dictionary in _walkers:
		_walk(walker, delta)
	for lane: Dictionary in _lanes:
		_drive(lane, delta)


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
	# Kaldırım karo döşeli (boya karo deseni çizer), bordür açık taş
	var pavement := StandardMaterial3D.new()
	pavement.albedo_color = PAVEMENT
	pavement.set_meta("pattern", 2)
	var curb := _material(Color("aaa296"))
	var paint := _material(Color("c4bfb2"))
	var half := STREET_WIDTH / 2.0
	# Yollar tek seviyede: uzun caddeler tam boy, ara sokaklar kavşaklar arasında parça parça
	# (üst üste binen asfalt titremesin).
	for x: float in STREETS:
		_box(Vector3(x, GROUND + 0.02, 6), Vector3(STREET_WIDTH, 0.04, REACH * 2.0), asphalt)
	for z: float in CROSS_STREETS:
		for span: Vector2 in _spans(STREETS, half):
			_box(Vector3((span.x + span.y) / 2.0, GROUND + 0.02, z), Vector3(span.y - span.x, 0.04, STREET_WIDTH), asphalt)
	# Kaldırımlar ve bordürler kavşakta kesilir; köşelerde iki kaldırım birleşir.
	for x: float in STREETS:
		for span: Vector2 in _spans(CROSS_STREETS, half):
			var length := span.y - span.x
			var middle := (span.x + span.y) / 2.0
			for side: float in [-1.0, 1.0]:
				_box(Vector3(x + side * (half + SIDEWALK / 2.0), GROUND + 0.09, middle), Vector3(SIDEWALK, 0.18, length), pavement)
				_box(Vector3(x + side * (half + 0.06), GROUND + 0.11, middle), Vector3(0.14, 0.2, length), curb)
		for span: Vector2 in _spans(CROSS_STREETS, half + 3.2): # orta çizgi kavşağa ve yaya geçidine girmez
			var z := span.x + 0.8
			while z < span.y - 0.8:
				if absf(z - CROSSING_Z) > 2.2:
					_box(Vector3(x, GROUND + 0.05, z), Vector3(0.12, 0.02, 1.5), paint)
				z += 3.6
		# Ara blokta yaya geçidi ve iki yanında durma çizgisi
		_zebra(Vector3(x, 0, CROSSING_Z), true, true)
		for side: float in [-1.0, 1.0]:
			_box(Vector3(x + side * 1.4, GROUND + 0.05, CROSSING_Z - side * 1.7), Vector3(2.6, 0.02, 0.22), paint)
	for z: float in CROSS_STREETS:
		for span: Vector2 in _spans(STREETS, half):
			var length := span.y - span.x
			var middle := (span.x + span.y) / 2.0
			for side: float in [-1.0, 1.0]:
				_box(Vector3(middle, GROUND + 0.09, z + side * (half + SIDEWALK / 2.0)), Vector3(length, 0.18, SIDEWALK), pavement)
				_box(Vector3(middle, GROUND + 0.11, z + side * (half + 0.06)), Vector3(length, 0.2, 0.14), curb)
		for span: Vector2 in _spans(STREETS, half + 3.2):
			var x := span.x + 0.8
			while x < span.y - 0.8:
				_box(Vector3(x, GROUND + 0.05, z), Vector3(1.5, 0.02, 0.12), paint)
				x += 3.6
	# Her kavşağın dört kolunda yaya geçidi ve önünde durma çizgisi
	for x: float in STREETS:
		for z: float in CROSS_STREETS:
			for side: float in [-1.0, 1.0]:
				_zebra(Vector3(x, 0, z + side * (half + 1.5)), true)
				_zebra(Vector3(x + side * (half + 1.5), 0, z), false)
				# Durma çizgileri: sağ şeridin önünde
				_box(Vector3(x + side * 1.4, GROUND + 0.05, z - side * (half + STOP_BACK)), Vector3(2.6, 0.02, 0.22), paint)
				_box(Vector3(x - side * (half + STOP_BACK), GROUND + 0.05, z - side * 1.4), Vector3(0.22, 0.02, 2.6), paint)


## Kaldırımdaki ağaç: toprak çukur, etrafında alçak metal korkuluk.
func _tree_pit(at: Vector3) -> void:
	var soil := _material(Color("5a4636"))
	var metal := _material(Color("3e4a46"))
	_box(at + Vector3(0, -0.07, 0), Vector3(0.9, 0.04, 0.9), soil)
	for corner: Vector2 in [Vector2(-0.45, -0.45), Vector2(0.45, -0.45), Vector2(-0.45, 0.45), Vector2(0.45, 0.45)]:
		_box(at + Vector3(corner.x, 0.18, corner.y), Vector3(0.05, 0.36, 0.05), metal)
	for side: float in [-0.45, 0.45]: # üst ve orta küpeşte
		for y: float in [0.34, 0.16]:
			_box(at + Vector3(side, y, 0), Vector3(0.03, 0.03, 0.9), metal)
			_box(at + Vector3(0, y, side), Vector3(0.9, 0.03, 0.03), metal)
	_tree(Vector3(at.x, at.y - 0.05, at.z), _random.randf_range(0.5, 0.65))


func _bin(at: Vector3) -> void:
	var green := _material(Color("4f6f5a"))
	_box(at + Vector3(0, 0.38, 0), Vector3(0.36, 0.7, 0.36), green)
	_box(at + Vector3(0, 0.76, 0), Vector3(0.4, 0.06, 0.4), _material(Color("3a3a42")))


## Ağaç ve direkler kavşakların ve yaya geçidinin önüne dikilmez.
func _clear_of_crossings(z: float) -> bool:
	if absf(z - CROSSING_Z) < 2.0:
		return false
	for c: float in CROSS_STREETS:
		if absf(z - c) < STREET_WIDTH / 2.0 + SIDEWALK + 1.2:
			return false
	return true


## Yaya geçidi şeritleri; geçidin iki ucunda kaldırımda birer çift kısa direk (baba).
## along_z: geçit z boyunca uzanan caddenin üstünde mi.
func _zebra(center: Vector3, along_z: bool, bollards := false) -> void:
	var paint := _material(Color("c4bfb2"))
	if bollards:
		var metal := _material(Color("3e4a46"))
		for side: float in [-1.0, 1.0]:
			for end: float in [-1.25, 1.25]:
				var spot := Vector3(center.x + side * (STREET_WIDTH / 2.0 + 0.3), GROUND + 0.4, center.z + end) if along_z \
					else Vector3(center.x + end, GROUND + 0.4, center.z + side * (STREET_WIDTH / 2.0 + 0.3))
				_box(spot, Vector3(0.12, 0.45, 0.12), metal)
	for i in 7:
		var offset := -2.1 + i * 0.7
		if along_z:
			_box(Vector3(center.x + offset, GROUND + 0.055, center.z), Vector3(0.4, 0.02, 2.0), paint)
		else:
			_box(Vector3(center.x, GROUND + 0.055, center.z + offset), Vector3(2.0, 0.02, 0.4), paint)


## [-REACH, REACH] aralığından kavşak yollarını (merkez ± cut) çıkarır.
func _spans(cuts: Array, cut: float) -> Array[Vector2]:
	var spans: Array[Vector2] = []
	var start := -REACH
	var sorted := cuts.duplicate()
	sorted.sort()
	for c: float in sorted:
		if c - cut > start:
			spans.append(Vector2(start, c - cut))
		start = c + cut
	spans.append(Vector2(start, REACH + 8.0))
	return spans

## Sokaklar arasındaki adaları apartmanlarla doldurur.
func _blocks() -> void:
	var z_bands := [Vector2(-60, -18.8), Vector2(-9.2, 29.2), Vector2(38.8, 66)]
	# Karşı kaldırımdaki sıra sokağa yakındır: balkondan dükkânlar ve evler görünür.
	var x_bands := [Vector2(-40, -27), Vector2(-21, -10.2), Vector2(-0.6, 15.1), Vector2(24.8, 35.6), Vector2(42, 55)]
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
	# Şeritler (sağdan akış): z boyunca uzanan sokaklar ve x boyunca uzanan ara sokaklar
	for xi in STREETS.size():
		for direction: float in [1.0, -1.0]:
			_add_lane(0, xi, STREETS[xi] - direction * 1.25, direction, 4)
	for zi in CROSS_STREETS.size():
		for direction: float in [1.0, -1.0]:
			_add_lane(1, zi, CROSS_STREETS[zi] + direction * 1.25, direction, 3)
	_add_signals()
	for x: float in STREETS:
		# Kaldırım: seyrek ağaç ve sokak lambası (dükkânlar kapanmasın)
		for i in range(-5, 6):
			for side: float in [-1.0, 1.0]:
				var tree_z := i * 13.0 + (2.0 if side > 0.0 else 8.0)
				if _clear_of_crossings(tree_z):
					_tree_pit(Vector3(x + side * (STREET_WIDTH / 2.0 + 0.6), GROUND + 0.18, tree_z))
				# Çöp kutusu, bordür tarafında
				var bin_z := i * 13.0 + (5.5 if side > 0.0 else 11.5)
				if _clear_of_crossings(bin_z):
					_bin(Vector3(x + side * (STREET_WIDTH / 2.0 + 0.45), GROUND + 0.18, bin_z))
			var post := Vector3(x - 3.2, GROUND, i * 13.0 + 1.0)
			if not _clear_of_crossings(post.z):
				continue
			_box(post + Vector3(0, 2.1, 0), Vector3(0.1, 4.2, 0.1), _material(Color("55555c")))
			_box(post + Vector3(0.45, 4.2, 0), Vector3(1.0, 0.07, 0.07), _material(Color("55555c")))
			_box(post + Vector3(0.85, 4.12, 0), Vector3(0.32, 0.1, 0.22), _material(Color("ffd08a"), 2.0))
			_flat(Vector3(post.x + 1.0, GROUND + 0.22, post.z), Vector2(3.4, 3.4), _pool_material)


## Şerit ve üstündeki araçlar. axis 0: z boyunca (sabit x = at), axis 1: x boyunca (sabit z = at).
## street: bu şeridin caddesinin sırası (STREETS ya da CROSS_STREETS içinde).
func _add_lane(axis: int, street: int, at: float, direction: float, count: int) -> void:
	var lane := {"axis": axis, "at": at, "dir": direction, "cars": [], "stops": []}
	# Durma çizgileri: kavşaklar ve (z boyunca sokaklarda) yaya geçidi
	var crossings: Array = CROSS_STREETS if axis == 0 else STREETS
	for i in crossings.size():
		# Kavşağın kimliği iki yön için aynı: ışıklar birbirine göre ayarlı olsun.
		var junction := street * 10 + i if axis == 0 else i * 10 + street
		lane.stops.append({"pos": crossings[i] - direction * (STREET_WIDTH / 2.0 + STOP_BACK), "kind": "signal", "id": junction,
			"exit": STREET_WIDTH + STOP_BACK * 2.0})
	if axis == 0:
		lane.stops.append({"pos": CROSSING_Z - direction * 1.6, "kind": "crossing", "id": street,
			"exit": 3.2})
	for k in count:
		var roll := _random.randf()
		var kind := "taksi" if roll < 0.22 else ("dolmus" if roll < 0.36 else "araba")
		var desired: float = {"araba": _random.randf_range(6.0, 9.5), "taksi": _random.randf_range(8.5, 11.0),
			"dolmus": _random.randf_range(5.0, 7.0)}[kind]
		var s := -REACH + (k + 0.5) * REACH * 2.0 / count + _random.randf_range(-4.0, 4.0)
		var heading := (0.0 if direction > 0.0 else PI) if axis == 0 else (PI / 2.0 if direction > 0.0 else -PI / 2.0)
		var node := _car(Vector3.ZERO, kind, CAR_COLORS[_random.randi() % CAR_COLORS.size()], heading)
		var brake: StandardMaterial3D = node.get_meta("brake")
		lane.cars.append({"node": node, "s": s, "v": desired * 0.6, "v0": desired, "kind": kind, "pitch": 0.0,
			"dwell": 0.0, "served": -1, "brake": brake, "yaw": heading})
	_lanes.append(lane)


## Bir şeritteki araçları bir adım ilerletir.
func _drive(lane: Dictionary, delta: float) -> void:
	var direction: float = lane.dir
	var cars: Array = lane.cars
	cars.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.s * direction < b.s * direction)
	var count := cars.size()
	for i in count:
		var car: Dictionary = cars[i]
		var progress: float = car.s * direction
		var leader: Dictionary = cars[(i + 1) % count]
		var ahead: float = leader.s * direction + (REACH * 2.0 if i == count - 1 else 0.0)
		var gap := ahead - progress - (5.0 if leader.kind == "dolmus" else 3.9)
		var closing: float = car.v - leader.v
		for stop: Dictionary in lane.stops:
			var distance := fposmod(stop.pos * direction - progress, REACH * 2.0)
			if distance > 40.0:
				continue
			var state := _stop_state(stop, lane.axis)
			# Sarıda: duramayacak kadar yakınsa geçer.
			# Sarıda yalnızca duramayacak kadar yakın ve hızlıysa geçer; ağır gelen durur.
			var halt: bool = state == 2 or (state == 1 and (distance > car.v * car.v / (2.0 * BRAKE) + 1.5 or car.v < 4.0))
			# Kavşağın içinde kalmamak için: karşı tarafta yer yoksa yeşilde de girmez.
			var room: float = ahead - progress - distance - stop.exit
			if not halt and distance > 0.5 and room < 5.5 and leader.v < 3.0 and count > 1:
				halt = true
			if halt and distance - 1.0 + MIN_GAP * 0.5 < gap:
				gap = distance - 1.0 + MIN_GAP * 0.5
				closing = car.v
		if car.kind == "dolmus":
			for stop_index in BUS_STOPS.size():
				var distance := fposmod(BUS_STOPS[stop_index] * direction - progress, REACH * 2.0)
				if car.served == stop_index:
					if distance < 60.0 and distance > 20.0:
						car.served = -1 # durağı epey geçti
					continue
				if distance < 25.0:
					if distance < 0.8 and car.v < 0.4:
						car.dwell = _random.randf_range(3.0, 6.0)
						car.served = stop_index
					# IDM durunca öndekine MIN_GAP bırakır; durağa kadar gelsin diye o pay eklenir.
					elif distance - 0.3 + MIN_GAP < gap:
						gap = distance - 0.3 + MIN_GAP
						closing = car.v
			if car.dwell > 0.0:
				car.dwell -= delta
				gap = 0.01
				closing = car.v
		# IDM: istenen hıza doğru hızlan, gereken mesafeye göre fren yap
		var v: float = car.v
		var wanted := MIN_GAP + v * HEADWAY + v * closing / (2.0 * sqrt(ACCEL * BRAKE))
		var acceleration := ACCEL * (1.0 - pow(v / car.v0, 4.0) - pow(maxf(wanted, 0.0) / maxf(gap, 0.05), 2.0))
		acceleration = clampf(acceleration, -8.0, ACCEL)
		car.v = maxf(0.0, v + acceleration * delta)
		car.s = wrapf(car.s + direction * car.v * delta, -REACH, REACH)
		var node: Node3D = car.node
		node.position = Vector3(lane.at, GROUND + 0.05, car.s) if lane.axis == 0 \
			else Vector3(car.s, GROUND + 0.05, lane.at)
		# Fren yaparken burun hafifçe iner, hızlanırken kalkar; fren lambaları yanar.
		car.pitch = lerpf(car.pitch, clampf(-acceleration * 0.012, -0.03, 0.06), 1.0 - exp(-6.0 * delta))
		node.rotation = Vector3(car.pitch, car.yaw, 0.0)
		var braking: bool = acceleration < -0.5 or car.v < 0.3
		car.brake.emission_energy_multiplier = 3.2 if braking else 0.7


## Arabalara yanan kırmızının başlayalı kaç saniye olduğu ve bitmesine kaç saniye kaldığı.
## Kırmızı değilse [-1, 0].
func _red_window(stop: Dictionary, axis: int) -> Vector2:
	if stop.kind == "crossing":
		var t := fposmod(_traffic_time + stop.id * 7.0, CROSSING_CYCLE)
		return Vector2(t - 13.0, CROSSING_CYCLE - t) if t >= 13.0 else Vector2(-1, 0)
	var t := fposmod(_traffic_time + stop.id * 9.0, SIGNAL_CYCLE)
	if axis == 1:
		t = fposmod(t - 16.0, SIGNAL_CYCLE)
	return Vector2(t - 14.0, SIGNAL_CYCLE - t) if t >= 14.0 else Vector2(-1, 0)


## Her caddede iki yaya döngüsü: ara blok geçidinden karşıya, kaldırım boyunca kavşağa,
## kavşağın geçidinden geri, kaldırım boyunca başa. Bir kaldırımda herkes aynı yöne yürür.
func _spawn_pedestrians() -> void:
	var half := STREET_WIDTH / 2.0
	var look := 0
	for xi in STREETS.size():
		var x: float = STREETS[xi]
		var mid := {"kind": "crossing", "id": xi, "axis": 0}
		var south := CROSS_STREETS[0] + half + 1.5
		var north := CROSS_STREETS[1] - half - 1.5
		# İki döngü geçidin iki yarısını kullanır: karşılıklı geçerken birbirinin içinden geçmesinler.
		var za := CROSSING_Z - 0.45
		var zb := CROSSING_Z + 0.45
		var routes := [
			[[Vector2(x + WALK_LINE, za), mid], [Vector2(x + WALK_LINE, south), null],
				[Vector2(x - WALK_LINE, south), {"kind": "signal", "id": xi * 10 + 0, "axis": 0}],
				[Vector2(x - WALK_LINE, za), null]],
			[[Vector2(x - WALK_LINE, zb), mid], [Vector2(x - WALK_LINE, north), null],
				[Vector2(x + WALK_LINE, north), {"kind": "signal", "id": xi * 10 + 1, "axis": 0}],
				[Vector2(x + WALK_LINE, zb), null]],
		]
		for route: Array in routes:
			for k in 3:
				var leg: int = [1, 3, 1][k]
				var from: Vector2 = route[leg - 1][0]
				var to: Vector2 = route[leg][0]
				var node: Node3D = Pedestrian.new()
				node.folder = PED_LOOKS[look % PED_LOOKS.size()]
				look += 1
				add_child(node)
				var walker := {"node": node, "route": route, "leg": leg, "street": x,
					"at": from.lerp(to, [0.15, 0.4, 0.75][k]), "speed": _random.randf_range(1.0, 1.4), "crossing": false}
				_walkers.append(walker)
				_place_walker(walker)


func _walk(walker: Dictionary, delta: float) -> void:
	var leg: Array = walker.route[walker.leg]
	var target: Vector2 = leg[0]
	var at: Vector2 = walker.at
	var node: Node3D = walker.node
	var heading := (target - at).normalized()
	# Geçitte: arabalara kırmızı yanalı biraz olduysa ve karşıya yetecek süre varsa yürür.
	if leg[1] != null and not walker.crossing:
		var window := _red_window(leg[1], leg[1].axis)
		if window.x >= 1.5 and window.y >= at.distance_to(target) / walker.speed + 1.0:
			walker.crossing = true
		else:
			node.walking = false
			node.facing = atan2(heading.x, heading.y)
			return
	# Öndekine çarpmasın: aynı yönde hemen önünde biri varsa bekler (kaldırımda ve geçitte).
	var side := Vector2(-heading.y, heading.x)
	for other: Dictionary in _walkers:
		if other.node != node:
			var gap: Vector2 = other.at - at
			var along := gap.dot(heading)
			if along > 0.0 and along < 0.9 and absf(gap.dot(side)) < 0.4:
				node.walking = false
				return
	# Karşıya geçerken biraz hızlanır.
	var step: float = walker.speed * delta * (1.25 if walker.crossing else 1.0)
	if at.distance_to(target) <= step:
		walker.at = target
		walker.leg = (walker.leg + 1) % walker.route.size()
		walker.crossing = false
	else:
		walker.at = at + heading * step
	node.walking = true
	node.facing = atan2(heading.x, heading.y)
	_place_walker(walker)


func _place_walker(walker: Dictionary) -> void:
	var at: Vector2 = walker.at
	var on_road: bool = absf(at.x - walker.street) < STREET_WIDTH / 2.0 + 0.05
	walker.node.position = Vector3(at.x, GROUND + (0.04 if on_road else 0.18), at.y)


## 0 yeşil, 1 sarı, 2 kırmızı (bu şeridin arabaları için).
func _stop_state(stop: Dictionary, axis: int) -> int:
	if stop.kind == "crossing":
		var t := fposmod(_traffic_time + stop.id * 7.0, CROSSING_CYCLE)
		return 2 if t >= 13.0 else (1 if t >= 11.0 else 0)
	var t := fposmod(_traffic_time + stop.id * 9.0, SIGNAL_CYCLE)
	if axis == 1:
		t = fposmod(t - 16.0, SIGNAL_CYCLE)
	return 0 if t < 11.0 else (1 if t < 14.0 else 2)


## Kavşaklarda iki ışık (biri her yön için), yaya geçidinde birer ışık.
func _add_signals() -> void:
	for xi in STREETS.size():
		for zi in CROSS_STREETS.size():
			var corner := Vector2(STREETS[xi], CROSS_STREETS[zi])
			var heads := []
			for axis in 2:
				var at := corner + (Vector2(STREET_WIDTH / 2.0 + 0.5, -STREET_WIDTH / 2.0 - 0.5) if axis == 0 \
					else Vector2(-STREET_WIDTH / 2.0 - 0.5, STREET_WIDTH / 2.0 + 0.5))
				heads.append(_signal_head(at))
			_signals.append({"id": xi * 10 + zi, "heads": heads})
	for x: float in STREETS:
		_crossings.append({"id": STREETS.find(x), "lamps": _signal_head(Vector2(x + STREET_WIDTH / 2.0 + 0.5, CROSSING_Z + 1.6))})


## Direkte üç lambalı ışık; lambaların malzemesi kil boyasından geçmez, parlaklığı değişir.
func _signal_head(at: Vector2) -> Array:
	var dark := _material(Color("3a3a42"))
	_box(Vector3(at.x, GROUND + 1.6, at.y), Vector3(0.12, 3.2, 0.12), dark)
	_box(Vector3(at.x, GROUND + 3.0, at.y), Vector3(0.3, 0.82, 0.26), dark)
	var lamps := []
	for i in 3:
		var lamp := StandardMaterial3D.new()
		lamp.albedo_color = [Color("ff4a3a"), Color("ffc23a"), Color("4adf7a")][i]
		lamp.emission_enabled = true
		lamp.emission = lamp.albedo_color
		lamp.set_meta("keep", true)
		var ball := SphereMesh.new()
		ball.radius = 0.09
		ball.height = 0.18
		ball.material = lamp
		var mesh := _mesh(ball, Vector3(at.x, GROUND + 3.24 - i * 0.24, at.y + 0.14))
		mesh.set_meta("clay", true)
		lamps.append(lamp)
	return lamps


func _update_lamps() -> void:
	for signal_info: Dictionary in _signals:
		for axis in 2:
			_light_up(signal_info.heads[axis], _stop_state({"kind": "signal", "id": signal_info.id}, axis))
	for crossing: Dictionary in _crossings:
		_light_up(crossing.lamps, _stop_state({"kind": "crossing", "id": crossing.id}, 0))


func _light_up(lamps: Array, state: int) -> void:
	for i in 3:
		var on := (i == 0 and state == 2) or (i == 1 and state == 1) or (i == 2 and state == 0)
		lamps[i].emission_energy_multiplier = 2.6 if on else 0.05
		lamps[i].albedo_color.a = 1.0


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
	# Fren lambaları her arabada ayrı malzeme: frende parlar (kil boyasından geçmez).
	var brake := StandardMaterial3D.new()
	brake.albedo_color = Color("ff5a4a")
	brake.emission_enabled = true
	brake.emission = Color("ff3a2a")
	brake.emission_energy_multiplier = 0.7
	brake.set_meta("keep", true)
	car.set_meta("brake", brake)
	for x: float in [-0.46, 0.46]:
		_ball(Vector3(x, 0.66, long / 2.0 - 0.02), 0.14, _material(Color("fff0b8"), 2.0), car)
		_ball(Vector3(x, 0.66, -long / 2.0 + 0.03), 0.1, brake, car)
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
