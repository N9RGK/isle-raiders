class_name CoreGrail
extends RefCounted
## King Arthur and the Black Baron's castle. sim.grail: {} or {part, rams, taking, state, by, wait, first_half}.
## Part 1: guard the great ram while it is built. Part 2: walk the king's rams to the gates. Part 3: take the four towers and the keep, then
## hold the castle, and carry the Grail to Arthur. state (part 3): "locked", "found", "loose" (the Baron is beaten), "carried" or "given".


static func make_island(size: int, seed_value: int, part: int, gates: int) -> CoreIsland:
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
		isle.level[t] = 1 if not edge and (x * x + y * y) * 10 + rng.below(60) < (c - 1) * (c - 1) * 10 + 50 else 0
		if part == 2 and absi(x) <= c - 2 and y >= -2 and y <= 3 or part == 3 and absi(x) <= 6 and absi(y) <= 6 and absi(x) + absi(y) <= 10:
			isle.level[t] = 1
	isle._smooth(1)
	if part == 2:  # the castle has the whole north side, and its back is a cliff in the sea
		for t in size * size:
			if isle.level[t] > 0 and t / size - c <= -2:
				isle.level[t] = 2
		for x: int in gate_columns(size, gates):
			isle.ramp[(c - 1) * size + x] = 3
	else:
		for y in range(-4, 5):
			for x in range(-4, 5):
				isle.level[(c + y) * size + c + x] = 2
		for dir in 4:
			isle.ramp[(c - CoreIsland.DY[dir] * 5) * size + c - CoreIsland.DX[dir] * 5] = dir
	isle._find_landings()
	return isle


static func gate_columns(size: int, gates: int) -> Array:
	var c := size / 2
	return [[c], [c - 3, c + 3], [c - 4, c, c + 4]][clampi(gates, 1, 3) - 1]


## One gate and one ram for every two players.
static func gates_for(players: int) -> int:
	return clampi(ceili(players / 2.0), 1, 3)


static func begin(sim: CoreSim, how: Dictionary) -> void:
	var part := int(how.part)
	sim.grail = {"part": part, "rams": [], "taking": {}, "state": "locked" if part == 3 else "", "by": -1, "wait": 0.0, "first_half": int(how.get("first_half", 0)), "took": 0}
	var n := sim.island.size
	var c := n / 2
	if part == 1:
		var home := sim._some_house()
		var spot := sim._free_tile_near(home)
		sim._add_unit("arthur", sim.island.center_x(spot), sim.island.center_y(spot))
		return
	if part == 2:
		for i in 3:  # first, because squads come ashore beside the first building there is
			sim._add_building("king_tent", (c + 3) * n + c - 4 + i * 4)
		var gates := gate_columns(n, gates_for(sim._coming))
		for x in n:
			var t := (c - 2) * n + x
			if sim.island.level[t] == 0:
				continue
			var kind := "castle_wall"
			if x in gates:
				kind = "castle_gate"
			elif gates.any(func(g: int) -> bool: return absi(g - x) == 2) or sim.island.level[t - 1] == 0 or sim.island.level[t + 1] == 0:
				kind = "castle_tower"
			sim._add_building(kind, t)
		sim._add_building("castle_keep", (c - 5) * n + c)
		for x: int in gates:
			_add_ram(sim, (c - 2) * n + x, x + 0.5, c + 1.5)
	else:
		for x: int in [-2, 2]:
			sim._add_building("king_tent", (c + 6) * n + c + x)
		for y in range(-4, 5):
			for x in range(-4, 5):
				if maxi(absi(x), absi(y)) != 4 or x == 0 or y == 0:
					continue
				sim._add_building("castle_tower" if absi(x) == 4 and absi(y) == 4 else "castle_wall", (c + y) * n + c + x)
		sim._add_building("castle_keep", c * n + c)
		_add_ram(sim, c * n + c, c + 0.5, c + 6.5)
	sim._add_unit("arthur", c + 1.4, c + (1.6 if part == 2 else 6.6))
	for b: CoreBuilding in sim.buildings.values():  # more players hit harder and more often
		if b.kind in ["castle_gate", "castle_keep"]:
			b.max_hp = float(b.spec.hp) * (float(sim.rules.grail.keep) if part == 3 else 1.0)
			b.hp = b.max_hp


