extends Node3D
## Türk evi ayrıntıları ve televizyonlar. Hepsi kodla kurulur; küçük parçalar kil
## yumrusundan geçirilmez ("clay" işareti), yoksa biçimleri bozulur.

const Clay := preload("res://scripts/clay.gd")

const COPPER := Color("c4744a")
const STEEL := Color("c9ced6")
const RED := Color("b23a3a")
const CREAM := Color("f6efe0")
const TEA := Color("b3471c")
const DARK := Color("2c2b33")
const GOLD := Color("d9a93e")

var _materials := {}
var _show: Node
var _screen: StandardMaterial3D

const TvShow := preload("res://scripts/tv_show.gd")


func _ready() -> void:
	_television(Vector3(2.7, 0.68, 5.88))
	_television(Vector3(1.88, 0.68, 14.53))
	_kitchen()
	_living_room()
	_halls_and_entrance()
	_balcony()
	_neighbour()
	_balkan()
	_student_life()
	_handmade()


## at: televizyon ayağının oturduğu nokta.
func _television(at: Vector3) -> void:
	var frame := _material(DARK)
	_soft(at + Vector3(0, 0.015, 0), Vector3(0.5, 0.03, 0.2), frame)
	_soft(at + Vector3(0, 0.08, 0), Vector3(0.09, 0.12, 0.06), frame)
	_soft(at + Vector3(0, 0.5, 0), Vector3(1.36, 0.76, 0.09), frame, 0.04)
	# Ekranda pikselli sitcom oynar (tv_show.gd); iki televizyon da aynı yayını gösterir.
	if _show == null:
		_show = TvShow.new()
		add_child(_show)
		_screen = StandardMaterial3D.new()
		_screen.albedo_texture = _show.texture
		_screen.emission_enabled = true
		_screen.emission_texture = _show.texture
		_screen.emission_energy_multiplier = 0.8
		_screen.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_screen.set_meta("keep", true) # kil boyası ekranı silmesin
	var screen := QuadMesh.new()
	screen.size = Vector2(1.24, 0.64)
	screen.material = _screen
	_add(screen, at + Vector3(0, 0.5, 0.05))


func _kitchen() -> void:
	# Ocakta çaydanlık (altlı üstlü) ve bakır cezve
	_teapot(Vector3(13.95, 0.91, 6.95))
	var cezve := Vector3(13.82, 0.91, 7.25)
	_cylinder(cezve + Vector3(0, 0.055, 0), 0.06, 0.075, 0.11, _material(COPPER))
	_box(cezve + Vector3(-0.15, 0.1, 0), Vector3(0.18, 0.022, 0.025), _material(DARK))

	# Tezgâhta turşu, salça, mercimek kavanozları ve zeytinyağı tenekesi
	var counter := Vector3(13.62, 0.91, 5.92)
	var fills := [Color("8a9a3a"), Color("b8402c"), Color("e08a2c")]
	for i in fills.size():
		var at := counter + Vector3(i * 0.17, 0, 0)
		_cylinder(at + Vector3(0, 0.09, 0), 0.07, 0.07, 0.18, _material(fills[i]))
		_cylinder(at + Vector3(0, 0.195, 0), 0.06, 0.06, 0.035, _material(RED if i != 1 else GOLD))
	_soft(Vector3(14.18, 1.07, 6.3), Vector3(0.16, 0.32, 0.2), _material(Color("c9b23a")), 0.025)
	_box(Vector3(14.095, 1.07, 6.3), Vector3(0.006, 0.16, 0.14), _material(Color("4f7a3a")))

	# Duvarda baharat rafı ve asılı bakır tavalar
	_box(Vector3(13.1, 1.28, 5.72), Vector3(0.9, 0.04, 0.12), _material(Color("8a5230")))
	for i in 5:
		var spice := Color.from_hsv([0.02, 0.09, 0.14, 0.28, 0.05][i], 0.75, 0.7)
		_cylinder(Vector3(12.76 + i * 0.17, 1.36, 5.72), 0.045, 0.045, 0.11, _material(spice))
	for i in 2:
		var pan := Vector3(13.85 + i * 0.36, 1.3 - i * 0.03, 5.7)
		_cylinder(pan, 0.15 - i * 0.03, 0.15 - i * 0.03, 0.035, _material(COPPER)).rotation_degrees.x = 90
		_box(pan + Vector3(0, 0.2, 0), Vector3(0.03, 0.13, 0.025), _material(DARK))

	# Masa: kareli örtü, ince belli bardaklar, simit ve ekmek
	_cloth(Vector3(12.69, 0.582, 8.34), Vector2(1.42, 0.8), _gingham(), 8.0)
	for spot: Vector2 in [Vector2(12.25, 8.1), Vector2(12.5, 8.52), Vector2(13.0, 8.08)]:
		_tea_glass(Vector3(spot.x, 0.586, spot.y))
	_torus(Vector3(12.95, 0.615, 8.48), 0.055, 0.11, _material(Color("b9732f")))
	_cylinder(Vector3(12.67, 0.591, 8.18), 0.15, 0.15, 0.015, _material(COPPER))
	_soft(Vector3(12.67, 0.641, 8.18), Vector3(0.24, 0.09, 0.12), _material(Color("d99a4e")), 0.045)

	# Damacana ve sebili
	_soft(Vector3(12.3, 0.36, 10.65), Vector3(0.36, 0.72, 0.34), _material(CREAM), 0.05)
	_cylinder(Vector3(12.3, 0.95, 10.65), 0.17, 0.17, 0.4, _material(Color("5aa6dc")))
	_cylinder(Vector3(12.3, 1.18, 10.65), 0.06, 0.15, 0.07, _material(Color("5aa6dc")))
	_box(Vector3(12.3, 0.52, 10.46), Vector3(0.12, 0.07, 0.05), _material(RED))


