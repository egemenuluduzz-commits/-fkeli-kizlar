extends Node
## Televizyonda dönen özgün, pikselli bir 90'lar şehir sitcom'u (ses yok, sevimli).
## Uydurma üç arkadaş: Mina (kıvırcık saç, mor kazak), Ozan (gözlük, kareli gömlek),
## Tarık (bere, yeşil mont). Sahneler: gece apartman dış çekimi ve geçen taksi, tuğla duvarlı
## daire, mahalle lokantasında bölme masa, yakın çekimler, kapıdan pizza kutusuyla giriş;
## sahne aralarında küçük renkli geçiş kartı. Görüntü kodla, 96x50 piksel çizilir.

const W := 96
const H := 50
const FPS := 8.0
# [çekim, süre (s)]
const SHOTS := [
	["street", 4.5], ["bumper", 0.8], ["apartment", 6.0], ["close_mina", 3.5], ["close_ozan", 3.5],
	["bumper", 0.8], ["diner", 6.0], ["close_tarik", 3.0], ["bumper", 0.8], ["pizza", 6.0],
]

# saç, ten, üst, alt
const CAST := {
	"mina": [Color("5a3424"), Color("f2c8a8"), Color("8a5ab0"), Color("3e3a5a")],
	"ozan": [Color("2c2430"), Color("e0b090"), Color("c06a4a"), Color("4a4a5a")],
	"tarik": [Color("3a2a22"), Color("c98e68"), Color("4f8a5a"), Color("2e3040")],
}
const BRICK := Color("b8644a")
const MORTAR := Color("9a5040")
const NIGHT := Color("1a2440")
const LIGHT := Color("ffd68a")

var texture: ImageTexture
var _image: Image
var _time := 0.0
var _clock := 0.0


func _ready() -> void:
	_image = Image.create(W, H, false, Image.FORMAT_RGB8)
	_draw()
	texture = ImageTexture.create_from_image(_image)


func _process(delta: float) -> void:
	_time += delta
	_clock += delta
	if _clock >= 1.0 / FPS:
		_clock = 0.0
		_draw()
		texture.update(_image)


func _draw() -> void:
	var total := 0.0
	for shot: Array in SHOTS:
		total += shot[1]
	var t := fmod(_time, total)
	for shot: Array in SHOTS:
		if t < shot[1]:
			_shot(shot[0], t, shot[1])
			break
		t -= shot[1]
	_screen_lines()


func _shot(name: String, t: float, length: float) -> void:
	match name:
		"street":
			_street(t)
		"bumper":
			_bumper(t / length)
		"apartment":
			_apartment(t, false)
		"pizza":
			_apartment(t, true)
		"diner":
			_diner(t)
		"close_mina":
			_close("mina", t)
		"close_ozan":
			_close("ozan", t)
		"close_tarik":
			_close("tarik", t)


# --- Çekimler -------------------------------------------------------------------

## Gece: tuğla apartman, merdivenli giriş (stoop), yanan pencereler, soldan sağa geçen sarı taksi.
func _street(t: float) -> void:
	for y in H:
		_rect(0, y, W, 1, Color("101830").lerp(Color("4a3060"), float(y) / H))
	for star: Vector2i in [Vector2i(6, 3), Vector2i(20, 7), Vector2i(70, 2), Vector2i(84, 6), Vector2i(44, 4), Vector2i(90, 11)]:
		if int(t * 3.0 + star.x) % 5 != 0:
			_rect(star.x, star.y, 1, 1, Color("e8e0c0"))
	_rect(8, 14, 16, 26, Color("5a4a5a")) # arkada iki komşu bina
	_rect(72, 10, 18, 30, Color("4a4058"))
	for i in 6:
		_rect(11 + (i % 2) * 7, 17 + (i / 2) * 7, 3, 3, LIGHT if i % 3 != 1 else Color("2a2440"))
		_rect(75 + (i % 2) * 8, 13 + (i / 2) * 8, 3, 4, LIGHT if i != 2 else Color("2a2440"))
	# Bizim apartman
	_rect(26, 8, 44, 32, Color("9a4e3c"))
	_rect(25, 7, 46, 2, Color("6a3428"))
	for row in 4:
		for column in 6:
			var lit := (row * 6 + column) % 4 != 1
			if row == 2 and column == 4:
				lit = int(t * 2.0) % 2 == 0
			_rect(29 + column * 7, 11 + row * 6, 4, 4, LIGHT if lit else Color("2a2440"))
			_rect(29 + column * 7, 15 + row * 6, 4, 1, Color("c8b8a8")) # pencere önü
	_rect(44, 32, 8, 8, Color("3a2420")) # giriş kapısı
	_rect(45, 33, 6, 3, Color("ffd8a0"))
	for step in 3: # stoop basamakları
		_rect(42 - step, 40 + step, 12 + step * 2, 1, Color("8a8078"))
	_rect(0, 43, W, 7, Color("3a3a44")) # yol
	for x in range(2, W, 12):
		_rect(x, 46, 5, 1, Color("c8c2b0"))
	_rect(14, 26, 1, 17, Color("2a2a30")) # sokak lambası
	_rect(13, 25, 3, 1, Color("ffe8a0"))
	# Sarı taksi geçer
	var x := int(fmod(t * 26.0, W + 40.0)) - 24
	_rect(x, 40, 22, 5, Color("e8b830"))
	_rect(x + 5, 37, 11, 4, Color("e8b830"))
	_rect(x + 6, 38, 4, 2, NIGHT)
	_rect(x + 11, 38, 4, 2, NIGHT)
	_rect(x + 8, 36, 5, 1, Color("f6f0e0"))
	for wheel: int in [x + 3, x + 16]:
		_rect(wheel, 44, 4, 2, Color("1e1c22"))
	_rect(x + 21, 41, 1, 1, Color("fff4c0"))