static func _add_ram(sim: CoreSim, goal: int, x: float, y: float) -> void:
	var u := sim._add_unit("kings_ram", x, y)
	u.post = goal
	u.facing = -PI / 2
	sim.grail.rams.append(u)


## The castle is the Baron's until it is taken: nobody else builds there.
static func theirs(sim: CoreSim, tile: int) -> bool:
	if sim.grail.is_empty() or int(sim.grail.part) == 1:
		return false
	return sim.island.level[tile] == 2 and (int(sim.grail.part) == 2 or sim.grail.state == "locked")


static func _towers(sim: CoreSim) -> Array:
	return sim.buildings.keys().filter(func(t: int) -> bool: return sim.buildings[t].kind == "castle_tower")


static func gates_left(sim: CoreSim) -> Array:
	return sim.buildings.keys().filter(func(t: int) -> bool: return sim.buildings[t].kind == "castle_gate")


## Out of the castle they come: through a gate, or from a tower that is still theirs.
static func sally(sim: CoreSim, kind: String, count: int, tough: float) -> void:
	var n := sim.island.size
	var c := n / 2
	var from := c * n + c
	if int(sim.grail.part) == 2:
		var gates := gates_left(sim)
		var x: int = gates[sim.rng.below(gates.size())] % n if not gates.is_empty() else gate_columns(n, gates_for(sim._coming))[0]
		from = (c - 1) * n + x
	elif sim.grail.state == "locked":
		var left := _towers(sim)
		if not left.is_empty():
			from = left[sim.rng.below(left.size())]
		var x := from % n - c
		var y := from / n - c
		from = (c + y - signi(y)) * n + c + x - signi(x) if x != 0 else (c + 1) * n + c
	for i in count:
		var u := sim._add_unit(kind, sim.island.center_x(from) + sim.rng.unit() * 0.6 - 0.3, sim.island.center_y(from) + sim.rng.unit() * 0.6 - 0.3)
		u.hp *= tough
		u.max_hp = u.hp
	sim._events.append({"e": "sally", "tile": from})
	if sim.unit_specs[kind].has("boss"):
		sim._events.append({"e": "boss", "kind": kind})


static func step(sim: CoreSim) -> void:
	if int(sim.grail.part) == 1:
		return
	if sim.phase == CoreSim.FIGHT:
		_shoot_from_walls(sim)
	if int(sim.grail.part) == 3:
		if sim.grail.state == "locked":
			_take_towers(sim)
		else:
			_carry(sim)


static func _shoot_from_walls(sim: CoreSim) -> void:
	var how: Dictionary = sim.rules.grail.shots
	for t: int in _towers(sim):
		var b: CoreBuilding = sim.buildings[t]
		b.wait -= sim.dt
		if b.wait > 0.0:
			continue
		b.wait = 0.3
		var x := sim.island.center_x(t)
		var y := sim.island.center_y(t)
		var u := sim._nearest(x, y, float(how.range), true)
		if u != null:
			b.wait = float(how.every) * (0.85 + sim.rng.unit() * 0.3)
			var flight := 0.3 + sqrt((u.x - x) ** 2 + (u.y - y) ** 2) * 0.1
			sim._hits.append({"t": flight, "unit": u, "damage": float(how.damage), "splash": float(how.splash), "foe": true})
			sim._events.append({"e": "shot", "k": "bolt", "x": x, "y": y, "h": 1.35, "to": u.id, "t": flight})


## A stone against the castle. It keeps a tower quiet for a while, and gates and towers give way in the end. In part 3 the towers are worth more whole.
static func hurt(sim: CoreSim, b: CoreBuilding, damage: float) -> void:
	sim._events.append({"e": "knock", "tile": b.tile})
	if b.kind == "castle_tower":
		b.wait = maxf(b.wait, 4.0)
		if int(sim.grail.part) == 3:
			return
	elif b.kind != "castle_gate" and not (b.kind == "castle_keep" and int(sim.grail.part) == 3 and _towers(sim).is_empty()):
		return
	b.hp -= damage
	sim.meta_version += 1
	if b.hp <= 0.0:
		_give_way(sim, b)