func _living_room() -> void:
	_cloth(Vector3(2.7, 0.012, 7.85), Vector2(3.0, 2.1), _kilim(RED, Color("27406e")), 1.0)
	# Televizyon ünitesinde dantel
	_cloth(Vector3(2.03, 0.688, 5.97), Vector2(0.5, 0.42), _lace(), 1.0)
	_cloth(Vector3(3.39, 0.688, 5.97), Vector2(0.36, 0.42), _lace(), 1.0)
	# Sehpada tepsi, çay bardakları ve kolonya
	_cylinder(Vector3(2.65, 0.405, 7.8), 0.24, 0.24, 0.02, _material(COPPER))
	for spot: Vector2 in [Vector2(2.55, 7.72), Vector2(2.76, 7.86)]:
		_tea_glass(Vector3(spot.x, 0.415, spot.y))
	_soft(Vector3(3.0, 0.495, 7.62), Vector3(0.11, 0.2, 0.07), _material(Color("d8d76a")), 0.025)
	_cylinder(Vector3(3.0, 0.625, 7.62), 0.028, 0.028, 0.06, _material(GOLD))
	# Desenli kırlentler
	for i in 3:
		var colors := [[RED, GOLD], [Color("27406e"), CREAM], [Color("8a2f4a"), GOLD]]
		var cushion := Vector3(2.07 + i * 0.59, 0.72, 8.94)
		_soft(cushion, Vector3(0.41, 0.42, 0.19), _material(colors[i][0]), 0.06).rotation_degrees.x = 36
		_box(cushion + Vector3(0, 0.070, -0.087), Vector3(0.14, 0.14, 0.012), _material(colors[i][1])).rotation_degrees = Vector3(36,0,45)
	# Duvar saati ve nazar boncuğu
	var clock := Vector3(0.95, 1.18, 5.7) # televizyonun solunda, duvara asılı
	_cylinder(clock, 0.2, 0.2, 0.05, _material(Color("7a4426"))).rotation_degrees.x = 90
	_cylinder(clock + Vector3(0, 0, 0.02), 0.16, 0.16, 0.03, _material(CREAM)).rotation_degrees.x = 90
	_box(clock + Vector3(0, 0.05, 0.045), Vector3(0.018, 0.11, 0.01), _material(DARK))
	_box(clock + Vector3(0.035, 0, 0.045), Vector3(0.08, 0.018, 0.01), _material(DARK))
	_evil_eye(Vector3(3.92, 1.12, 5.69), 0.15) # televizyonla salon kapısı arasında


func _halls_and_entrance() -> void:
	_cloth(Vector3(5.8, 0.011, 5.1), Vector2(10.4, 0.55), _kilim(Color("8a2f3a"), Color("c08a3a")), 1.0, 7.0)
	_cloth(Vector3(7.2, 0.012, 8.9), Vector2(1.25, 2.4), _kilim(Color("27406e"), RED), 1.0)
	# Kapının içinde terlikler, dışında sahanlığa bırakılmış ayakkabılar
	for pair: Array in [[6.45, 10.35, Color("d06a8a")], [6.45, 9.95, Color("5a7ac0")], [6.95, 9.75, Color("6aa06a")]]:
		_pair(Vector3(pair[0], 0.03, pair[1]), pair[2], 0.06)
	for pair: Array in [[5.7, 11.4, DARK], [5.7, 11.85, Color("8a4a2c")], [6.15, 11.4, Color("e8e4da")],
			[8.35, 13.85, Color("5c3a2a")]]:
		_pair(Vector3(pair[0], 0.05, pair[1]), pair[2], 0.1)
	_shoe_cabinet()
	# Giriş kapısının kasasında nazar boncuğu (sahanlık tarafı)
	_evil_eye(Vector3(6.52, 1.2, 11.13), 0.06)


