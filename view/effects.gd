class_name Effects
extends Node3D
## Short-lived things: arrows, beams, puffs, blasts, falling timbers.

var _live: Array[Dictionary] = []
var _shots := {}
var _puff: Mesh
var _beam: Mesh
var _materials := {}


func _ready() -> void:
	var k := MeshKit.new()
	k.box(Vector3(0.2, 0.014, 0.014), Vector3.ZERO, Palette.WOOD_DARK)
	k.cone(0.02, 0.0, 0.05, Vector3(0.12, 0, 0), Palette.STEEL, 4, Vector3(0, 0, -PI / 2))
	k.box(Vector3(0.05, 0.035, 0.006), Vector3(-0.09, 0, 0), Palette.PAPER)
	_shots["arrow"] = k.build()
	k = MeshKit.new()
	k.box(Vector3(0.34, 0.03, 0.03), Vector3.ZERO, Palette.INK)
	k.cone(0.04, 0.0, 0.1, Vector3(0.2, 0, 0), Palette.STEEL, 4, Vector3(0, 0, -PI / 2))
	_shots["bolt"] = k.build()
	k = MeshKit.new()
	k.ball(0.055, Vector3.ZERO, Palette.STONE_DARK, Vector3(1.1, 0.9, 1), 5)
	_shots["rock"] = k.build()
	k = MeshKit.new()
	k.ball(0.06, Vector3.ZERO, Palette.EMBER, Vector3(1.5, 1, 1), 7)
	k.ball(0.035, Vector3(0.05, 0, 0), Palette.GOLD, Vector3.ONE, 6)
	_shots["fire"] = k.build()
	k = MeshKit.new()
	k.ball(0.05, Vector3.ZERO, Palette.FOE_GLOW, Vector3.ONE, 6)
	_shots["hex"] = k.build()
	k = MeshKit.new()
	k.ball(0.045, Vector3.ZERO, Color("f08ac0"), Vector3(1.4, 1, 1), 6)
	k.ball(0.025, Vector3(0.03, 0, 0), Palette.PAPER, Vector3.ONE, 5)
	_shots["spark"] = k.build()
	k = MeshKit.new()
	k.ball(0.13, Vector3.ZERO, Palette.EMBER, Vector3(1.25, 1, 1), 8)
	k.ball(0.09, Vector3(0.07, 0, 0), Palette.GOLD, Vector3.ONE, 7)
	for i in 4:
		k.ball(0.075 - i * 0.015, Vector3(-0.15 - i * 0.09, 0, 0), Palette.EMBER if i % 2 else Palette.GOLD, Vector3.ONE, 6)
	_shots["fireball"] = k.build()
	k = MeshKit.new()
	k.cone(0.02, 0.02, 0.7, Vector3.ZERO, Palette.WOOD_DARK, 6, Vector3(0, 0, -PI / 2))
	k.cone(0.055, 0.0, 0.18, Vector3(0.42, 0, 0), Palette.STEEL, 4, Vector3(0, 0, -PI / 2))
	_shots["harpoon"] = k.build()
	k = MeshKit.new()
	k.ball(0.11, Vector3.ZERO, Palette.STONE_DARK, Vector3(1.1, 0.95, 1), 7)
	_shots["boulder"] = k.build()
	k = MeshKit.new()
	k.ball(0.2, Vector3.ZERO, Palette.INK.lightened(0.15), Vector3(1.05, 0.95, 1), 8)
	_shots["great_boulder"] = k.build()
	k = MeshKit.new()
	k.ball(0.14, Vector3.ZERO, Palette.EMBER, Vector3.ONE, 8)
	k.ball(0.1, Vector3(0.06, 0, 0), Palette.GOLD, Vector3.ONE, 7)
	for i in 5:
		k.ball(0.11 - i * 0.018, Vector3(-0.14 - i * 0.1, 0, 0), Palette.EMBER if i % 2 else Palette.GOLD, Vector3.ONE, 6)
	_shots["comet"] = k.build()
	k = MeshKit.new()
	k.ball(0.06, Vector3.ZERO, Color("7a4a3a"), Vector3.ONE, 6)
	k.ball(0.04, Vector3(-0.05, 0.03, 0), Palette.EMBER, Vector3.ONE, 6)
	_shots["pot"] = k.build()
	k = MeshKit.new()
	k.cone(0.014, 0.014, 0.16, Vector3.ZERO, Palette.CHALK, 5, Vector3(0, 0, PI / 2))
	for x: float in [-0.08, 0.08]:
		k.ball(0.026, Vector3(x, 0, 0.012), Palette.CHALK, Vector3.ONE, 5)
		k.ball(0.026, Vector3(x, 0, -0.012), Palette.CHALK, Vector3.ONE, 5)
	_shots["bone"] = k.build()
	k = MeshKit.new()
	for i in 4:
		k.ball(0.02, Vector3(-0.05 - i * 0.06, 0, 0), Palette.STEEL, Vector3.ONE, 4)
	k.cone(0.03, 0.0, 0.12, Vector3(0.03, 0.03, 0), Palette.STEEL, 5, Vector3(0, 0, -0.8))
	k.cone(0.03, 0.0, 0.12, Vector3(0.03, -0.03, 0), Palette.STEEL, 5, Vector3(0, 0, -2.3))
	_shots["hook"] = k.build()
	k = MeshKit.new()
	for at: Vector3 in [Vector3.ZERO, Vector3(-0.09, 0.05, 0.05), Vector3(-0.12, -0.03, -0.04), Vector3(-0.02, -0.05, 0.06)]:
		k.ball(0.024, at, Palette.GOLD, Vector3(1.4, 1, 1), 5)
		k.box(Vector3(0.014, 0.036, 0.05), at, Palette.INK)
	_shots["bees"] = k.build()
	var ball := SphereMesh.new()
	ball.radial_segments = 8
	ball.rings = 4
	_puff = ball
	var tube := CylinderMesh.new()
	tube.top_radius = 1.0
	tube.bottom_radius = 1.0
	tube.height = 1.0
	tube.radial_segments = 6
	_beam = tube


