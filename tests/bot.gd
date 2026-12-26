class_name TestBot
extends RefCounted
## A plain player: guards meet the nearest landing, archers stand high, buildings go near houses.
## Used to check that the game can be won and lost, not to play well.

var sim: CoreSim
var id: int
var rng := CoreRng.new(5)
var passive := false
## How it plays. "": builds a lot and never sleeps. "squads": leads its squads well, never builds. "towers": three towers, all the way up,
## and squads left at home. "casual": a young player, slow to notice, with a building here and there.
var style := ""
var _towers: Array = []


func _init(p_sim: CoreSim, p_id: int, p_passive := false) -> void:
	sim = p_sim
	id = p_id
	passive = p_passive


func think() -> void:
	if sim.players[id].ship == "sailing" and not sim.players[id].ashore and not passive:
		sim._land_anywhere(id)  # a person picks a beach; the nearest to the houses is a fair guess
	if not passive and not sim.players[id].offer.is_empty() and sim.tick % 60 == 0:
		var hand: Array = sim.players[id].offer
		sim.apply(id, {"c": "card", "card": hand[rng.below(hand.size())]})
	if sim.phase == CoreSim.PREP or (sim.phase == CoreSim.LULL and sim.lull_left < 8.0):
		_spend()
		sim.apply(id, {"c": "next_wave"})
	if passive or sim.tick % 20 != 0:
		return
	if not sim.lawn.is_empty():
		_garden()
		return
	if not sim.hunt.is_empty() and not sim.hunt.caged and rng.below(3) == 0:
		_horn()
	var ruins: Array = sim.works.filter(func(w: Dictionary) -> bool: return w.state == "ruin")
	if not ruins.is_empty():
		sim.apply(id, {"c": "rebuild", "tile": int(ruins[rng.below(ruins.size())].tile)})
	_spend()
	if style == "towers" or (style == "casual" and rng.below(4) > 0):
		return
	if style == "squads":
		_lead()
		return
	var turn := 0
	for s in sim.squads:
		if s.owner != id or s.members.is_empty():
			continue
		turn += 1
		var spot := _danger()
		var goal := _castle()
		if goal >= 0 and (spot < 0 or turn % 2 == 1):  # one squad in two goes for the castle while the rest fight
			if sim._far(s.tile, goal) > 1:
				for dir: int in [rng.below(4), 0, 1, 2, 3]:
					if sim.apply(id, {"c": "move", "squad": s.id, "tile": sim.island.step_tile(goal, dir)}) == "":
						break
			continue
		if spot >= 0 and s.kind != "archer":
			sim.apply(id, {"c": "move", "squad": s.id, "tile": spot})
		elif spot >= 0:
			var best := -1
			var best_score := -99.0
			for t in sim.island.level.size():
				if sim.can_stand(t):
					var d := Vector2(t % sim.island.size - spot % sim.island.size, t / sim.island.size - spot / sim.island.size).length()
					var score := sim.island.level[t] * 1.0 - absf(d - 2.0)
					if score > best_score:
						best_score = score
						best = t
			sim.apply(id, {"c": "move", "squad": s.id, "tile": best})
		elif s.members.size() < sim.squad_size(s):
			for t: int in sim.buildings:
				if sim.buildings[t].spec.family == "house":
					for dir in 4:
						sim.apply(id, {"c": "move", "squad": s.id, "tile": sim.island.step_tile(t, dir)})


## Where there is something to do for King Arthur: beside a ram, at a tower, or with the Grail in hand. -1 for nowhere.
func _castle() -> int:
	if sim.grail.is_empty() or int(sim.grail.part) == 1:
		return -1
	var n := sim.island.size
	var middle := n / 2 * n + n / 2
	match str(sim.grail.state):
		"loose": return middle
		"carried":
			var king := CoreGrail._arthur(sim)
			return sim.island.tile_at(king.x, king.y)
		"found", "given", "open": return -1
	var towers := CoreGrail._towers(sim)
	if int(sim.grail.part) == 3 and not towers.is_empty():
		return towers[id % towers.size()]
	var ram: CoreUnit = sim.grail.rams[id % sim.grail.rams.size()]
	return sim.island.tile_at(ram.x, ram.y)


