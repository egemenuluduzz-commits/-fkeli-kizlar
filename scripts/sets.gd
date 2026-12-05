extends Node3D
## Açılış sahnesinin dekorları, evden uzakta ayrı "setler" olarak kurulur:
## - Kafe: Demet'in barista olarak çalıştığı küçük kafe
## - Sokak: iki barın arasındaki apartman girişi, canlı öğrenci sokağı
## - Lobi: apartmanın giriş katı ve asansör
## Ev ile aynı kil tarzı (clay.gd ve painter.gd bu düğümü de işler). Kamera her sette
## evdekiyle aynı açıdan bakar; yalnızca yer değiştirir.

const Fonts := preload("res://scripts/fonts.gd")

const CAFE := Vector3(400, 0, 0)
const STREET := Vector3(500, 0, 0)
const LOBBY := Vector3(600, 0, 0)

# Hareket eden ya da açılış sahnesinin değiştirdiği parçalar
var cafe_window: StandardMaterial3D # pencere camı: öğleden akşama renk değiştirir
var cafe_lamps: Array[OmniLight3D] = []
var cafe_bulbs: StandardMaterial3D
var cafe_cup: Node3D # tezgâhtaki kahve
var cafe_cloth: Node3D # masa bezi
var cafe_glass: Node3D # parlatılan bardak
var steam_spot := Vector3.ZERO # espresso makinesinin buhar çıkan yeri
var street_door: Node3D
var lobby_doors: Array[Node3D] = []
var lobby_floor: Label3D
var signs: Array[Label3D] = [] # bar tabelaları (başlık ekranında gizlenir)

var _materials := {}


func _ready() -> void:
	_cafe()
	_street()
	_lobby()


# --- Kafe ---------------------------------------------------------------------

