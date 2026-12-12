extends Node3D
## Evin bütün kapıları ve kapı fiziği.
## - Bir kişi ya da kedi kanada yürüyünce kapı ondan uzağa döner (iki yöne de açılır);
##   bırakınca yay gibi yavaşça kapanır, savrulunca biraz salınır.
## - Kanat duvarın ve eşyanın içinden geçmez: her kapının iki yöne en çok ne kadar açılabileceği
##   açılışta duvara ve eşyaya göre ölçülür.
## - Dönen kanat öbür taraftaki kişiye çarpar. O kişi daha alt sıradaysa (kedi < ev halkı < oyuncu)
##   itilir ve yoldan çekilir; değilse kapı durur, açılmaz.

const Surfaces := preload("res://scripts/surfaces.gd")
const Clay := preload("res://scripts/clay.gd")

const SPRING := 2.2 # kendiliğinden kapanma
const DAMP := 3.2
const MAX_SWING := 2.95 # radyan (~170°), duvar daha önce durdurur
const THICK := 0.06
const HEIGHT := 1.55 # kasanın başlığına kadar
const PLAYER := "Demet"
const RANK_CAT := 1
const RANK_PERSON := 2
const RANK_PLAYER := 3

# [ad, açıklığın bir ucu (x, z), öbür ucu, biçim, çift kanat mı]
const DOORS := [
	["Oda 1", Vector2(2.225, 3.8), Vector2(3.375, 3.8), "panel", false],
	["Banyo 2", Vector2(3.975, 3.4), Vector2(4.825, 3.4), "bath", false],
	["Oda 2", Vector2(6.525, 4.2), Vector2(7.675, 4.2), "glass", false],
	["Oda 3", Vector2(8.925, 4.2), Vector2(10.075, 4.2), "slats", false],
	["Oda 4", Vector2(11.225, 4.2), Vector2(12.375, 4.2), "panel", false],
	["Salon", Vector2(4.325, 5.6), Vector2(5.675, 5.6), "glass", true],
	["Salon yan", Vector2(6.0, 8.95), Vector2(6.0, 10.25), "glass", true],
	["Banyo", Vector2(9.275, 5.6), Vector2(10.125, 5.6), "bath", false],
	["Mutfak", Vector2(11.45, 5.6), Vector2(12.45, 5.6), "slats", false],
	["Balkon", Vector2(0.0, 7.9), Vector2(0.0, 9.3), "balcony", true],
	["Mutfak balkonu", Vector2(14.5, 8.85), Vector2(14.5, 9.75), "balcony", false],
	["Giriş", Vector2(6.575, 11.0), Vector2(7.625, 11.0), "steel", false],
]

var leaves := [] # {name, hinge, u0, length, a, w, min, max, pivot}
var agents := [] # {name, pos: Callable, shift: Callable, radius, rank, pushed: Callable}
var _static := [] # Rect2: duvar ve eşya izleri
var _steps := {} # yoldan çekilen ev halkı: ad -> {target, time}

@onready var _cast := get_node("../Characters")
@onready var _walker := get_node("../Walker")


func _ready() -> void:
	_collect_static(get_node("../House"))
	_collect_static(get_node("../Furniture"))
	for i in DOORS.size():
		var door: Array = DOORS[i]
		var a: Vector2 = door[1]
		var b: Vector2 = door[2]
		if door[4]:
			var middle := (a + b) / 2.0
			_add_leaf(door[0] + " sol", a, middle, door[3], i, true)
			_add_leaf(door[0] + " sağ", b, middle, door[3], i, true)
		else:
			# Menteşe, kanadın daha geniş açılabildiği uçta durur.
			var first := _limits(a, b.direction_to(a) * -1.0, a.distance_to(b) - 0.06)
			var second := _limits(b, a.direction_to(b) * -1.0, a.distance_to(b) - 0.06)
			if second.y - second.x > first.y - first.x + 0.05:
				_add_leaf(door[0], b, a, door[3], i)
			else:
				_add_leaf(door[0], a, b, door[3], i)
	_register_agents.call_deferred()


## Kapı merkezleri (kedi oynamaya gider): [merkez, kapının normali]
func door_spots() -> Array:
	var spots := []
	for door: Array in DOORS:
		var a: Vector2 = door[1]
		var b: Vector2 = door[2]
		var along := a.direction_to(b)
		spots.append([(a + b) / 2.0, Vector2(-along.y, along.x)])
	return spots


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	for leaf: Dictionary in leaves:
		_swing(leaf, delta)
		_contacts(leaf, delta)
		leaf.pivot.rotation.y = leaf.yaw0 + leaf.a
	_separate()
	_walk_aside(delta)