## Antrede ayakkabılık: üstünde anahtar kâsesi, duvarda anahtar askısı.
func _shoe_cabinet() -> void:
	var wood := _material(Color("a65f2a"))
	var dark := _material(Color("6b3a22"))
	var at := Vector3(8.2, 0, 7.7) # sırtı banyo duvarına (x = 8.4) dayalı
	_soft(at + Vector3(0, 0.42, 0), Vector3(0.36, 0.8, 1.1), wood, 0.05)
	_soft(at + Vector3(0, 0.84, 0), Vector3(0.4, 0.05, 1.16), dark, 0.02)
	for z: float in [-0.27, 0.27]: # iki kapak ve tutamakları
		_box(at + Vector3(-0.185, 0.42, z), Vector3(0.012, 0.66, 0.5), dark)
		_box(at + Vector3(-0.2, 0.62, z - sign(z) * 0.18), Vector3(0.025, 0.08, 0.025), _material(GOLD))
	# Kâse ve içindeki anahtarlar
	var bowl := at + Vector3(0, 0.885, 0.25)
	_cylinder(bowl, 0.12, 0.08, 0.06, _material(Color("2f6fa8")))
	_cylinder(bowl + Vector3(0, 0.025, 0), 0.1, 0.1, 0.012, _material(CREAM))
	for key: Array in [[Vector3(-0.03, 0.04, -0.02), 20], [Vector3(0.04, 0.045, 0.03), -35]]:
		_torus(bowl + key[0], 0.012, 0.025, _material(GOLD))
		_box(bowl + key[0] + Vector3(0.05, 0, 0), Vector3(0.07, 0.008, 0.016), _material(STEEL)).rotation_degrees.y = key[1]
	# Ayakkabılığın üstünde küçük dantel ve ayna
	_cloth(at + Vector3(0, 0.868, -0.2), Vector2(0.3, 0.42), _lace(), 1.0)
	_soft(at + Vector3(0.17, 1.38, -0.15), Vector3(0.03, 0.5, 0.42), dark, 0.03)
	_box(at + Vector3(0.15, 1.38, -0.15), Vector3(0.01, 0.42, 0.34), _material(Color("cfe2ea"), 0.15))
	# Duvarda anahtar askısı: üç anahtar
	var board := at + Vector3(0.18, 1.2, 0.33)
	_soft(board, Vector3(0.03, 0.09, 0.3), dark, 0.015)
	for i in 3:
		var hook := board + Vector3(-0.03, -0.05, -0.1 + i * 0.1)
		_torus(hook, 0.01, 0.022, _material([GOLD, STEEL, RED][i]))
		_box(hook + Vector3(0, -0.055, 0), Vector3(0.008, 0.07, 0.016), _material(STEEL))


func _balcony() -> void:
	# Zeytin tenekesinde sardunyalar
	for z: float in [7.0, 7.4]:
		var at := Vector3(-1.39, 0, z)
		_soft(at + Vector3(0, 0.15, 0), Vector3(0.22, 0.3, 0.22), _material(Color("d0b03c")), 0.03)
		_box(at + Vector3(0.115, 0.15, 0), Vector3(0.008, 0.14, 0.16), _material(Color("3f7a4a")))
		for leaf: Vector3 in [Vector3(0, 0.36, 0), Vector3(0.07, 0.4, 0.05), Vector3(-0.05, 0.42, -0.06)]:
			_sphere(at + leaf, 0.085, _material(Color("4c8a46")))
		for flower: Vector3 in [Vector3(0.02, 0.48, 0.02), Vector3(-0.07, 0.49, -0.02), Vector3(0.09, 0.46, -0.04)]:
			_sphere(at + flower, 0.045, _material(Color("d83a4a")))
	# Mutfak balkonunun korkuluğunda küçük bir fesleğen kasası.
	_soft(Vector3(15.96,0.995,9.02),Vector3(0.30,0.19,1.15),_material(Color("aa543b")),0.035)
	_soft(Vector3(15.96,1.092,9.02),Vector3(0.245,0.02,1.08),_material(Color("503128")),0.009)
	for i in 9:
		var sprig := Vector3(15.95+0.05*sin(i*1.7),1.15,8.57+i*0.11)
		_sphere(sprig,0.113,_material(Color("4a9569") if i%2==0 else Color("75954e")))
		if i%3!=1:
			_sphere(sprig+Vector3.UP*0.115,0.062,_material(Color("f36a4e") if i%2 else CREAM))
	_cloth(Vector3(15.12,0.014,9.28),Vector2(0.77,1.55),_kilim(Color("ad6541"),Color("347378")),1.0)
	# Çamaşırlık ve asılı çamaşırlar
	var steel := _material(STEEL)
	for z: float in [7.72, 8.02]:
		_box(Vector3(-1.41, 0.42, z), Vector3(0.03, 0.84, 0.03), steel)
	for x: float in [-1.45, -1.36]:
		_box(Vector3(x, 0.84, 7.87), Vector3(0.025, 0.025, 0.44), steel)
	_soft(Vector3(-1.45, 0.66, 7.8), Vector3(0.03, 0.34, 0.15), _material(Color("e8a0b0")), 0.012)
	_soft(Vector3(-1.36, 0.69, 7.96), Vector3(0.03, 0.28, 0.17), _material(Color("8ac0d8")), 0.012)


func _neighbour() -> void:
	_cloth(Vector3(10.91, 0.053, 16.20), Vector2(3.35, 1.94), _kilim(Color("8a2f3a"), Color("27406e")), 1.0)
	_cloth(Vector3(1.4, 0.688, 14.62), Vector2(0.6, 0.42), _lace(), 1.0)
	_teapot(Vector3(14.95, 0.91, 23.55))
	_evil_eye(Vector3(5.0, 0.3, 14.28), 0.12) # karşı dairenin alçak ön duvarında, havada kalmasın


## Eski Balkan evi: cumbada sedir; ısınma bugünkü gibi panel kalorifer peteklerinden.
func _balkan() -> void:
	_sedir(Vector3(7.1, 0, -0.45), 1.9, true)
	_cloth(Vector3(7.0, 0.012, 1.7), Vector2(1.9, 1.4), _kilim(Color("27406e"), Color("8a2f3a")), 1.0)
	# Petekler: pencere altlarında ve dış duvarlarda. [orta (x, z), duvardan içeri bakan yön]
	for spot: Array in [[Vector2(0.13, 6.6), Vector2(1, 0)], [Vector2(0.13, 2.1), Vector2(1, 0)],
			[Vector2(12.75, 0.13), Vector2(0, 1)], [Vector2(11.13, 10.1), Vector2(1, 0)],
			[Vector2(10.87, 9.7), Vector2(-1, 0)]]:
		_radiator(spot[0], spot[1])


