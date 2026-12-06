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
	_cloth(Vector3(12.68, 0.568, 8.31), Vector2(1.42, 0.8), _gingham(), 8.0)
	for spot: Vector2 in [Vector2(12.25, 8.1), Vector2(12.5, 8.52), Vector2(13.0, 8.08)]:
		_tea_glass(Vector3(spot.x, 0.575, spot.y))
	_torus(Vector3(12.95, 0.6, 8.48), 0.055, 0.11, _material(Color("b9732f")))
	_cylinder(Vector3(12.67, 0.585, 8.18), 0.15, 0.15, 0.015, _material(COPPER))
	_soft(Vector3(12.67, 0.64, 8.18), Vector3(0.24, 0.09, 0.12), _material(Color("d99a4e")), 0.045)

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
	_cylinder(Vector3(2.65, 0.475, 7.8), 0.24, 0.24, 0.02, _material(COPPER))
	for spot: Vector2 in [Vector2(2.55, 7.72), Vector2(2.76, 7.86)]:
		_tea_glass(Vector3(spot.x, 0.485, spot.y))
	_soft(Vector3(3.0, 0.57, 7.62), Vector3(0.11, 0.2, 0.07), _material(Color("d8d76a")), 0.025)
	_cylinder(Vector3(3.0, 0.7, 7.62), 0.028, 0.028, 0.06, _material(GOLD))
	# Desenli kırlentler
	for i in 3:
		var colors := [[RED, GOLD], [Color("27406e"), CREAM], [Color("8a2f4a"), GOLD]]
		var cushion := Vector3(1.95 + i * 0.72, 0.68, 9.18)
		_soft(cushion, Vector3(0.42, 0.34, 0.14), _material(colors[i][0]), 0.06).rotation_degrees.x = 14
		_box(cushion + Vector3(0, 0, -0.085), Vector3(0.13, 0.13, 0.012), _material(colors[i][1])).rotation_degrees.z = 45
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
	# Çamaşırlık ve asılı çamaşırlar
	var steel := _material(STEEL)
	for z: float in [7.72, 8.02]:
		_box(Vector3(-1.41, 0.42, z), Vector3(0.03, 0.84, 0.03), steel)
	for x: float in [-1.45, -1.36]:
		_box(Vector3(x, 0.84, 7.87), Vector3(0.025, 0.025, 0.44), steel)
	_soft(Vector3(-1.45, 0.66, 7.8), Vector3(0.03, 0.34, 0.15), _material(Color("e8a0b0")), 0.012)
	_soft(Vector3(-1.36, 0.69, 7.96), Vector3(0.03, 0.28, 0.17), _material(Color("8ac0d8")), 0.012)


func _neighbour() -> void:
	_cloth(Vector3(10.5, 0.012, 16.0), Vector2(2.6, 2.0), _kilim(Color("8a2f3a"), Color("27406e")), 1.0)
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
## gitar, birbirine uymayan kupalar ve ampul süsü.
func _student_life() -> void:
	_laptop(Vector3(2.85, 0.66, 0.42), Color("d9d9de"))
	_laptop(Vector3(10.15, 0.62, 0.4), Color("8a8f9c"))
	_laptop(Vector3(5.85, 0.57, 3.4), Color("c9b8e0"))
	_laptop(Vector3(11.4, 0.55, 0.38), Color("e6b8c4"))
	# Yer yatakları: Arda Jale'nin odasında, Zerrin ablası Bilge'nin odasında
	_floor_bed(Vector3(11.4, 0, 2.6), Color("4f6a8a"))
	_floor_bed(Vector3(10.3, 0, 2.25), Color("d0607a"))
	for poster: Array in [[0.62, 0.06, Color("e2564f")], [3.0, 0.06, Color("3f7fc4")], [10.35, 0.06, Color("e0a030")],
			[11.98, 0.06, Color("7a4fa8")], [5.62, 0.06, Color("3f8f6a")]]:
		_poster(Vector3(poster[0], 1.32, poster[1]), poster[2])
	for pile: Array in [[0.25, 3.15, 5], [14.25, 3.55, 3]]:
		for i in int(pile[2]):
			var book := Color.from_hsv(fmod(i * 0.23 + pile[0], 1.0), 0.55, 0.75)
			var piece := _soft(Vector3(pile[0], 0.03 + i * 0.055, pile[1]), Vector3(0.26, 0.05, 0.2), _material(book), 0.012)
			piece.rotation_degrees.y = (i * 37) % 30 - 15
	# Pizza kutusu ve kupalar
	for mug: Array in [[2.42, 7.55, Color("3f8f9a")], [2.95, 7.95, Color("e0a030")], [12.9, 5.8, Color("7a4fa8")],
			[13.05, 5.95, Color("c94f6a")]]:
		var y: float = 0.52 if mug[0] < 5.0 else 0.96
		_cylinder(Vector3(mug[0], y, mug[1]), 0.045, 0.04, 0.09, _material(mug[2]))
	# Gitar (salon köşesinde)
	var wood := _material(Color("c98a3e"))
	var guitar := Vector3(4.38, 0, 10.65)
	_cylinder(guitar + Vector3(0, 0.24, 0), 0.19, 0.19, 0.09, wood).rotation_degrees.x = 90
	_cylinder(guitar + Vector3(0, 0.49, 0), 0.13, 0.13, 0.09, wood).rotation_degrees.x = 90
	_cylinder(guitar + Vector3(0, 0.3, 0.05), 0.055, 0.055, 0.01, _material(DARK)).rotation_degrees.x = 90
	_box(guitar + Vector3(0, 0.86, 0), Vector3(0.055, 0.56, 0.045), _material(Color("5a3524")))
	# Holde renkli ampul süsü
	for i in 22:
		var x := 0.4 + i * 0.5
		if x < 2.0: # salon kapısının önüne sarkmasın
			var bulb := Color("ffd36a") if i % 3 == 0 else (Color("ff8a8a") if i % 3 == 1 else Color("8ad0ff"))
			_sphere(Vector3(x, 1.42 - 0.07 * absf(sin(i * 1.3)), 4.66 if x < 2.0 else 5.52), 0.035, _material(bulb, 1.5))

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


## Kilim: sade ve pastel; ince kenar şeridi ve ortada belli belirsiz tek bir baklava.
## (Halılar göze batmasın: renkler kremaya doğru açılır, desen az.)
func _kilim(ground: Color, accent: Color) -> ImageTexture:
	const W := 48
	const H := 32
	var cream := Color("efe6d6")
	var soft_ground := ground.lerp(cream, 0.62)
	var soft_accent := accent.lerp(cream, 0.5)
	var center := soft_ground.lerp(cream, 0.25)
	var image := Image.create(W, H, false, Image.FORMAT_RGBA8)
	for y in H:
		for x in W:
			var edge := mini(mini(x, W - 1 - x), mini(y, H - 1 - y))
			var color := soft_ground
			if edge < 2:
				color = soft_accent
			elif edge == 3:
				color = cream
			else:
				var d: int = absi(x - W / 2) + absi(y - H / 2) * 2
				if d < 7:
					color = center
				elif d < 9:
					color = soft_accent.lerp(soft_ground, 0.4)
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