## A foghorn on the shore of the kraken's pool, away from the gap it should go through. Three or four for each pool.
func _horn() -> void:
	var n := sim.island.size
	var pool: Array = sim.hunt.by_pool[int(sim.hunt.pool)]
	var way: Array = sim.island.pools.gaps[int(sim.hunt.pool)] if int(sim.hunt.pool) < 3 else [sim.island.pools.cage]
	var here := 0
	for b: CoreBuilding in sim.buildings.values():
		here += 1 if b.spec.has("scares") and pool.any(func(t: int) -> bool: return Vector2(t % n - b.tile % n, t / n - b.tile / n).length() < 2.5) else 0
	if here >= 4:
		return
	var best := -1
	var most := -99.0
	for i in 60:
		var t := rng.below(n * n)
		if sim.why_not_build(t, "foghorn") != "":
			continue
		var near := 99.0
		for p: int in pool:
			near = minf(near, Vector2(p % n - t % n, p / n - t / n).length())
		var off := Vector2(int(way[0]) % n - t % n, int(way[0]) / n - t / n).length()
		var score := off * 0.5 - near * 2.0 + rng.unit() * 2.0
		if near < 3.0 and score > most:
			most = score
			best = t
	if best >= 0:
		sim.apply(id, {"c": "build", "kind": "foghorn", "tile": best})


## On the giant's lawn: helpers in the emptiest rows, squads where most zombies are. Slow to notice, like a young player.
func _garden() -> void:
	var n := sim.island.size
	var middle := int(sim.island.lawn.mound)
	var rows: Array = []
	for r: Array in CoreLawn.open_rows(sim) if sim.wave > 0 else [[middle, 1], [middle - 1, 1], [middle + 1, 1]]:
		var threat := 0.0
		for u in sim.units:
			if not u.home and u.row == r[0] and u.side == r[1]:
				threat += u.hp * (1.6 - absf(u.x - middle) / n)
		rows.append([threat, r[0], r[1]])
	if rng.below(3) == 0:
		var pick: Array = rows[rng.below(rows.size())]
		var kind: String = ["beehive", "beehive", "scarecrow", "sprinkler", "compost", "garden_gate"][rng.below(6)]
		sim.apply(id, {"c": "build", "kind": kind, "tile": int(pick[1]) * n + middle + int(pick[2]) * (2 + rng.below(4))})
	for s in sim.squads_of(id):
		if s.members.size() < 3:
			sim.apply(id, {"c": "reinforce", "squad": s.id})
	if sim.wave >= 2 and rng.below(4) == 0:
		sim.apply(id, {"c": "recruit"})
	if rng.below(3) > 0:
		return
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var i := 0
	for s in sim.squads:
		if s.owner in [id, -1] and not s.members.is_empty():
			var r: Array = rows[(i + id) % mini(rows.size(), 4)]
			sim.apply(id, {"c": "move", "squad": s.id, "tile": int(r[1]) * n + middle + int(r[2]) * (2 if s.kind != "archer" else 1)})
			i += 1


## What a good player does: every squad takes a different threat, nearest to the houses first, stands between it and the house,
## and goes home to refill when it is thin. Archers keep two steps behind.
func _lead() -> void:
	var n := sim.island.size
	var homes: Array = sim.buildings.keys().filter(func(t: int) -> bool: return sim.buildings[t].spec.family == "house")
	if homes.is_empty():
		return
	var threats := {}  # tile -> how far from the nearest house
	for b in sim.boats:
		if not b.landed:
			threats[b.tile] = 0
	for u in sim.units:
		if not u.home:
			threats[sim.island.tile_at(u.x, u.y)] = 0
	for t: int in threats:
		var near := 99
		for h: int in homes:
			near = mini(near, absi(t % n - h % n) + absi(t / n - h / n))
		threats[t] = near
	var order: Array = threats.keys()
	order.sort_custom(func(a: int, b: int) -> bool: return threats[a] < threats[b])
	var taken: Array = []
	var turn := 0
	for s in sim.squads:
		if s.members.is_empty():
			continue
		turn += 1
		if s.owner != id:
			continue
		var thin := s.members.size() * 2 < sim.squad_size(s)
		if order.is_empty() or thin:
			if s.members.size() < sim.squad_size(s):
				var refuge: int = homes[turn % homes.size()]
				for dir in 4:
					if sim.apply(id, {"c": "move", "squad": s.id, "tile": sim.island.step_tile(refuge, dir)}) == "":
						break
			continue
		var spread: Array = []
		for t: int in order:
			if spread.all(func(o: int) -> bool: return absi(t % n - o % n) + absi(t / n - o / n) > 3):
				spread.append(t)
		var foe: int = spread[(turn - 1) / 2 % spread.size()]
		var back := 2.4 if s.kind == "archer" else 0.8
		var best := -1
		var best_score := 999.0
		for t in sim.island.level.size():
			if sim.can_stand(t) and not t in taken:
				var gap := Vector2(t % n - foe % n, t / n - foe / n).length()
				var home := 99.0
				for h: int in homes:
					home = minf(home, Vector2(t % n - h % n, t / n - h / n).length())
				var score := absf(gap - back) * 1.5 + home * 0.5 - sim.island.level[t] * (0.8 if s.kind == "archer" else 0.0)
				if score < best_score:
					best_score = score
					best = t
		taken.append(best)
		if best != s.tile:
			sim.apply(id, {"c": "move", "squad": s.id, "tile": best})


