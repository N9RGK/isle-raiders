class_name CoreKraken
extends RefCounted
## The ship graveyard atoll: a ring of land round a lagoon of four pools, and a wild young kraken to herd into a cage. Foghorns are what it
## runs from. The battle goes by pools, not by rounds: see sim.hunt = {pool, fear, waves, boss, caged, noisy}. And the tame kraken later.
## The ground is in CoreIsland.pools: {tiles: {tile: pool}, gaps: [[tiles]], cage: tile}.


static func make_island(size: int, seed_value: int) -> CoreIsland:
	var isle := CoreIsland.new()
	var rng := CoreRng.new(seed_value)
	isle.size = size
	isle.seed_value = seed_value
	isle.level.resize(size * size)
	isle.ramp.resize(size * size)
	isle.ramp.fill(-1)
	var c := size / 2
	var tiles := {}
	var gaps: Array = [[], [], []]
	for t in size * size:
		var x := t % size - c
		var y := t / size - c
		var d := x * x + y * y
		var land := d >= 58 and d * 10 + rng.below(100) < (c - 1) * (c - 1) * 10
		if not land and d < 58:  # the lagoon, cut in four by spits of land with a gap in three of them
			var pool := 0 if x > 0 and y > 0 else (1 if x < 0 and y > 0 else (2 if x < 0 and y < 0 else 3))
			var spit := absi(x) <= 0 or absi(y) <= 0
			if spit:
				var arm := 0 if x == 0 and y > 0 else (1 if y == 0 and x < 0 else (2 if x == 0 and y < 0 else 3))
				var out := maxi(absi(x), absi(y))
				if arm < 3 and out in [4, 5]:
					gaps[arm].append(t)
				else:
					land = true
			else:
				tiles[t] = pool
			if absi(x) <= 1 and absi(y) <= 1:
				land = true
				tiles.erase(t)
		isle.level[t] = 1 if land else 0
	for spot: Array in [[-1, -1], [1, 1], [-1, 1], [1, -1]]:  # a rise at each corner, good for towers
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var t: int = (c + int(spot[1]) * 7 + dy) * size + c + int(spot[0]) * 7 + dx
				if isle.level[t] == 1:
					isle.level[t] = 2
	isle._smooth(2)
	isle._add_ramps(rng)
	for tries in 4:  # a hilltop nobody can walk up is no use: down it comes
		var seen := isle.reachable_from(c * size + c)
		for t in size * size:
			if isle.level[t] > 0 and not seen.has(t):
				for d in 9:  # with the bit of hill that shuts it in
					var by: int = t + (d / 3 - 1) * size + d % 3 - 1
					if isle.level[by] > 0:
						isle.level[by] = 1
						isle.ramp[by] = -1
		for t in size * size:
			if isle.ramp[t] >= 0 and isle.level[isle.step_tile(t, isle.ramp[t])] != 2:
				isle.ramp[t] = -1
	var cage := -1
	var best := 0
	for t: int in tiles:
		var away := (t % size - c) ** 2 + (t / size - c) ** 2
		if tiles[t] == 3 and away > best:
			best = away
			cage = t
	isle.pools = {"tiles": tiles.keys().map(func(t: int) -> Array: return [t, tiles[t]]), "gaps": gaps, "cage": cage}
	isle._find_landings()
	return isle


static func begin(sim: CoreSim, setup: Dictionary) -> void:
	var pool := clampi(int(setup.get("pool", 0)), 0, 3)
	sim.hunt = {"pool": pool, "fear": 0.0, "waves": 0, "boss": "", "caged": false, "final": false, "quiet": 0.0, "din": 0.0, "angry": 0.0, "slap": 6.0, "pools": {}, "by_pool": [[], [], [], []]}
	for p: Array in sim.island.pools.tiles:
		sim.hunt.pools[int(p[0])] = int(p[1])
		sim.hunt.by_pool[int(p[1])].append(int(p[0]))
	var spots: Array = sim.hunt.by_pool[pool]
	var at: int = spots[spots.size() / 2]
	var u := sim._add_unit("wild_kraken", sim.island.center_x(at), sim.island.center_y(at))
	sim.kraken = u
	_show_fear(sim)


static func needs(sim: CoreSim) -> float:
	return float(sim.rules.kraken_fear[int(sim.hunt.pool)])


## Its health bar is how close it is to giving up this pool.
static func _show_fear(sim: CoreSim) -> void:
	sim.kraken.hp = sim.kraken.max_hp * clampf(1.0 - float(sim.hunt.fear) / needs(sim), 0.02, 1.0)


static func noise(sim: CoreSim, x: float, y: float) -> float:
	var all := 0.0
	for b: CoreBuilding in sim.buildings.values():
		if b.spec.has("scares"):
			var d := sqrt((sim.island.center_x(b.tile) - x) ** 2 + (sim.island.center_y(b.tile) - y) ** 2)
			all += maxf(0.0, 1.0 - d / float(b.spec.scares))
	return all


