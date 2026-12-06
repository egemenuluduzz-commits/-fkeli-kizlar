extends Node3D
## Sokaktaki yaya: karakterlerle aynı piksel karton (6 yön, nefes, göz kırpma, 8 kare yürüme).
## Yolu şehir (city.gd) yönetir; bu düğüm yalnızca yerini ve resmini günceller.

const Cutout := preload("res://scripts/cutout.gd")

const PIXEL := 1.7 / 30.0
const TINT := Color(0.97, 0.9, 0.86)
const VIEWS := 6
const WALK_FPS := 9.0

var folder := ""
var facing := 0.0 # radyan, 0 = evin önüne (+z) bakar
var walking := false

var _idle := []
var _walk := []
var _body: MeshInstance3D
var _shadow: Sprite3D
var _time := 0.0
var _phase := 0.0
var _walk_time := 0.0


func _ready() -> void:
	_phase = randf() * 3.0
	var path := "res://assets/characters/%s/" % folder
	for view in VIEWS:
		_idle.append([load(path + "%d.png" % view), load(path + "%d_b.png" % view),
			load(path + "%d_k.png" % view), load(path + "%d_bk.png" % view)])
		for step in 8:
			_walk.append(load(path + "walk_%d_%d.png" % [view, step]))
	var image: Image = _idle[0][0].get_image()
	var feet := image.get_used_rect().end.y - image.get_height() / 2.0
	var size := Vector2(image.get_size()) * PIXEL
	_body = Cutout.create(size, feet * PIXEL, TINT)
	_body.set_meta("clay", true) # kil işlemi kartonu bozmasın
	add_child(_body)
	_shadow = Sprite3D.new()
	_shadow.pixel_size = PIXEL
	_shadow.offset = Vector2(0, feet)
	_shadow.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_shadow.rotation.y = deg_to_rad(55.0)
	add_child(_shadow)


func _process(delta: float) -> void:
	_time += delta
	var camera := get_viewport().get_camera_3d()
	if camera == null or _idle.is_empty():
		return
	var toward := camera.global_basis.z
	# Tam yana yürürken çapraz önden görünür (characters.gd ile aynı kural).
	var angle := wrapf(atan2(toward.x, toward.z) - facing, -PI, PI)
	var index := int(ceil(absf(angle) / (TAU / VIEWS) - 0.5))
	var view := posmod(index if angle >= 0.0 else -index, VIEWS)
	var picture: Texture2D
	if walking:
		_walk_time += delta
		picture = _walk[view * 8 + (int(_walk_time * WALK_FPS) + 2) % 8]
	else:
		var breath := int(fmod(_time + _phase, 3.2) > 1.76)
		var blink := int(fmod(_time + _phase * 1.7, 4.1) < 0.14)
		picture = _idle[view][breath + blink * 2]
	Cutout.show_picture(_body, picture)
	_shadow.texture = picture
