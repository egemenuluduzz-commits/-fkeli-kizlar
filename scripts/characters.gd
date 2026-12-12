extends Node3D
## Karakterler odada ayakları yere basan 2D "karton figür" gibi durur; kamera kayınca
## yerlerinden oynamazlar. 6 yönden çizilmişlerdir: hangi resmin görüneceğini kameranın
## bakış yönü ile karakterin baktığı yön arasındaki açı belirler. Karakter önden
## bakılan alandaysa (±30°) önü görünür.
## Resimler assets/characters/<ad>/0.png ... 5.png (0 = karşıdan, 3 = arkadan).

# ad: [klasör, yer (x, z), karakterin baktığı yön (derece, 0 = evin önü)]
# (Resim klasörleri eski adlarıyla duruyor.)
const CAST := {
	"Demet": ["derya", Vector2(2.6, 2.2), 0.0],
	"Jale": ["elif", Vector2(12.9, 2.3), 0.0], # en büyük oda (Oda 4), Arda ile
	"Arda": ["kerem", Vector2(11.4, 2.9), 30.0], # Jale'nin odasında, yer yatağında
	"Bilge": ["zeynep", Vector2(9.45, 2.15), 0.0],
	"Zerrin": ["ada", Vector2(10.3, 2.75), 30.0], # Bilge'nin liseli kardeşi, yer yatağında
	"İrem": ["melis", Vector2(6.9, 1.7), 0.0], # Oda 2, Demet ile aynı banyo
	"Nermin Hanım": ["nermin", Vector2(7.1, 15.6), 0.0], # karşı dairede oturur
}
# Boyu diğerlerinden kısa olanlar
const HEIGHTS := {"Zerrin": 0.9}
const BREATH_SECONDS := 3.2
const BLINK_SECONDS := 4.1
const Fonts := preload("res://scripts/fonts.gd")
const Cutout := preload("res://scripts/cutout.gd")
const Cat := preload("res://scripts/cat.gd")

const VIEWS := 6
const NAME_COLORS := {
	"Demet": Color("ffb3ad"), "Jale": Color("b3d1ff"), "Bilge": Color("bdeec0"),
	"İrem": Color("e8c2ff"), "Nermin Hanım": Color("ffe0a3"), "Arda": Color("b0ecec"),
	"Zerrin": Color("ffc4dc"),
}
# Resim 18x30 piksel; iri pikselli, iri başlı karakterler.
const PIXEL_SIZE := 1.7 / 30.0
# Akşam ışığına uysun diye resimlere hafif sıcak ton.
const EVENING_TINT := Color(0.97, 0.9, 0.86)
const FLOOR := 0.02
# Gölge kartonu güneşe dönüktür (main.tscn içindeki Sun'ın yatay yönü), böylece
# kamera dönse de gölge incelip kaybolmaz.
const SUN_YAW := 55.0

# ad: {root, body, shadow, facing (radyan), pictures, idle, phase}
var _actors := {}
var _time := 0.0
var conversation_partner := ""
var _names: CanvasLayer


static func picture(speaker: String, file: String) -> Texture2D:
	return load("res://assets/characters/%s/%s.png" % [CAST[speaker][0], file])