# --- Fizik ------------------------------------------------------------------------

## Serbest salınım: yay kapanmaya çeker, sürtünme yavaşlatır, sınırda hafif seker.
func _swing(leaf: Dictionary, delta: float) -> void:
	leaf.w += (-SPRING * leaf.a - DAMP * leaf.w) * delta
	var goal: float = leaf.a + leaf.w * delta
	var limited := clampf(goal, leaf.min, leaf.max)
	if limited != goal:
		leaf.w *= -0.2
	leaf.a = limited


## Kanada değen herkes için: kapıyı ondan uzağa döndür; dönemiyorsa onu geri it.
func _contacts(leaf: Dictionary, delta: float) -> void:
	for agent: Dictionary in agents:
		var hit := _contact(leaf, leaf.a, agent)
		# Tam açık kanadın içinden geçen kişi, kanattan tamamen çıkana kadar kanadı itmez;
		# yoksa öbür yana geçince kanadı hızla geri savururdu.
		if leaf.ghosts.has(agent.name):
			if hit.is_empty():
				leaf.ghosts.erase(agent.name)
			continue
		if hit.is_empty():
			continue
		var side: float = hit.side
		var lever := maxf(hit.t, 0.25)
		# Hızla savrulan kanat çarptığı kişiyi biraz sarsar.
		if absf(leaf.w) > 0.9 and signf(leaf.w) == side and agent.rank < RANK_PLAYER:
			agent.pushed.call(hit.normal * side)
		# Bir karede kapı en çok ~7° döner: derinden değen biri kanadı fırlatmasın.
		var raw: float = leaf.a + clampf(-side * hit.pen / lever, -0.12, 0.12)
		# Kapı sonuna kadar açıksa kanat engel olmaz: içinden geçilir (dar yerde takılmasın).
		if (raw > leaf.max and leaf.a > leaf.max - 0.06) or (raw < leaf.min and leaf.a < leaf.min + 0.06):
			leaf.ghosts[agent.name] = true
			continue
		var goal := clampf(raw, leaf.min, leaf.max)
		# Kanadın gideceği yerde biri var mı?
		for other: Dictionary in agents:
			if other == agent:
				continue
			var block := _contact(leaf, goal, other)
			if block.is_empty() or block.side == side:
				continue
			if other.rank < agent.rank:
				other.shift.call(-hit.normal * side * block.pen) # alt sıradaki itilir
				other.pushed.call(-hit.normal * side)
			else:
				goal = leaf.a # açılmaz
				break
		var turned: float = goal - leaf.a
		leaf.w = clampf(lerpf(leaf.w, turned / maxf(delta, 0.001), 0.6), -4.0, 4.0)
		leaf.a = goal
		var left: float = hit.pen - absf(turned) * lever
		if left > 0.001:
			agent.shift.call(hit.normal * side * left)


## Bir dairenin (kişi) kanada değip değmediği. Boşsa değmiyor.
func _contact(leaf: Dictionary, angle: float, agent: Dictionary) -> Dictionary:
	var center: Vector2 = agent.pos.call()
	var direction := _turn(leaf.u0, angle)
	var relative: Vector2 = center - leaf.hinge
	var along := relative.dot(direction)
	if along < 0.05 or along > leaf.length + agent.radius:
		return {}
	var closest: Vector2 = leaf.hinge + direction * clampf(along, 0.0, leaf.length)
	var gap := center - closest
	var reach: float = agent.radius + THICK / 2.0
	if gap.length() >= reach:
		return {}
	var normal := _turn(leaf.u0, angle + PI / 2.0) # açı büyürken kanadın gittiği yön
	var side := 1.0 if gap.dot(normal) >= 0.0 else -1.0
	return {"pen": reach - gap.length(), "side": side, "t": clampf(along, 0.0, leaf.length), "normal": normal}


## Kişiler birbirinin içine girmesin: alt sıradaki kenara çekilir (oyuncu ile ev halkını yürüme kuralı ayırır).
func _separate() -> void:
	for i in agents.size():
		for j in range(i + 1, agents.size()):
			var first: Dictionary = agents[i]
			var second: Dictionary = agents[j]
			if first.rank == second.rank:
				continue
			var gap: Vector2 = second.pos.call() - first.pos.call()
			var need: float = first.radius + second.radius
			if gap.length() < need and gap.length() > 0.001:
				var lower := first if first.rank < second.rank else second
				var away := gap.normalized() * (-1.0 if lower == first else 1.0)
				lower.shift.call(away * (need - gap.length()))


# --- Ev halkı yoldan çekilir -----------------------------------------------------------

