@tool
extends Node3D
## Eşyalar: Kenney Furniture Kit modelleri (CC0, assets/furniture/License.txt).
## Konumlar house.gd planıyla aynı ölçüdedir (metre). Her eşya kapladığı alanın
## sol üst köşesinden (x, z) verilir; z küçüldükçe evin arkasına gider.

# Eşyanın sırtının (arkasının) baktığı duvar.
const BACK := 0.0
const LEFT := 90.0
const FRONT := 180.0
const RIGHT := 270.0

const Surfaces := preload("res://scripts/surfaces.gd")

# Bu modellerde ahşap olmayan açık yüzeyler kumaştır.
const SOFT := ["bed", "lounge", "rug", "chair", "bear"]
# Bunlar parlak porselen ya da metaldir.
const GLOSSY := ["toilet", "bathroomSink", "bathtub", "shower", "washer", "kitchen", "hood", "toaster"]

const DERYA := Color("b8434a")
const ELIF := Color("3f6db0")
const ZEYNEP := Color("4b8a52")
const MELIS := Color("8a4fa8")
const LIVING := Color("4f7d8a")


func _ready() -> void:
	for child in get_children():
		child.free()
	_bedrooms()
	_living_room()
	_wet_rooms()
	_kitchen()
	_other()
	_landing_and_neighbour()


func _landing_and_neighbour() -> void:
	_put("rugDoormat", 6.65, 11.12, 1.9, BACK, 0.0, Color("8a6a4a"))
	_put("rugDoormat", 6.65, 13.55, 1.9, BACK, 0.0, Color("8a4a52"))
	_put("pottedPlant", 8.35, 13.6, 1.4)
	_neighbour_flat()


## Nermin Hanım'ın büyük dairesi.
func _neighbour_flat() -> void:
	var plum := Color("8a5a7a")
	var rose := Color("a86a7a")
	# Oturma odası
	_put("rugRounded", 0.6, 15.6, 2.0, BACK, 0.0, rose)
	_put("cabinetTelevision", 1.0, 14.35, 2.2)
	_put("televisionModern", 1.2, 14.45, 2.0, BACK, 0.68)
	_put("tableCoffee", 1.2, 16.2, 2.0)
	_put("loungeSofa", 0.8, 17.4, 2.3, FRONT, 0.0, plum)
	_put("loungeChair", 3.9, 16.0, 2.0, RIGHT, 0.0, plum)
	_put("lampRoundFloor", -0.75, 18.1, 2.0)
	_put("pottedPlant", 5.2, 18.1, 2.0)
	# Antre
	_put("coatRackStanding", 6.15, 18.2, 1.8)
	_put("rugDoormat", 6.65, 14.4, 1.9, BACK, 0.0, Color("8a6a4a"))
	# Salon: koltuk takımı, yemek masası, vitrin
	_put("rugRectangle", 9.2, 15.2, 2.2, BACK, 0.0, rose)
	_put("loungeSofa", 9.4, 14.4, 2.4, BACK, 0.0, plum)
	_put("tableCoffee", 9.9, 15.8, 2.0)
	_put("loungeChair", 9.0, 17.2, 2.0, LEFT, 0.0, plum)
	_put("table", 12.7, 16.4, 2.4, LEFT)
	for z in [16.6, 17.6]:
		_put("chairCushion", 12.2, z, 2.0, LEFT, 0.0, rose)
		_put("chairCushion", 13.9, z, 2.0, RIGHT, 0.0, rose)
	_put("bookcaseClosedWide", 14.9, 14.6, 2.0, RIGHT)
	_put("bookcaseClosedDoors", 14.9, 18.6, 2.0, RIGHT)
	_put("pottedPlant", 8.6, 19.8, 2.0)
	# Yatak odaları
	_put("bedDouble", -0.85, 21.8, 2.0, LEFT, 0.0, plum)
	_put("bookcaseClosedDoors", 3.4, 23.0, 2.0, RIGHT)
	_put("rugRound", 1.6, 22.6, 1.7, BACK, 0.0, rose)
	_put("bedSingle", 4.2, 22.6, 1.9, LEFT, 0.0, rose)
	_put("desk", 6.6, 24.3, 1.8, FRONT)
	# Banyo
	_put("bathtub", 10.2, 22.4, 1.6, RIGHT)
	_put("bathroomSink", 8.5, 21.6, 1.6, LEFT)
	_put("toilet", 8.6, 23.8, 1.6, LEFT)
	# Mutfak
	for i in 3:
		_put("kitchenCabinet", 11.4 + i * 0.86, 24.2, 2.0, FRONT)
	_put("kitchenStove", 14.55, 23.2, 2.0, RIGHT)
	_put("kitchenFridge", 14.75, 21.0, 2.0, RIGHT)
	_put("tableCross", 12.0, 21.9, 1.7)
	_put("chair", 12.5, 21.4, 1.8)
	_put("chair", 12.5, 22.7, 1.8, FRONT)