func _cafe() -> void:
	var root := _group("Cafe", CAFE)
	var wall := Color("f1e1c9")
	var trim := Color("c9a27a")
	var sage := Color("93b59a")
	var wood := Color("b07a52")
	# Zemin: sıcak ahşap tahtalar
	var floor_material := _material(Color("b98a5e"))
	floor_material.set_meta("pattern", 1)
	_box(root, Vector3(4, -0.06, 3.1), Vector3(8.4, 0.12, 6.6), floor_material)
	_surroundings(root, Vector2(4, 3), -0.2)
	# Duvarlar: arka, sol, sağ (kapılı) yüksek; ön duvar alçak, içerisi görünsün
	_box(root, Vector3(4, 2.1, -0.05), Vector3(8.4, 4.2, 0.18), _material(wall))
	_box(root, Vector3(-0.05, 2.1, 3.1), Vector3(0.18, 4.2, 6.6), _material(wall))
	_box(root, Vector3(8.15, 2.1, 1.7), Vector3(0.18, 4.2, 3.6), _material(wall))
	_box(root, Vector3(8.15, 2.1, 5.95), Vector3(0.18, 4.2, 0.9), _material(wall))
	_box(root, Vector3(8.15, 3.1, 4.5), Vector3(0.18, 2.2, 2.0), _material(wall))
	_box(root, Vector3(4, 2.45, 0.06), Vector3(8.2, 0.1, 0.06), _material(trim)) # duvar silmesi
	_box(root, Vector3(4, 0.18, 6.35), Vector3(8.4, 0.36, 0.16), _material(trim))
	# Süpürgelik ve duvarın alt yarısı adaçayı yeşili
	_box(root, Vector3(4, 0.45, 0.06), Vector3(8.2, 0.9, 0.04), _material(sage))
	# Arka duvarda büyük pencere: camın rengi saatle değişir
	cafe_window = StandardMaterial3D.new()
	cafe_window.albedo_color = Color("ffe6a8")
	cafe_window.emission_enabled = true
	cafe_window.emission = Color("ffd98a")
	cafe_window.emission_energy_multiplier = 1.2
	cafe_window.set_meta("keep", true)
	for x: float in [5.3, 7.0]:
		_box(root, Vector3(x, 1.45, 0.05), Vector3(1.5, 1.4, 0.05), cafe_window)
		_box(root, Vector3(x, 1.45, 0.1), Vector3(1.62, 1.52, 0.04), _material(trim))
		_box(root, Vector3(x, 1.45, 0.11), Vector3(0.06, 1.4, 0.05), _material(trim))
		_box(root, Vector3(x, 0.72, 0.18), Vector3(1.6, 0.06, 0.2), _material(trim)) # pencere önü
	# Kapı boşluğunun kasası
	for z: float in [3.55, 5.45]:
		_box(root, Vector3(8.15, 1.0, z), Vector3(0.24, 2.0, 0.1), _material(trim))

	# Arka tezgâh (duvar dibinde): espresso makinesi, değirmen, lavabo, raflar
	_box(root, Vector3(2.4, 0.46, 0.33), Vector3(4.2, 0.92, 0.5), _material(sage))
	_box(root, Vector3(2.4, 0.95, 0.33), Vector3(4.3, 0.06, 0.56), _material(Color("e9e2d6")))
	var steel := _material(Color("c9ccd2"))
	var machine := Vector3(1.3, 0.98, 0.35)
	_box(root, machine + Vector3(0, 0.26, 0), Vector3(0.78, 0.52, 0.42), _material(Color("d0675a")))
	_box(root, machine + Vector3(0, 0.55, 0), Vector3(0.82, 0.06, 0.46), steel)
	for x: float in [-0.18, 0.18]:
		_box(root, machine + Vector3(x, 0.2, 0.23), Vector3(0.1, 0.06, 0.12), steel) # demlik kolları
	steam_spot = CAFE + machine + Vector3(0, 0.15, 0.3)
	_box(root, Vector3(2.2, 1.2, 0.3), Vector3(0.22, 0.5, 0.22), _material(Color("3a3236"))) # değirmen
	_box(root, Vector3(2.2, 1.5, 0.3), Vector3(0.2, 0.14, 0.2), _material(Color("7a5236")))
	_box(root, Vector3(3.7, 0.97, 0.33), Vector3(0.6, 0.04, 0.4), steel) # lavabo
	_cylinder(root, Vector3(3.55, 1.12, 0.22), 0.025, 0.25, steel) # musluk
	for y: float in [1.55, 1.95]: # duvar rafları: kavanozlar ve fincanlar
		_box(root, Vector3(2.4, y, 0.12), Vector3(3.6, 0.05, 0.24), _material(wood))
		for i in 8:
			var jar := Color.from_hsv(fmod(0.05 + i * 0.13, 1.0), 0.35, 0.85)
			_cylinder(root, Vector3(0.9 + i * 0.42, y + 0.1, 0.13), 0.06, 0.16, _material(jar))
	# Kara tahta menü
	_box(root, Vector3(1.6, 1.85, 0.08), Vector3(1.4, 0.8, 0.05), _material(Color("3e4a44")))
	for i in 4:
		_box(root, Vector3(1.35 + (i % 2) * 0.1, 2.05 - i * 0.14, 0.11), Vector3(0.7 - (i % 2) * 0.25, 0.03, 0.01),
			_material(Color("e8e2d2")))

	# Ön tezgâh (müşteri tarafı), sağında geçiş boşluğu
	_box(root, Vector3(2.5, 0.5, 1.95), Vector3(4.2, 1.0, 0.55), _material(wood))
	_box(root, Vector3(2.5, 1.02, 1.95), Vector3(4.34, 0.06, 0.66), _material(Color("ece4d6")))
	# Pasta vitrini
	var cakes := Vector3(0.95, 1.05, 1.95)
	_box(root, cakes + Vector3(0, 0.02, 0), Vector3(0.9, 0.04, 0.5), _material(Color("e8dcc8")))
	for i in 3:
		var cake: Color = [Color("f2b6c4"), Color("f6e0a4"), Color("c9a07a")][i]
		_cylinder(root, cakes + Vector3(-0.28 + i * 0.28, 0.1, 0), 0.11, 0.14, _material(cake))
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.85, 0.95, 1.0, 0.25)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_box(root, cakes + Vector3(0, 0.2, 0), Vector3(0.94, 0.36, 0.54), glass)
	# Kasa ve fincan yığını
	_box(root, Vector3(3.9, 1.15, 1.9), Vector3(0.4, 0.22, 0.3), _material(Color("4a4650")))
	for i in 4:
		_cylinder(root, Vector3(3.3, 1.08 + i * 0.07, 1.85), 0.07, 0.07, _material(Color("f4efe6")))

	# Hareketli küçük parçalar: kahve fincanı, bez, bardak
	cafe_cup = _prop(root, Vector3(2.6, 1.05, 1.9))
	_cylinder(cafe_cup, Vector3(0, 0.06, 0), 0.07, 0.12, _material(Color("f4efe6")))
	_cylinder(cafe_cup, Vector3(0, 0.115, 0), 0.06, 0.01, _material(Color("7a4a2e")))
	_cylinder(cafe_cup, Vector3(0, 0.005, 0), 0.11, 0.01, _material(Color("f4efe6")))
	cafe_cup.visible = false
	cafe_cloth = _prop(root, Vector3(5.6, 0.77, 3.6))
	_box(cafe_cloth, Vector3.ZERO, Vector3(0.22, 0.03, 0.16), _material(Color("7ab0c4")))
	cafe_cloth.visible = false
	cafe_glass = _prop(root, Vector3(3.75, 1.0, 0.36))
	_cylinder(cafe_glass, Vector3(0, 0.09, 0), 0.06, 0.18, _material(Color("d8eef4")))

	# Masalar ve sandalyeler
	for spot: Vector2 in [Vector2(5.6, 3.6), Vector2(7.1, 2.4), Vector2(6.9, 5.1), Vector2(4.6, 5.0)]:
		_cylinder(root, Vector3(spot.x, 0.74, spot.y), 0.42, 0.05, _material(Color("ece4d6")))
		_cylinder(root, Vector3(spot.x, 0.37, spot.y), 0.05, 0.72, _material(Color("5a4a44")))
		_cylinder(root, Vector3(spot.x, 0.02, spot.y), 0.22, 0.04, _material(Color("5a4a44")))
		for side: float in [-1.0, 1.0]:
			var chair := Vector3(spot.x + side * 0.62, 0, spot.y)
			_box(root, chair + Vector3(0, 0.45, 0), Vector3(0.38, 0.06, 0.38), _material(Color("d99a6c")))
			_box(root, chair + Vector3(side * 0.17, 0.72, 0), Vector3(0.05, 0.52, 0.36), _material(Color("d99a6c")))
			for leg: Vector2 in [Vector2(-0.15, -0.15), Vector2(0.15, -0.15), Vector2(-0.15, 0.15), Vector2(0.15, 0.15)]:
				_box(root, chair + Vector3(leg.x, 0.22, leg.y), Vector3(0.04, 0.44, 0.04), _material(Color("8a5a3e")))
		_cylinder(root, Vector3(spot.x + 0.1, 0.8, spot.y - 0.05), 0.05, 0.08, _material(Color("f4efe6")))
	# Bitkiler
	for spot: Vector2 in [Vector2(0.4, 5.9), Vector2(7.7, 0.45), Vector2(4.4, 0.45)]:
		_cylinder(root, Vector3(spot.x, 0.22, spot.y), 0.2, 0.44, _material(Color("c97a5a")))
		for leaf: Vector3 in [Vector3(0, 0.62, 0), Vector3(0.12, 0.78, 0.05), Vector3(-0.1, 0.85, -0.04)]:
			_sphere(root, Vector3(spot.x, 0, spot.y) + leaf, 0.2, _material(Color("6a9a5e")))
	# Sarkıt lambalar: akşam olunca yanar
	cafe_bulbs = StandardMaterial3D.new()
	cafe_bulbs.albedo_color = Color("ffe0a8")
	cafe_bulbs.emission_enabled = true
	cafe_bulbs.emission = Color("ffc070")
	cafe_bulbs.emission_energy_multiplier = 0.2
	cafe_bulbs.set_meta("keep", true)
	for x: float in [1.0, 2.5, 4.0]:
		_box(root, Vector3(x, 2.2, 1.95), Vector3(0.02, 0.5, 0.02), _material(Color("3a3236")))
		var shade := _sphere(root, Vector3(x, 1.92, 1.95), 0.13, cafe_bulbs)
		shade.set_meta("clay", true)
		var light := _light(root, Vector3(x, 1.75, 1.95), 0.2, 3.6)
		cafe_lamps.append(light)
	_light(root, Vector3(6.2, 2.0, 3.6), 0.25, 5.0)
	cafe_lamps.append(root.get_child(root.get_child_count() - 1))
	# Kapının üstünde kafenin adı
	var sign := _label(root, "kahve", Vector3(4.0, 2.25, 0.12), 0.012, Color("fbe7ae"))
	sign.outline_size = 10


