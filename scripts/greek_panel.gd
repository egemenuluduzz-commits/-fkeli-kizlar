extends Control
## Sade pano: krem zemin, ince altın çerçeve, köşelerde küçük bir süs.
## Kendi resmini kullanmak için assets/ui/<skin>.png koy (ör. dialogue_box.png, clock.png);
## dosya varsa çizim yerine o gösterilir.

const GOLD := Color("c89b3c")
const TERRACOTTA := Color("7c3320")
const INK := Color("33211a")
const SKIN_MARGIN := 24 # PNG'nin köşelerinden gerilmeyen pay (piksel)

## PNG dosyasının adı (uzantısız).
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

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.95, 0.92, 0.85, 0.95)
	style.set_corner_radius_all(14)
	style.set_border_width_all(2)
	style.border_color = GOLD
	style.shadow_color = Color(0, 0, 0, 0.35)
	style.shadow_size = 6
	draw_style_box(style, area)
	if tail >= 0.0:
		var x := size.x * tail
		var points := PackedVector2Array([Vector2(x - 16, 2.5), Vector2(x + 2, -22), Vector2(x + 16, 2.5)])
		draw_colored_polygon(points, Color(style.bg_color, 1.0))
		draw_polyline(points, GOLD, 2.0, true)
	# Köşe süsü
	for corner in [Vector2(10, 10), Vector2(size.x - 10, 10), Vector2(10, size.y - 10), size - Vector2(10, 10)]:
		var inward := Vector2(signf(size.x / 2.0 - corner.x), signf(size.y / 2.0 - corner.y))
		draw_line(corner, corner + Vector2(inward.x * 16.0, 0), GOLD, 1.5)
		draw_line(corner, corner + Vector2(0, inward.y * 16.0), GOLD, 1.5)
