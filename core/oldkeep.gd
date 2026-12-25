class_name CoreOldKeep
extends RefCounted
## The Crenellator's run-down keep: a hall on a hill with a ring of ruins round it. After every round each player says what he should
## rebuild next, and he walks there and does it, fight or no fight. sim.works: [{tile, kind, state}], state "ruin", "asked" or "done".


## A round island with a flat hill in the middle, and a slope up each side.
static func make_island(size: int, seed_value: int) -> CoreIsland:
	var isle := CoreIsland.new()
	var rng := CoreRng.new(seed_value)
	isle.size = size
	isle.seed_value = seed_value
	isle.level.resize(size * size)
	isle.ramp.resize(size * size)
	isle.ramp.fill(-1)
	var c := size / 2
	for t in size * size:
		var x := t % size - c
		var y := t / size - c
		var edge := absi(x) == c or absi(y) == c
		isle.level[t] = 1 if not edge and (x * x + y * y) * 10 + rng.below(90) < (c - 1) * (c - 1) * 10 + 40 else 0
		if absi(x) <= 5 and absi(y) <= 5 and absi(x) + absi(y) <= 8:
			isle.level[t] = 1
		if absi(x) <= 3 and absi(y) <= 3:
			isle.level[t] = 2
	isle._smooth(1)
	for dir in 4:  # up from every side, a little off the middle
		var off: int = [1, -1, 1, -1][dir]
		for slide: int in [off, -off * 2]:
			var x := c - CoreIsland.DX[dir] * 4 + absi(CoreIsland.DY[dir]) * slide
			var y := c - CoreIsland.DY[dir] * 4 + absi(CoreIsland.DX[dir]) * slide
			isle.ramp[y * size + x] = dir
	isle._find_landings()
	return isle


static func begin(sim: CoreSim) -> void:
	var n := sim.island.size
	var c := n / 2
	sim._add_building("old_hall", c * n + c)
	for y in range(-2, 3):
		for x in range(-2, 3):
			if maxi(absi(x), absi(y)) != 2:
				continue
			var kind := "keep_tower" if absi(x) == 2 and absi(y) == 2 else ("great_gatehouse" if (y == 2 and x == 0) or (y == -2 and x == 0) else "keep_wall")
			sim.works.append({"tile": (c + y) * n + c + x, "kind": kind, "state": "ruin"})
	sim._add_unit("crenellator", c + 0.5, c + 1.6)


static func order(sim: CoreSim, player: int, tile: int) -> String:
	if int(sim.players[player].get("builds", 0)) < 1:
		return "he is waiting for the next round"
	for w: Dictionary in sim.works:
		if int(w.tile) == tile and w.state == "ruin":
			w.state = "asked"
			sim.players[player].builds -= 1
			sim.meta_version += 1
			return ""
	return "nothing to rebuild there"


## Everybody picks one more thing after a round, so with friends it goes faster. Alone you pick two.
static func pay(sim: CoreSim) -> void:
	for p: Dictionary in sim.players.values():
		p.builds = int(p.get("builds", 0)) + (3 if sim.players.size() == 1 else 2 if sim.players.size() == 2 else 1)


static func step_builder(sim: CoreSim, u: CoreUnit) -> void:
	u.moving = false
	u.fighting = false
	var job := {}
	for w: Dictionary in sim.works:
		if w.state == "asked" and (job.is_empty() or w.get("t", 0.0) > 0.0):
			job = w
	if sim.phase == CoreSim.FIGHT and sim._nearest(u.x, u.y, 1.1, false) != null:
		u.fighting = true  # under his bucket
		return
	var goal: int = int(job.tile) if not job.is_empty() else sim._some_house()
	var x := sim.island.center_x(goal)
	var y := sim.island.center_y(goal)
	if (x - u.x) ** 2 + (y - u.y) ** 2 > 1.05 ** 2:
		if sim._follow(u, sim.nav.field_to("mend%d" % goal, [goal], true)) < 0:
			sim._walk_to(u, x, y)
		return
	if job.is_empty():
		return
	u.facing = atan2(y - u.y, x - u.x)
	u.wait -= sim.dt
	job.t = float(job.get("t", 0.0)) + sim.dt
	if u.wait <= 0.0:
		u.wait = 0.8
		sim._events.append({"e": "hammer", "id": u.id, "tile": goal})
	if job.t < float(sim.rules.mend_seconds):
		return
	if sim._buckets[goal].any(func(f: CoreUnit) -> bool: return not f.home):
		return  # not with a raider standing in it
	job.state = "done"
	job.t = 0.0
	sim._add_building(str(job.kind), goal)
	for s in sim.squads:
		if s.tile == goal:
			s.tile = sim._free_tile_near(goal)
	for f in sim.units:
		if sim.island.tile_at(f.x, f.y) == goal and f != u and not sim.building_specs[job.kind].get("gate", false):
			var out := sim._free_tile_near(goal)
			f.x = sim.island.center_x(out) + f.lane_x
			f.y = sim.island.center_y(out) + f.lane_y
	sim._events.append({"e": "mended", "tile": goal, "kind": job.kind})


## Knocked down again: a ruin once more, and he can be asked again.
static func fell(sim: CoreSim, tile: int) -> void:
	for w: Dictionary in sim.works:
		if int(w.tile) == tile and w.state == "done":
			w.state = "ruin"


## Ladders go up where nobody is standing guard. Returns true while climbing.
static func climb(sim: CoreSim, u: CoreUnit, wall: int) -> bool:
	if sim.buildings[wall].spec.family != "wall":
		return false
	var x := sim.island.center_x(wall)
	var y := sim.island.center_y(wall)
	if sim._nearest(x, y, 1.15, true) != null:
		u.call_wait = 0.0
		return false
	u.call_wait += sim.dt
	u.moving = false
	u.fighting = true
	if u.call_wait >= float(u.spec.climbs):
		u.call_wait = 0.0
		var goal := sim._some_house()
		var dx := signf(x - u.x) if absf(x - u.x) > absf(y - u.y) else 0.0
		var dy := signf(y - u.y) if dx == 0.0 else 0.0
		var to := sim.island.tile_at(x + dx, y + dy)
		if to >= 0 and sim.island.level[to] > 0 and not sim.buildings.has(to):
			u.x = x + dx + u.lane_x
			u.y = y + dy + u.lane_y
		elif sim.buildings.has(goal):
			return false
		sim._events.append({"e": "climbed", "tile": wall})
	return true


## A siege tower has reached a wall: the crowd inside pours out on the other side.
static func unload(sim: CoreSim, u: CoreUnit, wall: int) -> void:
	var how: Dictionary = u.spec.unloads
	var inside := sim._free_tile_near(sim._some_house())
	var x := sim.island.center_x(wall)
	var y := sim.island.center_y(wall)
	var over := sim.island.tile_at(2.0 * x - u.x, 2.0 * y - u.y)
	if over >= 0 and sim.can_stand(over):
		inside = over
	for i in int(how.count):
		sim._add_unit(str(how.kind), sim.island.center_x(inside) + cos(i * 2.4) * 0.3, sim.island.center_y(inside) + sin(i * 2.4) * 0.3)
		sim._wave_foes += 1
	u.dead = true
	sim._events.append({"e": "climbed", "tile": wall})