static func step(sim: CoreSim) -> void:
	var u := sim.kraken
	var hunt := sim.hunt
	u.moving = false
	u.fighting = false
	if hunt.caged:
		for q in sim.units:
			if q.kind == "wreck_queen":
				rescue(sim, q)
		return
	u.wait -= sim.dt
	if u.wait <= 0.0:  # to the quietest water it can reach
		u.wait = 0.7
		var best := 99.0
		var spots: Array = hunt.by_pool[int(hunt.pool)]
		for i in 26:
			var t: int = spots[sim.rng.below(spots.size())]
			var loud := noise(sim, sim.island.center_x(t), sim.island.center_y(t)) + sqrt((sim.island.center_x(t) - u.x) ** 2 + (sim.island.center_y(t) - u.y) ** 2) * 0.02
			loud += 0.08 if range(4).any(func(d: int) -> bool: return sim.island.level[sim.island.step_tile(t, d)] > 0) else 0.0  # it likes room for its arms
			if loud < best:
				best = loud
				u.post = t
		hunt.din = 0.0  # how loud the pool is all over
		for t: int in spots:
			hunt.din += noise(sim, sim.island.center_x(t), sim.island.center_y(t)) / spots.size()
	var gx := sim.island.center_x(u.post)
	var gy := sim.island.center_y(u.post)
	_swim(sim, u, gx, gy, float(u.spec.speed))
	var loud := noise(sim, u.x, u.y)
	if sim.phase != CoreSim.FIGHT:
		return
	var before := int(float(hunt.fear) / needs(sim) * 20.0)
	var cornered := _at_the_way_out(sim, u) and float(hunt.din) > 0.15  # just where you want it: noise behind it, quiet water ahead
	if cornered or float(hunt.din) > 0.12:  # hiding in the wrong corner it still gets fed up, only much slower
		hunt.quiet = 0.0
		if hunt.boss == "":
			hunt.fear = minf(needs(sim), float(hunt.fear) + sim.dt * (minf(1.6, 0.5 + float(hunt.din) * 1.6) if cornered else 0.32))
	else:
		hunt.quiet = float(hunt.quiet) + sim.dt
		if float(hunt.quiet) > 6.0:  # nothing to be scared of: it calms down, and may even slip back a pool
			hunt.fear = maxf(0.0, float(hunt.fear) - sim.dt * 0.4)
			if float(hunt.din) < 0.05 and float(hunt.quiet) > float(sim.rules.kraken_slips) and int(hunt.pool) > 0 and hunt.boss == "":
				_go_to(sim, int(hunt.pool) - 1, true)
				return
	if int(float(hunt.fear) / needs(sim) * 20.0) != before:
		sim.meta_version += 1
	_show_fear(sim)
	# Noise on every side makes it panic: it smashes the nearest horn.
	hunt.angry = float(hunt.angry) + sim.dt * (1.0 if loud > float(sim.rules.kraken_panic) else -0.5)
	if float(hunt.angry) > 9.0:
		hunt.angry = 0.0
		_smash(sim, u)
	hunt.angry = maxf(0.0, float(hunt.angry))
	hunt.slap = float(hunt.slap) - sim.dt
	if float(hunt.slap) <= 0.0:
		hunt.slap = 5.0
		_slap(sim, u)
	if float(hunt.fear) >= needs(sim) and hunt.boss == "":
		var boss := str(sim.rules.kraken_bosses[int(hunt.pool)])
		if boss != "":
			hunt.boss = boss  # comes with the next round, and until it is beaten nobody goes anywhere
			sim._events.append({"e": "kraken_ready", "x": u.x, "y": u.y})
			sim.meta_version += 1
		else:
			_go_to(sim, int(hunt.pool) + 1, false)


static func _at_the_way_out(sim: CoreSim, u: CoreUnit) -> bool:
	var way: Array = sim.island.pools.gaps[int(sim.hunt.pool)] if int(sim.hunt.pool) < 3 else [sim.island.pools.cage]
	return way.any(func(t: int) -> bool: return (sim.island.center_x(t) - u.x) ** 2 + (sim.island.center_y(t) - u.y) ** 2 < 2.6 * 2.6)


static func _swim(sim: CoreSim, u: CoreUnit, x: float, y: float, pace: float) -> void:
	var dx := x - u.x
	var dy := y - u.y
	var d := sqrt(dx * dx + dy * dy)
	if d < 0.1:
		return
	u.x += dx / d * minf(d, pace * sim.dt)
	u.y += dy / d * minf(d, pace * sim.dt)
	u.moving = true
	u.facing = atan2(dy, dx)


