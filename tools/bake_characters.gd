extends SceneTree
## Karakter resimlerini üretir (tamamı kodla çizilen özgün resimler):
## - assets/characters/<ad>/0.png ... 5.png: 18x30 piksel karakter, 6 açı (pixel_sprites.gd)
## - walk_<açı>_<kare>.png: yürüme (yalnızca WALKERS)
## - portrait.png: konuşma balonundaki ayrıntılı çizim, 480x600 (portrait_art.gd)
## Kendi çizimlerini aynı ad ve boyutla koyabilirsin; o zaman bu aracı çalıştırma.
##
## Çalıştırma (pencereli): Godot.exe --path <proje> --script res://tools/bake_characters.gd

const PixelSprites := preload("res://tools/pixel_sprites.gd")
const PortraitArt := preload("res://tools/portrait_art.gd")
# Yürüme kareleri olanlar
const WALKERS := ["derya", "zeynep", "melis", "ped_a", "ped_b", "ped_c", "ped_d", "ped_e", "ped_f"]

const LOOKS := {
	"derya": {"shirt": Color("cc4350"), "bottom": Color("44558a"), "hair": Color("5a3226"),
		"skin": Color("ffd0a8"), "eyes": Color("9a5c34"), "shoes": Color("6a3a30"),
		"style": "ponytail", "outfit": "blazer", "skirt": false, "glasses": false},
	"elif": {"shirt": Color("4f86d6"), "bottom": Color("6a648f"), "hair": Color("d0652e"),
		"skin": Color("ffdcbc"), "eyes": Color("459a70"), "shoes": Color("7a4c36"),
		"style": "long", "outfit": "apron", "skirt": true, "glasses": false},
	"zeynep": {"shirt": Color("5cae6e"), "bottom": Color("4a5578"), "hair": Color("37304a"),
		"skin": Color("efbb93"), "eyes": Color("74482e"), "shoes": Color("e8e4dc"),
		"style": "bun", "outfit": "hoodie", "skirt": false, "glasses": true},
	"melis": {"shirt": Color("ac60cc"), "bottom": Color("f4ead8"), "hair": Color("f5c45c"),
		"skin": Color("ffe1c4"), "eyes": Color("4f84d0"), "shoes": Color("d05884"),
		"style": "pigtails", "outfit": "phone", "skirt": true, "glasses": false, "lipstick": true},
	"nermin": {"shirt": Color("dca23c"), "bottom": Color("7a564a"), "hair": Color("cfcad0"),
		"skin": Color("f2c8a8"), "eyes": Color("62606a"), "shoes": Color("4a3436"),
		"style": "bun", "outfit": "shawl", "skirt": true, "glasses": true, "lipstick": true},
	"kerem": {"shirt": Color("3cb0b0"), "bottom": Color("465678"), "hair": Color("422a20"),
		"skin": Color("e6ac84"), "eyes": Color("5c3a26"), "shoes": Color("ece9e2"),
		"style": "short", "outfit": "headphones", "skirt": false, "glasses": false, "male": true},
	# Zerrin (eski adı Ada), liseli: okul forması (beyaz gömlek, kravat, ekose etek)
	"ada": {"shirt": Color("eef0f6"), "bottom": Color("4c5a8c"), "hair": Color("a8461f"),
		"skin": Color("ffdcbc"), "eyes": Color("459a70"), "shoes": Color("33303c"),
		"style": "bob", "outfit": "uniform", "skirt": true, "glasses": false},
	# --- Sokaktaki yayalar (konuşma çizimi yok, hepsi yürür) ---
	"ped_a": {"shirt": Color("d0584a"), "bottom": Color("3e4a66"), "hair": Color("3a2a22"),
		"skin": Color("efbb93"), "eyes": Color("4a3226"), "shoes": Color("ece9e2"),
		"style": "short", "outfit": "hoodie", "skirt": false, "glasses": false, "male": true, "portrait": false},
	"ped_b": {"shirt": Color("e8b84a"), "bottom": Color("5a6c8e"), "hair": Color("7a4a2e"),
		"skin": Color("f6caa4"), "eyes": Color("5c3a26"), "shoes": Color("ece9e2"),
		"style": "long", "outfit": "hoodie", "skirt": false, "glasses": false, "portrait": false},
	"ped_c": {"shirt": Color("4a6a8a"), "bottom": Color("2e3040"), "hair": Color("1e1c22"),
		"skin": Color("c98e68"), "eyes": Color("3a2a22"), "shoes": Color("2e2a2c"),
		"style": "short", "outfit": "blazer", "skirt": false, "glasses": true, "male": true, "portrait": false},
	"ped_d": {"shirt": Color("9a7fd0"), "bottom": Color("5a4a5a"), "hair": Color("b04a3a"),
		"skin": Color("ffd8b8"), "eyes": Color("459a70"), "shoes": Color("33303c"),
		"style": "bob", "outfit": "hoodie", "skirt": false, "glasses": false, "portrait": false},
	"ped_e": {"shirt": Color("e0d0a8"), "bottom": Color("7a3a4a"), "hair": Color("cfcad0"),
		"skin": Color("eab08a"), "eyes": Color("5c3a26"), "shoes": Color("6a3a30"),
		"style": "bun", "outfit": "shawl", "skirt": true, "glasses": true, "portrait": false},
	"ped_f": {"shirt": Color("3ca08a"), "bottom": Color("3a3a3a"), "hair": Color("6a4a3a"),
		"skin": Color("f2c8a8"), "eyes": Color("4a3a2e"), "shoes": Color("ece9e2"),
		"style": "short", "outfit": "headphones", "skirt": false, "glasses": false, "male": true, "portrait": false},
}


func _initialize() -> void:
	var painter := PixelSprites.new()
	for id: String in LOOKS:
		var look: Dictionary = LOOKS[id]
		var folder := "res://assets/characters/" + id
		DirAccess.make_dir_recursive_absolute(folder)
		for view in 6:
			# Duruş kareleri: düz, nefes (_b), göz kırpma (_k) ve ikisi birden (_bk)
			for idle: Array in [["", false, false], ["_b", true, false], ["_k", false, true], ["_bk", true, true]]:
				painter.draw(look, view, -1, idle[1], idle[2]).save_png("%s/%d%s.png" % [folder, view, idle[0]])
			if id in WALKERS:
				for step in 8:
					painter.draw(look, view, step).save_png("%s/walk_%d_%d.png" % [folder, view, step])
		if look.get("portrait", true):
			await _portrait(look, folder + "/portrait.png")
		print("hazir: ", id)
	quit()


func _portrait(look: Dictionary, path: String) -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(960, 1200)
	viewport.transparent_bg = true
	viewport.msaa_2d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var art := PortraitArt.new()
	art.look = look
	viewport.add_child(art)
	root.add_child(viewport)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	image.resize(480, 600, Image.INTERPOLATE_LANCZOS)
	image.save_png(path)
	viewport.free()
