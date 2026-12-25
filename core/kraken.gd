class_name CoreKraken
extends RefCounted
## The ship graveyard atoll: a ring of land round a lagoon of four pools, and a wild young kraken to herd into a cage. Foghorns are what it
## runs from. It really swims: away from noise, through the gaps, from pool to pool, during a round and between rounds. Once it is in the cage
## it is caught (Dan, 2026-12-25). sim.hunt = {pool (where it is), far (the farthest it has been), waves, boss, caged}. And the tame kraken later.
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
	sim.hunt = {"pool": pool, "far": pool, "waves": 0, "boss": "", "caged": false, "final": false, "angry": 0.0, "slap": 6.0, "pools": {}, "by_pool": [[], [], [], []], "water": {}}
	for p: Array in sim.island.pools.tiles:
		sim.hunt.pools[int(p[0])] = int(p[1])
		sim.hunt.by_pool[int(p[1])].append(int(p[0]))
	for t: int in sim.hunt.pools:
		sim.hunt.water[t] = true
	for gap: Array in sim.island.pools.gaps:
		for t: Variant in gap:
			sim.hunt.water[int(t)] = true
	var spots: Array = sim.hunt.by_pool[pool]
	var at: int = spots[0]
	for t: int in spots:  # where there is most room for its arms
		at = t if _room(sim, t) > _room(sim, at) else at
	var u := sim._add_unit("wild_kraken", sim.island.center_x(at), sim.island.center_y(at))
	u.post = at
	sim.kraken = u


static func noise(sim: CoreSim, x: float, y: float) -> float:
	var all := 0.0
	for b: CoreBuilding in sim.buildings.values():
		if b.spec.has("scares"):
			var d := sqrt((sim.island.center_x(b.tile) - x) ** 2 + (sim.island.center_y(b.tile) - y) ** 2)
			all += maxf(0.0, 1.0 - d / float(b.spec.scares))
	return all / nerve(sim)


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
	var here := sim.island.tile_at(u.x, u.y)
	if hunt.water.has(here) and (u.wait <= 0.0 or here == u.post):
		if u.wait <= 0.0:
			u.wait = 0.8
			u.done = _quietest(sim, u, here)
		if here != u.done:
			u.post = _toward(sim, here, u.done)
	var loud := noise(sim, u.x, u.y)
	_swim(sim, u, sim.island.center_x(u.post), sim.island.center_y(u.post), float(u.spec.speed) * (1.0 + minf(1.0, loud) * 0.7))
	if hunt.pools.has(here) and int(hunt.pools[here]) != int(hunt.pool):
		_reached(sim, int(hunt.pools[here]))
	var cage := int(sim.island.pools.cage)
	if (sim.island.center_x(cage) - u.x) ** 2 + (sim.island.center_y(cage) - u.y) ** 2 < 0.75 * 0.75:
		_catch(sim)
		return
	if sim.phase != CoreSim.FIGHT:
		return
	# Noise on every side makes it panic: it smashes the nearest horn.
	hunt.angry = maxf(0.0, float(hunt.angry) + sim.dt * (1.0 if loud > float(sim.rules.kraken_panic) else -0.5))
	if float(hunt.angry) > 9.0:
		hunt.angry = 0.0
		_smash(sim, u)
	hunt.slap = float(hunt.slap) - sim.dt
	if float(hunt.slap) <= 0.0:
		hunt.slap = 5.0
		_slap(sim, u)


