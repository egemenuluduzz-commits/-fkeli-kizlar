extends Node3D
## Evin kedisi: piksel tekir. Evde dolaşır, sık sık kapılara gidip içinden geçer (kanadı iter;
## kapı fiziği doors.gd), arada oturup göz kırpar, kuyruk sallar. Bir kapı onu biriyle
## sıkıştırırsa (ya da biri ona çarparsa) hızla yoldan çekilir: kedi herkese yol verir.

const Cutout := preload("res://scripts/cutout.gd")

const HOME := Vector3(0.6, 0.02, 6.55) # salonda, pencere dibi
const PIXEL := 0.04 # karakterlerden biraz ince piksel: kedi küçük dursun
const TINT := Color(0.97, 0.9, 0.86)
const SPEED := 0.85
const CELL := 0.2 # yol bulma ızgarası (metre)
const AREA := Rect2(-1.6, -0.9, 17.8, 12.2) # ev, balkonlar ve sahanlık

# Oturan kedi, önden: sol yarı (8 piksel); sağ yarı aynası.
const HALF := [
	"...o....", "..ofo...", "..offooo", ".offfdff", ".offffff", ".offeeff", ".offfffp",
	".offfwww", "..offfww", "..ofdfww", ".offdfww", ".offdfww", ".ofwwfff", "..oooooo",
]
const COLORS := {
	"o": Color("6b2230"), "f": Color("e3a15c"), "d": Color("b06a32"),
	"w": Color("f7ecdc"), "e": Color("4f9a5e"), "p": Color("e8808f"),
}

var _frames := {}
var _body: MeshInstance3D
var _shadow: Sprite3D
var _time := 0.0
var _state := "sit" # sit, walk
var _until := 3.0
var _path: Array[Vector2] = []
var _speed := SPEED
var _left := false
var _check_at := Vector2.ZERO
var _check_time := 0.0
var _free := {} # Vector2i -> bool, duvar ve eşyaya göre (bir kez ölçülür)
var _grid_row := 0

@onready var _walker := get_parent().get_node("../Walker")
@onready var _doors := get_parent().get_node_or_null("../Doors")


func _ready() -> void:
	for blink in [false, true]:
		for wag in [false, true]:
			_frames["sit %s %s" % [blink, wag]] = ImageTexture.create_from_image(_draw(blink, wag))
	for step in 4:
		var image := _side(step)
		_frames["walk %d r" % step] = ImageTexture.create_from_image(image)
		image.flip_x()
		_frames["walk %d l" % step] = ImageTexture.create_from_image(image)
	position = HOME
	var first: Texture2D = _frames["sit false false"]
	var size := Vector2(20, 14) * PIXEL
	_body = Cutout.create(size, size.y / 2.0, TINT)
	add_child(_body)
	_shadow = Sprite3D.new()
	_shadow.pixel_size = PIXEL
	_shadow.offset = Vector2(0, 7)
	_shadow.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_shadow.rotation.y = deg_to_rad(55.0)
	add_child(_shadow)
	_show(first)


## Bir kapı ya da biri onu sıkıştırdı: o yöne doğru hızla birkaç adım kaçar.
func flee(away: Vector2) -> void:
	if away.length() < 0.01:
		return
	var at := Vector2(position.x, position.z)
	for turn: float in [0.0, 0.7, -0.7, 1.4, -1.4]:
		var target := at + away.normalized().rotated(turn) * 0.9
		if _walker.is_free(target):
			_path = [target]
			_state = "walk"
			_speed = SPEED * 1.9
			_check_time = 0.0
			return


func _process(delta: float) -> void:
	_time += delta
	_measure_grid()
	match _state:
		"sit":
			var blink := fmod(_time, 3.7) < 0.16
			var wag := fmod(_time + 0.9, 2.3) < 0.45
			_show(_frames["sit %s %s" % [blink, wag]])
			if _time > _until and _grid_row < 0:
				_pick_target()
		"walk":
			_follow(delta)


func _follow(delta: float) -> void:
	if _path.is_empty():
		_sit(randf_range(2.0, 6.0))
		return
	var at := Vector2(position.x, position.z)
	var goal: Vector2 = _path[0]
	var gap := goal - at
	if gap.length() < 0.06:
		_path.pop_front()
		return
	var move := gap.normalized() * minf(_speed * delta, gap.length())
	position += Vector3(move.x, 0, move.y)
	if absf(gap.x) > 0.02:
		_left = gap.x < 0.0
	var step := int(_time * 8.0) % 4
	_show(_frames["walk %d %s" % [step, "l" if _left else "r"]])
	# Takıldıysa (kapı açılmıyor, biri yolda) vazgeçip başka yere gider.
	_check_time += delta
	if _check_time > 1.5:
		if at.distance_to(_check_at) < 0.08:
			_sit(1.0)
		_check_at = at
		_check_time = 0.0


func _sit(seconds: float) -> void:
	_state = "sit"
	_speed = SPEED
	_path.clear()
	_until = _time + seconds


