class_name CoreFlock
extends RefCounted
## Sheep island. The flock grazes on another meadow every round, rustlers carry sheep off to their boats, and wolves come dressed as sheep.
## sim.flock is {meadow: tile, few: how many must be left}. The sheep are units ("woolly"); one that is being carried is in its thief's loot as -1.
## Also the sheep farm at home, which sends exploding sheep by itself all battle long.


static func begin(sim: CoreSim, how: Dictionary) -> void:
	sim.flock = {"meadow": -1, "few": int(how.few), "lambs": int(how.lambs), "friends": int(how.friends), "last": -1}
	next_meadow(sim)
	for i in int(how.count):
		_add(sim, sim.island.center_x(int(sim.flock.meadow)) + cos(i * 2.4) * (0.3 + i * 0.07), sim.island.center_y(int(sim.flock.meadow)) + sin(i * 2.4) * (0.3 + i * 0.07))


static func _add(sim: CoreSim, x: float, y: float) -> CoreUnit:
	if not sim.can_stand(sim.island.tile_at(x, y)):
		x = sim.island.center_x(int(sim.flock.meadow))
		y = sim.island.center_y(int(sim.flock.meadow))
	var u := sim._add_unit("woolly", x, y)
	u.facing = u.lane_x * 12.0
	return u


## Every sheep that is not lost yet, the ones being carried too.
static func count(sim: CoreSim) -> int:
	var n := 0
	for u in sim.units:
		n += 1 if u.kind == "woolly" and not u.dead else 0
		n += u.loot.count(-1) if not u.dead or not u.away else 0
	return n


## Fresh grass: open ground, not where they were, some way from the barn and never right on a beach.
static func next_meadow(sim: CoreSim) -> void:
	var barn := sim._some_house()
	var beach := {}
	for l: Array in sim.island.landings:
		beach[l[0]] = true
	var best := -1
	var most := -999.0
	for t in sim.island.level.size():
		if not sim.can_stand(t) or beach.has(t) or sim.island.ramp[t] >= 0:
			continue
		var room := 0
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var o := t + dy * sim.island.size + dx
				room += 1 if sim.can_stand(o) and sim.island.level[o] == sim.island.level[t] else 0
		var off := sim._far(t, barn)
		var score := room * 1.0 - absf(off - 4.5) * 1.4 + sim.rng.unit() * 3.0
		if int(sim.flock.meadow) >= 0:
			score += minf(5.0, sim._far(t, int(sim.flock.meadow))) * 0.9
		if score > most:
			most = score
			best = t
	sim.flock.meadow = best
	sim.nav.forget("meadow")
	sim.meta_version += 1


## More friends bring more rustlers, so the flock is bigger too.
static func gather(sim: CoreSim) -> void:
	for i in (sim.players.size() - 1) * int(sim.flock.friends):
		_add(sim, sim.island.center_x(int(sim.flock.meadow)) + cos(i * 2.1) * 0.8, sim.island.center_y(int(sim.flock.meadow)) + sin(i * 2.1) * 0.8)


## The round is over: lambs are born, and off they go to the next meadow, so there is time to follow.
static func end_wave(sim: CoreSim) -> void:
	next_meadow(sim)
	for i in int(sim.flock.lambs) + sim.players.size() - 1:
		var old: Array = sim.units.filter(func(u: CoreUnit) -> bool: return u.kind == "woolly")
		if not old.is_empty():
			var mother: CoreUnit = old[sim.rng.below(old.size())]
			_add(sim, mother.x + 0.15, mother.y)
			sim._events.append({"e": "lamb", "x": mother.x, "y": mother.y})
	sim._events.append({"e": "meadow", "tile": sim.flock.meadow})


## Walk to the meadow and nibble. Nothing can hurt them; they can only be carried off.
static func step_sheep(sim: CoreSim, u: CoreUnit) -> void:
	u.moving = false
	var goal := int(sim.flock.meadow)
	if not sim.can_stand(goal):  # somebody built on it
		next_meadow(sim)
		return
	var x := sim.island.center_x(goal)
	var y := sim.island.center_y(goal)
	if (u.x - x) ** 2 + (u.y - y) ** 2 > 1.5 * 1.5:
		sim._follow(u, sim.nav.field_to("meadow", [goal], true))
	elif (sim.tick / 50 + u.id) % 4 == 0:
		var a := u.id * 1.7 + sim.tick / 50
		var to_x := x + cos(a) * (0.35 + u.id % 5 * 0.2)
		var to_y := y + sin(a) * (0.35 + u.id % 5 * 0.2)
		if sim.nav.is_near(sim.island.tile_at(u.x, u.y), sim.island.tile_at(to_x, to_y)) and sim.can_stand(sim.island.tile_at(to_x, to_y)):
			sim._walk_to(u, to_x, to_y)


## A rustler, or a wolf: to the nearest sheep, and off with it. Returns false when there is none to be had.
static func hunt(sim: CoreSim, u: CoreUnit) -> bool:
	var prey: CoreUnit = null
	var near := 1.4 * 1.4
	var there := {}
	for s in sim.units:
		if s.kind == "woolly" and not s.dead:
			there[sim.island.tile_at(s.x, s.y)] = true
			var d := (s.x - u.x) ** 2 + (s.y - u.y) ** 2
			if d < near:
				near = d
				prey = s
	if there.is_empty():
		return false
	if u.spec.has("sneaks") and (prey != null or sim._nearest(u.x, u.y, 0.7, true) != null):
		unmask(sim, u)
		return true
	if prey != null and near < 0.3 * 0.3:
		_grab(sim, u, prey)
	elif prey != null and sim.nav.is_near(sim.island.tile_at(u.x, u.y), sim.island.tile_at(prey.x, prey.y)):
		sim._walk_to(u, prey.x, prey.y)
	else:
		if sim.tick >= int(sim.flock.last) + 8:
			sim.flock.last = sim.tick
			sim.nav.forget("flock")
		var next := sim._follow(u, sim.nav.field_to("flock", there.keys(), false))
		if next < 0:
			return false
		if sim.buildings.has(next):
			return false
	return true