## Where it would rather be: quiet water, not too far off, and a little more toward the open sea. After a few
## rounds in one pool it gets restless and goes on by itself, so a hunt always ends.
static func _quietest(sim: CoreSim, u: CoreUnit, here: int) -> int:
	var hunt := sim.hunt
	# New in a pool it feels safe there and would rather hide in a corner than leave. Every round it minds the noise more.
	var shy := float(sim.rules.kraken_shy[0]) - float(sim.rules.kraken_shy[1]) * float(hunt.waves) + (2.0 if int(hunt.waves) < 2 else 0.0)
	if noise(sim, u.x, u.y) < 0.06 and shy > 0.0:  # all quiet: it drifts about where it is
		var near: Array = hunt.by_pool[int(hunt.pool)].filter(func(t: int) -> bool: return sim._far(t, here) <= 3 and noise(sim, sim.island.center_x(t), sim.island.center_y(t)) < 0.1 and _room(sim, t) >= 6)
		return here if near.is_empty() or sim.rng.below(3) > 0 else near[sim.rng.below(near.size())]
	var steps := {here: 0}
	var line: Array = [here]
	var best := here
	var best_score := INF
	while not line.is_empty():
		var t: int = line.pop_front()
		var x := sim.island.center_x(t)
		var y := sim.island.center_y(t)
		var score := noise(sim, x, y) + int(steps[t]) * 0.02 - _room(sim, t) * 0.03
		if hunt.pools.has(t):
			score -= int(hunt.pools[t]) * (0.1 + maxf(0.0, -shy))
			if int(hunt.pools[t]) != int(hunt.pool):
				score += maxf(0.0, shy)
		else:
			score += maxf(0.0, shy) + 0.1  # it doesn't stop in a gap
		if t == int(sim.island.pools.cage):  # it smells of fish in there
			score += maxf(0.0, shy) + _room(sim, t) * 0.03 - 0.7 - noise(sim, x, y) * 0.6
		if score < best_score:
			best_score = score
			best = t
		if int(steps[t]) < 14:
			for d in 4:
				var next := sim.island.step_tile(t, d)
				if hunt.water.has(next) and not steps.has(next):
					steps[next] = int(steps[t]) + 1
					line.append(next)
	return best


## How many tiles round this one are water.
static func _room(sim: CoreSim, t: int) -> int:
	return range(9).filter(func(i: int) -> bool: return sim.hunt.water.has(t + (i / 3 - 1) * sim.island.size + i % 3 - 1)).size()


## The next tile on the way there through the water.
static func _toward(sim: CoreSim, here: int, goal: int) -> int:
	var from := {goal: 0}
	var line: Array = [goal]
	while not line.is_empty() and not from.has(here):
		var t: int = line.pop_front()
		for d in 4:
			var next := sim.island.step_tile(t, d)
			if sim.hunt.water.has(next) and not from.has(next):
				from[next] = int(from[t]) + 1
				line.append(next)
	for d in 4:
		var next := sim.island.step_tile(here, d)
		if from.has(next) and from.has(here) and int(from[next]) < int(from[here]):
			return next
	return here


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


## It swam into another pool by itself. The first time it gets that far, that is saved and pays.
static func _reached(sim: CoreSim, pool: int) -> void:
	var hunt := sim.hunt
	hunt.pool = pool
	hunt.angry = 0.0
	sim.meta_version += 1
	if pool <= int(hunt.far):
		return
	hunt.far = pool
	hunt.waves = 0
	hunt.boss = str(sim.rules.kraken_bosses[pool])  # a big wrecker turns up in the next round. The kraken doesn't wait for him
	for p: Dictionary in sim.players.values():
		p.supplies += int(sim.rules.pool_supplies)
	sim._events.append({"e": "pool", "x": sim.kraken.x, "y": sim.kraken.y, "pool": pool})


## The door falls shut.
static func _catch(sim: CoreSim) -> void:
	var cage := int(sim.island.pools.cage)
	sim.hunt.caged = true
	sim.kraken.x = sim.island.center_x(cage)
	sim.kraken.y = sim.island.center_y(cage)
	sim._events.append({"e": "kraken_caged", "x": sim.kraken.x, "y": sim.kraken.y})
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


## Which raiders come next: three kinds of round for each pool, over and over, and a big one after it got further. Then the Queen.
static func next_wave(sim: CoreSim) -> Array:
	var hunt := sim.hunt
	if hunt.caged:
		hunt.final = true
		return sim.waves[12]
	var n := int(hunt.far) * 3 + int(hunt.waves) % 3
	hunt.waves = int(hunt.waves) + 1
	var out: Array = sim.waves[n].duplicate()
	if hunt.boss != "":
		out.append({"kind": hunt.boss, "count": 1, "delay": 8.0})
		hunt.boss = ""
	return out


