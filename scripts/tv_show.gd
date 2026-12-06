extends Node
## Televizyonda dönen özgün, pikselli bir 90'lar sitcom'u (ses yok): dış çekimde gece apartmanı,
## içeride tuğla duvarlı oturma odası, kanepe, kapı; üç uydurma karakter konuşur, el kol sallar,
## kapıdan biri dalar, ötekiler gülmekten zıplar. Görüntü kodla, 64x33 piksel çizilir.

const W := 64
const H := 33
const FPS := 8.0
# [çekim, süre (s)]
const SHOTS := [["exterior", 4.0], ["wide", 6.0], ["close_a", 4.0], ["close_b", 4.0], ["entrance", 5.5],
	["wide", 4.0], ["close_c", 3.5]]

# Uydurma karakterler: saç, ten, üst, alt
const CAST := {
	"a": [Color("2c2430"), Color("f2c8a8"), Color("3a9a9a"), Color("3e3a5a")], # küt koyu saçlı kadın, turkuaz kazak
	"b": [Color("6a4a32"), Color("e0b090"), Color("e0b84a"), Color("4a4a5a")], # gözlüklü adam, hardal gömlek
	"c": [Color("e07a3a"), Color("f6d0b0"), Color("5a8a4a"), Color("2e3040")], # dikleşmiş turuncu saçlı adam
}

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
	var shot_name := ""
	var local := 0.0
	for shot: Array in SHOTS:
		if t < shot[1]:
			shot_name = shot[0]
			local = t
			break
		t -= shot[1]
	match shot_name:
		"exterior":
			_exterior(local)
		"wide":
			_room(local, false)
		"entrance":
			_room(local, true)
		"close_a":
			_close("a", local)
		"close_b":
			_close("b", local)
		"close_c":
			_close("c", local)
	_screen_lines()


# --- Çekimler -------------------------------------------------------------------

func _exterior(t: float) -> void:
	for y in H:
		_rect(0, y, W, 1, Color("101830").lerp(Color("3a2a5a"), float(y) / H))
	for star: Vector2i in [Vector2i(5, 3), Vector2i(14, 6), Vector2i(50, 2), Vector2i(58, 7), Vector2i(31, 4)]:
		if int(t * 3.0 + star.x) % 4 != 0:
			_rect(star.x, star.y, 1, 1, Color("e8e0c0"))
	# Apartman: tuğla rengi, sıra sıra pencere, biri yanıp sönüyor
	_rect(16, 8, 32, 25, Color("8a4a3a"))
	_rect(15, 7, 34, 2, Color("5a3028"))
	for row in 4:
		for column in 5:
			var lit := (row * 5 + column) % 3 != 1
			if row == 1 and column == 3:
				lit = int(t * 2.0) % 2 == 0
			_rect(19 + column * 6, 11 + row * 5, 3, 3, Color("ffd68a") if lit else Color("2a2440"))
	_rect(29, 28, 6, 5, Color("3a2420")) # giriş kapısı
	_rect(0, 31, W, 2, Color("3a3a44"))
	_rect(8, 18, 1, 13, Color("2a2a30")) # sokak lambası
	_rect(7, 17, 3, 1, Color("ffe8a0"))


func _room(t: float, entrance: bool) -> void:
	# Tuğla duvar
	_rect(0, 0, W, 27, Color("b8644a"))
	for y in range(2, 27, 3):
		_rect(0, y, W, 1, Color("9a5040"))
		var shift := 0 if (y / 3) % 2 == 0 else 3
		for x in range(shift, W, 6):
			_rect(x, y - 2, 1, 2, Color("9a5040"))
	_rect(0, 27, W, 6, Color("6a4a3a")) # döşeme
	_rect(0, 26, W, 1, Color("4a3228"))
	# Pencere: gece şehri
	_rect(40, 5, 15, 11, Color("e8e0d0"))
	_rect(41, 6, 13, 9, Color("1a2440"))
	for light: Vector2i in [Vector2i(43, 12), Vector2i(46, 10), Vector2i(50, 13), Vector2i(52, 9), Vector2i(48, 7)]:
		_rect(light.x, light.y, 1, 1, Color("ffd68a"))
	_rect(47, 6, 1, 9, Color("e8e0d0"))
	# Mutfak tezgâhı ve buzdolabı (sağda)
	_rect(57, 14, 7, 13, Color("d8d4c8"))
	_rect(57, 19, 7, 1, Color("a8a49a"))
	# Kanepe
	_rect(18, 19, 22, 6, Color("7a5a9a"))
	_rect(17, 17, 3, 8, Color("6a4a8a"))
	_rect(38, 17, 3, 8, Color("6a4a8a"))
	_rect(19, 25, 2, 2, Color("3a2a30"))
	_rect(37, 25, 2, 2, Color("3a2a30"))
	# Kapı (solda): giriş çekiminde açılır
	var open := 0.0
	if entrance:
		open = clampf(t / 0.6, 0.0, 1.0)
	_rect(3, 9, 9, 17, Color("2a2020"))
	var leaf := int(round(9 * (1.0 - open * 0.8)))
	_rect(3, 9, leaf, 17, Color("8a5a3a"))
	if leaf > 3:
		_rect(3 + leaf - 2, 17, 1, 1, Color("e0c060"))
	# Karakterler: A kanepede oturur, B ayakta konuşur
	var laugh := entrance and t > 2.2 and int(t * 6.0) % 2 == 0
	_figure("a", 24, 24 - (1 if laugh else 0), true, t)
	_figure("b", 46, 26 - (1 if laugh else 0), false, t + 1.3)
	if entrance:
		# C kapıdan kayarak dalar, durup kollarını açar
		var x := int(lerpf(5.0, 13.0, clampf((t - 0.5) / 1.2, 0.0, 1.0)))
		if t > 0.5:
			_figure("c", x, 26, false, t * 2.0, t > 1.7)