# --- Sokak ---------------------------------------------------------------------

func _street() -> void:
	var root := _group("Street", STREET)
	_surroundings(root, Vector2(0, 4), -4.0, 12.0)
	# Karşı kaldırım ve önünde alçak bahçe duvarı
	_box(root, Vector3(0, -0.06, 9.9), Vector3(40, 0.16, 2.2), _material(Color("a99d92")))
	_box(root, Vector3(0, 0.35, 11.0), Vector3(40, 0.7, 0.3), _material(Color("b8a894")))
	for x: float in [-15.0, -7.0, 3.0, 13.0]:
		for leaf: Vector3 in [Vector3(0, 0.9, 0), Vector3(0.4, 0.8, 0.1), Vector3(-0.35, 0.85, -0.05)]:
			_sphere(root, Vector3(x, 0, 11.2) + leaf, 0.45, _material(Color("6f9a62")))
	# Kaldırım (yürünen), yol ve karşı kaldırım
	var pavement := _material(Color("a99d92"))
	pavement.set_meta("pattern", 2)
	_box(root, Vector3(0, -0.08, 1.5), Vector3(40, 0.16, 3.2), pavement)
	_box(root, Vector3(0, 0.02, 3.15), Vector3(40, 0.2, 0.16), _material(Color("c4bab0")))
	_box(root, Vector3(0, -0.12, 6.0), Vector3(40, 0.08, 5.6), _material(Color("57535e")))
	for x in range(-19, 20, 3):
		_box(root, Vector3(x, -0.07, 6.0), Vector3(1.4, 0.01, 0.12), _material(Color("c8c2b6")))

	# Cepheler: solda Bar 1, ortada apartman girişi, sağda Bar 2, uçlarda başka dükkânlar
	var buildings := [
		[-16.5, -9.2, Color("b9a3c4"), "shop"],
		[-9.2, -2.2, Color("d98f7a"), "bar"],
		[-2.2, -0.6, Color("e3d4bc"), "entrance"],
		[-0.6, 6.4, Color("7fa3a8"), "bar"],
		[6.4, 13.0, Color("d8c08a"), "shop"],
		[13.0, 19.0, Color("c4a9a0"), "shop"],
	]
	for building: Array in buildings:
		var left: float = building[0]
		var right: float = building[1]
		var width := right - left
		var center := (left + right) / 2.0
		var color: Color = building[2]
		_box(root, Vector3(center, 4.8, -0.6), Vector3(width - 0.04, 9.6, 1.2), _material(color))
		_box(root, Vector3(center, 6.85, -0.02), Vector3(width + 0.1, 0.14, 0.12), _material(color.darkened(0.2)))
		_box(root, Vector3(center, 9.65, -0.5), Vector3(width + 0.1, 0.18, 1.4), _material(color.darkened(0.25)))
		var upper := maxi(1, int(width / 1.6))
		for i in upper:
			var x := left + (i + 0.5) * width / upper
			var lit := (int(x * 5.0 + 3.0) % 4) != 0
			_box(root, Vector3(x, 7.9, 0.02), Vector3(0.7, 1.0, 0.04),
				_material(Color("ffd68a") if lit else Color("4a4660"), 1.3 if lit else 0.0))
		# Üst kat pencereleri: bazıları yanık
		var count := maxi(1, int(width / 1.6))
		for i in count:
			var x := left + (i + 0.5) * width / count
			var lit := (int(x * 7.0) % 3) != 0
			var pane := _material(Color("ffd68a") if lit else Color("4a4660"), 1.4 if lit else 0.0)
			_box(root, Vector3(x, 4.6, 0.02), Vector3(0.7, 1.0, 0.04), pane)
			_box(root, Vector3(x, 4.05, 0.08), Vector3(0.86, 0.08, 0.14), _material(color.lightened(0.3)))
		match building[3]:
			"bar":
				_bar(root, left, right, color)
			"shop":
				_box(root, Vector3(center, 1.3, 0.02), Vector3(width - 1.2, 1.6, 0.04), _material(Color("6a6478"), 0.3))
				_awning(root, center, width - 0.8, color.darkened(0.15), Color("efe6d6"))
			"entrance":
				_entrance(root, center)

	# Sokak lambaları ve iki bar arasında ışık zinciri
	for x: float in [-12.0, -4.0, 4.0, 12.0]:
		_cylinder(root, Vector3(x, 1.6, 3.0), 0.06, 3.2, _material(Color("3e3a44")))
		_box(root, Vector3(x, 3.2, 2.75), Vector3(0.08, 0.08, 0.5), _material(Color("3e3a44")))
		var bulb := _sphere(root, Vector3(x, 3.1, 2.55), 0.13, _material(Color("ffe2a8"), 3.0))
		bulb.set_meta("clay", true)
		_light(root, Vector3(x, 2.9, 2.5), 0.9, 6.0)
	var bulbs := [Color("ffd36a"), Color("ff9ab0"), Color("9ad6ff"), Color("b8f0a0")]
	for i in 44:
		var x := -9.0 + i * 0.35
		var sag := 0.45 * sin(fmod(x + 9.0, 3.85) / 3.85 * PI)
		var dot := _sphere(root, Vector3(x, 3.5 - sag, 0.9), 0.05, _material(bulbs[i % 4], 2.0))
		dot.set_meta("clay", true)
	# Ağaçlar (saksıda)
	for x: float in [-14.0, 8.5, 16.0]:
		_cylinder(root, Vector3(x, 0.3, 2.6), 0.32, 0.6, _material(Color("8a7a6e")))
		_cylinder(root, Vector3(x, 1.1, 2.6), 0.06, 1.2, _material(Color("6a4a36")))
		for leaf: Vector3 in [Vector3(0, 2.0, 0), Vector3(0.35, 1.8, 0.1), Vector3(-0.3, 1.85, -0.05)]:
			_sphere(root, Vector3(x, 0, 2.6) + leaf, 0.5, _material(Color("6f9a62")))
	# Yolda park etmiş iki araba (yuvarlak, kil)
	for car: Array in [[-6.0, Color("8fb0c4")], [9.5, Color("d9a08a")]]:
		var at := Vector3(car[0], 0, 4.6)
		_box(root, at + Vector3(0, 0.45, 0), Vector3(3.4, 0.55, 1.5), _material(car[1]))
		_box(root, at + Vector3(-0.2, 0.92, 0), Vector3(1.9, 0.45, 1.36), _material(car[1].lightened(0.15)))
		for side: float in [-1.0, 1.0]:
			for end: float in [-1.0, 1.0]:
				_cylinder(root, at + Vector3(end * 1.05, 0.22, side * 0.72), 0.22, 0.16, _material(Color("2e2c34")), true)


