extends Control
## Sade pano: krem zemin, ince altın çerçeve, köşelerde küçük bir süs.
## Kendi resmini kullanmak için assets/ui/<skin>.png koy (ör. dialogue_box.png, clock.png);
## dosya varsa çizim yerine o gösterilir.

const GOLD := Color("edbe7f")
const TERRACOTTA := Color("8f4356")
const INK := Color("342039")
const SKIN_MARGIN := 24 # PNG'nin köşelerinden gerilmeyen pay (piksel)

## PNG dosyasının adı (uzantısız).
var night := false
var skin := "dialogue_box"
## Konuşma balonu kuyruğu: genişliğin oranı (0..1), negatifse yok.
var tail := -1.0:
	set(value):
		tail = value
		queue_redraw()


func _ready() -> void:
	resized.connect(queue_redraw)


func _draw() -> void:
	var area := Rect2(Vector2.ZERO, size)
	var path := "res://assets/ui/%s.png" % skin
	if ResourceLoader.exists(path):
		var texture := StyleBoxTexture.new()
		texture.texture = load(path)
		texture.set_texture_margin_all(SKIN_MARGIN)
		draw_style_box(texture, area)
		return

	var clock := skin == "clock"
	var style := StyleBoxFlat.new()
	style.bg_color = Color("31213cf5") if clock else Color("fff1d9")
	style.set_corner_radius_all(10)
	style.set_border_width_all(2)
	style.border_color = GOLD if clock else INK
	style.shadow_color = Color("22132955")
	style.shadow_offset = Vector2(0, 4)
	style.shadow_size = 5
	draw_style_box(style, area)
	if clock:
		for y in [5, size.y - 5]:
			for i in range(10,int(size.x)-9,9):
				var a := Vector2(i, y+sin(i)*0.58)
				draw_line(a,a+Vector2(5,0.4*cos(i)),Color("f6cb8c99"),1.3,true)
		var center := Vector2(26, size.y / 2)
		if night:
			draw_circle(center,11,GOLD)
			draw_circle(center+Vector2(5,-4),10,Color("31213c"))
			return
		for i in 8:
			var ray := Vector2.RIGHT.rotated(i * TAU / 8)
			draw_line(center + ray * 9, center + ray * 12, GOLD, 1.6, true)
		draw_circle(center, 6.5, Color("ffb56f"), true, -1, true)
		return
	if tail >= 0:
		var tip := Vector2(size.x * tail, -15)
		var points := PackedVector2Array([tip + Vector2(-14,18), tip, tip + Vector2(14,18)])
		draw_colored_polygon(points, style.bg_color)
		draw_polyline(points, INK, 2.0, true)
	# Kilimin baklava motifi
	for i in range(-2, 3):
		var c := Vector2(size.x / 2 + i * 12, size.y - 11)
		var r := 4 if i == 0 else 2
		draw_colored_polygon(PackedVector2Array([c + Vector2.UP*r, c + Vector2.RIGHT*r,
			c + Vector2.DOWN*r, c + Vector2.LEFT*r]), TERRACOTTA if i == 0 else GOLD)