func _register_agents() -> void:
	agents.append({"name": PLAYER, "radius": 0.23, "rank": RANK_PLAYER,
		"pos": func() -> Vector2: return _flat(_cast.position_of(PLAYER)),
		"shift": func(d: Vector2) -> void: _cast.node_of(PLAYER).position += Vector3(d.x, 0, d.y),
		"pushed": func(_d: Vector2) -> void: pass})
	for speaker: String in _cast.CAST:
		if speaker == PLAYER or speaker == "Nermin Hanım":
			continue
		agents.append({"name": speaker, "radius": 0.2, "rank": RANK_PERSON,
			"pos": func() -> Vector2: return _flat(_cast.position_of(speaker)),
			"shift": func(d: Vector2) -> void: _cast.node_of(speaker).position += Vector3(d.x, 0, d.y),
			"pushed": func(d: Vector2) -> void: _step_aside(speaker, d)})
	var cat: Node3D = _cast.get_node_or_null("Cat")
	if cat:
		agents.append({"name": "Kedi", "radius": 0.17, "rank": RANK_CAT,
			"pos": func() -> Vector2: return _flat(cat.position),
			"shift": func(d: Vector2) -> void: cat.position += Vector3(d.x, 0, d.y),
			"pushed": func(d: Vector2) -> void: cat.flee(d)})


func _step_aside(speaker: String, away: Vector2) -> void:
	if _steps.has(speaker) or away.length() < 0.01:
		return
	var at := _flat(_cast.position_of(speaker))
	var direction := away.normalized()
	for turn: float in [0.0, 0.6, -0.6, 1.2, -1.2]:
		var target := at + _turn(direction, turn) * 0.7
		if _walker.is_free(target):
			_steps[speaker] = {"target": target, "time": 0.0}
			return


func _walk_aside(delta: float) -> void:
	for speaker: String in _steps.keys():
		var step: Dictionary = _steps[speaker]
		var at: Vector3 = _cast.position_of(speaker)
		var gap: Vector2 = step.target - _flat(at)
		step.time += delta
		if gap.length() < 0.03 or step.time > 2.0:
			_cast.stop(speaker)
			_steps.erase(speaker)
			continue
		var move := gap.normalized() * minf(1.2 * delta, gap.length())
		_cast.walk(speaker, at + Vector3(move.x, 0, move.y), atan2(gap.x, gap.y), step.time)


# --- Kanatlar ----------------------------------------------------------------------

## hinge: menteşe ucu, toward: kapalıyken kanadın uzandığı uç.
## paired: çift kanatlı kapının bir yarısı; ortada iki kanat neredeyse birleşir (boşluk kalmasın).
func _add_leaf(title: String, hinge_end: Vector2, toward: Vector2, style: String, index: int, paired := false) -> void:
	var direction := hinge_end.direction_to(toward)
	var hinge := hinge_end + direction * 0.03
	var length := hinge_end.distance_to(toward) - 0.03 - (0.006 if paired else 0.03)
	var limits := _limits(hinge, direction, length)
	var pivot := Node3D.new()
	pivot.name = title
	pivot.position = Vector3(hinge.x, 0, hinge.y)
	var yaw0 := atan2(-direction.y, direction.x)
	pivot.rotation.y = yaw0
	pivot.add_to_group("moving") # boya dokusu kanatla birlikte döner
	add_child(pivot)
	_build_leaf(pivot, length, style, index)
	leaves.append({"name": title, "hinge": hinge, "u0": direction, "length": length, "a": 0.0, "w": 0.0,
		"min": limits.x, "max": limits.y, "pivot": pivot, "yaw0": yaw0, "ghosts": {}})


## İki yöne en çok açılış: kanat (menteşeye çok yakın kısmı hariç) duvara ya da eşyaya değene kadar.
func _limits(hinge: Vector2, direction: Vector2, length: float) -> Vector2:
	# Yalnızca kanadın ulaşabileceği izler denenir (açılışı hızlandırır, sonuç aynı).
	var reach := length + THICK / 2.0 + 0.1
	var near := []
	for area: Rect2 in _static:
		if hinge.distance_to(hinge.clamp(area.position, area.end)) < reach:
			near.append(area)
	var result := Vector2.ZERO
	for side: float in [-1.0, 1.0]:
		var angle := 0.0
		while absf(angle) < MAX_SWING:
			var next := angle + side * 0.035
			if absf(next) > 0.12 and _hits_static(hinge, _turn(direction, next), length, near):
				break
			angle = next
		if side < 0.0:
			result.x = angle
		else:
			result.y = angle
	return result