## When the Queen is nearly beaten it trusts you, and holds her ship still. Beating her is up to you: it never pulls a boss under (Dan).
static func rescue(sim: CoreSim, queen: CoreUnit) -> void:
	if queen.dead or sim.hunt.get("helped", false) or queen.hp > queen.max_hp * float(sim.rules.kraken_helps):
		return
	sim.hunt.helped = true
	queen.stun = float(sim.rules.kraken_holds)
	queen.hp -= queen.max_hp * float(sim.rules.kraken_squeeze)  # and it squeezes. The last blow is yours
	sim._events.append({"e": "kraken_grab", "x": queen.x, "y": queen.y, "queen": true, "holds": true, "t": queen.stun})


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


## A boat on its way in: maybe this one. Never the last raiders there are: a round is still a fight. A boss may lose his boat too, but he
## swims (Dan, 2026-12-25), see pull_under.
static func choose(sim: CoreSim, boat: Dictionary) -> void:
	if not sim.unit_specs[boat.kind].has("boss") and not sim.units.any(func(u: CoreUnit) -> bool: return not u.home) and not sim.boats.any(func(b: Dictionary) -> bool: return b != boat and not b.landed and not b.get("grabbed", false)):
		return
	if sim.grabs > 0 and sim.tick >= sim._kraken_rests and sim.rng.below(100) < 45:
		sim.grabs -= 1
		# Full for a while. The more friends play, the longer: their raiders come in more boats (Dan, 2026-12-25).
		sim._kraken_rests = sim.tick + roundi(float(sim.rules.kraken_rests[clampi(sim.players.size() - 1, 0, sim.rules.kraken_rests.size() - 1)]) / sim.dt)
		boat.grabbed = true


## The boat stops where it is and struggles, breaks in two, and goes down. It takes as long as it takes to enjoy.
static func pull_under(sim: CoreSim, boat: Dictionary) -> void:
	if not boat.has("held"):
		boat.held = 0.0
		sim._events.append({"e": "kraken_grab", "x": boat.x, "y": boat.y, "queen": false, "boat": boat.id, "t": float(sim.rules.kraken_takes), "color": _whose(sim)})
	boat.held += sim.dt
	if boat.held < float(sim.rules.kraken_takes):
		return
	if sim.unit_specs[boat.kind].has("boss"):  # he comes up on the beach, soaked and sore
		var x := sim.island.center_x(boat.tile)
		var y := sim.island.center_y(boat.tile)
		var boss := sim._add_unit(boat.kind, x, y)
		boss.max_hp = boss.hp * float(boat.tough)
		boss.hp = boss.max_hp * float(sim.rules.kraken_soaks)
		boss.stun = 1.5
		sim._events.append({"e": "swam", "x": x, "y": y, "kind": boat.kind})
		sim.boats.erase(boat)
		sim.meta_version += 1
		return
	var ghost := CoreUnit.new()
	ghost.x = boat.x
	ghost.y = boat.y
	for i in int(boat.count):
		sim._pay_for_kill(ghost)
	sim.boats.erase(boat)
	sim.meta_version += 1


static func _whose(sim: CoreSim) -> int:
	for p: Dictionary in sim.players.values():
		if not p.perks.get("kraken", {}).is_empty():
			return int(p.color)
	return 0


## Your own kraken shows itself now and then: here, there, and then beside a boat.
static func peek(sim: CoreSim) -> void:
	if not sim.players.values().any(func(p: Dictionary) -> bool: return not p.perks.get("kraken", {}).is_empty()) or not sim.lawn.is_empty() or not sim.hunt.is_empty():
		return
	sim._peek -= sim.dt
	if sim._peek > 0.0:
		return
	sim._peek = 6.0 + sim.rng.unit() * 5.0
	if sim._lane.is_empty():
		sim._lane = CoreShip.way_round(sim.island)
	var at := CoreShip.spot(sim.island, sim._lane, sim.rng.unit() * TAU)
	sim._events.append({"e": "kraken_peek", "x": at[0], "y": at[1], "color": _whose(sim)})


## How brave it is. More friends bring more foghorns, so each one scares it less.
static func nerve(sim: CoreSim) -> float:
	return float(sim.rules.kraken_nerve[clampi(sim.players.size() - 1, 0, sim.rules.kraken_nerve.size() - 1)])