static func _give_way(sim: CoreSim, b: CoreBuilding) -> void:
	if not sim.buildings.has(b.tile):
		return
	if b.kind == "castle_keep":
		_find(sim)
		return
	sim.buildings.erase(b.tile)
	sim._buildings_changed()
	sim._events.append({"e": "gate_down" if b.kind == "castle_gate" else "fell", "tile": b.tile, "kind": b.kind})
	if b.kind == "castle_gate" and gates_left(sim).is_empty():
		_call_keeper(sim)


## The last gate is open, so the Gatekeeper steps out, and with him it ends.
static func _call_keeper(sim: CoreSim) -> void:
	if sim.grail.state == "open":
		return
	sim.grail.state = "open"
	var last: Array = sim.waves[-1]
	var boss: Array = last.filter(func(g: Dictionary) -> bool: return sim.unit_specs[g.kind].has("boss"))
	var now := maxi(1, sim.wave)
	if now >= sim.waves.size() and sim.phase == CoreSim.FIGHT:
		return  # he is on his way already
	if sim.phase == CoreSim.FIGHT:
		var scale := float(sim.rules.foe_scale[clampi(sim.players.size() - 1, 0, sim.rules.foe_scale.size() - 1)]) * sim._foe_scale * (float(sim.rules.alone_on_a_trip) if sim.players.size() == 1 else 1.0)
		for g: Dictionary in boss:
			sim._pending_boats.append({"kind": g.kind, "count": 1, "delay": 3.0, "tough": maxf(0.3, pow(scale, float(sim.rules.boss_growth)) * sim._boss_power), "from": "castle"})
			sim._wave_foes += 1
		sim.waves = sim.waves.slice(0, now)
	else:
		sim.waves = sim.waves.slice(0, sim.wave) + [last]
	sim.meta_version += 1


## Stand beside a tower with no knight near, and it is yours. It shoots for you from then on.
static func _take_towers(sim: CoreSim) -> void:
	if sim.tick % 4 != 0 or sim.phase == CoreSim.PREP:
		return
	for t: int in _towers(sim):
		var x := sim.island.center_x(t)
		var y := sim.island.center_y(t)
		var friend := sim.units.any(func(u: CoreUnit) -> bool: return u.squad != null and not u.spec.get("flying", false) and (u.x - x) ** 2 + (u.y - y) ** 2 < 1.75 ** 2)
		if not friend or sim._nearest(x, y, 1.9, false) != null:
			sim.grail.taking.erase(t)
			continue
		sim.grail.taking[t] = float(sim.grail.taking.get(t, 0.0)) + sim.dt * (4.0 if sim.phase == CoreSim.FIGHT else 2.0)  # between rounds it takes longer
		if sim.grail.taking[t] >= float(sim.rules.grail.takes):
			_take(sim, t)


static func _take(sim: CoreSim, t: int) -> void:
	sim.grail.taking.erase(t)
	sim.grail.took = sim.wave
	sim.buildings.erase(t)
	sim._add_building("our_tower", t)
	sim._events.append({"e": "tower_taken", "tile": t, "left": _towers(sim).size()})


## There it is! Every squad that fell stands up again, and the castle is ours to hold.
static func _find(sim: CoreSim) -> void:
	var n := sim.island.size
	var keep := n / 2 * n + n / 2
	for t: int in _towers(sim):
		_take(sim, t)
	sim.grail.state = "found"
	for t: int in sim.buildings.keys():
		if sim.buildings[t].kind == "castle_wall":
			sim.buildings.erase(t)
			sim._add_building("keep_wall", t)
	sim.buildings.erase(keep)
	sim._add_building("grail_hall", keep)
	bless(sim)
	# What is left of the first half is skipped: the Baron comes back at once.
	var half := int(sim.grail.first_half)
	if sim.wave < half:
		sim.waves = sim.waves.slice(0, maxi(1, sim.wave)) + sim.waves.slice(half)
	sim._events.append({"e": "grail", "tile": keep})
	sim.meta_version += 1


static func bless(sim: CoreSim) -> void:
	for s in sim.squads:
		if s.tile < 0:
			continue
		s.beaten = false
		while s.members.size() < sim.squad_size(s):
			sim._add_member(s, sim.island.center_x(s.tile), sim.island.center_y(s.tile))
		for m in s.members:
			m.hp = m.max_hp
			m.fleeing = false