func _bedrooms() -> void:
	# Oda 1: Derya
	_put("rugRectangle", 1.4, 0.8, 1.8, LEFT, 0.0, DERYA.lightened(0.5))
	_put("bedDouble", 0.1, 1.15, 2.0, LEFT, 0.0, DERYA)
	for z in [0.4, 3.1]:
		_put("sideTableDrawers", 0.1, z, 1.4, LEFT)
		_put("lampSquareTable", 0.15, z + 0.27, 1.4, LEFT, 0.53)
	_put("desk", 2.6, 0.1, 2.0)
	_put("computerScreen", 2.95, 0.2, 1.8, BACK, 0.76)
	_put("computerKeyboard", 3.05, 0.55, 1.5, BACK, 0.76)
	_put("chairDesk", 3.05, 0.9, 1.7, FRONT, 0.0, DERYA)
	_put("bookcaseClosedWide", 3.82, 1.2, 2.0, RIGHT)
	_put("pottedPlant", 0.15, 3.85, 1.6)

	# Oda 2: Elif, şövale
	_put("rugRound", 7.1, 1.9, 1.3, BACK, 0.0, ELIF.lightened(0.4))
	_put("bedSingle", 8.3, 0.1, 1.7, BACK, 0.0, ELIF)
	_put("desk", 6.3, 0.1, 1.8)
	_put("laptop", 6.7, 0.2, 1.6, BACK, 0.69)
	_put("chairDesk", 6.65, 0.85, 1.6, FRONT, 0.0, ELIF)
	_put("bookcaseClosedDoors", 8.87, 2.9, 1.8, RIGHT)
	_box(6.35, 2.3, 0.08, 0.8, 0.9, Color("f4f4f2"), 0.4) # tuval
	_box(6.36, 2.66, 0.06, 0.08, 0.4, Color("5e3d29"))

	# Oda 3: Zeynep, kitaplar
	_put("rugRound", 9.95, 1.9, 1.2, BACK, 0.0, ZEYNEP.lightened(0.4))
	_put("bedSingle", 11.12, 0.1, 1.7, BACK, 0.0, ZEYNEP)
	_put("desk", 9.5, 0.1, 1.8)
	_put("computerScreen", 9.8, 0.18, 1.6, BACK, 0.69)
	_put("books", 10.4, 0.35, 1.8, BACK, 0.69)
	_put("chairDesk", 9.85, 0.85, 1.6, FRONT, 0.0, ZEYNEP)
	for z in [1.4, 2.15]:
		_put("bookcaseOpen", 9.48, z, 1.8, LEFT)
		_put("books", 9.55, z + 0.2, 1.8, LEFT, 0.62)
	_put("bookcaseClosedDoors", 11.67, 2.9, 1.8, RIGHT)

	# Oda 4: Melis, küçük oda
	_put("bedSingle", 13.5, 0.1, 1.6, BACK, 0.0, MELIS)
	_put("bear", 13.75, 1.3, 1.0, BACK, 0.6)
	_put("desk", 12.3, 0.1, 1.4)
	_put("laptop", 12.6, 0.15, 1.4, BACK, 0.53)
	_put("chairDesk", 12.55, 0.7, 1.5, FRONT, 0.0, MELIS)
	_put("lampRoundFloor", 12.32, 1.6, 1.8)
	_put("bookcaseClosedDoors", 13.99, 2.8, 1.7, RIGHT)