func _bar(root: Node3D, left: float, right: float, color: Color) -> void:
	var center := (left + right) / 2.0
	var width := right - left
	# Büyük sıcak camekân ve kapı
	_box(root, Vector3(center - 0.6, 1.35, 0.03), Vector3(width - 2.6, 1.9, 0.05), _material(Color("ffb070"), 1.8))
	for i in 4:
		var x := left + 0.9 + i * (width - 2.6) / 4.0
		_box(root, Vector3(x + 0.45, 1.35, 0.08), Vector3(0.06, 1.9, 0.05), _material(color.darkened(0.4)))
	_box(root, Vector3(right - 0.85, 1.05, 0.03), Vector3(0.9, 2.1, 0.06), _material(Color("ffc890"), 1.2))
	_awning(root, center, width - 0.4, color.darkened(0.3), Color("f4e4cc"))
	# Tabela
	var names := {true: "Kuytu", false: "Rıhtım"}
	var sign := _label(root, names[left < -3.0], Vector3(center, 2.95, 0.42), 0.016, Color("ffe7b0"))
	sign.outline_size = 14
	sign.modulate = Color("ffe7b0")
	signs.append(sign)
	# Dışarıda fıçı masalar ve şişeler
	for x: float in [left + 1.2, center + 1.0]:
		_cylinder(root, Vector3(x, 0.5, 1.2), 0.32, 1.0, _material(Color("8a5a3e")))
		_cylinder(root, Vector3(x, 1.02, 1.2), 0.38, 0.05, _material(Color("6a4430")))
		for k in 3:
			var bottle: Color = [Color("5a8a5a"), Color("c9963a"), Color("8a3a3a")][k]
			_cylinder(root, Vector3(x - 0.15 + k * 0.15, 1.15, 1.2 + (k % 2) * 0.1), 0.035, 0.22, _material(bottle))
	_light(root, Vector3(center, 1.4, 0.9), 1.1, 5.5, Color("ffa860"))