## The Baron is beaten. Somebody takes the Grail to Arthur, and he keeps it. If nobody does, he comes and gets it himself.
static func _carry(sim: CoreSim) -> void:
	var g := sim.grail
	if not g.state in ["loose", "carried", "given"]:
		return
	g.wait += sim.dt
	var arthur := _arthur(sim)
	if g.state == "given" or arthur == null:
		return
	var hall := sim._some_house() if not sim.buildings.values().any(func(b: CoreBuilding) -> bool: return b.kind == "grail_hall") else sim.island.size / 2 * sim.island.size + sim.island.size / 2
	if g.state == "loose":
		var x := sim.island.center_x(hall)
		var y := sim.island.center_y(hall)
		for u in sim.units:
			if u.squad != null and not u.spec.get("flying", false) and not u.dead and (u.x - x) ** 2 + (u.y - y) ** 2 < 1.6 ** 2:
				g.state = "carried"
				g.wait = 0.0
				g.by = u.squad.id
				sim._events.append({"e": "grail_taken", "squad": g.by})
				sim.meta_version += 1
				break
		if g.state == "loose" and (arthur.x - x) ** 2 + (arthur.y - y) ** 2 < 1.3 ** 2:
			_give(sim, arthur)
	else:
		var s := sim.squad_by_id(int(g.by))
		if s == null or s.members.is_empty():
			g.state = "loose"
			sim.meta_version += 1
		elif s.members.any(func(m: CoreUnit) -> bool: return (m.x - arthur.x) ** 2 + (m.y - arthur.y) ** 2 < 1.2 ** 2):
			_give(sim, arthur)


static func _give(sim: CoreSim, arthur: CoreUnit) -> void:
	sim.grail.state = "given"
	sim.grail.by = -1
	sim.grail.wait = 0.0
	arthur.moving = false
	sim._events.append({"e": "grail_given", "x": arthur.x, "y": arthur.y, "id": arthur.id})
	sim.meta_version += 1


static func _arthur(sim: CoreSim) -> CoreUnit:
	for u in sim.units:
		if u.kind == "arthur":
			return u
	return null


## Called when every raider of a wave is gone. True while there is something left to do before it counts as over.
static func holds(sim: CoreSim) -> bool:
	if int(sim.grail.part) != 3 or sim.wave < sim.waves.size() or sim.grail.state == "locked":
		return false
	if sim.grail.state == "found":
		sim.grail.state = "loose"
		sim.grail.wait = 0.0
		sim._events.append({"e": "grail_loose"})
		sim.meta_version += 1
	return sim.grail.state != "given" or sim.grail.wait < float(sim.rules.grail.cheer)


## Arthur's own people help too, so the castle always falls in the end.
static func end_wave(sim: CoreSim) -> void:
	if int(sim.grail.part) == 2:
		for t: int in gates_left(sim):
			var b: CoreBuilding = sim.buildings[t]
			sim._events.append({"e": "kings_stone", "tile": t})
			hurt(sim, b, b.max_hp * float(sim.rules.grail.stone) if sim.wave < sim.waves.size() - 1 else b.max_hp)
	elif int(sim.grail.part) == 3 and sim.grail.state == "locked":
		var left := _towers(sim)
		if sim.wave >= int(sim.grail.first_half):
			_find(sim)
		elif not left.is_empty() and sim.wave >= 2 and int(sim.grail.took) < sim.wave:
			_take(sim, left[0])


# ---------------------------------------------------------------- Arthur and his rams

