extends RefCounted
## Çiftlik oyunu tarzında iri başlı piksel karakterler (24x40), piksel piksel çizilir.
## view: 0 karşıdan, 1 çapraz ön, 2 çapraz arka, 3 arkadan, 4 ve 5 aynaları.
## step: -1 duruyor, 0..3 yürüme karesi.

const W := 24
const H := 40

var _image: Image
var _look: Dictionary


func draw(look: Dictionary, view: int, step: int) -> Image:
	_look = look
	_image = Image.create(W, H, false, Image.FORMAT_RGBA8)
	var mirrored := view > 3
	var kind: int = [0, 1, 2, 3, 2, 1][view]
	var bob := 1 if step == 0 or step == 2 else 0
	_legs(kind, step)
	_body(kind, bob, step)
	_head(kind, bob)
	var result := _outline()
	if mirrored:
		result.flip_x()
	return result


func _px(x: int, y: int, w: int, h: int, color: Color) -> void:
	_image.fill_rect(Rect2i(x, y, w, h).intersection(Rect2i(0, 0, W, H)), color)


## Satır satır yuvarlak şekil: her satır için [ilk sütun, son sütun].
func _rows(top: int, spans: Array, color: Color) -> void:
	for i in spans.size():
		_px(spans[i][0], top + i, spans[i][1] - spans[i][0] + 1, 1, color)


func _legs(kind: int, step: int) -> void:
	var skirt: bool = _look.skirt
	var leg: Color = _look.skin if skirt else _look.bottom
	var lift_left := 2 if step == 0 else 0
	var lift_right := 2 if step == 2 else 0
	var columns := [8, 13]
	if kind == 1:
		columns = [8, 12]
	elif kind == 2:
		columns = [9, 13]
	for i in 2:
		var x: int = columns[i]
		var lift: int = lift_left if i == 0 else lift_right
		# Yandan görünüşte adım atan ayak öne de kayar.
		var forward := -1 if lift > 0 and (kind == 1 or kind == 2) else 0
		_px(x, 29, 3, 8 - lift, leg if i == 0 else leg.darkened(0.12))
		if skirt:
			_px(x, 34 - lift, 3, 3, Color("f4f0e6")) # çorap
		_px(x - 1 + forward, 37 - lift, 4, 2, _look.shoes)
		_px(x - 1 + forward, 38 - lift, 4, 1, _look.shoes.darkened(0.3))


func _body(kind: int, bob: int, step: int) -> void:
	var shirt: Color = _look.shirt
	var shade := shirt.darkened(0.2)
	var light := shirt.lightened(0.18)
	var left := 7
	var width := 10
	if kind == 1 or kind == 2:
		left = 8
		width = 9
	var y := 19 + bob
	_px(left, y, width, 10, shirt)
	_px(left, y, 2, 9, light)
	_px(left + width - 3, y + 1, 3, 9, shade)
	# Kollar: yürürken ters yönlü sallanır.
	var swing := 0
	if step == 0:
		swing = 1
	elif step == 2:
		swing = -1
	var arms := [[left - 2, swing], [left + width, -swing]]
	for i in 2:
		var x: int = arms[i][0]
		var offset: int = arms[i][1]
		_px(x, y + 1 + offset, 2, 7, shade if i == 1 else shirt)
		_px(x, y + 8 + offset, 2, 2, _look.skin)
	if _look.skirt:
		_rows(y + 8, [[left, left + width - 1], [left - 1, left + width], [left - 1, left + width],
			[left - 2, left + width + 1]], _look.bottom)
		_px(left - 2, y + 11, width + 4, 1, _look.bottom.darkened(0.25))
		_px(left + 3, y + 9, 1, 2, _look.bottom.darkened(0.18))
		_px(left + 7, y + 9, 1, 2, _look.bottom.darkened(0.18))
	else:
		_px(left, y + 9, width, 2, _look.bottom)
		_px(left, y + 8, width, 1, Color("4a3030")) # kemer
	if kind <= 1:
		_details(left - (1 if kind == 1 else 0), width, y)
	elif _look.style == "ponytail" or _look.outfit == "hoodie":
		_px(left + 2, y, width - 4, 3, shade)


