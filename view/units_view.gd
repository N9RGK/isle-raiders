class_name UnitsView
extends Node3D
## Draws every soldier, foe and sheep, smoothing the ten updates a second into steady motion.

class Look:
	var id := 0
	var kind := 0
	var squad := 255
	var at := Vector3.ZERO
	var goal := Vector2.ZERO
	var facing := 0.0
	var want_facing := 0.0
	var walk := 0.0
	var phase := 0.0
	var act := 0.0
	var acting := false
	var hp := 1.0
	var flash := 0.0
	var moving := false
	var fighting := false
	var dying := 0.0
	var tilt := 0.0
	var leads := false  # a squad's leader stands a head taller
	var carries := false  # an egg
	var down := false  # a dragon on the ground
	var netted := false
	var under := false  # digging: only the dirt shows
	var dazed := false
	var unseen := 0.0  # seconds since the host last mentioned it
	var sunk := 0.0
	var lean := 0.0
	var jump := 0.0
	var quiet := false  # it left; nobody said it died

const ROOM := 400
const PATIENCE := 0.5  # how long we wait to hear what became of someone

var terrain: Terrain
var looks := {}
var dying: Array[Look] = []
var _next_fall := 0.0  # when the next one may fall over, on this clock
var _clock := 0.0
var unseen := {}  # gone from the latest news, but not (yet) said to be dead
var squad_colors: Array[int] = []  # palette index by squad number
var squad_gear: Array[int] = []  # how fine their gear is, 0 to 3: it comes with levels
var squad_sizes: Array[float] = []  # a young dragon is smaller
var _extras := {}  # what units wear on top: nets and stolen eggs
var _groups := {}
var _flies: Array = GameData.all().units.values().map(func(s: Dictionary) -> bool: return s.get("flying", false))
var _sizes: Array = GameData.all().units.values().map(func(s: Dictionary) -> float: return float(s.get("size", 1.0)))
var _afloat: Array = GameData.all().units.values().map(func(s: Dictionary) -> bool: return s.get("afloat", false))
var _swims: Array = GameData.all().units.values().map(func(s: Dictionary) -> bool: return s.get("swims", false))
var _toad: int = GameData.all().units.keys().find("toad_baron")
var _bunny: int = GameData.all().units.keys().find("bunny")
var _arthur: int = GameData.all().units.keys().find("arthur")
var _owl: int = GameData.all().units.keys().find("owl")
var _my_giant: int = GameData.all().units.keys().find("my_giant")
var _mother: int = GameData.all().units.keys().find("mother")
var _rustles: Array = GameData.all().units.values().map(func(s: Dictionary) -> bool: return s.has("rustles"))
var _aims: Array = GameData.all().units.values().map(func(s: Dictionary) -> bool: return s.get("ranged", false))


func apply(units: Array) -> void:
	var seen := {}
	for u: Dictionary in units:
		seen[u.id] = true
		if unseen.has(u.id):  # there after all
			looks[u.id] = unseen[u.id]
			unseen.erase(u.id)
		var look: Look = looks.get(u.id)
		var fresh := look == null
		if fresh:
			look = Look.new()
			look.id = u.id
			look.at = Vector3(u.x, terrain.ground(u.x, u.y) + (_height(u.kind) if _flies[u.kind] else 0.0), u.y)
			look.facing = u.facing
			look.phase = u.id * 1.7
			look.hp = u.hp
			looks[u.id] = look
		look.kind = u.kind
		look.squad = u.squad
		look.goal = Vector2(u.x, u.y)
		if _afloat[u.kind]:  # the rules keep it inside the map; there is more sea than that to show it on
			var out := look.goal - Vector2.ONE * terrain.island.size / 2.0
			look.goal += out.normalized() * 0.65
			if look.at.y > 0.0 or fresh:
				look.at = Vector3(look.goal.x, 0.02, look.goal.y)
		look.want_facing = u.facing
		look.moving = u.flags & 1
		look.fighting = u.flags & 2
		look.leads = u.flags & 4
		look.carries = u.flags & 8
		look.down = u.flags & 16
		look.netted = u.flags & 32
		look.under = u.flags & 64
		look.dazed = u.flags & 128
		if u.hp < look.hp - 0.001:
			look.flash = 1.0
		look.hp = u.hp
	for id: int in looks.keys():
		if not seen.has(id):
			var gone: Look = looks[id]
			looks.erase(id)
			gone.unseen = 0.0
			gone.moving = false
			unseen[id] = gone


