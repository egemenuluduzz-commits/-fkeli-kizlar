extends Node
## Kil görünümü: ev, eşya ve şehirdeki her köşeli şekli yuvarlar ve hafif yamuk yumrulu
## yapar. Painter'dan önce çalışmalıdır. Köşe gölgesi köşe renginde saklanır.

# düğüm yolu: [köşe yarıçapı, yumru yüksekliği, yüzey ayrıntı aralığı] (metre)
const WORLD := {
	"../House": [0.1, 0.035, 0.42],
	"../Furniture": [0.1, 0.022, 0.2],
	"../City": [0.6, 0.32, 1.6],
}

## Şekiller açılışta üretilmez, bu dosyadan yüklenir. Bir şekil dosyada yoksa o anda
## üretilir; açılış yavaşlarsa tools/bake_clay.gd yeniden çalıştırılır.
const LIBRARY := "res://assets/clay_meshes.res"
## Şekil üretme yöntemi değişirse artır: eski dosya yok sayılır.
const VERSION := 1

static var _noise: FastNoiseLite
static var _cache := {}
static var _loaded := false
static var built := 0 # bu açılışta yeniden üretilen şekil sayısı


static func _shapes() -> Dictionary:
	if not _loaded:
		_loaded = true
		if ResourceLoader.exists(LIBRARY):
			var library: Resource = load(LIBRARY)
			if library.get_meta("version", 0) == VERSION:
				_cache = library.meshes.duplicate()
	return _cache


## Hazırlama aracı için: dosyayı yok sayıp her şeyi baştan üretir.
static func start_fresh() -> void:
	_cache = {}
	_loaded = true
	built = 0


static func save_library() -> int:
	var library: Resource = preload("res://scripts/clay_library.gd").new()
	library.meshes = _cache
	library.set_meta("version", VERSION)
	ResourceSaver.save(library, LIBRARY, ResourceSaver.FLAG_COMPRESS)
	return _cache.size()


func _ready() -> void:
	for path: String in WORLD:
		var started := Time.get_ticks_msec()
		_shape(get_node(path), WORLD[path])
		print_verbose("clay %s: %d ms" % [path, Time.get_ticks_msec() - started])


func _shape(node: Node, style: Array) -> void:
	if node is MeshInstance3D and node.mesh != null and not node.has_meta("clay"):
		_clayify(node, style)
	for child in node.get_children():
		_shape(child, style)


func _clayify(instance: MeshInstance3D, style: Array) -> void:
	var materials := []
	for i in instance.mesh.get_surface_count():
		var material := instance.get_active_material(i)
		# Saydam lekeler (gölge, ışık) ve düz düzlemler olduğu gibi kalır.
		if material is StandardMaterial3D and material.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
			return
		materials.append(material)
	if instance.mesh is PlaneMesh or instance.mesh is QuadMesh:
		return

	var scale: float = instance.global_transform.basis.get_scale().x
	var variant := absi(hash(instance.global_position.snappedf(0.1))) % 3
	var mesh: ArrayMesh
	if instance.mesh is BoxMesh:
		var size: Vector3 = instance.mesh.size
		var smallest := minf(size.x, minf(size.y, size.z))
		# Zemin gibi geniş ve ince şeyler neredeyse düz kalır (halı ve gölgeler batmasın).
		var flat := size.y <= 0.12 and size.x > 1.0 and size.z > 1.0
		if smallest < 0.05:
			return # yol çizgisi gibi çok ince parçalarda fark görünmez
		var radius := minf(smallest * 0.48, style[0])
		var bump := 0.003 if flat else minf(smallest * 0.48, style[1])
		if maxf(size.x, size.z) > 60.0:
			bump = 0.0
		mesh = rounded_box(size, radius, style[2], bump, variant)
	else:
		var key := "soft %s %.2f %.3f %.3f %d" % [_source_key(instance.mesh), scale, style[1], style[2], variant]
		if not _shapes().has(key):
			_cache[key] = _soften(instance.mesh, style[2] / scale, style[1] / scale, scale, variant)
			built += 1
		mesh = _cache[key]

	# Şehirde yüksek parçalar hafif yana yatar: elle dikilmiş gibi.
	if style[0] > 0.3 and instance.mesh.get_aabb().size.y > 1.5:
		instance.rotation.z += (variant - 1) * 0.022
	if instance.mesh is BoxMesh:
		instance.set_meta("plain", instance.mesh) # uzaktaki gölgeler için yalın kutu (batcher.gd)
	instance.mesh = mesh
	instance.material_override = null
	for i in materials.size():
		instance.set_surface_override_material(i, materials[i])