func _material(color: Color) -> StandardMaterial3D:
	if not _materials.has(color):
		_materials[color] = MeshKit.glow(color, color.a)
	return _materials[color]


const MOST := 420  # past this, new ones are skipped: nobody can see them all, and slow machines choke


func _spawn(mesh: Mesh, material: Material, life: float, move: Callable) -> void:
	if _live.size() >= MOST:
		return
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	_live.append({"node": node, "t": 0.0, "life": life, "move": move})
	move.call(node, 0.0)


func _process(delta: float) -> void:
	for fx in _live.duplicate():
		fx.t += delta / fx.life
		if fx.t >= 1.0:
			fx.node.queue_free()
			_live.erase(fx)
		else:
			fx.move.call(fx.node, fx.t)


## Draws one speck of everything inside the island, where nobody sees it. The first fireball in a fight would
## otherwise make the browser stop and prepare how to draw it.
func warm_up(at: Vector3) -> void:
	var looks: Array[Material] = [_material(Color(Palette.EMBER, 0.75)), _material(Palette.GOLD)]
	for kind: String in _shots:
		_speck(_shots[kind], _shot_material(kind), at)
	for look in looks:
		_speck(_puff, look, at)
		_speck(_beam, look, at)


func _speck(mesh: Mesh, material: Material, at: Vector3) -> void:
	_spawn(mesh, material, 1.0, func(node: Node3D, _t: float) -> void:
		node.position = at
		node.scale = Vector3.ONE * 0.02)


func clear() -> void:
	for fx in _live:
		fx.node.queue_free()
	_live.clear()


## target is asked each frame, so the arrow lands where the enemy has walked to.
func shot(kind: String, from: Vector3, target: Callable, seconds: float) -> void:
	var state := {"to": target.call()}
	if state.to == Vector3.INF:
		return
	var arch: float = {"bone": 0.35, "hook": 0.1, "bees": 0.16, "bolt": 0.03, "arrow": 0.22, "rock": 0.4, "fire": 0.18, "fireball": 0.12, "hex": 0.2, "boulder": 0.42, "great_boulder": 0.38, "comet": 0.36, "pot": 0.3}.get(kind, 0.2)
	if kind in ["boulder", "great_boulder", "comet"]:
		get_tree().create_timer(seconds).timeout.connect(func() -> void: crash(state.to, kind))
	if kind in ["fire", "fireball", "pot"]:
		get_tree().create_timer(seconds).timeout.connect(func() -> void: burst(state.to))
	_spawn(_shots[kind], _shot_material(kind), seconds, func(node: Node3D, t: float) -> void:
		var now: Vector3 = target.call()
		if now != Vector3.INF:
			state.to = now + Vector3(0, 0.2, 0)
		var arc := from.distance_to(state.to) * arch
		var at := from.lerp(state.to, t) + Vector3(0, sin(t * PI) * arc, 0)
		var ahead := from.lerp(state.to, t + 0.05) + Vector3(0, sin((t + 0.05) * PI) * arc, 0)
		node.position = at
		var way := (ahead - at).normalized()
		if way.length() > 0.5 and absf(way.y) < 0.99:
			node.basis = Basis.looking_at(way) * Basis(Vector3.UP, PI / 2.0))


