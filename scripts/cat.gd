extends Node3D
## Evin kedisi: karakterlerle aynı tarzda piksel çizim, salonda oturur.
## Ara sıra göz kırpar ve kuyruğunu sallar. Resim kodla çizilir (18x14 piksel).

const Cutout := preload("res://scripts/cutout.gd")

const AT := Vector3(0.6, 0.02, 6.55) # salonda, televizyonun solunda pencere dibinde
const PIXEL := 0.04 # karakterlerden biraz ince piksel: kedi küçük dursun
const TINT := Color(0.97, 0.9, 0.86) # karakterlerdeki akşam tonu
const BLINK_SECONDS := 3.7
const TAIL_SECONDS := 2.3

# Sol yarı (8 piksel); sağ yarı aynası. o: çizgi, f: tüy, d: tekir çizgisi,
# w: beyaz, e: göz, p: burun.
const HALF := [
	"...o....",
	"..ofo...",
	"..offooo",
	".offfdff",
	".offffff",
	".offeeff",
	".offfffp",
	".offfwww",
	"..offfww",
	"..ofdfww",
	".offdfww",
	".offdfww",
	".ofwwfff",
	"..oooooo",
]
const COLORS := {
	"o": Color("6b2230"), "f": Color("e3a15c"), "d": Color("b06a32"),
	"w": Color("f7ecdc"), "e": Color("4f9a5e"), "p": Color("e8808f"),
}

var _frames := {} # "kırpma kuyruk" -> resim
var _body: MeshInstance3D
var _shadow: Sprite3D
var _time := 0.0


func _ready() -> void:
	for blink in [false, true]:
		for wag in [false, true]:
			_frames["%s %s" % [blink, wag]] = ImageTexture.create_from_image(_draw(blink, wag))
	var first: Texture2D = _frames["false false"]
	var size := Vector2(first.get_size()) * PIXEL
	position = AT
	_body = Cutout.create(size, size.y / 2.0, TINT)
	Cutout.show_picture(_body, first)
	add_child(_body)
	# Yalnızca gölge düşüren görünmez karton
	_shadow = Sprite3D.new()
	_shadow.texture = first
	_shadow.pixel_size = PIXEL
	_shadow.offset = Vector2(0, first.get_height() / 2.0)
	_shadow.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_shadow.rotation.y = deg_to_rad(55.0)
	add_child(_shadow)


func _process(delta: float) -> void:
	_time += delta
	var blink := fmod(_time, BLINK_SECONDS) < 0.16
	var wag := fmod(_time + 0.9, TAIL_SECONDS) < 0.45
	var frame: Texture2D = _frames["%s %s" % [blink, wag]]
	Cutout.show_picture(_body, frame)
	_shadow.texture = frame


func _draw(blink: bool, wag: bool) -> Image:
	var image := Image.create(18, 14, false, Image.FORMAT_RGBA8)
	for y in HALF.size():
		var row: String = HALF[y]
		for x in 8:
			var key := row[x]
			if key == ".":
				continue
			if blink and key == "e":
				key = "o"
			image.set_pixel(x, y, COLORS[key])
			image.set_pixel(15 - x, y, COLORS[key])
	# Kuyruk: yerde kıvrık, sallanınca yukarı kalkar.
	var tail := [[15, 12, "f"], [16, 12, "f"], [17, 12, "o"], [16, 13, "o"], [15, 13, "o"], [17, 11, "o"], [16, 11, "o"]]
	if wag:
		tail = [[15, 12, "f"], [16, 11, "f"], [16, 10, "f"], [16, 9, "o"], [17, 10, "o"], [17, 11, "o"],
			[17, 12, "o"], [15, 13, "o"], [16, 12, "o"]]
	for pixel: Array in tail:
		image.set_pixel(pixel[0], pixel[1], COLORS[pixel[2]])
	return image