## Fights beside his ram. He never dies: beaten, he kneels until a friend comes, or the round is over.
static func step_arthur(sim: CoreSim, u: CoreUnit) -> void:
	u.wait -= sim.dt
	u.moving = false
	u.fighting = false
	if u.down:
		var near := sim.units.any(func(f: CoreUnit) -> bool: return f.squad != null and not f.dead and not f.spec.get("flying", false) and (f.x - u.x) ** 2 + (f.y - u.y) ** 2 < 1.1 ** 2)
		u.course = u.course + sim.dt if near or sim.phase != CoreSim.FIGHT else 0.0
		if u.course >= 1.0:
			u.down = false
			u.course = 0.0
			u.hp = u.max_hp * 0.7
			sim._events.append({"e": "rises", "x": u.x, "y": u.y})
		return
	if sim.phase != CoreSim.FIGHT:
		u.hp = minf(u.max_hp, u.hp + u.max_hp * 0.1 * sim.dt)
	var here := sim.island.tile_at(u.x, u.y)
	var post := _place_of(sim)
	if sim.grail.state in ["loose", "carried", "given"]:
		if sim.grail.state == "loose" and sim.grail.wait > float(sim.rules.grail.patience):
			post = sim.island.size / 2 * sim.island.size + sim.island.size / 2  # then he comes to look for himself
		elif sim.grail.state != "loose":
			post = here
			var s := sim.squad_by_id(int(sim.grail.by))
			if s != null and sim.grail.wait > float(sim.rules.grail.patience) and not s.members.is_empty():  # nobody brings it? Then he walks up to them
				post = sim.island.tile_at(s.members[0].x, s.members[0].y)
				if (s.members[0].x - u.x) ** 2 + (s.members[0].y - u.y) ** 2 < 1.6 ** 2:
					_give(sim, u)
					return
	var ax := sim.island.center_x(post)
	var ay := sim.island.center_y(post)
	if u.target != null and (u.target.dead or sim._distance(u, u.target) > 2.4 or (u.target.x - ax) ** 2 + (u.target.y - ay) ** 2 > 3.4 ** 2):
		u.target = null
	if u.target == null and (sim.tick + u.id) % 5 == 0:
		u.target = sim._nearest(u.x, u.y, float(u.spec.aggro), false, here)
	if u.target != null:
		if sim._distance(u, u.target) <= float(u.spec.range):
			sim._swing(u)
		elif sim.nav.is_near(here, sim.island.tile_at(u.target.x, u.target.y)):
			sim._walk_to(u, u.target.x, u.target.y)
		else:
			u.target = null
		return
	if (u.x - ax) ** 2 + (u.y - ay) ** 2 > 1.3 ** 2:
		if sim._follow(u, sim.nav.field_to("t%d" % post, [post], true)) < 0 and here != post:
			sim._walk_to(u, ax, ay)


static func _place_of(sim: CoreSim) -> int:
	if int(sim.grail.part) == 1:
		return sim._some_house()
	if int(sim.grail.part) == 3 and sim.grail.state != "locked":
		return (sim.island.size / 2 + 2) * sim.island.size + sim.island.size / 2
	for u: CoreUnit in sim.grail.rams:
		if sim.buildings.has(u.post):
			return sim.island.tile_at(u.x, u.y)
	return sim._some_house()


## The king's ram rolls to its gate as long as a squad walks beside it and no enemy is close, and then it knocks. Nobody can hurt it.
static func step_ram(sim: CoreSim, u: CoreUnit) -> void:
	u.moving = false
	u.fighting = false
	u.wait -= sim.dt
	if not sim.buildings.has(u.post) or not sim.buildings[u.post].kind in ["castle_gate", "castle_keep"]:
		var others := gates_left(sim)  # done here: help a friend
		if others.is_empty():
			return
		u.post = others[0]
	if int(sim.grail.part) == 3 and not _towers(sim).is_empty():
		return  # not while the towers are theirs
	if sim.phase == CoreSim.PREP or not escorted(sim, u):
		return
	var gx := sim.island.center_x(u.post) - u.x
	var gy := sim.island.center_y(u.post) - u.y
	if gx * gx + gy * gy > 1.0:
		sim._follow(u, sim.nav.field_to("ram%d" % u.post, [u.post], true))
		return
	u.facing = atan2(gy, gx)
	u.fighting = true
	if u.wait <= 0.0:
		u.wait = float(u.spec.cooldown)
		sim._events.append({"e": "ram_hit", "tile": u.post, "id": u.id})
		hurt(sim, sim.buildings[u.post], float(u.spec.damage))


static func escorted(sim: CoreSim, u: CoreUnit) -> bool:
	return sim.units.any(func(f: CoreUnit) -> bool: return f.squad != null and not f.dead and not f.spec.get("flying", false) and (f.x - u.x) ** 2 + (f.y - u.y) ** 2 < 1.9 ** 2) and sim._nearest(u.x, u.y, 1.15, false) == null


