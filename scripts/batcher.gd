extends Node
## Hareket etmeyen parçaları malzemeye ve bölgeye göre birleştirir: binlerce küçük çizim yerine
## birkaç yüz büyük çizim (telefonda ve tarayıcıda asıl darboğaz çizim sayısıdır).
## Görünüm değişmez: kil dokusu dünya koordinatlıdır, birleşen ağlar aynı yerde kalır.
## Hareket edenler ("moving" grubu, komşu kapısı), saydamlar ve gölge ayarı farklı olanlar
## gruplarına ayrılır ya da olduğu gibi bırakılır. Hareket eden bir kümenin (araba, kapı kanadı)
## parçaları kendi aralarında birleşir ve kümeyle birlikte hareket eder.
## Gölge çizimi malzemeye bakmaz: duran parçaların gölgesi bölge başına tek bir yalın ağdan düşer.
##
## İş açılışı bekletmesin diye karelere yayılır (kare başına BUDGET_MS); bitince düğüm kendini siler.
## Her adımda sahne tutarlıdır: bir grup birleşince eski parçaları aynı karede gizlenir.

const CELL := 6.0 # metre; bölgeler küçük kalsın ki ekran dışındakiler çizilmesin
const CITY_CELL := 12.0
const SHADOW_CELL := 6.0
const BUDGET_MS := 8
const SKIP_NAMES := ["NeighbourDoor"]
const CASTS := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
const OFF := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
const INSET := 0.1 # şehirdeki yalın gölge kutuları bu kadar içeriden başlar
const FLAT := 0.06 # bundan ince parçaların (zemin, halı, karo, yol çizgisi) gölgesi görünmez

var roots: Array = []
var _groups: Array = [] # [anahtar, parçalar]
var _shadows := {} # [düğüm, bölge] -> [SurfaceTool, gölgesi oraya taşınacak parçalar]
var _regions: Array = []
var _same := {} # aynı ayarlı kil malzemeleri tek malzemede toplanır
var _formats := {}
var _materials := {} # malzeme -> [birleşebilir mi, ortak malzeme]
var _stage := 0
var made := 0


static func start(parent: Node, world: Array) -> Node:
	var batcher: Node = new()
	batcher.name = "Batcher"
	batcher.roots = world
	batcher.process_mode = Node.PROCESS_MODE_ALWAYS # açılış ekranında da çalışsın
	parent.add_child(batcher)
	return batcher


## Hepsini tek seferde yapar (ölçüm ve araçlar için).
func finish_now() -> void:
	while _stage < 3:
		_step(1 << 30)


func _process(_delta: float) -> void:
	_step(BUDGET_MS)


func _step(budget: int) -> void:
	var start_time := Time.get_ticks_msec()
	if _stage == 0:
		var groups := {}
		for root: Node in roots:
			_collect(root, root, null, groups)
		for key: Array in groups:
			_groups.append([key, groups[key]])
		_stage = 1
	while _stage == 1 and Time.get_ticks_msec() - start_time < budget:
		if _groups.is_empty():
			_regions = _shadows.keys()
			_stage = 2
			break
		var group: Array = _groups.pop_back()
		_build(group[0], group[1])
	while _stage == 2 and Time.get_ticks_msec() - start_time < budget:
		if _regions.is_empty():
			_stage = 3
			break
		var region: Array = _regions.pop_back()
		_build_shadow(region, _shadows[region])
		_shadows.erase(region)
	if _stage == 3 and is_inside_tree():
		queue_free()


func _build(key: Array, entries: Array) -> void:
	var holder: Node3D = entries[0][2]
	var inverse := holder.global_transform.affine_inverse()
	var static_caster: bool = key[1] == CASTS and not holder.is_in_group("moving")
	if entries.size() < 2 and entries[0][0].mesh.get_surface_count() == 1:
		# Tek kalan parça yerinde durur; gölgesi yine de bölgenin gölge ağına katılır.
		var single: MeshInstance3D = entries[0][0]
		single.cast_shadow = key[1]
		if static_caster:
			_cast_part(single, holder, inverse, single, 0)
		return
	var tool := SurfaceTool.new()
	for entry: Array in entries:
		tool.append_from(entry[0].mesh, entry[1], inverse * entry[0].global_transform)
	var mesh := tool.commit()
	var batch := MeshInstance3D.new()
	batch.name = "Batch%d" % made
	batch.mesh = mesh
	batch.set_surface_override_material(0, key[0])
	batch.cast_shadow = key[1]
	if static_caster:
		for entry: Array in entries:
			_cast_part(batch, holder, inverse, entry[0], entry[1])
	batch.set_meta("clay", true)
	batch.set_meta("batch", true)
	holder.add_child(batch)
	made += 1
	for entry: Array in entries:
		_drop(entry[0])


## Şehirde kil yumruları gölgede seçilmez: yalın kutusu varsa gölgeye o katılır (çok daha az üçgen).
func _cast_part(owner_node: GeometryInstance3D, holder: Node3D, inverse: Transform3D, part: MeshInstance3D,
		surface: int) -> void:
	var mesh: Mesh = part.mesh
	var shrink := Transform3D.IDENTITY
	if holder.name == "City" and part.has_meta("plain") and mesh.get_surface_count() == 1:
		mesh = part.get_meta("plain")
		# Kutu, yumrulu yüzeyin biraz içinde kalsın: yoksa yüzey kendi gölgesinde çizgilenir.
		var size: Vector3 = mesh.size
		var inner := (size - Vector3.ONE * INSET * 2.0).max(size * 0.5)
		shrink = Transform3D(Basis.from_scale(inner / size), Vector3.ZERO)
	_cast(owner_node, holder, mesh, surface, inverse * part.global_transform * shrink,
		part.global_transform * part.mesh.get_aabb().get_center())