static func _go_to(sim: CoreSim, pool: int, back: bool) -> void:
	var hunt := sim.hunt
	var u := sim.kraken
	hunt.fear = 0.0 if not back else needs(sim) * 0.3
	hunt.quiet = 0.0
	hunt.angry = 0.0
	if pool > 3:
		hunt.caged = true
		var cage := int(sim.island.pools.cage)
		u.x = sim.island.center_x(cage)
		u.y = sim.island.center_y(cage)
		sim._events.append({"e": "kraken_caged", "x": u.x, "y": u.y})
	else:
		hunt.pool = pool
		if not back:
			hunt.waves = 0
			for p: Dictionary in sim.players.values():
				p.supplies += int(sim.rules.pool_supplies)
		var gap: Array = sim.island.pools.gaps[mini(2, pool - 1 if not back else pool)]
		if not gap.is_empty():
			u.x = sim.island.center_x(int(gap[0]))
			u.y = sim.island.center_y(int(gap[0]))
		sim._events.append({"e": "pool", "x": u.x, "y": u.y, "pool": pool, "back": back})
	u.wait = 0.0
	_show_fear(sim)
	sim.meta_version += 1


static func _smash(sim: CoreSim, u: CoreUnit) -> void:
	var nearest: CoreBuilding = null
	for b: CoreBuilding in sim.buildings.values():
		if b.spec.has("scares") and (nearest == null or (sim.island.center_x(b.tile) - u.x) ** 2 + (sim.island.center_y(b.tile) - u.y) ** 2 < (sim.island.center_x(nearest.tile) - u.x) ** 2 + (sim.island.center_y(nearest.tile) - u.y) ** 2):
			nearest = b
	if nearest != null:
		u.fighting = true
		sim._events.append({"e": "slam", "x": sim.island.center_x(nearest.tile), "y": sim.island.center_y(nearest.tile)})
		sim._hurt_building(nearest, float(sim.rules.kraken_smash))


## Squads right by the water get wet and fall over. It never really hurts anyone.
static func _slap(sim: CoreSim, u: CoreUnit) -> void:
	for f in sim.units:
		if f.spec.get("afloat", false) or f == u or f.dead or f.spec.get("flying", false) or f.spec.get("safe", false):
			continue
		if (f.x - u.x) ** 2 + (f.y - u.y) ** 2 < 1.7 * 1.7:
			sim._events.append({"e": "slam", "x": f.x, "y": f.y})
			for g in sim.units:
				if not g.spec.get("safe", false) and (g.x - f.x) ** 2 + (g.y - f.y) ** 2 < 0.9 * 0.9:
					g.stun = maxf(g.stun, 1.3)
			u.fighting = true
			return


## Which raiders come next: three kinds of round for each pool, over and over, and the boss when the pool is ready. Then the Queen.
static func next_wave(sim: CoreSim) -> Array:
	var hunt := sim.hunt
	if hunt.caged:
		hunt.final = true
		return sim.waves[12]
	var n := int(hunt.pool) * 3 + int(hunt.waves) % 3
	hunt.waves = int(hunt.waves) + 1
	var out: Array = sim.waves[n].duplicate()
	if hunt.boss != "":
		out.append({"kind": hunt.boss, "count": 1, "delay": 8.0})
	return out


static func end_wave(sim: CoreSim) -> void:
	if sim.hunt.boss != "" and not sim.hunt.caged:
		sim.hunt.boss = ""
		_go_to(sim, int(sim.hunt.pool) + 1, false)


## The last chain of the story: when the Queen is nearly beaten, it trusts you, and pulls her ship under by itself.
static func rescue(sim: CoreSim, queen: CoreUnit) -> void:
	if queen.dead or queen.hp > queen.max_hp * float(sim.rules.kraken_helps):
		return
	sim.kraken.x = queen.x
	sim.kraken.y = queen.y
	queen.dead = true
	sim._events.append({"e": "kraken_grab", "x": queen.x, "y": queen.y, "queen": true})


# ---------------------------------------------------------------- your own

## At the start of a round: how many boats the team's krakens will take. Young ones manage one every other round.
static func hungry(sim: CoreSim) -> void:
	sim.grabs = 0
	sim.held = false
	for p: Dictionary in sim.players.values():
		if not p.perks.get("kraken", {}).is_empty():
			var grown := int(p.perks.kraken.grown)
			sim.grabs += 1 if grown >= 2 or sim.wave % 2 == 0 else 0
			sim.grabs += 1 if grown >= 4 and sim.rng.below(2) == 0 else 0


## A boat on its way in: maybe this one. Never a boss's, and never the last raiders there are: a round is still a fight.
static func choose(sim: CoreSim, boat: Dictionary) -> void:
	if not sim.units.any(func(u: CoreUnit) -> bool: return not u.home) and not sim.boats.any(func(b: Dictionary) -> bool: return b != boat and not b.landed and not b.get("grabbed", false)):
		return
	if sim.grabs > 0 and not sim.unit_specs[boat.kind].has("boss") and sim.rng.below(100) < 45:
		sim.grabs -= 1
		boat.grabbed = true


static func pull_under(sim: CoreSim, boat: Dictionary) -> void:
	sim._events.append({"e": "kraken_grab", "x": boat.x, "y": boat.y, "queen": false})
	var ghost := CoreUnit.new()
	ghost.x = boat.x
	ghost.y = boat.y
	for i in int(boat.count):
		sim._pay_for_kill(ghost)
	sim.boats.erase(boat)
	sim.meta_version += 1