func _shot_material(kind: String) -> StandardMaterial3D:
	if not _materials.has(kind):
		_materials[kind] = MeshKit.matte()
		if kind in ["fire", "fireball", "hex", "comet", "spark"]:
			_materials[kind].shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _materials[kind]


## "+1" floating up where a raider fell.
func gain(at: Vector3, pay: int) -> void:
	words(at, "+%d" % pay)


func words(at: Vector3, text: String) -> void:
	var l := Label3D.new()
	l.text = text
	l.font = load("res://assets/fonts/grenze-600.woff2")
	l.font_size = 96
	l.pixel_size = 0.006
	l.outline_size = 26
	l.modulate = Palette.GOLD
	l.outline_modulate = Palette.INK
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	add_child(l)
	l.position = at + Vector3(0, 0.5, 0)
	var t := l.create_tween()
	t.tween_property(l, "position:y", at.y + 1.6, 1.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.4).set_delay(0.7)
	t.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.4).set_delay(0.7)
	t.tween_callback(l.queue_free)


func burst(at: Vector3) -> void:
	if at.x != INF:
		_spawn(_puff, _material(Color(Palette.EMBER, 0.5)), 0.3, func(node: Node3D, t: float) -> void:
			node.position = at
			node.scale = Vector3(1.2, 0.5 * (1.0 - t), 1.2) * sqrt(t + 0.05))
		puff(at, Palette.GOLD, 5, 0.09)


## A boulder comes down: a ring of dust and flying dirt.
func crash(at: Vector3, kind: String) -> void:
	if at.x == INF:
		return
	var big := 1.0 if kind != "great_boulder" else 1.35
	var hot := kind == "comet"
	_spawn(_puff, _material(Color(Palette.EMBER, 0.6) if hot else Color(Palette.CHALK, 0.55)), 0.4, func(node: Node3D, t: float) -> void:
		node.position = at - Vector3(0, 0.12, 0)
		node.scale = Vector3(1.9 * big, 0.5 * (1.0 - t), 1.9 * big) * sqrt(t + 0.03))
	puff(at, Palette.EMBER if hot else Palette.STONE_DARK, 7, 0.13 * big)
	puff(at, Palette.GOLD if hot else Palette.CHALK, 6, 0.17 * big)


## Where a boulder is about to land: a red ring that closes in, so even someone who can't read steps aside.
func mark(at: Vector3, radius: float, seconds: float) -> void:
	_spawn(_puff, _material(Color(Color("e8402a"), 0.45)), seconds, func(node: Node3D, t: float) -> void:
		var beat := 1.0 + sin(t * seconds * 11.0) * 0.07
		node.position = at + Vector3(0, 0.05, 0)
		node.scale = Vector3(radius * 2.0 * beat, 0.04, radius * 2.0 * beat) * smoothstep(0.0, 0.12, t + 0.02))
	_spawn(_puff, _material(Color(Palette.INK, 0.5)), seconds, func(node: Node3D, t: float) -> void:  # its shadow, growing
		node.position = at + Vector3(0, 0.075, 0)
		node.scale = Vector3(radius, 0.04, radius) * maxf(0.02, t * 1.1))


## Where somebody is about to ride. It fills up from his end, then he is there.
func lane(path: PackedVector3Array, wide: float, wait: float) -> void:
	for i in path.size():
		var at := path[i] + Vector3(0, 0.05, 0)
		var n := float(i) / path.size()
		_spawn(_puff, _material(Color(Color("e8402a"), 0.42)), wait + n * 0.5, func(node: Node3D, t: float) -> void:
			node.position = at
			node.scale = Vector3(wide * 1.9, 0.04, wide * 1.9) * smoothstep(n * 0.5, n * 0.5 + 0.2, t + 0.02))


## Ground that burns for a while.
func burning(at: Vector3, radius: float, seconds: float) -> void:
	for i in int(seconds * 9.0):
		get_tree().create_timer(i / 9.0).timeout.connect(func() -> void:
			var a := randf() * TAU
			var spot := at + Vector3(cos(a), 0, sin(a)) * radius * sqrt(randf()) * 0.9
			var tall := randf_range(0.35, 0.65)
			_spawn(_puff, _material(Palette.EMBER if randf() < 0.65 else Palette.GOLD), 0.5, func(node: Node3D, t: float) -> void:
				node.position = spot + Vector3(0, t * tall, 0)
				node.scale = Vector3(0.16, 0.3, 0.16) * maxf(0.01, 1.0 - t)))


