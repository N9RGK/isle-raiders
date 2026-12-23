class_name TestBot
extends RefCounted
## A plain player: guards meet the nearest landing, archers stand high, buildings go near houses.
## Used to check that the game can be won and lost, not to play well.

var sim: CoreSim
var id: int
var rng := CoreRng.new(5)
var passive := false


func _init(p_sim: CoreSim, p_id: int, p_passive := false) -> void:
	sim = p_sim
	id = p_id
	passive = p_passive


func think() -> void:
	if sim.phase == CoreSim.PREP or (sim.phase == CoreSim.LULL and sim.lull_left < 8.0):
		_spend()
		sim.apply(id, {"c": "claim", "tile": sim.buildings.keys()[id % sim.buildings.size()]})
		sim.apply(id, {"c": "next_wave"})
	if passive or sim.tick % 20 != 0:
		return
	_spend()
	for s in sim.squads:
		if s.owner != id or s.members.is_empty():
			continue
		var spot := _danger()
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


func _danger() -> int:
	for b in sim.boats:
		if not b.landed and b.t > 0.2:
			return b.tile
	for u in sim.units:
		if not u.home:
			return sim.island.tile_at(u.x, u.y)
	return -1


func _spend() -> void:
	if passive:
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