## Sahne arası: soldan sağa kayan renkli şerit ve ortada şehir silueti.
func _bumper(progress: float) -> void:
	_rect(0, 0, W, H, Color("2a2440"))
	var edge := int(progress * W * 1.4)
	for band in 3:
		var color: Color = [Color("e8b830"), Color("c06a4a"), Color("8a5ab0")][band]
		_rect(edge - band * 14 - 30, 0, 30, H, color)
	for building: Vector3i in [Vector3i(30, 20, 6), Vector3i(37, 14, 7), Vector3i(45, 24, 5), Vector3i(51, 10, 8), Vector3i(60, 18, 6)]:
		_rect(building.x, 50 - building.y - 10, building.z, building.y, Color("1a1430"))


## Daire: tuğla duvar, pencere, mutfak tezgâhı ve mısır gevreği kutuları, kanepe, kapı.
## pizza: kapı açılır, Tarık elinde pizza kutusuyla girer; ötekiler sevinçten zıplar.
func _apartment(t: float, pizza: bool) -> void:
	_bricks(0, 0, W, 36)
	_rect(0, 36, W, 14, Color("6a4a3a"))
	_rect(0, 35, W, 1, Color("4a3228"))
	# Pencere ve yangın merdiveni
	_rect(60, 6, 18, 14, Color("e8e0d0"))
	_rect(61, 7, 16, 12, NIGHT)
	for light: Vector2i in [Vector2i(63, 14), Vector2i(67, 11), Vector2i(72, 15), Vector2i(75, 9), Vector2i(69, 8)]:
		_rect(light.x, light.y, 1, 1, LIGHT)
	_rect(68, 7, 1, 12, Color("e8e0d0"))
	_rect(61, 16, 16, 1, Color("3a3a40"))
	# Mutfak: tezgâh, kutular, buzdolabı
	_rect(80, 18, 16, 18, Color("d8d4c8"))
	_rect(80, 24, 16, 1, Color("a8a49a"))
	_rect(82, 13, 3, 5, Color("e05a4a"))
	_rect(86, 12, 3, 6, Color("e8b830"))
	_rect(90, 14, 3, 4, Color("4a8ac0"))
	# Kanepe ve sehpa
	_rect(26, 26, 30, 8, Color("7a5a9a"))
	_rect(24, 23, 4, 11, Color("6a4a8a"))
	_rect(54, 23, 4, 11, Color("6a4a8a"))
	_rect(32, 38, 16, 3, Color("8a5a3a"))
	_rect(36, 37, 3, 1, Color("f4efe6")) # kupa
	# Kapı
	var open := 0.0
	if pizza:
		open = clampf((t - 0.6) / 0.5, 0.0, 1.0)
	_rect(5, 13, 12, 22, Color("2a2020"))
	var leaf := int(round(12 * (1.0 - open * 0.8)))
	_rect(5, 13, leaf, 22, Color("8a5a3a"))
	if leaf > 4:
		_rect(5 + leaf - 2, 24, 1, 1, Color("e0c060"))
		_rect(7, 15, leaf - 4, 1, Color("6a4028"))
	var cheer := pizza and t > 2.4 and int(t * 6.0) % 2 == 0
	# Mina kanepede, Ozan ayakta konuşur
	_figure("mina", 34, 33 - (1 if cheer else 0), true, t, cheer)
	_figure("ozan", 64, 36 - (1 if cheer else 0), false, t + 1.3, cheer)
	if pizza and t > 1.0:
		var x := int(lerpf(7.0, 18.0, clampf((t - 1.0) / 1.2, 0.0, 1.0)))
		_figure("tarik", x, 36, false, t * 1.6)
		_rect(x - 3, 26, 9, 2, Color("e8d0a0")) # pizza kutusu
		_rect(x - 3, 25, 9, 1, Color("c8a870"))


