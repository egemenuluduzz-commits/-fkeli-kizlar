extends MeshInstance3D
## Dört odanın perdeleri ve ışıkları tek statik ağda. Oynanabilir alanı değiştirmez.
const BRASS := Color("c88a4d")
const CORD := Color("56374a")
const LINING := Color("ffd597")
var _mesh := SurfaceTool.new()


func _ready() -> void:
	_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	_window(1.8, 0, 1.2, Color("ac3453"))
	_window(7.1, -0.8, 1.5, Color("715094"))
	_window(9.6, 0, 1.2, Color("32756c"))
	_window(12.9, 0, 1.0, Color("385389"))
	for x: float in [0.22, 3.37, 5.38, 8.53, 10.98, 14.25]:
		_vine(Vector3(x, 2.19, 0.16))
	_mesh.generate_normals()
	mesh = _mesh.commit()
	var cloth := StandardMaterial3D.new()
	cloth.vertex_color_use_as_albedo = true
	cloth.vertex_color_is_srgb = true
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	cloth.roughness = 0.92
	material_override = cloth
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _window(x: float, z: float, width: float, color: Color) -> void:
	var center := Vector3(x, 1.99, z + 0.23)
	var span := width * 0.5 + 0.27
	_rod(center - Vector3.RIGHT * span, center + Vector3.RIGHT * span, 0.025, CORD)
	for side: float in [-1.0, 1.0]:
		var end := center + Vector3.RIGHT * side * span
		_bead(end, 0.064, BRASS)
		var origin := center + Vector3.RIGHT * side * (span - 0.12)
		for row in 16:
			var v := row / 16.0
			var tint := LINING if row in [9, 14] else color
			for fold in 18:
				var u := fold / 18.0
				var next := (fold + 1) / 18.0
				var bottom := (row + 1) / 16.0
				var shade := tint.darkened(0.13 * (1.0 + cos(TAU * 3 * u)))
				_quad(_fold(origin, side, u, v), _fold(origin, side, next, v),
					_fold(origin, side, next, bottom), _fold(origin, side, u, bottom), shade)
		var tie := origin + Vector3(0, -0.84, 0.12)
		_rod(tie, tie + Vector3.DOWN * 0.19, 0.013, BRASS)
		_bead(tie + Vector3.DOWN * 0.19, 0.045, LINING)
	var previous := center + Vector3(-span, 0, 0.11)
	for i in range(1, 17):
		var t := i / 16.0
		var point := center + Vector3(lerpf(-span, span, t), -0.24 * sin(PI*t), 0.11)
		_rod(previous, point, 0.012, CORD)
		if i % 2 == 1:
			_bead(point + Vector3.DOWN * 0.055, 0.05, Color("fff2ad"))
		previous = point


func _fold(origin: Vector3, side: float, u: float, v: float) -> Vector3:
	var width := 0.15 + 0.45 * pow(absf(v - 0.6) / 0.6, 1.4)
	var wave := sin(TAU * 3 * u)
	return origin + Vector3(side * (0.11 - u * width), -v * (1.39 + 0.035 * wave),
		0.055 + 0.047 * wave + 0.03 * sin(PI * v))


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color) -> void:
	_mesh.set_color(tint)
	for point in [a, b, c, a, c, d]:
		_mesh.add_vertex(point)


func _rod(a: Vector3, b: Vector3, radius: float, tint: Color) -> void:
	var axis := (b - a).normalized()
	var offset := Vector3.BACK * radius
	for i in 6:
		var next := offset.rotated(axis, TAU / 6.0)
		_quad(a + offset, b + offset, b + next, a + next, tint)
		offset = next


func _bead(center: Vector3, radius: float, tint: Color) -> void:
	var offset := Vector3.RIGHT * radius
	for i in 8:
		var next := offset.rotated(Vector3.UP, TAU / 8.0)
		_quad(center + Vector3.UP * radius, center + offset,
			center + Vector3.DOWN * radius, center + next, tint)
		offset = next


func _vine(top: Vector3) -> void:
	var point := top
	for i in 9:
		var next := point + Vector3(cos(i * 0.8) * 0.042, -0.109, 0.01)
		_rod(point, next, 0.013, Color("315048"))
		var side := 1 if i % 2 == 0 else -1
		var tip := next + Vector3(0.14 * side, -0.115, 0.05)
		var middle := next.lerp(tip, 0.43)
		var cross := Vector3(0.052 * side, 0.066, 0)
		var tint := Color("367567") if i % 3 == 0 else Color("63934f")
		_quad(next, middle + cross, tip, middle - cross, tint)
		point = next