func beam(from: Vector3, target: Callable, seconds: float) -> void:
	for layer: Array in [[0.014, Color(1, 1, 1)], [0.04, Color(Palette.CRYSTAL, 0.4)]]:
		var state := {"to": target.call()}
		if state.to == Vector3.INF:
			return
		_spawn(_beam, _material(layer[1]), seconds, func(node: Node3D, _t: float) -> void:
			var now: Vector3 = target.call()
			if now != Vector3.INF:
				state.to = now + Vector3(0, 0.18, 0)
			var way: Vector3 = state.to - from
			var wide: float = layer[0] * (1.0 + sin(Time.get_ticks_msec() * 0.04) * 0.25)
			node.position = (from + state.to) / 2.0
			node.basis = Basis(Quaternion(Vector3.UP, way.normalized())).scaled_local(Vector3(wide, way.length(), wide)))
	var hit: Vector3 = target.call()
	puff(hit + Vector3(0, 0.18, 0), Palette.CRYSTAL, 1, 0.07)


func puff(at: Vector3, color: Color, count := 4, size := 0.1) -> void:
	if at.x == INF or _live.size() > 260:
		return
	for i in count:
		var way := Vector3(randf_range(-1, 1), randf_range(0.3, 1.2), randf_range(-1, 1)) * size * 3.0
		var big := size * randf_range(0.7, 1.3)
		_spawn(_puff, _material(color), randf_range(0.35, 0.6), func(node: Node3D, t: float) -> void:
			node.position = at + way * (1.0 - (1.0 - t) * (1.0 - t))
			node.scale = Vector3.ONE * maxf(0.001, big * (1.0 - t)))


## A stream of fire from the dragon, a great burst, then the ground burns for a while.
func foom(from: Vector3, at: Vector3, radius: float, seconds: float) -> void:
	if from.x != INF:
		for i in 14:
			var lag := i * 0.018
			var wide := randf_range(-0.18, 0.18)
			get_tree().create_timer(lag).timeout.connect(func() -> void:
				_spawn(_puff, _material(Palette.EMBER if i % 3 else Palette.GOLD), 0.32, func(node: Node3D, t: float) -> void:
					node.position = from.lerp(at + Vector3(wide, 0.1, wide), t)
					node.scale = Vector3.ONE * (0.12 + t * 0.4)))
	for ring: Array in [[radius, Color(Palette.EMBER, 0.75), 0.5], [radius * 0.75, Palette.GOLD, 0.34], [radius * 0.4, Palette.GOLD.lightened(0.45), 0.2]]:
		_spawn(_puff, _material(ring[1]), ring[2], func(node: Node3D, t: float) -> void:
			var r: float = ring[0] * 2.0 * sqrt(t + 0.02)
			node.position = at + Vector3(0, 0.1, 0)
			node.scale = Vector3(r, r * 0.55 * (1.0 - t), r))
	puff(at + Vector3(0, 0.2, 0), Palette.EMBER, 12, 0.26)
	for i in int(seconds * 13.0):
		get_tree().create_timer(0.15 + i / 13.0).timeout.connect(func() -> void:
			var a := randf() * TAU
			var spot := at + Vector3(cos(a), 0, sin(a)) * radius * sqrt(randf()) * 0.9
			var tall := randf_range(0.35, 0.65)
			_spawn(_puff, _material(Palette.EMBER if randf() < 0.65 else Palette.GOLD), 0.5, func(node: Node3D, t: float) -> void:
				node.position = spot + Vector3(0, t * tall, 0)
				node.scale = Vector3(0.16, 0.3, 0.16) * maxf(0.01, 1.0 - t)))


## Ground that is about to burn glows brighter and brighter, then fire runs along it. path: points on the ground from one end to the other.
func strip(path: PackedVector3Array, wide: float, wait: float, seconds: float) -> void:
	var bright := _material(Color(Color("ff5a1f"), 0.62))
	for i in path.size():
		var at := path[i] + Vector3(0, 0.05, 0)
		_spawn(_puff, bright, wait, func(node: Node3D, t: float) -> void:
			var beat := 1.0 + sin(t * wait * 9.0) * 0.08
			node.position = at
			node.scale = Vector3(wide * 2.0 * beat, 0.05, wide * 2.0 * beat) * smoothstep(0.0, 0.25, t + 0.02))
	for i in path.size():
		var at := path[i]
		var when := wait + i * 0.05
		get_tree().create_timer(when).timeout.connect(func() -> void:
			puff(at + Vector3(0, 0.25, 0), Palette.EMBER, 6, 0.24)
			puff(at + Vector3(0, 0.2, 0), Palette.GOLD, 4, 0.18))
		for n in int(seconds * 3.0):
			get_tree().create_timer(when + n / 3.0).timeout.connect(func() -> void:
				var spot := at + Vector3(randf_range(-0.5, 0.5), 0, randf_range(-0.5, 0.5)) * wide * 1.5
				var tall := randf_range(0.5, 1.0)
				_spawn(_puff, _material(Palette.EMBER if randf() < 0.65 else Palette.GOLD), 0.6, func(node: Node3D, t: float) -> void:
					node.position = spot + Vector3(0, t * tall, 0)
					node.scale = Vector3(0.24, 0.42, 0.24) * maxf(0.01, 1.0 - t)))