## Beyaz panel kalorifer peteği: dikey dilimler, üstte ızgara, yanda termostatik vana.
## at: duvar dibindeki orta nokta; facing: odaya bakan yön.
func _radiator(at: Vector2, facing: Vector2) -> void:
	var pivot := Node3D.new()
	pivot.position = Vector3(at.x, 0, at.y)
	pivot.rotation.y = atan2(facing.x, facing.y)
	add_child(pivot)
	var white := _material(Color("f1f0ea"))
	var shade := _material(Color("dcdad2"))
	var chrome := _material(Color("c9ced6"))
	var parts: Array[MeshInstance3D] = []
	parts.append(_soft(Vector3(0, 0.42, 0), Vector3(0.86, 0.52, 0.08), white, 0.025))
	for i in 12: # dilimler arasındaki oluklar
		parts.append(_box(Vector3(-0.385 + i * 0.07, 0.42, 0.042), Vector3(0.012, 0.46, 0.006), shade))
	parts.append(_box(Vector3(0, 0.69, -0.005), Vector3(0.84, 0.02, 0.07), shade)) # üst ızgara
	for x: float in [-0.33, 0.33]: # duvar ayakları
		parts.append(_box(Vector3(x, 0.1, -0.02), Vector3(0.04, 0.2, 0.04), white))
	parts.append(_cylinder(Vector3(0.47, 0.6, 0.0), 0.03, 0.03, 0.05, chrome)) # vana gövdesi
	parts.append(_cylinder(Vector3(0.47, 0.66, 0.0), 0.035, 0.035, 0.07, white)) # termostat başı
	parts.append(_cylinder(Vector3(0.47, 0.2, 0.0), 0.02, 0.02, 0.4, chrome)) # boru
	for part in parts:
		remove_child(part)
		pivot.add_child(part)


## Duvar boyunca minder ve yastıklardan oluşan alçak oturma yeri. wide: x boyunca mı.
func _sedir(at: Vector3, length: float, wide: bool) -> void:
	var along := Vector3(1, 0, 0) if wide else Vector3(0, 0, 1)
	var back := Vector3(0, 0, -1) if wide else Vector3(1, 0, 0)
	var size := func(l: float, h: float, d: float) -> Vector3:
		return Vector3(l, h, d) if wide else Vector3(d, h, l)
	_soft(at + Vector3(0, 0.14, 0), size.call(length, 0.28, 0.56), _material(Color("6a4028")), 0.03)
	_soft(at + Vector3(0, 0.34, 0), size.call(length - 0.04, 0.13, 0.54), _material(Color("9a3038")), 0.05)
	var count := int(length / 0.48)
	for i in count:
		var offset := along * ((i - (count - 1) / 2.0) * 0.48)
		_soft(at + offset + back * 0.2 + Vector3(0, 0.55, 0), size.call(0.42, 0.3, 0.13),
			_material([Color("c9963a"), Color("2f4f7a"), Color("e6dcc4")][i % 3]), 0.06)


## Öğrenci evi: dizüstü bilgisayarlar, yer yatağı, posterler, kitap yığınları, pizza kutusu,
## gitar (Demet'in odasında), birbirine uymayan kupalar ve ampul süsü.
func _student_life() -> void:
	_laptop(Vector3(2.85, 0.674, 0.42), Color("d9d9de"))
	_laptop(Vector3(10.15, 0.635, 0.4), Color("8a8f9c"))
	_laptop(Vector3(5.85, 0.602, 3.4), Color("c9b8e0"))
	_laptop(Vector3(11.4, 0.55, 0.38), Color("e6b8c4"))
	# Yer yatakları: Arda Jale'nin odasında, Zerrin ablası Bilge'nin odasında
	_floor_bed(Vector3(11.4, 0, 2.6), Color("4f6a8a"))
	_floor_bed(Vector3(10.3, 0, 2.25), Color("d0607a"))
	for poster: Array in [[0.62, 0.06, Color("e2564f")], [3.0, 0.06, Color("3f7fc4")], [10.35, 0.06, Color("e0a030")],
			[11.98, 0.06, Color("7a4fa8")], [5.62, 0.06, Color("3f8f6a")]]:
		_poster(Vector3(poster[0], 1.39, poster[1] + 0.067), poster[2])
	for pile: Array in [[0.25, 3.15, 5], [14.25, 3.55, 3]]:
		for i in int(pile[2]):
			var book := Color.from_hsv(fmod(i * 0.23 + pile[0], 1.0), 0.55, 0.75)
			var piece := _soft(Vector3(pile[0], 0.03 + i * 0.055, pile[1]), Vector3(0.26, 0.05, 0.2), _material(book), 0.012)
			piece.rotation_degrees.y = (i * 37) % 30 - 15
	# Pizza kutusu ve kupalar
	for mug: Array in [[2.42, 7.55, Color("3f8f9a")], [2.95, 7.95, Color("e0a030")], [12.9, 5.8, Color("7a4fa8")],
			[13.05, 5.95, Color("c94f6a")]]:
		var y: float = 0.44 if mug[0] < 5.0 else 0.96
		_cylinder(Vector3(mug[0], y, mug[1]), 0.045, 0.04, 0.09, _material(mug[2]))
	# Demet'in gitarı: odasında, sağ duvarın önünde sehpasında
	_guitar(Vector3(3.28, 0, 2.35), -40.0)
	# Holde renkli ampul süsü
	for i in 22:
		var x := 0.4 + i * 0.5
		if x < 2.0: # salon kapısının önüne sarkmasın
			var bulb := Color("ffd36a") if i % 3 == 0 else (Color("ff8a8a") if i % 3 == 1 else Color("8ad0ff"))
			_sphere(Vector3(x, 1.42 - 0.07 * absf(sin(i * 1.3)), 4.66 if x < 2.0 else 5.52), 0.035, _material(bulb, 1.5))

