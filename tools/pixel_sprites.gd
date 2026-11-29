extends RefCounted
## Küçük (18x30) piksel karakterler: kızıl-bordo dış çizgi, sıcak tonlu katmanlı saç,
## iri iki tonlu gözler, ağızsız küçük yüz. Kullanıcının verdiği örnek tarza göre özgün çizim.
## view: 0 karşıdan, 1 çapraz ön, 2 çapraz arka, 3 arkadan, 4 ve 5 aynaları.
## step: -1 duruyor, 0..7 yürüme karesi (temas, çökme, geçiş, yükselme; iki adım).
##
## Şablonlar yarım (9 sütun) yazılır ve aynalanır.

const W := 18
const H := 30
const TOP := 3 # topuz için üstte bırakılan pay

# O kızıl çizgi, D bordo çizgi, H/h/l/w saç, S/s ten, E/e/c/W göz, T/t/u üst giysi,
# M kol, B kemer, g toka, K/k/j/J alt giysi, p mor çizgi, F/f/V ayakkabı
const BODY := [
	"......OOO", "....OOHHh", "...OHHHHh", "..OwlHHHh", "..OlwwHOO", "..OHHhOss", ".OhHhEESS",
	".OllEcESS", ".OwwwWeSS", ".OllDSSSS", ".OllhDSSS", ".OHHDtDss", "OHHhDTsSS", "OHhDMTTtt",
	".OhDMTuuu", "..ODMTuuu", "..DsStTTT", "..DSDBBgg", ".DSsDpTTT",
]
const SKIRT := ["..DDKKjjj", "..pKjKjjj", "...pKJJJJ", "....pKKKK", "....DssDD", "....DSsDD"]
const PANTS := ["..DDDKKKK", "....DKkKK", "....DKKKk", "....DKKKk", "....DKKKk", "....DKKKk"]
const SHOES := ["...FfVF..", "...FFFF.."]
# Uzun olmayan saçlarda 9. satırdan itibaren
const SHORT_SIDES := [
	".OHhDSSSS", "..OODDSSS", "....DtDss", "...DDTsSS", "...DMTTtt", "..DMMTuuu", "..DSDTuuu",
]
const LONG_BACK := [
	".OllHHHHh", ".OHHHHHHh", ".OHHHHHhh", "OHHHHHHHh", "OHhHHHHHh", ".OhHHhHHh", "..OhHHhHh",
	"..OOhHHhh", "....OOOOO",
]
const PIGTAIL := ["OOO", "NNH", "OHH", "OlH", "OHh", "OHh", ".Oh", "..O"]
# Erkek: düz saç çizgisi, kısa favori, yarım satırlar 4. satırdan başlar
const MALE_HEAD := ["..OlwwHHH", "..OHHhHHH", "..OHhSSSS", "..ODsEESS", "...DSeWSS", "...DSSSSS", "...ODSSSS"]
const BUN := ["......OOO", ".....OHll", ".....OHHH"]

var _image: Image
var _look: Dictionary
var _colors := {}


func draw(look: Dictionary, view: int, step: int) -> Image:
	_look = look
	_make_palette()
	_image = Image.create(W, H, false, Image.FORMAT_RGBA8)
	var kind: int = [0, 1, 2, 3, 2, 1][view]
	var style: String = look.style
	var rows := BODY.duplicate()
	rows.append_array(SKIRT if look.skirt else PANTS)
	rows.append_array(SHOES)
	if style != "long":
		for i in SHORT_SIDES.size():
			rows[9 + i] = SHORT_SIDES[i]
	_stamp(rows, 0)
	if kind <= 1:
		_outfit()
		if look.glasses:
			_glasses()
		if look.get("male", false):
			for y in range(4, 11):
				for x in W:
					_clear(x, y)
			_stamp(MALE_HEAD, 4)
	else:
		_back_of_head()
		if style == "long":
			_stamp(LONG_BACK, 9)
		elif look.outfit == "shawl":
			_shawl()
	if style == "pigtails":
		_stamp(PIGTAIL, 7)
		_stamp(["...", "...", "..O"], 5)
	elif style == "bun":
		_stamp(BUN, -3)
		_put(7, 0, "g")
		_put(10, 0, "g")
	elif style == "ponytail":
		_ponytail(kind)
	if kind == 1:
		_turn_face()
	elif kind == 2: # yanaktan küçük bir parça
		for y in range(6, 10):
			_put(3, y, "S" if y < 9 else "s")
			_put(2, y, "O")
	# Duruşta da aynı bacaklar kullanılır, yürümeye geçişte sıçrama olmaz.
	_walk(step, kind)
	if view > 3:
		_image.flip_x()
	return _image