## Mahalle lokantası: pencere kenarında kırmızı bölme masa, kupalar; garson kahve doldurmaya gelir.
func _diner(t: float) -> void:
	_rect(0, 0, W, H, Color("e8d8b8"))
	for x in range(0, W, 6): # alt kısımda dama karo
		for y in range(38, H, 3):
			if (x / 6 + y / 3) % 2 == 0:
				_rect(x, y, 6, 3, Color("3a3a44"))
	_rect(0, 36, W, 2, Color("c04a3a"))
	# Büyük pencere: gece sokağı ve geçen yaya
	_rect(10, 4, 76, 18, Color("8a8a8a"))
	_rect(11, 5, 74, 16, NIGHT)
	for light: Vector2i in [Vector2i(16, 12), Vector2i(30, 9), Vector2i(48, 14), Vector2i(66, 10), Vector2i(78, 13)]:
		_rect(light.x, light.y, 2, 2, LIGHT)
	var walker := int(fmod(t * 9.0, 80.0)) + 8
	_rect(walker, 13, 2, 2, Color("e0b090"))
	_rect(walker - 1, 15, 4, 5, Color("4a6a8a"))
	# Bölme masa
	_rect(14, 24, 8, 14, Color("c04a3a"))
	_rect(74, 24, 8, 14, Color("c04a3a"))
	_rect(26, 30, 44, 3, Color("d8d4c8"))
	_rect(46, 33, 4, 6, Color("8a8a8a"))
	_rect(34, 27, 3, 3, Color("f4efe6")) # kupalar
	_rect(58, 27, 3, 3, Color("f4efe6"))
	_rect(46, 28, 3, 2, Color("e8b830")) # tuzluk-biberlik
	# Karşılıklı oturan Ozan ve Tarık
	_figure("ozan", 25, 30, true, t)
	_figure("tarik", 68, 30, true, t + 0.8)
	# Garson: soldan gelir, kahve doldurur, gider
	var phase := fmod(t, 6.0)
	var x := 0
	if phase < 2.0:
		x = int(lerpf(-8.0, 40.0, phase / 2.0))
	elif phase < 3.6:
		x = 40
	else:
		x = int(lerpf(40.0, 104.0, (phase - 3.6) / 2.4))
	_rect(x, 14, 4, 4, Color("f2c8a8"))
	_rect(x - 1, 12, 6, 3, Color("d8a050"))
	_rect(x - 1, 18, 6, 9, Color("e0e8f0"))
	_rect(x + 5, 20, 3, 4, Color("5a3a2a")) # kahve demliği


## Yakın çekim: konuşurken başını sallar, göz kırpar, bir eliyle anlatır.
func _close(who: String, t: float) -> void:
	var look: Array = CAST[who]
	if who == "tarik":
		_rect(0, 0, W, H, Color("e8d8b8")) # lokantada
		_rect(0, 36, W, 3, Color("c04a3a"))
	else:
		_bricks(0, 0, W, H)
		if who == "ozan":
			_rect(66, 6, 18, 14, NIGHT)
	var talk := int(t * 5.0) % 2
	var cx := 48
	_rect(cx - 18, 36, 36, 14, look[2]) # omuzlar
	_rect(cx - 21, 40, 3, 10, look[2])
	_rect(cx + 18, 40, 3, 10, look[2])
	if who == "ozan": # kareli gömlek
		for x in range(cx - 18, cx + 18, 4):
			_rect(x, 36, 1, 14, look[2].darkened(0.25))
	if int(t * 2.0) % 2 == 0: # anlatan el
		_rect(cx + 21, 28 + talk, 4, 12, look[2])
		_rect(cx + 21, 25 + talk, 4, 4, look[1])
	_rect(cx - 4, 32, 8, 4, look[1]) # boyun
	var y := 10 + talk
	_rect(cx - 10, y, 20, 22, look[1]) # baş
	_rect(cx - 11, y + 8, 1, 6, look[1].darkened(0.1)) # kulaklar
	_rect(cx + 10, y + 8, 1, 6, look[1].darkened(0.1))
	match who:
		"mina": # kıvırcık saç: üst ve iki yanda topak topak
			_rect(cx - 12, y - 4, 24, 8, look[0])
			for curl in 6:
				_rect(cx - 14 + (curl % 2) * 26, y + curl * 3, 4, 4, look[0])
		"ozan":
			_rect(cx - 11, y - 3, 22, 6, look[0])
			_rect(cx - 8, y + 9, 7, 5, Color("2a2a30")) # gözlük çerçevesi
			_rect(cx + 1, y + 9, 7, 5, Color("2a2a30"))
			_rect(cx - 7, y + 10, 5, 3, look[1])
			_rect(cx + 2, y + 10, 5, 3, look[1])
			_rect(cx - 1, y + 10, 2, 1, Color("2a2a30"))
		"tarik": # bere
			_rect(cx - 11, y - 5, 22, 8, Color("c04a3a"))
			_rect(cx - 11, y + 2, 22, 2, Color("8a2a2a"))
			_rect(cx - 2, y - 7, 4, 2, Color("f4efe6"))
	# Gözler, kaşlar, yanaklar
	var blink := fmod(t + who.length(), 3.2) < 0.15
	var brow := 1 if int(t * 1.5) % 3 == 0 else 0 # arada kaş kalkar
	for ex: int in [cx - 6, cx + 3]:
		_rect(ex, y + 10, 3, 1 if blink else 3, Color("1e2030"))
		if not blink:
			_rect(ex, y + 10, 1, 1, Color("f4f4f0"))
		_rect(ex, y + 7 - brow, 3, 1, look[0])
	_rect(cx - 8, y + 15, 3, 1, Color("f0a0a0"))
	_rect(cx + 5, y + 15, 3, 1, Color("f0a0a0"))
	_rect(cx - 2, y + 17, 4, 1 + talk, Color("a05050")) # konuşan ağız


