@tool
extends Node3D
## Evin zeminlerini ve duvarlarını aşağıdaki plandan üretir. Ölçüler metredir.
## Planı değiştirdikten sonra sahneyi kapatıp açınca editörde güncellenir.

const Surfaces := preload("res://scripts/surfaces.gd")

const TILED := ["Banyo", "Banyo 2", "WC", "Mutfak"]
const STONE := ["Balkon", "Kiler", "Sahanlık"]
## Kapısı kapalı olduğu için yürünemeyen komşu daire.
const NEIGHBOUR := "Komşu"
const NEIGHBOUR_DOOR := Vector3(7.1, 0.0, 14.2)
const PLANK := Color("b98a5e")

# Sıcak ampul ışıkları: [x, z, güç]
const LAMPS := [
	[2.2, 2.2, 0.7], [7.8, 2.2, 0.5], [10.8, 2.2, 0.5], [13.3, 2.2, 0.5],
	[3.0, 8.4, 0.9], [12.4, 8.4, 0.6], [7.1, 8.0, 0.4],
	[7.4, 12.8, 0.4], [6.0, 15.6, 0.6],
]

const WALL_HEIGHT := 2.2
const INNER_WALL_HEIGHT := 1.6 # İç duvarlar biraz kısa, odalar görünsün.
const LOW_WALL_HEIGHT := 0.35 # Öndeki duvar kısa, içerisi görünsün.
const RAILING_HEIGHT := 0.9
const WALL_THICKNESS := 0.15

# 4+1 daire: yatak odaları arkada, ortada hol, önde salon, antre, ıslak hacimler ve mutfak.
# [ad, x, z, genişlik, derinlik, zemin rengi]
const ROOMS := [
	["Oda 1", 0.0, 0.0, 4.4, 4.4, Color("c98f8f")], # en büyük oda, 19 m²
	["Banyo 2", 4.4, 0.0, 1.8, 4.4, Color("a9d3d6")], # girişi holden
	["Oda 2", 6.2, 0.0, 3.2, 4.4, Color("8fa9c9")], # 14 m²
	["Oda 3", 9.4, 0.0, 2.8, 4.4, Color("9cc29a")], # 12 m²
	["Oda 4", 12.2, 0.0, 2.3, 4.4, Color("c4a3cf")], # 10 m²
	["Hol", 0.0, 4.4, 14.5, 1.2, Color("a17c58")],
	["Salon", 0.0, 5.6, 6.0, 5.4, Color("b58a5e")],
	["Antre", 6.0, 5.6, 2.2, 5.4, Color("a17c58")],
	["Banyo", 8.2, 5.6, 2.2, 2.4, Color("a9d3d6")],
	["WC", 8.2, 8.0, 2.2, 1.5, Color("bfe0e2")],
	["Kiler", 8.2, 9.5, 2.2, 1.5, Color("b9a58f")],
	["Mutfak", 10.4, 5.6, 4.1, 5.4, Color("d9c89a")],
	["Balkon", -1.5, 6.4, 1.5, 4.4, Color("8d8d8d")],
	["Balkon", 14.5, 7.6, 1.5, 3.4, Color("8d8d8d")], # mutfak balkonu
	# Apartman sahanlığı (solda merdiven boşluğu) ve karşı daire
	["Sahanlık", 5.2, 11.0, 6.2, 3.2, Color("a9a29a")],
	["Sahanlık", 3.0, 13.6, 2.2, 0.6, Color("a9a29a")],
	["Komşu", 3.0, 14.2, 8.4, 2.8, Color("b58a5e")],
]

# [başlangıç, bitiş] noktaları dış duvardaki pencerelerdir.
const WINDOWS := [
	[Vector2(1.3, 0), Vector2(3.1, 0)],
	[Vector2(4.9, 0), Vector2(5.7, 0)],
	[Vector2(7.0, 0), Vector2(8.6, 0)],
	[Vector2(10.1, 0), Vector2(11.5, 0)],
	[Vector2(12.8, 0), Vector2(13.9, 0)],
	[Vector2(0, 1.3), Vector2(0, 3.1)],
	[Vector2(0, 6.0), Vector2(0, 7.2)],
	[Vector2(14.5, 1.3), Vector2(14.5, 3.1)],
	[Vector2(14.5, 6.0), Vector2(14.5, 7.2)],
]

