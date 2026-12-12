extends Control
## Çizim koordinatları, ekranın kısa kenarına göre ölçeklenir.
const Fonts := preload("res://scripts/fonts.gd")
const Cast := preload("res://scripts/characters.gd")
const Safe := preload("res://scripts/safe_area.gd")
const INK := Color("30213e")
const PAPER := Color("fff0d7")
const GOLD := Color("ffca7c")
const ROSE := Color("ad424c")
const MINT := Color("82ceba")
const LIGHT := Color("ffe3c6")
const NAMES := ["Demet", "İrem", "Bilge", "Jale"]
const COLORS := [Color("ec8d74"), Color("ce9ac5"), Color("81b9a0"), Color("8ea7d3")]
var keys := {}
var photos: Array[Texture2D] = []
var unit := 1.0
var origin := Vector2.ZERO
var narrow := false
@onready var story := get_parent()


func _ready() -> void:
	for who in NAMES:
		photos.append(Cast.picture(who,"portrait"))


func hit(point: Vector2) -> String:
	for key in keys:
		if keys[key].has_point(point):
			return key
	return ""


func box(r: Rect2, color: Color, radius := 12, border := Color.TRANSPARENT) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	if border.a > 0:
		style.border_color = border
		style.set_border_width_all(2)
	draw_style_box(style, r)