func _hits_static(hinge: Vector2, direction: Vector2, length: float, areas: Array) -> bool:
	var t := 0.16
	while t <= length:
		var point := hinge + direction * t
		for area: Rect2 in areas:
			if point.distance_to(point.clamp(area.position, area.end)) < THICK / 2.0 + 0.015:
				return true
		t += 0.1
	return false


func _collect_static(node: Node) -> void:
	if node is MeshInstance3D and not node.has_meta("door") and not node.has_meta("batch"):
		var box: AABB = node.global_transform * node.get_aabb()
		if box.end.y > 0.15 and box.position.y < 1.4 and box.position.y > -0.5:
			_static.append(Rect2(box.position.x, box.position.z, box.size.x, box.size.z))
	for child in node.get_children():
		_collect_static(child)


## Tombul, köşeleri yuvarlak kanat; her kapı biraz farklı (biçim ve tonu).
func _build_leaf(pivot: Node3D, length: float, style: String, index: int) -> void:
	var shade := 0.05 * float(index % 3) - 0.04
	var wood := Surfaces.material("grain", Color("a65f2a").lightened(shade) if shade > 0.0 else Color("a65f2a").darkened(-shade))
	wood.set_meta("true_color", true)
	var dark := Surfaces.material("grain", Color("7a4020"))
	dark.set_meta("true_color", true)
	var glass := Surfaces.material("plaster", Color("bcd3d6"))
	glass.set_meta("true_color", true)
	var brass := Surfaces.material("grain", Color("cda349"))
	brass.set_meta("true_color", true)
	var body := wood
	if style == "steel":
		body = Surfaces.material("plaster", Color("2f3136"))
		body.set_meta("true_color", true)
	_soft(pivot, Vector3(length / 2.0, HEIGHT / 2.0, 0), Vector3(length - 0.02, HEIGHT, THICK), body, 0.035)
	var middle := length / 2.0
	for face: float in [-1.0, 1.0]:
		var z := face * (THICK / 2.0 + 0.006)
		match style:
			"panel": # iki kabarık pano
				for y: float in [1.08, 0.45]:
					_soft(pivot, Vector3(middle, y, z), Vector3(length * 0.62, 0.48 if y > 1.0 else 0.6, 0.02), wood.duplicate(), 0.03)
			"glass": # büyük buzlu cam
				_soft(pivot, Vector3(middle, 0.98, z), Vector3(length * 0.58, 0.82, 0.02), glass, 0.04)
			"slats": # yatay oluklar
				for i in 4:
					_soft(pivot, Vector3(middle, 0.4 + i * 0.3, z), Vector3(length * 0.72, 0.05, 0.016), dark, 0.012)
			"bath": # banyo: camsız, üstte yuvarlak köşeli küçük pano, altta uzun pano
				_soft(pivot, Vector3(middle, 1.18, z), Vector3(length * 0.55, 0.32, 0.02), wood.duplicate(), 0.05)
				_soft(pivot, Vector3(middle, 0.55, z), Vector3(length * 0.55, 0.7, 0.02), wood.duplicate(), 0.04)
			"balcony": # balkon: camı geniş, ahşap çerçeve
				_soft(pivot, Vector3(middle, 0.85, z), Vector3(length * 0.72, HEIGHT * 0.72, 0.02), glass, 0.03)
			"steel": # çelik giriş kapısı: içi beyaz, dürbün ve kilitler
				if face < 0.0:
					_soft(pivot, Vector3(middle, 0.78, z), Vector3(length * 0.84, HEIGHT * 0.84, 0.02),
						Surfaces.material("plaster", Color("ecebe6")), 0.03)
				_soft(pivot, Vector3(middle, 1.15, z), Vector3(0.05, 0.05, 0.03), brass, 0.02)
		# Kol: iki yüzde pirinç topuz
		_soft(pivot, Vector3(length - 0.11, 0.82, face * (THICK / 2.0 + 0.04)), Vector3(0.07, 0.07, 0.07), brass, 0.035)


func _soft(parent: Node3D, at: Vector3, size: Vector3, material: Material, radius: float) -> MeshInstance3D:
	var instance := _mesh(parent, Clay.rounded_box(size, radius, 0.4, 0.0), at)
	instance.set_surface_override_material(0, material)
	return instance


func _mesh(parent: Node3D, mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	instance.set_meta("door", true)
	instance.set_meta("clay", true)
	parent.add_child(instance)
	return instance


# --- Yardımcılar ----------------------------------------------------------------------

## Godot'nun y ekseni dönüşüyle aynı yönde: +x, açı büyüdükçe -z'ye döner.
static func _turn(v: Vector2, angle: float) -> Vector2:
	return Vector2(v.x * cos(angle) + v.y * sin(angle), -v.x * sin(angle) + v.y * cos(angle))


static func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)
