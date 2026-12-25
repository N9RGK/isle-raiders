class_name CoreFox
extends RefCounted
## The fairy fox and her forest: a game of tag, sleepy mushrooms, brambles that creep, and three bosses with tricks.


## She runs about during a round. Come at her from two sides and she's caught.
static func let_out(sim: CoreSim) -> void:
	var spots: Array = range(sim.island.level.size()).filter(func(t: int) -> bool: return sim.can_stand(t))
	var t: int = spots[sim.rng.below(spots.size())]
	var u := sim._add_unit("fairy_fox", sim.island.center_x(t), sim.island.center_y(t))
	u.course = float(sim.rules.fox_stays)
	u.post = t
	sim._events.append({"e": "fox", "x": u.x, "y": u.y})


static func step(sim: CoreSim, u: CoreUnit) -> void:
	u.moving = false
	u.course -= sim.dt
	u.wait -= sim.dt
	if u.course <= 0.0 or sim.phase != CoreSim.FIGHT:
		u.dead = true
		u.away = true
		sim._events.append({"e": "gone", "id": u.id})
		return
	var near := {}
	for s in sim.squads:
		for m in s.members:
			if (m.x - u.x) ** 2 + (m.y - u.y) ** 2 < 1.25 * 1.25:
				near[s.id] = s
	if near.size() >= 2:
		_caught(sim, u, near.values()[sim.rng.below(near.size())])
		return
	var here := sim.island.tile_at(u.x, u.y)
	if u.wait <= 0.0 or here == u.post:
		u.wait = 1.6
		var best := -99.0
		for i in 14:  # the farthest of a few places from everyone who might grab her
			var t := sim.rng.below(sim.island.level.size())
			if not sim.can_stand(t):
				continue
			var score := 9.0
			for s in sim.squads:
				for m in s.members.slice(0, 1):
					score = minf(score, sqrt((m.x - sim.island.center_x(t)) ** 2 + (m.y - sim.island.center_y(t)) ** 2))
			if score > best:
				best = score
				u.post = t
	sim._follow(u, sim.nav.field_to("fox%d" % u.post, [u.post], true))


static func _caught(sim: CoreSim, u: CoreUnit, by: CoreSquad) -> void:
	u.dead = true
	u.away = true
	for p: Dictionary in sim.players.values():
		p.supplies += int(sim.rules.fox_treat)
	sim._events.append({"e": "fox_caught", "x": u.x, "y": u.y, "pay": int(sim.rules.fox_treat)})
	sim._events.append({"e": "gone", "id": u.id})
	sim.meta_version += 1
	if by.base == "" and not by.kind in ["dragon", "my_giant"]:
		var animals: Array = sim.unit_specs.keys().filter(func(k: String) -> bool: return sim.unit_specs[k].has("pack") and k != "bunny")
		by.base = by.kind
		by.treat = true
		CoreAnimals.shift(sim, by, animals[sim.rng.below(animals.size())])


## Rooted to the spot, but every so often it puts out another one, closer to what it wants.
static func step_bramble(sim: CoreSim, u: CoreUnit) -> void:
	u.wait -= sim.dt
	u.fighting = false
	u.call_wait += sim.dt
	if sim._pending_boats.is_empty() and sim.boats.is_empty() and not sim.units.any(func(f: CoreUnit) -> bool: return not f.home and f.kind != "bramble"):
		u.course += sim.dt
		if u.course > 30.0:  # with nobody left to look after them they wither, so a round always ends
			u.hp -= u.max_hp * 0.05 * sim.dt
			u.dead = u.hp <= 0.0
			u.call_wait = 0.0
	var home := sim._some_house()
	if not sim.buildings.has(home):
		return
	var gap := sqrt((sim.island.center_x(home) - u.x) ** 2 + (sim.island.center_y(home) - u.y) ** 2)
	if u.wait <= 0.0:
		var near := sim._nearest(u.x, u.y, 0.75, true)
		if near != null or gap < 1.25:
			u.wait = float(u.spec.cooldown)
			u.fighting = true
			if near != null:
				sim._hurt_crowd(near, float(u.spec.damage))
			else:
				sim._hurt_building(sim.buildings[home], float(u.spec.damage))
	if gap >= 1.25 and u.call_wait >= float(u.spec.spreads):
		u.call_wait = 0.0
		var all := sim.units.filter(func(f: CoreUnit) -> bool: return f.kind == "bramble")
		if all.size() < int(u.spec.most):
			var field := sim.nav.field_to("house", [home], false)
			var to := field[sim.island.tile_at(u.x, u.y)]
			if to >= 0 and not sim.buildings.has(to) and not all.any(func(f: CoreUnit) -> bool: return sim.island.tile_at(f.x, f.y) == to):
				var v := sim._add_unit("bramble", sim.island.center_x(to), sim.island.center_y(to))
				v.hp = v.max_hp * 0.6
				sim._wave_foes += 1
				sim._events.append({"e": "risen", "x": v.x, "y": v.y})


## Brambles creep in from the beach at the start of a round.
static func plant(sim: CoreSim, many: int) -> void:
	for i in many:
		var spot: Array = sim.island.landings[sim.rng.below(sim.island.landings.size())]
		if sim.buildings.has(spot[0]):
			continue
		sim._add_unit("bramble", sim.island.center_x(spot[0]), sim.island.center_y(spot[0]))
		sim._wave_foes += 1


## The Toad Baron jumps on the thickest crowd. The spot is marked first.
static func leap(sim: CoreSim, u: CoreUnit) -> bool:
	var how: Dictionary = u.spec.leap
	if u.mode == "leap":
		u.done += 1
		var t := clampf(u.done * sim.dt / float(how.warning), 0.0, 1.0)
		if t >= 1.0:
			u.x = u.strip.x
			u.y = u.strip.y
			u.mode = ""
			u.call_wait = 0.0
			sim._events.append({"e": "stomp", "x": u.x, "y": u.y, "r": float(how.radius)})
			for f in sim.units:
				if f.home and not f.spec.get("flying", false) and sim._distance(u, f) < float(how.radius):
					sim._hurt_crowd(f, float(how.damage))
					f.stun = maxf(f.stun, 1.0)
		elif t > 0.45:
			u.x = lerpf(u.x, u.strip.x, 0.12)
			u.y = lerpf(u.y, u.strip.y, 0.12)
		u.down = t > 0.45 and t < 1.0
		return true
	u.down = false
	u.call_wait += sim.dt
	if u.call_wait < float(how.every):
		return false
	var spots := sim.squads.filter(func(s: CoreSquad) -> bool: return not s.members.is_empty() and s.kind != "dragon")
	if spots.is_empty():
		return false
	var at: CoreUnit = spots[sim.rng.below(spots.size())].members[0]
	u.mode = "leap"
	u.done = 0
	u.target = null
	u.strip = {"x": at.x, "y": at.y}
	sim._events.append({"e": "aim", "id": 0, "x": at.x, "y": at.y, "r": float(how.radius), "wait": float(how.warning), "leap": true})
	return true


## The twins: hit one, and it may turn out to be the other.
static func swap(sim: CoreSim, u: CoreUnit) -> void:
	if sim.rng.below(100) >= int(u.spec.swaps):
		return
	for f in sim.units:
		if f != u and f.kind == u.kind and not f.dead:
			var x := u.x
			var y := u.y
			u.x = f.x
			u.y = f.y
			f.x = x
			f.y = y
			u.target = null
			f.target = null
			sim._events.append({"e": "swap", "x": x, "y": y, "x2": u.x, "y2": u.y})
			return
