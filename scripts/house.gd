@tool
extends Node3D
## Evin zeminlerini ve duvarlarını aşağıdaki plandan üretir. Ölçüler metredir.
## Planı değiştirdikten sonra sahneyi kapatıp açınca editörde güncellenir.

const Surfaces := preload("res://scripts/surfaces.gd")

const TILED := ["Banyo", "Banyo 2", "WC", "Mutfak", "Komşu banyo", "Komşu mutfak"]
const STONE := ["Balkon", "Kiler", "Sahanlık", "Çamaşır"]
const HALLS := ["Antre", "Komşu antre", "Komşu hol"] # bej seramik; sofa ahşaptır
# Türkiye'deki dairelerden: kızıl kahve parke, bej karo, kırık beyaz duvar, bal rengi
# ahşap doğrama, beyaz çelik kapı ve antrasit kasa.
const PARQUET := Color("7c4630") # geniş, koyu ahşap döşeme
const HALL_TILE := Color("c7a083")
const PAINT := Color("eee7d8")
const TRIM := Color("f7f4ee")
const HONEY := Color("a65f2a")
const ANTHRACITE := Color("2f3136")
const STEEL_WHITE := Color("ecebe6")
const BRASS := Color("cda349")
# Açılıp kapanan yatak odası kapıları: ad: [menteşe (x, z), kanat genişliği].
# Kapalıyken kanat menteşeden +x yönüne uzanır; açılınca 180° dönüp holde duvara yaslanır.
const ROOM_DOORS := {
	"Oda 2": [Vector2(6.57, 4.31), 1.06],
	"Oda 3": [Vector2(8.97, 4.31), 1.06],
	"Oda 4": [Vector2(11.27, 4.31), 1.06],
}
const DOOR_HEIGHT := 1.55
const DOOR_SECONDS := 0.6

var _room_doors := {} # ad: menteşe düğümü
var _front_door: Node3D
var _elevator_doors: Array[Node3D] = []
var elevator_floor: Label3D
var front_door_open := true
var _closed := {} # ad: kapalı mı
## Kapısı kapalı olduğu için yürünemeyen komşu daire (oda adları bununla başlar).
## Nermin Hanım'ın dairesi bizimkinden büyüktür: 16,5 x 11 m.
const NEIGHBOUR := "Komşu"
const NEIGHBOUR_DOOR := Vector3(7.1, 0.0, 14.2)

# Sıcak ampul ışıkları: [x, z, güç]
const LAMPS := [
	[1.8, 1.8, 0.7], [6.7, 1.6, 0.5], [9.5, 2.0, 0.5], [12.6, 2.0, 0.7], [6.0, 4.8, 0.5],
	[2.4, 8.4, 0.9], [9.7, 9.7, 0.5], [12.7, 8.4, 0.6], [7.2, 8.4, 0.4],
	[7.4, 12.8, 0.4], [2.5, 16.6, 0.8], [12.0, 17.3, 0.9], [6.0, 22.6, 0.6],
]
const WALL_HEIGHT := 2.2
const INNER_WALL_HEIGHT := 1.6 # İç duvarlar biraz kısa, odalar görünsün.
const LOW_WALL_HEIGHT := 0.35 # Öndeki duvar kısa, içerisi görünsün.
const RAILING_HEIGHT := 0.9
const WALL_THICKNESS := 0.15