static func _lump(p: Vector3, variant: int) -> float:
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_noise.frequency = 1.0
		_noise.fractal_type = FastNoiseLite.FRACTAL_NONE
	var q := p + Vector3.ONE * variant * 17.3
	# Büyük yamukluk + parmak izi gibi küçük girinti
	return _noise.get_noise_3dv(q * 1.1) + _noise.get_noise_3dv(q * 4.0) * 0.25


## Her açılışta (ve her cihazda) aynı kalan kaynak adı.
func _source_key(source: Mesh) -> String:
	if source.resource_path != "":
		return source.resource_path
	var parts := [source.get_class()]
	if source is PrimitiveMesh:
		for property in source.get_property_list():
			if property.usage & PROPERTY_USAGE_STORAGE and property.type in [TYPE_FLOAT, TYPE_INT, TYPE_BOOL, TYPE_VECTOR2, TYPE_VECTOR3]:
				var value = source.get(property.name)
				parts.append("%.3f" % value if value is float else str(value))
	else:
		# Kodla kurulan şekiller (çatılar): köşe konumlarından
		for surface in source.get_surface_count():
			for vertex: Vector3 in source.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
				parts.append("%.2f,%.2f,%.2f" % [vertex.x, vertex.y, vertex.z])
	return str(" ".join(PackedStringArray(parts)).md5_text())


## Yuvarlak köşeli, yumrulu kutu. bump: yumru yüksekliği.
static func rounded_box(size: Vector3, radius: float, spacing: float, bump: float, variant := 0) -> ArrayMesh:
	var key := "box %.3f %.3f %.3f %.3f %.3f %.3f %d" % [size.x, size.y, size.z, radius, spacing, bump, variant % 3]
	if not _shapes().has(key):
		_cache[key] = _build_box(size, radius, spacing, bump, variant % 3)
		built += 1
	return _cache[key]


