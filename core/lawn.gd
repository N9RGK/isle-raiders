class_name CoreLawn
extends RefCounted
## The giant's lawn: an island with rows. Zombies climb out of graves at the end of a row and walk down it to the giant's hill.
## Squads and garden helpers stand in rows too. Clutter keeps you from building, and stops nobody from walking.
## The ground itself is in CoreIsland.lawn: {rows: [y], mound: x, clutter: [[tile, model]]}. sim.lawn is what changes: see begin().


## A flat garden, the giant's hill across the middle, graves at both ends.
static func make_island(size: int, seed_value: int, clutter: Dictionary) -> CoreIsland:
	var isle := CoreIsland.new()
	var rng := CoreRng.new(seed_value)
	isle.size = size
	isle.seed_value = seed_value
	isle.level.resize(size * size)
	isle.ramp.resize(size * size)
	isle.ramp.fill(-1)
	var middle := size / 2
	for t in size * size:
		var x := t % size
		var y := t / size
		var corner := absi(x - middle) + absi(y - middle)
		isle.level[t] = 1 if x >= 1 and x <= size - 2 and absi(y - middle) <= 5 and corner <= middle + 2 + rng.below(2) else 0
		if absi(y - middle) <= 2 and x >= 1 and x <= size - 2:
			isle.level[t] = 1
	var rows: Array = range(middle - 2, middle + 3)
	var free: Array = []
	for y: int in rows:
		for x in range(3, size - 3):
			if absi(x - middle) > 1:
				free.append(y * size + x)
	var things: Array = []
	var taken := {}
	for what: String in clutter:
		for i in int(clutter[what]):
			for tries in 40:
				var t: int = free[rng.below(free.size())]
				# never two thirds of a row: every row keeps room to build on both sides
				var beside := taken.keys().filter(func(o: int) -> bool: return o / size == t / size and (o % size < middle) == (t % size < middle)).size()
				if not taken.has(t) and beside < 2:
					taken[t] = true
					things.append([t, what])
					break
	isle.lawn = {"rows": rows, "mound": middle, "clutter": things}
	isle._find_landings()
	return isle


static func begin(sim: CoreSim, setup: Dictionary) -> void:
	sim.lawn = {"boulders": {}, "back_from": int(setup.get("back_from", 6)), "wide_from": int(setup.get("wide_from", 3)), "helper_wave": int(setup.get("helper_wave", 10)), "helped": false}
	sim._add_building("giant_hill", sim.island.lawn.rows[2] * sim.island.size + int(sim.island.lawn.mound))


static func is_mound(isle: CoreIsland, t: int) -> bool:
	return not isle.lawn.is_empty() and t % isle.size == int(isle.lawn.mound) and t / isle.size in isle.lawn.rows


## Why nothing can be built here, or "".
static func why_not_build(isle: CoreIsland, t: int) -> String:
	if is_mound(isle, t):
		return "that's the giant's hill"
	if not t / isle.size in isle.lawn.rows:
		return "build in one of the rows"
	if t % isle.size <= 1 or t % isle.size >= isle.size - 2:
		return "too close to the graves"
	for c: Array in isle.lawn.clutter:
		if int(c[0]) == t:
			return "something is in the way"
	return ""


## Rows that are in play this wave: [y, side], side 1 in front (graves far along x) and -1 behind.
static func open_rows(sim: CoreSim) -> Array:
	var out: Array = []
	var rows: Array = sim.island.lawn.rows
	for i in rows.size():
		if sim.wave >= int(sim.lawn.wide_from) or i in [1, 2, 3]:
			out.append([int(rows[i]), 1])
			if sim.wave >= int(sim.lawn.back_from):
				out.append([int(rows[i]), -1])
	return out


## A grave starts to shake. Whoever is below climbs out in a moment.
static func shake(sim: CoreSim, kind: String, tough: float, row := [], at := -1.0) -> void:
	var rows := open_rows(sim)
	var pick: Array = row if not row.is_empty() else rows[sim.rng.below(rows.size())]
	var x: float = at if at >= 0.0 else (sim.island.size - 1.5 if pick[1] > 0 else 1.5)
	var wait := float(sim.rules.grave_shakes)
	sim.rising.append({"kind": kind, "tough": tough, "row": pick, "x": x, "t": wait, "held": 0})
	sim._events.append({"e": "grave", "x": x, "y": pick[0] + 0.5, "wait": wait})


