extends SceneTree
## Kil şekillerini assets/clay_meshes.res dosyasına, yüzey dokularını assets/surfaces içine kaydeder.
## Ev, eşya, şehir ya da clay.gd değişince yeniden çalıştır.
##
## Çalıştırma: Godot.exe --headless --path <proje> --script res://tools/bake_clay.gd


func _initialize() -> void:
	var clay: GDScript = load("res://scripts/clay.gd")
	clay.start_fresh()
	var scene: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	print("kaydedilen sekil: ", clay.save_library())
	print("kaydedilen doku: ", load("res://scripts/surfaces.gd").save_baked())
	quit()