func _ready() -> void:
	# İsimler 2D katmanda durur: hep net okunur ve diyalog kutusunun altında kalır.
	var names := CanvasLayer.new()
	names.layer = 0
	add_child(names)
	_names = names
	var font := Fonts.fancy()
	var cat: Node3D = Cat.new()
	cat.name = "Cat" # doors.gd ve kapı fiziği bu adla bulur
	add_child(cat)

	for speaker: String in CAST:
		var at: Vector2 = CAST[speaker][1]
		var pictures := []
		for i in VIEWS:
			pictures.append(picture(speaker, str(i)))

		var holder := Node3D.new()
		holder.name = CAST[speaker][0]
		holder.position = Vector3(at.x, FLOOR, at.y)
		add_child(holder)

		# Ayak tabanının resimdeki yeri: dönme noktası tam orası olur.
		var image: Image = pictures[0].get_image()
		var feet := image.get_used_rect().end.y - image.get_height() / 2.0

		var pixel: float = PIXEL_SIZE * HEIGHTS.get(speaker, 1.0)
		var size := Vector2(image.get_size()) * pixel
		var body := Cutout.create(size, feet * pixel, EVENING_TINT)
		Cutout.show_picture(body, pictures[0])
		holder.add_child(body)

		# Yalnızca gölge düşüren, görünmeyen dik karton.
		var shadow := _cutout(pictures[0], feet)
		shadow.pixel_size = pixel
		shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		holder.add_child(shadow)

		var label := Label.new()
		label.text = speaker
		label.add_theme_font_override("font", font)
		label.add_theme_font_size_override("font_size", 15)
		label.add_theme_color_override("font_color", NAME_COLORS[speaker])
		label.add_theme_color_override("font_outline_color", Color("2a1420"))
		var badge := StyleBoxFlat.new()
		badge.bg_color = Color("301d38e6")
		badge.set_corner_radius_all(10)
		badge.content_margin_left = 8
		badge.content_margin_right = 8
		badge.content_margin_top = 2
		badge.content_margin_bottom = 3
		label.add_theme_stylebox_override("normal", badge)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		names.add_child(label)

		# Resimdeki baş tepesi: isim oranın üstünde durur.
		var top := (feet + image.get_height() / 2.0 - image.get_used_rect().position.y) * pixel

		# Duruş kareleri: [yön][nefes + 2 * kırpma]
		var idle := []
		for i in VIEWS:
			idle.append([pictures[i], picture(speaker, "%d_b" % i), picture(speaker, "%d_k" % i),
				picture(speaker, "%d_bk" % i)])

		_actors[speaker] = {"root": holder, "body": body, "shadow": shadow, "label": label, "top": top,
			"size": size, "feet": feet * pixel, "idle": idle,
			# Herkes aynı anda nefes alıp göz kırpmasın.
			"phase": _actors.size() * 0.83,
			"facing": deg_to_rad(CAST[speaker][2]), "pictures": pictures}


const WALK_FPS := 11.0
const WALK_FRAMES := 8


func position_of(speaker: String) -> Vector3:
	return _actors[speaker].root.position


## İsimler (açılış sahnesinde ve başlık ekranında gizli).
func set_names_visible(show: bool) -> void:
	_names.visible = show


## Ayaktan baş tepesine yükseklik (metre); isim ve düşünce balonu bunun üstünde durur.
func top_of(speaker: String) -> float:
	return _actors[speaker].top


func node_of(speaker: String) -> Node3D:
	return _actors[speaker].root


## Yürüyen karakter: yerini, yönünü ve adım resmini günceller. Yalnızca yürüme
## resimleri olan karakterler için (assets/characters/<ad>/walk_<yön>_<kare>.png).
func walk(speaker: String, to: Vector3, heading: float, seconds: float) -> void:
	var actor: Dictionary = _actors[speaker]
	actor.root.position = to
	actor.facing = heading
	# İlk adım hemen atılsın diye geçiş karesinden başlar.
	actor.step = (int(seconds * WALK_FPS) + 2) % WALK_FRAMES
	if not actor.has("ghost"):
		_add_ghost(actor)
	actor.ghost.visible = true
	if not actor.has("walk"):
		var frames := []
		for view in VIEWS:
			for step in WALK_FRAMES:
				frames.append(picture(speaker, "walk_%d_%d" % [view, step]))
		actor.walk = frames


## Karakteri bir yere koyar (heading: radyan, baktığı yön).
func place(speaker: String, at: Vector3, heading: float) -> void:
	var actor: Dictionary = _actors[speaker]
	actor.root.position = at
	actor.facing = heading
	actor.step = -1


## Durur; at verilirse karakter oraya, ilk yönüne döner.
func stop(speaker: String, back_home := false) -> void:
	var actor: Dictionary = _actors[speaker]
	actor.step = -1
	if back_home:
		var at: Vector2 = CAST[speaker][1]
		actor.root.position = Vector3(at.x, FLOOR, at.y)
		actor.facing = deg_to_rad(CAST[speaker][2])
		if actor.has("ghost"):
			actor.ghost.visible = false


## Duvarın arkasında kalınca kaybolmasın diye üstten çizilen soluk kopya.
func _add_ghost(actor: Dictionary) -> void:
	var ghost := Cutout.create(actor.size, actor.feet, Color.WHITE, true)
	actor.root.add_child(ghost)
	actor.ghost = ghost