static func _build_box(size: Vector3, radius: float, spacing: float, bump: float, variant: int) -> ArrayMesh:
	var half := size / 2.0
	var r := minf(radius, minf(half.x, minf(half.y, half.z)) * 0.98)
	var inner := half - Vector3.ONE * r
	var lines := []
	for axis in 3:
		# Küçük parçalarda köşe tek ara noktayla, büyüklerde iki kademeyle döner.
		var corner := r > 0.03
		var values := PackedFloat32Array([-half[axis]])
		if corner:
			values.append(-inner[axis] - r * 0.55)
		var steps := clampi(ceili(inner[axis] * 2.0 / spacing), 1, 12)
		for i in steps + 1:
			values.append(lerpf(-inner[axis], inner[axis], float(i) / steps))
		if corner:
			values.append(inner[axis] + r * 0.55)
		values.append(half[axis])
		lines.append(values)

	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for axis in 3:
		var u: int = (axis + 1) % 3
		var v: int = (axis + 2) % 3
		for side: float in [-1.0, 1.0]:
			var face := Vector3.ZERO
			face[axis] = side
			var first := vertices.size()
			for b: float in lines[v]:
				for a: float in lines[u]:
					var p := Vector3.ZERO
					p[axis] = side * half[axis]
					p[u] = a
					p[v] = b
					var core := p.clamp(-inner, inner)
					var normal := (p - core).normalized() if not p.is_equal_approx(core) else face
					var point := core + normal * r
					if bump > 0.0:
						var height := _lump(point, variant)
						const E := 0.03
						var slope := Vector3(
							_lump(point + Vector3(E, 0, 0), variant) - height,
							_lump(point + Vector3(0, E, 0), variant) - height,
							_lump(point + Vector3(0, 0, E), variant) - height) / E * bump
						point += normal * height * bump
						normal = (normal - (slope - normal * slope.dot(normal))).normalized()
					vertices.append(point)
					normals.append(normal)
					colors.append(_contact(point.y + half.y, size.y))
			var wide: int = lines[u].size()
			for j in lines[v].size() - 1:
				for i in wide - 1:
					var a: int = first + j * wide + i
					var quad := [a, a + 1, a + wide + 1, a + wide]
					for triangle in [[0, 1, 2], [0, 2, 3]]:
						var x: int = quad[triangle[0]]
						var y: int = quad[triangle[1]]
						var z: int = quad[triangle[2]]
						# Godot'ta ön yüz saat yönündedir.
						if (vertices[y] - vertices[x]).cross(vertices[z] - vertices[x]).dot(face) > 0.0:
							var swap := y
							y = z
							z = swap
						indices.append_array([x, y, z])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _arrays(vertices, normals, colors, indices))
	return mesh


## Yere yakın yerlerde hafif koyuluk: nesne zemine oturmuş görünür.
static func _contact(above_base: float, height: float) -> Color:
	var shade := 1.0 if height < 0.25 else lerpf(0.72, 1.0, smoothstep(0.0, 0.4, above_base))
	return Color(shade, shade, shade)


static func _arrays(vertices: PackedVector3Array, normals: PackedVector3Array,
		colors: PackedColorArray, indices: PackedInt32Array) -> Array:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	return arrays