func _living_room() -> void:
	_put("rugRounded", 0.8, 7.0, 1.7, BACK, 0.0, Color("d8b48a"))
	_put("cabinetTelevision", 1.2, 5.7, 2.2)
	_put("televisionModern", 1.4, 5.8, 2.0, BACK, 0.68)
	_put("speaker", 0.75, 5.7, 1.8)
	_put("speaker", 3.05, 5.7, 1.8)
	_put("tableCoffee", 1.4, 7.4, 2.0)
	_put("loungeSofa", 0.95, 8.55, 2.3, FRONT, 0.0, LIVING)
	_put("loungeChair", 3.55, 7.0, 2.0, RIGHT, 0.0, LIVING)
	_put("lampRoundFloor", 0.3, 9.9, 2.0)
	_put("pottedPlant", 5.4, 10.35, 2.0)
	# Yemek masası: dört kız, dört sandalye
	_put("table", 4.3, 8.6, 2.0, LEFT)
	for z in [8.85, 9.65]:
		_put("chairCushion", 3.85, z, 2.0, LEFT, 0.0, LIVING)
		_put("chairCushion", 5.25, z, 2.0, RIGHT, 0.0, LIVING)


func _wet_rooms() -> void:
	# Banyo 2 (giyinme dolapları da burada)
	_put("showerRound", 5.22, 0.08, 1.6)
	_put("toilet", 5.35, 1.2, 1.6, RIGHT)
	_put("bathroomSink", 5.66, 1.95, 1.6, RIGHT)
	_put("bathroomMirror", 5.9, 1.98, 1.6, RIGHT, 1.05)
	_put("bookcaseClosedDoors", 4.48, 2.35, 1.6, LEFT)
	_put("bookcaseClosedDoors", 4.48, 3.0, 1.6, LEFT)
	# Banyo
	_put("bathtub", 9.98, 6.0, 1.6, RIGHT)
	_put("bathroomSink", 8.28, 6.25, 1.6, LEFT)
	_put("bathroomMirror", 8.28, 6.28, 1.6, LEFT, 1.05)
	_put("washer", 8.28, 7.25, 1.6, LEFT)
	_put("toilet", 8.95, 7.2, 1.5, FRONT)
	# WC
	_put("toilet", 10.15, 8.5, 1.6, RIGHT)
	_put("bathroomSink", 9.0, 8.08, 1.6)


func _kitchen() -> void:
	# L tezgâh
	_put("kitchenSink", 12.6, 5.68, 2.0)
	_put("kitchenCabinet", 13.46, 5.68, 2.0)
	_put("kitchenStove", 13.52, 6.6, 2.0, RIGHT)
	_put("kitchenCabinetDrawer", 13.52, 7.46, 2.0, RIGHT)
	_put("hoodModern", 13.86, 6.6, 2.0, RIGHT, 1.4)
	_put("kitchenCabinetUpperDouble", 13.98, 7.46, 2.0, RIGHT, 1.35)
	_put("kitchenCoffeeMachine", 13.7, 5.8, 1.7, BACK, 0.9)
	_put("toaster", 12.65, 5.75, 1.6, BACK, 0.9)
	_put("kitchenMicrowave", 13.9, 7.6, 1.7, RIGHT, 0.9)
	_put("kitchenFridge", 13.84, 10.0, 2.0, RIGHT)
	_put("trashcan", 12.9, 10.4, 1.4)
	# Mutfak masası
	_put("tableCross", 11.75, 7.95, 1.6)
	_put("chair", 12.2, 7.45, 1.8)
	_put("chair", 12.2, 8.75, 1.8, FRONT)