static func step_graves(sim: CoreSim) -> void:
	for g: Dictionary in sim.rising.duplicate():
		g.t -= sim.dt
		if g.t > 0.0:
			continue
		var y: float = g.row[0] + 0.5
		var held := sim.units.any(func(u: CoreUnit) -> bool: return u.squad != null and (u.x - g.x) ** 2 + (u.y - y) ** 2 < 0.8 * 0.8)
		if held and int(g.held) < 2:  # somebody is standing on it: whoever was coming tries another grave
			var rows := open_rows(sim)
			g.row = rows[sim.rng.below(rows.size())]
			g.x = sim.island.size - 1.5 if g.row[1] > 0 else 1.5
			g.t = float(sim.rules.grave_shakes)
			g.held += 1
			sim._events.append({"e": "held", "x": g.x, "y": y})
			sim._events.append({"e": "grave", "x": g.x, "y": g.row[0] + 0.5, "wait": g.t})
			continue
		sim.rising.erase(g)
		var u := sim._add_unit(g.kind, g.x, y)
		u.hp *= float(g.tough)
		u.max_hp = u.hp
		u.row = int(g.row[0])
		u.side = int(g.row[1])
		u.facing = PI if u.side > 0 else 0.0
		sim._events.append({"e": "risen", "x": g.x, "y": y})


## One zombie, one tick. It never leaves its row, and only what is built or standing in the row stops it.
static func step_zombie(sim: CoreSim, u: CoreUnit) -> void:
	u.wait -= sim.dt
	u.moving = false
	u.fighting = false
	if u.spec.has("lasts"):
		var a_second := u.max_hp / float(u.spec.lasts)
		u.hurt_room = minf(a_second, u.hurt_room + a_second * sim.dt)
	if u.stun > 0.0:
		u.stun -= sim.dt
		return
	if u.spec.has("calls"):
		_call(sim, u)
	var way := -float(u.side)
	var middle := u.row + 0.5
	u.y = lerpf(u.y, middle + u.lane_y * 0.7, 0.08)
	var ahead := _in_the_way(sim, u)
	if u.under:
		if ahead == null and not _under_something(sim, u):
			u.under = false
			sim._events.append({"e": "risen", "x": u.x, "y": u.y})
		_walk(sim, u, way)
		return
	if u.target != null and (u.target.dead or absf(u.target.y - middle) > 0.75 or sim._distance(u, u.target) > maxf(1.4, float(u.spec.range))):
		u.target = null
	if u.target == null and (sim.tick + u.id) % 4 == 0:
		sim._only_row = u.row
		u.target = sim._nearest(u.x, u.y, maxf(float(u.spec.aggro), float(u.spec.range)), true)
		sim._only_row = -1
	if u.spec.get("ranged", false):
		if u.target != null and (sim.tick / 60 + u.id) % 4 < 2:  # every so often he shuffles closer, so nobody can stand off for ever
			u.fighting = true
			u.facing = atan2(u.target.y - u.y, u.target.x - u.x)
			if u.wait <= 0.0:
				sim._shoot(u)
			return
	elif u.target != null:
		if u.spec.has("crash"):
			_crash(sim, u)
			return
		if sim._distance(u, u.target) <= float(u.spec.range):
			sim._swing(u)
			return
		if (u.target.x - u.x) * way > -0.2:  # never back up the row
			sim._walk_to(u, u.target.x, u.target.y)
			return
	if ahead != null:
		if u.spec.get("digs", false) and ahead.spec.family != "house":
			u.under = true
			u.target = null
			sim._events.append({"e": "digs", "x": u.x, "y": u.y})
			return
		if u.spec.has("crash"):
			sim._hurt_building(ahead, float(u.spec.crash))
			_crash(sim, u)
			return
		u.fighting = true
		u.facing = PI if way < 0 else 0.0
		if u.wait <= 0.0:
			u.wait = float(u.spec.cooldown)
			if ahead.spec.has("shove") and ahead.wait <= 0.0:  # the gate springs open
				ahead.wait = float(ahead.spec.cooldown)
				_shove(sim, ahead)
				return
			sim._bite(u, ahead)
		return
	var end := float(sim.island.lawn.mound) + 0.5 + u.side * 1.0
	if (u.x - end) * u.side <= 0.0:
		_at_the_door(sim, u)
		return
	_walk(sim, u, way)