func _close(who: String, t: float) -> void:
	var look: Array = CAST[who]
	_rect(0, 0, W, H, Color("b8644a"))
	for y in range(2, H, 3):
		_rect(0, y, W, 1, Color("9a5040"))
	if who == "b":
		_rect(40, 3, 15, 11, Color("1a2440")) # arkada pencere
	var talk := int(t * 5.0) % 2
	var cx := 32
	# Omuzlar ve gövde
	_rect(cx - 13, 24, 26, 9, look[2])
	_rect(cx - 15, 27, 2, 6, look[2])
	_rect(cx + 13, 27, 2, 6, look[2])
	# El kol: konuşurken bir el kalkar iner
	if int(t * 2.0) % 2 == 0:
		_rect(cx + 15, 18 + talk, 3, 9, look[2])
		_rect(cx + 15, 16 + talk, 3, 3, look[1])
	_rect(cx - 3, 21, 6, 3, look[1]) # boyun
	# Baş
	var nod := talk
	_rect(cx - 7, 7 + nod, 14, 15, look[1])
	_rect(cx - 8, 5 + nod, 16, 5, look[0])
	match who:
		"a":
			_rect(cx - 9, 7 + nod, 3, 11, look[0]) # küt saç
			_rect(cx + 6, 7 + nod, 3, 11, look[0])
		"b":
			_rect(cx - 6, 12 + nod, 5, 1, Color("2a2a30")) # gözlük
			_rect(cx + 1, 12 + nod, 5, 1, Color("2a2a30"))
		"c":
			for spike in 5:
				_rect(cx - 7 + spike * 3, 2 + nod + spike % 2, 2, 4, look[0]) # dikleşmiş saç
	# Gözler: kırpar
	var blink := fmod(t + who.unicode_at(0), 3.0) < 0.15
	for ex: int in [cx - 4, cx + 2]:
		_rect(ex, 13 + nod, 2, 1 if blink else 2, Color("1e2030"))
	_rect(cx - 5, 17 + nod, 2, 1, Color("f0a0a0"))
	_rect(cx + 3, 17 + nod, 2, 1, Color("f0a0a0"))


## Küçük figür; feet: ayak tabanının y'si. sitting: kanepede oturur. cheer: kollar havada.
func _figure(who: String, x: int, feet: int, sitting: bool, t: float, cheer := false) -> void:
	var look: Array = CAST[who]
	var bob := int(t * 4.0) % 2
	var top := feet - (8 if sitting else 11)
	_rect(x, top - bob, 3, 3, look[1]) # baş
	_rect(x - (1 if who == "a" else 0), top - 1 - bob, 4 if who == "a" else 3, 2, look[0]) # saç
	if who == "c":
		_rect(x - 1, top - 2 - bob, 5, 1, look[0])
	_rect(x - 1, top + 3, 5, 4, look[2]) # gövde
	if sitting:
		_rect(x - 1, top + 7, 5, 1, look[3])
	else:
		_rect(x, top + 7, 1, 4, look[3])
		_rect(x + 2, top + 7, 1, 4, look[3])
	# Kollar: konuşurken biri sallanır, sevinirken ikisi havada
	if cheer:
		_rect(x - 2, top - 1, 1, 4, look[2])
		_rect(x + 4, top - 1, 1, 4, look[2])
	elif bob == 1:
		_rect(x + 4, top + 1, 1, 3, look[2])


# --- Yardımcılar ------------------------------------------------------------------

func _rect(x: int, y: int, w: int, h: int, color: Color) -> void:
	var area := Rect2i(x, y, w, h).intersection(Rect2i(0, 0, W, H))
	if area.size.x > 0 and area.size.y > 0:
		_image.fill_rect(area, color)


## Tüplü televizyon havası: tek satırlar biraz koyu, köşeler karanlık.
func _screen_lines() -> void:
	for y in range(1, H, 2):
		for x in W:
			_image.set_pixel(x, y, _image.get_pixel(x, y).darkened(0.12))
	for corner: Vector2i in [Vector2i(0, 0), Vector2i(W - 1, 0), Vector2i(0, H - 1), Vector2i(W - 1, H - 1)]:
		_image.set_pixel(corner.x, corner.y, Color.BLACK)