func _details(left: int, width: int, y: int) -> void:
	var middle := left + width / 2
	var cream := Color("f7eedb")
	match _look.outfit:
		"blazer":
			_px(middle - 2, y, 4, 2, cream)
			_px(middle - 1, y + 2, 2, 2, cream)
			_px(middle, y + 5, 1, 1, Color("ffd24a"))
			_px(middle, y + 7, 1, 1, Color("ffd24a"))
		"apron":
			_px(middle - 3, y + 3, 6, 8, Color("e9d3a6"))
			_px(middle - 3, y, 1, 3, Color("e9d3a6"))
			_px(middle + 2, y, 1, 3, Color("e9d3a6"))
			_px(middle - 2, y + 5, 2, 1, Color("e2564f"))
			_px(middle + 1, y + 7, 1, 2, Color("47a86a"))
			_px(middle - 1, y + 8, 1, 1, Color("4a7fd0"))
		"hoodie":
			_px(middle - 3, y, 6, 1, _look.shirt.darkened(0.3))
			_px(middle - 1, y + 1, 1, 3, cream)
			_px(middle + 1, y + 1, 1, 3, cream)
			_px(middle - 3, y + 6, 6, 3, _look.shirt.darkened(0.14))
		"phone":
			_px(middle - 2, y, 4, 1, cream)
			_px(middle - 1, y + 1, 2, 1, Color("5fd0d8"))
			_px(left - 1, y + 6, 2, 4, Color("ff7fae"))
		"shawl":
			_rows(y, [[left - 1, left + width], [left, left + width - 1], [left + 2, left + width - 3],
				[left + 4, left + width - 5]], Color("7d5c8c"))
			_px(middle - 1, y + 2, 2, 2, Color("ffd24a"))
		"headphones":
			_px(left, y, 2, 3, Color("33333f"))
			_px(left + width - 2, y, 2, 3, Color("33333f"))
			_px(middle - 3, y + 6, 6, 3, _look.shirt.darkened(0.22))