# ---------------------------------------------------------------- lances and duels

## The Baron on his horse: the ground shows where he will ride, then he rides it. After that he and his horse are out of breath.
static func lance(sim: CoreSim, u: CoreUnit) -> bool:
	var how: Dictionary = u.spec.lance
	match u.mode:
		"aim":
			u.course -= sim.dt
			u.moving = false
			u.fighting = false
			if u.course <= 0.0:
				u.mode = "ride"
				u.course = 2.5
			return true
		"ride":
			u.course -= sim.dt
			u.moving = true
			u.fighting = true
			var dx: float = u.strip.x2 - u.x
			var dy: float = u.strip.y2 - u.y
			var d := sqrt(dx * dx + dy * dy)
			var stride := minf(d, float(how.speed) * sim.dt)
			if d > 0.01:
				u.facing = atan2(dy, dx)
				sim._try_move(u, dx / d * stride, dy / d * stride)
			for f in sim.units:
				if f.home and not f.dead and not f.spec.get("flying", false) and not f.spec.get("safe", false) and not u.strip.hit.has(f.id) and (f.x - u.x) ** 2 + (f.y - u.y) ** 2 < float(how.wide) ** 2:
					u.strip.hit[f.id] = true
					f.stun = maxf(f.stun, float(how.stun))
					sim._hurt_crowd(f, float(u.spec.damage) * 0.8)
			if d < 0.25 or u.course <= 0.0:
				u.mode = ""
				u.course = 0.0
				u.stun = float(how.rest)
				sim._events.append({"e": "winded", "x": u.x, "y": u.y})
			return true
	u.course += sim.dt
	if u.course < float(how.every):
		return false
	u.course = float(how.every) - 1.5
	var prey := sim._nearest(u.x, u.y, float(how.far), true)
	if prey == null:
		return false
	var a := atan2(prey.y - u.y, prey.x - u.x)
	var far := 0.0
	var here := sim.island.tile_at(u.x, u.y)
	while far < float(how.far):  # as far as open ground goes
		var next := sim.island.tile_at(u.x + cos(a) * (far + 0.2), u.y + sin(a) * (far + 0.2))
		if not sim.nav.may_enter(here, next, false):
			break
		here = next
		far += 0.2
	if far < 1.4:
		return false
	u.strip = {"x2": u.x + cos(a) * far, "y2": u.y + sin(a) * far, "hit": {}}
	u.mode = "aim"
	u.facing = a
	u.course = float(how.warning)
	sim._events.append({"e": "lance", "x": u.x, "y": u.y, "x2": u.strip.x2, "y2": u.strip.y2, "r": float(how.wide), "wait": float(how.warning)})
	return true


## The Black Knight has no eyes for houses. He walks up to one squad after another.
static func duel(sim: CoreSim, u: CoreUnit) -> bool:
	var best: CoreSquad = null
	var near := INF
	for s in sim.squads:
		if s.members.is_empty() or s.tile < 0:
			continue
		var d := (s.members[0].x - u.x) ** 2 + (s.members[0].y - u.y) ** 2
		if d < near:
			near = d
			best = s
	if best == null:
		return false
	var t := sim.island.tile_at(best.members[0].x, best.members[0].y)
	return sim._follow(u, sim.nav.field_to("duel%d" % t, [t], false)) >= 0 and not sim.buildings.has(sim.nav.field_to("duel%d" % t, [t], false)[sim.island.tile_at(u.x, u.y)])


# ---------------------------------------------------------------- your own rams