# [başlangıç, bitiş, yükseklik, kapılar]
# Kapı: Vector2(duvarın başından kapı ortasına uzaklık, kapı genişliği)
var _walls := [
	# Dış duvarlar
	[Vector2(0, 0), Vector2(14.5, 0), WALL_HEIGHT, []],
	[Vector2(0, 0), Vector2(0, 11), WALL_HEIGHT, [Vector2(8.6, 1.4)]], # salon balkon kapısı
	[Vector2(14.5, 0), Vector2(14.5, 11), WALL_HEIGHT, [Vector2(9.3, 0.9)]], # mutfak balkon kapısı
	[Vector2(0, 11), Vector2(14.5, 11), LOW_WALL_HEIGHT, [Vector2(7.1, 1.1)]], # giriş kapısı
	# Yatak odaları
	[Vector2(0, 4.4), Vector2(14.5, 4.4), INNER_WALL_HEIGHT,
		[Vector2(3.4, 0.9), Vector2(5.3, 0.9), Vector2(6.9, 0.9), Vector2(10.0, 0.9), Vector2(12.9, 0.9)]],
	[Vector2(4.4, 0), Vector2(4.4, 4.4), INNER_WALL_HEIGHT, []],
	[Vector2(6.2, 0), Vector2(6.2, 4.4), INNER_WALL_HEIGHT, []],
	[Vector2(9.4, 0), Vector2(9.4, 4.4), INNER_WALL_HEIGHT, []],
	[Vector2(12.2, 0), Vector2(12.2, 4.4), INNER_WALL_HEIGHT, []],
	# Holün önü: salon, (antre açık), banyo, mutfak
	[Vector2(0, 5.6), Vector2(6.0, 5.6), INNER_WALL_HEIGHT, [Vector2(4.6, 1.6)]],
	[Vector2(8.2, 5.6), Vector2(14.5, 5.6), INNER_WALL_HEIGHT, [Vector2(1.1, 0.8), Vector2(3.3, 1.1)]],
	[Vector2(6.0, 5.6), Vector2(6.0, 11), INNER_WALL_HEIGHT, []],
	[Vector2(8.2, 5.6), Vector2(8.2, 11), INNER_WALL_HEIGHT, [Vector2(3.15, 0.8)]], # WC kapısı
	[Vector2(8.2, 8.0), Vector2(10.4, 8.0), INNER_WALL_HEIGHT, []],
	[Vector2(8.2, 9.5), Vector2(10.4, 9.5), INNER_WALL_HEIGHT, []],
	[Vector2(10.4, 5.6), Vector2(10.4, 11), INNER_WALL_HEIGHT, [Vector2(4.65, 0.8)]], # kiler kapısı
	# Balkon korkulukları
	[Vector2(-1.5, 6.4), Vector2(0, 6.4), RAILING_HEIGHT, []],
	[Vector2(-1.5, 6.4), Vector2(-1.5, 10.8), RAILING_HEIGHT, []],
	[Vector2(-1.5, 10.8), Vector2(0, 10.8), RAILING_HEIGHT, []],
	[Vector2(14.5, 7.6), Vector2(16, 7.6), RAILING_HEIGHT, []],
	[Vector2(16, 7.6), Vector2(16, 11), RAILING_HEIGHT, []],
	[Vector2(14.5, 11), Vector2(16, 11), RAILING_HEIGHT, []],
	# Sahanlık duvarları ve merdiven korkuluğu
	[Vector2(3.0, 11), Vector2(3.0, 14.2), RAILING_HEIGHT, []],
	[Vector2(11.4, 11), Vector2(11.4, 14.2), RAILING_HEIGHT, []],
	[Vector2(5.2, 11.15), Vector2(5.2, 13.55), RAILING_HEIGHT, []],
	# Karşı daire
	[Vector2(3.0, 14.2), Vector2(11.4, 14.2), 0.55, [Vector2(4.1, 1.1)]], # alçak: sahanlık görünsün
	[Vector2(3.0, 14.2), Vector2(3.0, 17), LOW_WALL_HEIGHT, []],
	[Vector2(11.4, 14.2), Vector2(11.4, 17), LOW_WALL_HEIGHT, []],
	[Vector2(3.0, 17), Vector2(11.4, 17), LOW_WALL_HEIGHT, []],
]


func _ready() -> void:
	for child in get_children():
		child.free()
	for room in ROOMS:
		_add_room(room[0], Rect2(room[1], room[2], room[3], room[4]), room[5])
	for wall in _walls:
		_add_wall(wall[0], wall[1], wall[2], wall[3])
	for window in WINDOWS:
		_add_window(window[0], window[1])
	_add_doors()
	_add_stairs()
	_add_elevator()
	for lamp in LAMPS:
		var light := OmniLight3D.new()
		light.position = Vector3(lamp[0], 1.9, lamp[1])
		light.light_color = Color("ffc480")
		light.light_energy = lamp[2] * 1.5
		light.omni_range = 4.2
		add_child(light)


## Komşu kapısını açar ya da kapatır.
func open_neighbour_door(open: bool) -> void:
	var tween := create_tween()
	tween.tween_property(get_node("NeighbourDoor"), "rotation:y", -1.7 if open else 0.0, 0.5)