## Fire out of a mouth, down to the ground, for as long as she flies along.
func breath(from: Callable, seconds: float) -> void:
	for i in int(seconds * 22.0):
		get_tree().create_timer(i / 22.0).timeout.connect(func() -> void:
			var mouth: Array = from.call()  # [mouth, ground below and ahead]
			if mouth.is_empty():
				return
			var wide := Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3))
			_spawn(_puff, _material(Palette.EMBER if i % 3 else Palette.GOLD), 0.38, func(node: Node3D, t: float) -> void:
				node.position = mouth[0].lerp(mouth[1] + wide, t)
				node.scale = Vector3.ONE * (0.16 + t * 0.55)))


## Ash or smoke in the air, all the time.
func drift(kind: String, middle: Vector3, size: float) -> void:
	var at := middle + Vector3(randf_range(-0.7, 0.7) * size, randf_range(0.5, 4.5), randf_range(-0.7, 0.7) * size)
	var ember := kind == "ash" and randf() < 0.3
	var color := Palette.EMBER if ember else (Color("b9adb0") if kind == "ash" else Color(Palette.INK, 0.3))
	var big := randf_range(0.03, 0.06) if kind == "ash" else randf_range(0.3, 0.6)
	var way := Vector3(randf_range(0.5, 1.2), (randf_range(0.5, 1.4) if ember or kind == "smoke" else randf_range(-1.4, -0.6)), randf_range(-0.3, 0.3))
	_spawn(_puff, _material(color), 3.0, func(node: Node3D, t: float) -> void:
		node.position = at + way * t + Vector3(sin(t * 7.0) * 0.12, 0, 0)
		node.scale = Vector3.ONE * maxf(0.001, big * sin(t * PI)))


func boom(at: Vector3) -> void:
	for ring: Array in [[1.15, Palette.GOLD, 0.3], [0.8, Palette.GOLD.lightened(0.45), 0.18]]:
		_spawn(_puff, _material(ring[1]), ring[2], func(node: Node3D, t: float) -> void:
			node.position = at + Vector3(0, 0.1, 0)
			var r: float = ring[0] * 2.0 * sqrt(t + 0.02)
			node.scale = Vector3(r, r * 0.6 * (1.0 - t), r))
	puff(at, Palette.EMBER, 7, 0.24)
	puff(at + Vector3(0, 0.2, 0), Palette.WOOL, 9, 0.17)


## The island is saved: rockets go up all round it for a while.
func fireworks(middle: Vector3, size: int) -> void:
	var colors: Array[Color] = [Palette.GOLD, Palette.CRYSTAL, Palette.PLAYERS[0], Palette.PLAYERS[1], Palette.PLAYERS[4], Color.WHITE]
	for i in 26:
		get_tree().create_timer(i * 0.32 + randf() * 0.2).timeout.connect(func() -> void:
			var a := randf() * TAU
			var at := middle + Vector3(cos(a) * size * randf_range(0.15, 0.55), randf_range(3.0, 5.2), sin(a) * size * randf_range(0.15, 0.55))
			var color: Color = colors.pick_random()
			for n in 16:
				var way := Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized() * randf_range(0.9, 1.3)
				_spawn(_puff, _material(color if n % 4 else Color.WHITE), randf_range(0.8, 1.2), func(node: Node3D, t: float) -> void:
					node.position = at + way * sqrt(t) - Vector3(0, t * t * 0.9, 0)
					node.scale = Vector3.ONE * maxf(0.001, 0.13 * (1.0 - t))))


func smoke(at: Vector3) -> void:
	var drift := Vector3(randf_range(0.1, 0.35), randf_range(0.7, 1.0), randf_range(-0.1, 0.1))
	_spawn(_puff, _material(Color(Palette.INK, 0.55)), 1.5, func(node: Node3D, t: float) -> void:
		node.position = at + drift * t
		node.scale = Vector3.ONE * maxf(0.001, 0.3 * sin(t * PI)))