## Rolls to its post, and charges in a straight line at whoever comes near. Everyone in the way goes flying, bosses too.
static func step_mine(sim: CoreSim, u: CoreUnit) -> void:
	var how: Dictionary = u.spec.charges
	u.wait -= sim.dt
	u.call_wait -= sim.dt
	u.moving = false
	u.fighting = false
	if u.squad.netted > 0.0:
		return
	if u.mode == "ride":
		u.course -= sim.dt
		u.moving = true
		u.fighting = true
		var was := [u.x, u.y]
		sim._try_move(u, cos(u.facing) * float(how.speed) * sim.dt, sin(u.facing) * float(how.speed) * sim.dt)
		for f in sim.units:
			if not f.home and not f.dead and not f.under and not f.spec.get("flying", false) and not f.spec.get("afloat", false) and not u.strip.has(f.id) and sim._distance(u, f) < float(how.wide):
				u.strip[f.id] = true
				var boss: bool = f.spec.has("boss")
				f.stun = maxf(f.stun, float(how.stun) * (0.5 if boss else 1.0))
				if not boss and f.row < 0:
					sim._try_move(f, cos(u.facing) * 0.45, sin(u.facing) * 0.45)
				sim._hurt(f, float(how.damage) * sim._gear_factor(u, "blades") * (2.2 if boss else 1.0), u.squad)
				sim._events.append({"e": "bump", "x": f.x, "y": f.y})
		if u.course <= 0.0 or (absf(u.x - was[0]) + absf(u.y - was[1]) < 0.01):
			u.mode = ""
		return
	var here := sim.island.tile_at(u.x, u.y)
	if u.call_wait <= 0.0 and (sim.tick + u.id) % 4 == 0:
		var prey := sim._nearest(u.x, u.y, float(how.far), false)
		if prey != null and _open_way(sim, u, prey):
			u.facing = atan2(prey.y - u.y, prey.x - u.x)
			u.mode = "ride"
			u.course = (sim._distance(u, prey) + 1.6) / float(how.speed)
			u.call_wait = float(how.every) / sim._gear_factor(u, "drums")
			u.strip = {}
			sim._events.append({"e": "charge", "x": u.x, "y": u.y, "id": u.id, "lead": u.slot == 0})
			return
	var wall := _wall_beside(sim, u)
	if wall >= 0 and u.wait <= 0.0:
		u.wait = float(u.spec.cooldown)
		u.facing = atan2(sim.island.center_y(wall) - u.y, sim.island.center_x(wall) - u.x)
		sim._events.append({"e": "ram_hit", "tile": wall, "id": u.id})
		hurt(sim, sim.buildings[wall], float(how.damage) * 0.5)
	if wall >= 0:
		u.fighting = true
		return
	var post := u.squad.tile
	if here != post and sim._follow(u, sim.nav.field_to("t%d" % post, [post], true)) >= 0:
		return
	var close := sim._nearest(u.x, u.y, float(u.spec.range) + 0.25, false, here)
	if close != null:
		u.target = close
		sim._swing(u)
		return
	u.target = null
	sim._walk_to(u, sim.island.center_x(post) + sim._slot_x(u.slot, u.kind) + u.squad.nudge, sim.island.center_y(post) + sim._slot_y(u.slot, u.kind) + u.squad.nudge)


static func _open_way(sim: CoreSim, u: CoreUnit, to: CoreUnit) -> bool:
	var here := sim.island.tile_at(u.x, u.y)
	for i in 12:
		var f := (i + 1) / 12.0
		var next := sim.island.tile_at(lerpf(u.x, to.x, f), lerpf(u.y, to.y, f))
		if not sim.nav.may_enter(here, next, true):
			return false
		here = next
	return true


static func _wall_beside(sim: CoreSim, u: CoreUnit) -> int:
	if sim.grail.is_empty():
		return -1
	for t: int in gates_left(sim) + ([sim.island.size / 2 * sim.island.size + sim.island.size / 2] if int(sim.grail.part) == 3 and sim.grail.state == "locked" and _towers(sim).is_empty() else []):
		if (sim.island.center_x(t) - u.x) ** 2 + (sim.island.center_y(t) - u.y) ** 2 < 1.25 ** 2:
			return t
	return -1


## What a catapult or trebuchet aims at when no enemy is in reach: a tower that shoots at us, or a gate. -1 for nothing.
static func target_for(sim: CoreSim, x: float, y: float, reach: float) -> int:
	if sim.grail.is_empty() or sim.phase != CoreSim.FIGHT:
		return -1
	var best := -1
	var near := reach * reach
	for t: int in _towers(sim) + gates_left(sim):
		var d := (sim.island.center_x(t) - x) ** 2 + (sim.island.center_y(t) - y) ** 2
		if d < near:
			near = d
			best = t
	return best
