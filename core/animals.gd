class_name CoreAnimals
extends RefCounted
## Squads that turn into animals and back (the fairy fox's gift), and the burrows that bunnies dig.
## Each animal is a kind of unit in data/units.json with a "pack": how many of them a squad of five becomes.


static func is_animal(sim: CoreSim, kind: String) -> bool:
	return sim.unit_specs[kind].has("pack")


## There and back again. Health carries over, share for share.
static func shift(sim: CoreSim, s: CoreSquad, into: String) -> void:
	var share := 0.0
	for m in s.members:
		share += m.hp / m.max_hp
	var full := float(sim.squad_size(s))
	var at: Array = s.members.map(func(m: CoreUnit) -> Array: return [m.x, m.y])
	for m in s.members:
		m.squad = null
		m.dead = true
		m.away = true
		for u in sim.units:
			if u.target == m:
				u.target = null
	s.members.clear()
	s.kind = into
	var many := clampi(ceili(share / full * sim.squad_size(s) - 0.05), 1, sim.squad_size(s))
	for i in many:
		sim._add_member(s, sim.island.center_x(s.tile), sim.island.center_y(s.tile))
		var m: CoreUnit = s.members[-1]
		m.x = at[i % at.size()][0]
		m.y = at[i % at.size()][1]
		m.stun = float(sim.rules.shift_seconds)
		m.hp = clampf(m.max_hp * share / full * sim.squad_size(s) / many, 1.0, m.max_hp)
	sim._events.append({"e": "shift", "x": at[0][0], "y": at[0][1], "kind": into})
	sim.meta_version += 1


## into: which animal, or their own kind to change back. "" swaps between the two last used.
static func order(sim: CoreSim, s: CoreSquad, into := "") -> String:
	if s.members.is_empty():
		return "that squad has fallen"
	if s.kind in ["dragon", "my_giant"]:
		return "they're special already"
	if s.netted > 0.0:
		return "they're stuck"
	if into == s.kind:
		return "they are that already"
	if into != "" and into != s.base:
		if not into in choices(sim, s):
			return "you haven't unlocked that one"
		s.animal = into
		s.treat = false
		if s.base == "":
			s.base = s.kind
		drop_burrow(sim, s)
		shift(sim, s, into)
		return ""
	if s.base != "":
		var back := s.base
		s.base = ""
		s.treat = false
		drop_burrow(sim, s)
		shift(sim, s, back)
		return ""
	if s.animal == "":
		return "pick their animal at home first"
	s.base = s.kind
	shift(sim, s, s.animal)
	return ""


## Every animal its owner has unlocked.
static func choices(sim: CoreSim, s: CoreSquad) -> Array:
	var all: Array = sim.players[s.owner].perks.get("animals", []) if sim.players.has(s.owner) else []
	return all if s.animal in all or s.animal == "" else all + [s.animal]


## The end of a round: whoever was an animal only because of the fox changes back.
static func end_treats(sim: CoreSim) -> void:
	for s in sim.squads:
		if s.treat and s.base != "" and not s.members.is_empty():
			order(sim, s)


## Bunnies dig where they go: one hole where they were, one where they are sent.
static func burrow(sim: CoreSim, s: CoreSquad, from: int, to: int) -> void:
	if from == to or sim._far(from, to) < 3 or sim.buildings.has(from):
		return
	sim.burrows[s.id] = [from, to]
	_dig(sim)
	sim._events.append({"e": "burrow", "tile": from, "to": to})


static func drop_burrow(sim: CoreSim, s: CoreSquad) -> void:
	if sim.burrows.erase(s.id):
		_dig(sim)


static func _dig(sim: CoreSim) -> void:
	var links := {}
	for pair: Array in sim.burrows.values() + sim.doors:
		for way: Array in [[pair[0], pair[1]], [pair[1], pair[0]]]:
			if not links.has(way[0]):
				links[way[0]] = []
			links[way[0]].append(way[1])
	sim.nav.tunnels = links
	sim.nav._cache.clear()
	sim.meta_version += 1


## Owls fly straight there, whatever lies between, and dive at whoever shoots from far away first.
static func step_owl(sim: CoreSim, u: CoreUnit) -> void:
	u.wait -= sim.dt
	u.moving = false
	u.fighting = false
	if u.squad.netted > 0.0:
		return
	var post_x := sim.island.center_x(u.squad.tile) + sim._slot_x(u.slot)
	var post_y := sim.island.center_y(u.squad.tile) + sim._slot_y(u.slot)
	if u.target != null and (u.target.dead or u.target.under or (u.target.x - post_x) ** 2 + (u.target.y - post_y) ** 2 > float(u.spec.leash) ** 2 * 1.4):
		u.target = null
	if u.target == null and (sim.tick + u.id) % 6 == 0:
		var best := float(u.spec.leash) ** 2
		for f in sim.units:
			if not f.home and not f.dead and not f.under and not f.spec.get("afloat", false) and not (f.spec.get("flying", false) and not f.down and not f.fighting):
				var d := ((f.x - post_x) ** 2 + (f.y - post_y) ** 2) * (0.3 if f.spec.get("ranged", false) else 1.0)
				if d < best:
					best = d
					u.target = f
	var to_x := u.target.x if u.target != null else post_x
	var to_y := u.target.y if u.target != null else post_y
	if u.target != null and sim._distance(u, u.target) <= float(u.spec.range):
		sim._swing(u)
		return
	var dx := to_x - u.x
	var dy := to_y - u.y
	var d := sqrt(dx * dx + dy * dy)
	if d > 0.05:
		var stride := minf(float(u.spec.speed) * sim._gear_factor(u, "drums") * sim.dt, d)
		u.x += dx / d * stride
		u.y += dy / d * stride
		u.moving = true
		u.facing = atan2(dy, dx)
