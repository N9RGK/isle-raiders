class_name CoreShip
extends RefCounted
## The players' own ships. One sails round the island and shoots until her captain picks a beach, glides in, lies there as a tower, and
## can set sail again for another beach. Her squads stay ashore then. Heavy shots sink raider boats before they land.
## Where a ship is at sea follows from her course and the tick, so nothing about it has to be sent.

const POINTS := 48


## landed_ship, landed_ship2 (the big ship, with a tower on deck) or landed_ship3 (the warship).
static func kind_of(size: int) -> String:
	return "landed_ship" if size < 2 else "landed_ship%d" % mini(size, 3)


static func is_ship(kind: String) -> bool:
	return kind.begins_with("landed_ship")


## The way round an island, well off the shore and without sharp turns: how far from the middle, for each of POINTS directions.
static func way_round(island: CoreIsland, off := 2.1) -> Array[float]:
	var middle := island.size / 2.0
	var shore: Array[float] = []
	for i in POINTS:
		var a := TAU * i / POINTS
		var far := 0.0
		for n in island.size * 4:
			var t := island.tile_at(middle + cos(a) * n * 0.25, middle + sin(a) * n * 0.25)
			if t >= 0 and island.level[t] > 0:
				far = n * 0.25
		shore.append(far)
	var out: Array[float] = []
	for i in POINTS:
		var far := 0.0
		for n in range(-3, 4):
			far = maxf(far, shore[posmod(i + n, POINTS)])
		out.append(far + off)
	return out


## [x, y] of a ship on that way.
static func spot(island: CoreIsland, way: Array, course: float) -> Array[float]:
	var at := fposmod(course, TAU) / TAU * POINTS
	var far := lerpf(way[int(at) % POINTS], way[(int(at) + 1) % POINTS], at - floorf(at))
	return [island.size / 2.0 + cos(course) * far, island.size / 2.0 + sin(course) * far]


static func turned(rules: Dictionary, tick: int) -> float:
	return tick / float(rules.tick_rate) * float(rules.ship_turns)


## Out to sea. from: the beach she leaves, or -1.
static func set_off(sim: CoreSim, id: int, from: int) -> void:
	var p: Dictionary = sim.players[id]
	var at := id * 1.9
	if from >= 0:
		at = atan2(sim.island.center_y(from) - sim.island.size / 2.0, sim.island.center_x(from) - sim.island.size / 2.0)
	p.course = at - turned(sim.rules, sim.tick)
	p.ship = "sailing"
	p.berth = -1
	sim.meta_version += 1


## "Set sail": she leaves the beach, as damaged as she is. Her squads stay.
static func cast_off(sim: CoreSim, id: int) -> String:
	var p: Dictionary = sim.players[id]
	var t := int(p.berth)
	if p.ship != "landed" or not sim.buildings.has(t) or not is_ship(sim.buildings[t].kind):
		return "your ship is not on a beach"
	p.hull = sim.buildings[t].hp / sim.buildings[t].max_hp
	sim.buildings.erase(t)
	sim._buildings_changed()
	set_off(sim, id, t)
	sim._events.append({"e": "cast_off", "tile": t, "by": id})
	return ""


## Ships on their way in arrive, and ships at sea shoot and mend.
static func step(sim: CoreSim) -> void:
	for id: int in sim.players:
		var p: Dictionary = sim.players[id]
		if p.ship == "landing":
			sim._gliding[id] = float(sim._gliding.get(id, 0.0)) + sim.dt
			if sim._gliding[id] >= float(sim.rules.ship_glides):
				sim._gliding.erase(id)
				if sim._put_ashore(id, int(p.berth)) != "":  # somebody built there meanwhile
					set_off(sim, id, int(p.berth))
		elif p.ship == "sailing":
			p.hull = minf(1.0, float(p.hull) + sim.dt * float(sim.rules.ship_mends))
			if sim.phase == CoreSim.FIGHT:
				_shoot(sim, id, p)


static func _shoot(sim: CoreSim, id: int, p: Dictionary) -> void:
	sim._ship_wait[id] = float(sim._ship_wait.get(id, 0.0)) - sim.dt
	if sim._ship_wait[id] > 0.0:
		return
	var kind := kind_of(int(p.perks.ship.get("size", 1)))
	var spec: Dictionary = sim.building_specs[kind]
	if sim._lane.is_empty():
		sim._lane = way_round(sim.island)
	var at := spot(sim.island, sim._lane, float(p.course) + turned(sim.rules, sim.tick))
	var reach := float(spec.sea_range) + sim.gear_level("bows") * float(sim.gear_specs.bows.reach)
	var damage := float(spec.damage) * (1.0 + sim.gear_level("bows") * float(sim.gear_specs.bows.per_level))
	var boat := boat_near(sim, at[0], at[1], reach)
	var aims: Array = []
	if boat.is_empty():
		for i in int(spec.shots):
			var u := sim._nearest(at[0], at[1], reach, false, -1, aims)
			if u == null:
				break
			aims.append(u)
	if boat.is_empty() and aims.is_empty():
		sim._ship_wait[id] = 0.2
		return
	sim._ship_wait[id] = float(spec.cooldown)
	if not boat.is_empty():
		for i in int(spec.shots):
			at_boat(sim, boat, at[0], at[1], spec, 0.1 * i)
	for i in aims.size():
		var u: CoreUnit = aims[i]
		var flight := 0.2 + i * 0.1 + sqrt((u.x - at[0]) ** 2 + (u.y - at[1]) ** 2) * (0.13 if spec.has("splash") else 0.07)
		sim._hits.append({"t": flight, "unit": u, "damage": damage, "splash": float(spec.get("splash", 0.0)), "burn": {}})
		sim._events.append({"e": "shot", "k": spec.attack, "x": at[0], "y": at[1], "h": float(spec.muzzle), "to": u.id, "t": flight})


## The raider boat closest to its beach within reach, or {}. The boats of bosses are too big to sink, and what a kraken holds is his.
static func boat_near(sim: CoreSim, x: float, y: float, reach: float) -> Dictionary:
	var best := {}
	for b in sim.boats:
		if not b.landed and not b.get("grabbed", false) and b.t > 0.05 and not sim.unit_specs[b.kind].has("boss") and (b.x - x) ** 2 + (b.y - y) ** 2 < reach * reach and (best.is_empty() or b.t > best.t):
			best = b
	return best


static func at_boat(sim: CoreSim, boat: Dictionary, x: float, y: float, spec: Dictionary, later := 0.0) -> void:
	var flight := 0.2 + later + sqrt((boat.x - x) ** 2 + (boat.y - y) ** 2) * (0.13 if spec.has("splash") else 0.07)
	sim._hits.append({"t": flight, "boat": boat.id, "damage": float(spec.sinks)})
	sim._events.append({"e": "shot", "k": spec.attack, "x": x, "y": y, "h": float(spec.muzzle), "to": boat.id, "boat": true, "t": flight})


static func hit_boat(sim: CoreSim, id: int, damage: float) -> void:
	for b in sim.boats:
		if b.id == id and not b.landed:
			b.hp -= damage
			sim._events.append({"e": "boat_hit", "x": b.x, "y": b.y})
			if b.hp <= 0.0:
				sim.boats.erase(b)
				sim._wave_kills += int(b.count)
				sim._events.append({"e": "boat_sunk", "x": b.x, "y": b.y, "count": b.count})
			return
