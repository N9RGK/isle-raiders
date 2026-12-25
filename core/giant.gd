class_name CoreGiant
extends RefCounted
## The giant: first a boss who comes back again and again and then gives up, later a squad of one who fights for you.


## visit: {leaves: how much of his health he can lose before he wanders off, stays: seconds}. {} means he fights to the end.
static func call_in(sim: CoreSim, visit: Dictionary, tough: float) -> void:
	var spots: Array = sim.island.landings.filter(func(l: Array) -> bool: return not sim.buildings.has(l[0]))
	var spot: Array = spots[sim.rng.below(spots.size())]
	var u := sim._add_unit("hill_giant", sim.island.center_x(spot[0]), sim.island.center_y(spot[0]))
	u.hp *= maxf(0.3, tough)
	u.max_hp = u.hp
	u.angry = visit.is_empty()
	u.beach = false
	u.course = float(visit.get("stays", 9999.0))
	u.strip = visit
	u.call_wait = float(u.spec.first_wait)
	sim.giant = u
	sim._wave_foes += 1
	sim._events.append({"e": "giant", "x": u.x, "y": u.y, "angry": u.angry})
	sim.meta_version += 1


## Boulders from over the hill, before anyone has seen him: volleys of them.
static func throw_from_afar(sim: CoreSim) -> void:
	if sim.volleys <= 0:
		return
	sim.volley_wait -= sim.dt
	if sim.volley_wait <= 0.0:
		sim.volleys -= 1
		sim.volley_wait = 6.0
		_throw(sim, 1 + sim.wave / 2, 0)


static func _throw(sim: CoreSim, stones: int, from: int) -> void:
	var u := CoreUnit.new()
	u.id = from
	u.spec = sim.unit_specs.hill_giant
	sim._take_aim(u, stones)


static func step(sim: CoreSim, u: CoreUnit) -> void:
	u.wait -= sim.dt
	u.moving = false
	u.fighting = false
	var a_second := u.max_hp / float(u.spec.lasts)
	u.hurt_room = minf(a_second, u.hurt_room + a_second * sim.dt)
	if not u.angry:
		u.course -= sim.dt
		if u.beach or u.course <= 0.0 or u.hp < u.max_hp * (1.0 - float(u.strip.leaves)):
			_wander_off(sim, u)
			return
	u.call_wait -= sim.dt
	if u.call_wait <= 0.0:
		u.call_wait = float(u.spec.fire_every)
		if sim._nearest(u.x, u.y, 1.7, true) != null:
			stomp(sim, u)
		else:
			_throw(sim, 1 + (1 if u.angry and u.hp < u.max_hp * 0.5 else 0), u.id)
	sim._step_foe(u)


static func _wander_off(sim: CoreSim, u: CoreUnit) -> void:
	if not u.beach:
		u.beach = true
		u.target = null
		u.course = 14.0  # he gets away in the end, whoever stands in his way
		sim._events.append({"e": "giant_tired", "x": u.x, "y": u.y})
	var goals: Array = sim.island.landings.map(func(l: Array) -> int: return l[0]).filter(func(t: int) -> bool: return not sim.buildings.has(t))
	var here := sim.island.tile_at(u.x, u.y)
	if here in goals or u.course <= 0.0 or sim._follow(u, sim.nav.field_to("giant_home", goals, false)) < 0:
		u.dead = true
		u.away = true
		sim.giant = null
		sim._events.append({"e": "gone", "id": u.id})


## Everyone near him falls over. For either side.
static func stomp(sim: CoreSim, u: CoreUnit) -> void:
	var how: Dictionary = u.spec.stomp
	for f in sim.units:
		if f.home != u.home and not f.dead and not f.under and not f.spec.get("flying", false) and not f.spec.get("afloat", false) and sim._distance(u, f) < float(how.radius):
			f.stun = maxf(f.stun, float(how.seconds) * (0.4 if f.spec.has("boss") else 1.0))
			if f.home:
				sim._hurt_crowd(f, float(how.damage))
			else:
				sim._hurt(f, float(how.damage), u.squad)
				if f.spec.has("calls"):
					f.call_wait = minf(f.call_wait, -4.0)  # his bell needs a moment too
	sim._events.append({"e": "stomp", "x": u.x, "y": u.y, "r": float(how.radius)})


## Beaten, he sits down with a thud and tells you about his lawn. Nobody hurts him any more.
static func calm(sim: CoreSim) -> void:
	var u := sim.giant
	u.hp = u.max_hp
	u.home = true
	u.angry = false
	u.down = true
	u.fighting = false
	sim._glows.clear()
	for f in sim.units:
		if f.target == u:
			f.target = null
		if f.chase == u:
			f.chase = null
	sim._pay_for_kill(u)
	for s in sim.squads:
		if not s.members.is_empty():
			sim._did_well(s, int(u.spec.deeds))
	sim.meta_version += 1
	sim._events.append({"e": "giant_calm", "x": u.x, "y": u.y})


## Yours: walks straight over walls, swings at everybody in front of him, and stomps when told or, on auto, when a crowd is near.
static func step_mine(sim: CoreSim, u: CoreUnit) -> void:
	var s := u.squad
	u.wait -= sim.dt
	s.wait = maxf(0.0, s.wait - sim.dt)
	u.moving = false
	u.fighting = false
	if s.netted > 0.0:
		u.target = null
		return
	if s.auto and s.wait <= 0.0 and sim.tick % 10 == 0:
		var near := sim.units.filter(func(f: CoreUnit) -> bool: return not f.home and not f.dead and not f.spec.get("flying", false) and sim._distance(u, f) < float(u.spec.stomp.radius)).size()
		if near >= 3:
			order_stomp(sim, s)
	var post_x := sim.island.center_x(s.tile)
	var post_y := sim.island.center_y(s.tile)
	if u.target != null and (u.target.dead or u.target.under or sim._distance(u, u.target) > 1.8):
		u.target = null
	if u.target == null and (sim.tick + u.id) % 4 == 0:
		if not sim.island.lawn.is_empty():
			sim._only_row = s.tile / sim.island.size
		u.target = sim._nearest(u.x, u.y, float(u.spec.aggro), false)
		sim._only_row = -1
	if u.target != null:
		if sim._distance(u, u.target) <= float(u.spec.range):
			sim._swing(u)
			return
		if (u.target.x - post_x) ** 2 + (u.target.y - post_y) ** 2 < 1.6 * 1.6:
			sim._walk_to(u, u.target.x, u.target.y)
			return
	var here := sim.island.tile_at(u.x, u.y)
	if here != s.tile:
		var next := sim.nav.stride_to(s.tile)[here]
		if next >= 0:
			sim._walk_to(u, sim.island.center_x(next), sim.island.center_y(next))
			return
	sim._walk_to(u, post_x, post_y)


static func order_stomp(sim: CoreSim, s: CoreSquad) -> String:
	if s.members.is_empty():
		return "your giant has fallen"
	if s.wait > 0.0:
		return "he needs a moment"
	s.wait = float(s.members[0].spec.stomp.every)
	stomp(sim, s.members[0])
	sim.meta_version += 1
	return ""