func _head(kind: int, bob: int) -> void:
	var skin: Color = _look.skin
	var hair: Color = _look.hair
	var dark := hair.darkened(0.28)
	var shine := hair.lightened(0.24)
	var y := 4 + bob
	var style: String = _look.style

	# Arkada kalan saç parçaları
	if style == "long":
		_rows(y + 6, [[4, 19], [4, 19], [4, 19], [4, 19], [4, 19], [4, 19], [4, 19], [4, 19], [4, 19], [4, 19],
			[4, 19], [5, 18], [5, 18], [6, 17], [7, 16]], hair)
		_px(16, y + 8, 3, 11, dark)
	elif style == "pigtails":
		for x: int in [1, 19]:
			_rows(y + 8, [[x + 1, x + 2], [x, x + 3], [x, x + 3], [x, x + 3], [x, x + 3], [x, x + 3],
				[x + 1, x + 3], [x + 1, x + 2]], hair)
			_px(x + 1, y + 7, 2, 2, Color("ff6f9f"))
	elif style == "ponytail" and kind == 1:
		_rows(y + 6, [[17, 20], [18, 21], [18, 22], [19, 22], [19, 22], [19, 22], [19, 21], [20, 21]], hair)

	# Yüz
	_rows(y + 2, [[7, 16], [6, 17], [5, 18], [5, 18], [5, 18], [5, 18], [5, 18], [5, 18], [5, 18], [5, 18],
		[5, 18], [6, 17], [7, 16], [9, 14]], skin)
	_px(16, y + 8, 3, 6, skin.darkened(0.1))

	if kind >= 2:
		# Arkadan: kafanın tamamı saç
		_rows(y, [[8, 15], [6, 17], [5, 18], [4, 19], [4, 19], [4, 19], [4, 19], [4, 19], [4, 19], [4, 19],
			[4, 19], [5, 18], [6, 17], [7, 16]], hair)
		_px(14, y + 3, 4, 9, dark)
		_px(7, y + 3, 3, 2, shine)
		if kind == 2: # yanaktan küçük bir parça
			_px(4, y + 9, 2, 4, skin)
			_px(6, y + 9, 1, 2, skin.darkened(0.12))
		match style:
			"ponytail":
				var x := 10 if kind == 3 else 14
				_px(x, y + 8, 4, 2, Color("ffd24a"))
				_rows(y + 10, [[x, x + 3], [x - 1, x + 4], [x - 1, x + 4], [x - 1, x + 4], [x - 1, x + 4],
					[x, x + 3], [x, x + 3], [x, x + 3], [x + 1, x + 2], [x + 1, x + 2]], hair)
				_px(x + 2, y + 11, 2, 7, dark)
			"long":
				_rows(y + 12, [[4, 19], [4, 19], [4, 19], [4, 19], [4, 19], [4, 19], [5, 18], [5, 18], [6, 17]], hair)
				_px(9, y + 9, 1, 11, dark)
				_px(14, y + 10, 1, 10, dark)
			"bun":
				_rows(y - 3, [[10, 13], [9, 14], [9, 14], [10, 13]], hair)
				_px(9, y, 6, 1, Color("e0634f"))
			"pigtails":
				_px(11, y + 2, 1, 11, dark) # ayrım çizgisi
		return

	# Önden ve çapraz: yüz hatları
	var shift := -2 if kind == 1 else 0
	for side: int in [0, 1]:
		var x := 7 + side * 8 + shift + (1 if kind == 1 and side == 0 else 0)
		_px(x, y + 8, 2, 1, dark) # kaş
		_px(x, y + 9, 2, 3, Color("2b1d2b"))
		_px(x, y + 11, 2, 1, _look.eyes)
		_px(x, y + 9, 1, 1, Color.WHITE)
		_px(x + (-1 if side == 0 else 1), y + 13, 2, 1, skin.lerp(Color("f0708a"), 0.5))
		if _look.glasses:
			# İnce çerçeve: yalnızca alt kenar ve dış yan, gözler kapanmasın.
			var frame := Color("8a6a9a")
			_px(x - 1, y + 12, 4, 1, frame)
			_px(x + (-1 if side == 0 else 2), y + 9, 1, 3, frame)
	if _look.glasses:
		_px(10 + shift, y + 9, 4, 1, Color("8a6a9a"))
	_px(11 + shift, y + 14, 2, 1, Color("b0485e"))
	if _look.get("lipstick", false):
		_px(11 + shift, y + 13, 2, 1, Color("d0566e"))

	# Saç: üst kısım ve kâkül
	_rows(y, [[8, 15], [6, 17], [5, 18], [4, 19], [4, 19], [4, 19]], hair)
	_px(7, y + 2, 4, 1, shine)
	_px(15, y + 3, 4, 3, dark)
	match style:
		"ponytail", "long":
			_rows(y + 6, [[4, 11], [4, 9], [4, 6]], hair)
			_px(15, y + 6, 5, 1, hair)
			_px(17, y + 7, 3, 3, hair)
			_px(4, y + 9, 2, 4, hair)
			_px(18, y + 9, 2, 4, dark)
		"pigtails":
			for x: int in [5, 8, 11, 14, 17]:
				_px(x, y + 6, 2, 2, hair)
			_px(4, y + 6, 2, 6, hair)
			_px(18, y + 6, 2, 6, hair)
		"bun":
			_rows(y - 3, [[10, 13], [9, 14], [9, 14]], hair)
			_px(4, y + 6, 3, 2, hair)
			_px(17, y + 6, 3, 2, hair)
			_px(4, y + 8, 2, 4, hair)
			_px(18, y + 8, 2, 4, dark)
		"short":
			_rows(y - 1, [[9, 16]], hair)
			_px(4, y + 6, 9, 1, hair)
			_px(4, y + 7, 2, 4, hair)
			_px(18, y + 6, 2, 5, dark)
	if kind == 1: # çapraz bakışta arka taraf daha çok saç
		_px(17, y + 6, 3, 8, hair)
		_px(18, y + 9, 1, 2, skin.darkened(0.15)) # kulak


## Koyu ama renkli dış çizgi.
func _outline() -> Image:
	var result: Image = _image.duplicate()
	for y in H:
		for x in W:
			if _image.get_pixel(x, y).a > 0.0:
				continue
			for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var next := Vector2i(x, y) + step
				if Rect2i(0, 0, W, H).has_point(next) and _image.get_pixelv(next).a > 0.0:
					result.set_pixel(x, y, _image.get_pixelv(next).lerp(Color("2c1530"), 0.72))
					break
	return result