## Only the host decides who dies. Nobody falls over just because we have not heard of them for a moment.
func fall(id: int) -> void:
	var gone: Look = unseen.get(id)  # the news from the same moment comes first, so whoever is still in it is alive, whatever we were told
	if gone == null:
		return
	unseen.erase(id)
	looks.erase(id)
	_next_fall = maxf(_next_fall, _clock)  # after a hiccup in the network the news of many falls comes at once: still one after another
	gone.dying = 0.001 - minf(2.0, _next_fall - _clock) * 1.5
	_next_fall += 0.18
	if _flies[gone.kind]:
		gone.at.y = terrain.ground(gone.at.x, gone.at.z)
	gone.tilt = 1.0 if id % 2 else -1.0
	dying.append(gone)


func act(id: int) -> void:
	if looks.has(id):
		looks[id].acting = true
		looks[id].act = 0.0


## Takes a unit away without the falling-over: it went indoors.
func forget(id: int) -> void:
	looks.erase(id)
	unseen.erase(id)
	dying = dying.filter(func(d: Look) -> bool: return d.id != id)


func where(id: int) -> Vector3:
	if looks.has(id):
		return looks[id].at
	if unseen.has(id):
		return unseen[id].at
	for d in dying:
		if d.id == id:
			return d.at
	return Vector3.INF


func clear() -> void:
	looks.clear()
	unseen.clear()
	dying.clear()


func _group(kind: int, color: int, gear: int) -> MultiMeshInstance3D:
	var key := (kind * 100 + color + 1) * 4 + gear
	if not _groups.has(key):
		var kind_name: String = GameData.all().units.keys()[kind]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.use_colors = true  # must be on and white, or the colors baked into the mesh are lost
		mm.mesh = Models.get_mesh(kind_name if gear == 0 else "%s:gear%d" % [kind_name, gear])
		var room := ROOM if gear == 0 else ROOM / 4
		mm.instance_count = room
		for i in room:
			mm.set_instance_color(i, Color.WHITE)
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://view/units.gdshader")
		mat.set_shader_parameter("tint", Palette.player(color))
		mat.set_shader_parameter("aims", _aims[kind])
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = mat
		node.custom_aabb = AABB(Vector3(-20, -2, -20), Vector3(60, 12, 60))
		add_child(node)
		_groups[key] = node
	return _groups[key]