func _awning(root: Node3D, center: float, width: float, color: Color, stripe: Color) -> void:
	var stripes := int(width / 0.5)
	for i in stripes:
		var x := center - width / 2.0 + (i + 0.5) * width / stripes
		var piece := _box(root, Vector3(x, 2.5, 0.45), Vector3(width / stripes + 0.01, 0.06, 0.95),
			_material(color if i % 2 == 0 else stripe))
		piece.rotation_degrees.x = 16


func _entrance(root: Node3D, center: float) -> void:
	# Apartman kapısı: koyu ahşap çerçeve, camlı kanat, üstünde numara ve saçak
	_box(root, Vector3(center, 1.15, 0.02), Vector3(1.4, 2.3, 0.06), _material(Color("4a2e24")))
	street_door = Node3D.new()
	street_door.name = "Door"
	street_door.position = Vector3(center - 0.55, 0, 0.1)
	street_door.add_to_group("moving")
	root.add_child(street_door)
	_box(street_door, Vector3(0.55, 1.05, 0), Vector3(1.1, 2.1, 0.07), _material(Color("6a3e2a")))
	_box(street_door, Vector3(0.55, 1.25, 0.04), Vector3(0.7, 1.2, 0.02), _material(Color("ffd8a0"), 0.8))
	_box(street_door, Vector3(0.95, 1.0, 0.07), Vector3(0.06, 0.18, 0.05), _material(Color("d9a93e")))
	_box(root, Vector3(center, 2.45, 0.4), Vector3(1.8, 0.1, 0.8), _material(Color("6a5a52")))
	var number := _label(root, "12", Vector3(center, 2.68, 0.06), 0.008, Color("f4ead8"))
	number.outline_size = 8
	_box(root, Vector3(center + 0.85, 1.3, 0.06), Vector3(0.16, 0.32, 0.04), _material(Color("c9ccd2"))) # zil paneli
	_light(root, Vector3(center, 2.3, 0.6), 0.6, 3.0)