func _add_doors() -> void:
	var wood := Surfaces.material("grain", Color("7a4a32"))
	var gold := Surfaces.material("grain", Color("d4a94a"))
	# Daire girişi: kasa ve sahanlığa açılmış kapı kanadı
	for x: float in [6.52, 7.68]:
		_add_box(Vector3(x, 0.68, 11.0), Vector3(0.13, 1.36, 0.22), wood)
	_add_box(Vector3(7.74, 0.65, 11.55), Vector3(0.09, 1.28, 0.95), wood)
	_add_box(Vector3(7.81, 0.66, 11.88), Vector3(0.07, 0.1, 0.1), gold)

	for x: float in [6.52, 7.68]:
		_add_box(Vector3(x, 0.55, 14.2), Vector3(0.13, 1.1, 0.22), wood)
	# Komşu kapısı menteşesinden döner.
	var hinge := Node3D.new()
	hinge.name = "NeighbourDoor"
	hinge.position = Vector3(6.58, 0, 14.2)
	add_child(hinge)
	_add_box(Vector3(0.52, 0.5, 0), Vector3(1.02, 0.98, 0.09), wood, hinge)
	_add_box(Vector3(0.88, 0.52, -0.08), Vector3(0.1, 0.1, 0.09), gold, hinge)
	_add_box(Vector3(0.52, 0.8, -0.06), Vector3(0.36, 0.13, 0.05), gold, hinge) # isimlik


## Aşağı inen merdiven: basamaklar sahanlıktan uzaklaştıkça alçalır.
func _add_stairs() -> void:
	var stone := Surfaces.material("stone", Color("b6aea4"))
	for i in 8:
		var top := -0.19 * (i + 1)
		var height := top + 1.9
		_add_box(Vector3(4.1, top - height / 2.0, 13.45 - i * 0.31), Vector3(2.05, height, 0.31), stone)


func _add_elevator() -> void:
	var shell := Surfaces.material("plaster", Color("d8cfc2"))
	var steel := Surfaces.material("grain", Color("9aa6b4"))
	var dark := Surfaces.material("grain", Color("4c5566"))
	_add_box(Vector3(10.05, 0.9, 11.72), Vector3(1.7, 1.8, 1.15), shell)
	_add_box(Vector3(10.05, 0.76, 12.3), Vector3(1.32, 1.52, 0.07), dark)
	for side: float in [-1.0, 1.0]:
		_add_box(Vector3(10.05 + side * 0.31, 0.73, 12.35), Vector3(0.58, 1.42, 0.07), steel)
	_add_box(Vector3(9.12, 0.85, 12.3), Vector3(0.14, 0.26, 0.08), dark) # çağırma düğmesi
	var light := StandardMaterial3D.new()
	light.albedo_color = Color("ffb04a")
	light.emission_enabled = true
	light.emission = Color("ffb04a")
	_add_box(Vector3(9.12, 0.9, 12.36), Vector3(0.07, 0.07, 0.05), light)
	_add_box(Vector3(10.05, 1.66, 12.32), Vector3(0.36, 0.13, 0.07), light) # kat göstergesi


func _add_window(from: Vector2, to: Vector2) -> void:
	var center := (from + to) / 2.0
	# Duvardan biraz taşar, iki yüzden de görünür.
	var size := Vector3(WALL_THICKNESS + 0.12, 0.9, WALL_THICKNESS + 0.12)
	if absf(to.x - from.x) > absf(to.y - from.y):
		size.x = from.distance_to(to)
	else:
		size.z = from.distance_to(to)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("5d8fc0")
	glass.metallic = 0.6
	glass.roughness = 0.08
	# Pencereden gün batımı görünür.
	glass.emission_enabled = true
	glass.emission = Color("6a4a90")
	glass.emission_energy_multiplier = 0.5
	_add_box(Vector3(center.x, 1.3, center.y), size, glass)


func _add_room(room_name: String, area: Rect2, color: Color) -> void:
	var center := area.get_center()
	var floor_material: Material
	if room_name in TILED:
		floor_material = Surfaces.material("tiles", color)
	elif room_name in STONE:
		floor_material = Surfaces.material("stone", color)
	else:
		# Parke; yatak odalarında odanın rengi hafifçe karışır.
		var mix := 0.3 if room_name.begins_with("Oda") else 0.0
		floor_material = Surfaces.material("planks", PLANK.lerp(color, mix))
	_add_box(Vector3(center.x, -0.05, center.y), Vector3(area.size.x, 0.1, area.size.y), floor_material)


func _add_wall(from: Vector2, to: Vector2, height: float, doors: Array) -> void:
	var length := from.distance_to(to)
	var start := 0.0
	for door: Vector2 in doors:
		_add_wall_piece(from, to, start, door.x - door.y / 2.0, height)
		start = door.x + door.y / 2.0
	_add_wall_piece(from, to, start, length, height)


func _add_wall_piece(from: Vector2, to: Vector2, start: float, end: float, height: float) -> void:
	if end - start <= 0.01:
		return
	var direction := from.direction_to(to)
	var center := from + direction * (start + end) / 2.0
	var length := end - start + WALL_THICKNESS
	var size := Vector3(WALL_THICKNESS, height, WALL_THICKNESS)
	if absf(direction.x) > absf(direction.y):
		size.x = length
	else:
		size.z = length
	_add_box(Vector3(center.x, height / 2.0, center.y), size,
		Surfaces.material("plaster", Color("e9ddca")))
	# Duvarın üstündeki koyu şerit derinlik verir.
	_add_box(Vector3(center.x, height + 0.02, center.y), Vector3(size.x + 0.02, 0.04, size.z + 0.02),
		Surfaces.material("grain", Color("6e4c34")))


func _add_box(at: Vector3, size: Vector3, material: Material, parent: Node3D = self) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	parent.add_child(instance)