## Akustik gitar, A biçimli sehpasında hafif geriye yaslı. at: sehpanın yerdeki ortası;
## yaw: gitarın ön yüzünün baktığı yön (derece, 0 = +z).
## Gövde: alt ve üst bombe, bel; ladin kapak kenarda koyulaşan güneş yanığı (sunburst), gül
## süslü ses deliği, kaplumbağa kabuğu pena koruyucu, köprü ve teller; sap: perdeler ve sedef
## noktalar; kafa: altı burgu. Yanında pena ve küçük bir nota defteri.
func _guitar(at: Vector3, yaw: float) -> void:
	var stand := Node3D.new()
	stand.position = at
	stand.rotation_degrees.y = yaw
	add_child(stand)
	var black := _material(Color("26232b"))
	var rubber := _material(Color("3b3540"))
	# Sehpa: iki ön ayak, bir arka ayak ve boyunluk
	for side: float in [-1.0, 1.0]:
		var leg := _in(stand, _box(Vector3(side * 0.13, 0.17, 0.06), Vector3(0.022, 0.36, 0.022), black))
		leg.rotation_degrees.z = side * 12.0
		_in(stand, _box(Vector3(side * 0.16, 0.2, 0.1), Vector3(0.05, 0.03, 0.09), rubber))
	var back_leg := _in(stand, _box(Vector3(0, 0.32, -0.16), Vector3(0.022, 0.68, 0.022), black))
	back_leg.rotation_degrees.x = -24.0
	_in(stand, _box(Vector3(0, 0.66, -0.05), Vector3(0.06, 0.02, 0.06), rubber))

	var guitar := Node3D.new()
	guitar.position = Vector3(0, 0.2, 0.08)
	guitar.rotation_degrees.x = -14.0 # sehpaya yaslı
	stand.add_child(guitar)
	var rosewood := _material(Color("5a2f22"))
	var amber := _material(Color("a8572a"))
	var spruce := _material(Color("e9b86a"))
	var cream := _material(CREAM)
	var shell := _material(Color("6b3a24"))
	var steel := _material(STEEL)
	var gold := _material(GOLD)
	var hole := _material(Color("1b1418"))
	var disc := func(center: Vector3, radius: float, depth: float, material: Material) -> MeshInstance3D:
		var piece := _in(guitar, _cylinder(center, radius, radius, depth, material))
		piece.rotation_degrees.x = 90
		return piece
	# Alt ve üst bombe (yanlar gül ağacı), bel bombelerin kesişiminde kendiliğinden oluşur
	for bout: Array in [[0.0, 0.2], [0.27, 0.155]]:
		disc.call(Vector3(0, bout[0] + 0.2, 0), bout[1], 0.1, rosewood)
		# Kapak: dışta koyu kehribar halka, içte açık ladin (sunburst)
		disc.call(Vector3(0, bout[0] + 0.2, 0.051), bout[1] - 0.006, 0.004, amber)
		disc.call(Vector3(0, bout[0] + 0.2, 0.054), bout[1] * 0.78, 0.004, spruce)
	# Bel kısmında ladin boşluğunu kapatan ara parça
	_in(guitar, _box(Vector3(0, 0.335, 0.054), Vector3(0.2, 0.14, 0.004), spruce))
	# Kenar fileto (krem çizgi)
	disc.call(Vector3(0, 0.2, 0.049), 0.203, 0.006, cream)
	# Ses deliği ve gül süsü
	disc.call(Vector3(0, 0.43, 0.056), 0.064, 0.003, cream)
	disc.call(Vector3(0, 0.43, 0.057), 0.055, 0.003, _material(Color("2f6f6a")))
	disc.call(Vector3(0, 0.43, 0.058), 0.047, 0.004, hole)
	# Pena koruyucu (kaplumbağa kabuğu)
	var guard: MeshInstance3D = disc.call(Vector3(0.05, 0.36, 0.057), 0.055, 0.003, shell)
	guard.scale = Vector3(1.0, 1.0, 1.35)
	# Köprü ve kemik eşik
	_in(guitar, _box(Vector3(0, 0.13, 0.062), Vector3(0.15, 0.03, 0.012), rosewood))
	_in(guitar, _box(Vector3(0, 0.135, 0.07), Vector3(0.075, 0.006, 0.006), cream))
	# Sap, klavye, perdeler ve sedef noktalar
	_in(guitar, _box(Vector3(0, 0.71, 0.03), Vector3(0.052, 0.5, 0.035), amber))
	_in(guitar, _box(Vector3(0, 0.72, 0.052), Vector3(0.056, 0.48, 0.008), rosewood))
	for fret in 12:
		var y := 0.94 - 0.045 * fret + 0.0012 * fret * fret
		_in(guitar, _box(Vector3(0, y, 0.057), Vector3(0.056, 0.004, 0.003), steel))
		if fret in [2, 4, 6, 8]:
			_in(guitar, _cylinder(Vector3(0, y - 0.02, 0.057), 0.006, 0.006, 0.003, cream)).rotation_degrees.x = 90
	# Kafa: geriye yatık, altı burgu
	var head := _in(guitar, _box(Vector3(0, 1.03, 0.02), Vector3(0.075, 0.16, 0.018), rosewood))
	head.rotation_degrees.x = -12.0
	_in(guitar, _box(Vector3(0, 0.955, 0.058), Vector3(0.056, 0.008, 0.008), cream)) # üst eşik
	for i in 3:
		for side: float in [-1.0, 1.0]:
			var y := 0.99 + i * 0.045
			_in(guitar, _cylinder(Vector3(side * 0.055, y, 0.012), 0.01, 0.01, 0.04, gold)).rotation_degrees.z = 90
			_in(guitar, _box(Vector3(side * 0.08, y, 0.012), Vector3(0.012, 0.022, 0.006), cream))
	# Teller: köprüden üst eşiğe, kalından inceye
	for i in 6:
		var x := -0.025 + i * 0.01
		var width := 0.0034 - i * 0.0004
		_in(guitar, _box(Vector3(x * 0.9, 0.545, 0.066), Vector3(width, 0.82, width), steel))
	# Askı: gövdenin altından sapın dibine
	var strap := _in(guitar, _box(Vector3(-0.17, 0.32, -0.02), Vector3(0.035, 0.46, 0.006), _material(Color("b23a4a"))))
	strap.rotation_degrees.z = 22.0
	# Yerde pena ve nota defteri
	_in(stand, _cylinder(Vector3(0.22, 0.004, 0.2), 0.018, 0.018, 0.004, _material(Color("e0a030"))))
	var book := _in(stand, _soft(Vector3(-0.26, 0.012, 0.22), Vector3(0.2, 0.02, 0.27), _material(Color("2f6f6a")), 0.006))
	book.rotation_degrees.y = 18.0
	_in(stand, _box(Vector3(-0.26, 0.023, 0.22), Vector3(0.17, 0.002, 0.24), cream)).rotation_degrees.y = 18.0