# --- Lobi ---------------------------------------------------------------------

func _lobby() -> void:
	var root := _group("Lobby", LOBBY)
	_surroundings(root, Vector2(2.6, 2.2), -0.2)
	var tile := _material(Color("d8cfc2"))
	tile.set_meta("pattern", 2)
	_box(root, Vector3(2.6, -0.06, 2.2), Vector3(5.4, 0.12, 4.6), tile)
	var wall := Color("e8dccb")
	_box(root, Vector3(2.6, 2.1, -0.05), Vector3(5.4, 4.2, 0.18), _material(wall))
	_box(root, Vector3(-0.05, 2.1, 2.2), Vector3(0.18, 4.2, 4.6), _material(wall))
	_box(root, Vector3(5.25, 2.1, 0.8), Vector3(0.18, 4.2, 1.8), _material(wall))
	_box(root, Vector3(5.25, 2.1, 4.1), Vector3(0.18, 4.2, 0.8), _material(wall))
	_box(root, Vector3(5.25, 3.3, 2.45), Vector3(0.18, 1.8, 1.5), _material(wall))
	_box(root, Vector3(2.6, 0.18, 4.45), Vector3(5.4, 0.36, 0.16), _material(Color("b8a894")))
	_box(root, Vector3(2.6, 0.5, 0.06), Vector3(5.2, 1.0, 0.04), _material(Color("a8b8a8"))) # lambri
	# Posta kutuları
	for row in 3:
		for column in 4:
			var at := Vector3(0.12, 1.0 + row * 0.26, 0.9 + column * 0.32)
			_box(root, at, Vector3(0.12, 0.22, 0.28), _material(Color("b8a070")))
			_box(root, at + Vector3(0.065, 0.04, 0), Vector3(0.01, 0.03, 0.16), _material(Color("4a4040")))
	# Asansör: çelik kasa, iki sürgülü kanat, üstte kat göstergesi, yanında çağırma düğmesi
	var steel := _material(Color("b8bcc4"))
	var center := Vector3(2.6, 0, 0.05)
	_box(root, center + Vector3(0, 1.1, 0.04), Vector3(1.3, 2.2, 0.08), _material(Color("8a8e98")))
	_box(root, center + Vector3(0, 1.0, 0.02), Vector3(0.96, 2.0, 0.04), _material(Color("6a6a74")))
	for side: float in [-1.0, 1.0]:
		var panel := Node3D.new()
		panel.position = center + Vector3(side * 0.24, 0, 0.1)
		panel.add_to_group("moving")
		root.add_child(panel)
		_box(panel, Vector3(0, 1.0, 0), Vector3(0.47, 1.98, 0.05), steel)
		lobby_doors.append(panel)
	_box(root, center + Vector3(0, 2.32, 0.08), Vector3(0.5, 0.24, 0.04), _material(Color("2e2c34")))
	lobby_floor = _label(root, "0", center + Vector3(0, 2.32, 0.11), 0.007, Color("ff9a5a"))
	_box(root, center + Vector3(0.9, 1.1, 0.08), Vector3(0.12, 0.22, 0.04), steel)
	_sphere(root, center + Vector3(0.9, 1.12, 0.11), 0.03, _material(Color("ffb070"), 2.0)).set_meta("clay", true)
	# Saksı, paspas, yukarı çıkan merdivenin başı
	_cylinder(root, Vector3(4.6, 0.25, 0.45), 0.22, 0.5, _material(Color("c97a5a")))
	for leaf: Vector3 in [Vector3(0, 0.75, 0), Vector3(0.12, 0.9, 0.05), Vector3(-0.1, 0.95, -0.04)]:
		_sphere(root, Vector3(4.6, 0, 0.45) + leaf, 0.22, _material(Color("6a9a5e")))
	_box(root, Vector3(4.6, 0.01, 2.5), Vector3(0.9, 0.02, 0.6), _material(Color("8a6a5a")))
	for i in 4:
		_box(root, Vector3(0.9, 0.09 + i * 0.18, 3.0 - i * 0.28), Vector3(1.4, 0.18 + i * 0.36, 0.28), _material(Color("cbbca8")))
	_light(root, Vector3(2.6, 2.3, 1.8), 0.7, 5.0)