## Hazır modeller ve küre, silindir, çatı gibi şekiller: köşeler birleştirilir, uzun
## kenarlar bölünür, yüzey yumuşatılır ve yumrulanır. Yüzey (renk) ayrımı korunur.
func _soften(source: Mesh, edge: float, bump: float, scale: float, variant: int) -> ArrayMesh:
	var points: Array[Vector3] = []
	var welded := {}
	var triangles: Array = [] # [a, b, c, yüzey]
	for surface in source.get_surface_count():
		var arrays := source.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices = arrays[Mesh.ARRAY_INDEX]
		var count: int = indices.size() if indices != null and indices.size() > 0 else vertices.size()
		var ids := PackedInt32Array()
		for i in count:
			var vertex: Vector3 = vertices[indices[i]] if indices != null and indices.size() > 0 else vertices[i]
			var key := vertex.snappedf(0.0005)
			if not welded.has(key):
				welded[key] = points.size()
				points.append(vertex)
			ids.append(welded[key])
		for i in range(0, ids.size(), 3):
			if ids[i] != ids[i + 1] and ids[i + 1] != ids[i + 2] and ids[i] != ids[i + 2]:
				triangles.append([ids[i], ids[i + 1], ids[i + 2], surface])

	# Uzun kenarları ortadan böl (komşu üçgenler aynı orta noktayı kullanır).
	for level in 5:
		var middles := {}
		var next: Array = []
		var split := false
		for t: Array in triangles:
			var mid := [-1, -1, -1]
			for i in 3:
				var a: int = t[i]
				var b: int = t[(i + 1) % 3]
				if points[a].distance_to(points[b]) <= edge or triangles.size() > 2500:
					continue
				var key := Vector2i(mini(a, b), maxi(a, b))
				if not middles.has(key):
					middles[key] = points.size()
					points.append((points[a] + points[b]) / 2.0)
				mid[i] = middles[key]
				split = true
			_split(next, t, mid)
		triangles = next
		if not split:
			break

	var neighbours: Array = []
	neighbours.resize(points.size())
	for i in points.size():
		neighbours[i] = {}
	for t: Array in triangles:
		for i in 3:
			neighbours[t[i]][t[(i + 1) % 3]] = true
			neighbours[t[(i + 1) % 3]][t[i]] = true
	# Taubin yumuşatması: köşeler yuvarlanır ama şekil küçülmez.
	# Daha çok tur, üst üste duran ince katmanları (yorgan, yatak) birbirine geçirir.
	for round_index in 4:
		var factor := 0.55 if round_index % 2 == 0 else -0.57
		var moved: Array[Vector3] = points.duplicate()
		for i in points.size():
			if neighbours[i].is_empty():
				continue
			var average := Vector3.ZERO
			for j: int in neighbours[i]:
				average += points[j]
			moved[i] = points[i].lerp(average / neighbours[i].size(), factor)
		points = moved

	var normals := _normals(points, triangles)
	var bounds := AABB(points[0], Vector3.ZERO)
	for i in points.size():
		bounds = bounds.expand(points[i])
		points[i] += normals[i] * _lump(points[i] * scale, variant) * minf(bump, 0.05 / scale)
	normals = _normals(points, triangles)

	var mesh := ArrayMesh.new()
	for surface in source.get_surface_count():
		var remap := {}
		var vertices := PackedVector3Array()
		var surface_normals := PackedVector3Array()
		var colors := PackedColorArray()
		var indices := PackedInt32Array()
		for t: Array in triangles:
			if t[3] != surface:
				continue
			for i in 3:
				var id: int = t[i]
				if not remap.has(id):
					remap[id] = vertices.size()
					vertices.append(points[id])
					surface_normals.append(normals[id])
					colors.append(_contact((points[id].y - bounds.position.y) * scale, bounds.size.y * scale))
				indices.append(remap[id])
		if indices.is_empty():
			# Yüzey sayısı korunmalı ki malzemeler kaymasın.
			vertices = PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
			surface_normals = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP])
			colors = PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE])
			indices = PackedInt32Array([0, 1, 2])
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _arrays(vertices, surface_normals, colors, indices))
	return mesh


func _split(into: Array, t: Array, mid: Array) -> void:
	var a: int = t[0]
	var b: int = t[1]
	var c: int = t[2]
	var s: int = t[3]
	var ab: int = mid[0]
	var bc: int = mid[1]
	var ca: int = mid[2]
	var count := int(ab >= 0) + int(bc >= 0) + int(ca >= 0)
	if count == 0:
		into.append(t)
	elif count == 3:
		into.append_array([[a, ab, ca, s], [ab, b, bc, s], [ca, bc, c, s], [ab, bc, ca, s]])
	else:
		# Bölünen kenarlar başa gelecek şekilde döndür.
		while not (mid[0] >= 0 and (count == 1 or mid[1] >= 0)):
			t = [t[1], t[2], t[0], s]
			mid = [mid[1], mid[2], mid[0]]
		if count == 1:
			into.append_array([[t[0], mid[0], t[2], s], [mid[0], t[1], t[2], s]])
		else:
			into.append_array([[mid[0], t[1], mid[1], s], [t[0], mid[0], mid[1], s], [t[0], mid[1], t[2], s]])


func _normals(points: Array[Vector3], triangles: Array) -> Array[Vector3]:
	var normals: Array[Vector3] = []
	normals.resize(points.size())
	normals.fill(Vector3.ZERO)
	for t: Array in triangles:
		var face: Vector3 = (points[t[2]] - points[t[0]]).cross(points[t[1]] - points[t[0]])
		for i in 3:
			normals[t[i]] += face
	for i in normals.size():
		normals[i] = normals[i].normalized() if normals[i].length_squared() > 1e-12 else Vector3.UP
	return normals