## Parçayı başka bir düğümün altına taşır (konumu o düğüme göre olur).
func _in(parent: Node3D, part: MeshInstance3D) -> MeshInstance3D:
	remove_child(part)
	parent.add_child(part)
	return part


## Yere serili yatak, yorgan ve yastık; at: yatağın ortası, yastık arkada (z küçük).
func _floor_bed(at: Vector3, quilt: Color) -> void:
	_soft(at + Vector3(0, 0.06, 0), Vector3(0.8, 0.11, 1.7), _material(CREAM), 0.045)
	_soft(at + Vector3(0, 0.13, 0.2), Vector3(0.82, 0.06, 1.2), _material(quilt), 0.028)
	_soft(at + Vector3(0, 0.15, -0.63), Vector3(0.55, 0.08, 0.3), _material(Color("f2e6ee")), 0.038)


## Açık dizüstü bilgisayar; at: masanın üstü.
func _laptop(at: Vector3, color: Color) -> void:
	_soft(at + Vector3(0, 0.012, 0.06), Vector3(0.34, 0.022, 0.24), _material(color), 0.008)
	_box(at + Vector3(0, 0.025, 0.05), Vector3(0.28, 0.004, 0.12), _material(DARK))
	var lid := Node3D.new()
	lid.position = at + Vector3(0, 0.02, -0.055)
	lid.rotation_degrees.x = -14
	add_child(lid)
	for part: Array in [[Vector3(0, 0.115, 0), Vector3(0.34, 0.23, 0.016), _material(color)],
			[Vector3(0, 0.118, 0.01), Vector3(0.3, 0.19, 0.004), _material(Color("6fb0e8"), 0.7)]]:
		var piece := _box(part[0], part[1], part[2])
		remove_child(piece)
		lid.add_child(piece)


func _poster(at: Vector3, color: Color) -> void:
	_box(at, Vector3(0.42, 0.56, 0.012), _material(color))
	_box(at + Vector3(0, 0.06, 0.008), Vector3(0.3, 0.3, 0.006), _material(CREAM))
	_cylinder(at + Vector3(0, 0.07, 0.014), 0.09, 0.09, 0.006, _material(color.darkened(0.35))).rotation_degrees.x = 90
	_box(at + Vector3(0, -0.17, 0.008), Vector3(0.28, 0.04, 0.006), _material(DARK))


func _teapot(at: Vector3) -> void:
	var steel := _material(STEEL)
	_cylinder(at + Vector3(0, 0.1, 0), 0.13, 0.17, 0.2, steel)
	_cylinder(at + Vector3(0, 0.21, 0), 0.135, 0.135, 0.025, _material(DARK))
	_cylinder(at + Vector3(0, 0.29, 0), 0.085, 0.12, 0.13, _material(RED))
	_cylinder(at + Vector3(0, 0.365, 0), 0.07, 0.085, 0.025, steel)
	_sphere(at + Vector3(0, 0.395, 0), 0.028, _material(DARK))
	for level: Array in [[0.13, 0.17], [0.3, 0.12]]: # ağız ve sap
		_box(at + Vector3(-level[1] - 0.05, level[0], 0), Vector3(0.13, 0.03, 0.035), steel).rotation_degrees.z = -35
		_box(at + Vector3(level[1] + 0.045, level[0], 0), Vector3(0.09, 0.03, 0.04), _material(DARK))