## Setin çevresi: geniş zemin ve arkada sıra sıra binalar, kamera boşluğa bakmasın.
func _surroundings(root: Node3D, center: Vector2, back: float, front := 14.0) -> void:
	_box(root, Vector3(center.x, -0.16, center.y + 4.0), Vector3(70, 0.1, 60), _material(Color("8a8090")))
	var colors := [Color("b9a3c4"), Color("c4a9a0"), Color("a3b3c4"), Color("d0b89a"), Color("a8b8a0")]
	var x := center.x - 22.0
	var i := 0
	while x < center.x + 22.0:
		var width := 3.5 + float((i * 7) % 4)
		var height := 9.0 + float((i * 5) % 5)
		var color: Color = colors[i % colors.size()].darkened(0.15)
		_box(root, Vector3(x + width / 2.0, height / 2.0, back - 2.2), Vector3(width - 0.2, height, 4.0), _material(color))
		for row in range(1, int(height / 2.4)):
			for k in int(width / 1.4):
				var lit := ((i + row + k) % 3) == 0
				_box(root, Vector3(x + 0.7 + k * 1.4, row * 2.4, back - 0.18), Vector3(0.6, 0.8, 0.04),
					_material(Color("ffd68a") if lit else Color("5a5470"), 1.2 if lit else 0.0))
		x += width
		i += 1
	# Önde, kameraya yakın: alçak duvar ve saksılar (sahnenin altı boş görünmesin)
	_box(root, Vector3(center.x, 0.3, front), Vector3(60, 0.6, 0.3), _material(Color("b8a894")))