## Gölge ağı kurulana kadar parça kendi gölgesini düşürmeye devam eder.
func _cast(owner_node: GeometryInstance3D, holder: Node3D, mesh: Mesh, surface: int, transform: Transform3D,
		center: Vector3) -> void:
	var region := [holder, Vector2i(floori(center.x / SHADOW_CELL), floori(center.z / SHADOW_CELL))]
	if not _shadows.has(region):
		_shadows[region] = [SurfaceTool.new(), []]
	_shadows[region][0].append_from(mesh, surface, transform)
	_shadows[region][1].append(owner_node)


## Yalnızca köşe konumlarından oluşan, yalnızca gölge düşüren ağ.
func _build_shadow(region: Array, work: Array) -> void:
	var arrays: Array = work[0].commit_to_arrays()
	var bare := []
	bare.resize(Mesh.ARRAY_MAX)
	bare[Mesh.ARRAY_VERTEX] = arrays[Mesh.ARRAY_VERTEX]
	bare[Mesh.ARRAY_INDEX] = arrays[Mesh.ARRAY_INDEX]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, bare)
	var caster := MeshInstance3D.new()
	caster.name = "Shadow%d" % made
	caster.mesh = mesh
	caster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	caster.set_meta("clay", true)
	caster.set_meta("batch", true)
	region[0].add_child(caster)
	made += 1
	for part: GeometryInstance3D in work[1]:
		part.cast_shadow = OFF


## holder: birleşen ağın ekleneceği düğüm.
func _collect(node: Node, holder: Node3D, mover: Node3D, groups: Dictionary) -> void:
	if String(node.name) in SKIP_NAMES:
		return
	# Kendi kendine hareket eden kodlu düğümler (yayalar gibi) olduğu gibi kalır.
	if node != holder and node.get_script() != null \
			and (node.has_method("_process") or node.has_method("_physics_process")):
		return
	if node.is_in_group("moving"):
		if mover != null or not node is Node3D:
			return # iç içe hareket eden kümeler olduğu gibi kalır
		mover = node
		holder = node
	if node is MeshInstance3D and node.visible and node.mesh != null and not node.has_meta("batch") \
			and node.material_overlay == null and node.skeleton == NodePath("") \
			and node.global_transform.basis.determinant() > 0.0: # aynalanmış parçaların yüzleri ters döner
		var instance: MeshInstance3D = node
		var cell := Vector2i.ZERO
		if mover == null:
			var size := CITY_CELL if holder.name == "City" else CELL
			var at := instance.global_position
			cell = Vector2i(floori(at.x / size), floori(at.z / size))
		var shadow := instance.cast_shadow
		if shadow == CASTS and mover == null and (instance.global_transform * instance.mesh.get_aabb()).size.y < FLAT:
			shadow = OFF
		var keys := []
		for i in instance.mesh.get_surface_count():
			var material := instance.get_active_material(i)
			if material == null or (instance.mesh is ArrayMesh \
					and instance.mesh.surface_get_primitive_type(i) != Mesh.PRIMITIVE_TRIANGLES):
				keys.clear()
				break
			if not _materials.has(material):
				_materials[material] = [_opaque(material), _canonical(material)]
			if not _materials[material][0]:
				keys.clear()
				break
			keys.append([_materials[material][1], shadow, cell, holder, _format(instance.mesh, i)])
		for i in keys.size():
			if not groups.has(keys[i]):
				groups[keys[i]] = []
			groups[keys[i]].append([instance, i, holder])
	for child in node.get_children():
		_collect(child, holder, mover, groups)


## Hangi köşe bilgileri var (renk, uv...): eksik olan birleşince siyah olur, bu yüzden ayrı tutulur.
func _format(mesh: Mesh, surface: int) -> int:
	if mesh is ArrayMesh:
		return mesh.surface_get_format(surface) & 0xFF
	var key := [mesh, surface]
	if not _formats.has(key):
		var arrays := mesh.surface_get_arrays(surface)
		var bits := 0
		for i in arrays.size():
			if arrays[i] != null:
				bits |= 1 << i
		_formats[key] = bits & 0xFF
	return _formats[key]


## Çalışırken değişmeyen kil malzemelerinden ayarları aynı olanlar tek malzemeye iner.
func _canonical(material: Material) -> Material:
	if not material is ShaderMaterial:
		return material
	var parts := [material.shader.get_instance_id()]
	for uniform: Dictionary in material.shader.get_shader_uniform_list():
		var value: Variant = material.get_shader_parameter(uniform.name)
		parts.append(value.get_instance_id() if value is Object else value)
	var signature := str(parts)
	if not _same.has(signature):
		_same[signature] = material
	return _same[signature]


static func _opaque(material: Material) -> bool:
	if material is BaseMaterial3D:
		return material.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED \
			and material.next_pass == null
	if material is ShaderMaterial:
		return material.next_pass == null \
			and not "blend_" in material.shader.code and not "ALPHA" in material.shader.code
	return false


## Eski düğüm gizlenir (başka kodlar ona hâlâ erişebilsin diye silinmez).
## Altında başka parça olan düğüm gizlenemez (onlar da kaybolur); o zaman yalnızca çizilmez.
static func _drop(instance: MeshInstance3D) -> void:
	if instance.get_child_count() == 0:
		instance.visible = false
	else:
		instance.layers = 0
		instance.cast_shadow = OFF
