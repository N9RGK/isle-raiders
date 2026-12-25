class_name CoreTimber
extends RefCounted
## The lumber camp. Giant trees stand round the sawmill, half cut through. When enough raiders walk where one would fall, the lumberjacks
## let it go: TIMBER! It flattens the raiders under it, and nobody else. New ones stand there again in the next round.

const LONG := 3.3
const WIDE := 0.55


static func begin(sim: CoreSim, how: Dictionary) -> void:
	sim.timber = {"spots": {}, "falling": []}
	sim._rebuild_buckets()
	var mill := sim._some_house()
	var free: Array = range(sim.island.level.size()).filter(func(t: int) -> bool: return sim.why_not_build(t) == "" and sim._far(t, mill) in [2, 3, 4, 5] and not sim.island.landings.any(func(l: Array) -> bool: return l[0] == t))
	for n in int(how.trees):
		var best := -1
		var best_way := 0
		var best_score := -INF
		for t: int in free:
			var near := 99
			for other: int in sim.timber.spots:
				near = mini(near, sim._far(t, other))
			if near < 3:
				continue
			for dir in 4:
				var a := t
				var room := 0
				for i in 3:  # along level ground, away from the mill
					var b := sim.island.step_tile(a, dir)
					if b < 0 or sim.island.level[b] != sim.island.level[t] or sim.buildings.has(b):
						break
					room += 1
					a = b
				var score := room * 2.0 + sim._far(a, mill) - sim._far(t, mill) + mini(near, 5) + sim.rng.unit()
				if room >= 2 and score > best_score:
					best_score = score
					best = t
					best_way = dir
		if best < 0:
			break
		sim.timber.spots[best] = best_way
		sim._add_building("giant_tree", best)


static func step(sim: CoreSim) -> void:
	for f: Dictionary in sim.timber.falling:
		f.t -= sim.dt
		if f.t <= 0.0:
			for u: CoreUnit in _under(sim, f.x, f.y, f.way):
				sim._hurt(u, float(sim.rules.timber.boss if u.spec.has("boss") else sim.rules.timber.damage))
				if not u.spec.has("boss"):
					u.stun = maxf(u.stun, float(sim.rules.timber.stun))
	sim.timber.falling = sim.timber.falling.filter(func(f: Dictionary) -> bool: return f.t > 0.0)
	if sim.tick % 4 != 0 or not sim.timber.falling.is_empty():  # one at a time, so there is something to see
		return
	for t: int in sim.timber.spots:
		if not sim.buildings.has(t) or sim.buildings[t].kind != "giant_tree":
			continue
		var x := sim.island.center_x(t)
		var y := sim.island.center_y(t)
		var there := _under(sim, x, y, sim.timber.spots[t])
		if there.size() >= int(sim.rules.timber.few) or there.any(func(u: CoreUnit) -> bool: return u.spec.has("big")):
			sim.buildings.erase(t)
			sim._buildings_changed()
			sim.timber.falling.append({"x": x, "y": y, "way": sim.timber.spots[t], "t": float(sim.rules.timber.falls)})
			sim._events.append({"e": "timber", "tile": t, "dir": sim.timber.spots[t], "t": float(sim.rules.timber.falls)})
			return


static func _under(sim: CoreSim, x: float, y: float, way: int) -> Array:
	var dx: int = CoreIsland.DX[way]
	var dy: int = CoreIsland.DY[way]
	return sim.units.filter(func(u: CoreUnit) -> bool:
		if u.home or u.dead or u.spec.get("afloat", false) or u.spec.get("flying", false):
			return false
		var along := (u.x - x) * dx + (u.y - y) * dy
		return along > 0.2 and along < LONG and absf((u.x - x) * dy) + absf((u.y - y) * dx) < WIDE)


## Between rounds they set up new ones, wherever nobody has built or is standing.
static func end_wave(sim: CoreSim) -> void:
	for t: int in sim.timber.spots:
		if not sim.buildings.has(t) and not sim.squads.any(func(s: CoreSquad) -> bool: return s.tile == t):
			sim._add_building("giant_tree", t)