func _make_palette() -> void:
	var hair: Color = _look.hair
	var skin: Color = _look.skin
	var top: Color = _look.shirt
	var bottom: Color = _look.bottom
	var shoes: Color = _look.shoes
	var crimson := Color("a82a55")
	var maroon := Color("7a0f2c")
	_colors = {
		"O": crimson, "D": maroon, "p": bottom.lerp(Color("5a2a68"), 0.65),
		"H": hair, "h": _warm(hair, -0.16), "l": _cool(hair, 0.16), "w": _cool(hair, 0.36),
		"S": skin, "s": _warm(skin, -0.09),
		"E": Color("123f52"), "e": _look.eyes, "c": Color("cfdaec"), "W": Color("fbfbfb"),
		"T": top, "t": _warm(top, -0.2), "u": _cool(top, 0.18), "M": top,
		"B": crimson, "g": Color("ff9e24"),
		"K": bottom, "k": _warm(bottom, -0.18), "j": _cool(bottom, 0.18), "J": _cool(bottom, 0.38),
		"F": shoes.lerp(maroon, 0.35), "f": _cool(shoes, 0.15), "V": shoes, "G": Color("6a3d7a"),
		"A": Color("f6ecd6"), "P": Color("7d4f8e"), "N": Color("ff6f9f"), "X": Color("34303f"),
	}


## Gölge kızıla, ışık sarıya kayar: düz koyulaştırmadan daha canlı.
func _warm(color: Color, amount: float) -> Color:
	var hue := lerpf(color.h, 0.0 if color.h < 0.5 else 1.0, 0.25)
	return Color.from_hsv(hue, minf(color.s + 0.1, 1.0), clampf(color.v + amount, 0.0, 1.0))


func _cool(color: Color, amount: float) -> Color:
	var hue := lerpf(color.h, 0.15, 0.2) if color.h < 0.6 else color.h
	return Color.from_hsv(hue, color.s * (1.0 - amount), minf(color.v + amount, 1.0))


func _put(x: int, y: int, key: String) -> void:
	if x >= 0 and x < W and y + TOP >= 0 and y + TOP < H:
		_image.set_pixel(x, y + TOP, _colors[key])


func _clear(x: int, y: int) -> void:
	_image.set_pixel(x, y + TOP, Color.TRANSPARENT)


## Yarım şablonu ve aynasını basar; "." olan yer olduğu gibi kalır.
func _stamp(rows: Array, at: int) -> void:
	for r in rows.size():
		var row: String = rows[r]
		for x in row.length():
			var key := row[x]
			if key != ".":
				_put(x, at + r, key)
				_put(W - 1 - x, at + r, key)


func _both(x: int, y: int, key: String) -> void:
	_put(x, y, key)
	_put(W - 1 - x, y, key)


func _outfit() -> void:
	match _look.outfit:
		"blazer":
			for y in [12, 13, 14]:
				_both(8, y, "A")
			_both(7, 12, "A")
			_both(7, 13, "t")
		"apron":
			for y in range(16, 22):
				for x in [7, 8]:
					_both(x, y, "A")
			_both(6, 12, "A")
			_both(7, 13, "A")
			_put(8, 18, "N")
			_put(10, 19, "g")
		"hoodie", "headphones":
			_both(7, 12, "A")
			_both(7, 13, "A")
			_both(7, 14, "A")
			if _look.outfit == "headphones":
				_both(6, 11, "X")
				_both(5, 11, "X")
				_both(6, 12, "X")
		"phone":
			_both(8, 12, "A")
			_put(14, 16, "N")
			_put(14, 17, "N")
			_put(15, 16, "N")
			_put(15, 17, "N")
		"shawl":
			_shawl()
			_both(8, 13, "g")


func _shawl() -> void:
	for x in range(4, 9):
		_both(x, 12, "P")
		_both(x, 13, "P")
	for x in range(6, 9):
		_both(x, 14, "P")
	_both(8, 15, "P")


func _glasses() -> void:
	for x in [4, 5, 6]:
		_both(x, 9, "G")
	for y in [6, 7, 8]:
		_both(3, y, "G")
	_both(8, 7, "G")


func _back_of_head() -> void:
	# Yüzün yerine saç
	for y in range(2, 11):
		for x in range(3, 15):
			var here := _image.get_pixel(x, y + TOP)
			if here.a > 0.0 and (y < 10 or (x > 4 and x < 13)):
				_put(x, y, "H")
	for y in range(1, 9):
		_both(8, y, "h") # ayrım
	for x in [5, 6]:
		_both(x, 9, "h")
	_put(4, 3, "w")
	_put(5, 3, "l")
	_put(12, 3, "w")
	_put(13, 3, "l")
	for x in range(5, 13):
		_put(x, 10, "D")


func _ponytail(kind: int) -> void:
	if kind >= 2:
		var x := 7 if kind == 3 else 9
		for i in 4:
			_put(x + i, 9, "g")
		var shape := ["OHHHHO", "OlHHhO", "OlHHhO", "OHHhhO", ".OHhO.", ".OHhO.", ".OhhO.", "..OO.."]
		for r in shape.size():
			for c in 6:
				if shape[r][c] != ".":
					_put(x - 1 + c, 10 + r, shape[r][c])
	else: # önden: omzun arkasından görünür
		var side := [".O", "OH", "OlO", "OHO", "OHO", ".OhO", ".OhO", "..OO"]
		for r in side.size():
			for c in side[r].length():
				if side[r][c] != ".":
					_put(14 + c, 6 + r, side[r][c])
		_put(14, 6, "g")