static func _walk(sim: CoreSim, u: CoreUnit, way: float) -> void:
	var slow := 1.0
	for b: CoreBuilding in sim.buildings.values():
		if b.spec.has("mud") and b.tile / sim.island.size == u.row and absf(sim.island.center_x(b.tile) - u.x) < float(b.spec.reach):
			slow = float(b.spec.mud)
	u.x += way * float(u.spec.speed) * slow * sim.dt
	u.moving = true
	u.facing = PI if way < 0 else 0.0


static func _in_the_way(sim: CoreSim, u: CoreUnit) -> CoreBuilding:
	var t := sim.island.tile_at(u.x - u.side * 0.62, u.row + 0.5)
	return sim.buildings.get(t) if not is_mound(sim.island, t) else null


static func _under_something(sim: CoreSim, u: CoreUnit) -> bool:
	return sim.buildings.has(sim.island.tile_at(u.x, u.row + 0.5)) or sim.buildings.has(sim.island.tile_at(u.x + u.side * 0.5, u.row + 0.5))


## The end of the row. The first time, the giant rolls a boulder down it. After that the zombie pounds on his door.
static func _at_the_door(sim: CoreSim, u: CoreUnit) -> void:
	var key := "%d:%d" % [u.row, u.side]
	if not sim.lawn.boulders.has(key):
		sim.lawn.boulders[key] = true
		sim.meta_version += 1
		sim._events.append({"e": "roll", "x": u.x, "y": u.row + 0.5, "side": u.side})
		for f in sim.units:
			if not f.home and f.row == u.row and f.side == u.side:
				f.under = false
				if f.spec.has("boss"):
					f.x = minf(sim.island.size - 1.5, f.x + 3.0) if f.side > 0 else maxf(1.5, f.x - 3.0)
					f.stun = 2.0
				else:
					f.dead = true
		return
	u.fighting = true
	u.facing = PI if u.side > 0 else 0.0
	if u.wait <= 0.0:
		u.wait = float(u.spec.cooldown)
		sim._bite(u, sim.buildings[sim._some_house()])


static func _shove(sim: CoreSim, gate: CoreBuilding) -> void:
	var x := sim.island.center_x(gate.tile)
	for f in sim.units:
		if not f.home and not f.under and f.row == gate.tile / sim.island.size and absf(f.x - x) < 1.3:
			var far := float(gate.spec.shove) * (0.4 if f.spec.has("boss") else 1.0)
			f.x = clampf(f.x + f.side * far, 1.5, sim.island.size - 1.5)
			f.stun = 0.8
			sim._hurt(f, float(gate.spec.damage))
	sim._events.append({"e": "spring", "tile": gate.tile})


## Two zombies in a wheelbarrow, until they hit something.
static func _crash(sim: CoreSim, u: CoreUnit) -> void:
	if u.target != null:
		sim._hurt_crowd(u.target, float(u.spec.damage))
	for i in 2:
		var z := sim._add_unit(str(u.spec.holds), clampf(u.x + u.side * 0.25 * i, 1.5, sim.island.size - 1.5), u.y)
		z.row = u.row
		z.side = u.side
		z.stun = 0.6
		sim._wave_foes += 1
	u.dead = true
	sim._events.append({"e": "crash", "x": u.x, "y": u.y})


static func _call(sim: CoreSim, u: CoreUnit) -> void:
	var calls: Dictionary = u.spec.calls
	u.call_wait += sim.dt
	if u.call_wait < float(calls.every):
		return
	u.call_wait = 0.0
	var there := sim.units.filter(func(f: CoreUnit) -> bool: return f.kind == calls.kind).size() + sim.rising.size()
	for i in mini(int(calls.count), int(calls.most) - there):
		if calls.get("digs", false):  # a new grave right where he stands
			shake(sim, str(calls.kind), 1.0, [u.row, u.side], clampf(u.x + (i - 0.5) * 0.8, 1.5, sim.island.size - 1.5))
		else:
			shake(sim, str(calls.kind), 1.0)
	sim._events.append({"e": "bell" if not calls.get("digs", false) else "called", "x": u.x, "y": u.y})


## In the last round he has had enough of hiding. Anyone may lead him.
static func help(sim: CoreSim) -> void:
	if sim.lawn.helped or sim.wave != int(sim.lawn.helper_wave):
		return
	sim.lawn.helped = true
	sim._add_squad(-1, "my_giant", int(sim.island.lawn.rows[2]) * sim.island.size + int(sim.island.lawn.mound) + 1, {"name": "The giant"})
	sim.squads[-1].villagers = true
	sim._events.append({"e": "giant_helps", "x": sim.squads[-1].members[0].x, "y": sim.squads[-1].members[0].y})