func _other() -> void:
	# Antre
	_put("rugDoormat", 6.7, 10.45, 1.8, BACK, 0.0, Color("8a6a4a"))
	_put("sideTableDrawers", 6.1, 9.0, 1.5, LEFT)
	_put("coatRackStanding", 6.15, 10.2, 1.8)
	# Kiler
	for z in [9.6, 10.27]:
		_put("bookcaseOpen", 8.28, z, 1.6, LEFT)
	_put("cardboardBoxClosed", 9.0, 9.6, 1.8)
	_put("cardboardBoxOpen", 9.5, 9.6, 1.4)
	# Salon balkonu: kapının önü ve korkuluk boyu açık kalır.
	_put("tableCoffee", -1.42, 9.85, 1.2, LEFT)
	_put("chair", -1.38, 9.35, 1.7)
	_put("chair", -0.6, 10.1, 1.7, RIGHT)
	_put("pottedPlant", -1.4, 6.5, 1.8)
	# Mutfak balkonu
	_put("pottedPlant", 15.35, 7.8, 1.8)
	_put("pottedPlant", 15.35, 10.3, 1.8)


## y: modelin altının yerden yüksekliği. tint: kumaş kısımlarının rengi.
func _put(model: String, x: float, z: float, factor: float, back := BACK, y := 0.0,
		tint := Color.TRANSPARENT) -> void:
	var node: Node3D = load("res://assets/furniture/%s.glb" % model).instantiate()
	var holder := Node3D.new()
	holder.add_child(node)
	holder.rotation_degrees.y = back
	holder.scale = Vector3.ONE * factor
	var box := _bounds(holder, Transform3D.IDENTITY)
	holder.position = Vector3(x, y, z) - box.position
	_dress(node, model, tint)
	add_child(holder)


func _bounds(node: Node, parent: Transform3D) -> AABB:
	var at := parent
	if node is Node3D:
		at = parent * node.transform
	var result := AABB()
	if node is MeshInstance3D:
		result = at * node.get_aabb()
	for child in node.get_children():
		var other := _bounds(child, at)
		if other.has_surface():
			result = other if not result.has_surface() else result.merge(other)
	return result


## Modelin yüzeylerine doku verir. Renk verilmişse kırmızımsı kumaşlar o renge boyanır.
func _dress(node: Node, model: String, tint: Color) -> void:
	if node is MeshInstance3D:
		for i in node.mesh.get_surface_count():
			var material := node.mesh.surface_get_material(i) as StandardMaterial3D
			if material != null:
				node.set_surface_override_material(i, _surface_for(material, model, tint))
	for child in node.get_children():
		_dress(child, model, tint)


func _surface_for(original: StandardMaterial3D, model: String, tint: Color) -> Material:
	var color := original.albedo_color
	var soft := SOFT.any(func(start: String) -> bool: return model.begins_with(start))
	var reddish := color.s > 0.25 and (color.h < 0.03 or color.h > 0.95)
	var wooden := color.s > 0.2 and color.h >= 0.03 and color.h < 0.13
	# Lamba abajurları ve ekranlar parlar.
	if model.begins_with("lamp") and color.v > 0.75:
		return _glowing(original, Color("ffc06a"), 2.2)
	var screen := model in ["televisionModern", "computerScreen", "laptop"]
	if screen and color.v > 0.6:
		return _glowing(original, Color("4a7fd0"), 0.6)
	if reddish:
		return Surfaces.material("fabric", tint if tint.a > 0.0 else color)
	if model.begins_with("rug"):
		return Surfaces.material("fabric", tint if tint.a > 0.0 else color)
	if wooden:
		return Surfaces.material("grain",
			Color.from_hsv(color.h, minf(color.s * 1.5, 1.0), color.v * 0.65))
	if soft and color.v > 0.6:
		return Surfaces.material("fabric", color)
	if GLOSSY.any(func(start: String) -> bool: return model.begins_with(start)):
		var copy: StandardMaterial3D = original.duplicate()
		copy.roughness = 0.18
		copy.metallic = 0.35 if color.s < 0.15 and color.v < 0.85 else 0.0
		return copy
	return original


func _glowing(original: StandardMaterial3D, light: Color, energy: float) -> Material:
	var copy: StandardMaterial3D = original.duplicate()
	copy.albedo_color = light.darkened(0.3)
	copy.emission_enabled = true
	copy.emission = light
	copy.emission_energy_multiplier = energy
	return copy


func _box(x: float, z: float, w: float, d: float, height: float, color: Color, y := 0.0) -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(w, height, d)
	mesh.material = Surfaces.material("fabric", color)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = Vector3(x + w / 2.0, y + height / 2.0, z + d / 2.0)
	add_child(instance)
