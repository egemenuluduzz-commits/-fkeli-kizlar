@tool
extends RefCounted
## Dokular kodla üretilir, indirilen resim yoktur. Desenler gri tonludur; rengi malzeme verir.
## Dünya koordinatlı triplanar kullanıldığı için modellerin UV'sine gerek yoktur.

const SIZE := 256

# tür: [desenin kapladığı metre, pürüzlülük, kabartma gücü]
const KINDS := {
	"planks": [1.6, 0.55, 2.0],
	"tiles": [1.2, 0.25, 3.0],
	"plaster": [1.5, 0.95, 1.2],
	"grain": [0.9, 0.5, 0.8],
	"fabric": [0.35, 1.0, 2.5],
	"stone": [1.0, 0.7, 1.5],
}

static var _textures := {}
static var _materials := {}


static func material(kind: String, color: Color) -> StandardMaterial3D:
	var key := kind + color.to_html()
	if _materials.has(key):
		return _materials[key]
	var info: Array = KINDS[kind]
	var textures := _texture_pair(kind)
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.albedo_texture = textures[0]
	result.roughness = info[1]
	result.normal_enabled = true
	result.normal_texture = textures[1]
	result.uv1_triplanar = true
	result.uv1_world_triplanar = true
	result.uv1_scale = Vector3.ONE / float(info[0])
	_materials[key] = result
	return result


## Hazır dokular (açılış hızlı olsun diye): tools/bake_clay.gd ile üretilir.
const BAKED := "res://assets/surfaces/%s_%s.res"
## Doku üretme yöntemi değişirse artır: eski dosyalar yok sayılır.
const VERSION := 1


static func _texture_pair(kind: String) -> Array:
	if _textures.has(kind):
		return _textures[kind]
	var images := _baked(kind)
	if images.is_empty():
		images = generate(kind)
	var pair := [ImageTexture.create_from_image(images[0]), ImageTexture.create_from_image(images[1])]
	_textures[kind] = pair
	return pair


static func _baked(kind: String) -> Array:
	var images := []
	for part in ["shade", "height"]:
		var path := BAKED % [kind, part]
		if not ResourceLoader.exists(path):
			return []
		var image: Image = load(path)
		if image == null or image.get_meta("version", 0) != VERSION:
			return []
		images.append(image)
	return images


## Hazırlama aracı için: bütün dokuları üretip assets/surfaces içine kaydeder.
static func save_baked() -> int:
	DirAccess.make_dir_recursive_absolute("res://assets/surfaces")
	for kind: String in KINDS:
		var images := generate(kind)
		for i in 2:
			images[i].set_meta("version", VERSION)
			ResourceSaver.save(images[i], BAKED % [kind, ["shade", "height"][i]], ResourceSaver.FLAG_COMPRESS)
	return KINDS.size()


static func generate(kind: String) -> Array:
	var shade := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	var height := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	var fine := _noise(SIZE, SIZE, 0.12)
	var soft := _noise(SIZE, SIZE, 0.015)
	# Yatayda uzatılmış gürültü: ahşap damarı.
	var streaks := _noise(SIZE, SIZE / 8, 0.05)
	streaks.resize(SIZE, SIZE, Image.INTERPOLATE_BILINEAR)
	var random := RandomNumberGenerator.new()
	random.seed = 7
	var tones := []
	for i in 64:
		tones.append(random.randf())

	for y in SIZE:
		for x in SIZE:
			var f := fine.get_pixel(x, y).r - 0.5
			var s := soft.get_pixel(x, y).r - 0.5
			var g := streaks.get_pixel(x, y).r - 0.5
			var value := 1.0
			var bump := 0.5
			match kind:
				"planks":
					var row := y / 32
					var along := (x + int(tones[row] * SIZE)) % SIZE
					var board := (row * 2 + along / 128) % 64
					value = 0.82 + tones[board] * 0.18 + g * 0.35 + f * 0.08
					bump = 0.6 + g * 0.2
					if y % 32 < 2 or along % 128 < 2:
						value *= 0.55
						bump = 0.0
				"tiles":
					var tile := (y / 64) * 4 + x / 64
					value = 0.9 + tones[tile] * 0.08 + s * 0.15 + f * 0.04
					bump = 0.8
					if x % 64 < 3 or y % 64 < 3:
						value = 0.62 + f * 0.1
						bump = 0.0
				"plaster":
					value = 0.95 + s * 0.08 + f * 0.07
					bump = 0.5 + f * 0.5
				"grain":
					value = 0.9 + g * 0.55 + f * 0.08
					bump = 0.5 + g * 0.3
				"fabric":
					var over := ((x / 4) + (y / 4)) % 2 == 0
					var thread := sin(float(x if over else y) / 4.0 * PI)
					value = 0.84 + absf(thread) * 0.14 + f * 0.2
					bump = absf(thread)
				"stone":
					value = 0.9 + s * 0.3 + f * 0.35
					bump = 0.5 + f
			value = clampf(value, 0.0, 1.0)
			bump = clampf(bump, 0.0, 1.0)
			shade.set_pixel(x, y, Color(value, value, value))
			height.set_pixel(x, y, Color(bump, bump, bump))

	height.bump_map_to_normal_map(KINDS[kind][2])
	shade.generate_mipmaps()
	height.generate_mipmaps(true)
	return [shade, height]


static func _noise(width: int, height: int, frequency: float) -> Image:
	var noise := FastNoiseLite.new()
	noise.frequency = frequency
	return noise.get_seamless_image(width, height)