func text(s: String, x: float, y: float, px: int, color: Color, center := false, fancy := false) -> void:
	var font: Font = Fonts.NAMES if fancy else Fonts.TEXT
	if center:
		x -= font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x / 2.0
	draw_string(font, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


func button(id: String, title: String, r: Rect2, primary := false, px := 20) -> void:
	keys[id] = Rect2(origin + r.position * unit, r.size * unit)
	var hover: bool = keys[id].has_point(get_local_mouse_position())
	var bg := GOLD if primary else INK
	box(r, bg.lightened(0.13) if hover else bg, 9, GOLD)
	var thread := Color("925047ad") if primary else Color("f6cb8c99")
	for edge in [r.position.y+5,r.end.y-5]:
		for i in range(10,int(r.size.x)-11,9):
			var a := Vector2(r.position.x+i,edge+sin(i)*0.58)
			draw_line(a,a+Vector2(5,0.42*cos(i)),thread,1.3,true)
	text(title, r.get_center().x, r.get_center().y + px * 0.34, px, INK if primary else PAPER, true)


func star(at: Vector2, r: float, tint: Color) -> void:
	var points := PackedVector2Array()
	for i in 8:
		points.append(at + Vector2.UP.rotated(i * PI/4) * r * (1 if i % 2 == 0 else 0.33))
	draw_colored_polygon(points, tint)


func _draw() -> void:
	keys.clear()
	narrow = size.x < 850
	unit = 1.0
	origin = Vector2.ZERO
	if story.mode == "play":
		_hud()
		return
	if story.mode == "title":
		_sky()
	else:
		draw_rect(Rect2(Vector2.ZERO,size), Color("201530bb"))
	var canvas := Vector2(440,760) if narrow else Vector2(1190,720)
	unit = minf(size.x / canvas.x, size.y / canvas.y)
	origin = (size - canvas * unit) * 0.5
	draw_set_transform(origin,0,Vector2.ONE * unit)
	match story.mode:
		"title": _cover()
		"journal": _journal()



func _sky() -> void:
	var sunset := Color("f68067")
	for i in 128:
		var t := i / 128.0
		var color := Color("302044").lerp(Color("974c70"), minf(1.0,t*2)).lerp(sunset, smoothstep(0.35,0.8,t))
		draw_rect(Rect2(0, size.y*t, size.x, size.y/128+1),color)
	var moon := size * (Vector2(0.79,0.22) if not narrow else Vector2(0.81,0.12))
	var r := size.y * (0.112 if not narrow else 0.059)
	for i in 5:
		draw_circle(moon, r*(1.0+0.17*i), Color("ffbe7b10"))
	draw_circle(moon,r,Color("ffcf8a"),true,-1,true)
	for j in 16:
		var dir := Vector2.RIGHT.rotated(j*TAU/16)
		draw_line(moon+dir*r*1.11,moon+dir*r*(1.19+0.056*sin(j)),Color("ffde93a9"),2.4,true)
	for i in 63:
		var p := Vector2(fmod(0.3571*i,1.0)*size.x,fmod(0.17191*i,0.63)*size.y)
		star(p, 2.6 + sin(story.elapsed * 1.7 + i),Color("ffe7c19a"))
	for row in 3:
		var color: Color = [Color("90415a"),Color("592d4b"),Color("291d39")][row]
		var x := -32.0
		for i in 48:
			var w := 52.0 + (i * 17 + row * 5) % 55
			var y := size.y * (0.74 + row * 0.1 + 0.09 * sin(i*13.6+row*3))
			draw_rect(Rect2(x,y,w,size.y-y),color)
			draw_rect(Rect2(x+8,y-12,15,14),color)
			for a in range(7,int(w)-9,16):
				for b in range(8,int(size.y-y),19):
					if (i*7+a*3+b+row)%7 < 3:
						draw_rect(Rect2(x+a,y+b,7,9),Color("ffc38089"))
			x += w
			if x > size.x: break


func _cover() -> void:
	var x := 220 if narrow else 287
	var y := 105 if narrow else 210
	text("A N K A R A    /    6 .  K A T",x,y-32,15,GOLD,true)
	text("4 Öfkeli Kız",x,y+69,73 if narrow else 106,INK,true,true)
	text("4 Öfkeli Kız",x,y+64,73 if narrow else 106,PAPER,true,true)
	star(Vector2(x-144,y+115),7,GOLD)
	star(Vector2(x+144,y+115),7,GOLD)
	text("B İ Z İ M   E V",x,y+121,19,GOLD,true)
	var p := Vector2(220,390) if narrow else Vector2(865,336)
	var k := 0.53 if narrow else 0.84
	for i in 4:
		var d := i - 1.5
		var c := p + Vector2(d*161, absf(d)*36+sin(story.elapsed+i)*4)*k
		draw_set_transform(origin+c*unit,d*0.14,Vector2.ONE*unit*k)
		box(Rect2(-92,-129,194,287),Color("20143266"),7)
		box(Rect2(-97,-136,194,287),PAPER,7)
		draw_rect(Rect2(-87,-125,174,214),COLORS[i])
		draw_texture_rect(photos[i],Rect2(-87,-125,174,214),false)
		for j in 3:
			star(Vector2(-69+13*j,-96-7*sin(j*2.0)),3.7,PAPER)
		text(NAMES[i],-18 if i<3 else 0,130,32,INK,true,true)
		draw_rect(Rect2(-36,-149,72,26),Color("ffdf9eba"))
	draw_set_transform(origin,0,Vector2.ONE*unit)
	var by := 588 if narrow else 391
	button("begin",("Eve gir" if Safe.touch_controls() else "Eve gir   ·   Enter"),Rect2(x-123,by,246,58),true,25)



func _hud() -> void:
	if story.clean or not story.walker.is_processing() or story.dialogue.visible:
		return
	var top := Safe.top(self)+4
	var touch := Safe.touch_controls()
	var width := 82 if touch else 134
	button("journal","Defter" if touch else "Defter   M",Rect2(size.x-width-18,top,width,45),false,18)


func _journal() -> void:
	var x := 220 if narrow else 595
	var w := 420 if narrow else 1060
	var h := 716 if narrow else 576
	var y := 22 if narrow else 72
	box(Rect2(x-w/2+4,y+6,w,h),Color("a46951"),12)
	box(Rect2(x-w/2,y,w,h),PAPER,12)
	if not narrow:
		draw_line(Vector2(x,y),Vector2(x,y+h),Color("d3a586"),3)
		for i in 12:
			var spine := Vector2(x, y+26+i*47)
			draw_circle(spine-Vector2(10,0),4,INK)
			draw_circle(spine+Vector2(10,0),4,INK)
			draw_line(spine-Vector2(10,1),spine+Vector2(10,0),Color("ac6554"),4,true)
		for i in 17:
			draw_line(Vector2(x+25,y+54+i*28),Vector2(x+w/2-20,y+54+i*28),Color("637ca62a"),1.3)
	for i in [0,1]:
		var tab := Vector2(x+(-1 if i==0 else 1)*(w/2-57),y)
		draw_set_transform(origin+tab*unit,0.08 if i==0 else -0.09,Vector2.ONE*unit)
		draw_rect(Rect2(-35,-10,70,24), Color("dbab73ce"))
	draw_set_transform(origin,0,Vector2.ONE*unit)
	var left := x-w/2+30
	var col := left if narrow else left+562
	var line := 430 if narrow else 184
	text("Ev defteri",left,y+61,46,INK,false,true)
	button("back","Kapat",Rect2(x+w/2-116,y+20,96,40),false,17)
	_map(Vector2(left,y+86),20.0 if narrow else 29.0)
	text("Işık denemeleri",col,line,32,INK,false,true)
	var lights := ["İkindi", "Gün batımı", "Gece"]
	button("light",lights[story.light_index]+"   /   Değiştir",Rect2(col,line+20,321,50),true,18)
	button("clean","Arayüzü gizle",Rect2(col,line+83,321,46),false,18)
	text("Ekrana dokunarak geri getir.",col,line+157,15,ROSE)
	var by := 650 if narrow else 562
	button("sound","Ses açık" if story.sound else "Ses kapalı",Rect2(col,by,119,43),false,16)
	button("back","Eve dön",Rect2(col+137,by,187,43),true,18)
	if not narrow:
		text("WASD   Yürü       E   Konuş       M   Defter",col,406,17,INK)
		text("L   Işık değiştir       H   Arayüzü gizle",col,443,17,INK)
		text("Fare tekerleği   Yakınlaştır",col,480,17,INK)


func _map(o: Vector2, s: float) -> void:
	var start := o + Vector2(1.5,0.8)*s
	for room in story.house.ROOMS:
		if room[0].begins_with("Komşu"): continue
		var r := Rect2(start + Vector2(room[1],room[2])*s,Vector2(room[3],room[4])*s)
		var c: Color = room[5]
		draw_rect(r,c.lerp(PAPER,0.28))
	for wall in story.house._walls:
		var a: Vector2 = wall[0]
		var b: Vector2 = wall[1]
		if a.y > 14.2 or b.y > 14.2: continue
		var axis := a.direction_to(b)
		var prev := a
		for gap in wall[3]:
			draw_line(start+prev*s,start+(a+axis*(gap.x-gap.y/2))*s,INK,2)
			prev = a+axis*(gap.x+gap.y/2)
		draw_line(start+prev*s,start+b*s,INK,2)
	for entry in [["Demet",1.8,2],["İrem",6.7,2],["Bilge",9.5,2],["Jale",12.5,2],["Salon",3,8],["Mutfak",12.7,8],["Nermin Hanım",7.8,13]]:
		text(entry[0],start.x+entry[1]*s,start.y+entry[2]*s,13 if narrow else 17,INK,true)
	var me: Vector3 = story.cast.position_of("Demet")
	var here := start+Vector2(me.x,me.z)*s
	draw_circle(here,9,PAPER)
	draw_circle(here,6,Color("00736d"))