## İnce belli çay bardağı, kırmızı-beyaz tabağında.
func _tea_glass(at: Vector3) -> void:
	_cylinder(at + Vector3(0, 0.006, 0), 0.065, 0.055, 0.012, _material(RED))
	_cylinder(at + Vector3(0, 0.015, 0), 0.045, 0.045, 0.008, _material(CREAM))
	_cylinder(at + Vector3(0, 0.042, 0), 0.024, 0.034, 0.048, _material(TEA))
	_cylinder(at + Vector3(0, 0.088, 0), 0.037, 0.024, 0.046, _material(TEA))
	_torus(at + Vector3(0, 0.115, 0), 0.03, 0.04, _material(GOLD))


func _evil_eye(at: Vector3, radius: float) -> void:
	var parts := [[radius, Color("1d3fa6")], [radius * 0.66, CREAM], [radius * 0.46, Color("5ac4e8")],
		[radius * 0.22, DARK]]
	for i in parts.size():
		_cylinder(at + Vector3(0, 0, i * 0.008), parts[i][0], parts[i][0], 0.02, _material(parts[i][1])) \
			.rotation_degrees.x = 90
	_box(at + Vector3(0, radius + 0.04, 0), Vector3(0.015, 0.08, 0.01), _material(GOLD))


func _pair(at: Vector3, color: Color, height: float) -> void:
	for x: float in [-0.065, 0.065]:
		_soft(at + Vector3(x, 0, 0), Vector3(0.1, height, 0.24), _material(color), height * 0.45)
		_box(at + Vector3(x, height * 0.4, -0.04), Vector3(0.07, height * 0.3, 0.09), _material(color.darkened(0.3)))


## Düz serilen desenli kumaş (kilim, örtü, dantel).
func _cloth(at: Vector3, size: Vector2, texture: ImageTexture, repeat: float, along := 1.0) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_texture = texture
	material.albedo_color = Color(0.92, 0.9, 0.9)
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.roughness = 1.0
	material.uv1_scale = Vector3(repeat * along, repeat, 1)
	material.set_meta("keep", true) # painter deseni silmesin
	var mesh := PlaneMesh.new()
	mesh.size = size
	mesh.material = material
	_add(mesh, at)


## İç içe baklava, çengel ve ince kenar şeritleri.
func _kilim(ground: Color, accent: Color) -> ImageTexture:
	const W := 96
	const H := 64
	var cream := Color("ffdfad")
	var wool := ground.lerp(cream, 0.25)
	var indigo := accent.lerp(Color("382944"), 0.35)
	var image := Image.create(W, H, false, Image.FORMAT_RGBA8)
	for y in H:
		for x in W:
			var dx := mini(x, W - 1 - x)
			var dy := mini(y, H - 1 - y)
			var edge := mini(dx, dy)
			var d := (47 - dx) + (31 - dy) * 3 / 2
			var side := absi(dx - 15) + (31 - dy)
			var color := wool
			if edge <= 7:
				color = indigo
				var along := dx if dy < dx else dy
				if edge in [1, 7] or absi(along % 8 - 4) + absi(edge - 4) <= 1:
					color = cream
			elif d < 6 or d in [15, 16, 24, 25] or side < 4:
				color = cream
			elif d < 15 or side < 8:
				color = indigo
			elif d < 22:
				color = Color("c86249")
			image.set_pixel(x, y, color)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


func _gingham() -> ImageTexture:
	var image := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	for y in 4:
		for x in 4:
			var stripes := int(x < 2) + int(y < 2)
			image.set_pixel(x, y, [Color("f3ecde"), Color("d98a86"), Color("b8474a")][stripes])
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


func _lace() -> ImageTexture:
	const SIZE := 32
	var image := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for y in SIZE:
		for x in SIZE:
			var d := Vector2(x - 15.5, y - 15.5)
			var scallop := 14.0 + 1.8 * cos(d.angle() * 12.0)
			var hole := (x % 4 == 1 and y % 4 == 1) or absf(d.length() - 9.0) < 0.8
			if d.length() < scallop:
				image.set_pixel(x, y, Color("cfc6b4") if hole else Color("fbf8ef"))
	return ImageTexture.create_from_image(image)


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


## Köşeleri yuvarlak kutu.
func _soft(at: Vector3, size: Vector3, material: Material, radius := 0.02) -> MeshInstance3D:
	var instance := _add(Clay.rounded_box(size, radius, 0.4, 0.0), at)
	instance.set_surface_override_material(0, material)
	return instance