# Eski Balkan evinden esinlenen öğrenci evi: ortada kıvrılan "sofa" (hol), çevresinde küçük ve
# düzensiz odalar, sokağa taşan cumba, girişte geniş bir antre.
# Aynı adlı birkaç dikdörtgen birlikte L ya da zikzak biçimli tek bir mekândır.
# [ad, x, z, genişlik, derinlik, zemin rengi]
const ROOMS := [
	["Oda 1", 0.0, 0.0, 3.6, 3.8, Color("c98f8f")], # L biçimli, yüklük girintili
	["Oda 1", 0.0, 3.8, 2.0, 0.8, Color("c98f8f")],
	["Banyo 2", 3.6, 0.0, 1.6, 2.8, Color("a9d3d6")],
	["Oda 2", 5.2, 0.0, 3.0, 4.2, Color("8fa9c9")],
	["Cumba", 6.0, -0.8, 2.2, 0.8, Color("8fa9c9")],
	["Oda 3", 8.2, 0.0, 2.6, 4.2, Color("9cc29a")],
	["Oda 4", 10.8, 0.0, 3.7, 4.2, Color("c4a3cf")], # en büyük oda, L biçimli
	["Oda 4", 12.8, 4.2, 1.7, 1.4, Color("c4a3cf")],
	["Hol", 3.6, 2.8, 1.6, 1.8, Color("a17c58")],
	["Hol", 2.0, 3.8, 1.6, 0.8, Color("a17c58")],
	["Hol", 5.2, 4.2, 3.0, 0.4, Color("a17c58")],
	["Hol", 8.2, 4.2, 2.6, 0.4, Color("a17c58")],
	["Hol", 0.0, 4.6, 10.8, 1.0, Color("a17c58")],
	["Hol", 10.8, 4.2, 2.0, 1.4, Color("a17c58")],
	["Salon", 0.0, 5.6, 4.6, 5.4, Color("b58a5e")],
	["Salon", 4.6, 5.6, 1.4, 5.4, Color("b58a5e")], # eski çamaşır nişi salona katıldı
	["Antre", 6.0, 5.6, 2.4, 5.4, Color("a17c58")],
	["Banyo", 8.4, 5.6, 2.6, 2.8, Color("a9d3d6")],
	["Antre", 8.4, 8.4, 2.6, 2.6, Color("a17c58")], # girişin sağı (eski misafir odası)
	["Mutfak", 11.0, 5.6, 3.5, 5.4, Color("d9c89a")],
	["Balkon", -1.5, 6.4, 1.5, 4.4, Color("8d8d8d")],
	["Balkon", 14.5, 7.6, 1.5, 3.4, Color("8d8d8d")], # mutfak balkonu
	# Apartman sahanlığı (solda merdiven boşluğu) ve karşı daire
	["Sahanlık", 5.2, 11.0, 6.2, 3.2, Color("a9a29a")],
	["Sahanlık", 3.0, 11.0, 2.2, 0.8, Color("a9a29a")], # merdivenin başı
	["Komşu oturma", -1.0, 14.2, 7.0, 4.8, Color("b58a5e")],
	["Komşu antre", 6.0, 14.2, 2.4, 4.8, Color("a17c58")],
	["Komşu salon", 8.4, 14.2, 7.1, 6.3, Color("b58a5e")],
	["Komşu hol", -1.0, 19.0, 9.4, 1.5, Color("a17c58")],
	["Komşu yatak 1", -1.0, 20.5, 5.0, 4.7, Color("b58a5e")],
	["Komşu yatak 2", 4.0, 20.5, 4.4, 4.7, Color("b58a5e")],
	["Komşu banyo", 8.4, 20.5, 2.8, 4.7, Color("a9d3d6")],
	["Komşu mutfak", 11.2, 20.5, 4.3, 4.7, Color("d9c89a")],
]

# [başlangıç, bitiş] noktaları dış duvardaki pencerelerdir.
const WINDOWS := [
	[Vector2(1.2, 0), Vector2(2.4, 0)],
	[Vector2(4.0, 0), Vector2(4.8, 0)],
	[Vector2(6.35, -0.8), Vector2(7.85, -0.8)], # cumba
	[Vector2(6.0, -0.65), Vector2(6.0, -0.15)],
	[Vector2(8.2, -0.65), Vector2(8.2, -0.15)],
	[Vector2(9.0, 0), Vector2(10.2, 0)],
	[Vector2(12.4, 0), Vector2(13.4, 0)],
	[Vector2(0, 1.2), Vector2(0, 2.4)],
	[Vector2(0, 6.0), Vector2(0, 7.2)],
	[Vector2(14.5, 0.8), Vector2(14.5, 2.0)],
	[Vector2(14.5, 6.0), Vector2(14.5, 7.2)],
]

