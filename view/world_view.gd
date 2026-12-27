class_name WorldView
extends Node3D
## The 3D side of a match. Told what is going on through show_* calls; reports taps through signals.

signal tile_tapped(tile: int)
signal squad_tapped(squad_id: int)

var island: CoreIsland
var terrain: Terrain
var units := UnitsView.new()
var effects := Effects.new()
var rig := CameraRig.new()
var meta := {}

var _buildings := {}  # tile -> {node, kind, bar, crystal, hp, grow}
var _boats := {}
var _marks: MultiMeshInstance3D
var _ring: MeshInstance3D
var _flags := {}
var _relic: Node3D
var _grail: Node3D = null
var _crown: MeshInstance3D = null
var _house_flags := {}
var _gifts: Array[Node] = []
var _holes := {}  # "tile kind" -> a burrow or a magic door
var _my_boat: Node3D
var _my_kraken: MeshInstance3D
var _big_bars := {}
var _chosen: MeshInstance3D
var _reach: MeshInstance3D
var _my_id := 0
var placing := false  # while placing, taps go to the ground behind tall buildings
var _selected := -1
var _smoke_wait := 0.0
var _hall_color := -1
var _ship_colors := {}  # tile -> whose ship lies there
var _ghost: Node3D  # the outline of my ship, while I choose a beach
var _ship_tiles := {}  # player -> the beach their ship lies on
var _lane: Array = []  # the way round for ships
var _turn := 0.0  # how far round they are, following the host's clock
var _turn_goal := 0.0
var _wake := 0.0
var _sailing := {}  # player -> their ship, going round until they say where to land
var _flame_wait := 0.0
var _env: Environment
var _sun: DirectionalLight3D
var _drift_wait := 0.0
var _shadow: MeshInstance3D  # the mother dragon's, before you see her


func _ready() -> void:
	_env = Environment.new()
	var env := _env
	env.background_mode = Environment.BG_COLOR
	env.background_color = Palette.FOG
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b9a9d6")
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	_sun = DirectionalLight3D.new()
	var sun := _sun
	sun.rotation = Vector3(-0.78, 0.6, 0)
	sun.light_color = Color("fff0d6")
	sun.light_energy = 0.72
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.9
	sun.shadow_blur = 1.4
	sun.shadow_bias = 0.06
	sun.shadow_normal_bias = 1.6
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 90.0
	add_child(sun)
	add_child(rig)
	add_child(units)
	add_child(effects)
	rig.tapped.connect(_on_tap)
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.49
	torus.outer_radius = 0.54
	torus.rings = 40
	torus.ring_segments = 4
	_ring.mesh = torus
	_ring.material_override = MeshKit.glow(Color.WHITE)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.visible = false
	add_child(_ring)
	_chosen = _ring.duplicate()
	_chosen.material_override = MeshKit.glow(Palette.GOLD)
	_chosen.scale = Vector3.ONE * 1.12
	add_child(_chosen)
	_reach = MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.5
	disc.bottom_radius = 0.5
	disc.height = 0.01
	disc.radial_segments = 48
	_reach.mesh = disc
	var wash := MeshKit.glow(Palette.GOLD, 0.16)
	wash.no_depth_test = true
	_reach.material_override = wash
	_reach.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_reach.visible = false
	add_child(_reach)


## Sky and light to go with the ground.
func _set_mood() -> void:
	var tone := terrain.tone
	_env.background_color = tone.sky
	_env.ambient_light_color = tone.shade
	_env.ambient_light_energy = float(terrain.look.shade_power)
	_sun.light_color = tone.sun
	_sun.light_energy = float(terrain.look.sun_power)


func show_island(p_island: CoreIsland, my_id: int) -> void:
	_my_id = my_id
	island = p_island
	if terrain != null:
		terrain.queue_free()
	for b: Dictionary in _buildings.values():
		b.node.queue_free()
	for b: Dictionary in _boats.values():
		b.node.queue_free()
	for f: Node in _flags.values():
		f.queue_free()
	_buildings.clear()
	_boats.clear()
	_flags.clear()
	for f: Node in _house_flags.values():
		f.queue_free()
	_house_flags.clear()
	for h: Node in _holes.values():
		h.queue_free()
	_holes.clear()
	for s: Dictionary in _sailing.values():
		s.node.queue_free()
	_sailing.clear()
	_lane = CoreShip.way_round(island) if island != null else []
	show_ghost(-1, Vector2.INF, 0)
	units.clear()
	effects.clear()
	_selected = -1
	_ring.visible = false
	_show_relic(false, -1)
	mark_building(-1, 0.0)
	terrain = Terrain.new()
	add_child(terrain)
	terrain.setup(island)
	units.terrain = terrain
	_set_mood()
	rig.frame_island(island.size)
	effects.warm_up(Vector3(island.size / 2.0, 0.1, island.size / 2.0))
	_make_marks()


## The same island after a stroke in the map maker: new ground, everything else as it was.
func redraw_ground(p_island: CoreIsland) -> void:
	island = p_island
	terrain.queue_free()
	for b: Dictionary in _buildings.values():
		b.node.queue_free()
	_buildings.clear()
	terrain = Terrain.new()
	add_child(terrain)
	terrain.setup(island)
	units.terrain = terrain
	_make_marks()


## Like pick_tile, but the sea counts too. For painting.
func pick_any_tile(at: Vector2) -> int:
	var t := pick_tile(at, false)
	if t >= 0:
		return t
	var from := rig.camera.project_ray_origin(at)
	var way := rig.camera.project_ray_normal(at)
	var p := from + way * ((from.y - 0.05) / -way.y)
	return island.tile_at(p.x, p.z)


func show_meta(p_meta: Dictionary) -> void:
	meta = p_meta
	var colors := {}
	for p: Dictionary in meta.players:
		colors[int(p.id)] = int(p.color)
	_show_holes()
	units.squad_colors.clear()
	units.squad_sizes.clear()
	units.squad_gear.clear()
	for s: Dictionary in meta.squads:
		units.squad_colors.append(colors.get(int(s.owner), -1))
		units.squad_sizes.append(float(s.get("size", 1.0)))
		units.squad_gear.append(PlusModels.gear_at(str(s.kind), int(s.get("level", 1))))
	_hall_color = colors.get(int(meta.get("trip", {}).get("owner", 0)), -1)
	_ship_colors.clear()
	for b: Dictionary in meta.buildings:
		if CoreShip.is_ship(b.kind):
			_ship_colors[int(b.tile)] = colors.get(int(b.owner), -1)
	_show_sailing()
	var standing := {}
	for b: Dictionary in meta.buildings:
		standing[int(b.tile)] = true
		_show_building(int(b.tile), b.kind, float(b.hp), _arms_of(int(b.tile), b.kind))
	_show_house_flags()
	_show_relic(str(meta.relic) == "shore", int(meta.relic_tile))
	_show_grail(str(meta.get("grail", {}).get("state", "")))
	for t: int in _buildings.keys():
		if not standing.has(t):
			_topple(t)


func _show_holes() -> void:
	var there := {}
	for pair: Array in meta.get("burrows", []):
		for t: Variant in pair:
			there["%d burrow" % int(t)] = true
	for pair: Array in meta.get("doors", []):
		for t: Variant in pair:
			there["%d magic_door" % int(t)] = true
	if not island.pools.is_empty():
		there["%d kraken_cage" % int(island.pools.cage)] = true
	if int(meta.get("flock", {}).get("meadow", -1)) >= 0:
		there["%d meadow_flag" % int(meta.flock.meadow)] = true
	for w: Dictionary in meta.get("works", []):
		there["%d keep_ruin" % int(w.tile)] = true
	for key: String in _holes.keys():
		if not there.has(key):
			_holes[key].queue_free()
			_holes.erase(key)
	for key: String in there:
		if not _holes.has(key):
			var t := int(key.get_slice(" ", 0))
			terrain.clear_tile(t)
			var node := MeshInstance3D.new()
			node.mesh = Models.get_mesh(key.get_slice(" ", 1))
			node.material_override = MeshKit.matte()
			node.position = terrain.tile_top(t)
			if key.ends_with("kraken_cage"):
				node.position.y = -0.1
			node.rotation.y = t * 0.9
			add_child(node)
			_holes[key] = node


func _squid_skin(color: int) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://view/units.gdshader")
	paint.set_shader_parameter("tint", Palette.player(color))
	return paint


## The team's own kraken looks out of the water, has a look round, and slips under again.
func _peek(at: Vector3, color: int, seconds := 2.6) -> void:
	var it := MeshInstance3D.new()
	it.mesh = Models.get_mesh("tame_kraken")
	it.material_override = _squid_skin(color)
	it.position = at - Vector3(0, 1.3, 0)
	it.scale = Vector3.ONE * 0.75
	it.rotation.y = atan2(-(island.size / 2.0 - at.z), island.size / 2.0 - at.x)
	add_child(it)
	effects.puff(at + Vector3(0, 0.1, 0), Palette.FOAM, 12, 0.16)
	var t := create_tween()
	t.tween_property(it, "position:y", 0.02, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(it, "rotation:y", it.rotation.y + 0.5, seconds * 0.35).set_trans(Tween.TRANS_SINE)
	t.tween_property(it, "rotation:y", it.rotation.y - 0.4, seconds * 0.4).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func() -> void: effects.puff(at + Vector3(0, 0.1, 0), Palette.FOAM, 8, 0.14))
	t.tween_property(it, "position:y", -1.5, 0.7).set_ease(Tween.EASE_IN)
	t.tween_callback(it.queue_free)