func _box(at: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	return _add(mesh, at)


func _cylinder(at: Vector3, top: float, bottom: float, height: float, material: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 16
	mesh.rings = 1
	mesh.material = material
	return _add(mesh, at)


func _sphere(at: Vector3, radius: float, material: Material) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 10
	mesh.rings = 5
	mesh.material = material
	_add(mesh, at)


func _torus(at: Vector3, inner: float, outer: float, material: Material) -> void:
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner
	mesh.outer_radius = outer
	mesh.rings = 16
	mesh.ring_segments = 8
	mesh.material = material
	_add(mesh, at)


func _add(mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	instance.set_meta("clay", true)
	add_child(instance)
	return instance


func _handmade() -> void:
	# Kumaş abajurlar, dikiş sepeti ve komşunun boyalı meyve tabağı.
	_shade(Vector3(2.43, 0.67, 0.34), Color("c94646"))
	_shade(Vector3(6.22, 0.60, 3.44), Color("9451a8"))
	_shade(Vector3(10.57, 0.64, 0.31), Color("3f9278"))
	_shade(Vector3(11.78, 0.55, 0.33), Color("526896"))
	_shade(Vector3(7.66, 0.72, 24.58), Color("b7455b"))
	_fruit(Vector3(13.23, 0.81, 17.33))
	_fruit(Vector3(12.69, 0.60, 22.26))
	_fruit(Vector3(1.79, 0.48, 16.66))
	_vase(Vector3(3.40, 0.69, 6.07), Color("41827e"))
	_vase(Vector3(10.52, 0.49, 16.24), Color("f3c261"))
	_vase(Vector3(1.16, 0.69, 14.74), Color("5376a0"))
	_vase(Vector3(-1.17, 0.30, 10.22), Color("c15d43"))
	# Kapı önünde küçük paspaslar ve yamalı salon örtüsü.
	for at: Vector3 in [Vector3(4.38,0.018,2.08), Vector3(9.75,0.018,7.18), Vector3(9.63,0.018,23.13)]:
		_cloth(at, Vector2(0.86,0.61), _kilim(Color("357775"), Color("588f83")), 1.0)
	_cloth(Vector3(2.08,0.067,16.55), Vector2(2.67,1.55), _kilim(Color("6d456d"), Color("b65346")), 1.0)
	_cloth(Vector3(3.04,0.015,21.36), Vector2(1.07,0.66), _kilim(Color("a15559"),GOLD), 1.0)
	# Yatakta yamalı örtü, arkada el çizimi tablolar.
	for data in [[1.2,20.62,RED],[2.25,20.62,Color("347775")],[6.2,20.62,Color("556684")],[7.0,20.62,RED],[9.1,8.53,Color("428078")]]:
		_poster(Vector3(data[0],1.11,data[1]),data[2])
	# Koridordaki kumaş bayraklar, yumuşak sarkan ip üzerinde.
	for k in 3:
		var start: float = [0.24, 7.89, 10.24][k]
		var end: float = [1.83, 8.77, 11.07][k]
		var z := 4.76 if k==0 else 4.34
		var last := Vector3(start,1.52,z)
		for i in (9 if k==0 else 4):
			var t := (i+1)/(9.0 if k==0 else 4.0)
			var point := Vector3(lerpf(start,end,t),1.52-0.19*sin(t*PI),z)
			var cord := _box((point+last)/2,Vector3(point.distance_to(last),0.018,0.018),_material(DARK))
			cord.rotation.z = atan2(point.y-last.y,point.x-last.x)
			if k==0 or point.x < 8.85 or point.x > 10.15:
				var flag := _box((point+last)/2-Vector3.UP*0.09,Vector3(0.123,0.14,0.018),_material([RED,GOLD,Color("39817f"),CREAM][i%4]))
				flag.rotation.z = 0.17*sin(i*3.7)
			last = point


func _shade(at: Vector3, tint: Color) -> void:
	_cylinder(at+Vector3.UP*0.025,0.09,0.12,0.05,_material(COPPER))
	_cylinder(at+Vector3.UP*0.155,0.021,0.025,0.23,_material(DARK))
	_cylinder(at+Vector3.UP*0.315,0.11,0.18,0.21,_material(tint,0.42)).rotation.z = 0.07
	_torus(at+Vector3.UP*0.217,0.167,0.183,_material(Color("ffcf78"),1.5))
	_sphere(at+Vector3.UP*0.432,0.034,_material(GOLD))


func _fruit(at: Vector3) -> void:
	_cylinder(at+Vector3.UP*0.06,0.265,0.15,0.115,_material(Color("327578")))
	_torus(at+Vector3.UP*0.116,0.252,0.27,_material(CREAM))
	for i in 6:
		var pos := at+Vector3(cos(i*1.25)*0.15,0.147,sin(i*1.25)*0.15)
		if i==5: pos=at+Vector3.UP*0.223
		_sphere(pos,0.085,_material([RED,Color("df8532"),Color("9aaf48")][i%3]))


func _vase(at: Vector3, tint: Color) -> void:
	_cylinder(at+Vector3.UP*0.09,0.143,0.085,0.18,_material(tint))
	_cylinder(at+Vector3.UP*0.222,0.065,0.143,0.09,_material(tint))
	_torus(at+Vector3.UP*0.265,0.058,0.074,_material(GOLD))
	for i in 5:
		var stem := Vector3(cos(i*2.4)*0.14,0.22+0.1*sin(i*3.0),sin(i*2.4)*0.14)
		var start := at+Vector3.UP*0.26
		var stick := _cylinder(start+stem/2,0.011,0.013,stem.length(),_material(Color("39633d")))
		stick.quaternion=Quaternion(Vector3.UP,stem.normalized())
		_sphere(start+stem,0.084,_material([Color("f07054"),CREAM,Color("e3a531")][i%3]))