## Surprise! It was a wolf all along.
static func unmask(sim: CoreSim, u: CoreUnit) -> void:
	u.dead = true
	u.away = true
	sim._events.append({"e": "gone", "id": u.id})
	var wolf := sim._add_unit(str(u.spec.sneaks), u.x, u.y)
	wolf.stun = 0.7
	sim._events.append({"e": "unmasked", "x": u.x, "y": u.y})


static func _grab(sim: CoreSim, u: CoreUnit, s: CoreUnit) -> void:
	if sim.rng.below(100) < int(sim.rules.grumpy_sheep):  # picked the wrong one: it goes off, and trots back a bit sooty
		var bang := {"x": u.x, "y": u.y}
		sim._events.append({"e": "boom", "x": u.x, "y": u.y})
		sim._events.append({"e": "grumpy", "x": u.x, "y": u.y})
		var blast: Dictionary = sim.unit_specs.sheep
		for f in sim.units:
			if not f.home and not f.dead and sqrt((f.x - float(bang.x)) ** 2 + (f.y - float(bang.y)) ** 2) < float(blast.blast_radius):
				sim._hurt(f, float(blast.blast_damage) * 1.5)
		return
	s.dead = true
	s.away = true
	u.loot.append(-1)
	u.target = null
	sim.meta_version += 1
	sim._events.append({"e": "gone", "id": s.id})
	sim._events.append({"e": "rustled", "id": u.id, "x": u.x, "y": u.y})


## Whoever carried it is beaten: it hops down.
static func drop(sim: CoreSim, u: CoreUnit) -> void:
	while -1 in u.loot:
		u.loot.erase(-1)
		if not sim.flock.is_empty():
			_add(sim, u.x, u.y)
			sim._events.append({"e": "sheep_back", "x": u.x, "y": u.y})
	sim.meta_version += 1


## The Big Bad Wolf: a deep breath, and then everything in front of him goes flying. Returns true while he is busy.
static func huff(sim: CoreSim, u: CoreUnit) -> bool:
	var how: Dictionary = u.spec.huff
	if u.mode == "huff":
		u.done += 1
		u.moving = false
		if u.done * sim.dt < float(how.warning):
			return true
		u.mode = ""
		u.call_wait = 0.0
		sim._events.append({"e": "huffed", "x": u.x, "y": u.y, "r": float(how.reach)})
		for f in sim.units:
			if f.home and f.squad != null and not f.spec.get("flying", false) and sim._distance(u, f) < float(how.reach):
				sim._hurt_crowd(f, float(how.damage))
				f.stun = maxf(f.stun, float(how.seconds))
				var d := maxf(0.2, sqrt((f.x - u.x) ** 2 + (f.y - u.y) ** 2))
				sim._try_move(f, (f.x - u.x) / d * 0.5, (f.y - u.y) / d * 0.5)
		for b: CoreBuilding in sim.buildings.values():
			if (sim.island.center_x(b.tile) - u.x) ** 2 + (sim.island.center_y(b.tile) - u.y) ** 2 < float(how.reach) ** 2:
				sim._hurt_building(b, float(how.building))
		return true
	u.call_wait += sim.dt
	if u.call_wait < float(how.every) or sim._nearest(u.x, u.y, float(how.reach), true) == null:
		return false
	u.mode = "huff"
	u.done = 0
	u.target = null
	sim._events.append({"e": "aim", "id": 0, "x": u.x, "y": u.y, "r": float(how.reach), "wait": float(how.warning), "leap": true})
	sim._events.append({"e": "huffs", "id": u.id})
	return true


## Everybody's sheep farm sends one out now and then, while there is somebody to blow up.
static func send_out(sim: CoreSim) -> void:
	for id: int in sim.players:
		var farm := int(sim.players[id].perks.get("fold", 0))
		if farm < 1:
			continue
		sim.sheep_wait[id] = float(sim.sheep_wait.get(id, 4.0)) - sim.dt
		if float(sim.sheep_wait[id]) > 0.0:
			continue
		sim.sheep_wait[id] = 1.0
		var out := sim.units.filter(func(u: CoreUnit) -> bool: return u.kind == "sheep").size()
		var home := sim._some_house()
		if home < 0 or out >= int(sim.rules.max_sheep) or not sim.units.any(func(u: CoreUnit) -> bool: return not u.home and not u.dead and not u.spec.get("afloat", false)):
			continue
		sim.sheep_wait[id] = float(sim.rules.fold_seconds[farm - 1])
		var t := sim._free_tile_near(home)
		var x := sim.island.center_x(t) + sim.rng.unit() * 0.4 - 0.2
		var y := sim.island.center_y(t) + sim.rng.unit() * 0.4 - 0.2
		sim._add_unit("sheep", x, y)
		sim._events.append({"e": "sheep", "x": x, "y": y})