## Yarısında bir kapıya gidip içinden geçer (kapıyla oynar), yarısında evde rastgele bir yere.
func _pick_target() -> void:
	var at := Vector2(position.x, position.z)
	var target := at
	if _doors and randf() < 0.55:
		var spots: Array = _doors.door_spots()
		var spot: Array = spots[randi() % spots.size()]
		var side := 1.0 if (at - spot[0]).dot(spot[1]) < 0.0 else -1.0 # kapının öbür yanına
		target = spot[0] + spot[1] * side * 0.9
	else:
		for attempt in 20:
			var guess := Vector2(randf_range(AREA.position.x, AREA.end.x), randf_range(AREA.position.y, AREA.end.y))
			if _is_open(_cell(guess)):
				target = guess
				break
	_path = _find_path(at, target)
	if _path.is_empty():
		_sit(1.5)
	else:
		_state = "walk"
		_check_at = at
		_check_time = 0.0


# --- Yol bulma ---------------------------------------------------------------------

## Izgarayı birkaç karede ölçer (açılışta takılma olmasın). Bitince _grid_row = -1.
func _measure_grid() -> void:
	if _grid_row < 0 or _walker._floors.is_empty():
		return
	var columns := int(AREA.size.x / CELL)
	var rows := int(AREA.size.y / CELL)
	for row in range(_grid_row, mini(_grid_row + 6, rows)):
		for column in columns:
			var cell := Vector2i(column, row)
			_free[cell] = _walker.is_free(_center(cell))
	_grid_row += 6
	if _grid_row >= rows:
		_grid_row = -1


func _find_path(from: Vector2, to: Vector2) -> Array[Vector2]:
	var start := _cell(from)
	var goal := _cell(to)
	var path: Array[Vector2] = []
	if not _is_open(goal):
		return path
	var came := {start: start}
	var queue := [start]
	var found := false
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_front()
		if cell == goal:
			found = true
			break
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = cell + step
			if not came.has(next) and _is_open(next):
				came[next] = cell
				queue.append(next)
	if not found:
		return path
	var cell := goal
	while cell != start:
		path.push_front(_center(cell))
		cell = came[cell]
	path.append(to)
	return path


func _is_open(cell: Vector2i) -> bool:
	return _free.get(cell, false)


func _cell(point: Vector2) -> Vector2i:
	return Vector2i(int((point.x - AREA.position.x) / CELL), int((point.y - AREA.position.y) / CELL))


func _center(cell: Vector2i) -> Vector2:
	return AREA.position + (Vector2(cell) + Vector2(0.5, 0.5)) * CELL


# --- Resimler ----------------------------------------------------------------------

func _show(texture: Texture2D) -> void:
	Cutout.show_picture(_body, texture)
	_shadow.texture = texture


## Oturan kedi (önden), 20x14 tuval içinde ortalı.
func _draw(blink: bool, wag: bool) -> Image:
	var image := Image.create(20, 14, false, Image.FORMAT_RGBA8)
	for y in HALF.size():
		var row: String = HALF[y]
		for x in 8:
			var key := row[x]
			if key == ".":
				continue
			if blink and key == "e":
				key = "o"
			image.set_pixel(x + 1, y, COLORS[key])
			image.set_pixel(16 - x, y, COLORS[key])
	var tail := [[16, 12, "f"], [17, 12, "f"], [18, 12, "o"], [17, 13, "o"], [16, 13, "o"], [18, 11, "o"], [17, 11, "o"]]
	if wag:
		tail = [[16, 12, "f"], [17, 11, "f"], [17, 10, "f"], [17, 9, "o"], [18, 10, "o"], [18, 11, "o"],
			[18, 12, "o"], [16, 13, "o"], [17, 12, "o"]]
	for pixel: Array in tail:
		image.set_pixel(pixel[0], pixel[1], COLORS[pixel[2]])
	return image


## Yürüyen kedi (yandan, sağa bakar), 20x14; step: 4 kare bacak.
func _side(step: int) -> Image:
	var image := Image.create(20, 14, false, Image.FORMAT_RGBA8)
	var fur: Color = COLORS.f
	var put := func(x: int, y: int, w: int, h: int, color: Color) -> void:
		image.fill_rect(Rect2i(x, y, w, h), color)
	put.call(4, 6, 11, 4, fur) # gövde
	put.call(13, 3, 5, 5, fur) # baş
	put.call(13, 1, 2, 2, fur) # kulaklar
	put.call(16, 1, 2, 2, fur)
	put.call(6, 6, 1, 3, COLORS.d) # tekir çizgileri
	put.call(9, 6, 1, 3, COLORS.d)
	put.call(12, 6, 1, 2, COLORS.d)
	put.call(6, 9, 7, 1, COLORS.w) # karın
	put.call(17, 6, 2, 1, COLORS.w) # ağız çevresi
	image.set_pixel(16, 5, COLORS.e)
	image.set_pixel(18, 5, COLORS.p)
	# Kuyruk: arkadan yukarı kıvrılır, adımla hafif sallanır
	put.call(2, 4 + step % 2, 2, 3, fur)
	put.call(3, 6, 2, 1, fur)
	# Bacaklar: çapraz çiftler sırayla öne çıkar
	var front: int = [0, 1, 0, -1][step]
	for leg: Array in [[5 + front, 10], [7 - front, 10], [12 + front, 10], [14 - front, 10]]:
		put.call(leg[0], leg[1], 1, 3, fur)
	# Kızıl dış çizgi
	var outline := image.duplicate()
	for y in 14:
		for x in 20:
			if image.get_pixel(x, y).a > 0.0:
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n := Vector2i(x, y) + d
				if n.x >= 0 and n.y >= 0 and n.x < 20 and n.y < 14 and image.get_pixelv(n).a > 0.0:
					outline.set_pixel(x, y, COLORS.o)
					break
	return outline
