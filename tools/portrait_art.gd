extends Node2D
## Konuşma balonundaki ayrıntılı karakter çizimi (480x600 düzleminde, yumuşak hatlı).

var look: Dictionary

const LINE := Color("4a2a3c")


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * 2.0) # 2 kat çizilip küçültülür
	_hair_back()
	_shoulders()
	_neck()
	_face()
	_eyes()
	_nose_mouth()
	_hair_front()
	_extras()


## Noktalardan geçen yumuşak eğri (Catmull-Rom).
func _smooth(points: Array, closed := true, steps := 10) -> PackedVector2Array:
	var result := PackedVector2Array()
	var count := points.size()
	var last := count if closed else count - 1
	for i in last:
		var p0: Vector2 = points[posmod(i - 1, count) if closed else maxi(i - 1, 0)]
		var p1: Vector2 = points[i]
		var p2: Vector2 = points[(i + 1) % count]
		var p3: Vector2 = points[(i + 2) % count if closed else mini(i + 2, count - 1)]
		for s in steps:
			var t := float(s) / steps
			result.append(0.5 * ((2.0 * p1) + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t
				+ (3.0 * p1 - p0 - 3.0 * p2 + p3) * t * t * t))
	if not closed:
		result.append(points[count - 1])
	return result


func _shape(points: Array, color: Color, outline := 3.0, steps := 10) -> void:
	var polygon := _smooth(points, true, steps)
	if not Geometry2D.triangulate_polygon(polygon).is_empty():
		draw_colored_polygon(polygon, color)
	if outline > 0.0:
		polygon.append(polygon[0])
		draw_polyline(polygon, color.lerp(LINE, 0.7), outline, true)


func _stroke(points: Array, color: Color, width: float) -> void:
	draw_polyline(_smooth(points, false), color, width, true)