## Çapraz bakış: yüz hatları bir piksel yana kayar.
func _turn_face() -> void:
	var face := _image.get_region(Rect2i(4, 5 + TOP, 10, 5))
	_image.blit_rect(face, Rect2i(0, 0, 10, 5), Vector2i(3, 5 + TOP))
	for y in range(5, 10):
		_put(12, y, "S")
		_put(13, y, "s")


## Yürüme karesi: bacaklar yeniden çizilir, kollar sallanır, gövde inip kalkar.
func _walk(step: int, kind: int) -> void:
	var hip := 23 + TOP # bacakların başladığı satır
	var walking := step >= 0
	var bob: int = [0, 1, 0, -1, 0, 1, 0, -1][step] if walking else 0
	# Çaprazdan yürürken bacaklar öne-arkaya açılır; diğer hâllerde yan yana bitişiktir.
	var striding := walking and (kind == 1 or kind == 2)

	if walking:
		_swing_arms(step)
	var upper := _image.get_region(Rect2i(0, 0, W, hip))
	_image.fill(Color.TRANSPARENT)

	# İki bacak: [x, yatay kayma, havaya kalkma]. Havadaki bacak öne geçen bacaktır.
	var lift_a: int = [0, 0, 0, 0, 0, 1, 2, 1][step] if walking else 0
	var lift_b: int = [0, 1, 2, 1, 0, 0, 0, 0][step] if walking else 0
	var shift: int = [-2, -1, 0, 1, 2, 1, 0, -1][step] if striding else 0
	var columns := [8, 8] if striding else [7, 9]
	var legs := [[columns[0], shift, lift_a, -1], [columns[1], -shift, lift_b, 1]]
	if not striding:
		_leg(legs[0], hip + bob, lift_a > 0, false)
		_leg(legs[1], hip + bob, lift_b > 0, false)
	else:
		# Geride kalan bacak önce çizilir ve koyulaşır.
		var back := 0 if shift > -shift else 1
		_leg(legs[back], hip + bob, true, true)
		_leg(legs[1 - back], hip + bob, false, true)

	_image.blend_rect(upper, Rect2i(0, 0, W, hip), Vector2i(0, bob))


## leg: [x, kayma, kalkma, dış taraf]. Ayaklar yerdeyken en alt satıra basar.
## apart: bacak tek başına duruyor (iki yanı da çizgili); değilse öteki bacağa bitişik.
func _leg(leg: Array, top: int, behind: bool, apart: bool) -> void:
	var x: int = leg[0]
	var shift: int = leg[1]
	var outward: int = leg[3]
	var sole: int = H - 1 - leg[2]
	var skin: String = "s" if behind else "S"
	var fill: String = skin if _look.skirt else ("k" if behind else "K")
	for y in range(top, sole - 1):
		# Bacak kalçadan ayağa doğru açılır.
		var at := x + roundi(shift * float(y - top + 1) / maxi(sole - 1 - top, 1))
		if apart or outward < 0:
			_dot(at - 1, y, "D")
		if apart or outward > 0:
			_dot(at + 2, y, "D")
		# Bitişik bacaklarda ortadaki ince gölge ikisini ayırır.
		var inner := ("s" if _look.skirt else "k") if outward > 0 and not apart else fill
		_dot(at, y, inner)
		_dot(at + 1, y, fill)
	var start := x + shift + (-2 if outward < 0 else 0)
	var shoe := ["F", "f", "V", "F"] if outward < 0 else ["F", "V", "f", "F"]
	for i in 4:
		_dot(start + i, sole - 1, "F" if behind else shoe[i])
		_dot(start + i, sole, "F")


func _dot(x: int, y: int, key: String) -> void:
	if x >= 0 and x < W and y >= 0 and y < H:
		_image.set_pixel(x, y, _colors[key])


## Kollar bacakların tersine sallanır.
func _swing_arms(step: int) -> void:
	var swing: int = [1, 1, 0, -1, -1, -1, 0, 1][step]
	if swing == 0:
		return
	var top := 15 + TOP
	for side: Array in [[1, swing], [W - 5, -swing]]:
		var area := Rect2i(side[0], top, 4, 4)
		var arm := _image.get_region(area)
		_image.fill_rect(area, Color.TRANSPARENT)
		# Biri yukarı (öne), öteki aşağı (geriye); omuzdan kopmaz.
		_image.blend_rect(arm, Rect2i(0, 0, 4, 4), area.position + Vector2i(0, side[1]))
		if side[1] > 0: # aşağı inen kolun üstünde boşluk kalmasın
			_image.blit_rect(arm, Rect2i(0, 0, 4, 1), area.position)