## Arms come up all round a boat, one after the other. It stops and struggles, breaks in two, and the arms pull the halves under.
## A ship that is only held still gets the arms and nothing more.
func _grab(e: Dictionary) -> void:
	var seconds := float(e.get("t", 5.0))
	var holds: bool = e.get("holds", false)
	var at := Vector3(e.x, 0.0, e.y)
	var big := 1.5 if holds else 1.0
	var mesh := "my_tentacle" if e.has("color") else "tentacle"
	var breaks := seconds * 0.58
	if e.has("color"):
		var middle := Vector3(island.size / 2.0, 0, island.size / 2.0)
		_peek(at + (at - middle).normalized() * 1.7, int(e.color), seconds * 0.8)
	for i in 6 if holds else 5:
		var a := i * TAU / (6 if holds else 5) + 0.4
		var foot := at + Vector3(cos(a), 0, sin(a)) * 0.95 * big
		var arm := MeshInstance3D.new()
		arm.mesh = Models.get_mesh(mesh)
		arm.material_override = _squid_skin(int(e.color)) if e.has("color") else MeshKit.matte()
		arm.scale = Vector3.ONE * big * 0.8
		arm.position = foot - Vector3(0, 2.6 * big, 0)
		arm.rotation.y = -a + PI  # it bends in over the boat
		add_child(arm)
		var up := create_tween()
		up.tween_interval(i * 0.22)
		up.tween_callback(func() -> void: effects.puff(foot + Vector3(0, 0.1, 0), Palette.FOAM, 8, 0.17))
		up.tween_property(arm, "position:y", -0.35, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var left := seconds - i * 0.22 - 0.55 - 1.3
		for n in 4:  # it squeezes and pulls
			up.tween_property(arm, "rotation:z", -0.32 if n % 2 == 0 else -0.05, left / 4.0).set_trans(Tween.TRANS_SINE)
		up.tween_property(arm, "position:y", -3.0 * big, 1.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		up.tween_callback(arm.queue_free)
	rig.shake(0.1)
	if not e.has("boat"):
		return
	var id := int(e.boat)
	if _boats.has(id):
		_boats[id].held = true
	get_tree().create_timer(breaks).timeout.connect(func() -> void:
		if not _boats.has(id):
			return
		var whole: Node3D = _boats[id].node
		whole.visible = false
		effects.words(at + Vector3(0, 0.7, 0), "CRACK!")
		effects.puff(at + Vector3(0, 0.3, 0), Palette.WOOD_DARK, 18, 0.18)
		effects.puff(at + Vector3(0, 0.1, 0), Palette.FOAM, 18, 0.24)
		rig.shake(0.18)
		for end: float in [1.0, -1.0]:
			var half := MeshInstance3D.new()
			half.mesh = Models.get_mesh("boat_bow" if end > 0 else "boat_stern")
			half.material_override = MeshKit.matte()
			half.rotation_order = EULER_ORDER_YXZ
			half.position = whole.position
			half.rotation.y = whole.rotation.y
			add_child(half)
			var way := Vector3(cos(-half.rotation.y), 0, sin(-half.rotation.y)) * end
			var down := create_tween().set_parallel()
			down.tween_property(half, "position", half.position + way * 0.45, 0.6).set_ease(Tween.EASE_OUT)
			down.tween_property(half, "rotation:z", end * 0.95, seconds - breaks - 0.2).set_ease(Tween.EASE_IN)
			down.tween_property(half, "position:y", -1.7, seconds - breaks - 0.5).set_delay(0.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			down.chain().tween_callback(half.queue_free))
	get_tree().create_timer(seconds).timeout.connect(func() -> void: effects.puff(at + Vector3(0, 0.1, 0), Palette.FOAM, 24, 0.24))


## A tentacle shoots up out of the water, bends over, and goes back down.
func reach_up(at: Vector3, big: float) -> void:
	for i in 3 if big > 1.1 else 1:
		var a := i * TAU / 3 + randf()
		var arm := MeshInstance3D.new()
		arm.mesh = Models.get_mesh("tentacle")
		arm.material_override = MeshKit.matte()
		arm.scale = Vector3.ONE * big
		arm.position = at + Vector3(cos(a), 0, sin(a)) * (0.7 * big if big > 1.1 else 0.0) - Vector3(0, 2.2 * big, 0)
		arm.rotation.y = -a + PI
		add_child(arm)
		var t := create_tween()
		t.tween_property(arm, "position:y", at.y, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(arm, "rotation:z", -0.6, 0.35)
		t.tween_property(arm, "position:y", at.y - 2.4 * big, 0.6).set_ease(Tween.EASE_IN)
		t.tween_callback(arm.queue_free)
	effects.puff(Vector3(at.x, maxf(0.1, at.y), at.z), Palette.FOAM, 20, 0.26)
	rig.shake(0.14)


## At home, in the water beside the boat.
func show_my_kraken(berth: Array, color: int, grown: int) -> void:
	if _my_kraken != null:
		_my_kraken.queue_free()
		_my_kraken = null
	if grown < 0 or berth.is_empty():
		return
	_my_kraken = MeshInstance3D.new()
	_my_kraken.mesh = Models.get_mesh("tame_kraken")
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://view/units.gdshader")
	paint.set_shader_parameter("tint", Palette.player(color))
	_my_kraken.material_override = paint
	var out := Vector3(CoreIsland.DX[berth[1]], 0, CoreIsland.DY[berth[1]])
	var side := Vector3(-out.z, 0, out.x)
	if side.x + side.z > 0:
		side = -side  # behind the boat, not under the buttons
	_my_kraken.position = Vector3(island.center_x(berth[0]), -0.12, island.center_y(berth[0])) + out * 3.1 + side * 3.0
	_my_kraken.rotation.y = atan2(out.z, -out.x)
	_my_kraken.scale = Vector3.ONE * (0.5 + grown * 0.13)
	add_child(_my_kraken)


func show_snapshot(state: Dictionary) -> void:
	_turn_goal = CoreShip.turned(GameData.all().rules, int(state.tick))
	if absf(_turn_goal - _turn) > 0.3:
		_turn = _turn_goal
	units.apply(state.units)
	var seen := {}
	for b: Dictionary in state.boats:
		seen[b.id] = true
		if not _boats.has(b.id):
			_boats[b.id] = _make_boat(b)
		_boats[b.id].goal = Vector2(b.x, b.y)
		_boats[b.id].crew.visible = b.count > 0
	for id: int in _boats.keys():
		if not seen.has(id) and not _boats[id].get("leaving", false):
			_boats[id].leaving = true
			var sink := create_tween()
			sink.tween_property(_boats[id].node, "position:y", -1.2, 1.5)
			sink.tween_callback(func() -> void:
				if _boats.has(id):
					_boats[id].node.queue_free()
					_boats.erase(id))


func show_events(list: Array) -> void:
	for e: Dictionary in list:
		match str(e.e):
			"shot":
				var from := Vector3(e.x, maxf(0.0, terrain.ground(e.x, e.y)) + float(e.h), e.y)
				var target := func() -> Vector3: return units.where(int(e.to))
				if e.has("boat"):
					target = func() -> Vector3: return _boats[int(e.to)].node.position + Vector3(0, 0.2, 0) if _boats.has(int(e.to)) else Vector3.INF
				if e.has("tile"):
					target = func() -> Vector3: return terrain.tile_top(int(e.tile)) + Vector3(0, 0.25, 0)
				var flight := maxf(0.05, float(e.t))
				var wait := _crew_shoots(island.tile_at(e.x, e.y), target.call()) if float(e.h) > 0.5 else 0.0
				if e.has("id"):  # a catapult
					units.act(int(e.id))
					wait = 0.12
				if wait > 0.0:  # the throw is seen first; the rock still lands on time
					var kind := str(e.k)
					get_tree().create_timer(wait).timeout.connect(func() -> void:
						effects.shot(kind, from + Vector3(0, 0.25, 0), target, maxf(0.12, flight - wait)))
					if kind in ["boulder", "comet"]:
						get_tree().create_timer(flight).timeout.connect(func() -> void: rig.shake(0.05))
				else:
					effects.shot(str(e.k), from, target, flight)
			"aim":
				var spot := Vector3(e.x, terrain.ground(e.x, e.y), e.y)
				effects.mark(spot, float(e.r), float(e.wait))
				if e.has("leap"):
					continue
				var ship := int(e.id)
				get_tree().create_timer(maxf(0.05, float(e.wait) - 1.5)).timeout.connect(func() -> void:
					var deck := units.where(ship)
					if deck == Vector3.INF:  # from over the hill
						var way := Vector3(spot.x - island.size / 2.0, 0, spot.z - island.size / 2.0).normalized()
						deck = spot - way * (island.size * 0.9) + Vector3(0, 1.0, 0)
					if deck != Vector3.INF:
						effects.shot("great_boulder", deck + Vector3(0, 0.9, 0), func() -> Vector3: return spot, 1.5)
						get_tree().create_timer(1.5).timeout.connect(func() -> void: rig.shake(0.14)))
			"shift", "swap", "fox":
				for at: Array in [[e.x, e.y]] + ([[e.x2, e.y2]] if e.has("x2") else []):
					effects.puff(Vector3(at[0], terrain.ground(at[0], at[1]) + 0.25, at[1]), Color("f4b8f0"), 18, 0.2)
			"fox_caught":
				effects.puff(Vector3(e.x, terrain.ground(e.x, e.y) + 0.3, e.y), Palette.GOLD, 26, 0.2)
				effects.words(Vector3(e.x, terrain.ground(e.x, e.y), e.y), "Got her!")
			"hop":
				for t: int in [int(e.tile), int(e.to)]:
					effects.puff(terrain.tile_top(t) + Vector3(0, 0.12, 0), Palette.PAPER, 2, 0.06)
			"burrow":
				for t: int in [int(e.tile), int(e.to)]:
					effects.puff(terrain.tile_top(t), Models.DIRT, 10, 0.14)
			"dust":
				effects.puff(Vector3(e.x, terrain.ground(e.x, e.y) + 0.2, e.y), Color("f4b8d8"), 22, 0.26)
				effects.words(Vector3(e.x, terrain.ground(e.x, e.y), e.y), "Zzz")
			"meadow":
				effects.puff(terrain.tile_top(int(e.tile)) + Vector3(0, 0.5, 0), Palette.WOOL, 20, 0.2)
				effects.words(terrain.tile_top(int(e.tile)) + Vector3(0, 0.9, 0), "Fresh grass!")
			"lamb":
				effects.puff(Vector3(e.x, terrain.ground(e.x, e.y) + 0.3, e.y), Palette.WOOL, 10, 0.12)
				effects.words(Vector3(e.x, terrain.ground(e.x, e.y) + 0.4, e.y), "A lamb!")
			"sheep_back":
				effects.words(Vector3(e.x, terrain.ground(e.x, e.y) + 0.3, e.y), "Saved!")
			"grumpy":
				effects.words(Vector3(e.x, terrain.ground(e.x, e.y) + 0.5, e.y), "Wrong sheep!")
			"unmasked":
				effects.puff(Vector3(e.x, terrain.ground(e.x, e.y) + 0.25, e.y), Palette.WOOL, 26, 0.24)
				effects.words(Vector3(e.x, terrain.ground(e.x, e.y) + 0.5, e.y), "A wolf!")
			"crumbled":
				effects.puff(Vector3(e.x, terrain.ground(e.x, e.y) + 0.3, e.y), Palette.STONE, 18, 0.22)
				rig.shake(0.05)
			"hushed":
				effects.words(terrain.tile_top(int(e.tile)) + Vector3(0, 0.9, 0), "Shhh!")
			"huffed":
				for i in 14:
					var way := i * TAU / 14
					effects.puff(Vector3(e.x + cos(way) * float(e.r) * 0.6, terrain.ground(e.x, e.y) + 0.35, e.y + sin(way) * float(e.r) * 0.6), Palette.FOAM, 5, 0.26)
				effects.words(Vector3(e.x, terrain.ground(e.x, e.y) + 1.6, e.y), "WHOOOSH!")
				rig.shake(0.2)
			"crystal_grows":
				effects.puff(terrain.tile_top(int(e.tile)) + Vector3(0, 1.0, 0), Palette.CRYSTAL, 34, 0.3)
				rig.shake(0.08)
			"bump":
				effects.puff(Vector3(e.x, terrain.ground(e.x, e.y) + 0.15, e.y), Palette.CHALK, 10, 0.14)
				rig.shake(0.06)
			"kraken_grab":
				_grab(e)
			"kraken_peek":
				_peek(Vector3(e.x, 0.0, e.y), int(e.color))
			"swam":
				effects.puff(Vector3(e.x, terrain.ground(e.x, e.y) + 0.3, e.y), Palette.FOAM, 26, 0.28)
				effects.words(Vector3(e.x, terrain.ground(e.x, e.y) + 0.8, e.y), "Splash!")
			"slam":
				reach_up(Vector3(e.x, terrain.ground(e.x, e.y) - 0.5, e.y), 1.0)
				rig.shake(0.12)
			"bubbles":
				for i in 5:
					get_tree().create_timer(i * 0.15).timeout.connect(func() -> void: effects.puff(Vector3(e.x, 0.1, e.y), Palette.FOAM, 5, 0.12))
			"pool", "kraken_caged":
				effects.puff(Vector3(e.x, 0.3, e.y), Palette.FOAM, 26, 0.3)
				rig.shake(0.2)
			"mended":
				effects.puff(terrain.tile_top(int(e.tile)) + Vector3(0, 0.4, 0), Palette.GOLD, 24, 0.25)
				effects.words(terrain.tile_top(int(e.tile)) + Vector3(0, 0.8, 0), "Good as new!")
			"climbed":
				effects.puff(terrain.tile_top(int(e.tile)) + Vector3(0, 0.6, 0), Palette.WOOD, 12, 0.15)
			"crops_grow":
				effects.puff(terrain.tile_top(int(e.tile)) + Vector3(0, 0.3, 0), Palette.LEAF_LIGHT, 20, 0.2)
			"grave":
				var hole := Vector3(e.x, terrain.ground(e.x, e.y), e.y)
				for i in int(float(e.wait) / 0.18):
					get_tree().create_timer(i * 0.18).timeout.connect(func() -> void:
						effects.puff(hole + Vector3(randf_range(-0.25, 0.25), 0.08, randf_range(-0.2, 0.2)), Models.DIRT, 2, 0.07))
			"risen", "digs":
				effects.puff(Vector3(e.x, terrain.ground(e.x, e.y) + 0.1, e.y), Models.DIRT, 12, 0.14)
			"held":
				effects.words(Vector3(e.x, terrain.ground(e.x, e.y), e.y), "Shut!")
			"roll":
				var start := Vector3(e.x - float(e.side) * 0.6, terrain.ground(e.x, e.y) + 0.3, e.y)
				var stop := Vector3(1.0 if float(e.side) < 0 else island.size - 1.0, 0.3 + terrain.ground(e.x, e.y), e.y)
				for i in 3:
					effects.shot("great_boulder", start + Vector3(0, 0.2, (i - 1) * 0.18), func() -> Vector3: return stop, 0.9 + i * 0.12)
				rig.shake(0.3)
			"spring":
				effects.puff(terrain.tile_top(int(e.tile)) + Vector3(0, 0.3, 0), Palette.PAPER, 12, 0.14)
				effects.words(terrain.tile_top(int(e.tile)), "Boing!")
			"crash":
				effects.puff(Vector3(e.x, terrain.ground(e.x, e.y) + 0.2, e.y), Palette.WOOD, 14, 0.15)
				rig.shake(0.08)
			"bell":
				effects.puff(Vector3(e.x, terrain.ground(e.x, e.y) + 0.9, e.y), Palette.GOLD, 12, 0.16)
				effects.words(Vector3(e.x, terrain.ground(e.x, e.y) + 0.8, e.y), "Bong!")
			"stomp":
				effects.puff(Vector3(e.x, terrain.ground(e.x, e.y) + 0.05, e.y), Palette.CHALK, 24, 0.28)
				rig.shake(0.24)
			"giant":
				effects.puff(Vector3(e.x, 0.1, e.y), Palette.FOAM, 24, 0.3)
				rig.shake(0.25)
			"giant_calm":
				effects.puff(Vector3(e.x, terrain.ground(e.x, e.y) + 0.2, e.y), Palette.CHALK, 24, 0.3)
				rig.shake(0.3)
			"giant_helps":
				effects.puff(Vector3(e.x, terrain.ground(e.x, e.y) + 0.4, e.y), Palette.LEAF_LIGHT, 26, 0.3)
				rig.shake(0.3)
			"ambush":
				effects.puff(terrain.tile_top(int(e.tile)) + Vector3(0, 0.3, 0), Palette.INK, 22, 0.26)
				rig.shake(0.12)
			"freed":
				effects.puff(Vector3(e.x, terrain.ground(e.x, e.y) + 0.5, e.y), Palette.GOLD, 24, 0.24)
				effects.words(Vector3(e.x, terrain.ground(e.x, e.y), e.y), "Free!")
			"aboard", "ship_grows":
				effects.puff(terrain.tile_top(int(e.tile)) + Vector3(0, 0.6, 0), Palette.GOLD, 22, 0.24)
			"hammer":
				units.act(int(e.id))
				effects.puff(terrain.tile_top(int(e.tile)) + Vector3(randf_range(-0.3, 0.3), 0.35, randf_range(-0.3, 0.3)), Palette.THATCH, 2, 0.05)
			"alight":
				effects.puff(terrain.tile_top(int(e.tile)) + Vector3(0, 0.4, 0), Palette.EMBER, 12, 0.18)
			"ashore":
				effects.puff(terrain.tile_top(int(e.tile)), Palette.FOAM, 16, 0.22)
				rig.shake(0.1)
			"ship":  # step back, so nobody has to look for it
				rig.distance = maxf(rig.distance, 33.0)
			"lucky":
				effects.puff(terrain.tile_top(int(e.tile)) + Vector3(0, 0.5, 0), Palette.GOLD, 24, 0.25)
				effects.words(terrain.tile_top(int(e.tile)), "Lucky!")
			"burning":
				effects.burning(Vector3(e.x, terrain.ground(e.x, e.y), e.y), float(e.r), float(e.t))
			"block":
				effects.puff(units.where(int(e.to)) + Vector3(0, 0.25, 0), Palette.STEEL, 3, 0.05)
			"upgraded":
				effects.puff(terrain.tile_top(int(e.tile)) + Vector3(0, 0.5, 0), Palette.GOLD, 14, 0.17)
			"geared", "found":
				effects.puff(terrain.tile_top(int(e.tile)) + Vector3(0, 0.2, 0), Palette.GOLD, 10, 0.14)
			"relic":
				effects.puff(terrain.tile_top(int(e.tile)), Palette.FOAM, 9, 0.17)
			"beam":
				if _buildings.has(int(e.tile)):
					var to := int(e.to)
					effects.beam(_beam_start(int(e.tile), int(e.n)), func() -> Vector3: return units.where(to), float(e.t))
			"swing":
				units.act(int(e.id))
				var at := units.where(int(e.at))
				if at != Vector3.INF:
					effects.puff(at + Vector3(0, 0.22, 0), Palette.PAPER, 2, 0.045)
			"boom":
				effects.boom(Vector3(e.x, terrain.ground(e.x, e.y), e.y))
				rig.shake(0.12)
			"level":
				var up := Vector3(e.x, terrain.ground(e.x, e.y), e.y)
				effects.puff(up + Vector3(0, 0.3, 0), Palette.GOLD, 10, 0.12)
				effects.words(up, "New gear!" if float(e.n) in GameData.all().rules.gear_levels.map(func(n: Variant) -> float: return float(n)) else "Level %d!" % int(e.n))
				if float(e.n) in GameData.all().rules.gear_levels.map(func(n: Variant) -> float: return float(n)):
					effects.puff(up + Vector3(0, 0.35, 0), Palette.STEEL, 16, 0.14)
			"loot":
				effects.gain(Vector3(e.x, terrain.ground(e.x, e.y), e.y), int(e.pay))
			"built":
				effects.puff(terrain.tile_top(int(e.tile)), Palette.CHALK, 9, 0.17)
			"foom":
				var spot := Vector3(e.x, terrain.ground(e.x, e.y), e.y)
				effects.foom(units.where(int(e.id)) + Vector3(0, 0.2, 0), spot, float(e.r), float(e.t))
				if float(e.r) > 1.0:
					rig.shake(0.2)
			"glow":
				var path := PackedVector3Array()
				var a := Vector2(e.x, e.y)
				var b := Vector2(e.x2, e.y2)
				for i in 8:
					var p := a.lerp(b, i / 7.0)
					if island.level[clampi(island.tile_at(p.x, p.y), 0, island.level.size() - 1)] > 0:
						path.append(Vector3(p.x, terrain.ground(p.x, p.y), p.y))
				effects.strip(path, float(e.r), float(e.wait), float(e.t))
				var way := (b - a).normalized()
				get_tree().create_timer(float(e.wait)).timeout.connect(func() -> void:
					rig.shake(0.2)
					effects.breath(func() -> Array:
						for look: UnitsView.Look in units.looks.values():
							if look.kind == units._mother and not look.down:
								var mouth := look.at + Vector3(cos(look.facing) * 1.75, 0.45, sin(look.facing) * 1.75)
								var spot := look.at + Vector3(cos(look.facing) * 2.3, 0, sin(look.facing) * 2.3)
								return [mouth, Vector3(spot.x, terrain.ground(spot.x, spot.z), spot.z)]
						return [], a.distance_to(b) / 4.2))
			"roar":
				rig.shake(0.22)
			"mother_lands":
				effects.puff(Vector3(e.x, terrain.ground(e.x, e.y) + 0.2, e.y), Palette.CHALK, 22, 0.3)
				rig.shake(0.25)
			"calmed":
				effects.puff(Vector3(e.x, terrain.ground(e.x, e.y) + 1.6, e.y), Palette.GOLD, 26, 0.3)
			"died":
				units.fall(int(e.id))
			"gone":
				units.forget(int(e.id))
			"net":
				var net_from := Vector3(e.x, terrain.ground(e.x, e.y) + 0.5, e.y)
				var net_to := Vector3(e.x2, terrain.ground(e.x2, e.y2), e.y2)
				effects.shot("rock", net_from, func() -> Vector3: return net_to, 0.35)
				effects.puff(net_to + Vector3(0, 0.3, 0), Palette.PAPER, 10, 0.12)
			"unnet":
				effects.puff(Vector3(e.x, terrain.ground(e.x, e.y) + 0.3, e.y), Palette.PAPER, 12, 0.13)
				effects.words(Vector3(e.x, terrain.ground(e.x, e.y), e.y), "Free!")
			"egg_taken":
				effects.puff(terrain.tile_top(int(e.tile)) + Vector3(0, 0.3, 0), Palette.THATCH, 6, 0.1)
			"egg_back":
				effects.puff(terrain.tile_top(int(e.tile)) + Vector3(0, 0.3, 0), Palette.GOLD, 10, 0.12)
				effects.words(terrain.tile_top(int(e.tile)), "Saved!")
			"downed":
				effects.puff(Vector3(e.x, terrain.ground(e.x, e.y) + 0.5, e.y), Palette.INK, 14, 0.24)
				rig.shake(0.15)
			"boat_hit":
				effects.puff(Vector3(e.x, 0.25, e.y), Palette.WOOD_DARK, 5, 0.1)
			"boat_sunk":
				effects.puff(Vector3(e.x, 0.3, e.y), Palette.WOOD_DARK, 16, 0.2)
				effects.puff(Vector3(e.x, 0.1, e.y), Palette.FOAM, 22, 0.28)
				effects.words(Vector3(e.x, 0.3, e.y), "Sunk!")
				rig.shake(0.1)
			"cast_off":
				effects.puff(terrain.tile_top(int(e.tile)), Palette.FOAM, 16, 0.22)
			"fort_taken":
				effects.puff(terrain.tile_top(int(e.tile)) + Vector3(0, 0.7, 0), Palette.GOLD, 30, 0.28)
				effects.words(terrain.tile_top(int(e.tile)), "Ours!")
				rig.shake(0.12)
			"wood_grows":
				effects.puff(terrain.tile_top(int(e.tile)) + Vector3(0, 0.5, 0), Palette.THATCH, 22, 0.2)
			"sally":
				effects.puff(terrain.tile_top(int(e.tile)) + Vector3(0, 0.2, 0), Palette.CHALK, 14, 0.18)
			"ram_hit":
				units.act(int(e.id))
				_shudder(int(e.tile), 0.07)
				effects.puff(terrain.tile_top(int(e.tile)) + Vector3(0, 0.35, 0.4), Palette.WOOD, 9, 0.13)
				effects.words(terrain.tile_top(int(e.tile)) + Vector3(0, 0.9, 0), "BOOM!")
				rig.shake(0.09)
			"kings_stone":
				var there := terrain.tile_top(int(e.tile)) + Vector3(0, 0.6, 0)
				effects.shot("great_boulder", Vector3(there.x, 1.2, island.size + 2.0), func() -> Vector3: return there, 1.4)
				get_tree().create_timer(1.4).timeout.connect(func() -> void:
					_shudder(int(e.tile), 0.1)
					rig.shake(0.15))
			"gate_down":
				effects.puff(terrain.tile_top(int(e.tile)) + Vector3(0, 0.5, 0), Palette.WOOD, 34, 0.26)
				effects.puff(terrain.tile_top(int(e.tile)) + Vector3(0, 0.3, 0), Palette.STONE_DARK, 24, 0.3)
				effects.words(terrain.tile_top(int(e.tile)) + Vector3(0, 1.1, 0), "CRASH!")
				rig.shake(0.25)
			"tower_taken":
				effects.puff(terrain.tile_top(int(e.tile)) + Vector3(0, 1.1, 0), Palette.GOLD, 30, 0.28)
				effects.words(terrain.tile_top(int(e.tile)) + Vector3(0, 1.0, 0), "Ours!")
				rig.shake(0.08)
			"grail":
				_shine(terrain.tile_top(int(e.tile)))
			"grail_loose", "grail_taken":
				rig.shake(0.04)
			"grail_given":
				var king := Vector3(e.x, terrain.ground(e.x, e.y), e.y)
				_shine(king)
				effects.fireworks(king, 8)
			"kneels":
				effects.words(Vector3(e.x, terrain.ground(e.x, e.y) + 0.5, e.y), "Help the king!")
			"rises":
				effects.puff(Vector3(e.x, terrain.ground(e.x, e.y) + 0.4, e.y), Palette.GOLD, 16, 0.16)
				effects.words(Vector3(e.x, terrain.ground(e.x, e.y) + 0.5, e.y), "Up again!")
			"lance":
				var lane := PackedVector3Array()
				for i in 14:
					var p := Vector2(e.x, e.y).lerp(Vector2(e.x2, e.y2), i / 13.0)
					lane.append(Vector3(p.x, terrain.ground(p.x, p.y), p.y))
				effects.lane(lane, float(e.r), float(e.wait))
			"winded":
				effects.words(Vector3(e.x, terrain.ground(e.x, e.y) + 1.2, e.y), "Puff, puff...")
			"charge":
				effects.puff(Vector3(e.x, terrain.ground(e.x, e.y) + 0.1, e.y), Palette.CHALK, 14, 0.18)
				if e.get("lead", false):
					effects.words(Vector3(e.x, terrain.ground(e.x, e.y) + 0.5, e.y), "Charge!")
			"timber":
				_fell_tree(int(e.tile), int(e.dir), float(e.t))
			"sunk":
				effects.puff(Vector3(e.x, 0.2, e.y), Palette.WOOD_DARK, 10, 0.2)
				effects.puff(Vector3(e.x, 0.1, e.y), Palette.FOAM, 10, 0.2)
			"hatched":
				effects.puff(terrain.tile_top(int(e.tile)) + Vector3(0, 1.0, 0), Palette.EMBER, 16, 0.22)
			"sold":
				effects.puff(terrain.tile_top(int(e.tile)) + Vector3(0, 0.3, 0), Palette.GOLD, 12, 0.15)
			"claimed":
				effects.puff(terrain.tile_top(int(e.tile)) + Vector3(0, 0.9, 0), Palette.GOLD, 10, 0.13)
			"repaired":
				effects.puff(terrain.tile_top(int(e.tile)) + Vector3(0, 0.4, 0), Palette.CHALK, 8, 0.12)
			"sheltered":
				units.forget(int(e.id))
				effects.puff(terrain.tile_top(int(e.tile)) + Vector3(0, 0.5, 0), Palette.GOLD, 8, 0.12)
			"won":
				effects.fireworks(rig.position, island.size)
			"recruit":
				effects.puff(terrain.tile_top(int(e.tile)), Palette.PAPER, 8, 0.15)
			"knock":
				var top := terrain.tile_top(int(e.tile))
				effects.puff(top + Vector3(randf_range(-0.3, 0.3), 0.2, randf_range(-0.3, 0.3)), Palette.THATCH, 1, 0.06)
			"fell":
				effects.puff(terrain.tile_top(int(e.tile)) + Vector3(0, 0.3, 0), Palette.STONE_DARK, 14, 0.25)
				rig.shake(0.15)
			"landed":
				effects.puff(Vector3(e.x, 0.05, e.y), Palette.FOAM, 7, 0.14)
			"sheep":
				effects.puff(Vector3(e.x, terrain.ground(e.x, e.y) + 0.1, e.y), Palette.WOOL, 5, 0.1)


# ---------------------------------------------------------------- buildings and boats

## Which neighbours a wall reaches out to, as bits. Walls join walls and gatehouses at the same height or a step away.
func _arms_of(t: int, kind: String) -> int:
	var all: Dictionary = GameData.all().buildings
	var walled: bool = Models.WALLED.has(kind)
	if all[kind].family != "wall" and not walled:
		return -1
	var arms := 0
	for dir in 4:
		var beside := island.step_tile(t, dir)
		for b: Dictionary in meta.buildings:
			if int(b.tile) == beside and (all[b.kind].family == "wall" or (Models.WALLED.has(b.kind) and not walled)) and island.level[beside] == island.level[t]:
				arms |= 1 << dir
	if walled:
		return arms
	for dir in 4:  # walls that only touch at a corner still join up, unless a wall already turns that corner
		var corner := island.diagonal(t, dir)
		if corner < 0 or arms & (1 << dir) or arms & (1 << (dir + 1) % 4):
			continue
		for b: Dictionary in meta.buildings:
			if int(b.tile) == corner and all[b.kind].family == "wall" and not all[b.kind].get("gate", false):
				arms |= 16 << dir
	if all[kind].get("gate", false):
		return _gate_arms(t)
	if arms == 0:
		return 5
	if arms in [1, 4]:
		return 5
	return 10 if arms in [2, 8] else arms


## Turns a gatehouse so its opening leads somewhere: people must be able to walk in one side and out the other, and its shoulders
## should meet walls, buildings or cliffs. Returns 5 (shoulders along x), 10 (along y), or two
## neighbouring sides (3, 6, 12 or 9) where walls meet at a corner: then it stands diagonally.
func _gate_arms(t: int) -> int:
	var built := {}
	for b: Dictionary in meta.buildings:
		built[int(b.tile)] = GameData.all().buildings[b.kind]
	var leaning := 0
	var score := [0.0, 0.0]  # for an opening along x, along y
	for dir in 4:
		var beside := island.step_tile(t, dir)
		var solid: bool = built.has(beside) and not built[beside].get("gate", false)
		var walkable := island.can_step(t, dir) and not solid
		score[dir % 2] += 3.0 if walkable else 0.0
		if solid:
			leaning |= 1 << dir
		if solid:  # something for a shoulder to lean on, best of all a wall
			score[1 - dir % 2] += 2.0 if built[beside].family == "wall" else 1.0
		elif not walkable:
			score[1 - dir % 2] += 0.5
	for dir in 4:
		if leaning == (1 << dir | 1 << (dir + 1) % 4) and island.diagonal(t, dir) >= 0 and not built.has(island.diagonal(t, dir)):
			return leaning
	return 10 if score[0] > score[1] else 5


func _show_building(t: int, kind: String, hp: float, arms := -1) -> void:
	var rejoined: bool = _buildings.has(t) and _buildings[t].kind == kind and _buildings[t].arms != arms
	if _buildings.has(t) and Models.FLAGS.has(kind) and _buildings[t].dye != _dye_of(t):
		rejoined = true
	if _buildings.has(t) and (_buildings[t].kind != kind or rejoined):  # upgraded or rejoined: swap the old one out
		_buildings[t].node.queue_free()
		_buildings.erase(t)
	if not _buildings.has(t):
		terrain.clear_tile(t)
		var node := make_building(kind, arms, _dye_of(t))
		node.position = terrain.tile_top(t)
		# Turn each one a little differently, by quarter turns, so rows of houses look lived in.
		if GameData.all().buildings[kind].family == "garden":  # garden things look down their row
			node.rotation.y = 0.0 if t % island.size > island.size / 2 else PI
		elif kind in ["giant_hill", "old_hall"] or kind in GrailModels.KINDS and not kind.begins_with("ram_frame") and kind != "king_tent":
			node.rotation.y = 0.0
		elif arms <= 0 and not kind in Models.FLAGS:  # a hall always shows its gate
			node.rotation.y = (t * 7 % 4) * PI / 2.0 + (t * 13 % 7 - 3) * 0.04
		if CoreShip.is_ship(kind):
			_lay_ship(node, t, 0.0)
		elif kind == "giant_tree":  # it leans to where it will fall
			node.rotation.y = _falls_to(t)
		elif kind.begins_with("ship_frame") or kind.begins_with("great_ship"):  # half on the sand, half in the water, her stern to the sea
			for l: Array in island.landings:
				if l[0] == t:
					var out := Vector3(CoreIsland.DX[l[1]], 0, CoreIsland.DY[l[1]])
					node.rotation.y = atan2(out.z, -out.x)
					node.position += out * (0.25 if kind.begins_with("ship") else 0.7)
					break
		add_child(node)
		var bar := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.7, 0.1)
		bar.mesh = q
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://view/bar.gdshader")
		bar.material_override = mat
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bar.position = terrain.tile_top(t) + Vector3(0, building_height(kind) + 0.18, 0)
		add_child(bar)
		node.tree_exiting.connect(bar.queue_free)
		node.scale = Vector3.ONE * (0.9 if rejoined else 1.0 if CoreShip.is_ship(kind) else 0.01)  # a ship has just glided in
		var pop := create_tween()
		pop.tween_property(node, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_buildings[t] = {"node": node, "kind": kind, "arm": node.get_node_or_null("Arm"), "aim": node.rotation.y, "fling": 9.0, "arms": arms, "dye": _dye_of(t), "door": node.get_node_or_null("Door"), "bar": bar, "gems": node.get_node("Gems").get_children(), "crew": node.get_node("Crew").get_children(), "flags": node.get_node("Flags").get_children(), "act": 1.0, "next": 0, "busy": {}, "hp": hp}
	var b: Dictionary = _buildings[t]
	b.hp = hp
	if GameData.all().buildings[kind].has("eggs"):  # a stolen egg is really gone from the nest
		for i in b.crew.size():
			b.crew[i].visible = i < roundi(hp * b.crew.size())
	b.bar.visible = hp < 0.995
	b.bar.material_override.set_shader_parameter("fill", hp)
	b.bar.material_override.set_shader_parameter("tone", Palette.LEAF_LIGHT if hp > 0.5 else (Palette.GOLD if hp > 0.25 else Palette.PLAYERS[0]))


func _dye_of(t: int) -> int:
	return _ship_colors.get(t, _hall_color)


## Ships at sea and ships on their way in. "left": the beach one has just sailed from.
func _show_sailing() -> void:
	var out := {}
	for p: Dictionary in meta.players:
		if str(p.get("ship", "")) in ["sailing", "landing"]:
			out[int(p.id)] = p
	for id: int in _sailing.keys():
		if not out.has(id) or _sailing[id].color != int(out[id].color):
			_sailing[id].node.queue_free()
			_sailing.erase(id)
	for id: int in out:
		var p: Dictionary = out[id]
		if not _sailing.has(id):
			var kind := CoreShip.kind_of(int(p.perks.ship.get("size", 1)))
			var node := make_building(kind, -1, int(p.color))
			add_child(node)
			_sailing[id] = {"node": node, "color": int(p.color), "flags": node.get_node("Flags").get_children(), "mode": "sea", "t": 1.0, "from": Transform3D.IDENTITY, "left": -1, "berth": -1, "course": float(p.course)}
			for t: int in _buildings:  # she lay here a moment ago: off she goes, stern first
				if CoreShip.is_ship(_buildings[t].kind) and _ship_tiles.get(id, -1) == t and p.ship == "sailing":
					_sailing[id].left = t
					_sailing[id].t = 0.0
					_sailing[id].from = Transform3D(Basis.from_euler(Vector3(0, _buildings[t].node.rotation.y, 0)), _buildings[t].node.position)
					node.transform = _sailing[id].from
		var s: Dictionary = _sailing[id]
		s.course = float(p.course)
		if str(p.ship) == "landing" and s.mode == "sea":
			s.mode = "in"
			s.t = 0.0
			s.berth = int(p.berth)
			s.from = s.node.transform if s.node.position != Vector3.ZERO else _sea_pose(s.course)
		elif str(p.ship) == "sailing" and s.mode == "in":  # no room after all
			s.mode = "sea"
			s.t = 0.0
			s.from = s.node.transform
	_ship_tiles.clear()
	for b: Dictionary in meta.buildings:
		if CoreShip.is_ship(b.kind):
			_ship_tiles[int(b.owner)] = int(b.tile)


func _sea_pose(course: float) -> Transform3D:
	var a := course + _turn
	var at := CoreShip.spot(island, _lane, a)
	var next := CoreShip.spot(island, _lane, a + 0.06)
	return Transform3D(Basis.from_euler(Vector3(0, atan2(-(next[1] - at[1]), next[0] - at[0]), 0)), Vector3(at[0], 0.04, at[1]))


## The ghost of my ship. berth: the beach she would lie on, or -1: then she floats at spot. spot INF puts her away.
func show_ghost(berth: int, spot: Vector2, color: int, kind := "landed_ship") -> void:
	if spot == Vector2.INF:
		if _ghost != null:
			_ghost.queue_free()
			_ghost = null
		return
	if _ghost == null:
		_ghost = make_building(kind, -1, color)
		var glass := StandardMaterial3D.new()
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ghost.set_meta("glass", glass)
		for part: Node in _ghost.find_children("*", "GeometryInstance3D", true, false):
			part.material_override = glass
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_ghost)
	_ghost.get_meta("glass").albedo_color = Color(Palette.GOLD, 0.62) if berth >= 0 else Color(1, 1, 1, 0.38)
	if berth >= 0:
		_lay_ship(_ghost, berth, 0.0)
	else:
		_ghost.position = Vector3(spot.x, 0.1, spot.y)


## Half on the sand and half in the water, her stern to the sea.
func _lay_ship(node: Node3D, t: int, _turned: float) -> void:
	node.transform = _berth_pose(t)


func _berth_pose(t: int) -> Transform3D:
	for l: Array in island.landings:
		if l[0] == t:
			var out := Vector3(CoreIsland.DX[l[1]], 0, CoreIsland.DY[l[1]])
			return Transform3D(Basis.from_euler(Vector3(0, atan2(out.z, -out.x), 0)), terrain.tile_top(t) + out * 0.85 - Vector3(0, 0.1, 0))
	return Transform3D(Basis.IDENTITY, terrain.tile_top(t))


## Where a point on the screen meets the sea, land or no land.
func flat_spot(at: Vector2) -> Vector2:
	var from := rig.camera.project_ray_origin(at)
	var way := rig.camera.project_ray_normal(at)
	var p := from + way * ((from.y - 0.25) / maxf(0.05, -way.y))
	return Vector2(p.x, p.z)


## At sea they follow the way round. Coming in they swing round to face the beach, glide, and ride up on the sand. Setting off they
## back out, turn, and pick up speed.
func _sail_on(now: float) -> void:
	if _sailing.is_empty():
		return
	var delta := get_process_delta_time()
	var still: bool = meta.get("paused", false)
	if not still:
		_turn += delta * float(GameData.all().rules.ship_turns)
	_turn = lerpf(_turn, _turn_goal, minf(1.0, delta * 1.5))
	_wake -= delta
	var foam := _wake <= 0.0 and not still
	if foam:
		_wake = 0.16
	var n := 0
	for id: int in _sailing:
		var s: Dictionary = _sailing[id]
		var node: Node3D = s.node
		n += 1
		var speed := 1.0
		if s.mode == "in":
			s.t = minf(1.0, s.t + (0.0 if still else delta / float(GameData.all().rules.ship_glides)))
			var beach := _berth_pose(s.berth)
			var way := beach.basis.x  # the way her bow points when she lies there
			var k: float = 1.0 - pow(1.0 - s.t, 1.7)
			var bend := beach.origin - way * 3.4
			bend.y = 0.04
			node.position = s.from.origin.lerp(bend, k).lerp(bend.lerp(beach.origin, k), k)
			node.basis = Basis(s.from.basis.get_rotation_quaternion().slerp(beach.basis.get_rotation_quaternion(), smoothstep(0.0, 0.7, s.t)))
			node.rotate_object_local(Vector3.FORWARD, -0.10 * sin(PI * smoothstep(0.7, 1.0, s.t)))  # her bow lifts as she runs up the sand
			speed = 1.0 - s.t * 0.7
		else:
			var pose := _sea_pose(s.course)
			if s.t < 1.0:
				s.t = minf(1.0, s.t + (0.0 if still else delta / 3.2))
				var k: float = smoothstep(0.0, 1.0, s.t)
				var back: Vector3 = s.from.origin - s.from.basis.x * 2.2
				back.y = 0.04
				pose = Transform3D(Basis(s.from.basis.get_rotation_quaternion().slerp(pose.basis.get_rotation_quaternion(), smoothstep(0.25, 1.0, s.t))), s.from.origin.lerp(back, k).lerp(pose.origin, k))
				if s.t > 0.3:
					s.left = -1
			node.transform = pose
			node.position.y += sin(now * 1.7 + n) * 0.04
			node.rotate_object_local(Vector3.RIGHT, sin(now * 1.3 + n) * 0.055)
			node.rotate_object_local(Vector3.FORWARD, sin(now * 1.1 + n * 2.0) * 0.03)
		if foam:
			var stern: Vector3 = node.position - node.basis.x * 0.95
			effects.puff(Vector3(stern.x, 0.12, stern.z), Palette.FOAM, 2, 0.16 if speed > 0.5 else 0.12)
			if s.t > 0.75 and s.mode == "in":
				var bow: Vector3 = node.position + node.basis.x * 0.9
				effects.puff(Vector3(bow.x, 0.08, bow.z), Palette.FOAM, 4, 0.14)
		for flag: Node3D in s.flags:
			flag.rotation.y = rig.yaw - node.rotation.y + sin(now * 2.4) * 0.18


## TIMBER! The stump stays behind, the rest comes down along its lane.
func _fell_tree(t: int, dir: int, seconds: float) -> void:
	var node := Node3D.new()
	node.position = terrain.tile_top(t) + Vector3(0, 0.2, 0)
	node.rotation.y = _falls_to(t, dir)
	var tree := MeshInstance3D.new()
	tree.mesh = Models.get_mesh("felled_tree")
	tree.material_override = MeshKit.matte()
	node.add_child(tree)
	add_child(node)
	effects.words(terrain.tile_top(t) + Vector3(0, 0.6, 0), "TIMBER!")
	var way := Vector3(CoreIsland.DX[dir], 0, CoreIsland.DY[dir])
	var fall := create_tween()
	fall.tween_property(tree, "rotation:z", -PI / 2.0, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_callback(func() -> void:
		rig.shake(0.2)
		for i in 5:
			effects.puff(terrain.tile_top(t) + way * (0.6 + i * 0.6) + Vector3(0, 0.1, 0), Palette.THATCH if i % 2 else Palette.LEAF, 8, 0.18))
	fall.tween_property(tree, "rotation:z", -PI / 2.0 + 0.07, 0.09)
	fall.tween_property(tree, "rotation:z", -PI / 2.0, 0.1)
	fall.tween_interval(1.6)
	fall.tween_property(node, "position:y", node.position.y - 0.8, 0.8)
	fall.tween_callback(node.queue_free)


func _falls_to(t: int, dir := -1) -> float:
	for spot: Array in meta.get("timber", []):
		if int(spot[0]) == t:
			dir = int(spot[1])
	return atan2(-CoreIsland.DY[maxi(0, dir)], CoreIsland.DX[maxi(0, dir)])


## How tall a building stands, floating stones included.
static func building_height(kind: String) -> float:
	var top := Models.get_mesh(kind).get_aabb().end.y
	if Models.ARMS.has(kind):
		top += 0.15
	for c: Array in Models.crew(kind, 5):
		top = maxf(top, c[1].y + 0.46)
	for g: Array in Models.GEMS.get(kind, []):
		top = maxf(top, g[0].y + 0.28 * g[1])
	return top


## The next one of a building's crew turns to the target and swings. Returns how long until the shot leaves.
func _crew_shoots(t: int, target: Vector3) -> float:
	if _buildings.has(t) and _buildings[t].arm != null and target.x != INF:  # a trebuchet turns, then lets go
		var way: Vector3 = target - _buildings[t].node.global_position
		_buildings[t].aim = atan2(-way.z, way.x)
		_buildings[t].fling = 0.0
		return 0.42
	if not _buildings.has(t) or _buildings[t].crew.is_empty() or target.x == INF:
		return 0.0
	var b: Dictionary = _buildings[t]
	if b.act > 0.12:  # a new volley; shots of the same volley share it
		b.busy = {}
	b.next = (int(b.next) + 1) % b.crew.size()
	b.busy[b.next] = true
	var who: Node3D = b.crew[b.next]
	var way := target - who.global_position
	who.global_rotation.y = atan2(-way.z, way.x)
	b.act = 0.0
	return 0.26 if b.kind in ["tower", "tower+"] else 0.0


func _beam_start(t: int, n: int) -> Vector3:
	var gems: Array = _buildings[t].gems
	return gems[n % gems.size()].global_position if not gems.is_empty() else _buildings[t].node.global_position + Vector3.UP


static func _flag(color: int) -> MeshInstance3D:
	var k := MeshKit.new()
	k.cone(0.022, 0.018, 0.75, Vector3(0, 0.37, 0), Palette.WOOD_DARK, 6)
	k.ball(0.04, Vector3(0, 0.76, 0), Palette.GOLD)
	k.box(Vector3(0.36, 0.24, 0.016), Vector3(0.19, 0.6, 0), Palette.player(color))
	k.box(Vector3(0.36, 0.04, 0.02), Vector3(0.19, 0.6, 0), Palette.PAPER)
	var flag := MeshInstance3D.new()
	flag.mesh = k.build()
	flag.material_override = MeshKit.matte()
	return flag


## My own boat, pulled up at the beach of my island. berth: [tile, direction out to sea], or [] for none.
## ship: 0 for the rowboat, else the size of the ship.
func show_my_boat(berth: Array, color: int, egg := false, ship := 0) -> void:
	if _my_boat != null:
		_my_boat.queue_free()
		_my_boat = null
	if berth.is_empty():
		return
	_my_boat = Node3D.new()
	if ship > 0:
		_my_boat.add_child(make_building(CoreShip.kind_of(ship), -1, color))
	var hull := MeshInstance3D.new()
	hull.visible = ship == 0
	hull.mesh = Models.get_mesh("my_boat")
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://view/units.gdshader")
	paint.set_shader_parameter("tint", Palette.player(color))
	hull.material_override = paint
	_my_boat.add_child(hull)
	if egg:  # brought home from the crags, waiting for a nest
		var cargo := MeshInstance3D.new()
		cargo.mesh = Models.get_mesh("egg:0")
		cargo.material_override = MeshKit.matte()
		cargo.position = Vector3(0.1, 0.2, 0)
		cargo.scale = Vector3.ONE * 2.6
		_my_boat.add_child(cargo)
	var out := Vector3(CoreIsland.DX[berth[1]], 0, CoreIsland.DY[berth[1]])
	_my_boat.position = Vector3(island.center_x(berth[0]), 0.06, island.center_y(berth[0])) + out * (1.25 if ship == 0 else 1.4 + ship * 0.2)
	_my_boat.rotation.y = atan2(out.z, -out.x) + 0.18
	add_child(_my_boat)


## On the home island: what friends built flies their color. list: CoreCampaign's buildings.
func show_gifts(list: Array) -> void:
	for g: Node in _gifts:
		g.queue_free()
	_gifts.clear()
	for b: Dictionary in list:
		if str(b.get("by", "")) != "" and int(b.get("color", -1)) >= 0:
			var flag := _flag(int(b.color))
			flag.scale = Vector3.ONE * 0.75
			flag.position = terrain.tile_top(int(b.tile)) + Vector3(0.3, 0, 0.3)
			add_child(flag)
			_gifts.append(flag)


## A banner in its owner's color on every claimed house.
func _show_house_flags() -> void:
	var wanted := {}
	var on_house := {}
	for p: Dictionary in meta.players:
		var t := int(p.house)
		if t < 0 or not _buildings.has(t):
			continue
		var place: int = on_house.get(t, 0)
		on_house[t] = place + 1
		var key := "%d %d %d %s" % [t, int(p.color), place, _buildings[t].kind]
		wanted[key] = true
		if _house_flags.has(key):
			continue
		var flag := _flag(int(p.color))
		flag.position = terrain.tile_top(t) + Vector3([0.0, -0.24, 0.24, -0.24, 0.24, 0.0][place % 6], building_height(_buildings[t].kind) - 0.12, [0.0, 0.16, 0.16, -0.16, -0.16, -0.22][place % 6])
		add_child(flag)
		_house_flags[key] = flag
	for key: String in _house_flags.keys():
		if not wanted.has(key):
			_house_flags[key].queue_free()
			_house_flags.erase(key)


func _show_relic(on: bool, t: int) -> void:
	if on and _relic == null:
		_relic = Node3D.new()
		var heart := MeshInstance3D.new()
		heart.name = "Heart"
		heart.mesh = Models.crystal()
		heart.material_override = MeshKit.glow(Palette.GOLD)
		heart.scale = Vector3.ONE * 1.3
		heart.position.y = 0.5
		_relic.add_child(heart)
		var pillar := MeshInstance3D.new()
		var tube := CylinderMesh.new()
		tube.top_radius = 0.12
		tube.bottom_radius = 0.3
		tube.height = 5.0
		pillar.mesh = tube
		pillar.position.y = 2.5
		pillar.material_override = MeshKit.glow(Palette.GOLD, 0.22)
		pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_relic.add_child(pillar)
		_relic.position = terrain.tile_top(t)
		add_child(_relic)
	elif not on and _relic != null:
		_relic.queue_free()
		_relic = null


## The Grail: over the hall once it is found, over the squad that carries it, and at last with the king.
func _show_grail(state: String) -> void:
	if not state in ["found", "loose", "carried", "given"]:
		if _grail != null:
			_grail.queue_free()
			_grail = null
		return
	if _grail != null:
		return
	_grail = Node3D.new()
	var cup := MeshInstance3D.new()
	cup.name = "Cup"
	cup.mesh = Models.get_mesh("grail")
	cup.material_override = MeshKit.matte()
	_grail.add_child(cup)
	for i in 2:
		var ray := MeshInstance3D.new()
		var tube := CylinderMesh.new()
		tube.top_radius = 0.5 - i * 0.25
		tube.bottom_radius = 0.16 - i * 0.06
		tube.height = 4.0
		ray.mesh = tube
		ray.position.y = 2.1
		ray.material_override = MeshKit.glow(Color("fff0b0"), 0.14)
		ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_grail.add_child(ray)
	_grail.position = terrain.tile_top(island.size / 2 * island.size + island.size / 2) + Vector3(0, 2.5, 0)
	add_child(_grail)


func _move_grail(now: float, delta: float) -> void:
	if _grail == null:
		return
	var g: Dictionary = meta.get("grail", {})
	var goal := terrain.tile_top(island.size / 2 * island.size + island.size / 2) + Vector3(0, 2.5, 0)
	match str(g.get("state", "")):
		"loose": goal += Vector3(0, -1.3, 1.05)
		"carried":
			for i in meta.squads.size():
				if int(meta.squads[i].id) == int(g.by):
					for look: UnitsView.Look in units.looks.values():
						if look.squad == i:
							goal = look.at + Vector3(0, 0.95, 0)
							break
		"given":
			for look: UnitsView.Look in units.looks.values():
				if look.kind == units._arthur:
					goal = look.at + Vector3(0, 0.95, 0)
	_grail.position = _grail.position.lerp(goal + Vector3(0, sin(now * 2.2) * 0.06, 0), 1.0 - exp(-delta * 5.0))
	_grail.get_node("Cup").rotation.y = now * 1.4


## Light pours out over the island.
func _shine(at: Vector3) -> void:
	for ring in 5:
		get_tree().create_timer(ring * 0.16).timeout.connect(func() -> void:
			for i in 10 + ring * 4:
				var a := i * TAU / (10 + ring * 4)
				var spot := at + Vector3(cos(a), 0, sin(a)) * (0.8 + ring * 1.3)
				effects.puff(Vector3(spot.x, terrain.ground(clampf(spot.x, 0, island.size - 0.01), clampf(spot.z, 0, island.size - 0.01)) + 0.35, spot.z), Palette.GOLD if i % 2 else Color("fff6cc"), 3, 0.15))
	rig.shake(0.1)


## A building that takes a heavy knock shakes where it stands.
func _shudder(t: int, much: float) -> void:
	if not _buildings.has(t):
		return
	var node: Node3D = _buildings[t].node
	var rest := terrain.tile_top(t)
	var tween := create_tween()
	for i in 5:
		tween.tween_property(node, "position", rest + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * much * (1.0 - i / 5.0), 0.04)
	tween.tween_property(node, "position", rest, 0.05)


## At home: Arthur's crown, over the roof of whoever rules the Britons.
func show_crown(tile: int, high: float, on: bool) -> void:
	if _crown != null:
		_crown.queue_free()
		_crown = null
	if not on:
		return
	_crown = MeshInstance3D.new()
	_crown.mesh = Models.get_mesh("crown")
	_crown.material_override = MeshKit.matte()
	_crown.scale = Vector3.ONE * 1.25
	_crown.position = terrain.tile_top(tile) + Vector3(0, high + 0.12, 0)
	add_child(_crown)


## Rings the chosen building and shows how far it shoots. -1 clears it.
func mark_building(t: int, reach: float) -> void:
	_chosen.visible = t >= 0
	_reach.visible = t >= 0 and reach > 0.0
	if t >= 0:
		_chosen.position = terrain.tile_top(t) + Vector3(0, 0.03, 0)
		_reach.position = _chosen.position
		_reach.scale = Vector3(reach * 2.0, 1, reach * 2.0)


static func make_building(kind: String, arms := -1, color := -1) -> Node3D:
	var node := Node3D.new()
	var body := MeshInstance3D.new()
	body.mesh = Models.get_mesh(kind if arms < 0 else "%s:%d" % [kind, arms])
	if GameData.all().buildings[kind].get("gate", false):
		var door := MeshInstance3D.new()
		door.name = "Door"
		door.mesh = Models.gate_door(5 if arms < 0 else arms)
		door.material_override = MeshKit.matte()
		node.add_child(door)
	body.material_override = MeshKit.matte()
	node.add_child(body)
	if Models.ARMS.has(kind):
		var arm := MeshInstance3D.new()
		arm.name = "Arm"
		arm.mesh = Models.get_mesh(kind + ":arm")
		arm.material_override = MeshKit.matte()
		arm.position.y = Models.ARMS[kind][0]
		arm.rotation.z = Models.ARM_REST
		node.add_child(arm)
	var flags := Node3D.new()
	flags.name = "Flags"
	node.add_child(flags)
	if Models.FLAGS.has(kind):  # roofs, banners and flags in the color of whose island it is
		var cloth := MeshInstance3D.new()
		cloth.mesh = Models.get_mesh(kind + ":cloth")
		cloth.material_override = MeshKit.matte()
		cloth.material_override.albedo_color = Palette.player(color) if color >= 0 else Palette.SEA_DEEP
		node.add_child(cloth)
		var light := MeshInstance3D.new()
		light.mesh = Models.get_mesh(kind + ":light")
		light.material_override = MeshKit.matte()
		light.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		node.add_child(light)
		for at: Vector3 in Models.FLAGS[kind]:
			var flag := _flag(color)
			flag.position = at
			flag.scale = Vector3.ONE * 0.8
			flags.add_child(flag)
	var crew := Node3D.new()
	crew.name = "Crew"
	node.add_child(crew)
	for c: Array in Models.crew(kind, 5 if arms <= 0 else arms):
		var who := MeshInstance3D.new()
		who.mesh = Models.get_mesh(c[0])
		var skin := ShaderMaterial.new()
		skin.shader = preload("res://view/units.gdshader")
		skin.set_shader_parameter("aims", c[0] in ["sentry", "archer"])
		if c[0] == "archer":
			skin.set_shader_parameter("tint", Palette.player(color) if color >= 0 else Palette.SEA_DEEP)
		who.material_override = skin
		who.position = c[1]
		who.set_meta("rest", c[1])
		who.set_meta("weapon", str(c[0]).ends_with("crossbow"))
		crew.add_child(who)
	var gems := Node3D.new()
	gems.name = "Gems"
	node.add_child(gems)
	for g: Array in Models.GEMS.get(kind, []):
		var gem := MeshInstance3D.new()
		gem.mesh = Models.crystal()
		var mat := MeshKit.matte()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if kind in ["mage_tower", "mage_tower+"]:
			mat.albedo_color = Palette.EMBER
			mat.vertex_color_use_as_albedo = false
		gem.material_override = mat
		gem.position = g[0]
		gem.scale = Vector3.ONE * g[1]
		gem.set_meta("rest", g[0].y)
		gems.add_child(gem)
	return node


func _topple(t: int) -> void:
	var node: Node3D = _buildings[t].node
	var kind: String = _buildings[t].kind
	_buildings.erase(t)
	if kind == "giant_tree" or (CoreShip.is_ship(kind) and _sailing.values().any(func(s: Dictionary) -> bool: return int(s.left) == t)):  # it falls by itself, or she sails away
		node.queue_free()
		return
	var fall := create_tween().set_parallel()
	fall.tween_property(node, "position:y", node.position.y - 0.9, 0.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	fall.tween_property(node, "rotation:z", 0.35, 0.6)
	fall.chain().tween_callback(node.queue_free)
	var rubble := MeshInstance3D.new()
	rubble.mesh = Models.get_mesh("rubble")
	rubble.material_override = MeshKit.matte()
	rubble.position = terrain.tile_top(t)
	terrain.add_child(rubble)
	terrain._plants[t] = [rubble]  # cleared like a plant when someone builds here again


func _make_boat(b: Dictionary) -> Dictionary:
	var node := Node3D.new()
	var hull := MeshInstance3D.new()
	hull.mesh = Models.get_mesh("boat")
	hull.material_override = MeshKit.matte()
	node.add_child(hull)
	var crew := Node3D.new()
	node.add_child(crew)
	var kind_name: String = GameData.all().units.keys()[int(b.kind)]
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://view/units.gdshader")
	for i in mini(int(b.count), 10):
		var who := MeshInstance3D.new()
		who.mesh = Models.get_mesh(kind_name)
		who.material_override = mat
		who.position = Vector3(0.55 - (i / 2) * 0.24, 0.12, 0.09 if i % 2 else -0.09)
		crew.add_child(who)
	node.position = Vector3(b.x, 0.05, b.y)
	node.rotation_order = EULER_ORDER_YXZ
	node.rotation.y = -float(b.facing)
	add_child(node)
	return {"node": node, "crew": crew, "goal": Vector2(b.x, b.y), "lift": 0.0}


func _process(delta: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var k := 1.0 - exp(-delta * 10.0)
	for b: Dictionary in _boats.values():
		if b.get("leaving", false):
			continue
		if b.get("held", false):  # it shakes and rolls, and gets nowhere
			b.node.position.y = 0.05 + sin(now * 9.0) * 0.07
			b.node.rotation.z = sin(now * 13.0) * 0.17
			b.node.rotation.x = sin(now * 10.3) * 0.2
			continue
		b.node.position.x = lerpf(b.node.position.x, b.goal.x, k)
		b.node.position.z = lerpf(b.node.position.z, b.goal.y, k)
		b.node.position.y = 0.05 + sin(now * 2.0 + b.goal.x) * 0.03
		var grounded: bool = not b.crew.visible
		b.lift = lerpf(b.lift, 1.0 if grounded else 0.0, 1.0 - exp(-delta * 3.0))
		b.node.position.y += b.lift * 0.09
		b.node.rotation.x = sin(now * 1.6 + b.goal.y) * 0.06 * (1.0 - b.lift)
		b.node.rotation.z = b.lift * 0.1
	if island != null:
		_sail_on(now)
	_flame_wait -= delta
	if _flame_wait <= 0.0:
		_flame_wait = 0.3
		for b: Dictionary in meta.get("buildings", []):
			if b.get("fire", false):
				effects.burning(terrain.tile_top(int(b.tile)) + Vector3(0, 0.15, 0), 0.5, 0.35)
	_smoke_wait -= delta
	for b: Dictionary in _buildings.values():
		if b.arm != null:
			b.fling += delta
			b.node.rotation.y = lerp_angle(b.node.rotation.y, b.aim, 1.0 - exp(-delta * 9.0))
			var up: float = smoothstep(0.14, 0.44, b.fling) if b.fling < 0.9 else 1.0 - smoothstep(0.9, 3.4, b.fling)
			b.arm.rotation.z = lerpf(Models.ARM_REST, Models.ARM_THROWN, up)
		for flag: Node3D in b.flags:
			flag.rotation.y = rig.yaw - b.node.rotation.y + sin(now * 2.4 + flag.position.x * 5.0) * 0.18
		for gem: Node3D in b.gems:
			gem.position.y = gem.get_meta("rest") + sin(now * 1.7 + b.node.position.x + gem.position.x * 9.0) * 0.05
			gem.rotation.y = now * 1.1
		if b.act < 1.0:
			b.act = minf(1.0, b.act + delta * (1.75 if b.kind in ["tower", "tower+"] else 1.6))
			var pose: float = b.act if b.kind in ["tower", "tower+"] else sin(b.act * PI)
			for n: int in b.busy:
				var who: Node3D = b.crew[n]
				if who.get_meta("weapon"):  # kicks back hard, then slides forward again
					var kick := exp(-b.act * 5.0) * minf(1.0, b.act * 14.0) * 0.16
					who.position = who.get_meta("rest") - who.basis.x.normalized() * kick
				else:
					who.material_override.set_shader_parameter("solo_act", 0.0 if b.act >= 1.0 else pose)
			if b.act >= 1.0:
				b.busy = {}
		if b.door != null:
			b.door.position.y = lerpf(b.door.position.y, 0.42 if _gate_open(b.node.position) else 0.0, 1.0 - exp(-delta * 7.0))
			b.door.scale.y = 1.0 - b.door.position.y * 1.75  # slides up into the arch
		if _smoke_wait <= 0.0 and b.hp < 0.55:
			effects.smoke(b.node.position + Vector3(randf_range(-0.2, 0.2), 0.7, randf_range(-0.2, 0.2)))
	if _smoke_wait <= 0.0:
		_smoke_wait = 0.3
	if terrain != null and str(terrain.look.drift) != "":
		_drift_wait -= delta
		if _drift_wait <= 0.0:
			_drift_wait = 0.09 if terrain.look.drift == "ash" else 0.5
			effects.drift(str(terrain.look.drift), Vector3(island.size / 2.0, 0, island.size / 2.0), island.size)
	_update_shadow()
	_move_grail(now, delta)
	if _crown != null:
		_crown.rotation.y = now * 0.7
	_update_flags(now)
	_update_big_bars()
	for f: Node3D in _house_flags.values() + _gifts:
		f.rotation.y = rig.yaw + sin(now * 2.4 + f.position.x) * 0.16


## A huge dark shape on the ground under the mother dragon, wherever she flies.
func _update_shadow() -> void:
	var over := Vector3.INF
	var turn := 0.0
	for look: UnitsView.Look in units.looks.values():
		if look.kind == units._mother and not look.down:
			over = look.at
			turn = look.facing
	if over == Vector3.INF:
		if _shadow != null:
			_shadow.visible = false
		return
	if _shadow == null:
		_shadow = MeshInstance3D.new()
		_shadow.mesh = Models.get_mesh("mother")
		var dark := MeshKit.glow(Color("1a1020"), 0.34)
		dark.no_depth_test = true
		dark.render_priority = -1
		_shadow.material_override = dark
		_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_shadow)
	_shadow.visible = true
	_shadow.position = Vector3(over.x, terrain.ground(over.x, over.z) + 0.08, over.z)
	_shadow.basis = Basis(Vector3.UP, -turn).scaled(Vector3(1.0, 0.002, 1.0))


## Up between waves. Down in a fight, but it still lifts for your own people.
func _gate_open(at: Vector3) -> bool:
	if str(meta.get("phase", "")) != "fight":
		return true
	for look: UnitsView.Look in units.looks.values():
		if look.squad != 255 and look.moving and Vector2(look.at.x - at.x, look.at.z - at.z).length() < 0.75:
			return true
	return false


# ---------------------------------------------------------------- squads: flags and selection

## Dragons show their health, so nobody is surprised when witches bring one down.
func _update_big_bars() -> void:
	for id: int in _big_bars.keys():
		if not units.looks.has(id):
			_big_bars[id].queue_free()
			_big_bars.erase(id)
	for look: UnitsView.Look in units.looks.values():
		var big := float(GameData.all().units[GameData.all().units.keys()[look.kind]].get("big", 0.75 if units._flies[look.kind] else 0.0)) if int(look.kind) != units._mother or meta.get("mother", false) else 0.0
		if meta.trip.get("kind", "") == "home":  # nobody gets hurt here
			big = 0.0
		if big == 0.0 or units._swims[look.kind]:  # a kraken is herded, not beaten, so it has no bar
			continue
		if not _big_bars.has(look.id):
			var bar := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(1.0, 0.13)
			bar.mesh = q
			var mat := ShaderMaterial.new()
			mat.shader = preload("res://view/bar.gdshader")
			bar.material_override = mat
			bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(bar)
			_big_bars[look.id] = bar
		var node: MeshInstance3D = _big_bars[look.id]
		node.position = look.at + Vector3(0, big, 0)
		node.material_override.set_shader_parameter("fill", look.hp)
		node.material_override.set_shader_parameter("tone", Palette.LEAF_LIGHT if look.hp > 0.5 else (Palette.GOLD if look.hp > 0.25 else Palette.PLAYERS[0]))


func _update_flags(now: float) -> void:
	var squads: Array = meta.get("squads", [])
	for id: int in _flags.keys():
		if not squads.any(func(s: Dictionary) -> bool: return int(s.id) == id):
			_flags[id].queue_free()
			_flags.erase(id)
	for i in squads.size():
		var s: Dictionary = squads[i]
		var id := int(s.id)
		var middle := Vector3.ZERO
		var n := 0
		for look: UnitsView.Look in units.looks.values():
			if look.squad == i:
				middle += look.at
				n += 1
		if not _flags.has(id):
			var flag := MeshInstance3D.new()
			var k := MeshKit.new()
			var color := Palette.player(units.squad_colors[i])
			k.cone(0.012, 0.012, 0.42, Vector3(0, 0.21, 0), Palette.WOOD_DARK, 5)
			if s.kind != "archer":
				k.box(Vector3(0.24, 0.16, 0.012), Vector3(0.13, 0.33, 0), color)
			else:
				k.roof(Vector3(0.16, 0.26, 0.012), Vector3(0.13, 0.33, 0), color, Vector3(0, 0, -PI / 2))
			flag.mesh = k.build()
			flag.material_override = MeshKit.matte()
			flag.set_meta("color", units.squad_colors[i])
			flag.set_meta("kind", s.kind)
			add_child(flag)
			_flags[id] = flag
		var node: MeshInstance3D = _flags[id]
		if node.get_meta("color") != units.squad_colors[i] or node.get_meta("kind") != s.kind:
			node.queue_free()
			_flags.erase(id)
			continue
		node.visible = n > 0 and s.kind != "dragon"  # nobody needs a flag to spot a dragon
		if n > 0:
			var up := 0.62 if id == _selected else 0.42
			node.position = middle / n + Vector3(0, up + sin(now * 2.0 + id) * 0.015, 0)
			node.scale = Vector3.ONE * (1.5 if id == _selected else 1.0)
			node.rotation.y = rig.yaw + sin(now * 3.0 + id) * 0.12
		if id == _selected:
			var tile := int(s.tile)
			_ring.visible = n > 0 and tile >= 0
			_ring.position = terrain.tile_top(maxi(tile, 0)) + Vector3(0, 0.03, 0)
			_ring.scale = Vector3.ONE * (0.92 + sin(now * 4.0) * 0.03)


func select(squad_id: int) -> void:
	_selected = squad_id
	if squad_id < 0:
		_ring.visible = false


func squad_screen_spot(index: int) -> Vector2:
	var middle := Vector3.ZERO
	var n := 0
	for look: UnitsView.Look in units.looks.values():
		if look.squad == index:
			middle += look.at
			n += 1
	return rig.camera.unproject_position(middle / n + Vector3(0, 0.2, 0)) if n > 0 else Vector2.INF


func tile_screen_spot(tile: int) -> Vector2:
	return rig.camera.unproject_position(terrain.tile_top(tile))


# ---------------------------------------------------------------- tiles: picking and glowing

func _make_marks() -> void:
	if _marks == null:
		_marks = MultiMeshInstance3D.new()
		var mat := MeshKit.glow(Color.WHITE, 0.99)
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		_marks.material_override = mat
		_marks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_marks)
	var plane := PlaneMesh.new()
	plane.size = Vector2(0.8, 0.8)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = plane
	mm.instance_count = island.level.size()
	_marks.multimesh = mm
	for t in island.level.size():
		var turn := Basis.IDENTITY
		if island.level[t] > 0 and island.ramp[t] >= 0:
			var axis := Vector3(CoreIsland.DY[island.ramp[t]], 0, -CoreIsland.DX[island.ramp[t]])
			turn = Basis(axis, -atan(Terrain.STEP))
		mm.set_instance_transform(t, Transform3D(turn, terrain.tile_top(t) + Vector3(0, 0.025, 0)))
	show_marks({})


## colors: tile -> Color. Everything else goes dark.
func show_marks(colors: Dictionary) -> void:
	_marks.visible = not colors.is_empty()
	for t in island.level.size():
		_marks.multimesh.set_instance_color(t, colors.get(t, Color(0, 0, 0, 0)))


func _on_tap(at: Vector2) -> void:
	if island == null:
		return
	# A finger is wide: the nearest squad flag or soldier within reach counts.
	var squads: Array = meta.get("squads", [])
	var best := -1
	var best_d := 26.0
	for look: UnitsView.Look in units.looks.values():
		if look.squad < squads.size() and int(squads[look.squad].owner) in [_my_id, -1]:
			var d := rig.camera.unproject_position(look.at + Vector3(0, 0.2, 0)).distance_to(at)
			if d < best_d:
				best_d = d
				best = look.squad
	if best >= 0 and int(squads[best].id) != _selected:
		squad_tapped.emit(int(squads[best].id))
		return
	tile_tapped.emit(pick_tile(at, not placing))


## The tile under a point on screen, or -1 for the sea. With buildings on, a tap on a tower counts as its tile.
func pick_tile(at: Vector2, with_buildings := true) -> int:
	var from := rig.camera.project_ray_origin(at)
	var way := rig.camera.project_ray_normal(at)
	var steps := 330
	for i in steps:
		var p := from + way * ((from.y - 3.9) / -way.y + i * 0.03)
		if p.y < 0.0:
			return -1
		var t := island.tile_at(p.x, p.z)
		if t < 0 or island.level[t] == 0:
			continue
		var above := p.y - terrain.ground(p.x, p.z)
		if above <= 0.0:
			return t
		if with_buildings and _buildings.has(t) and above < building_height(_buildings[t].kind) * 0.9:
			var c := Vector2(p.x - island.center_x(t), p.z - island.center_y(t))
			if c.length() < 0.34:
				return t
	return -1