# [başlangıç, bitiş, yükseklik, kapılar]
# Kapı: Vector2(duvarın başından kapı ortasına uzaklık, kapı genişliği)
var _walls := [
	# Dış duvarlar ve cumba
	[Vector2(0, 0), Vector2(6.0, 0), WALL_HEIGHT, []],
	[Vector2(6.0, 0), Vector2(6.0, -0.8), WALL_HEIGHT, []],
	[Vector2(6.0, -0.8), Vector2(8.2, -0.8), WALL_HEIGHT, []],
	[Vector2(8.2, -0.8), Vector2(8.2, 0), WALL_HEIGHT, []],
	[Vector2(8.2, 0), Vector2(14.5, 0), WALL_HEIGHT, []],
	[Vector2(0, 0), Vector2(0, 11), WALL_HEIGHT, [Vector2(8.6, 1.4)]], # salon balkon kapısı
	[Vector2(14.5, 0), Vector2(14.5, 11), WALL_HEIGHT, [Vector2(9.3, 0.9)]], # mutfak balkon kapısı
	[Vector2(0, 11), Vector2(14.5, 11), LOW_WALL_HEIGHT, [Vector2(7.1, 1.1)]], # giriş kapısı
	# Oda 1 (yüklük girintisiyle) ve küçük banyo
	[Vector2(3.6, 0), Vector2(3.6, 3.8), INNER_WALL_HEIGHT, []],
	[Vector2(2.0, 3.8), Vector2(3.6, 3.8), INNER_WALL_HEIGHT, [Vector2(0.8, 1.15)]],
	[Vector2(2.0, 3.8), Vector2(2.0, 4.6), INNER_WALL_HEIGHT, []],
	[Vector2(0, 4.6), Vector2(2.0, 4.6), INNER_WALL_HEIGHT, []],
	[Vector2(3.6, 2.8), Vector2(5.2, 2.8), INNER_WALL_HEIGHT, [Vector2(0.8, 1.15)]],
	[Vector2(5.2, 0), Vector2(5.2, 4.2), INNER_WALL_HEIGHT, []],
	# Diğer yatak odaları, farklı derinliklerde
	[Vector2(5.2, 4.2), Vector2(8.2, 4.2), INNER_WALL_HEIGHT, [Vector2(1.9, 1.15)]],
	[Vector2(8.2, 0), Vector2(8.2, 4.2), INNER_WALL_HEIGHT, []],
	[Vector2(8.2, 4.2), Vector2(10.8, 4.2), INNER_WALL_HEIGHT, [Vector2(1.3, 1.15)]],
	[Vector2(10.8, 0), Vector2(10.8, 4.2), INNER_WALL_HEIGHT, []],
	[Vector2(10.8, 4.2), Vector2(12.8, 4.2), INNER_WALL_HEIGHT, [Vector2(1.0, 1.15)]], # Oda 4
	[Vector2(12.8, 4.2), Vector2(12.8, 5.6), INNER_WALL_HEIGHT, []],
	# Sofanın önü
	[Vector2(0, 5.6), Vector2(4.6, 5.6), INNER_WALL_HEIGHT, [Vector2(3.4, 1.35)]], # salon
	[Vector2(4.6, 5.6), Vector2(6.0, 5.6), INNER_WALL_HEIGHT, []],
	[Vector2(8.4, 5.6), Vector2(11.0, 5.6), INNER_WALL_HEIGHT, [Vector2(1.3, 1.15)]], # banyo
	[Vector2(11.0, 5.6), Vector2(14.5, 5.6), INNER_WALL_HEIGHT, [Vector2(0.95, 1.25)]], # mutfak
	# Salon ile antre arası (salon kapısı antrede)
	[Vector2(6.0, 5.6), Vector2(6.0, 11), INNER_WALL_HEIGHT, [Vector2(4.0, 1.3)]],
	# Giriş tarafı: banyo
	[Vector2(8.4, 5.6), Vector2(8.4, 8.4), INNER_WALL_HEIGHT, []],
	[Vector2(8.4, 8.4), Vector2(11.0, 8.4), INNER_WALL_HEIGHT, []],
	[Vector2(11.0, 5.6), Vector2(11.0, 11), INNER_WALL_HEIGHT, []],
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
	[Vector2(5.2, 11.8), Vector2(5.2, 14.2), RAILING_HEIGHT, []],
	[Vector2(4.1, 11.8), Vector2(5.2, 11.8), RAILING_HEIGHT, []], # alt kolun üstü boşluk
	# Karşı daire: dış duvarlar (sahanlık tarafı alçak, sahanlık görünsün)
	[Vector2(-1.0, 14.2), Vector2(15.5, 14.2), 0.55, [Vector2(8.1, 1.1)]],
	[Vector2(-1.0, 14.2), Vector2(-1.0, 25.2), INNER_WALL_HEIGHT, []],
	[Vector2(15.5, 14.2), Vector2(15.5, 25.2), INNER_WALL_HEIGHT, []],
	[Vector2(-1.0, 25.2), Vector2(15.5, 25.2), LOW_WALL_HEIGHT, []],
	# Antrenin iki yanı: oturma odası ve salon kapıları
	[Vector2(6.0, 14.2), Vector2(6.0, 19.0), INNER_WALL_HEIGHT, [Vector2(2.6, 1.4)]],
	[Vector2(8.4, 14.2), Vector2(8.4, 20.5), INNER_WALL_HEIGHT, [Vector2(2.6, 1.6)]],
	# Hol
	[Vector2(-1.0, 19.0), Vector2(6.0, 19.0), INNER_WALL_HEIGHT, []],
	[Vector2(-1.0, 20.5), Vector2(15.5, 20.5), INNER_WALL_HEIGHT,
		[Vector2(4.0, 1.0), Vector2(6.6, 1.0), Vector2(10.8, 1.0), Vector2(13.4, 1.1)]],
	[Vector2(4.0, 20.5), Vector2(4.0, 25.2), INNER_WALL_HEIGHT, []],
	[Vector2(8.4, 20.5), Vector2(8.4, 25.2), INNER_WALL_HEIGHT, []],
	[Vector2(11.2, 20.5), Vector2(11.2, 25.2), INNER_WALL_HEIGHT, []],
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
	_add_room_doors()
	_add_balcony_door()
	_add_timber()
	_add_stairs()
	_add_elevator()
	for lamp in LAMPS:
		var light := OmniLight3D.new()
		light.position = Vector3(lamp[0], 1.9, lamp[1])
		light.light_color = Color("ffc480")
		light.light_energy = lamp[2] * 1.5
		light.omni_range = 4.2
		add_child(light)


## Yatak odası kapısını açar ya da kapatır (ROOM_DOORS içindeki ad).
func set_room_door(room: String, open: bool) -> void:
	_closed[room] = not open
	var hinge: Node3D = _room_doors[room]
	create_tween().tween_property(hinge, "rotation:y", PI if open else 0.0, DOOR_SECONDS) \
		.set_trans(Tween.TRANS_SINE)


## Sahanlıktaki asansörün kapıları (iki kanat yana kayar).
func set_elevator_doors(open: bool) -> void:
	var tween := create_tween().set_parallel()
	for i in _elevator_doors.size():
		var side := -1.0 if i == 0 else 1.0
		var x := 10.65 + side * (0.62 if open else 0.2)
		tween.tween_property(_elevator_doors[i], "position:x", x, 0.9).set_trans(Tween.TRANS_SINE)


## Daire giriş kapısını açar (içeri doğru 90°) ya da kapatır.
func set_front_door(open: bool) -> void:
	front_door_open = open
	create_tween().tween_property(_front_door, "rotation:y", -PI / 2.0 if open else 0.0, 1.1) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## Kapıların kapladığı yer (yürüme engeli): kapalı kapılar ve açık giriş kapısının kanadı.
func closed_door_areas() -> Array[Rect2]:
	var areas: Array[Rect2] = []
	if front_door_open:
		areas.append(Rect2(7.6, 10.0, 0.14, 1.03))
	else:
		areas.append(Rect2(6.5, 10.93, 1.2, 0.2))
	for room: String in ROOM_DOORS:
		if _closed.get(room, false):
			var hinge: Vector2 = ROOM_DOORS[room][0]
			areas.append(Rect2(hinge.x, hinge.y - 0.12, ROOM_DOORS[room][1], 0.24))
	return areas


## Komşu kapısını açar ya da kapatır.
func open_neighbour_door(open: bool) -> void:
	var tween := create_tween()
	tween.tween_property(get_node("NeighbourDoor"), "rotation:y", -1.7 if open else 0.0, 0.5)


## Fotoğraftaki renklerin pastel yüzünden kaybolmaması için işaretlenmiş malzeme.
func _true(kind: String, color: Color) -> StandardMaterial3D:
	var material := Surfaces.material(kind, color)
	material.set_meta("true_color", true)
	return material


func _add_doors() -> void:
	var frame := _true("grain", ANTHRACITE)
	var steel := _true("plaster", STEEL_WHITE)
	var gold := _true("grain", BRASS)
	var wood := _true("grain", Color("6b3a22"))
	# Daire girişi: antrasit kasa ve içi beyaz çelik kapı, sahanlığa açık
	for x: float in [6.52, 7.68]:
		_add_box(Vector3(x, 0.7, 11.0), Vector3(0.11, 1.4, 0.22), frame)
	# Kanat menteşesinden içeri açılır; kapalıyken kapı boşluğunu doldurur (başta kilitli).
	_front_door = Node3D.new()
	_front_door.name = "FrontDoor"
	_front_door.position = Vector3(7.66, 0, 11.03)
	_front_door.rotation.y = -PI / 2.0 # açık, içeri doğru
	add_child(_front_door)
	var leaf := [_add_box(Vector3(-0.53, 0.68, 0), Vector3(1.0, 1.34, 0.09), frame, _front_door),
		_add_box(Vector3(-0.53, 0.68, -0.07), Vector3(0.88, 1.22, 0.06), steel, _front_door), # iç yüz beyaz
		_add_box(Vector3(-0.53, 0.68, 0.05), Vector3(0.88, 1.22, 0.02), frame, _front_door)]
	for y: float in [1.1, 0.62, 0.32]: # kilitler
		leaf.append(_add_box(Vector3(-0.9, y, -0.12), Vector3(0.08, 0.08, 0.06), frame, _front_door))
	for side: float in [-0.14, 0.09]: # iki yanda kol
		leaf.append(_add_box(Vector3(-0.85, 0.82, side), Vector3(0.18, 0.07, 0.06), gold, _front_door))
	leaf.append(_add_box(Vector3(-0.53, 1.04, -0.12), Vector3(0.06, 0.06, 0.05), gold, _front_door)) # dürbün
	for part: Node in leaf:
		part.set_meta("door", true)

	for x: float in [6.52, 7.68]:
		_add_box(Vector3(x, 0.55, 14.2), Vector3(0.13, 1.1, 0.22), frame)
	# Komşu kapısı menteşesinden döner.
	var hinge := Node3D.new()
	hinge.name = "NeighbourDoor"
	hinge.position = Vector3(6.58, 0, 14.2)
	add_child(hinge)
	_add_box(Vector3(0.52, 0.5, 0), Vector3(1.02, 0.98, 0.09), wood, hinge)
	_add_box(Vector3(0.88, 0.52, -0.08), Vector3(0.1, 0.1, 0.09), gold, hinge)
	_add_box(Vector3(0.52, 0.8, -0.06), Vector3(0.36, 0.13, 0.05), gold, hinge) # isimlik


## Bal rengi, buzlu camlı oda kapıları. Başta kapalıdır; hikâye açar.
func _add_room_doors() -> void:
	var wood := _true("grain", HONEY)
	var glass := _true("plaster", Color("bcd3d6"))
	var gold := _true("grain", BRASS)
	for room: String in ROOM_DOORS:
		var at: Vector2 = ROOM_DOORS[room][0]
		var width: float = ROOM_DOORS[room][1]
		var hinge := Node3D.new()
		hinge.name = "Door " + room
		hinge.position = Vector3(at.x, 0, at.y)
		add_child(hinge)
		_room_doors[room] = hinge
		_closed[room] = false
		hinge.rotation.y = PI # açık, holde duvara yaslı
		var parts := [_add_box(Vector3(width / 2.0, 0.74, 0), Vector3(width - 0.04, 1.48, 0.06), wood, hinge),
			_add_box(Vector3(width / 2.0, 0.86, 0), Vector3(0.36, 0.95, 0.09), glass, hinge)]
		for side: float in [-0.07, 0.07]:
			parts.append(_add_box(Vector3(width - 0.14, 0.72, side), Vector3(0.07, 0.07, 0.07), gold, hinge))
		for part: Node in parts:
			part.set_meta("door", true) # yürüme engeli closed_door_areas() ile hesaplanır


func _sized(direction: Vector2, length: float, height: float, thickness: float) -> Vector3:
	if absf(direction.x) > absf(direction.y):
		return Vector3(length, height, thickness)
	return Vector3(thickness, height, length)


## Salon balkon kapısı: ahşap çerçeveli camlı kanat balkona açılır.
func _add_balcony_door() -> void:
	var wood := _true("grain", Color("7a3f22"))
	var glass := _true("plaster", Color("a9cbdc"))
	_add_box(Vector3(-0.38, 0.76, 7.9), Vector3(0.68, 1.52, 0.07), wood)
	for y: float in [1.05, 0.45]:
		_add_box(Vector3(-0.38, y, 7.9), Vector3(0.5, 0.5, 0.1), glass)


## Eski Balkan evi: köşelerde koyu ahşap dikmeler, cumbanın altında payandalar ve kepenkler.
func _add_timber() -> void:
	var timber := _true("grain", Color("5a3524"))
	var shutter := _true("grain", Color("4f7f7a"))
	for post: Vector2 in [Vector2(0, 0), Vector2(5.2, 0), Vector2(6.0, -0.8), Vector2(8.2, -0.8), Vector2(10.8, 0), Vector2(14.5, 0), Vector2(0, 5.0), Vector2(14.5, 5.0), Vector2(0, 11), Vector2(14.5, 11)]:
		_add_box(Vector3(post.x, WALL_HEIGHT / 2.0, post.y), Vector3(0.2, WALL_HEIGHT + 0.12, 0.2), timber)
	# Cumbanın ahşap payandaları
	for x: float in [6.2, 7.1, 8.0]:
		var brace := _add_box(Vector3(x, -0.42, -0.36), Vector3(0.12, 0.12, 0.9), timber)
		brace.rotation_degrees.x = -42
	# Arka pencerelerin kepenkleri (dışta, iki yana açık)
	for window: Array in [[1.2, 2.4], [9.0, 10.2], [12.4, 13.4]]:
		for side: Array in [[window[0], -0.2], [window[1], 0.2]]:
			_add_box(Vector3(side[0] + side[1], 1.3, -0.13), Vector3(0.28, 0.96, 0.07), shutter)

## Aşağı inen ahşap merdiven: basamaklar sahanlıktan uzaklaştıkça alçalır.
## U biçimli merdiven, sahanlığın solundaki boşlukta: merdivenin başından üst kol kameraya doğru
## iner, ara sahanlıkta döner, alt kol geri gelip bir alt katın sahanlığına (bizimkinin altına) iner.
func _add_stairs() -> void:
	var wood := _true("grain", Color("8a5a38"))
	var stone := _true("plaster", Color("a9a29a"))
	var timber := _true("grain", Color("5a3524"))
	const RISE := 0.25 # 12 basamak x 0.25 = bir kat (3 m)
	const RUN := 0.27
	const STEPS := 6
	const START := 11.8 # merdivenin başı (kat seviyesindeki düzlük z 11.0 - 11.8)
	var turn := START + RUN * STEPS
	var mid := -RISE * STEPS
	# Basamaklar dolu bir gövdeye oturur (alt katın tabanına kadar): aradan aşağıdaki sokak görünmesin.
	const BASE := -3.2
	var step := func(x: float, top: float, z: float, depth: float, width: float, material: Material) -> void:
		_add_box(Vector3(x, (top + BASE) / 2.0, z), Vector3(width, top - BASE, depth), material)
	for i in STEPS: # üst kol
		step.call(3.55, -RISE * (i + 1), START + RUN * (i + 0.5), RUN + 0.02, 1.0, wood)
	step.call(4.1, mid, (turn + 14.2) / 2.0, 14.2 - turn, 2.2, stone) # ara sahanlık
	for i in STEPS: # alt kol
		step.call(4.65, mid - RISE * (i + 1), turn - RUN * (i + 0.5), RUN + 0.02, 1.0, wood)
	# İki kolun arasında korkuluk: babalar üst kolun basamaklarına oturur, küpeşte eğimli
	for i in STEPS:
		var z := START + RUN * (i + 0.5)
		_add_box(Vector3(4.1, -RISE * (i + 1) + 0.45, z), Vector3(0.07, 0.9, 0.07), timber)
	var length := Vector2(turn - START, RISE * STEPS).length()
	var rail := _add_box(Vector3(4.1, mid / 2.0 + 0.92, (START + turn) / 2.0), Vector3(0.08, 0.08, length), timber)
	rail.rotation.x = atan2(RISE * STEPS, turn - START)
	# Sahanlık tarafındaki korkuluk babaları
	for i in 5:
		_add_box(Vector3(5.2, 0.45, 11.9 + i * 0.55), Vector3(0.08, 0.9, 0.08), timber)

## Sahanlığın sağ arkasında asansör; kapısı kameraya (sahanlığa) bakar.
func _add_elevator() -> void:
	var shaft := _true("plaster", Color("d9cdbd"))
	var frame := _true("grain", Color("8a8e98"))
	var steel := _true("plaster", Color("bfc3cb"))
	# Kuyu arkada; önde iki pervaz ve üst kasa arasında kabin girintisi (Demet orada durabilsin).
	_add_box(Vector3(10.65, 1.1, 11.635), Vector3(1.5, 2.2, 0.93), shaft)
	var inside := StandardMaterial3D.new()
	inside.albedo_color = Color("6a6674")
	inside.set_meta("keep", true)
	_add_box(Vector3(10.65, 1.0, 12.11), Vector3(0.9, 2.0, 0.01), inside)
	for x: float in [10.05, 11.25]:
		_add_box(Vector3(x, 1.1, 12.33), Vector3(0.3, 2.2, 0.46), frame)
	_add_box(Vector3(10.65, 2.1, 12.33), Vector3(0.9, 0.2, 0.46), frame)
	for side: float in [-1.0, 1.0]:
		var panel := Node3D.new()
		panel.position = Vector3(10.65 + side * 0.2, 0, 12.6)
		panel.add_to_group("moving")
		add_child(panel)
		_add_box(Vector3(0, 0.98, 0), Vector3(0.41, 1.96, 0.04), steel, panel)
		_elevator_doors.append(panel)
	_add_box(Vector3(10.65, 2.1, 12.575), Vector3(0.36, 0.16, 0.03), _true("plaster", Color("2e2c34")))
	elevator_floor = Label3D.new()
	elevator_floor.text = "6"
	elevator_floor.font = load("res://assets/fonts/Marcellus-Regular.ttf")
	elevator_floor.font_size = 64
	elevator_floor.pixel_size = 0.0055
	elevator_floor.position = Vector3(10.65, 2.1, 12.6)
	elevator_floor.modulate = Color("ff9a5a")
	elevator_floor.shaded = false
	add_child(elevator_floor)
	_add_box(Vector3(9.85, 1.05, 12.2), Vector3(0.03, 0.2, 0.1), steel) # çağırma düğmesi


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
	# Ahşap doğrama: alt ve üst kayıt, iki yan ve orta dikme
	var wood := _true("grain", Color("7a3f22"))
	var direction := from.direction_to(to)
	var length := from.distance_to(to)
	for y: float in [0.84, 1.76]:
		_add_box(Vector3(center.x, y, center.y), _sized(direction, length + 0.1, 0.09, 0.34), wood)
	for offset: float in [-0.5, 0.0, 0.5]:
		var at := center + direction * length * offset
		_add_box(Vector3(at.x, 1.3, at.y), _sized(direction, 0.08, 0.96, 0.34), wood)


func _add_room(room_name: String, area: Rect2, color: Color) -> void:
	var center := area.get_center()
	var floor_material: StandardMaterial3D
	if room_name in TILED:
		floor_material = Surfaces.material("tiles", color)
		floor_material.set_meta("pattern", 2)
	elif room_name in HALLS:
		floor_material = _true("tiles", HALL_TILE)
		floor_material.set_meta("pattern", 2)
	elif room_name in STONE:
		floor_material = Surfaces.material("stone", color)
	else:
		floor_material = _true("planks", PARQUET)
		floor_material.set_meta("pattern", 1)
	_add_box(Vector3(center.x, -0.05, center.y), Vector3(area.size.x, 0.1, area.size.y), floor_material)


func _add_wall(from: Vector2, to: Vector2, height: float, doors: Array) -> void:
	var length := from.distance_to(to)
	var start := 0.0
	for door: Vector2 in doors:
		_add_wall_piece(from, to, start, door.x - door.y / 2.0, height)
		start = door.x + door.y / 2.0
		if height >= INNER_WALL_HEIGHT:
			_add_casing(from, to, door)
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
	_add_box(Vector3(center.x, height / 2.0, center.y), size, _true("plaster", PAINT))
	# Üstte beyaz kartonpiyer, altta süpürgelik
	_add_box(Vector3(center.x, height + 0.03, center.y), Vector3(size.x + 0.09, 0.07, size.z + 0.09),
		_true("plaster", TRIM))
	if height >= 1.0:
		_add_box(Vector3(center.x, 0.065, center.y), Vector3(size.x + 0.11, 0.13, size.z + 0.11),
			_true("grain", Color("b98764")))


## Geniş ahşap kapı kasası: iki pervaz ve üst başlık.
func _add_casing(from: Vector2, to: Vector2, door: Vector2) -> void:
	var wood := _true("grain", HONEY)
	var direction := from.direction_to(to)
	for side: float in [-1.0, 1.0]:
		# Pervaz açıklığın dışında durur, geçişi daraltmaz.
		var at := from + direction * (door.x + side * (door.y / 2.0 + 0.08))
		_add_box(Vector3(at.x, DOOR_HEIGHT / 2.0 + 0.04, at.y), _sized(direction, 0.09, DOOR_HEIGHT + 0.08, 0.29), wood)
	var middle := from + direction * door.x
	_add_box(Vector3(middle.x, DOOR_HEIGHT + 0.08, middle.y), _sized(direction, door.y + 0.18, 0.11, 0.29), wood)


func _add_box(at: Vector3, size: Vector3, material: Material, parent: Node3D = self) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	parent.add_child(instance)
	return instance