# --- Yardımcılar ----------------------------------------------------------------

func _group(title: String, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.name = title
	node.position = at
	add_child(node)
	return node


## Kil işleminden geçmeyen, hareket ettirilen küçük parça.
func _prop(parent: Node3D, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = at
	node.add_to_group("moving")
	parent.add_child(node)
	return node


func _material(color: Color, glow := 0.0) -> StandardMaterial3D:
	var key := "%s %.2f" % [color.to_html(), glow]
	if not _materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.set_meta("true_color", true)
		if glow > 0.0:
			material.emission_enabled = true
			material.emission = color
			material.emission_energy_multiplier = glow
		_materials[key] = material
	return _materials[key]


func _mesh(parent: Node3D, mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	parent.add_child(instance)
	if parent.is_in_group("moving") or parent.get_parent() is Node3D and parent.get_parent().is_in_group("moving"):
		instance.set_meta("clay", true)
	return instance


func _box(parent: Node3D, at: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	return _mesh(parent, mesh, at)


func _cylinder(parent: Node3D, at: Vector3, radius: float, height: float, material: Material, sideways := false) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 16
	mesh.rings = 1
	mesh.material = material
	var instance := _mesh(parent, mesh, at)
	if sideways:
		instance.rotation_degrees.x = 90
	return instance


func _sphere(parent: Node3D, at: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 12
	mesh.rings = 6
	mesh.material = material
	return _mesh(parent, mesh, at)


func _light(parent: Node3D, at: Vector3, energy: float, reach: float, color := Color("ffc890")) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	parent.add_child(light)
	return light


func _label(parent: Node3D, text: String, at: Vector3, pixel: float, color: Color) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = Fonts.classic()
	label.font_size = 64
	label.pixel_size = pixel
	label.position = at
	label.modulate = color
	label.outline_modulate = Color("2a1420")
	label.outline_size = 8
	label.shaded = false
	parent.add_child(label)
	return label
