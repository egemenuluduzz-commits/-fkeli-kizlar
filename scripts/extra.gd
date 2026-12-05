extends Node3D
## Açılış sahnesindeki figüran (ve sahne dışındaki Demet): karakterlerle aynı piksel karton.
## Hikâye karakterlerinden farkı: ismi ve konuşma çizimi yoktur, yalnızca sahnede yürür, durur.
## Resimler assets/characters/<klasör>/ içindedir (bake_characters.gd).

const Cutout := preload("res://scripts/cutout.gd")

const PIXEL := 1.7 / 30.0 # characters.gd ile aynı piksel boyu
const TINT := Color(0.97, 0.9, 0.86)
const VIEWS := 6
const WALK_FPS := 11.0

var folder := ""
var facing := 0.0 # radyan, 0 = kameraya doğru (evin önü)
var phase := 0.0 # herkes aynı anda nefes almasın
var speed := 1.5 # metre/saniye

var _idle := [] # [görünüş][0 düz, 1 nefes, 2 kırpma, 3 ikisi]
var _walk := []
var _body: MeshInstance3D
var _shadow: Sprite3D
var _time := 0.0
var _walk_time := -1.0 # < 0: duruyor


static func create(id: String, at: Vector3, heading := 0.0) -> Node3D:
	var extra: Node3D = load("res://scripts/extra.gd").new()
	extra.folder = id
	extra.position = at
	extra.facing = heading
	extra.phase = randf() * 3.0
	return extra


func _ready() -> void:
	var path := "res://assets/characters/%s/" % folder
	for view in VIEWS:
		_idle.append([load(path + "%d.png" % view), load(path + "%d_b.png" % view),
			load(path + "%d_k.png" % view), load(path + "%d_bk.png" % view)])
	if ResourceLoader.exists(path + "walk_0_0.png"):
		for view in VIEWS:
			for step in 8:
				_walk.append(load(path + "walk_%d_%d.png" % [view, step]))
	var first: Texture2D = _idle[0][0]
	var image := first.get_image()
	var feet := image.get_used_rect().end.y - image.get_height() / 2.0
	var size := Vector2(image.get_size()) * PIXEL
	_body = Cutout.create(size, feet * PIXEL, TINT)
	add_child(_body)
	_shadow = Sprite3D.new()
	_shadow.pixel_size = PIXEL
	_shadow.offset = Vector2(0, feet)
	_shadow.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_shadow.rotation.y = deg_to_rad(55.0)
	add_child(_shadow)
	_show(first)


## Noktalar boyunca yürür (x, z); bitince durur ve son yöne bakar.
func walk_path(points: Array, pace := -1.0) -> void:
	if pace > 0.0:
		speed = pace
	for point: Vector2 in points:
		var goal := Vector3(point.x, position.y, point.y)
		while position.distance_to(goal) > 0.02:
			var step := minf(speed * get_process_delta_time(), position.distance_to(goal))
			var direction := (goal - position).normalized()
			facing = atan2(direction.x, direction.z)
			position += direction * step
			if _walk_time < 0.0:
				_walk_time = 0.0
			await get_tree().process_frame
	_walk_time = -1.0


func face(direction: Vector2) -> void:
	facing = atan2(direction.x, direction.y)


func _process(delta: float) -> void:
	_time += delta
	var camera := get_viewport().get_camera_3d()
	if camera == null or _idle.is_empty():
		return
	var toward := camera.global_basis.z
	var view := posmod(roundi((atan2(toward.x, toward.z) - facing) / (TAU / VIEWS)), VIEWS)
	var picture: Texture2D
	if _walk_time >= 0.0 and not _walk.is_empty():
		_walk_time += delta
		picture = _walk[view * 8 + (int(_walk_time * WALK_FPS) + 2) % 8]
	else:
		var breath := int(fmod(_time + phase, 3.2) > 1.76)
		var blink := int(fmod(_time + phase * 1.7, 4.1) < 0.14)
		picture = _idle[view][breath + blink * 2]
	_show(picture)


func _show(picture: Texture2D) -> void:
	Cutout.show_picture(_body, picture)
	_shadow.texture = picture