## Duran karakterin o anki karesi: 0 düz, 1 nefes, 2 göz kapalı, 3 ikisi.
func idle_state(speaker: String) -> int:
	var phase: float = _actors[speaker].phase
	var breath := int(fmod(_time + phase, BREATH_SECONDS) > BREATH_SECONDS * 0.55)
	var blink := int(fmod(_time + phase * 1.7, BLINK_SECONDS) < 0.14)
	return breath + blink * 2


func _process(delta: float) -> void:
	_time += delta
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	# Kameranın konumu değil bakış yönü kullanılır: kaydırma ve yakınlaşma hiçbir şeyi değiştirmez.
	var toward_camera := camera.global_basis.z
	var occupied: Array[Rect2] = []
	var dialogue := get_node("../DialogueBox") as CanvasLayer
	for speaker: String in _actors:
		var actor: Dictionary = _actors[speaker]
		# Yalnızca çizimi kaydır. Kapı ve yürüyüş konumları aynı kalır.
		var shift := Vector3.ZERO
		if conversation_partner != "" and speaker in ["Demet", conversation_partner]:
			var right := camera.global_basis.x
			var gap := right.dot(position_of("Demet") - position_of(conversation_partner))
			var direction := 1.0 if gap >= 0 else -1.0
			var amount := clampf((0.90 - absf(gap)) * 0.5, 0, 0.26)
			shift = right * amount * direction * (1 if speaker == "Demet" else -1)
		var offset: Vector3 = actor.body.position.lerp(shift, 1.0 - exp(-12.0 * delta))
		actor.body.position = offset
		actor.shadow.position = offset
		if actor.has("ghost"):
			actor.ghost.position = offset
		var view := view_index(toward_camera, actor.facing)
		var step: int = actor.get("step", -1)
		var image: Texture2D = actor.idle[view][idle_state(speaker)] if step < 0 \
			else actor.walk[view * WALK_FRAMES + step]
		Cutout.show_picture(actor.body, image)
		actor.shadow.texture = image
		if actor.has("ghost"):
			Cutout.show_picture(actor.ghost, image)
		actor.shadow.rotation.y = deg_to_rad(SUN_YAW)
		actor.picture = image

		var head: Vector3 = actor.root.global_position + camera.global_basis.y * actor.top
		var label: Label = actor.label
		label.visible = false
		if dialogue.visible or speaker == "Demet" or camera.is_position_behind(head):
			continue
		if position_of("Demet").distance_to(actor.root.global_position) > 3.5:
			continue
		var pos := camera.unproject_position(head) - Vector2(label.size.x / 2.0, label.size.y + 5)
		var bounds := Rect2(pos, label.size).grow(3)
		if not get_viewport().get_visible_rect().encloses(bounds):
			continue
		if occupied.any(func(rect: Rect2) -> bool: return rect.intersects(bounds)):
			continue
		occupied.append(bounds)
		label.position = pos
		label.visible = true


## Karakteri döndürür (derece, 0 = evin önü). Hikâye sırasında kullanılır.
func turn_to(speaker: String, degrees: float) -> void:
	_actors[speaker].facing = deg_to_rad(degrees)


## Kameraya doğru olan yöne göre 0..5 arası resim numarası.
## Tam yana yürürken (90°) çapraz önden görünüş seçilir; yoksa yuvarlama çapraz arkaya kayıp
## karakter yana giderken sırtını dönmüş gibi görünüyordu. Geri yürürken arkası görünür.
func view_index(toward_camera: Vector3, facing: float) -> int:
	var angle := wrapf(atan2(toward_camera.x, toward_camera.z) - facing, -PI, PI)
	var index := int(ceil(absf(angle) / (TAU / VIEWS) - 0.5))
	return posmod(index if angle >= 0.0 else -index, VIEWS)


func _cutout(texture: Texture2D, feet: float) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = texture
	sprite.pixel_size = PIXEL_SIZE
	sprite.offset = Vector2(0, feet)
	sprite.modulate = EVENING_TINT
	# Pikseller bulanıklaşmasın.
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	# Saydam kenarlar kesilir: duvar arkasında doğru görünür, gölge figür şeklinde olur.
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	return sprite