func _oval(center: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 40:
		points.append(center + Vector2(cos(i * TAU / 40.0), sin(i * TAU / 40.0)) * radius)
	draw_colored_polygon(points, color)


## Sağ yarıyı verip sola aynalar (yukarıdan aşağı sırayla).
func _mirror(right: Array) -> Array:
	var points := right.duplicate()
	for i in range(right.size() - 1, -1, -1):
		var p: Vector2 = right[i]
		if absf(p.x - 240.0) > 0.5:
			points.append(Vector2(480.0 - p.x, p.y))
	return points


func _hair_back() -> void:
	var hair: Color = look.hair
	var dark := hair.darkened(0.22)
	match look.style:
		"long":
			_shape(_mirror([Vector2(240, 62), Vector2(350, 100), Vector2(392, 220), Vector2(398, 380),
				Vector2(416, 500), Vector2(370, 548), Vector2(320, 470)]), dark)
			for x: float in [118.0, 150.0, 330.0, 362.0]:
				_stroke([Vector2(x, 220), Vector2(x - 8, 370), Vector2(x + 10, 500)], hair.lightened(0.12), 5.0)
		"ponytail":
			_shape([Vector2(320, 120), Vector2(420, 150), Vector2(438, 280), Vector2(414, 420), Vector2(366, 480),
				Vector2(380, 360), Vector2(360, 240)], dark)
			_stroke([Vector2(380, 170), Vector2(418, 280), Vector2(392, 420)], hair.lightened(0.15), 5.0)
			_shape([Vector2(330, 128), Vector2(368, 132), Vector2(370, 164), Vector2(336, 158)], Color("ffd24a"))
		"pigtails":
			for side: float in [-1.0, 1.0]:
				var c := 240.0 + side * 168.0
				_shape([Vector2(c - side * 40, 200), Vector2(c + side * 20, 230), Vector2(c + side * 36, 320),
					Vector2(c + side * 6, 410), Vector2(c - side * 4, 340), Vector2(c - side * 36, 270)], hair)
				_stroke([Vector2(c - side * 10, 230), Vector2(c + side * 18, 310), Vector2(c + side * 6, 385)], dark, 5.0)
				_oval(Vector2(c - side * 36, 214), Vector2(19, 19), Color("ff6f9f"))
				_oval(Vector2(c - side * 40, 208), Vector2(6, 6), Color("ffc4d6"))
		"bun":
			_shape(_mirror([Vector2(240, 20), Vector2(292, 34), Vector2(300, 76), Vector2(268, 104)]), hair)
			_stroke([Vector2(205, 55), Vector2(240, 36), Vector2(278, 58)], dark, 5.0)
	if look.get("male", false): # kısa saç: kulakların üstünde biter
		_shape(_mirror([Vector2(240, 66), Vector2(322, 90), Vector2(358, 170), Vector2(348, 232), Vector2(312, 240)]),
			hair.darkened(0.1))
		return
	_shape(_mirror([Vector2(240, 70), Vector2(330, 96), Vector2(368, 190), Vector2(362, 300), Vector2(320, 350)]), dark)


func _shoulders() -> void:
	var shirt: Color = look.shirt
	_shape(_mirror([Vector2(240, 398), Vector2(296, 410), Vector2(372, 444), Vector2(408, 510),
		Vector2(424, 606), Vector2(240, 610)]), shirt, 4.0)
	# Gölge ve kıvrımlar
	for side: float in [-1.0, 1.0]:
		var x := 240.0 + side * 130.0
		_shape([Vector2(x, 470), Vector2(x + side * 30, 520), Vector2(x + side * 44, 600), Vector2(x + side * 6, 600)],
			shirt.darkened(0.16), 0.0)
		_stroke([Vector2(x - side * 10, 500), Vector2(x - side * 2, 545), Vector2(x - side * 12, 600)],
			shirt.darkened(0.3), 3.0)
	var cream := Color("fbf3e2")
	match look.outfit:
		"blazer":
			_shape(_mirror([Vector2(240, 402), Vector2(282, 410), Vector2(262, 482), Vector2(240, 522)]), cream)
			for side: float in [-1.0, 1.0]:
				_shape([Vector2(240 + side * 46, 408), Vector2(240 + side * 92, 436), Vector2(240 + side * 66, 466),
					Vector2(240 + side * 74, 482), Vector2(240 + side * 6, 556), Vector2(240 + side * 26, 476)],
					shirt.darkened(0.24), 3.0, 4)
			_oval(Vector2(240, 576), Vector2(10, 10), Color("ffd24a"))
		"apron":
			_shape(_mirror([Vector2(240, 476), Vector2(318, 482), Vector2(330, 610), Vector2(240, 610)]), Color("ecd7aa"), 3.0, 4)
			for side: float in [-1.0, 1.0]:
				_stroke([Vector2(240 + side * 70, 480), Vector2(240 + side * 56, 412)], Color("c9ac74"), 12.0)
			for dot: Array in [[214, 530, "e2564f"], [268, 566, "47a86a"], [196, 578, "4a7fd0"], [282, 512, "f0b93c"]]:
				_shape([Vector2(dot[0] - 14, dot[1]), Vector2(dot[0], dot[1] - 10), Vector2(dot[0] + 15, dot[1] - 2),
					Vector2(dot[0] + 4, dot[1] + 12)], Color(dot[2]), 0.0)
		"hoodie", "headphones":
			_shape(_mirror([Vector2(240, 446), Vector2(308, 410), Vector2(330, 438), Vector2(270, 488)]),
				shirt.darkened(0.14))
			for side: float in [-1.0, 1.0]:
				_stroke([Vector2(240 + side * 30, 478), Vector2(240 + side * 36, 545)], cream, 6.0)
				_oval(Vector2(240 + side * 36, 550), Vector2(7, 10), cream)
		"uniform":
			for side: float in [-1.0, 1.0]:
				_shape([Vector2(240, 420), Vector2(240 + side * 52, 400), Vector2(240 + side * 70, 448),
					Vector2(240 + side * 18, 462)], cream, 3.0, 3)
				_stroke([Vector2(240 + side * 96, 452), Vector2(240 + side * 120, 610)], Color("4c5a8c"), 22.0)
			_shape([Vector2(226, 430), Vector2(254, 430), Vector2(248, 456), Vector2(232, 456)], Color("b8303f"), 3.0, 3)
			_shape([Vector2(232, 456), Vector2(248, 456), Vector2(266, 580), Vector2(240, 608), Vector2(214, 580)],
				Color("b8303f"), 3.0, 3)
			_stroke([Vector2(226, 520), Vector2(256, 500)], Color("f0c348"), 6.0)
			_shape([Vector2(306, 500), Vector2(348, 500), Vector2(346, 534), Vector2(327, 548), Vector2(308, 534)],
				Color("4c5a8c"), 3.0, 3)
			_oval(Vector2(327, 521), Vector2(9, 9), Color("f0c348"))
		"phone":
			_shape(_mirror([Vector2(240, 432), Vector2(286, 408), Vector2(306, 424), Vector2(262, 452)]), cream)
			_stroke([Vector2(206, 420), Vector2(240, 466), Vector2(274, 420)], Color("d9b44a"), 3.0)
			_oval(Vector2(240, 474), Vector2(11, 13), Color("5fd0d8"))
		"shawl":
			_shape(_mirror([Vector2(240, 506), Vector2(300, 448), Vector2(372, 446), Vector2(416, 540),
				Vector2(330, 556), Vector2(240, 610)]), Color("7d5c8c"), 4.0, 6)
			for i in 9:
				var x := 120.0 + i * 30.0
				_stroke([Vector2(x, 540 - absf(i - 4) * 4), Vector2(x + 4, 575)], Color("9b7aaa"), 3.0)
			_oval(Vector2(240, 512), Vector2(15, 15), Color("ffd24a"))
			_oval(Vector2(240, 512), Vector2(7, 7), Color("b8485a"))


func _neck() -> void:
	var skin: Color = look.skin
	_shape(_mirror([Vector2(240, 318), Vector2(274, 330), Vector2(276, 402), Vector2(240, 430)]), skin, 2.5, 6)
	_shape(_mirror([Vector2(240, 352), Vector2(274, 336), Vector2(274, 372), Vector2(240, 388)]), skin.darkened(0.14), 0.0)


func _face() -> void:
	var skin: Color = look.skin
	for side: float in [-1.0, 1.0]:
		_oval(Vector2(240 + side * 108, 252), Vector2(17, 27), skin.darkened(0.06))
		_stroke([Vector2(240 + side * 108, 238), Vector2(240 + side * 116, 252), Vector2(240 + side * 106, 266)],
			skin.darkened(0.25), 3.0)
	var male: bool = look.get("male", false)
	var chin := Vector2(296, 360) if male else Vector2(280, 356)
	_shape(_mirror([Vector2(240, 108), Vector2(308, 128), Vector2(342, 196), Vector2(342, 262),
		Vector2(334 if male else 320, 320), chin, Vector2(240, 376)]), skin, 3.0)
	_shape([Vector2(318, 180), Vector2(340, 230), Vector2(336, 290), Vector2(296, 344), Vector2(316, 286),
		Vector2(320, 230)], skin.darkened(0.08), 0.0)
	for side: float in [-1.0, 1.0]:
		for i in (1 if male else 3):
			_oval(Vector2(240 + side * 66, 290), Vector2(30 - i * 7, 15 - i * 3), Color(0.95, 0.4, 0.45, 0.1))


func _eyes() -> void:
	var iris: Color = look.eyes
	for side: float in [-1.0, 1.0]:
		var c := Vector2(240 + side * 52, 250)
		var white := _mirror_eye(c, [Vector2(-29, 3), Vector2(-18, -15), Vector2(4, -20), Vector2(27, -9),
			Vector2(26, 8), Vector2(6, 19), Vector2(-17, 16)], side)
		_shape(white, Color("fdfaf6"), 0.0)
		_oval(c + Vector2(0, 1), Vector2(16, 19), iris.darkened(0.35))
		_oval(c + Vector2(0, 5), Vector2(13, 13), iris)
		_oval(c + Vector2(0, 11), Vector2(9, 6), iris.lightened(0.4))
		_oval(c + Vector2(0, 0), Vector2(7, 9), Color("1e1220"))
		_oval(c + Vector2(-6, -7), Vector2(5.5, 6.5), Color.WHITE)
		_oval(c + Vector2(6, 9), Vector2(2.6, 2.6), Color.WHITE)
		# Üst kapak, kirpik, alt kapak
		var lid := _mirror_eye(c, [Vector2(-30, 2), Vector2(-17, -17), Vector2(5, -22), Vector2(30, -10)], side)
		var male: bool = look.get("male", false)
		_stroke(lid, LINE, 4.5 if male else 7.0)
		if not male: # uzun kirpikler
			_stroke(_mirror_eye(c, [Vector2(28, -10), Vector2(38, -17)], side), LINE, 4.0)
			_stroke(_mirror_eye(c, [Vector2(24, -2), Vector2(35, -3)], side), LINE, 3.0)
		_stroke(_mirror_eye(c, [Vector2(-12, 20), Vector2(6, 22), Vector2(20, 13)], side), LINE.lightened(0.25), 2.5)
		_stroke(_mirror_eye(c, [Vector2(-24, -27), Vector2(-2, -33), Vector2(24, -25)], side), look.hair.lerp(LINE, 0.5), 2.0)
		# Kaş
		var brow := [Vector2(-28, -40), Vector2(-4, -50), Vector2(30, -42), Vector2(-2, -44)]
		if male: # kalın, düz kaş
			brow = [Vector2(-30, -36), Vector2(-6, -46), Vector2(34, -40), Vector2(30, -32), Vector2(-6, -35)]
		_shape(_mirror_eye(c, brow, side), look.hair.darkened(0.2), 0.0)


## Gözün dış ucu her iki tarafta da yana bakar.
func _mirror_eye(center: Vector2, offsets: Array, side: float) -> Array:
	var points := []
	for offset: Vector2 in offsets:
		points.append(center + Vector2(offset.x * side, offset.y))
	return points


func _nose_mouth() -> void:
	var skin: Color = look.skin
	_stroke([Vector2(244, 268), Vector2(250, 292), Vector2(238, 297)], skin.darkened(0.3), 3.0)
	_oval(Vector2(236, 282), Vector2(4, 9), Color(1, 1, 1, 0.22))
	if look.get("male", false):
		_stroke([Vector2(214, 324), Vector2(240, 328), Vector2(268, 322)], LINE, 3.0)
		_stroke([Vector2(228, 336), Vector2(252, 336)], skin.darkened(0.2), 2.5)
		return
	var lip: Color = Color("c8586c") if look.get("lipstick", false) else skin.darkened(0.12).lerp(Color("c8586c"), 0.6)
	_shape([Vector2(214, 322), Vector2(230, 317), Vector2(240, 320), Vector2(250, 317), Vector2(266, 322),
		Vector2(250, 324), Vector2(230, 324)], lip.darkened(0.1), 0.0, 6)
	_shape([Vector2(218, 325), Vector2(240, 327), Vector2(262, 325), Vector2(250, 336), Vector2(230, 336)], lip, 0.0, 8)
	_stroke([Vector2(212, 322), Vector2(228, 325), Vector2(240, 326), Vector2(252, 325), Vector2(268, 320)], LINE, 2.6)
	_oval(Vector2(232, 331), Vector2(7, 2.5), Color(1, 1, 1, 0.35))
	if look.style == "bun" and look.outfit == "shawl": # yaş çizgileri
		for side: float in [-1.0, 1.0]:
			_stroke([Vector2(240 + side * 34, 296), Vector2(240 + side * 46, 322)], skin.darkened(0.22), 2.0)
			_stroke([Vector2(240 + side * 86, 268), Vector2(240 + side * 98, 262)], skin.darkened(0.22), 2.0)


func _hair_front() -> void:
	var hair: Color = look.hair
	var shine := hair.lightened(0.28)
	var dark := hair.darkened(0.25)
	var fringe: Array
	match look.style:
		"short":
			fringe = [Vector2(132, 214), Vector2(126, 140), Vector2(170, 78), Vector2(252, 56), Vector2(330, 84),
				Vector2(356, 150), Vector2(346, 216), Vector2(326, 166), Vector2(292, 154), Vector2(270, 172),
				Vector2(258, 146), Vector2(214, 166), Vector2(196, 148), Vector2(156, 170)]
		"bun":
			fringe = [Vector2(130, 262), Vector2(128, 150), Vector2(176, 90), Vector2(240, 74), Vector2(304, 90),
				Vector2(352, 150), Vector2(350, 262), Vector2(332, 188), Vector2(292, 140), Vector2(244, 124),
				Vector2(196, 140), Vector2(150, 188)]
		"pigtails":
			fringe = [Vector2(128, 260), Vector2(122, 150), Vector2(168, 84), Vector2(240, 62), Vector2(314, 84),
				Vector2(358, 150), Vector2(352, 260), Vector2(330, 176), Vector2(306, 206), Vector2(288, 164),
				Vector2(262, 204), Vector2(240, 162), Vector2(214, 206), Vector2(194, 166), Vector2(170, 208),
				Vector2(152, 178)]
		_: # yandan ayrılmış uzun kâkül
			fringe = [Vector2(126, 300), Vector2(118, 170), Vector2(156, 92), Vector2(236, 60), Vector2(318, 80),
				Vector2(362, 160), Vector2(358, 296), Vector2(336, 208), Vector2(306, 152), Vector2(280, 132),
				Vector2(268, 172), Vector2(222, 204), Vector2(166, 216), Vector2(146, 240)]
	_shape(fringe, hair, 3.5)
	# Tutamlar ve parlaklık
	_stroke([Vector2(262, 78), Vector2(214, 108), Vector2(168, 170)], dark, 3.0)
	_stroke([Vector2(270, 82), Vector2(250, 124), Vector2(214, 168)], dark, 2.5)
	_stroke([Vector2(282, 80), Vector2(326, 116), Vector2(344, 178)], dark, 3.0)
	_stroke([Vector2(160, 128), Vector2(196, 96), Vector2(232, 86)], shine, 7.0)
	_stroke([Vector2(170, 142), Vector2(192, 118), Vector2(214, 108)], shine, 3.5)
	_stroke([Vector2(296, 96), Vector2(322, 114), Vector2(336, 142)], shine, 5.0)


func _extras() -> void:
	if look.glasses:
		var frame := Color("5a4668")
		for side: float in [-1.0, 1.0]:
			var ring := _smooth([Vector2(240 + side * 14, 238), Vector2(240 + side * 52, 222), Vector2(240 + side * 92, 236),
				Vector2(240 + side * 86, 274), Vector2(240 + side * 50, 284), Vector2(240 + side * 20, 270)])
			draw_colored_polygon(ring, Color(0.75, 0.9, 1.0, 0.13))
			ring.append(ring[0])
			draw_polyline(ring, frame, 5.0, true)
			_stroke([Vector2(240 + side * 90, 238), Vector2(240 + side * 108, 236)], frame, 4.0)
			_stroke([Vector2(240 + side * 66, 230), Vector2(240 + side * 40, 262)], Color(1, 1, 1, 0.45), 4.0)
		_stroke([Vector2(226, 240), Vector2(240, 234), Vector2(254, 240)], frame, 4.0)
	match look.outfit:
		"uniform":
			_shape([Vector2(300, 128), Vector2(344, 142), Vector2(338, 162), Vector2(294, 148)], Color("ff6f9f"), 3.0, 4)
		"headphones":
			for side: float in [-1.0, 1.0]:
				_shape([Vector2(240 + side * 46, 398), Vector2(240 + side * 92, 386), Vector2(240 + side * 104, 438),
					Vector2(240 + side * 60, 454)], Color("3a3a48"), 3.0)
				_oval(Vector2(240 + side * 76, 420), Vector2(15, 20), Color("5a5a6c"))
		"shawl", "blazer":
			for side: float in [-1.0, 1.0]:
				_oval(Vector2(240 + side * 110, 286), Vector2(7, 8), Color("ffd24a"))
		"apron":
			_shape([Vector2(310, 116), Vector2(350, 128), Vector2(346, 146), Vector2(306, 134)], Color("5fd0d8"), 3.0, 4)