func _process(delta: float) -> void:
	if terrain == null:
		return
	_clock += minf(delta, 0.1)
	var smooth := 1.0 - exp(-delta * 13.0)
	for what: String in _extras:
		_extras[what].multimesh.visible_instance_count = 0
	var used := {}
	for look: Look in looks.values():
		var before := look.at
		var x := lerpf(look.at.x, look.goal.x, smooth)
		var z := lerpf(look.at.z, look.goal.y, smooth)
		if _afloat[look.kind]:
			look.at = Vector3(x, sin(Time.get_ticks_msec() * 0.0017) * 0.04 - 0.02, z)
		elif _swims[look.kind]:
			look.at = Vector3(x, sin(Time.get_ticks_msec() * 0.0014) * 0.07 - 0.12, z)
		elif _flies[look.kind]:  # high up while circling, low for a swoop
			look.at = Vector3(x, lerpf(look.at.y, terrain.ground(x, z) + 0.55 if look.down else (2.1 if look.fighting else _height(look.kind)), 1.0 - exp(-delta * 2.6)), z)
		else:
			look.at = Vector3(x, lerpf(look.at.y, terrain.ground(x, z), minf(1.0, smooth * 1.6)), z)
		look.facing = lerp_angle(look.facing, look.want_facing, smooth * 0.8)
		var going := Vector2(look.at.x - before.x, look.at.z - before.z).length()
		if look.kind == _owl:  # stays in the air while it fights, and lands softly
			look.walk = move_toward(look.walk, 1.0 if look.moving or look.fighting or look.acting else 0.0, delta * 2.5)
		else:
			look.walk = lerpf(look.walk, 1.0 if look.moving else 0.0, minf(1.0, delta * 10.0))
		look.phase += going * 26.0 / _sizes[look.kind]
		look.flash = maxf(0.0, look.flash - delta * 5.0)
		var aims: bool = _aims[look.kind]
		if aims:
			look.act = lerpf(look.act, 1.0 if look.fighting else 0.0, minf(1.0, delta * 8.0))
		elif look.acting:
			look.act += delta * 2.6
			if look.act >= 1.0:
				look.act = 0.0
				look.acting = false
		look.sunk = lerpf(look.sunk, 1.0 if look.under else 0.0, minf(1.0, delta * 9.0))
		look.jump = lerpf(look.jump, 2.2 if look.down and look.kind == _toad else 0.0, minf(1.0, delta * 7.0))
		look.lean = lerpf(look.lean, 1.0 if look.dazed else 0.0, minf(1.0, delta * 9.0))
		if look.kind == _bunny and not look.dazed:  # boing, boing, stab: it hops along, and leaps at whoever it stabs
			var leap := sin(look.act * PI)
			var hop := absf(sin(look.phase * 0.5)) * look.walk
			var stood := look.at
			look.at += Vector3(cos(look.facing), 0, sin(look.facing)) * 0.16 * leap
			_put(look, used, Basis(Vector3.UP, -look.facing) * Basis(Vector3(0, 0, 1), 0.35 * cos(look.phase * 0.5) * signf(sin(look.phase * 0.5)) * look.walk - 0.3 * leap), 0.26 * hop + 0.3 * leap)
			look.at = stood
		elif look.kind == _arthur and look.down:  # on one knee, leaning on his sword
			_put(look, used, Basis(Vector3.UP, -look.facing) * Basis(Vector3(0, 0, 1), -0.42), -0.09)
		else:
			_put(look, used, Basis(Vector3.UP, -look.facing) * Basis(Vector3(0, 0, 1), look.lean * 1.1), -0.46 * look.sunk + 0.05 * look.lean + look.jump)
		if look.carries:
			_wear("woolly" if _rustles[look.kind] else "egg:0", Transform3D(Basis(Vector3.UP, -look.facing), look.at + Vector3(0, 0.42 * _sizes[look.kind], 0)))
		if look.netted:
			_wear("net", Transform3D(Basis(Vector3.UP, look.id * 1.3), look.at))
	for look: Look in unseen.values():
		look.unseen += delta
		look.walk = 0.0
		_put(look, used, Basis(Vector3.UP, -look.facing), 0.0)
		if look.unseen > PATIENCE:  # back on the boat, say: it slips away without a fall
			unseen.erase(look.id)
			look.quiet = true
			look.dying = 0.6
			dying.append(look)
	for look: Look in dying.duplicate():
		look.dying += minf(delta, 0.1) * (0.4 if _afloat[look.kind] else 1.5)
		if look.dying >= 1.0:
			dying.erase(look)
			continue
		var fall := 0.0 if look.quiet else clampf(look.dying * 3.0, 0.0, 1.0)
		if _afloat[look.kind]:  # down by the stern, slowly
			_put(look, used, Basis(Vector3.UP, -look.facing) * Basis(Vector3(0, 0, 1), look.dying * 0.9), -look.dying * look.dying * 3.2)
			continue
		var turn := Basis(Vector3.UP, -look.facing) * Basis(Vector3(1, 0, 0), look.tilt * fall * fall * PI / 2.0)
		_put(look, used, turn.scaled(Vector3.ONE * (1.0 - smoothstep(0.6, 1.0, look.dying))), 0.04 * fall)
	for key: int in _groups:
		_groups[key].multimesh.visible_instance_count = used.get(key, 0)


func _height(kind: int) -> float:
	return 4.4 if kind == _mother else 3.5


func _wear(what: String, at: Transform3D) -> void:
	if not _extras.has(what):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Models.get_mesh(what)
		mm.instance_count = 80
		mm.visible_instance_count = 0
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = MeshKit.matte()
		node.custom_aabb = AABB(Vector3(-20, -2, -20), Vector3(60, 12, 60))
		add_child(node)
		_extras[what] = node
	var all: MultiMesh = _extras[what].multimesh
	if all.visible_instance_count < all.instance_count:
		all.visible_instance_count += 1
		all.set_instance_transform(all.visible_instance_count - 1, at)


func _put(look: Look, used: Dictionary, turn: Basis, lift: float) -> void:
	var color := squad_colors[look.squad] if look.squad < squad_colors.size() else -1
	var gear := squad_gear[look.squad] if look.squad < squad_gear.size() else 0
	var node := _group(look.kind, color, gear)
	var key := (look.kind * 100 + color + 1) * 4 + gear
	var i: int = used.get(key, 0)
	if i >= node.multimesh.instance_count:
		return
	used[key] = i + 1
	node.multimesh.set_instance_transform(i, Transform3D(turn.scaled(Vector3.ONE * _sizes[look.kind] * (squad_sizes[look.squad] if look.squad < squad_sizes.size() and _flies[look.kind] else (1.28 if look.leads and look.kind != _my_giant else 1.0))), look.at + Vector3(0, lift, 0)))
	node.multimesh.set_instance_custom_data(i, Color(fmod(look.phase, TAU * 2.0), look.walk, look.act, look.flash))