func _danger() -> int:
	for b in sim.boats:
		if not b.landed and b.t > 0.2:
			return b.tile
	for u in sim.units:
		if not u.home:
			return sim.island.tile_at(u.x, u.y)
	if sim.captive == "caged" and sim.phase == CoreSim.FIGHT:
		for dir in 4:
			if sim.can_stand(sim.island.step_tile(sim.cage, dir)):
				return sim.island.step_tile(sim.cage, dir)
	return -1


func _spend() -> void:
	if passive:
		return
	if style != "":
		if sim.wave >= 2 and style != "towers":
			sim.apply(id, {"c": "recruit"})
		for s in sim.squads_of(id):
			if s.members.size() < 3 and (style != "casual" or rng.below(5) == 0):
				sim.apply(id, {"c": "reinforce", "squad": s.id})
	if style == "squads":
		sim.apply(id, {"c": "gear", "item": sim.gear_specs.keys()[rng.below(sim.gear_specs.size())]})
		return
	if style == "towers" or style == "casual":
		if style == "casual" and rng.below(6) > 0:
			return
		_towers = _towers.filter(func(t: int) -> bool: return sim.buildings.has(t))
		var share := maxi(1, ceili(3.0 / sim.players.size())) + (1 if style == "casual" else 0)
		if _towers.size() < share:
			for tries in 40:
				var t := rng.below(sim.island.level.size())
				if sim._beside(t, func(k: String) -> bool: return sim.building_specs[k].family == "house") and sim.apply(id, {"c": "build", "kind": "tower", "tile": t}) == "":
					_towers.append(t)
					return
		elif not _towers.is_empty():
			var t: int = _towers[rng.below(_towers.size())]
			var next: Array = sim.buildings[t].spec.upgrades
			if sim.buildings[t].hp < sim.buildings[t].max_hp * 0.6:
				sim.apply(id, {"c": "repair", "tile": t})
			elif not next.is_empty():
				sim.apply(id, {"c": "upgrade", "tile": t, "kind": next[rng.below(next.size())]})
		return
	if sim.relic == "shore" and sim.phase == CoreSim.LULL and not sim.squads_of(id).is_empty():
		sim.apply(id, {"c": "move", "squad": sim.squads_of(id)[0].id, "tile": sim.relic_tile})
	if sim.wave >= 2:
		sim.apply(id, {"c": "recruit"})
	for s in sim.squads:
		if s.members.size() < 3:
			sim.apply(id, {"c": "reinforce", "squad": s.id})
	if sim.squads_of(id).size() > 1:
		sim.apply(id, {"c": "train", "squad": sim.squads_of(id)[-1].id})
	for t: int in sim.buildings.keys():
		if sim.buildings[t].hp < sim.buildings[t].max_hp * 0.5:
			sim.apply(id, {"c": "repair", "tile": t})
	# Mostly improve what is there; sometimes buy gear.
	for t: int in sim.buildings.keys():
		var next: Array = sim.buildings[t].spec.upgrades
		if not next.is_empty() and rng.below(3) == 0:
			sim.apply(id, {"c": "upgrade", "tile": t, "kind": next[rng.below(next.size())]})
	if rng.below(4) == 0:
		sim.apply(id, {"c": "gear", "item": sim.gear_specs.keys()[rng.below(sim.gear_specs.size())]})
	for tries in 30:
		var t := rng.below(sim.island.level.size())
		var near := sim._beside(t, func(k: String) -> bool: return sim.building_specs[k].family == "house")
		if near:
			sim.apply(id, {"c": "build", "kind": ["tower", "tower", "forge", "wall", "gatehouse"][rng.below(5)] if sim.buildings.size() < 12 else "", "tile": t})