## Küçük figür; feet: ayak tabanı y. sitting: oturur. cheer: kollar havada.
func _figure(who: String, x: int, feet: int, sitting: bool, t: float, cheer := false) -> void:
	var look: Array = CAST[who]
	var bob := int(t * 4.0) % 2
	var top := feet - (11 if sitting else 15)
	_rect(x, top - bob, 5, 5, look[1]) # baş
	match who:
		"mina":
			_rect(x - 1, top - 1 - bob, 7, 3, look[0])
			_rect(x - 2, top + 1 - bob, 2, 3, look[0])
			_rect(x + 5, top + 1 - bob, 2, 3, look[0])
		"ozan":
			_rect(x, top - 1 - bob, 5, 2, look[0])
			_rect(x, top + 2 - bob, 5, 1, Color("2a2a30"))
		"tarik":
			_rect(x - 1, top - 2 - bob, 7, 3, Color("c04a3a"))
	_rect(x - 1, top + 5, 7, 6, look[2]) # gövde
	if sitting:
		_rect(x - 1, top + 11, 7, 2, look[3])
	else:
		_rect(x, top + 11, 2, 4, look[3])
		_rect(x + 3, top + 11, 2, 4, look[3])
	if cheer:
		_rect(x - 3, top - 1, 2, 6, look[2])
		_rect(x + 6, top - 1, 2, 6, look[2])
	elif bob == 1:
		_rect(x + 6, top + 4, 2, 4, look[2])


# --- Yardımcılar ------------------------------------------------------------------

func _bricks(x0: int, y0: int, w: int, h: int) -> void:
	_rect(x0, y0, w, h, BRICK)
	for y in range(y0 + 2, y0 + h, 4):
		_rect(x0, y, w, 1, MORTAR)
		var shift := 0 if ((y - y0) / 4) % 2 == 0 else 4
		for x in range(x0 + shift, x0 + w, 8):
			_rect(x, y - 3, 1, 3, MORTAR)


func _rect(x: int, y: int, w: int, h: int, color: Color) -> void:
	var area := Rect2i(x, y, w, h).intersection(Rect2i(0, 0, W, H))
	if area.size.x > 0 and area.size.y > 0:
		_image.fill_rect(area, color)


## Tüplü televizyon havası: tek satırlar biraz koyu, köşeler karanlık.
func _screen_lines() -> void:
	for y in range(1, H, 2):
		for x in W:
			_image.set_pixel(x, y, _image.get_pixel(x, y).darkened(0.1))
	for corner: Vector2i in [Vector2i(0, 0), Vector2i(W - 1, 0), Vector2i(0, H - 1), Vector2i(W - 1, H - 1),
			Vector2i(1, 0), Vector2i(0, 1), Vector2i(W - 2, 0), Vector2i(W - 1, 1), Vector2i(0, H - 2), Vector2i(1, H - 1),
			Vector2i(W - 2, H - 1), Vector2i(W - 1, H - 2)]:
		_image.set_pixel(corner.x, corner.y, Color.BLACK)
