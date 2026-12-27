extends SceneTree
## All rules tests. Run: tools/check.sh    Rewrite golden files after a deliberate change: -- --update

var failed := 0
var passed := 0


func _init() -> void:
	var update := "--update" in OS.get_cmdline_user_args()
	_golden("rng", _rng_values(), update)
	_golden("islands", _island_values(), update)
	_golden("codec", _codec_values(), update)
	_test_islands()
	_test_commands()
	_test_bonuses()
	_test_sheep()
	_test_codec_garbage()
	_test_leaving()
	_test_squad_caps()
	_test_upgrades()
	_test_steps()
	_test_rats()
	_test_gear()
	_test_witch()
	_test_data()
	_test_walls()
	_test_muster()
	_test_fallen()
	_test_sharing()
	_test_late_joiners()
	_test_keep_going()
	_test_safe_bonus()
	_test_house_heals()
	_test_kills_pay()
	_test_pause_and_color()
	_test_dragon()
	_test_repair()
	_test_own_house()
	_test_lone_witch()
	_test_lazy_dragon()
	_test_cards_and_levels()
	_test_shared_cards()
	_test_bosses()
	_test_maps()
	_test_family_islands()
	_test_short_ways()
	_test_sell()
	_test_tower_gear()
	_test_early()
	_test_sealing()
	_test_votes()
	_test_corner_gate()
	_test_corner_gaps()
	_test_gates()
	_test_secret_upgrades()
	_test_walled_in_house()
	_test_campaign()
	_test_lasting_squads()
	_test_grail_quest()
	_test_my_rams()
	_test_dragon_quest()
	_test_everyone_meets_every_quest()
	_test_sunk_boats_pay()
	_test_giant_quest()
	_test_animals()
	_test_fox_quest()
	_test_farm_quest()
	_test_learning()
	_test_mage_college()
	_test_sheep_island()
	_test_old_keep()
	_test_kraken()
	_test_kraken_takes_boats()
	_test_surprises()
	_test_siege()
	_test_cards()
	_test_auto_foom()
	_test_new_squads()
	_test_rescue()
	_test_ship()
	_test_map_pieces()
	_test_dare()
	_test_horn_clock()
	_test_crowd_blows()
	_test_nobody_falls_unsaid()
	_test_crew_arrives()
	_test_siege_ship()
	_test_hiccups()
	_test_bigger_ships()
	_test_villages_and_cliffs()
	_test_nets_and_eggs()
	_test_mother()
	_test_corner_steps()
	_test_home_keeps()
	_test_campaign_battles()
	_test_saves()
	_test_core_is_portable()
	print("%d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func ok(good: bool, what: String) -> void:
	if good:
		passed += 1
	else:
		failed += 1
		printerr("FAILED: " + what)


func _golden(key: String, value: Variant, update: bool) -> void:
	var path := "res://tests/golden/%s.json" % key
	var text := JSON.stringify(value)
	if update:
		FileAccess.open(path, FileAccess.WRITE).store_string(text + "\n")
	ok(FileAccess.get_file_as_string(path).strip_edges() == text, "golden file %s.json" % key)


func _rng_values() -> Dictionary:
	var out := {}
	for s: int in [1, 42, 999999]:
		var r := CoreRng.new(s)
		out[str(s)] = range(8).map(func(_i: int) -> int: return r.next_u32())
	return out


func _island_values() -> Dictionary:
	var out := {}
	for s: int in [1, 7, 2026]:
		var isle := CoreIsland.generate(13, s)
		out[str(s)] = {"level": "".join(Array(isle.level).map(func(v: int) -> String: return str(v))),
			"ramp": Array(isle.ramp)}
	return out


func _codec_values() -> Dictionary:
	var sim := _sim(3)
	sim.units.resize(2)
	sim.units[0].x = 3.25
	sim.units[0].y = 9.5
	sim.units[0].facing = -PI / 2
	sim.units[0].moving = true
	sim.units[1].x = 12.999
	sim.units[1].y = 0.0
	sim.units[1].hp = 1.0
	sim.boats.append({"id": 77, "kind": "rat", "count": 12, "x": -4.5, "y": 14.25, "facing": 1.0})
	return {"hex": CoreCodec.pack(sim).hex_encode()}


## Most rules are tested on a small island, where everything is near.
func _sim(seed_value: int) -> CoreSim:
	var sim := CoreSim.new(GameData.all(), seed_value, {"size": 13})
	sim.add_player(0, "Ann")
	return sim


func _test_islands() -> void:
	for s in range(1, 151):
		var isle := CoreIsland.generate([13, 17, 21][s % 3], s)
		var land := Array(isle.level).filter(func(v: int) -> bool: return v > 0).size()
		if isle.reachable_from(isle.landings[0][0]).size() != land:
			ok(false, "island %d has land you can't walk to" % s)
			return
		var sim := _sim(s)
		if sim.houses_standing() != 3:
			ok(false, "island %d has %d houses" % [s, sim.houses_standing()])
			return
		sim.dispose()
	ok(true, "150 islands")


func _test_commands() -> void:
	var sim := _sim(5)
	sim.add_player(1, "Ben")
	var mine := sim.squads[0]
	ok(sim.apply(1, {"c": "move", "squad": mine.id, "tile": mine.tile}) == "not your squad", "can't move another's squad")
	ok(sim.apply(0, {"c": "move", "squad": float(mine.id), "tile": 0.0}) == "can't stand there", "can't stand on the sea")
	ok(sim.apply(9, {"c": "next_wave"}) == "no player", "strangers can't command")
	for junk: Dictionary in [{}, {"c": 5}, {"c": "move"}, {"c": "move", "squad": "x", "tile": []}, {"c": "build", "kind": "house", "tile": 3},
			{"c": "build", "kind": "tower", "tile": -5}, {"c": "build", "kind": "tower", "tile": 1e30}, {"c": "sheep", "tile": NAN}]:
		ok(sim.apply(0, junk) != "", "junk refused: %s" % junk)
	var spent := 0
	for t in sim.island.level.size():
		if sim.apply(0, {"c": "build", "kind": "forge", "tile": t}) == "":
			spent += 5
	ok(spent == 10 and sim.players[0].supplies == 2, "can't spend more than you have")
	sim.apply(0, {"c": "next_wave"})
	ok(sim.phase == CoreSim.FIGHT and sim.apply(0, {"c": "next_wave"}) == "not now", "one wave at a time")
	sim.dispose()


func _test_bonuses() -> void:
	var sim := _sim(5)
	sim.players[0].supplies = 999
	var tower := -1
	for t in sim.island.level.size():
		if sim.island.level[t] >= 2 and sim.apply(0, {"c": "build", "kind": "tower", "tile": t}) == "":
			tower = t
			break
	ok(tower >= 0 and "high" in sim.buildings[tower].bonus, "towers like high ground")
	ok(sim.range_of("tower", tower) > float(sim.building_specs.tower.range), "high ground reaches further")
	sim.dispose()


func _test_sheep() -> void:
	var sim := _sim(5)
	sim._pending_boats.clear()
	sim.phase = CoreSim.FIGHT
	sim.wave = 1
	var spot: int = sim.island.landings[0][0]
	for i in 4:
		sim._add_unit("raider", sim.island.center_x(spot), sim.island.center_y(spot))
	sim.squads.clear()
	sim.units = sim.units.filter(func(u: CoreUnit) -> bool: return u.squad == null)
	sim.apply(0, {"c": "sheep", "tile": spot})
	var booms := 0
	for i in 40:
		sim.step()
		booms += sim.take_events().filter(func(e: Dictionary) -> bool: return e.e == "boom").size()
	ok(booms == 1, "a sheep goes off exactly once (%d)" % booms)
	ok(not sim.units.any(func(u: CoreUnit) -> bool: return u.kind == "raider" and u.hp > 30.0), "the blast hurts")
	sim.dispose()


func _test_codec_garbage() -> void:
	var sim := _sim(3)
	var bytes := CoreCodec.pack(sim)
	var back := CoreCodec.unpack(bytes)
	ok(back.units.size() == sim.units.size() and absf(back.units[3].x - sim.units[3].x) < 0.001, "snapshot round trip")
	for n: int in [0, 3, 6, 20, bytes.size() - 1]:
		ok(CoreCodec.unpack(bytes.slice(0, n)).is_empty(), "short snapshot refused (%d)" % n)
	sim.dispose()


func _test_leaving() -> void:
	var sim := _sim(8)
	sim.add_player(1, "Ben")
	var theirs := sim.squads.filter(func(s: CoreSquad) -> bool: return s.owner == 1)
	sim.remove_player(1)
	ok(sim.apply(0, {"c": "move", "squad": theirs[0].id, "tile": theirs[0].tile}) == "", "anyone can lead a squad left behind")
	sim.add_player(2, "Cat")
	ok(sim.squads_of(2).size() == 2 and theirs[0].owner == -1, "a newcomer brings their own; the squads left behind wait")
	sim.add_player(7, "Ben")
	ok(sim.squads_of(7) == theirs and sim.squads.size() == 6, "and are Ben's again when he comes back, under any number")
	sim.dispose()


func _build_tower(sim: CoreSim) -> int:
	for t in sim.island.level.size():
		if sim.apply(0, {"c": "build", "kind": "tower", "tile": t}) == "":
			return t
	return -1


## Upgrades a building to this kind, taking the step in between if there is one.
func _rise(sim: CoreSim, t: int, kind: String) -> String:
	while not kind in sim.buildings[t].spec.upgrades:
		var between: String = sim.buildings[t].kind + "+"
		if not between in sim.buildings[t].spec.upgrades or sim.apply(0, {"c": "upgrade", "tile": t, "kind": between}) != "":
			return "no way from here"
	return sim.apply(0, {"c": "upgrade", "tile": t, "kind": kind})


func _test_steps() -> void:
	var data := GameData.all()
	# Every way up: each step is better than the last, and it ends at the top.
	for start: String in ["tower", "wall", "gatehouse"]:
		var ways: Array = [[start]]
		var tops := 0
		while not ways.is_empty():
			var way: Array = ways.pop_back()
			var spec: Dictionary = data.buildings[way[-1]]
			if spec.upgrades.is_empty():
				tops += 1
				ok(int(spec.tier) == int(spec.tiers) and int(spec.tiers) == (7 if start == "tower" else 5), "%s is the top" % way[-1])
			for next: String in spec.upgrades:
				ways.append(way + [next])
		ok(tops >= (3 if start == "tower" else 1), "%s has a way to the top" % start)
	for kind: String in data.buildings:
		if kind.ends_with("+"):
			var plain: Dictionary = data.buildings[kind.trim_suffix("+")]
			var more: Dictionary = data.buildings[kind]
			ok(more.get("attack", "") == plain.get("attack", "") and more.family == plain.family and more.get("range", 0.0) >= plain.get("range", 0.0) and more.tier == plain.tier + 1, "%s is the same thing, only better" % kind)
			ok(Models.get_mesh(kind).get_aabb().size.length() >= Models.get_mesh(kind.trim_suffix("+")).get_aabb().size.length() and Models.get_mesh(kind).surface_get_array_len(0) > Models.get_mesh(kind.trim_suffix("+")).surface_get_array_len(0) + 200, "%s looks like more" % kind)
	for item: String in data.gear:
		if data.gear[item] is Dictionary and data.gear[item].has("costs"):
			ok(data.gear[item].costs.size() == 2, "two steps of %s" % item)
	ok([1, 2, 3, 5, 6, 8, 9, 30].map(func(n: int) -> int: return PlusModels.gear_at("guard", n)) == [0, 0, 1, 1, 2, 2, 3, 3], "new gear at levels 3, 6 and 9")
	ok(PlusModels.gear_at("dragon", 9) == 0 and PlusModels.gear_at("raider", 9) == 0 and PlusModels.dressed("archer", 6) == "archer:gear2" and PlusModels.dressed("archer", 1) == "archer", "dragons and raiders wear none")
	for kind: String in PlusModels.PEOPLE + PlusModels.BEASTS.keys() + ["catapult", "my_ram"]:
		var last := Models.get_mesh(kind).surface_get_array_len(0)
		for n in 3:
			var now := Models.get_mesh("%s:gear%d" % [kind, n + 1]).surface_get_array_len(0)
			ok(now > last, "%s wears more at gear %d" % [kind, n + 1])
			last = now


func _test_upgrades() -> void:
	var sim := _sim(5)
	sim.players[0].supplies = 500
	var t := _build_tower(sim)
	ok(sim.apply(0, {"c": "upgrade", "tile": t, "kind": "crossbow_tower"}) != "", "no skipping tiers")
	ok(sim.apply(0, {"c": "upgrade", "tile": t, "kind": "house"}) != "", "no odd upgrades")
	sim.buildings[t].hp -= 30.0
	ok(_rise(sim, t, "arrow_tower") == "", "rock to arrow")
	ok(sim.buildings[t].hp == float(sim.building_specs.arrow_tower.hp) - 30.0, "an upgrade keeps old damage")
	ok(sim.apply(0, {"c": "upgrade", "tile": t, "kind": "mage_tower"}) != "", "the branch is a choice")
	ok(_rise(sim, t, "crossbow_tower") == "", "arrow to crossbow")
	ok(sim.apply(0, {"c": "upgrade", "tile": t, "kind": "crossbow_tower+"}) == "" and sim.apply(0, {"c": "upgrade", "tile": t, "kind": "crossbow_castle"}) == "that needs a Star Heart", "legendary needs the find")
	sim.add_player(1, "Ben")
	sim._wash_up_relic()
	ok(sim.relic == "shore", "the Star Heart washes up")
	sim.apply(0, {"c": "move", "squad": sim.squads[0].id, "tile": sim.relic_tile})
	for i in 400:
		sim.step()
	ok(sim.relic == "found" and sim.players[0].hearts == 1, "a squad picks it up")
	ok(sim.apply(0, {"c": "upgrade", "tile": t, "kind": "crossbow_castle"}) == "" and sim.players[0].hearts == 0, "one legendary, then it is spent")
	ok(sim.players[1].hearts == 1, "everyone gets their own Star Heart")
	sim.dispose()


## Seconds for ten rats to chew through a building, or 99 if they can't.
func _rats_against(kind: String) -> float:
	var sim := _sim(5)
	sim.phase = CoreSim.FIGHT
	sim.wave = 1
	sim.players[0].supplies = 500
	var t := _build_tower(sim)
	sim.buildings[t].spec = sim.building_specs[kind].duplicate()
	sim.buildings[t].spec.erase("attack")
	sim.buildings[t].hp = sim.buildings[t].spec.hp
	for other: int in sim.buildings.keys():
		if other != t:
			sim.buildings.erase(other)
	sim._buildings_changed()
	sim.units.clear()
	sim.squads.clear()
	for i in 10:
		var beside := sim.island.step_tile(t, i % 4)
		if sim.can_stand(beside):
			sim._add_unit("rat", sim.island.center_x(beside), sim.island.center_y(beside))
	sim._pending_boats.append({"kind": "rat", "count": 1, "delay": 9999.0})
	for i in 20 * 99:
		sim.phase = CoreSim.FIGHT
		sim._step_foe_only()
		if not sim.buildings.has(t):
			return i / 20.0
	return 99.0


func _test_rats() -> void:
	var rock := _rats_against("tower")
	var arrow := _rats_against("arrow_tower")
	print("ten rats eat a rock tower in %.0f s, an arrow tower in %.0f s" % [rock, arrow])
	ok(rock < 15.0, "rats wreck a first tier tower")
	ok(arrow > rock * 2.0, "second tier holds out much longer")
	ok(_rats_against("crossbow_tower") == 99.0, "ten rats break on third tier spikes")
	ok(_rats_against("crossbow_castle") == 99.0, "and on the castle")


func _test_gear() -> void:
	var sim := _sim(5)
	sim.players[0].supplies = 500
	sim.add_player(1, "Ben")
	ok(sim.apply(0, {"c": "gear", "item": "armor"}) == "you need a forge first", "gear needs a forge")
	for t in sim.island.level.size():
		if sim.apply(0, {"c": "build", "kind": "forge", "tile": t}) == "":
			break
	ok(sim.apply(0, {"c": "gear", "item": "armor"}) == "", "buy armor")
	ok(sim.squads_of(0)[0].members[0].max_hp > 46.0 and sim.squads_of(1)[0].members[0].max_hp > 46.0, "gear is for the whole team")
	sim.add_player(2, "Cat")
	ok(sim.squads_of(2)[0].members[0].max_hp > 46.0, "late arrivals get it too")
	ok(sim.apply(0, {"c": "gear", "item": "hats"}) != "", "no such gear")
	for i in sim.gear_specs.armor.costs.size() - 1:
		sim.apply(0, {"c": "gear", "item": "armor"})
	ok(sim.apply(0, {"c": "gear", "item": "armor"}) == "that's as good as it gets", "gear tops out")
	sim.dispose()


func _test_witch() -> void:
	var sim := _sim(5)
	sim.phase = CoreSim.FIGHT
	sim.wave = 1
	var house: int = sim.buildings.keys()[0]
	var before: float = sim.buildings[house].hp
	sim.units.clear()
	sim.squads.clear()
	var u := sim._add_unit("witch", sim.island.center_x(house) - 0.8, sim.island.center_y(house))
	for i in 100:
		sim.step()
	ok(sim.buildings[house].hp < before and not u.dead, "witches hurt houses from a distance")
	sim.dispose()


## Towers all round the last house once left raiders standing still for ever.
func _test_walled_in_house() -> void:
	var sim := _sim(5)
	var house: int = sim.buildings.keys()[0]
	for t: int in sim.buildings.keys():
		if t != house:
			sim.buildings.erase(t)
	for dir in 4:
		if sim.island.can_step(house, dir):
			sim._add_building("tower", sim.island.step_tile(house, dir))
	sim.units.clear()
	sim.squads.clear()
	for kind: String in ["raider", "witch"]:
		for i in 6:
			var l: Array = sim.island.landings[i]
			sim._add_unit(kind, sim.island.center_x(l[0]), sim.island.center_y(l[0]))
	for t: int in sim.buildings:
		sim.buildings[t].spec = sim.buildings[t].spec.duplicate()
		sim.buildings[t].spec.erase("attack")
	sim.phase = CoreSim.FIGHT
	sim.wave = 1
	for i in 20 * 180:
		sim.step()
	ok(sim.phase == CoreSim.LOST, "raiders break through to a walled in house")
	sim.dispose()


func _test_secret_upgrades() -> void:
	for kind: String in ["crossbow_tower+", "crystal_tower+"]:
		ok(BuildingPanel.open_upgrades(kind, 0).is_empty(), "%s keeps its secret" % kind)
		ok(BuildingPanel.open_upgrades(kind, 1).size() == 1, "%s shows its secret once found" % kind)
	ok(BuildingPanel.open_upgrades("tower+", 0).size() == 2, "ordinary upgrades always show")


## Rings the first house with walls and one gate.
func _test_walls() -> void:
	var sim := _sim(5)
	sim.players[0].supplies = 500
	var house := -1
	for t: int in sim.buildings.keys():
		var open := 0
		for dir in 4:
			open += 1 if sim.island.can_step(t, dir) else 0
		if open >= 2 and house < 0:
			house = t
	for t: int in sim.buildings.keys():
		if t != house:
			sim.buildings.erase(t)
	sim._buildings_changed()
	var seen := {}
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var t := house + dy * sim.island.size + dx
			if t != house and sim.island.level[t] > 0:
				seen[t] = true
	var gate := -1
	for t: int in seen:
		if gate < 0 and sim.island.ramp[t] < 0 and sim.nav.is_near(house, t):
			for dir in 4:
				var out := sim.island.step_tile(t, dir)
				if gate < 0 and out != house and not seen.has(out) and sim.island.can_step(t, dir):
					gate = t
	ok(sim.apply(0, {"c": "build", "kind": "gatehouse", "tile": gate}) == "", "build a gatehouse")
	for s in sim.squads:
		s.tile = sim._free_tile_near(sim.island.landings[-1][0])
	for t: int in seen:
		if t != gate:
			sim.apply(0, {"c": "build", "kind": "wall", "tile": t})
	var field := sim.nav.field_to("probe home", [gate], true)
	ok(sim.nav.may_enter(sim.island.step_tile(gate, 0), gate, true) or sim.nav.may_enter(sim.island.step_tile(gate, 1), gate, true)
		or sim.nav.may_enter(sim.island.step_tile(gate, 2), gate, true) or sim.nav.may_enter(sim.island.step_tile(gate, 3), gate, true), "squads may walk through a gate")
	var foe_in := false
	for dir in 4:
		foe_in = foe_in or sim.nav.may_enter(sim.island.step_tile(gate, dir), gate, false)
	ok(not foe_in and field.size() > 0, "raiders may not")
	ok(_rise(sim, gate, "great_gatehouse") == "" and sim.nav.gates.has(gate), "a better gate still opens")
	# Every beach walled off is refused.
	var refused := false
	for l: Array in sim.island.landings:
		refused = refused or sim.apply(0, {"c": "build", "kind": "gatehouse", "tile": l[0]}) == "leave some beach open"
	ok(refused, "raiders always have somewhere to land")
	sim.dispose()


func _test_muster() -> void:
	var sim := _sim(5)
	sim.players[0].supplies = 500
	for t in sim.island.level.size():
		if sim.apply(0, {"c": "build", "kind": "forge", "tile": t}) == "":
			break
	ok(sim.squads[0].members.size() == 5, "squads start small")
	sim.apply(0, {"c": "gear", "item": "muster"})
	ok(sim.squads[0].members.size() == 7, "and grow")
	sim.apply(0, {"c": "gear", "item": "muster"})
	ok(sim.squads[0].members.size() == 9 and sim.apply(0, {"c": "gear", "item": "muster"}) != "", "up to nine")
	sim.dispose()


func _test_fallen() -> void:
	var sim := _sim(5)
	sim.add_player(1, "Ben")
	var s := sim.squads_of(0)[0]
	sim.phase = CoreSim.FIGHT
	sim.wave = 1
	sim._pending_boats.append({"kind": "rat", "count": 1, "delay": 9999.0})
	var before := 0.0
	for b: CoreBuilding in sim.buildings.values():
		before += b.max_hp
	for m in s.members.slice(1):
		m.dead = true
	for i in 500:
		sim.step()
	var after := 0.0
	for b: CoreBuilding in sim.buildings.values():
		after += b.max_hp
	ok(s.members.is_empty() and after == before + 50.0, "the last soldier shelters in a house and strengthens it")
	sim._pending_boats.clear()
	sim._end_wave()
	ok(s.members.is_empty(), "no free comeback after a wave")
	sim.players[1].supplies = 50
	ok(sim.apply(1, {"c": "reinforce", "squad": s.id}) == "" and s.members.size() == 5 and sim.players[1].supplies == 45, "a friend can pay to bring a squad back")
	ok(sim.apply(1, {"c": "reinforce", "squad": s.id}) == "that squad is full", "but not overfill it")
	sim.dispose()


func _test_sharing() -> void:
	var sim := _sim(5)
	sim.add_player(1, "Ben")
	sim.add_player(2, "Cat")
	var spot := sim._free_tile_near(sim.island.landings[0][0])
	ok(sim.apply(0, {"c": "move", "squad": sim.squads_of(0)[0].id, "tile": spot}) == "", "first in")
	ok(sim.apply(1, {"c": "move", "squad": sim.squads_of(1)[0].id, "tile": spot}) == "", "a friend may share the spot")
	ok(sim.apply(2, {"c": "move", "squad": sim.squads_of(2)[0].id, "tile": spot}) == "two squads are there already", "never three")
	sim.dispose()


## Every mix of early players and late arrivals: nobody loses a squad, and the island never overflows by much.
func _test_late_joiners() -> void:
	for early in range(1, 7):
		var sim := _sim(20 + early)
		for p in range(1, early):
			sim.add_player(p, "P%d" % p)
		for p in early:
			sim.players[p].supplies = 500
			for i in 5:
				sim.apply(p, {"c": "recruit"})
		sim.phase = CoreSim.LULL
		sim.lull_left = 9999.0
		var line := "%d early (%d squads):" % [early, sim.squads.size()]
		for late in range(early, 6):
			var had := sim.squads.size()
			sim.add_player(late, "Late%d" % late)
			var got := sim.squads_of(late).size()
			line += " +%d" % got
			ok(got == (2 if late < 4 else 1) and sim.squads.size() == had + got, "a late joiner gets a fair start")
			ok(sim.squads.size() <= 13, "and the island never overflows")
			had = sim.squads.size()
			sim.players[late].supplies = 500
			for i in 5:
				sim.apply(late, {"c": "recruit"})
			ok(sim.squads.size() <= maxi(8, had), "hiring can't get round it")
		print(line, " = ", sim.squads.size())
		# Leaving and coming back earns nothing.
		var held := sim.squads.size()
		sim.players[0].supplies = 3
		for i in 4:
			sim.remove_player(0)
			sim.add_player(0, "Ann")
		ok(sim.players[0].supplies == 3 and sim.squads.size() == held, "rejoining gives back what you had, no more")
		sim.dispose()


func _test_keep_going() -> void:
	var sim := _sim(5)
	sim.wave = 8
	sim.phase = CoreSim.WON
	ok(sim.apply(0, {"c": "vote", "for": "stay"}) == "" and sim.phase == CoreSim.LULL, "keep going after winning")
	for n in 12:
		sim.phase = CoreSim.LULL
		sim._pending_boats.clear()
		sim.apply(0, {"c": "next_wave"})
		ok(not sim._pending_boats.is_empty(), "wave %d has boats" % sim.wave)
	ok(int(sim.meta().waves) == 0, "no last wave any more")
	sim.dispose()


func _test_kills_pay() -> void:
	var sim := _sim(9)
	sim._start_wave()
	var before: int = sim.players[0].supplies
	for i in sim._wave_foes:
		if i == sim._wave_foes / 2 + 1:
			ok(sim.players[0].supplies > before, "raiders pay during the fight")
		var u := CoreUnit.new()
		sim._pay_for_kill(u)
	ok(sim.players[0].supplies == before + int(sim.rules.kill_supplies), "a whole wave pays the full amount")
	sim._pay_for_kill(CoreUnit.new())
	ok(sim.players[0].supplies == before + int(sim.rules.kill_supplies), "and never more")
	sim.dispose()


func _test_pause_and_color() -> void:
	var sim := _sim(9)
	sim.add_player(7, "Kit", 8)
	ok(sim.players[7].color == 8, "joins in the color they like")
	sim.add_player(8, "Sam", 8)
	ok(sim.players[8].color != 8, "but not one that is taken")
	ok(sim.apply(8, {"c": "color", "color": 8}) != "" and sim.apply(8, {"c": "color", "color": 99}) != "" and sim.apply(8, {"c": "color"}) != "", "no taken or made-up colors")
	ok(sim.apply(8, {"c": "color", "color": 9}) == "" and sim.players[8].color == 9, "change color")
	ok(Palette.PLAYERS.size() == int(sim.rules.player_colors), "every color can be drawn")
	sim._start_wave()
	sim.apply(7, {"c": "pause"})
	var then := sim.tick
	for i in 40:
		sim.step()
	ok(sim.tick == then and sim.boats.is_empty(), "nothing moves while paused")
	ok(sim.apply(8, {"c": "pause"}) == "", "a friend can start it again")
	sim.step()
	ok(sim.tick == then + 1, "and on it goes")
	sim.dispose()


func _test_house_heals() -> void:
	var sim := _sim(5)
	sim.players[0].supplies = 50
	var hurt := sim.squads[0]
	var fallen := sim.squads[1]
	for m in hurt.members.slice(3) + fallen.members:
		m.dead = true
	sim._sweep_dead()
	sim._start_wave()
	sim._end_wave()
	ok(hurt.members.size() == 3, "a plain house sends nobody")
	sim.apply(0, {"c": "upgrade", "tile": sim.buildings.keys()[0], "kind": "stone_house"})
	for want: int in [4, 5, 5]:
		sim.players[0].offer = []  # no card is taken for them, or "More friends" would muddle the count
		sim._start_wave()
		sim._end_wave()
		ok(hurt.members.size() == want, "an upgraded house sends one soldier a wave (%d)" % hurt.members.size())
	ok(fallen.members.is_empty(), "but does not raise a fallen squad")
	sim.dispose()


func _test_safe_bonus() -> void:
	var sim := _sim(5)
	sim.phase = CoreSim.LULL
	sim._start_wave()
	sim._end_wave()
	var perfect: int = sim.take_events().filter(func(e: Dictionary) -> bool: return e.e == "cleared")[0].pay
	sim._start_wave()
	var house: CoreBuilding = sim.buildings.values()[0]
	sim._hurt_building(house, 9999.0)
	sim._end_wave()
	var dented: int = sim.take_events().filter(func(e: Dictionary) -> bool: return e.e == "cleared")[0].pay
	ok(perfect == dented + 3, "every house saved pays (%d, %d)" % [perfect, dented])
	sim.dispose()


func _test_dragon() -> void:
	var sim := _sim(5)
	sim.players[0].supplies = 500
	var mine := sim.squads_of(0)[0]
	var foot := sim.units.size()
	mine.kind = "dragon"
	mine.tile = -1
	sim.units = sim.units.filter(func(u: CoreUnit) -> bool: return u.squad != mine)
	mine.members.clear()
	mine.grown = 4
	sim._add_member(mine, 6.0, 6.0)
	ok(foot == 10 and sim.units.size() == 6, "a squad rides as one dragon")
	var t := _build_tower(sim)
	_rise(sim, t, "mage_tower")
	ok(sim.apply(0, {"c": "upgrade", "tile": t, "kind": "dragon_nest"}) != "" and sim.apply(0, {"c": "build", "kind": "dragon_nest", "tile": t + 1}) != "" and sim.apply(0, {"c": "train", "squad": mine.id}) != "", "no dragons to be had in battle")
	sim.phase = CoreSim.FIGHT
	sim.wave = 1
	sim._pending_boats.append({"kind": "rat", "count": 1, "delay": 9999.0})
	for i in 60:
		sim.step()
	var spot: int = sim.island.landings[3][0]
	for i in 8:
		sim._add_unit("raider", sim.island.center_x(spot), sim.island.center_y(spot))
	ok(sim.apply(0, {"c": "move", "squad": mine.id, "tile": spot}) == "", "FOOM ordered")
	var foomed := false
	for i in 80:
		sim.step()
		foomed = foomed or sim.take_events().any(func(e: Dictionary) -> bool: return e.e == "foom" and e.r > 1.0)
	var left := sim.units.filter(func(u: CoreUnit) -> bool: return not u.home).size()
	ok(foomed and left <= 4, "FOOM and the fire after it break a crowd (%d left)" % left)
	var witch := sim._add_unit("witch", sim.island.center_x(spot), sim.island.center_y(spot))
	var rider := mine.members[0]
	rider.x = witch.x + 0.5
	rider.y = witch.y
	rider.fighting = false
	sim._rebuild_buckets()
	ok(sim._nearest(witch.x, witch.y, 2.5, true) != rider, "witches can't reach a circling dragon")
	rider.fighting = true
	ok(sim._nearest(witch.x, witch.y, 2.5, true) == rider, "but they can when it swoops")
	ok(sim.apply(0, {"c": "move", "squad": mine.id, "tile": spot}) != "", "then it needs a breath")
	rider.fighting = false
	rider.wait = 0.0
	mine.wait = 5.0
	sim.take_events()
	var prey := sim._add_unit("raider", rider.x, rider.y)
	sim._rebuild_buckets()
	sim._step_dragon(rider)
	ok(prey.hp < 36.0 and mine.wait > 4.0, "small fooms come by themselves and don't use up the big one")
	mine.members[0].dead = true
	sim.step()
	ok(sim.apply(0, {"c": "reinforce", "squad": mine.id}) == "" and mine.members.size() == 1, "a fallen dragon can come back")
	CoreCodec.pack(sim)
	sim.dispose()


func _test_repair() -> void:
	var sim := _sim(5)
	var b: CoreBuilding = sim.buildings.values()[0]
	ok(sim.apply(0, {"c": "repair", "tile": b.tile}) == "good as new already", "nothing to mend")
	b.hp = 10.0
	sim.players[0].supplies = 1
	ok(sim.apply(0, {"c": "repair", "tile": b.tile}) == "" and b.hp == 70.0, "mend what you can afford")
	sim.players[0].supplies = 50
	ok(sim.apply(0, {"c": "repair", "tile": b.tile}) == "" and b.hp == b.max_hp, "then the rest")
	b.hp = b.max_hp - 60.0
	var calm := sim.repair_cost(b)
	sim.phase = CoreSim.FIGHT
	ok(calm == 1 and sim.repair_cost(b) == 2, "mending in a fight costs double")
	sim.dispose()


func _test_own_house() -> void:
	var sim := _sim(5)
	sim.add_player(1, "Ben")
	var houses: Array = sim.buildings.keys()
	ok(sim.apply(0, {"c": "claim", "tile": houses[0]}) == "" and sim.apply(1, {"c": "claim", "tile": houses[0]}) == "", "friends may share a flag")
	sim._start_wave()
	sim._end_wave()
	var had: int = sim.players[0].supplies
	ok(sim.players[0].score == 175 and sim.players[1].score == 175, "every house saved scores for everyone")
	for p: Dictionary in sim.players.values():
		p.offer = []  # or a crate of supplies might be picked for them
	sim._start_wave()
	sim._hurt_building(sim.buildings[houses[0]], 9999.0)
	sim._end_wave()
	ok(sim.players[0].score == 325 and sim.players[1].score == 325, "a lost house takes nothing away, from anyone")
	ok(sim.players[0].supplies == had + 3 + 2 * 3, "and only the ones still standing pay: %d" % (sim.players[0].supplies - had))
	ok(sim.apply(0, {"c": "claim", "tile": houses[1]}) == "", "move your flag whenever you like")
	sim.dispose()
	var high := 0
	var all := 0
	for n in 150:
		sim = CoreSim.new(GameData.all(), 5000 + n)
		ok(sim.houses_standing() == 4, "four houses on a big island")
		for t: int in sim.buildings:
			all += 1
			high += 1 if sim.island.level[t] > 1 else 0
		sim.dispose()
	ok(high > all * 0.3 and high < all * 0.75, "houses like high ground a little: %d of %d" % [high, all])


func _test_cards_and_levels() -> void:
	var sim := _sim(5)
	var s: CoreSquad = sim.squads[0]
	ok(sim.players[0].offer.is_empty() and sim.apply(0, {"c": "card", "card": "strong"}) != "", "no cards before the first wave")
	sim._start_wave()
	sim._end_wave()
	var hand: Array = sim.players[0].offer
	ok(hand.size() == 3, "three cards after a wave")
	ok(sim.apply(0, {"c": "card", "card": "free lunch"}) != "", "only your own cards")
	ok(sim.apply(0, {"c": "card", "card": hand[0]}) == "" and sim.trained(hand[0]) == 1 and sim.players[0].offer.is_empty(), "pick one")
	sim._start_wave()
	sim._end_wave()
	sim._start_wave()
	sim._end_wave()
	var total := 0
	for c: String in sim.training:
		total += int(sim.training[c])
	ok(total == 1 and sim.players[0].offer.size() == 3 and sim.players[0].hands.size() == 1, "two upgrades wait for you, and nobody picks for you")
	var line_up: Array = sim.players[0].hands[0].duplicate()
	var missed := str(sim.players[0].offer[0])
	ok(sim.apply(0, {"c": "card", "card": missed}) == "" and sim.players[0].offer.size() > 0 and sim.players[0].offer.all(func(c: String) -> bool: return c in line_up) and sim.players[0].hands.is_empty(), "after the first comes the second")
	sim._start_wave()
	sim._end_wave()
	sim.apply(0, {"c": "card", "card": str(sim.players[0].offer[0])})
	ok(sim.players[0].offer.size() == 3, "and then the newest")
	sim.training.clear()
	s.level = 1
	s.deeds = 0
	var foe := sim._add_unit("raider", 5.0, 5.0)
	var plain := sim._gear_factor(s.members[0], "blades")
	var health := sim._gear_factor(s.members[0], "armor")
	for i in 6:
		sim._did_well(s, 1)
	ok(s.level == 2 and sim._gear_factor(s.members[0], "blades") > plain and sim._gear_factor(s.members[0], "armor") > health, "beating raiders makes a squad better")
	sim._train(0, "shield")
	var before: float = s.members[0].hp
	sim._hurt(s.members[0], 10.0)
	ok(is_equal_approx(before - s.members[0].hp, 8.5), "a shield wall takes some of every blow")
	foe.hp = 1.0
	sim._hurt(foe, 5.0, s)
	ok(foe.dead and s.deeds == 7, "a squad gets the credit")
	for i in 400:
		sim._did_well(s, 5)
	ok(s.level == sim.rules.squad_levels.size() + 1, "levels stop somewhere")
	for i in 60:
		sim._deal_cards()
	for c: String in sim.cards:
		ok(sim.trained(c) <= sim.most_of(c), "%s stops at its limit" % c)
	sim.dispose()


func _test_shared_cards() -> void:
	var sim := _sim(5)
	sim.add_player(1, "Ben")
	var bens: CoreUnit = sim.squads_of(1)[0].members[0]
	var before := bens.max_hp
	sim._start_wave()
	sim._end_wave()
	sim.players[0].offer = ["tough"]
	ok(sim.apply(0, {"c": "card", "card": "tough"}) == "" and bens.max_hp > before, "a friend's pick helps my squads too")
	ok(sim.players[1].offer.size() == 3, "I still get my own pick")
	ok(sim.meta().players[0].training == sim.meta().players[1].training, "one list for the whole team")
	sim.add_player(2, "Cat")
	ok(sim._gear_factor(sim.squads_of(2)[0].members[0], "armor") > 1.0, "someone who joins late has the team's upgrades")
	ok(sim.most_of("tough") > int(sim.cards.tough.most) and sim.most_of("fire") == 1, "more friends, more picks")
	sim.dispose()


## Bigger islands used to send squads all the way round a hill (2026-12-24).
func _test_short_ways() -> void:
	for sd in range(1, 9):
		var isle := CoreIsland.generate(17, sd * 37)
		var far := isle._ramp_spots().filter(func(s: Array) -> bool: return not isle._walks(s[0], isle.step_tile(s[0], s[1]), CoreIsland.LONGEST_WAY_ROUND))
		ok(far.size() <= 3, "island %d has short ways up: %d are long" % [sd, far.size()])
	var c := _campaign(5)
	var old: Dictionary = c.to_dict().duplicate(true)
	old.home.erase("slopes")
	old.home.buildings.append({"kind": "tower", "tile": int(c.home.slopes[0][0])})
	var again := CoreCampaign.new(GameData.all())
	ok(again.from_dict(old) and not again.home.slopes.is_empty(), "an older home gets shortcuts too")
	var isle := again.island()
	ok(again.home.buildings.all(func(b: Dictionary) -> bool: return isle.ramp[int(b.tile)] < 0), "but never under a building")
	var third := CoreCampaign.new(GameData.all())
	ok(third.from_dict(JSON.parse_string(JSON.stringify(again.to_dict()))) and third.island().ramp == isle.ramp, "and they stay put when saved")


func _test_maps() -> void:
	var book: Dictionary = GameData.all().maps
	var m := CoreMap.new(book)
	var c := m.island.level.size() / 2
	ok(m.problems().any(func(p: Dictionary) -> bool: return p.what == "no_houses"), "a new map wants houses")
	ok(m.paint("land", 0) != "" and m.paint("land", 9999) != "", "water all around")
	ok(m.paint("slope", c) != "" and m.paint("house", 0) != "", "no slope on flat ground, no house in the sea")
	m.remember()
	m.paint("hill", c)
	ok(m.problems().any(func(p: Dictionary) -> bool: return p.what == "cut_off" and p.tiles == [c]), "a hill needs a way up")
	ok(m.paint("slope", c - 1) == "" and m.problems().size() == 1, "a slope beside it will do")
	m.undo()
	ok(m.island.level[c] == 1 and m.can_redo(), "undo")
	m.redo()
	ok(m.island.level[c] == 2 and m.island.ramp[c - 1] == 0, "redo")
	m.paint("land", c)
	ok(m.island.ramp[c - 1] == -1, "a slope to nowhere goes away")
	ok(m.paint("villagers", c) == "" and m.villagers == "spear" and m.paint("villagers", c) == "" and m.villagers == "guard", "villagers of another kind")
	m.paint("house", c)
	ok(m.villagers == "" and m.houses == [c], "one thing on a tile")
	m.paint("sea", c)
	ok(m.houses.is_empty(), "no house in the sea")
	# Scribble all over it, the way small kids do. Fixing must always work, and the result must really play.
	var rng := CoreRng.new(77)
	for round_index in 20:
		var wild := CoreMap.new(book)
		if round_index % 2 == 0:
			wild.surprise(round_index + 1)
			ok(wild.problems().is_empty(), "a surprise can be played")
		for i in 20 + rng.below(160):
			wild.paint(["sea", "land", "hill", "peak", "slope", "house", "villagers"][rng.below(7)], rng.below(wild.island.level.size()))
		if round_index == 7:
			for t in wild.island.level.size():
				wild.paint("sea", t)
		if round_index == 9:
			for t in wild.island.level.size():
				wild.paint("peak", t)
		wild.fix()
		ok(wild.problems().is_empty(), "fixed scribble %d: %s" % [round_index, wild.problems()])
		var before := wild._tiles()
		wild.fix()
		ok(wild._tiles() == before, "nothing to fix twice")
		wild.title = "Puffin Rock"
		wild.maker = "Maddie"
		var again := CoreMap.from_dict(book, JSON.parse_string(JSON.stringify(wild.to_dict())))
		ok(again != null and again.to_dict() == wild.to_dict(), "saved and loaded")
		var sim := CoreSim.new(GameData.all(), 5, again.setup())
		sim.add_player(0, "Ann")
		ok(sim.houses_standing() == wild.houses.size() and sim.meta().place.maker == "Maddie", "it can be played")
		ok(sim.squads.any(func(s: CoreSquad) -> bool: return s.villagers) == (wild.villagers != ""), "villagers live there")
		if round_index < 6:
			sim.apply(0, {"c": "next_wave"})
			var ticks := 0
			while sim.phase == CoreSim.FIGHT and ticks < 20 * 200:
				sim.step()
				ticks += 1
			ok(sim.phase != CoreSim.FIGHT, "a wave on it comes to an end")
		sim.dispose()
	for junk: Variant in [null, 5, {}, {"size": 17, "tiles": "1"}, {"size": 99, "tiles": ""}, {"size": 17, "tiles": "1".repeat(289)}, {"size": 17, "tiles": "z".repeat(289)}]:
		ok(CoreMap.from_dict(book, junk) == null, "not a map")
	var odd := CoreMap.from_dict(book, {"size": 17, "tiles": "0".repeat(289), "houses": [4, "x", NAN, -3], "villagers": "dragon", "title": "a\nb".repeat(30), "id": 7})
	ok(odd != null and odd.houses.is_empty() and odd.villagers == "" and odd.title.length() <= 20 and not "\n" in odd.title, "junk inside a map is dropped")


func _test_family_islands() -> void:
	var m := CoreMap.new(GameData.all().maps)
	m.surprise(4)
	m.title = "Goose Bay"
	m.maker = "James"
	var landed := 0
	for sd in range(1, 41):
		var c := _campaign(sd)
		c.home.trips = 4
		c.home.met = c.book.quests.keys()
		c._learn("spear")
		var plain := c.trip_setup("normal")
		c.maps = [m]
		var t := c.trip_setup("normal")
		if t.has("place"):
			landed += 1
			ok(t.trip.island == plain.trip.island and t.trip.title == "Goose Bay" and "James" in t.trip.story, "same rewards, James's island")
			ok(plain.trip.island != "village" and t.island.level == m.island.level, "it is the island he made")
	ok(landed > 3 and landed < 25, "some trips land on a family island: %d of 40" % landed)
	var c := _campaign(5)
	var gold := int(c.home.gold)
	var visit := c.visit_setup(m)
	c.finish(visit.trip, {"won": true})
	ok(int(c.home.gold) == gold + 15 and int(c.home.trips) == 0, "visiting pays a little and uses no trip")


func _test_bosses() -> void:
	var sim := CoreSim.new(GameData.all(), 5, {"waves": [1, 1, 2], "bosses": {"2": "rat_king", "3": "giant"}, "boss_power": 0.5, "trip": {"kind": "trip", "title": "", "story": ""}})
	sim.add_player(0, "Ann")
	ok(sim.waves.size() == 3 and sim._boss_of(1) == "" and sim._boss_of(2) == "The Rat King" and sim._boss_of(4) == "", "a boss in its own wave")
	ok(GameData.all().waves[0].size() == 1, "the wave list itself stays as it was")
	sim.wave = 1
	ok(sim.meta().boss_next == "The Rat King", "everyone is told who is coming")
	sim._start_wave()
	var king: Array = sim._pending_boats.filter(func(b: Dictionary) -> bool: return b.kind == "rat_king")
	ok(king.size() == 1 and king[0].count == 1 and king[0].tough < 0.7, "one of him, and gentler early on")
	var alone: float = king[0].tough
	sim.wave = 1
	sim._pending_boats.clear()
	sim.add_player(1, "Ben")
	sim.add_player(2, "Cat")
	sim._start_wave()
	king = sim._pending_boats.filter(func(b: Dictionary) -> bool: return b.kind == "rat_king")
	ok(king.size() == 1 and king[0].tough > alone, "still one with three players, but tougher")
	var boss := sim._add_unit("rat_king", 8.5, 8.5)
	for i in 20 * 60:
		sim._step_calls(boss)
	var rats := sim.units.filter(func(u: CoreUnit) -> bool: return u.kind == "rat").size()
	ok(rats == int(boss.spec.calls.most), "he calls rats, but there is an end to them: %d" % rats)
	var giant := sim._add_unit("giant", 4.5, 8.5)
	var hit := sim._add_unit("guard", 4.8, 8.5)
	var beside := sim._add_unit("guard", 4.8, 8.9)
	giant.target = hit
	giant.wait = 0.0
	sim._swing(giant)
	ok(hit.hp < 0.0 and beside.hp < beside.max_hp and beside.hp > hit.hp, "his club catches whoever stands too near")
	sim.dispose()
	var book: Dictionary = GameData.all().campaign
	for choice: String in book.trip_waves:
		ok(book.boss_power[choice].size() == book.trip_waves[choice].size(), "boss power for every stage of %s" % choice)
		for list: Array in book.trip_waves[choice]:
			ok(list.size() == 10, "ten waves")
	for isle: Dictionary in book.islands.values() + [book.last] + [{"bosses": GameData.all().rules.quick_bosses}] + book.attack_bosses.map(func(b: Dictionary) -> Dictionary: return {"bosses": b}):
		ok(not isle.bosses.is_empty() and isle.bosses.values().all(func(k: String) -> bool: return GameData.all().units[k].has("boss")), "every battle has a real boss")


func _test_lone_witch() -> void:
	var sim := _sim(5)
	var guards: CoreSquad = sim.squads[0]
	sim._start_wave()
	sim._pending_boats.clear()
	var spot := -1
	for t in sim.island.level.size():
		var d := sqrt(float((t % 13 - guards.tile % 13) ** 2 + (t / 13 - guards.tile / 13) ** 2))
		if sim.can_stand(t) and d > 1.9 and d < 2.4 and sim.nav.field_to("probe", [guards.tile], true)[t] >= 0:
			spot = t
	sim.squads[1].tile = sim.island.landings[0][0]
	sim._add_unit("witch", sim.island.center_x(spot), sim.island.center_y(spot))
	for i in 500:
		sim.step()
	ok(sim.phase == CoreSim.LULL, "a lone witch gets chased down, and the wave can end")
	for i in 200:
		sim.step()
	ok(guards.members.all(func(u: CoreUnit) -> bool: return sim.island.tile_at(u.x, u.y) == guards.tile), "then they come back to their post")
	sim.dispose()


func _test_lazy_dragon() -> void:
	var sim := _sim(5)
	var s: CoreSquad = sim.squads[0]
	for m in s.members:
		m.dead = true
	sim._sweep_dead()
	s.kind = "dragon"
	s.tile = -1
	sim._add_member(s, 6.0, 6.0)
	sim._start_wave()
	sim._pending_boats.clear()
	for i in 6:
		sim._add_unit("raider", 8.0 + i * 0.1, 8.0)
	var big := false
	for i in 200:
		sim.step()
		for e in sim.take_events():
			big = big or (e.e == "foom" and e.r > 1.0)
	ok(big, "a dragon FOOMs by itself when nobody tells it where")
	sim.dispose()


func _test_tower_gear() -> void:
	var sim := _sim(5)
	sim.players[0].supplies = 900
	sim.add_player(1, "Ben")
	var t := _build_tower(sim)
	_rise(sim, t, "arrow_tower")
	for f in sim.island.level.size():
		if sim.apply(0, {"c": "build", "kind": "forge", "tile": f}) == "":
			break
	var before := sim.range_of("arrow_tower", t)
	sim.apply(0, {"c": "gear", "item": "bows"})
	ok(sim.range_of("arrow_tower", t) > before, "bows help arrow towers")
	ok(sim.apply(0, {"c": "gear", "item": "magic"}) == "" and sim._tower_gear("star_tower") == "magic" and sim._tower_gear("tower") == "", "magic is for mages")
	sim.dispose()


func _test_sell() -> void:
	var sim := _sim(5)
	sim.add_player(1, "Ben")
	sim.players[0].supplies = 9
	var t := _build_tower(sim)
	sim.apply(0, {"c": "upgrade", "tile": t, "kind": "tower+"})
	var bens: int = sim.players[1].supplies
	ok(sim.apply(1, {"c": "sell", "tile": t}) == "" and sim.players[0].supplies == 6 and not sim.buildings.has(t), "a friend may sell it, and its builder gets half the money back")
	ok(sim.players[1].supplies == bens, "the friend earns nothing")
	ok(sim.apply(0, {"c": "sell", "tile": sim.buildings.keys()[0]}) == "houses are not for sale", "houses stay")
	sim.dispose()


func _can_reach(sim: CoreSim, s: CoreSquad, t: int) -> bool:
	return s.members.all(func(u: CoreUnit) -> bool:
		var from := sim.island.tile_at(u.x, u.y)
		return not sim.buildings.has(from) and (from == t or sim.nav.field_to("probe%d" % t, [t], true)[from] >= 0))


## Four walls that touch only at their corners: soldiers slip in between, raiders have to chew.
func _test_corner_gaps() -> void:
	var tried := 0
	for s in range(1, 60):
		if tried >= 8:
			break
		var sim := _sim(s)
		for t: int in sim.buildings.keys():
			sim.buildings.erase(t)
		sim._buildings_changed()
		sim.players[0].supplies = 900
		for t in sim.island.level.size():
			var round_it: Array = [0, 1, 2, 3].map(func(d: int) -> int: return sim.island.step_tile(t, d))
			var corners: Array = [0, 1, 2, 3].map(func(d: int) -> int: return sim.island.diagonal(t, d))
			if corners.has(-1) or round_it.any(func(n: int) -> bool: return n < 0 or sim.island.level[n] != sim.island.level[t] or sim.island.ramp[n] >= 0):
				continue
			for q in sim.squads:
				q.tile = sim.island.landings[-1][0]
			if not round_it.all(func(n: int) -> bool: return sim.apply(0, {"c": "build", "kind": "wall", "tile": n}) == "") or not _can_reach(sim, sim.squads[0], corners[0]):
				break
			tried += 1
			var from: int = sim.island.landings[0][0]
			ok(sim.nav.field_to("raiders", [t], false)[from] < 0, "raiders find no way in")
			ok(sim.apply(0, {"c": "move", "squad": sim.squads[0].id, "tile": t}) == "", "order a squad in")
			var never_on_a_wall := true
			for i in 20 * 40:
				sim.step()
				for u in sim.squads[0].members:
					never_on_a_wall = never_on_a_wall and not sim.buildings.has(sim.island.tile_at(u.x, u.y))
			var there := sim.squads[0].members.filter(func(u: CoreUnit) -> bool: return sim.island.tile_at(u.x, u.y) == t).size()
			ok(there == 5, "everyone slips through the corner gap (%d)" % there)
			ok(never_on_a_wall, "without walking over a wall")
			break
		sim.dispose()
	ok(tried >= 5, "enough corners to try (%d)" % tried)


## Walls round a plot whose only way in is a gatehouse at the corner. Soldiers must get in, raiders must not.
func _test_corner_gate() -> void:
	var tried := 0
	var inside := 0
	for s in range(1, 40):
		if tried >= 6:
			break
		var sim := _sim(s)
		for t: int in sim.buildings.keys():
			sim.buildings.erase(t)
		sim._buildings_changed()
		sim.players[0].supplies = 900
		for t in sim.island.level.size():
			# t is the yard; its eight neighbours become the ring, with the gate cornerwise from it.
			var ring: Array[int] = []
			for dir in 4:
				ring.append(sim.island.diagonal(t, dir))
				ring.append(sim.island.step_tile(t, dir))
			if ring.has(-1) or not ring.all(func(n: int) -> bool: return sim.island.level[n] == sim.island.level[t] and sim.island.ramp[n] < 0):
				continue
			var gate := ring[0]
			for q in sim.squads:
				q.tile = sim.island.landings[-1][0]
			var fine := sim.apply(0, {"c": "build", "kind": "gatehouse", "tile": gate}) == ""
			for n in ring.slice(1):
				fine = fine and sim.apply(0, {"c": "build", "kind": "wall", "tile": n}) == ""
			var way_in := false
			for dir in 4:
				var out := sim.island.step_tile(gate, dir)
				way_in = way_in or (out >= 0 and not sim.buildings.has(out) and sim.island.can_step(gate, dir)
					and _can_reach(sim, sim.squads[0], out))
			if fine and way_in:
				tried += 1
				var world := WorldView.new()
				world.island = sim.island
				world.meta = sim.meta()
				ok(world._gate_arms(gate) in [3, 6, 9, 12], "a corner gate stands diagonally")
				world.free()
				ok(sim.apply(0, {"c": "move", "squad": sim.squads[0].id, "tile": t}) == "", "order a squad into the yard")
				for i in 20 * 40:
					sim.step()
				var there := sim.squads[0].members.filter(func(u: CoreUnit) -> bool: return sim.island.tile_at(u.x, u.y) == t).size()
				inside += 1 if there == 5 else 0
				var foes := sim.nav.field_to("foe probe", [t], false)
				ok(foes[sim.island.landings[-1][0]] < 0, "raiders find no way in")
			break
		sim.dispose()
	ok(tried >= 3 and inside == tried, "soldiers walk through corner gates (%d of %d)" % [inside, tried])


func _test_votes() -> void:
	var sim := _sim(5)
	for p in [1, 2, 3]:
		sim.add_player(p, "P%d" % p)
	ok(sim.apply(0, {"c": "vote", "for": "sail"}) == "not now", "no voting mid game")
	sim.phase = CoreSim.WON
	sim.apply(0, {"c": "vote", "for": "stay"})
	sim.apply(1, {"c": "vote", "for": "stay"})
	ok(sim.phase == CoreSim.WON, "two of four is not enough")
	sim.apply(2, {"c": "vote", "for": "stay"})
	ok(sim.phase == CoreSim.LULL and sim.endless and sim.votes.is_empty(), "three of four stays")
	sim.apply(0, {"c": "vote", "for": "sail"})
	sim.apply(0, {"c": "vote", "for": "sail"})
	ok(sim.votes.is_empty(), "a vote can be taken back")
	for p in [0, 1, 2]:
		sim.apply(p, {"c": "vote", "for": "sail"})
	ok(sim.sail_away, "after staying, the group may sail at any time")
	sim.sail_away = false
	sim.phase = CoreSim.WON
	for p in 4:
		sim.apply(p, {"c": "vote", "for": "stay" if p < 2 else "sail"})
	ok(sim.sail_away, "a tie sails on")
	sim.sail_away = false
	sim.apply(0, {"c": "vote", "for": "stay"})
	sim.apply(1, {"c": "vote", "for": "stay"})
	sim.remove_player(3)
	ok(sim.phase == CoreSim.LULL, "someone leaving can settle a vote")
	sim.dispose()


## Sealing a plot with plain walls is allowed. Squads outside are told they can't get in; raiders smash their way.
func _test_sealing() -> void:
	var sealed := 0
	for s in range(1, 30):
		if sealed >= 3:
			break
		var sim := _sim(s)
		sim.players[0].supplies = 900
		for t: int in sim.buildings.keys():
			sim.buildings.erase(t)
		sim._buildings_changed()
		for t in sim.island.level.size():
			var ring: Array[int] = []
			for dir in 4:
				ring.append(sim.island.diagonal(t, dir))
				ring.append(sim.island.step_tile(t, dir))
			if ring.has(-1) or not ring.all(func(n: int) -> bool: return sim.island.level[n] == sim.island.level[t] and sim.island.ramp[n] < 0):
				continue
			for q in sim.squads:
				q.tile = sim.island.landings[-1][0]
			sim._add_building("house", t)
			if ring.any(func(n: int) -> bool: return sim.apply(0, {"c": "build", "kind": "wall", "tile": n}) != ""):
				break
			sealed += 1
			var gone: int = ring[1]
			sim.apply(0, {"c": "sell", "tile": gone})
			sim._add_building("wall", gone)
			sim.units.clear()
			sim.squads.clear()
			for i in 12:
				sim._add_unit("raider", sim.island.center_x(sim.island.landings[-1][0]), sim.island.center_y(sim.island.landings[-1][0]))
			sim.phase = CoreSim.FIGHT
			sim.wave = 1
			for i in 20 * 200:
				sim.step()
			ok(sim.phase == CoreSim.LOST, "raiders smash through a sealed wall")
			break
		sim.dispose()
	ok(sealed >= 2, "walls may seal a plot (%d)" % sealed)


func _test_early() -> void:
	var sim := _sim(5)
	ok(sim.early_bonus() == 0, "no bonus for the first wave")
	sim._start_wave()
	sim._end_wave()
	var had: int = sim.players[0].supplies
	ok(sim.apply(0, {"c": "next_wave"}) == "" and sim.players[0].supplies == had + 6, "calling a wave at once pays most")
	sim.dispose()


## Wherever a gatehouse may be built next to walls, it must turn so people can walk through it.
func _test_gates() -> void:
	var bad := 0
	var tried := 0
	for s in range(1, 13):
		var sim := _sim(s)
		var world := WorldView.new()
		world.island = sim.island
		for t in sim.island.level.size():
			if sim.why_not_build(t, "gatehouse") != "":
				continue
			for axis in 2:
				var a := sim.island.step_tile(t, axis)
				var b := sim.island.step_tile(t, axis + 2)
				var through: bool = sim.island.can_step(t, 1 - axis) and sim.island.can_step(t, 3 - axis)
				if sim.why_not_build(a, "wall") != "" or sim.why_not_build(b, "wall") != "" or not through:
					continue
				world.meta = {"buildings": [{"tile": a, "kind": "wall"}, {"tile": b, "kind": "wall"}, {"tile": t, "kind": "gatehouse"}]}
				tried += 1
				bad += 0 if world._gate_arms(t) == (5 if axis == 0 else 10) else 1
		world.free()
		sim.dispose()
	ok(bad == 0 and tried > 100, "gates face the gap in the wall (%d of %d wrong)" % [bad, tried])


func _test_data() -> void:
	var data := GameData.all()
	for kind: String in data.buildings:
		var spec: Dictionary = data.buildings[kind]
		ok(Models.get_mesh(kind) != null, "%s has a model" % kind)
		for next: String in spec.upgrades:
			var up: Dictionary = data.buildings.get(next, {})
			ok(up.get("tier", 0) > spec.tier and up.tiers == spec.tiers and up.family == spec.family and up.hp > spec.hp and up.rat_damage < spec.rat_damage, "%s to %s is a step up" % [kind, next])
	for kind: String in Models.FLAGS:
		for layer: String in ["", ":cloth", ":light"]:
			ok(Models.get_mesh(kind + layer).get_surface_count() == 1, "%s%s is drawn" % [kind, layer])
		var box := Models.get_mesh(kind).get_aabb()
		ok(CoreShip.is_ship(kind) or (box.size.x < 1.2 and box.size.z < 1.25), "%s stays on its own tile" % kind)
	for card: String in data.training:
		ok(Models.get_mesh(data.training[card].icon) != null, "card %s has a picture" % card)
	for id: String in data.campaign.keepsakes:
		ok(Models.get_mesh(data.campaign.keepsakes[id].icon) != null, "keepsake %s has a picture" % id)
	for kind: String in data.units:
		ok(Models.get_mesh(kind) != null, "%s has a model" % kind)
	for stages: Array in data.campaign.trip_waves.values() + [data.campaign.attack_waves]:
		for list: Array in stages:
			for n: Variant in list:
				ok(int(n) >= 1 and int(n) <= data.waves.size(), "campaign wave %d exists" % int(n))
	var quest_waves: Array = []
	for isle: Dictionary in data.campaign.quests.values().reduce(func(all: Array, q: Dictionary) -> Array: return all + q.islands, []):
		quest_waves += isle.waves
		ok(data.looks.has(isle.look), "%s has a look" % isle.title)
		for list: Dictionary in [data.looks[isle.look].beach, data.looks[isle.look].inland, data.looks[isle.look].tall, data.looks[isle.look].around]:
			for what: String in list:
				ok(Models.get_mesh(what) != null, "%s has a model" % what)
	for wave: Array in data.waves + quest_waves:
		for group: Dictionary in wave:
			ok(data.units.has(group.kind), "wave unit %s exists" % group.kind)


func _test_squad_caps() -> void:
	var expected := {1: 4, 2: 3, 3: 2, 4: 2, 5: 1, 6: 1}
	for size: int in [13, 17, 21]:
		var data: Dictionary = GameData.all().duplicate(true)
		data.rules.island_size = size
		for n: int in expected:
			var sim := CoreSim.new(data, 40 + n, {"coming": n})
			for p in n:
				sim.add_player(p, "P%d" % p)
			var cap: int = expected[n] + (1 if size >= 17 else 0)
			for p in n:
				sim.players[p].supplies = 500
				for i in 9:
					sim.apply(p, {"c": "recruit"})
				ok(sim.squads_of(p).size() == cap, "size %d, %d players: %d squads each, got %d" % [size, n, cap, sim.squads_of(p).size()])
			for s in sim.squads:
				ok(s.members.size() == 5, "full squads")
			ok(sim.units.size() == sim.squads.size() * 5, "no stray soldiers")
			sim.dispose()


func _campaign(seed_value := 5) -> CoreCampaign:
	var c := CoreCampaign.new(GameData.all())
	c.start(seed_value)
	c.home.knows = c.all_there_is()  # see _test_learning for starting small
	return c


## The first open tile for something at home.
func _home_spot(c: CoreCampaign, kind: String) -> int:
	var sim := c.home_sim()
	var spot := -1
	for t in sim.island.level.size():
		if spot < 0 and sim.why_not_build(t, kind) == "":
			spot = t
	sim.dispose()
	return spot


func _home_build(c: CoreCampaign, kind: String) -> int:
	var spot := _home_spot(c, kind)
	var sim := c.home_sim()
	var why := c.build(sim, kind, spot)
	sim.dispose()
	return spot if why == "" else -1


func _test_campaign() -> void:
	for n in 60:  # every island must have a sound place for the hall, and room for everything
		var c := _campaign(n * 977 + 1)
		var hall := int(c.home.buildings[0].tile)
		var isle := c.island()
		ok(isle.level[hall] > 0 and isle.ramp[hall] < 0, "hall on solid ground")
		c.home.gold = 999
		c.home.quest.farm = 1
		var all_in := true
		for kind: String in ["mine1", "farm1", "cottage", "cottage", "cottage", "tower", "wall", "gatehouse"]:
			all_in = all_in and _home_build(c, kind) >= 0
		ok(all_in, "room for everything on island %d" % n)
	var c := _campaign()
	ok(c.home.gold == 30 and c.level_of("keep") == 1 and c.choices() == ["normal", "scary"], "a campaign begins")
	var mine := _home_build(c, "mine1")
	ok(mine >= 0 and c.home.gold == 10 and c.perks().supplies == 3, "the mine helps in battle")
	ok(not c.shop().has("mine1") and c.shop().has("cottage"), "one of each main building, any number of others")
	ok(not c.shop().has("farm1"), "no farm before its quest")
	c.home.quest.farm = 1
	ok(_home_build(c, "farm1") < 0, "gold runs out")
	c.home.gold = 200
	ok(c.upgrade(mine) == "your hall must be better first", "nothing outgrows the hall")
	ok(c.upgrade(int(c.home.buildings[0].tile)) != "", "the hall takes more than gold")
	c.home.buildings[0].kind = "keep2"
	ok(c.upgrade(mine) == "needs a Star Heart", "a Star Heart opens the next level")
	c.home.hearts = 1
	ok(c.upgrade(mine) == "" and c.home.hearts == 0 and c.home.gold == 165 and c.perks().supplies == 6, "mine upgraded")
	ok(c.take_down(mine) == "" and c.home.hearts == 1 and c.home.gold == 165 + 44, "Star Hearts always come back, and most of the gold")
	ok(c.take_down(int(c.home.buildings[0].tile)) != "", "the hall can't be taken down")
	var sim := c.home_sim()
	var hall := int(c.home.buildings[0].tile)
	var to := _home_spot(c, "keep2")
	ok(c.move(sim, hall, to) == "" and int(c.home.buildings[0].tile) == to and c.home.gold == 204, "even the hall can move")
	sim.dispose()
	# Trips
	ok(c.next_island("normal") == "village", "the village comes first")
	var said := c.finish(c.trip_setup("normal").trip, {"won": true, "mine": true})
	ok(c.home.units.has("spear") and c.home.trips == 1 and c.home.gold == 234 and c.home.hearts == 2, "the village teaches spearmen: %s" % [said])
	ok(c.home.squads.size() == 4 and c.home.squads.any(func(s: Dictionary) -> bool: return s.kind == "spear"), "and some of them join")
	c.finish({"kind": "trip", "island": "village", "danger": "scary"}, {"won": true, "mine": false})
	ok(c.home.squads.filter(func(s: Dictionary) -> bool: return s.kind == "spear").size() == 2, "a second village sends another squad")
	c.finish({"kind": "trip", "island": "cove", "danger": "normal"}, {"won": false})
	ok(c.home.trips == 3 and c.home.gold == 294, "losing counts, and pays a little")
	for i in 9:
		c.finish({"kind": "trip", "island": "cove", "danger": "normal"}, {"won": true})
	c.finish(c.trip_setup("normal").trip, {"won": true})
	ok(c.home.trips > 9 and c.choices() == ["normal", "scary"], "with the last battle on hold the trips go on")
	c.home.trips = 9
	c.book = c.book.duplicate()
	c.book.last_battle = true
	ok(c.home.trips == 9 and c.choices() == ["last"], "helping friends never skips your own last battle")
	c.finish(c.trip_setup("last").trip, {"won": false})
	ok(not c.home.won and c.choices() == ["last"], "the last battle can be tried again")
	c.finish(c.trip_setup("last").trip, {"won": true})
	ok(c.home.won and c.home.offer.size() == 3, "three to choose from: %s" % [c.home.offer])
	ok(c.keep_forever("nonsense", 9) != "" and c.home.won, "only what is on offer")
	var pick: String = c.home.offer[0]
	ok(c.keep_forever(pick, 9) == "" and c.home.trips == 0 and c.home.seed == 9 and c.forever.keepsakes.size() == 1, "keep one, start fresh")
	c.forever.keepsakes = [{"id": "spear_banner", "season": 1}, {"id": "golden_pick", "season": 1}, {"id": "golden_pick", "season": 1}, {"id": "magic_seeds", "season": 1}, {"id": "lucky_heart", "season": 1}, {"id": "treasure_chest", "season": 1}]
	c.start(12)
	ok(c.home.units.has("spear") and c.level_of("mine") == 2 and c.level_of("farm") == 1 and c.home.hearts == 1 and c.home.gold == 60, "keepsakes all come along, and two are better than one")
	# The attack on the hall
	c.home.gold = 100
	c.finish(c.attack_setup().trip, {"won": false, "mine": true})
	ok(c.level_of("keep") == 1 and c.home.gold == 100 and c.home.hearts == 1, "a lost hall fight costs nothing")
	c.finish(c.attack_setup().trip, {"won": true, "mine": true, "alone": true})
	ok(c.level_of("keep") == 2 and c.home.gold == 80 and c.home.hearts == 0, "a won one builds it")
	c.finish(c.attack_setup().trip, {"won": true, "mine": false})
	ok(c.level_of("keep") == 2 and c.home.gold == 80 + 45 and c.home.hearts == 1, "helpers go home with gold")


## Dan's family, 2026-12-26: three players who had done the scary quests and sailed nine trips never met another one.
func _test_everyone_meets_every_quest() -> void:
	var c := _campaign()
	c.home.trips = 12
	c.home.units.spear = 1
	c.home.met = ["dragon", "kraken"]
	c.home.quest.dragon = 3
	c.home.quest.kraken = 1
	var p := Party.new()
	p.campaign = c
	for id in 3:
		p.members[id] = {"id": id, "name": "P%d" % id, "trips": 12, "spear": true, "in": true, "vote": "scary", "quest": c.home.quest.duplicate(), "met": c.home.met.duplicate(), "more": []}
	p._make_choices()
	ok(p.choices.any(func(o: Dictionary) -> bool: return o.id == "scary") and not p.choices.any(func(o: Dictionary) -> bool: return o.id in ["last", "quick"]), "there is always a scary trip to go on")
	var met := {}
	var camps := 0
	for n in 600:
		c.home.sailed = n
		c.home.trips = 12 + n / 3
		var trip: Dictionary = p._setup_for("scary").trip
		if trip.kind == "quest":
			met[trip.quest] = int(met.get(trip.quest, 0)) + 1
		elif trip.island == "raider_camp":
			camps += 1
		ok(p._setup_for("normal").trip.kind == "trip", "normal is normal")
	var all := 0
	for q: String in met:
		all += met[q]
	print("600 scary trips of a family of three: %s quests, %d raider camps" % [met, camps])
	ok(met.keys() == ["farm"] and all > 250 and all < 350, "the farm first, half the time")
	met.clear()
	for m: Dictionary in p.members.values():
		m.quest.farm = 1
		m.met.append("farm")
	for n in 600:
		c.home.sailed = n
		c.home.trips = 12 + n / 3
		var trip: Dictionary = p._setup_for("scary").trip
		if trip.kind == "quest":
			met[trip.quest] = int(met.get(trip.quest, 0)) + 1
	print("and with a farm: %s" % [met])
	ok(["giant", "fox", "keep", "siege", "boat", "mage", "sheep", "grail"].all(func(q: String) -> bool: return int(met.get(q, 0)) > 12), "then all the others, each as likely")
	p.free()


## A sunk boat used to pay nothing, and if it was the last one, its supplies were lost (Dan, 2026-12-26).
func _test_sunk_boats_pay() -> void:
	var sim := CoreSim.new(GameData.all(), 5)
	sim.add_player(0, "A")
	sim.add_player(1, "B")
	sim._wave_foes = 6
	sim._wave_kills = 0
	sim._wave_loot = 0
	var had := [int(sim.players[0].supplies), int(sim.players[1].supplies)]
	for n in 2:
		sim._launch_boat("rat", 3)
		CoreShip.hit_boat(sim, int(sim.boats[-1].id), 99999.0)
	var due := int(sim.rules.kill_supplies) + 2 * int(sim.rules.sunk_supplies)
	ok(sim.boats.is_empty() and int(sim.players[0].supplies) == had[0] + due and int(sim.players[1].supplies) == had[1] + due, "sinking the whole wave pays everyone all of it, and extra for each boat")
	ok(int(sim.players[1].score) == 2 * int(sim.rules.sunk_score), "and points for everyone")


func _gone(sim: CoreSim) -> void:
	for u in sim.units:
		if not u.home:
			u.dead = true
			u.away = true
	sim._pending_boats.clear()
	sim.boats.clear()


## King Arthur, the Black Baron's castle and the Grail (Dan, 2026-12-26).
func _test_grail_quest() -> void:
	var c := _campaign()
	c.home.trips = 5
	# 1: the king never dies, and the ram grows
	var setup := c.trip_setup("grail:1")
	var sim := CoreSim.new(GameData.all(), int(setup.seed), setup)
	sim.add_player(0, "Dan", -1, c.perks())
	var king := CoreGrail._arthur(sim)
	ok(king != null and sim.buildings.values().any(func(b: CoreBuilding) -> bool: return b.kind == "ram_frame1") and sim.meta().grail.part == 1, "Arthur and his carpenters")
	sim._start_wave()
	sim._hurt(king, 99999.0)
	ok(not king.dead and king.down and king in sim.units, "he kneels, he doesn't fall")
	sim._hurt(king, 99999.0)
	sim._sweep_dead()
	ok(king in sim.units, "and nobody hits a kneeling king")
	for m in sim.squads[0].members:
		m.x = king.x + 0.5
		m.y = king.y
	for i in 40:
		sim.squads[0].tile = sim._free_tile_near(sim.island.tile_at(king.x, king.y))
		sim.step()
	ok(not king.down and king.hp > 100.0, "a friend beside him gets him up")
	for n in 6:
		if sim.phase == CoreSim.LULL:
			sim._start_wave()
		_gone(sim)
		sim.step()
		sim.step()
	ok(sim.buildings.values().any(func(b: CoreBuilding) -> bool: return b.kind == "ram_frame4"), "after six rounds the ram is finished")
	sim.dispose()
	# 2: one gate and one ram for every two players; the ram needs company; the last gate brings the Gatekeeper
	c.home.quest.grail = 1
	for people in [1, 2, 3, 4, 6]:
		setup = c.trip_setup("grail:2")
		setup.coming = people
		sim = CoreSim.new(GameData.all(), int(setup.seed), setup)
		for p in people:
			sim.add_player(p, "P%d" % p, -1, c.perks())
		ok(CoreGrail.gates_left(sim).size() == ceili(people / 2.0) and sim.grail.rams.size() == ceili(people / 2.0), "%d players, %d gates" % [people, ceili(people / 2.0)])
		ok(sim.island.landings.all(func(l: Array) -> bool: return sim.island.level[l[0]] == 1) and sim.squads.all(func(s: CoreSquad) -> bool: return sim.island.level[s.tile] == 1), "nobody starts or lands inside the castle")
		var tent := sim._some_house()
		for l: Array in sim.island.landings:
			ok(l[0] == tent or sim.nav.field_to("tent", [tent], false)[l[0]] >= 0, "every beach leads somewhere")
		ok(range(sim.island.level.size()).all(func(t: int) -> bool: return sim.island.level[t] != 2 or sim.why_not_build(t, "tower") != ""), "and nobody builds in there")
		if people == 1:
			var ram: CoreUnit = sim.grail.rams[0]
			var was := ram.y
			sim._start_wave()
			sim._pending_boats.clear()
			var far := sim.island.landings[0][0] as int
			sim.squads[0].tile = far
			for s in sim.squads:
				for m in s.members:
					m.x = sim.island.center_x(far)
					m.y = sim.island.center_y(far)
				s.tile = far
			var foe := sim._add_unit("raider", 1.0, 1.0)  # so the round goes on
			foe.stun = 9999.0
			for i in 60:
				sim.step()
			ok(is_equal_approx(ram.y, was), "alone it stays where it is")
			for i in 900:
				if i % 20 == 0:
					for s in sim.squads:
						s.tile = sim._free_tile_near(sim.island.tile_at(ram.x, ram.y + 0.8))
				foe.stun = 9999.0
				for t: int in CoreGrail._towers(sim):  # not today
					sim.buildings[t].wait = 9.0
				sim.step()
			var gate: CoreBuilding = sim.buildings.get(CoreGrail.gates_left(sim)[0]) if not CoreGrail.gates_left(sim).is_empty() else null
			ok(gate == null or gate.hp < gate.max_hp * 0.9, "with a squad beside it, it goes and knocks")
			if gate != null:
				CoreGrail.hurt(sim, gate, 99999.0)
			ok(sim.waves.size() == sim.wave and sim._pending_boats.any(func(b: Dictionary) -> bool: return b.kind == "gatekeeper"), "the last gate falls and the Gatekeeper comes, in this very round")
			_gone(sim)
			sim.step()
			sim.step()
			ok(sim.phase == CoreSim.WON, "and beating him wins it")
		else:
			for n in 12:  # even if nobody ever walks with a ram, the king's stone throwers get there
				if sim.phase in [CoreSim.PREP, CoreSim.LULL]:
					sim._start_wave()
				_gone(sim)
				sim.step()
				sim.step()
			ok(sim.phase == CoreSim.WON and sim.wave <= 10, "it always ends: round %d" % sim.wave)
		sim.dispose()
	# 3: towers, keep, Grail, Baron, and home to Arthur
	c.home.quest.grail = 2
	setup = c.trip_setup("grail:3")
	sim = CoreSim.new(GameData.all(), int(setup.seed), setup)
	sim.add_player(0, "Dan", -1, c.perks())
	ok(CoreGrail._towers(sim).size() == 4 and sim.waves.size() == 12 and sim.squads.all(func(s: CoreSquad) -> bool: return sim.island.level[s.tile] == 1), "a castle with four towers, and we start outside")
	sim._start_wave()
	sim._pending_boats.clear()
	var tower: int = CoreGrail._towers(sim)[0]
	var beside := sim._free_tile_near(tower)
	for m in sim.squads[0].members:
		m.x = sim.island.center_x(tower) + signf(sim.island.size / 2.0 - sim.island.center_x(tower)) * 0.9
		m.y = sim.island.center_y(tower) + signf(sim.island.size / 2.0 - sim.island.center_y(tower)) * 0.9
	sim.squads[0].tile = sim.island.tile_at(sim.squads[0].members[0].x, sim.squads[0].members[0].y)
	var far_foe := sim._add_unit("raider", sim.island.size / 2.0, sim.island.size - 2.0)
	for i in 160:
		far_foe.stun = 9999.0
		far_foe.hp = 9999.0
		for m in sim.squads[0].members:
			m.hp = m.max_hp
		sim.step()
	ok(sim.buildings[tower].kind == "our_tower", "stand beside a tower and it is ours")
	var middle := sim.island.size / 2 * sim.island.size + sim.island.size / 2
	CoreGrail.hurt(sim, sim.buildings[middle], 99999.0)
	ok(sim.buildings[middle].kind == "castle_keep", "the keep is shut while a tower is still theirs")
	for u in sim.squads[1].members.duplicate():
		u.dead = true
	sim._sweep_dead()
	ok(sim.squads[1].members.is_empty(), "a squad falls")
	for t: int in CoreGrail._towers(sim):
		CoreGrail._take(sim, t)
	CoreGrail.hurt(sim, sim.buildings[middle], 99999.0)
	ok(sim.grail.state == "found" and sim.buildings[middle].kind == "grail_hall" and sim.squads[1].members.size() == sim.squad_size(sim.squads[1]), "the Grail! Everyone who fell stands up")
	ok(sim.waves.size() == 7 and not sim.buildings.values().any(func(b: CoreBuilding) -> bool: return b.spec.family == "castle") and sim.why_not_build(middle + 2, "tower") == "", "the castle is ours, and six rounds are left")
	sim.wave = sim.waves.size() - 1
	sim.phase = CoreSim.LULL
	sim._start_wave()
	ok(sim._pending_boats.any(func(b: Dictionary) -> bool: return b.kind == "black_baron"), "the Baron comes last")
	_gone(sim)
	sim.step()
	sim.step()
	ok(sim.phase == CoreSim.FIGHT and sim.grail.state in ["loose", "carried"], "then the Grail wants to go to the king")
	king = CoreGrail._arthur(sim)
	for i in 1600:
		if i % 10 == 0 and sim.grail.state == "loose":
			sim.squads[0].tile = sim._free_tile_near(middle)
		elif i % 10 == 0 and sim.grail.state == "carried":
			sim.squad_by_id(int(sim.grail.by)).tile = sim._free_tile_near(sim.island.tile_at(king.x, king.y))
		sim.step()
	ok(sim.grail.state == "given" and sim.phase == CoreSim.WON, "Arthur has it, and that is the end")
	sim.dispose()
	# Nobody carries it: he comes for it himself
	sim = CoreSim.new(GameData.all(), int(setup.seed), setup)
	sim.add_player(0, "Dan", -1, c.perks())
	sim._start_wave()
	for s in sim.squads:
		s.tile = sim.island.landings[0][0]
		for m in s.members:
			m.x = sim.island.center_x(s.tile)
			m.y = sim.island.center_y(s.tile)
	CoreGrail._find(sim)
	sim.wave = sim.waves.size()
	_gone(sim)
	for i in 2400:
		sim.step()
	ok(sim.phase == CoreSim.WON, "nobody has to do anything for it to end")
	sim.dispose()
	# Doing nothing at the castle still gets there by round six
	sim = CoreSim.new(GameData.all(), int(setup.seed), setup)
	sim.add_player(0, "Dan", -1, c.perks())
	for s in sim.squads:
		s.tile = sim.island.landings[0][0]
	for n in 6:
		sim._start_wave()
		_gone(sim)
		sim.step()
		sim.step()
	ok(sim.grail.state == "found", "the king's knights help out: the Grail by round six at the latest")
	sim.dispose()
	# The prizes
	c.home.quest.grail = 0
	c.finish(c.trip_setup("grail:1").trip, {"won": true})
	ok(c.perks().banner and not c.perks().shield and not c.quest_done("grail"), "his banner")
	c.finish(c.trip_setup("grail:2").trip, {"won": true})
	ok(c.perks().shield and c.set_ram(1, true) != "", "his shield")
	c.finish(c.trip_setup("grail:3").trip, {"won": true})
	ok(c.quest_done("grail") and c.home.crown == "king" and c.home.get("crown_new", false), "and his crown")
	c.set_crown("queen")
	c.set_crown("emperor")
	var again := CoreCampaign.new(GameData.all())
	var sid := int(c.boat_squads()[0].sid)
	ok(c.set_ram(sid, true) == "" and c.is_ram(c.squad(sid)) and again.from_dict(JSON.parse_string(JSON.stringify(c.to_dict()))) and again.home.crown == "queen" and again.is_ram(again.squad(sid)), "all of it is saved")


## Battering rams of your own: a charge in a straight line.
func _test_my_rams() -> void:
	var isle := CoreIsland.new()  # open ground all over: a hill in the way stops a charge
	isle.size = 13
	isle.level.resize(169)
	isle.ramp.resize(169)
	isle.ramp.fill(-1)
	for t in 169:
		isle.level[t] = 1 if t % 13 in range(1, 12) and t / 13 in range(1, 12) else 0
	isle._find_landings()
	var sim := CoreSim.new(GameData.all(), 5, {"island": isle, "trip": {"kind": "trip", "title": "", "story": ""}, "buildings": [{"kind": "house", "tile": 6 * 13 + 3}]})
	sim.add_player(0, "Dan", -1, {"squads": [{"sid": 1, "name": "Tilda", "kind": "guard", "ram": true}]})
	var s := sim.squads_of(0)[0]
	ok(s.kind == "my_ram" and s.members.size() == sim.squad_size(s) and s.members.size() < 5, "a few big machines")
	sim._start_wave()
	sim._pending_boats.clear()
	var u := s.members[0]
	var foes: Array = []
	for i in 4:
		foes.append(sim._add_unit("shield", u.x + 1.4 + i * 0.3, u.y))
	var boss := sim._add_unit("captain", u.x + 2.6, u.y)
	var had := boss.hp
	boss.hurt_room = 200.0  # he has been here a while
	var flying := 0
	for i in 60:
		sim.step()
		flying = maxi(flying, foes.filter(func(f: CoreUnit) -> bool: return f.dead or f.stun > 0.0).size())
	ok(flying >= 3, "%d of 4 go flying" % flying)
	ok(boss.hp < had, "and a boss feels it too: %d of %d" % [boss.hp, had])
	sim.dispose()


func _test_dragon_quest() -> void:
	var c := _campaign()
	var home_nest := _home_spot(c, "tower")
	c.home.buildings.append({"kind": "dragon_nest", "tile": home_nest})
	c.home.gold = 10
	var again := CoreCampaign.new(GameData.all())
	ok(again.from_dict(JSON.parse_string(JSON.stringify(c.to_dict()))) and again.at(home_nest).kind == "mage_tower" and again.home.gold == 34 and again.home.nests_gone == 1, "nests from before the quest are mage towers again, gold back")
	c = _campaign()
	c.home.trips = 2
	var p := Party.new()
	p.campaign = c
	p.members[0] = {"id": 0, "name": "Ann", "trips": 1, "quest": {}, "vote": ""}
	p.members[1] = {"id": 1, "name": "Ben", "trips": 5, "quest": {"dragon": 2, "siege": 1}, "met": ["boat"], "vote": ""}
	p._make_choices()
	ok(p.choices.map(func(o: Dictionary) -> String: return o.id) == ["normal", "scary", "dragon:3", "boat:1"], "only quests somebody has met are at the horn: %s" % [p.choices.map(func(o: Dictionary) -> String: return o.id)])
	p.free()
	for stage in [1, 2, 3]:
		var setup := c.trip_setup("dragon:%d" % stage)
		var sim := CoreSim.new(GameData.all(), int(setup.seed), setup)
		sim.add_player(0, "Ann", -1, c.perks())
		ok(sim.waves.size() == [10, 10, 12][stage - 1] and sim.island.look == setup.look and sim.houses_standing() == [4, 4, 1][stage - 1], "island %d: %d waves, %d homes" % [stage, sim.waves.size(), sim.houses_standing()])
		ok(CoreIsland.from_dict(sim.island.to_dict()).look == setup.look, "friends see the same look")
		sim.dispose()
	ok(not c.shop().has("dragon_nest") and c.ride(1) != "", "no egg, no nest, no dragon")
	var gold: int = c.home.gold
	c.finish(c.trip_setup("dragon:1").trip, {"won": false})
	ok(c.home.quest.dragon == 0 and c.home.trips == 2 and c.home.gold == gold + 10, "a lost island can be tried again and uses no trip")
	c.finish(c.trip_setup("dragon:1").trip, {"won": true})
	ok(c.home.quest.dragon == 1 and c.home.trips == 2 and c.perks().sky and not c.perks().cloaks, "sky bows")
	c.finish(c.trip_setup("dragon:3").trip, {"won": true})
	ok(c.home.quest.dragon == 3 and c.home.egg and c.perks().cloaks, "whoever helps at the crags gets an egg")
	var spot := _home_build(c, "dragon_nest")
	ok(spot >= 0 and not c.home.egg and c.home.dragon.grown == 0 and not c.shop().has("dragon_nest"), "it hatches in its nest")
	c.name_dragon("  Waffle the Very Terrible  ")
	ok(c.home.dragon.name == "Waffle the Ver", "it has a name")
	ok(c.perks().squads.all(func(s: Dictionary) -> bool: return not s.has("dragon")), "nobody rides until you say who")
	var ashore: int = c.home.squads.filter(func(s: Dictionary) -> bool: return not s.aboard)[0].sid
	ok(c.ride(ashore) == "" and c.squad(ashore).aboard and c.rider() == ashore, "whoever rides comes along")
	var trip := c.trip_setup("normal")
	var sim := CoreSim.new(GameData.all(), 4, trip)
	sim.add_player(0, "Ann", -1, c.perks())
	sim.add_player(1, "Ben", -1, {})
	ok(sim.squads.filter(func(s: CoreSquad) -> bool: return s.kind == "dragon").size() == 1 and sim.squads_of(0).size() == 2, "one squad is a dragon, and only for the one who has it")
	var flyer: CoreSquad = sim.squads.filter(func(s: CoreSquad) -> bool: return s.kind == "dragon")[0]
	ok(flyer.sid == ashore and sim.meta().squads.any(func(s: Dictionary) -> bool: return s.dragon == "Waffle the Ver" and s.size == 0.5), "young and small")
	flyer.members[0].dead = true
	sim.step()
	ok(sim.apply(0, {"c": "reinforce", "squad": flyer.id}) == "" or sim.players[0].supplies < 9, "it can come back")
	var fought: Array = sim.meta().squads.filter(func(s: Dictionary) -> bool: return s.sid > 0)
	c.finish(trip.trip, {"won": true, "squads": JSON.parse_string(JSON.stringify(fought))})
	ok(c.home.dragon.grown == 1, "every battle it grows")
	sim.dispose()
	ok(again.from_dict(JSON.parse_string(JSON.stringify(c.to_dict()))) and again.home.dragon.name == c.home.dragon.name and again.has_nest() and int(again.home.quest.dragon) == 3, "all of it is saved")
	c.take_down(spot)
	ok(c.home.egg and c.rider() == 0 and _home_build(c, "dragon_nest") >= 0 and c.home.dragon.grown == 1, "taking the nest down loses nothing")
	var home := c.home_sim()
	c.muster(home)
	for i in 60:
		home.step()
	home.dispose()
	c.home.won = true
	ok("dragon_egg" in c._make_offer(), "the egg can be kept forever")
	c.home.offer = ["dragon_egg"]
	c.keep_forever("dragon_egg", 77)
	ok(c.home.egg and c.home.quest.dragon == 3 and c.home.dragon.is_empty(), "and the next island starts with one")


func _test_giant_quest() -> void:
	var c := _campaign()
	var setup := c.trip_setup("giant:1")
	var sim := CoreSim.new(GameData.all(), int(setup.seed), setup)
	sim.add_player(0, "Ann", -1, c.perks())
	sim._start_wave()
	ok(sim.volleys == 2 and sim.giant == null, "first there are only boulders from over the hill")
	sim.wave = 2
	sim._start_wave()
	sim._pending_boats.clear()
	var u := sim.giant
	ok(u != null and not u.angry, "then he drops by")
	u.hp = u.max_hp * 0.5
	for i in 20 * 60:
		if sim.phase == CoreSim.FIGHT:
			sim.step()
	ok(sim.giant == null and not sim.units.has(u) and sim.phase != CoreSim.FIGHT, "tired, he goes away, and the round ends")
	sim.phase = CoreSim.LULL
	sim.wave = 5
	sim._start_wave()
	sim._pending_boats.clear()
	u = sim.giant
	u.hurt_room = 99999.0
	sim._hurt(u, 999999.0)
	ok(u.home and u.down and not u.dead and sim.units.has(u), "beaten, he sits down")
	for i in 20 * 8:
		sim.step()
	ok(sim.phase == CoreSim.WON, "and it is over")
	sim.dispose()
	# The lawn
	setup = c.trip_setup("giant:2")
	sim = CoreSim.new(GameData.all(), int(setup.seed), setup)
	sim.add_player(0, "Ann", -1, c.perks())
	var n := sim.island.size
	var mid := int(sim.island.lawn.mound)
	var copy := CoreIsland.from_dict(JSON.parse_string(JSON.stringify(sim.island.to_dict())))
	ok(str(copy.lawn) == str(sim.island.lawn), "friends see the same lawn")
	sim.players[0].supplies = 200
	var clutter := int(sim.island.lawn.clutter[0][0])
	ok(sim.apply(0, {"c": "build", "kind": "tower", "tile": clutter}) == "something is in the way" and sim.can_stand(clutter), "clutter stops builders, not walkers")
	ok(sim.apply(0, {"c": "build", "kind": "beehive", "tile": mid + (mid - 4) * n}) != "", "only in the rows")
	ok(sim.apply(0, {"c": "move", "squad": sim.squads_of(0)[0].id, "tile": mid + (mid - 4) * n}) == "stand in one of the rows", "squads stand in rows too")
	ok(not sim.can_stand(mid * n + mid), "nobody stands on the hill")
	for y: int in sim.island.lawn.rows:
		for side: int in [-1, 1]:
			var free := range(2, 6).filter(func(d: int) -> bool: return sim.why_not_build(y * n + mid + side * d, "beehive") == "").size()
			ok(free >= 1, "every row has room to build")
	sim.wave = 3
	sim._start_wave()
	sim._pending_boats.clear()
	for s in sim.squads:
		s.tile = int(sim.island.lawn.rows[4]) * n + mid + 1
		for m in s.members:
			m.x = mid + 1.5
			m.y = sim.island.lawn.rows[4] + 0.5
	var row := int(clutter / n)
	var side := 1 if clutter % n > mid else -1
	CoreLawn.shake(sim, "zombie", 1.0, [row, side])
	for i in 60:
		sim.step()
	var z: CoreUnit = sim.units.filter(func(f: CoreUnit) -> bool: return f.kind == "zombie")[0]
	var strayed := false
	var passed := false
	for i in 20 * 40:
		sim.step()
		strayed = strayed or absf(z.y - row - 0.5) > 0.5
		passed = passed or sim.island.tile_at(z.x, z.y) == clutter
	ok(not strayed and (passed or row == int(sim.island.lawn.rows[4])), "a zombie walks through clutter and keeps to its row")
	ok(sim.lawn.boulders.size() <= 1, "one boulder for each row")
	var digger := sim._add_unit("digger", mid + 5.5, row + 0.5)
	digger.row = row
	digger.side = 1
	sim._add_building("scarecrow", row * n + mid + 3)
	var dug := false
	for i in 20 * 14:
		sim.step()
		dug = dug or digger.under
	ok(dug and not digger.under, "a digger goes under and comes up again")
	sim.lawn.helped = false
	sim.wave = 9
	sim._start_wave()
	var friend: CoreSquad = sim.squads.filter(func(s: CoreSquad) -> bool: return s.kind == "my_giant")[0]
	ok(friend.owner == -1 and sim.apply(0, {"c": "move", "squad": friend.id, "tile": int(sim.island.lawn.rows[1]) * n + mid + 2}) == "", "in the last round anyone may lead him")
	ok(sim.apply(0, {"c": "stomp", "squad": friend.id}) == "" and sim.apply(0, {"c": "stomp", "squad": friend.id}) != "", "a stomp, then a rest")
	sim.dispose()
	# He joins
	c.finish(c.trip_setup("giant:1").trip, {"won": true})
	ok(c.my_giant().is_empty() and c.perks().boots, "boots first")
	var before: int = c.home.squads.size()
	c.finish(c.trip_setup("giant:2").trip, {"won": true})
	c.finish(c.trip_setup("giant:2").trip, {"won": true})
	ok(c.home.squads.size() == before + 1 and c.home.squads.filter(func(s: Dictionary) -> bool: return s.kind == "my_giant").size() == 1, "one giant, a unit of his own, and nobody turned into him")
	c.name_giant("  Mister Thunderfoot the Big ")
	var sid: int = c.my_giant().sid
	ok(c.my_giant().name == "Mister Thunder" and c.ride(sid) != "" or c.home.dragon.is_empty(), "he has a name")
	if not c.my_giant().aboard:
		c.swap_squad(sid)
	ok(c.boat_squads().size() == c.boat_size() and c.my_giant().aboard, "he takes one place on the boat")
	var again := CoreCampaign.new(GameData.all())
	ok(again.from_dict(JSON.parse_string(JSON.stringify(c.to_dict()))) and again.my_giant().name == c.my_giant().name and again.home.met == ["giant"], "all of it is saved")
	var trip := c.trip_setup("last")
	sim = CoreSim.new(GameData.all(), 4, trip)
	sim.add_player(0, "Ann", -1, c.perks())
	var mine: Array = sim.squads_of(0).filter(func(s: CoreSquad) -> bool: return s.kind == "my_giant")
	ok(mine.size() == 1 and mine[0].members.size() == 1 and mine[0].leader == c.my_giant().name, "and he comes ashore")
	for i in 100:
		sim.step()
	mine[0].members[0].dead = true
	sim.step()
	sim.players[0].supplies = 50
	ok(sim.apply(0, {"c": "reinforce", "squad": mine[0].id}) == "" and mine[0].members.size() == 1, "he can be brought back")
	sim.dispose()
	var cheat := CoreCampaign.new(GameData.all())
	var fake: Dictionary = c.to_dict().duplicate(true)
	fake.home.quest.giant = 0
	ok(cheat.from_dict(fake) and cheat.my_giant().is_empty(), "no giant without the quest")


func _flat_battle(perks := {}) -> CoreSim:
	var sim := CoreSim.new(GameData.all(), 5, {"waves": [1, 1, 2], "trip": {"kind": "trip", "title": "", "story": ""}})
	sim.add_player(0, "Ann", -1, perks)
	return sim


func _test_animals() -> void:
	var data: Dictionary = GameData.all()
	for animal: String in ["cow", "dog", "cat", "bear", "owl", "bunny"]:
		for kind: String in ["guard", "archer"]:
			var sim := _flat_battle({"squads": [{"sid": 1, "name": "Tilda", "kind": kind, "level": 3, "deeds": 40, "animal": animal}]})
			var s := sim.squads_of(0)[0]
			for m in s.members:
				m.hp = m.max_hp * 0.5
			ok(sim.apply(0, {"c": "shift", "squad": s.id}) == "" and s.kind == animal and s.leader == "Tilda" and s.level == 3, "%s turn into %s" % [kind, animal])
			var health := 0.0
			for m in s.members:
				health += m.hp / m.max_hp / sim.squad_size(s)
			ok(absf(health - 0.5) < 0.16, "hurt squads stay hurt: %.2f" % health)
			sim._start_wave()
			for i in 200:
				sim.step()
			if not s.members.is_empty():
				ok(sim.apply(0, {"c": "shift", "squad": s.id}) == "" and s.kind == kind and s.members.size() <= sim.squad_size(s), "and back into %s" % kind)
			for i in 40:
				sim.step()
			ok(sim.units.all(func(u: CoreUnit) -> bool: return u.squad == null or u in u.squad.members), "nobody is left behind")
			sim.dispose()
	var sim := _flat_battle({"squads": [{"sid": 1, "name": "Tilda", "kind": "guard", "animal": "raider"}, {"sid": 2, "name": "Bo", "kind": "guard"}]})
	ok(sim.squads_of(0)[0].animal == "" and sim.apply(0, {"c": "shift", "squad": sim.squads_of(0)[1].id}) != "", "no cheating, and no animal without picking one")
	sim.dispose()
	# Bunnies go for whoever comes near: boing, boing, stab
	sim = _flat_battle({"squads": [{"sid": 1, "name": "Tilda", "kind": "guard", "animal": "bunny", "wild": true}]})
	sim._start_wave()
	sim._pending_boats.clear()
	var hoppers := sim.squads_of(0)[0]
	var spot := [sim.island.center_x(hoppers.tile), sim.island.center_y(hoppers.tile)]
	var foe := sim._add_unit("raider", spot[0] + 1.4, spot[1])
	var stabs := 0
	for i in 120:
		sim.step()
		stabs += sim.take_events().filter(func(e: Dictionary) -> bool: return e.e == "swing" and hoppers.members.any(func(m: CoreUnit) -> bool: return m.id == e.id)).size()
	ok(stabs > 3 and foe.dead and hoppers.members.size() >= 5, "bunnies attack: %d stabs, %d left" % [stabs, hoppers.members.size()])
	sim.dispose()
	# Burrows
	sim = _flat_battle({"squads": [{"sid": 1, "name": "Tilda", "kind": "guard", "animal": "bunny"}, {"sid": 2, "name": "Bo", "kind": "guard"}]})
	var bunnies := sim.squads_of(0)[0]
	var others := sim.squads_of(0)[1]
	sim.apply(0, {"c": "shift", "squad": bunnies.id})
	for i in 40:
		sim.step()
	var from := sim.island.tile_at(bunnies.members[0].x, bunnies.members[0].y)
	var far := from
	for t in sim.island.level.size():
		if sim.can_stand(t) and sim.island.ramp[t] < 0 and sim._far(t, from) > sim._far(far, from):
			far = t
	ok(sim.apply(0, {"c": "move", "squad": bunnies.id, "tile": far}) == "" and sim.burrows[bunnies.id] == [from, far], "bunnies dig from here to there")
	for m in others.members:
		m.x = sim.island.center_x(from)
		m.y = sim.island.center_y(from)
	others.tile = far
	var steps := 0
	while steps < 20 * 60 and sim.island.tile_at(others.members[0].x, others.members[0].y) != far:
		steps += 1
		sim.step()
	ok(steps < 20 * 5, "and friends hop through in %d ticks" % steps)
	var raider := sim._add_unit("raider", sim.island.center_x(from), sim.island.center_y(from))
	ok(sim.nav.field_to("house", sim.buildings.keys(), false)[from] < 0 or sim.nav.is_near(from, sim.nav.field_to("house", sim.buildings.keys(), false)[from]), "raiders can't")
	raider.dead = true
	sim.apply(0, {"c": "shift", "squad": bunnies.id})
	ok(sim.burrows.is_empty() and sim.nav.tunnels.is_empty(), "the burrow closes when they change back")
	sim.dispose()


func _test_fox_quest() -> void:
	var c := _campaign()
	ok(not c.shop().has("fox_den") and c.set_animal(1, "bear") != "", "nothing before the quest")
	for stage in [1, 2, 3]:
		c.finish(c.trip_setup("fox:%d" % stage).trip, {"won": true})
	ok(int(c.home.picks) == 1 and c.shop().has("fox_den") and c.perks().paw and c.perks().lantern, "one animal to pick")
	ok(c.unlock_animal("dog") == "" and c.unlock_animal("bear") != "" and c.animal_choices() == ["dog", "cat"], "one win, one animal; dogs bring cats")
	c.home.trips = 4
	c.home.met = c.book.quests.keys()
	ok(c.my_needs().get("fox") == 3, "she can turn up again")
	c.finish(c.trip_setup("fox:3").trip, {"won": true})
	ok(int(c.home.picks) == 1 and c.unlock_animal("bunny") == "" and c.home.animals == ["dog", "bunny"], "another win, another animal")
	for kind: String in ["cow", "bear", "owl"]:
		c.finish(c.trip_setup("fox:3").trip, {"won": true})
		c.unlock_animal(kind)
	ok(not c.my_needs().has("fox") and not c.more_from("fox"), "once you have them all she stays away")
	c.finish(c.trip_setup("fox:3").trip, {"won": true})
	ok(int(c.home.picks) == 0, "and there is nothing more to pick")
	var sid := int(c.boat_squads()[0].sid)
	ok(c.set_animal(sid, "owl") == "" and c.perks().squads.any(func(s: Dictionary) -> bool: return s.get("animal", "") == "owl"), "picked at home, brought to battle")
	# What you see at home is what you bring (Dan, 2026-12-26)
	var home := c.home_sim()
	home.add_player(0, "Dan", -1, c.perks())
	c.muster(home)
	ok(home.squads.any(func(s: CoreSquad) -> bool: return s.sid == sid and s.kind == "owl" and s.members.size() == home.squad_size(s)), "owls on the island at home")
	home.dispose()
	var field := _flat_battle(c.perks())
	var birds: CoreSquad = field.squads_of(0).filter(func(s: CoreSquad) -> bool: return s.sid == sid)[0]
	ok(birds.kind == "owl" and field.squads_of(0).all(func(s: CoreSquad) -> bool: return s.animal != ""), "owls on the boat, and every squad can turn into something")
	ok(field.apply(0, {"c": "shift", "squad": birds.id}) == "" and birds.kind == str(c.squad(sid).kind) and field.apply(0, {"c": "shift", "squad": birds.id}) == "" and birds.kind == "owl", "and back, and back again")
	field.dispose()
	ok(c.set_animal(sid, "") == "" and not c.is_wild(c.squad(sid)) and c.perks().squads.any(func(s: Dictionary) -> bool: return s.animal == "owl" and not s.wild), "soldiers again at home, and the trick stays")
	c.set_animal(sid, "owl")
	# In battle a squad may become any animal you have, not just the one it came with (Dan, 2026-12-26)
	field = _flat_battle(c.perks())
	birds = field.squads_of(0).filter(func(s: CoreSquad) -> bool: return s.sid == sid)[0]
	for kind: String in ["bear", "bunny", "cat", "cow", str(c.squad(sid).kind), "dog", "owl"]:
		ok(field.apply(0, {"c": "shift", "squad": birds.id, "into": kind}) == "" and birds.kind == kind and birds.members.size() == field.squad_size(birds), "into %s" % kind)
	ok(field.apply(0, {"c": "shift", "squad": birds.id, "into": "raider"}) != "" and birds.kind == "owl" and birds.base == str(c.squad(sid).kind), "nothing else, and they know who they are")
	field.dispose()
	_home_build(c, "fox_den")
	var again := CoreCampaign.new(GameData.all())
	ok(again.from_dict(JSON.parse_string(JSON.stringify(c.to_dict()))) and again.home.animals.size() == 5 and again.has_den() and again.squad(sid).animal == "owl" and again.is_wild(again.squad(sid)), "all of it is saved")
	# Tag
	var setup := c.trip_setup("fox:1")
	var sim := CoreSim.new(GameData.all(), int(setup.seed), setup)
	sim.add_player(0, "Ann", -1, {})
	sim._start_wave()
	sim._pending_boats = [{"kind": "thornling", "count": 1, "delay": 9999.0, "tough": 1.0}]
	CoreFox.let_out(sim)
	var fox: CoreUnit = sim.units.filter(func(u: CoreUnit) -> bool: return u.kind == "fairy_fox")[0]
	var purse: int = sim.players[0].supplies
	sim.squads_of(0)[0].members[0].x = fox.x + 0.5
	sim.squads_of(0)[0].members[0].y = fox.y
	sim.step()
	ok(sim.units.has(fox), "one squad can't catch her")
	for i in 2:
		sim.squads_of(0)[i].members[0].x = fox.x + 0.5 - i
		sim.squads_of(0)[i].members[0].y = fox.y
	sim.step()
	ok(not sim.units.has(fox) and sim.players[0].supplies == purse + 5 and sim.squads_of(0).any(func(s: CoreSquad) -> bool: return s.treat), "two can, and one of them turns into animals")
	sim._pending_boats.clear()
	for i in 40:
		sim.step()
	ok(sim.phase != CoreSim.FIGHT and sim.squads.all(func(s: CoreSquad) -> bool: return s.base == ""), "until the round ends")
	sim.dispose()
	setup = c.trip_setup("fox:3")
	sim = CoreSim.new(GameData.all(), int(setup.seed), setup)
	sim.add_player(0, "Ann", -1, {})
	sim.wave = 4
	sim._start_wave()
	sim._pending_boats = [{"kind": "thornling", "count": 1, "delay": 9999.0, "tough": 1.0}]
	for s in sim.squads:
		s.tile = 0
		for m in s.members:
			m.dead = true
	var first := sim.units.filter(func(u: CoreUnit) -> bool: return u.kind == "bramble").size()
	for i in 20 * 40:
		sim.step()
	ok(first > 0 and sim.units.filter(func(u: CoreUnit) -> bool: return u.kind == "bramble").size() > first, "brambles creep toward the tree")
	sim.dispose()


## A new island starts with little and learns step by step. A home from before that keeps everything (Dan, 2026-12-24).
func _test_learning() -> void:
	var c := CoreCampaign.new(GameData.all())
	c.start(5)
	c.home.gold = 900
	c.home.trips = 4
	ok(not c.shop().has("gatehouse") and c.shop().has("wall") and c.shop().has("tower") and c.shop().has("forge"), "wooden walls, towers and a forge to begin with")
	_home_build(c, "tower")
	var tile := int(c.home.buildings[-1].tile)
	ok(c.improve(tile, "tower+") == "", "a sturdier rock tower comes first")
	var ups := c.upgrades_at(tile).map(func(u: Dictionary) -> String: return u.kind)
	ok("arrow_tower" in ups and not "mage_tower" in ups and c.locked_at(tile) == ["mage_tower"] and c.improve(tile, "mage_tower") != "", "mage towers wait for the college, and it says so")
	var learned: Array = []
	for n in 6:
		var next := c.next_to_learn()
		c.finish({"kind": "trip", "island": "cove", "danger": "normal"}, {"won": n != 1})
		if n != 1 and next != "":
			learned.append(next)
			ok(c.knows(next), "won a trip: learned the %s" % next)
	ok(learned == c.book.learn and c.next_to_learn() == "" and c.shop().has("gatehouse"), "one thing for each trip won, none for a lost one")
	c.finish(c.trip_setup("mage:1").trip, {"won": true})
	ok(c.knows("mage_tower") and c.knows("crystal_tower") and c.home.units.has("mage") and c.home.squads.any(func(s: Dictionary) -> bool: return s.kind == "mage"), "the college brings mages and their towers")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(c.to_dict()))
	var again := CoreCampaign.new(GameData.all())
	ok(again.from_dict(saved) and again.home.knows.size() == c.home.knows.size(), "what you learned is saved")
	c.start(6)
	saved = JSON.parse_string(JSON.stringify(c.to_dict()))
	ok(again.from_dict(saved) and again.home.knows.is_empty(), "a new island starts small again")
	saved.home.erase("knows")
	ok(again.from_dict(saved) and again.home.knows.size() == again.all_there_is().size() and again.shop().has("gatehouse"), "a home from before this keeps everything it could build")
	# In a battle the team shares what each of them knows
	var sim := CoreSim.new(GameData.all(), 3, c.trip_setup("normal"))
	sim.add_player(0, "Ann", -1, c.perks())
	sim.players[0].supplies = 200
	var spot := -1
	for t in sim.island.level.size():
		if spot < 0 and sim.why_not_build(t, "tower") == "":
			spot = t
	ok(sim.apply(0, {"c": "build", "kind": "gatehouse", "tile": spot}) != "" and "gatehouse" in sim.meta().locked, "nobody here has learned gatehouses")
	ok(sim.apply(0, {"c": "build", "kind": "tower", "tile": spot}) == "" and _rise(sim, spot, "mage_tower") != "", "nor mage towers")
	sim.add_player(1, "Ben", -1, again.perks())
	ok(sim.meta().locked.is_empty() and sim.apply(0, {"c": "upgrade", "tile": spot, "kind": "mage_tower"}) == "", "a friend who knows it is enough for everyone")
	sim.dispose()
	sim = CoreSim.new(GameData.all(), 3)
	sim.add_player(0, "Ann")
	ok(sim.meta().locked.is_empty(), "a quick game has everything")
	sim.dispose()


func _quest_sim(choice: String, c: CoreCampaign = null) -> CoreSim:
	if c == null:
		c = _campaign()
	var setup := c.trip_setup(choice)
	var sim := CoreSim.new(GameData.all(), int(setup.seed), setup)
	sim.add_player(0, "Ann", -1, {})
	return sim


func _test_mage_college() -> void:
	var sim := _quest_sim("mage:1")
	ok(sim.squads.any(func(s: CoreSquad) -> bool: return s.kind == "mage" and s.villagers) and sim.buildings[sim._some_house()].kind == "great_crystal1", "mages fight beside you, round the cracked crystal")
	sim._start_wave()
	sim._pending_boats = [{"kind": "spellbook", "count": 1, "delay": 9999.0, "tough": 1.0}]
	# A golem falls to pieces, and the pieces get up
	var golem := sim._add_unit("golem", 5.5, 5.5)
	golem.hurt_room = 9999.0
	sim._hurt(golem, 99999.0)
	sim._sweep_dead()
	ok(sim.units.filter(func(u: CoreUnit) -> bool: return u.kind == "pebble").size() == 3, "one golem, three pebbles")
	# Shh
	var spot := -1
	for t in sim.island.level.size():
		if spot < 0 and sim.why_not_build(t, "tower") == "":
			spot = t
	sim._add_building("arrow_tower", spot)
	var foe := sim._add_unit("husher", sim.island.center_x(spot) + 0.8, sim.island.center_y(spot))
	sim._rebuild_buckets()
	sim.take_events()
	sim.buildings[spot].wait = 0.0
	sim._step_buildings()
	var heard := sim.take_events().map(func(e: Dictionary) -> String: return str(e.e))
	ok(sim.buildings[spot].hushed and "hushed" in heard and not "shot" in heard, "a tower beside a husher keeps quiet")
	foe.dead = true
	sim._sweep_dead()
	sim._rebuild_buckets()
	sim.buildings[spot].wait = 0.0
	sim._add_unit("raider", sim.island.center_x(spot) + 0.8, sim.island.center_y(spot))
	sim._rebuild_buckets()
	sim._step_buildings()
	ok(not sim.buildings[spot].hushed and sim.take_events().any(func(e: Dictionary) -> bool: return e.e == "shot"), "and shoots again once it is gone")
	# Mage fire goes past armor
	var mage: CoreUnit = sim.units.filter(func(u: CoreUnit) -> bool: return u.kind == "mage")[0]
	var iron := sim._add_unit("empty_armor", mage.x + 1.0, mage.y)
	var was := iron.hp
	for i in 6:
		mage.target = iron
		sim._shoot(mage)
	sim._hits.map(func(h: Dictionary) -> void: h.t = 0.0)
	sim._step_hits()
	ok(iron.dead or iron.hp <= was - 6 * 12.9, "every ball of fire counts, armor or not: %.0f of %.0f" % [iron.hp, was])
	for i in 3:
		sim._grow_homes()
	ok(sim.buildings[sim._some_house()].kind == "great_crystal4" and sim.buildings[sim._some_house()].spec.has("attack"), "mended, it fights for itself")
	sim.dispose()


func _test_sheep_island() -> void:
	var c := _campaign()
	ok(not c.shop().has("fold1") and int(c.perks().fold) == 0, "no sheep farm before the quest")
	for seed_value in range(1, 12):
		var one := _quest_sim("sheep:1", _campaign(seed_value * 31))
		var at := int(one.flock.meadow)
		ok(CoreFlock.count(one) == 14 and one.can_stand(at) and one._far(at, one._some_house()) >= 2, "island %d: fourteen sheep on a meadow" % seed_value)
		one.dispose()
	var sim := _quest_sim("sheep:1")
	var first := int(sim.flock.meadow)
	sim._start_wave()
	sim._pending_boats = [{"kind": "rustler", "count": 1, "delay": 9999.0, "tough": 1.0}]
	for s in sim.squads:
		s.tile = sim._free_tile_near(sim._some_house())
		for m in s.members:
			m.dead = true
	sim.rules = sim.rules.merged({"grumpy_sheep": 0}, true)
	var thief := sim._add_unit("rustler", sim.island.center_x(first), sim.island.center_y(first))
	for i in 200:
		sim.step()
		if not thief.loot.is_empty():
			break
	ok(thief.loot == [-1] and CoreFlock.count(sim) == 14, "a rustler picks one up; it isn't lost yet")
	sim._hurt(thief, 9999.0)
	sim._sweep_dead()
	ok(CoreFlock.count(sim) == 14 and sim.units.filter(func(u: CoreUnit) -> bool: return u.kind == "woolly").size() == 14, "beat him, and it hops down")
	thief = sim._add_unit("rustler", sim.island.center_x(first), sim.island.center_y(first))
	for i in 20 * 60:
		sim.step()
		if thief.dead:
			break
	ok(thief.away and CoreFlock.count(sim) == 13, "left alone, he gets away with it")
	# The wrong sheep
	sim.rules = sim.rules.merged({"grumpy_sheep": 100}, true)
	thief = sim._add_unit("rustler", sim.island.center_x(int(sim.flock.meadow)), sim.island.center_y(int(sim.flock.meadow)))
	for i in 200:
		sim.step()
	ok(thief.dead and not thief.away and CoreFlock.count(sim) == 13, "a grumpy one blows him up and stays")
	sim.rules = sim.rules.merged({"grumpy_sheep": 0}, true)
	# The one that isn't a sheep
	var sly := sim._add_unit("false_sheep", sim.island.center_x(first), sim.island.center_y(first))
	sim._rebuild_buckets()
	ok(sim._nearest(sly.x, sly.y, 0.3, false) == null, "nobody sees through it")
	for i in 100:
		sim.step()
		if not sim.units.has(sly):
			break
	ok(not sim.units.has(sly) and sim.units.any(func(u: CoreUnit) -> bool: return u.kind == "wolf"), "until it is among them")
	sim.units = sim.units.filter(func(u: CoreUnit) -> bool: return u.home)
	sim._end_wave()
	ok(CoreFlock.count(sim) == 14 and int(sim.flock.meadow) != first, "a lamb, and another meadow")
	for i in 20 * 25:
		sim.step()
	var there := 0
	for u in sim.units:
		there += 1 if u.kind == "woolly" and absf(u.x - sim.island.center_x(int(sim.flock.meadow))) < 2.2 and absf(u.y - sim.island.center_y(int(sim.flock.meadow))) < 2.2 else 0
	ok(there >= 10, "they walk over there by themselves: %d" % there)
	sim.phase = CoreSim.FIGHT
	for u in sim.units:
		if u.kind == "woolly" and CoreFlock.count(sim) >= int(sim.flock.few):
			u.dead = true
	sim.step()
	ok(sim.phase == CoreSim.LOST, "too few sheep left, and it is lost")
	sim.dispose()
	# The farm at home
	c.finish(c.trip_setup("sheep:1").trip, {"won": true})
	ok(c.level_of("fold") == 1 and int(c.perks().fold) == 1, "win, and there is a sheep farm at home")
	sim = CoreSim.new(GameData.all(), 3, c.trip_setup("scary"))
	sim.add_player(0, "Ann", -1, c.perks())
	sim._start_wave()
	sim._pending_boats.clear()
	for i in 6:
		sim._launch_boat("raider", 12)
	var out := 0
	for i in 20 * 40:
		sim.step()
		out += sim.take_events().filter(func(e: Dictionary) -> bool: return e.e == "sheep").size()
	ok(out >= 1, "it sends out exploding sheep: %d" % out)
	sim.dispose()


func _test_farm_quest() -> void:
	# A home from before the quest
	var c := _campaign()
	c.home.quest.farm = 1
	c.home.gold = 900
	_home_build(c, "farm1")
	for b: Dictionary in c.home.buildings:
		if b.kind == "farm1":
			b.kind = "farm3"
	var old: Dictionary = JSON.parse_string(JSON.stringify(c.to_dict()))
	old.home.quest.erase("farm")
	old.home.erase("farm_size")
	old.home.erase("farm_was")
	c = CoreCampaign.new(GameData.all())
	ok(c.from_dict(old) and c.level_of("farm") == 0 and int(c.home.farm_was) == 3 and int(c.home.farm_gone) == 1 and c.home.gold == old.home.gold, "today's farm is packed away")
	ok(c.perks().soldiers == 0 and not c.shop().has("farm1"), "and gated behind the quest")
	var twice := CoreCampaign.new(GameData.all())
	ok(twice.from_dict(JSON.parse_string(JSON.stringify(c.to_dict()))) and int(twice.home.farm_was) == 3 and int(twice.home.get("farm_gone", 0)) == 0, "it is remembered, and said only once")
	c.finish(c.trip_setup("farm:1").trip, {"won": false})
	ok(c.level_of("farm") == 0, "not for losing")
	c.finish(c.trip_setup("farm:1").trip, {"won": true})
	ok(c.level_of("farm") == 3 and c.perks().soldiers == 3 and not c.more_from("farm"), "win, and it is back at its old size")
	ok(twice.from_dict(JSON.parse_string(JSON.stringify(c.to_dict()))) and twice.level_of("farm") == 3, "and stays")
	# A new one
	c = _campaign()
	c.finish(c.trip_setup("farm:1").trip, {"won": true})
	c.home.buildings[0].kind = "keep2"
	c.home.gold = 500
	c.home.hearts = 5
	var farm := -1
	for b: Dictionary in c.home.buildings:
		farm = int(b.tile) if b.kind == "farm1" else farm
	ok(farm >= 0 and c.upgrade(farm) != "" and c.more_from("farm"), "the first win brings a small farm, and no more than that")
	c.home.trips = 3
	c.home.met = c.book.quests.keys()
	ok(c.my_needs().get("farm") == 1, "the valley can turn up again")
	c.finish(c.trip_setup("farm:1").trip, {"won": true})
	ok(c.upgrade(farm) == "" and c.level_of("farm") == 2, "a second win unlocks the big farm")
	c.finish(c.trip_setup("farm:1").trip, {"won": true})
	ok(int(c.home.farm_size) == 3 and not c.more_from("farm"), "a third the windmill farm")
	# The fields
	var setup := c.trip_setup("farm:1")
	var sim := CoreSim.new(GameData.all(), int(setup.seed), setup)
	sim.add_player(0, "Ann", -1, {})
	ok(sim.houses_standing() == 3, "three farms")
	var field: CoreBuilding = sim.buildings.values()[0]
	var hog := sim._add_unit("hog", 1, 1)
	sim._bite(hog, field)
	sim._bite(hog, field)
	ok(hog.loot.is_empty() and field.hp < field.max_hp * 0.65, "a hog eats on the spot")
	sim.players[0].supplies = 3
	ok(sim.repair_cost(field) == 4 and sim.apply(0, {"c": "repair", "tile": field.tile}) == "" and sim.players[0].supplies == 1 and sim.repair_cost(field) == 2, "crops can be planted again, two supplies each")
	sim._start_wave()
	sim._pending_boats = [{"kind": "raccoon", "count": 1, "delay": 9999.0, "tough": 1.0}]
	for s in sim.squads:
		for m in s.members:
			m.dead = true
	var crow := sim._add_unit("crow", 1.0, 1.0)
	for i in 20 * 40:
		sim.step()
	ok(not sim.units.has(crow) and sim.eggs_lost >= 3, "a crow flies off with one")
	var was := field.kind
	sim._grow_homes()
	ok(was == "field1" and field.kind == "field2", "crops grow")
	sim.dispose()


func _test_old_keep() -> void:
	var c := _campaign()
	c.home.buildings[0].kind = "keep2"
	var hall := int(c.home.buildings[0].tile)
	ok(c.next_level("keep2").is_empty() and c.upgrades_at(hall).is_empty(), "the castle is a secret until the Crenellator comes")
	var has := _campaign()
	has.home.buildings[0].kind = "keep3"
	var again := CoreCampaign.new(GameData.all())
	ok(again.from_dict(JSON.parse_string(JSON.stringify(has.to_dict()))) and again.level_of("keep") == 3, "nobody loses a castle they have")
	c.finish(c.trip_setup("keep:1").trip, {"won": true})
	ok(c.next_level("keep2").kind == "keep3", "then he opens it")
	c.home.buildings[0].kind = "keep3"
	ok(c.next_level("keep3").kind == "keep4", "and one more above it")
	var fight := c.attack_setup()
	ok(fight.waves.size() == 10 and fight.bosses.has("10"), "raiders come for that one too")
	c.home.gold = 999
	c.home.hearts = 9
	c.finish(fight.trip, {"won": true, "mine": true})
	ok(c.level_of("keep") == 4 and c.next_level("keep4").is_empty(), "the crenellated castle")
	ok(again.from_dict(JSON.parse_string(JSON.stringify(c.to_dict()))) and again.level_of("keep") == 4, "is saved")
	for seed_value in range(1, 25):
		var isle := CoreOldKeep.make_island(17, seed_value)
		var land := range(isle.level.size()).filter(func(t: int) -> bool: return isle.level[t] > 0)
		ok(isle.reachable_from(17 * 8 + 8).size() == land.size() and isle.landings.size() >= 7, "island %d: every part can be reached, and boats can land" % seed_value)
	var setup := c.trip_setup("keep:1")
	var sim := CoreSim.new(GameData.all(), int(setup.seed), setup)
	sim.add_player(0, "Ann", -1, {})
	ok(sim.works.size() == 16 and int(sim.players[0].builds) == 2, "sixteen ruins, and two to begin with")
	var tile := int(sim.works[1].tile)
	ok(sim.apply(0, {"c": "build", "kind": "tower", "tile": tile}) != "" and sim.apply(0, {"c": "rebuild", "tile": 3}) != "", "ruins are his job, and only ruins")
	ok(sim.apply(0, {"c": "rebuild", "tile": tile}) == "" and int(sim.players[0].builds) == 1, "ask him")
	for i in 20 * 25:
		sim.step()
	ok(sim.buildings.has(tile) and sim.buildings[tile].kind == "keep_wall", "and he builds it")
	var man := sim._add_unit("ladder", sim.island.center_x(tile), sim.island.center_y(tile) - 0.7)
	for s in sim.squads:
		for m in s.members:
			m.x = 8.5
			m.y = 14.5
	sim._rebuild_buckets()
	var over := false
	for i in 80:
		over = over or CoreOldKeep.climb(sim, man, tile) and man.y > sim.island.center_y(tile)
	ok(man.y > sim.island.center_y(tile), "a ladder goes over an empty wall")
	sim._hurt_building(sim.buildings[tile], 99999.0)
	ok(not sim.buildings.has(tile) and sim.works[1].state == "ruin", "knocked down, it is a ruin again")
	for w: Dictionary in sim.works:
		w.state = "asked"
	for i in 20 * 60 * 4:
		sim.step()
	ok(sim.works.all(func(w: Dictionary) -> bool: return w.state == "done"), "he can finish all of it")
	var next := sim.nav.field_to("house", [sim._some_house()], false)
	ok(sim.nav.field_to("any", sim.buildings.keys(), false).size() == next.size(), "and raiders still find their way")
	sim.dispose()


func _test_kraken_takes_boats() -> void:
	var c := _campaign()
	for many: int in [1, 4]:  # it rests between boats, longer with more friends
		var s := CoreSim.new(GameData.all(), 5, c.trip_setup("normal"))
		for p in many:
			s.add_player(p, "P%d" % p, -1, {"kraken": {"name": "Inky", "grown": 4}})
		s._start_wave()
		s.grabs = 99
		for i in 60:
			s._launch_boat("raider", 3)
		ok(s.boats.filter(func(b: Dictionary) -> bool: return b.get("grabbed", false)).size() == 1, "one boat at a time")
		ok(s._kraken_rests == s.tick + (20 if many == 1 else 50) * 20, "then a rest, with %d players" % many)
		s.dispose()
	var sim := CoreSim.new(GameData.all(), 5, c.trip_setup("normal"))
	sim.add_player(0, "Ann", -1, {"kraken": {"name": "Inky", "grown": 4}})
	sim._start_wave()
	sim._pending_boats.clear()
	for kind: String in ["raider", "captain"]:
		sim.boats.clear()
		for u in sim.units:
			u.dead = u.dead or not u.home
		sim._sweep_dead()
		sim._launch_boat(kind, 1 if kind == "captain" else 6)
		var boat: Dictionary = sim.boats[0]
		boat.grabbed = true
		var stopped := 0
		var at := Vector2.ZERO
		for i in 20 * 14:
			sim._pending_boats = [{"kind": "raider", "count": 1, "delay": 999.0, "tough": 1.0}]
			sim._step_waves()
			if boat.has("held") and boat in sim.boats:
				stopped += 1
				ok(at == Vector2.ZERO or at == Vector2(boat.x, boat.y), "it is stuck")
				at = Vector2(boat.x, boat.y)
		ok(stopped > 80 and sim.boats.is_empty(), "%s: the kraken takes its time" % kind)
		var ashore := sim.units.filter(func(u: CoreUnit) -> bool: return u.kind == kind)
		if kind == "captain":
			ok(ashore.size() == 1 and absf(ashore[0].hp / ashore[0].max_hp - 0.7) < 0.01, "a boss swims to the beach, soaked and sore")
		else:
			ok(ashore.is_empty(), "nobody else gets there")
	sim.dispose()


func _test_kraken() -> void:
	for seed_value in range(1, 25):
		var isle := CoreKraken.make_island(27, seed_value)
		var land := range(isle.level.size()).filter(func(t: int) -> bool: return isle.level[t] > 0)
		ok(isle.reachable_from(27 * 13 + 13).size() == land.size() and isle.landings.size() > 40, "atoll %d: every part can be reached, and boats can land" % seed_value)
		ok(isle.landings.all(func(l: Array) -> bool: return not isle.pools.tiles.any(func(p: Array) -> bool: return int(p[0]) == isle.step_tile(int(l[0]), int(l[1])))), "atoll %d: no boats in the lagoon" % seed_value)
	var c := _campaign()
	ok(not c.perks().has("kraken") or c.perks().kraken.is_empty(), "no kraken to begin with")
	var setup := c.trip_setup("kraken:1")
	var sim := CoreSim.new(GameData.all(), int(setup.seed), setup)
	sim.add_player(0, "Ann", -1, {})
	var plain := CoreSim.new(GameData.all(), 5)
	plain.add_player(0, "Ann")
	plain.players[0].supplies = 50
	ok(range(plain.island.level.size()).all(func(t: int) -> bool: return plain.apply(0, {"c": "build", "kind": "foghorn", "tile": t}) != ""), "foghorns are only for the atoll")
	plain.dispose()
	sim.players[0].supplies = 90
	sim.players[0].horns = 4
	var bot := TestBot.new(sim, 0)
	for i in 8:
		bot._horn()
	ok(sim.buildings.values().filter(func(b: CoreBuilding) -> bool: return b.kind == "foghorn").size() == 4, "foghorns by the water")
	sim.wave = 0
	sim._start_wave()
	ok(sim.apply(0, {"c": "build", "kind": "foghorn", "tile": 1}) == "one foghorn each round", "one foghorn each round")
	var last := sim.kraken.x * 100.0 + sim.kraken.y
	var jumped := false
	sim.hunt.waves = 3
	for i in 20 * 90:
		var from := Vector2(sim.kraken.x, sim.kraken.y)
		CoreKraken.step(sim)
		jumped = jumped or from.distance_to(Vector2(sim.kraken.x, sim.kraken.y)) > 0.2
		if int(sim.hunt.pool) == 1:
			break
	ok(int(sim.hunt.pool) == 1 and not jumped and sim.take_events().any(func(e: Dictionary) -> bool: return e.e == "pool"), "the noise drives it on to the next pool, and it swims there")
	ok(sim.kraken.hp == sim.kraken.max_hp and last != 0.0, "and there is no health to run out")
	sim._hurt(sim.kraken, 99999.0)
	ok(not sim.kraken.dead, "nobody can hurt it")
	CoreKraken._reached(sim, 2)
	ok(CoreKraken.next_wave(sim).any(func(g: Dictionary) -> bool: return g.kind == "old_pincher") and not CoreKraken.next_wave(sim).any(func(g: Dictionary) -> bool: return g.kind == "old_pincher"), "a big one turns up once")
	# With no horns at all it still gets there in the end.
	var lazy := CoreSim.new(GameData.all(), int(setup.seed) + 3, setup)
	lazy.add_player(0, "Ann", -1, {})
	var rounds := 0
	while not lazy.hunt.caged and rounds < 40:
		CoreKraken.next_wave(lazy)
		rounds += 1
		for i in 20 * 45:
			CoreKraken.step(lazy)
	ok(lazy.hunt.caged and rounds >= 8 and rounds <= 24, "nobody waits 47 rounds for it: %d without a single horn" % rounds)
	print("kraken without horns: %d rounds" % rounds)
	lazy.dispose()
	# Put it by the cage and it is caught, round or no round.
	sim.phase = CoreSim.LULL
	sim.kraken.x = sim.island.center_x(int(sim.island.pools.cage))
	sim.kraken.y = sim.island.center_y(int(sim.island.pools.cage))
	CoreKraken.step(sim)
	ok(sim.hunt.caged and CoreKraken.next_wave(sim).any(func(g: Dictionary) -> bool: return g.kind == "wreck_queen"), "in the cage means caught, and here comes the Queen")
	var queen := sim._add_unit("wreck_queen", 2.0, 2.0)
	CoreKraken.step(sim)
	ok(not queen.dead, "she is strong")
	queen.hp = queen.max_hp * 0.2
	CoreKraken.step(sim)
	ok(not queen.dead and queen.stun > 5.0, "the kraken holds her still, and beating her is up to you")
	sim.dispose()
	c.reached_pool(2)
	ok(int(c.trip_setup("kraken:1").kraken.pool) == 2, "next time it starts from there")
	var again := CoreCampaign.new(GameData.all())
	ok(again.from_dict(JSON.parse_string(JSON.stringify(c.to_dict()))) and int(again.home.pool) == 2, "even tomorrow")
	c.finish(c.trip_setup("kraken:1").trip, {"won": true})
	c.name_kraken("  Squiggles ")
	ok(c.quest_done("kraken") and c.home.kraken.name == "Squiggles" and c.perks().kraken.name == "Squiggles", "a kraken of your own")
	ok(again.from_dict(JSON.parse_string(JSON.stringify(c.to_dict()))) and again.home.kraken.name == "Squiggles", "is saved")
	var trip := c.trip_setup("normal")
	var fight := CoreSim.new(GameData.all(), int(trip.seed), trip)
	fight.add_player(0, "Ann", -1, {"kraken": {"name": "Squiggles", "grown": 4}})
	var took := 0
	for w in 6:
		fight._start_wave()
		fight.phase = CoreSim.FIGHT
		for i in 20 * 40:
			for b: CoreBuilding in fight.buildings.values():
				b.hp = b.max_hp
			fight.step()
			took += fight.take_events().filter(func(e: Dictionary) -> bool: return e.e == "kraken_grab").size()
	ok(took >= 2 and took <= 14, "it takes a boat now and then, by itself (%d)" % took)
	fight.dispose()


func _test_surprises() -> void:
	var c := _campaign()
	ok(c.surprise("normal", false, c.my_needs()) == "", "the first trip is just a trip")
	var seen := {}
	for seed_value in range(1, 60):
		c = _campaign(seed_value)
		c.home.trips = 3
		for choice: String in ["normal", "scary"]:
			var found := c.surprise(choice, false, c.my_needs())
			if found != "":
				seen[found] = choice
				ok(str(c.book.quests[found.get_slice(":", 0)].trip) == choice, "%s belongs to %s trips" % [found, choice])
	ok(seen.has("farm:1") and not seen.has("giant:1"), "the farm comes before the rest: %s" % [seen.keys()])
	for seed_value in range(1, 200):
		c = _campaign(seed_value)
		c.home.trips = 3
		c.home.met = ["farm"]
		seen[c.surprise("scary", false, c.my_needs())] = true
		ok(c.surprise("normal", false, c.my_needs()) == "", "a normal trip is just that")
	ok(["giant:1", "fox:1", "keep:1", "siege:1", "boat:1", "dragon:1", "kraken:1", "mage:1", "sheep:1"].all(func(q: String) -> bool: return seen.has(q)), "every quest turns up: %s" % [seen.keys()])
	var hits := 0
	for n in 1000:  # a new throw every time, also right after a quest
		c.home.sailed = n
		hits += 1 if c.surprise("scary", false, c.my_needs()) != "" else 0
	ok(hits > 440 and hits < 560, "half of all scary trips: %d of 1000" % hits)
	c.home.met = c.book.quests.keys()
	ok(c.surprise("scary", false, c.my_needs()) == "", "a quest you have met is at the horn instead")
	var trips: int = c.home.trips
	c.finish(c.trip_setup("giant:1").trip, {"won": false})
	ok(c.home.trips == trips and "giant" in c.home.met, "lost or won, you know about it now")


func _test_cards() -> void:
	var cards: Dictionary = GameData.all().training
	ok(cards.size() >= 18, "plenty of different cards")
	var sim := CoreSim.new(GameData.all(), 12)
	sim.add_player(0, "Ann")
	var home := sim._some_house()
	var seen := {}
	var deals := 400
	for n in deals:
		sim._deal_cards()
		sim.training.clear()
		for c: String in sim.players[0].offer:
			seen[c] = int(seen.get(c, 0)) + 1
		sim.players[0].offer = []
	ok(int(seen.get("more", 0)) * 3 < int(seen.strong), "bigger squads turn up far less often: %d against %d" % [int(seen.get("more", 0)), int(seen.strong)])
	ok(not seen.has("breath") and not seen.has("boulders") and not seen.has("refill"), "no cards for what the team doesn't have")
	var b: CoreBuilding = sim.buildings[home]
	b.hp = 10.0
	sim._train(0, "patch")
	ok(b.hp == b.max_hp, "fresh mortar mends everything")
	var was := b.max_hp
	sim._train(0, "thick")
	ok(absf(b.max_hp - was * 1.3) < 0.1, "thicker walls")
	var purse: int = sim.players[0].supplies
	sim._train(0, "crate")
	ok(sim.players[0].supplies == purse + 5, "a crate pays at once")
	sim._train(0, "flock")
	ok(sim.units.filter(func(u: CoreUnit) -> bool: return u.kind == "sheep").size() == 3, "three sheep")
	var s := sim.squads_of(0)[0]
	for m in s.members:
		m.dead = true
	sim._sweep_dead()
	ok(s.members.is_empty() and sim._is_of_use("refill"), "a fallen squad makes the card worth having")
	sim._train(0, "refill")
	ok(s.members.size() == sim.squad_size(s), "and brings it back")
	sim._train(0, "lucky")
	sim._hurt_building(b, 99999.0)
	ok(sim.buildings.has(home) and b.hp > 0.0, "a lucky roof stands up again")
	sim._hurt_building(b, 99999.0)
	ok(not sim.buildings.has(home), "but only once")
	sim.dispose()


func _test_auto_foom() -> void:
	var sim := CoreSim.new(GameData.all(), 12)
	sim.add_player(0, "Ann")
	sim.add_player(1, "Ben")
	var s := sim.squads_of(0)[0]
	sim.units = sim.units.filter(func(u: CoreUnit) -> bool: return u.squad != s)
	s.members.clear()
	s.kind = "dragon"
	s.tile = -1
	sim._add_member(s, 6.0, 6.0)
	sim._start_wave()
	sim._pending_boats = [{"kind": "raider", "count": 1, "delay": 9999.0, "tough": 1.0}]
	var land: int = sim.island.landings[0][0]
	var foe := sim._add_unit("brute", sim.island.center_x(land), sim.island.center_y(land))
	foe.max_hp = 1e6
	foe.hp = 1e6
	ok(sim.apply(1, {"c": "auto", "squad": s.id, "on": false}) != "" and s.auto, "only its rider decides")
	ok(sim.apply(0, {"c": "auto", "squad": s.id, "on": false}) == "" and not sim.meta().squads[0].auto, "the switch")
	var big := 0
	for i in 400:
		sim.step()
		for e: Dictionary in sim.take_events():
			big += 1 if e.e == "foom" and float(e.r) > 1.0 else 0
	ok(big == 0, "switched off, it waits")
	ok(sim.apply(0, {"c": "move", "squad": s.id, "tile": land}) == "", "and still goes where you say")
	sim.apply(0, {"c": "auto", "squad": s.id, "on": true})
	for i in 700:
		sim.step()
		for e: Dictionary in sim.take_events():
			big += 1 if e.e == "foom" and float(e.r) > 1.0 else 0
	ok(big >= 2, "switched on, it picks its own")
	sim.dispose()


func _test_dare() -> void:
	var c := _campaign()
	for level in [1, 2, 3]:
		c.home.buildings[0].kind = "keep%d" % level
		ok(c.attack_setup(true).waves.size() >= 8, "raiders can be called at any hall")
	var gold := int(c.home.gold)
	var hall := str(c.home.buildings[0].kind)
	var mine := int(c.boat_squads()[0].sid)
	var setup := c.attack_setup(true)
	c.finish(setup.trip, {"won": false, "mine": true, "squads": [{"sid": mine, "level": 2, "deeds": 9, "beaten": true}]})
	ok(c.home.gold == gold and c.home.trips == 0 and int(c.squad(mine).rest) == 0 and int(c.squad(mine).level) == 2, "losing costs nothing, and squads still learn")
	ok(c.attack_setup(true).seed != setup.seed, "every fight is a new one")
	c.finish(c.attack_setup(true).trip, {"won": true, "mine": true})
	ok(c.home.gold == gold + 20 and c.home.buildings[0].kind == hall and c.home.hearts == 0 and not c.home.has("raised"), "a little gold for winning, and the hall stays as it is")
	var p := Party.new()
	p.campaign = c
	var asked := {"seed": c.home.seed, "buildings": c.home.buildings, "slopes": c.home.slopes, "quest": c.home.quest, "units": {}}
	ok(p._good_hall(asked).is_empty() and p._good_hall(asked.merged({"dare": true})).dare, "even a finished castle can ask friends for a fight")
	p.free()


## Tapping "more time" on and on must not keep everyone at home.
func _test_horn_clock() -> void:
	var p := Party.new()
	p.campaign = _campaign()
	p.net = Meetpoint.new()
	p.hosting = true
	for n in 3:
		p.members[n] = {"id": n, "name": "P%d" % n, "color": n, "trips": 1, "quest": {}, "vote": "", "in": false}
	var most := float(p.campaign.book.more_seconds)
	for trip: String in ["normal", "scary"]:
		p._make_choices()
		p.members[0].vote = trip
		p.members[1].vote = trip
		p.members[2].vote = Party.STAY
		p._refresh()
		ok(p.go_in == float(p.campaign.book.sail_seconds) and p.may_ask_more(1), "%s: the clock runs, and everyone has their extra time" % trip)
		for n in 50:
			p._more_for(1)
			p._more_for(2)
		ok(p.go_in == most, "fifty taps are worth one: %d seconds" % p.go_in)
		p._process(10.0)
		p._more_for(1)
		p._more_for(2)
		ok(p.go_in == most - 10.0 and not p.may_ask_more(1), "no second time, and nothing for someone who stays home")
		p._more_for(0)
		ok(p.go_in == most, "a friend may still ask once")
		p.members[0].vote = "scary" if trip == "normal" else "normal"
		p._refresh()
		ok(p.go_in == most and not p.may_ask_more(1), "another trip doesn't bring the taps back")
		p._go_now_for(1)
		ok(p.leader == 0 and p.go_in == most, "only the leader may cut the clock short")
		p.go_now()
		ok(p.go_in == Party.HURRY, "go now ends the wait")
		for m: Dictionary in p.members.values():
			m.vote = Party.STAY
		p._refresh()
		ok(p.go_in < 0.0, "nobody going, no clock")
	p.net.free()
	p.free()


## However many stand together, they never drop dead in one go (Dan, 0.15.1: "all the troops of two or three players").
func _test_crowd_blows() -> void:
	var most: Dictionary = GameData.all().rules.falls
	# However hard they are hit, and by whatever: never more than a few in any second
	var crowd := CoreSim.new(GameData.all(), 3)
	for n in 4:
		crowd.add_player(n, "P%d" % n)
	crowd.phase = CoreSim.FIGHT
	var army: Array = crowd.units.filter(func(u: CoreUnit) -> bool: return u.squad != null)
	for t in 60:
		crowd.tick += 1
		for u: CoreUnit in army:
			crowd._hurt(u, 9999.0)
	var down: int = army.filter(func(u: CoreUnit) -> bool: return u.dead).size()
	ok(down == int(most.most) * 3, "three seconds of the worst there is: %d of %d fell" % [down, army.size()])
	crowd.dispose()
	for blow: String in ["hunter_king", "sapper"]:
		var sim := CoreSim.new(GameData.all(), 3)
		for n in 3:
			sim.add_player(n, "P%d" % n)
		sim.phase = CoreSim.FIGHT
		var spot := sim.squads[0].tile
		var x := sim.island.center_x(spot)
		var y := sim.island.center_y(spot)
		var ours: Array = sim.units.filter(func(u: CoreUnit) -> bool: return u.squad != null)
		for u: CoreUnit in ours:
			u.x = x
			u.y = y
		var foes: Array = []
		for n in 4:
			foes.append(sim._add_unit(blow, x, y))
		if blow == "sapper":
			for f: CoreUnit in foes:
				sim._hurt(f, 9999.0)
		else:
			foes[0].target = ours[0]
			foes[0].wait = 0.0
			sim._swing(foes[0])
			var others := ours.slice(1)
			ok(others.all(func(u: CoreUnit) -> bool: return not u.dead), "one swing takes no healthy bystander down")
			for f: CoreUnit in foes.slice(1):
				f.target = ours[0]
				f.wait = 0.0
				sim._swing(f)
		sim._sweep_dead()
		var left: int = ours.filter(func(u: CoreUnit) -> bool: return not u.dead).size()
		ok(left >= ours.size() - int(most.most) - 1 and left < ours.size(), "%s: four blows at once, %d of %d still stand" % [blow, left, ours.size()])
		sim.dispose()


## Troops missing from the news are not dead until the host says so.
func _test_nobody_falls_unsaid() -> void:
	var sim := CoreSim.new(GameData.all(), 3)
	sim.add_player(0, "Ann")
	var view := UnitsView.new()
	view.terrain = Terrain.new()
	view.terrain.island = sim.island
	var all: Array = CoreCodec.unpack(CoreCodec.pack(sim)).units
	view.apply(all)
	view.apply([])
	ok(view.dying.is_empty() and view.unseen.size() == all.size() and view.where(int(all[0].id)) != Vector3.INF, "nobody falls because a message was missing")
	view.apply(all)
	ok(view.looks.size() == all.size() and view.unseen.is_empty(), "and they are simply there again")
	view.apply(all.slice(1))
	view.fall(int(all[0].id))
	ok(view.dying.size() == 1 and view.unseen.is_empty() and not view.dying[0].quiet, "whoever really died falls over")
	view.apply([])
	for n in 6:
		view._process(0.1)
	ok(view.unseen.is_empty() and view.dying.filter(func(d: UnitsView.Look) -> bool: return d.quiet).size() == all.size() - 1, "the rest slip away without a fall")
	view.terrain.free()
	view.free()
	sim.dispose()


func _test_crew_arrives() -> void:
	var late := 0
	for seed_value in range(1, 7):
		var sim := CoreSim.new(GameData.all(), seed_value)
		for n in 3:
			sim.add_player(n, "P%d" % n)
		var s := sim.squads_of(0)[0]
		sim.units = sim.units.filter(func(u: CoreUnit) -> bool: return u.squad != s)
		s.members.clear()
		s.kind = "catapult"
		for n in 2:
			sim._add_member(s, sim.island.center_x(s.tile), sim.island.center_y(s.tile))
		var dice := CoreRng.new(seed_value)
		for n in 40:
			var t := dice.below(sim.island.level.size())
			if sim.why_not_build(t) == "":
				sim._add_building("wall" if n % 3 else "tower", t)
		for n in 16:
			for o in sim.squads:
				if o != s:
					for tries in 20:
						if sim.apply(o.owner, {"c": "move", "squad": o.id, "tile": dice.below(sim.island.level.size())}) == "":
							break
			var to := dice.below(sim.island.level.size())
			if sim.apply(0, {"c": "move", "squad": s.id, "tile": to}) != "" or s.tile != to:
				continue
			var ticks := 0
			while ticks < 600 and not s.members.all(func(u: CoreUnit) -> bool: return sim.island.tile_at(u.x, u.y) == to):
				sim.step()
				ticks += 1
			late += 1 if ticks >= 600 else 0
		sim.dispose()
	ok(late == 0, "no catapult is ever left behind at a corner: %d" % late)


func _test_map_pieces() -> void:
	var book: Dictionary = GameData.all().maps
	var all: Dictionary = GameData.all().buildings
	for look: String in book.looks:
		ok(GameData.all().looks.has(look), "tile set %s exists" % look)
	ok(GameData.all().looks.keys().all(func(k: String) -> bool: return book.looks.has(k)), "every tile set can be picked")
	for kind: String in all:
		ok(book.buildings.has(kind) == (all[kind].family in ["tower", "wall", "forge"] and not kind.begins_with("keep_")), "%s: the map maker knows what may be built" % kind)
	var m := CoreMap.new(book)
	m.surprise(5)
	m.id = "0123456789ab"
	m.look = "crags"
	var free: Array = range(m.island.level.size()).filter(func(t: int) -> bool: return m.island.level[t] > 0 and m.island.ramp[t] < 0 and not m.houses.has(t) and not m.island.landings.any(func(l: Array) -> bool: return l[0] == t))
	ok(m.paint("build:trebuchet", free[0]) == "" and m.paint("build:wall", free[1]) == "" and m.paint("build:house", free[2]) != "", "towers and walls, and nothing else")
	ok(m.paint("build:tower", m.houses[0]) != "", "not on a house")
	var again := CoreMap.from_dict(book, JSON.parse_string(JSON.stringify(m.to_dict())))
	ok(again.look == "crags" and again.buildings == m.buildings and again.to_dict() == m.to_dict(), "all of it is kept")
	var sim := CoreSim.new(GameData.all(), 3, again.setup())
	ok(sim.buildings[free[0]].kind == "trebuchet" and sim.knows_siege() and sim.island.look == "crags" and sim.houses_standing() == m.houses.size(), "and it plays that way")
	sim.dispose()
	ok(m.is_fair(all), "a trip may land here")
	for t: int in free.slice(3, 8):
		m.paint("build:star_tower", t)
	ok(not m.is_fair(all), "but not where the towers win by themselves")
	m.remember()
	m.paint("build:trebuchet", free[0])
	ok(not m.buildings.has(free[0]), "the same tap takes it away")
	m.undo()
	ok(m.buildings.get(free[0]) == "trebuchet", "undo brings it back")
	m.paint("sea", free[0])
	ok(not m.buildings.has(free[0]), "nothing stands in the sea")
	for l: Array in m.island.landings:
		m.buildings[l[0]] = "tower"
	m.fix()
	ok(m.problems().is_empty(), "fixing opens the beach again")
	var odd := CoreMap.from_dict(book, m.to_dict().merged({"look": "moon", "buildings": [[5, "keep3"], ["x", "tower"], 7, [-4, "wall"]]}, true))
	ok(odd.look == "" and odd.buildings.is_empty(), "junk is dropped")


func _boat_sim(seed_value: int) -> CoreSim:
	var c := CoreCampaign.new(GameData.all())
	c.start(seed_value)
	var setup := c.trip_setup("boat:1")
	var sim := CoreSim.new(GameData.all(), int(setup.seed), setup)
	sim.add_player(0, "Ann", -1, c.perks())
	return sim


func _test_rescue() -> void:
	for seed_value in range(200, 212):
		var sim := _boat_sim(seed_value)
		var slip := sim._some_house()
		ok(sim.captive == "caged" and sim.island.landings.any(func(l: Array) -> bool: return l[0] == slip) and sim._far(slip, sim.cage) > 6, "the cage is far from the beach where the ship is built")
		ok(sim.units.all(func(u: CoreUnit) -> bool: return u.home), "the guards are hiding")
		sim._start_wave()
		sim._pending_boats.clear()
		var guards := sim.units.filter(func(u: CoreUnit) -> bool: return not u.home)
		ok(guards.size() >= 5, "ambush")
		for i in 200:
			sim.step()
		ok(guards.all(func(u: CoreUnit) -> bool: return sim._far(sim.island.tile_at(u.x, u.y), sim.cage) <= 4), "they stay by the cage")
		for u: CoreUnit in guards:
			u.dead = true
		sim.players[0].supplies = 99
		for dir in 4:  # as a small child would: towers all round the ship
			sim.apply(0, {"c": "build", "kind": "tower", "tile": sim.island.step_tile(slip, dir)})
		var s := sim.squads_of(0)[0]
		for dir in 4:
			if sim.apply(0, {"c": "move", "squad": s.id, "tile": sim.island.step_tile(sim.cage, dir)}) == "":
				break
		var seen := {}
		for i in 2400:
			sim._cage_raid = 0.0
			sim.step()
			for e: Dictionary in sim.take_events():
				seen[e.e] = true
			if sim.phase != CoreSim.FIGHT:
				break
		ok(seen.has("freed") and seen.has("aboard") and sim.captive == "safe" and sim.phase == CoreSim.LULL, "he is let out, walks to the beach whatever stands there, and the wave ends")
		if seed_value == 200:
			var him: CoreUnit = sim.units.filter(func(u: CoreUnit) -> bool: return u.kind == "shipwright")[0]
			sim._hurt(him, 999.0)
			ok(not him.dead, "nobody can hurt him")
			sim.wave = 3
			sim._end_wave()
			ok(sim.buildings[slip].kind == "ship_frame2", "the ship grows")
			var b: CoreBuilding = sim.buildings[slip]
			b.fire = 5.0
			b.flames = 13.0
			var was := b.hp
			for i in 200:
				sim.step()
			ok(b.hp < was - 10.0 and b.fire <= 0.0, "fire burns for a while and goes out")
		sim.dispose()
	var lost := _boat_sim(203)  # everyone falls and nobody helps: it must still come to an end
	lost._start_wave()
	for i in 12000:
		for s in lost.squads:
			for m in s.members:
				m.dead = true
		lost.step()
		if lost.phase == CoreSim.LOST:
			break
	ok(lost.phase == CoreSim.LOST, "a hopeless rescue ends")
	lost.dispose()


## The bug-fix build of 2026-12-25.
func _test_hiccups() -> void:
	var sim := CoreSim.new(GameData.all(), 5, {"coming": 5})
	sim.add_player(0, "Ann")
	var first := sim.squads.map(func(s: CoreSquad) -> int: return s.id)
	for p in range(1, 5):
		sim.add_player(p, "P%d" % p)
	ok(sim.squads.filter(func(s: CoreSquad) -> bool: return s.owner == 0).map(func(s: CoreSquad) -> int: return s.id) == first, "friends arriving never cost anyone a squad")
	for u in sim.units:
		sim._hurt(u, 9999.0)
		sim._hurt_crowd(u, 9999.0)
	for i in 200:
		sim.step()
	ok(sim.squads.all(func(s: CoreSquad) -> bool: return s.members.size() == sim.squad_size(s)), "nobody dies before the first wave")
	var many := sim.units.size()
	var mine := sim.squads_of(3)
	for n in 5:  # on and off, on and off
		sim.remove_player(3 if n == 0 else 9 + n)
		sim.add_player(10 + n, "P3")
	ok(sim.squads_of(14) == mine and sim.units.size() == many, "dropping out and coming back changes nothing")
	sim.dispose()
	var view := UnitsView.new()
	view.terrain = Terrain.new()
	view.terrain.island = CoreIsland.generate(17, 5)
	var alive := {"id": 7, "kind": 0, "squad": 0, "x": 8.5, "y": 8.5, "hp": 1.0, "flags": 0, "facing": 0.0}
	view.apply([alive])
	view.fall(7)
	ok(view.looks.has(7) and view.dying.is_empty(), "whoever is in the latest news does not fall over")
	view.apply([])
	view.fall(7)
	ok(view.dying.size() == 1, "whoever is gone from it does")
	view.terrain.free()
	view.free()
	# Home islands are bigger than the still copy of the rules was made for.
	var c := _campaign()
	var m := MatchScreen.new()
	m.world.island = c.island()
	m._meta = {"buildings": []}
	m._sync_rules()
	var spots := range(m.world.island.level.size()).filter(func(t: int) -> bool: return m._rules.why_not_build(t, "tower") == "")
	ok(spots.any(func(t: int) -> bool: return t > 400) or spots.size() > 0 and int(spots.max()) > 17 * 17, "you can build at the far end of a home island: %d" % int(spots.max()))
	for n: Node in [m.world, m.hud, m.sfx, m.session]:
		n.free()
	m.free()


func _test_villages_and_cliffs() -> void:
	var names := {}
	var folk := {}
	var joins := 0
	var steep := 0
	for n in 60:
		var c := _campaign(n * 13 + 5)
		c.home.trips = 4
		c.home.units.spear = 1
		var setup := c.trip_setup("normal")
		if setup.trip.kind != "trip":
			continue
		if setup.trip.island == "village":
			names[setup.trip.title] = true
			folk[setup.villagers] = true
			ok(not "%" in str(setup.trip.story), "the story names them")
		elif setup.trip.get("joins", false):
			joins += 1
			var had: int = c.home.squads.size()
			c.finish(setup.trip, {"won": true})
			ok(c.home.squads.size() == had + 1 or had >= int(c.book.most_squads), "someone from there joins you")
		if setup.get("cliffs", false):
			var isle := CoreIsland.generate(17, int(setup.seed), true, true)
			ok(isle.landings.size() >= 7, "still room to land")
			for t in isle.level.size():
				if isle.level[t] >= 2 and isle._lowest_neighbour(t) == 0:
					steep += 1
					break
	ok(names.size() > 4 and folk.size() > 1, "villages have names and different people: %s %s" % [names.keys(), folk.keys()])
	ok(joins > 2 and steep > 5, "other places send someone now and then (%d), and some hills drop into the sea (%d)" % [joins, steep])
	# A strip of beach: sea at one side of the corner, a hill on the other.
	var strip := CoreIsland.new()
	strip.size = 6
	strip.level.resize(36)
	strip.ramp.resize(36)
	strip.ramp.fill(-1)
	for t: int in [13, 14, 21, 22]:
		strip.level[t] = 1
	strip.level[15] = 2
	var nav := CoreNav.new(strip)
	ok(nav.is_near(14, 21) and nav.is_near(21, 14) and not nav.is_near(14, 15), "along the beach past the corner of a hill, both ways, and never up a cliff")
	strip.level[15] = 0
	ok(not CoreNav.new(strip).is_near(14, 21), "but not across open water")


func _test_ship() -> void:
	var c := _campaign()
	ok(c.boat_size() == 2 and c.perks().ship.is_empty(), "a rowboat at first")
	c.finish(c.trip_setup("boat:1").trip, {"won": true})
	ok(c.has_ship() and c.boat_size() == 3 and c.boat_squads().size() == 3 and c.home.ship.name != "" and c.home.trips == 0, "a ship, a name, and three squads aboard")
	c.name_ship("  Laser Duck  ")
	var again := CoreCampaign.new(GameData.all())
	ok(again.from_dict(JSON.parse_string(JSON.stringify(c.to_dict()))) and again.home.ship.name == "Laser Duck" and again.boat_squads().size() == 3, "all of it is saved")
	var sim := CoreSim.new(GameData.all(), 5, c.trip_setup("normal"))
	sim.add_player(0, "Ann", -1, c.perks())
	sim.add_player(1, "Ben")
	ok(sim.players[0].ship == "sailing" and sim.squads_of(0).is_empty() and sim.squads_of(1).size() == 2, "she sails round first; a friend without a ship is ashore")
	ok(sim.apply(0, {"c": "recruit"}) != "" and sim.apply(1, {"c": "land", "tile": 5}) != "", "nothing to do before landing")
	var middle := sim.island.level.size() / 2
	ok(sim.apply(0, {"c": "land", "tile": middle}) != "", "only on a beach")
	var spot: int = sim.island.landings.filter(func(l: Array) -> bool: return sim.why_not_build(l[0], "landed_ship") == "")[0][0]
	ok(sim.apply(0, {"c": "land", "tile": spot}) == "" and sim.players[0].ship == "landing" and not sim.buildings.has(spot), "she turns for the beach")
	for i in 45:
		sim.step()
	ok(sim.buildings[spot].kind == "landed_ship" and sim.squads_of(0).size() == 3, "glides in, and three squads come ashore")
	ok(sim.squads_of(0).all(func(s: CoreSquad) -> bool: return sim._far(s.tile, spot) <= 5) and sim.apply(0, {"c": "land", "tile": spot}) != "" and sim.apply(0, {"c": "sell", "tile": spot}) != "", "right beside her, once, and she is not for sale")
	var foe := sim._add_unit("raider", sim.island.center_x(spot) + 1.0, sim.island.center_y(spot))
	foe.max_hp = 999.0
	foe.hp = 999.0
	sim._rebuild_buckets()
	for i in 80:
		sim._step_buildings()
		sim._step_hits()
	ok(foe.hp < 999.0, "she shoots")
	foe.dead = true
	sim.buildings[spot].hp *= 0.5
	ok(sim.apply(1, {"c": "cast_off"}) != "" and sim.apply(0, {"c": "cast_off"}) == "" and not sim.buildings.has(spot) and sim.squads_of(0).size() == 3, "she sets sail again and leaves her squads ashore")
	ok(sim.apply(0, {"c": "recruit"}) != "land your ship first", "who can still hire")
	var hull: float = sim.players[0].hull
	for i in 40:
		sim.step()
	ok(sim.players[0].hull > hull and hull < 0.51, "she mends at sea")
	var other: int = sim.island.landings.filter(func(l: Array) -> bool: return l[0] != spot and sim.why_not_build(l[0], "landed_ship") == "")[0][0]
	sim.apply(0, {"c": "land", "tile": other})
	for i in 45:
		sim.step()
	ok(sim.buildings.has(other) and sim.buildings[other].hp < sim.buildings[other].max_hp * 0.7 and sim.squads_of(0).size() == 4, "and lands on another beach, without bringing new squads: only the one just hired")
	sim.remove_player(0)
	sim.add_player(8, "Ann", -1, c.perks())
	ok(sim.players[8].ship == "landed" and sim.apply(8, {"c": "cast_off"}) == "", "still hers after a hiccup")
	sim.apply(8, {"c": "land", "tile": spot})
	for i in 45:
		sim.step()
	sim.add_player(0, "Dan", -1, c.perks())
	sim.apply(0, {"c": "land", "tile": other})
	for i in 45:
		sim.step()
	sim._hurt_building(sim.buildings[spot], 9999.0)
	ok(sim.houses_lost == 0 and not sim.buildings.has(spot), "losing her loses no house")
	sim.add_player(2, "Cat", -1, c.perks())
	sim._start_wave()
	for i in 400:
		sim.step()
	ok(sim.players[2].ship == "sailing" and sim.squads_of(2).is_empty(), "whoever has not chosen sails on through the fight")
	var beach: int = sim.island.landings.filter(func(l: Array) -> bool: return sim.why_not_build(l[0], "landed_ship") == "")[0][0]
	ok(sim.apply(2, {"c": "land", "tile": beach}) == "", "she may land in the middle of it")
	for i in 45:
		sim.step()
	ok(sim.buildings[beach].kind == "landed_ship" and not sim.squads_of(2).is_empty(), "and lands in the middle of it, where she is told")
	ok(not sim.nav.blocked.has(beach), "troops walk past a ship on the beach")
	sim.players[0].ship = "sailing"
	sim.players[0].ashore = false
	for l: Array in sim.island.landings:
		if not sim.buildings.has(l[0]):
			sim._add_building("wall", l[0])
	sim._start_wave()
	ok(sim.players[0].ship == "landed", "only with no beach left do the squads come ashore without her")
	sim.dispose()
	var home := c.attack_setup()
	sim = CoreSim.new(GameData.all(), 5, home)
	sim.add_player(0, "Ann", -1, c.perks())
	ok(sim.players[0].ship == "" and not sim.squads_of(0).is_empty(), "at home you are ashore already")
	sim.dispose()
	c.forever.keepsakes.append({"id": "ship_wheel", "season": 1})
	c.start(77)
	ok(c.has_ship() and c.boat_squads().size() == 3, "the wheel starts the next island with a ship")
	ok("ship_wheel" in c._make_offer(), "and can be kept")


func _test_bigger_ships() -> void:
	var c := _campaign()
	for n in 3:
		c.finish(c.trip_setup("boat:%d" % (n + 1)).trip, {"won": true})
		ok(c.ship_size() == n + 1 and c.boat_size() == n + 3 and c.perks().ship.size == n + 1, "ship %d is a size bigger" % (n + 1))
	# Boats can be sunk, and those of bosses can't.
	var sim := CoreSim.new(GameData.all(), 5, c.trip_setup("normal"))
	sim.add_player(0, "Ann", -1, c.perks())
	sim._start_wave()
	sim._pending_boats.clear()
	sim._launch_boat("raider", 5)
	sim._launch_boat("captain", 1)
	var boat: Dictionary = sim.boats[0]
	boat.t = 0.5
	CoreShip.hit_boat(sim, boat.id, 9999.0)
	ok(not boat in sim.boats and sim.boats.size() == 1, "a raider boat goes down")
	sim.boats[0].t = 0.5
	ok(CoreShip.boat_near(sim, 8.0, 8.0, 99.0).is_empty(), "a boss's boat does not")
	var sank := 0
	var landed := 0
	for n in 6:
		var s := CoreSim.new(GameData.all(), 60 + n, c.trip_setup("normal"))
		s.add_player(0, "Ann", -1, c.perks())
		s._start_wave()
		for i in 20 * 40:
			s.step()
			if s.phase == CoreSim.LOST:
				break
			for e: Dictionary in s.take_events():
				sank += 1 if e.e == "boat_sunk" else 0
				landed += 1 if e.e == "landed" else 0
		s.dispose()
	ok(sank > 0 and landed > 0, "a warship going round sinks some boats (%d) but not all (%d landed)" % [sank, landed])
	print("warship at sea alone: %d sunk, %d landed" % [sank, landed])
	sim.dispose()
	# The lumber camp.
	sim = CoreSim.new(GameData.all(), 9, c.trip_setup("boat:2"))
	sim.add_player(0, "Ann", -1, {})
	ok(sim.timber.spots.size() >= 5, "giant trees stand ready: %d" % sim.timber.spots.size())
	var t: int = sim.timber.spots.keys()[0]
	var way: int = sim.timber.spots[t]
	sim._start_wave()
	var under: Array = []
	for i in 4:
		under.append(sim._add_unit("raider", sim.island.center_x(t) + CoreIsland.DX[way] * (0.8 + i * 0.2), sim.island.center_y(t) + CoreIsland.DY[way] * (0.8 + i * 0.2)))
	sim.tick = 3
	for i in 2:
		CoreTimber.step(sim)
		sim.tick += 1
	ok(not sim.buildings.has(t) and sim.timber.falling.size() == 1, "TIMBER!")
	for i in 20:
		CoreTimber.step(sim)
	ok(under.all(func(u: CoreUnit) -> bool: return u.hp <= 0.0 or u.dead), "and it flattens whoever was under it")
	CoreTimber.end_wave(sim)
	ok(sim.buildings.has(t), "a new one next round")
	var mill := sim._some_house()
	for d in 4:  # walled in on every side: they chew through a wall, never at a tree
		var wall := sim.island.step_tile(mill, d)
		if wall >= 0 and sim.island.level[wall] > 0 and not sim.buildings.has(wall):
			sim._add_building("tower", wall)
	var trunk: float = sim.buildings[t].hp
	var chewer := sim._add_unit("beaver", sim.island.center_x(t) + 0.6, sim.island.center_y(t))
	sim.units = sim.units.filter(func(u: CoreUnit) -> bool: return u == chewer)
	for i in 20 * 40:
		chewer.hp = chewer.max_hp
		sim._step_foe_only()
	ok(sim.buildings[t].hp == trunk and sim._far(sim.island.tile_at(chewer.x, chewer.y), mill) <= 3, "nobody gets stuck on a giant tree")
	sim.dispose()
	# The raiders' fort.
	var fort: Dictionary = {}
	c.home.trips = 4
	c.home.units.spear = 1
	for n in 60:
		c.home.seed = n
		if c.next_island("scary") == "raider_camp":
			fort = c.trip_setup("scary")
			break
	ok(fort.get("trip", {}).get("island", "") == "raider_camp", "the raider camp turns up on scary trips")
	ok(range(60).all(func(n: int) -> bool:
		c.home.seed = n
		return c.next_island("normal") != "raider_camp"), "and only there")
	sim = CoreSim.new(GameData.all(), int(fort.seed), fort)
	sim.add_player(0, "Ann", -1, {})
	ok(sim.buildings[sim.cage].kind == "raider_fort" and sim.houses_standing() == 1, "their fort, and our camp on the beach")
	sim._start_wave()
	var hurt := false
	var beside: int = range(sim.island.level.size()).filter(func(q: int) -> bool: return sim.can_stand(q) and sim._far(q, sim.cage) == 1)[0]
	for sq in sim.squads:
		sq.tile = beside
	for u in sim.units:
		if u.home:
			u.x = sim.island.center_x(sim.cage) + 1.0
			u.y = sim.island.center_y(sim.cage)
		else:
			u.dead = true
	for i in 200:
		sim.step()
		hurt = hurt or sim.units.any(func(u: CoreUnit) -> bool: return u.home and u.hp < u.max_hp)
	ok(hurt and sim.captive == "" and sim.buildings[sim.cage].kind == "captured_fort", "it shoots until it is taken, and then it is ours")
	sim.dispose()


func _test_new_squads() -> void:
	var kinds := {}
	for n in 30:
		var c := _campaign(n * 31 + 3)
		var trip := {"kind": "trip", "island": "village", "danger": "normal"}
		var said := c.finish(trip, {"won": true})
		if n == 0:
			ok(said.any(func(l: Dictionary) -> bool: return str(l.text).begins_with("You learned to lead spearmen")), "the first time, you learn")
		said = c.finish(trip, {"won": true})
		var line: Array = said.filter(func(l: Dictionary) -> bool: return str(l.text).begins_with("A new squad!"))
		ok(line.size() == 1 and not said.any(func(l: Dictionary) -> bool: return "learned" in str(l.text)), "after that, a new squad joins")
		kinds[line[0].icon] = true
	ok(kinds.size() == 3, "of any kind: %s" % [kinds.keys()])


func _siege_sim(perks := {}) -> CoreSim:
	var c := _campaign()
	var setup := c.trip_setup("siege:1")
	var sim := CoreSim.new(GameData.all(), int(setup.seed), setup)
	sim.add_player(0, "Ann", -1, perks if not perks.is_empty() else c.perks())
	sim._start_wave()
	sim._pending_boats = [{"kind": "raider", "count": 1, "delay": 9999.0, "tough": 1.0}]
	return sim


func _test_siege() -> void:
	var c := _campaign()
	c.home.trips = 2
	ok(not c.shop().has("siege_workshop") and not c.perks().siege and c.set_crew(1, true) != "", "no engineer yet")
	c.home.gold = 90
	var tower := _home_build(c, "tower")
	ok(tower >= 0 and c.upgrades_at(tower).all(func(u: Dictionary) -> bool: return u.kind != "trebuchet"), "and trebuchets stay a secret")
	c.finish(c.trip_setup("siege:1").trip, {"won": true})
	ok(c.knows_siege() and c.perks().siege and c.home.trips == 2 and int(c.shop().get("siege_workshop", 9)) == 0, "she comes home with you")
	c.home.gold += 20
	c.improve(tower, "tower+")
	c.home.gold = 90
	ok(c.upgrades_at(tower).any(func(u: Dictionary) -> bool: return u.kind == "trebuchet"), "now towers at home can grow into trebuchets")
	var shop := _home_build(c, "siege_workshop")
	ok(shop >= 0 and c.has_workshop() and not c.shop().has("siege_workshop"), "one workshop is enough")
	var sid := int(c.boat_squads()[0].sid)
	ok(c.set_crew(sid, true) == "" and c.perks().squads.filter(func(s: Dictionary) -> bool: return s.get("crew", false)).size() == 1, "one squad brings catapults")
	var again := CoreCampaign.new(GameData.all())
	ok(again.from_dict(JSON.parse_string(JSON.stringify(c.to_dict()))) and again.has_workshop() and again.knows_siege() and again.is_crew(again.squad(sid)), "all of it is saved")
	var old: Dictionary = JSON.parse_string(JSON.stringify(c.to_dict()))
	old.home.quest.erase("siege")
	ok(again.from_dict(old) and not again.has_workshop() and not again.knows_siege() and not again.is_crew(again.squad(sid)), "nobody gets a workshop without the quest")
	ok("siege_plans" in c._make_offer(), "the plans can be kept forever")
	c.forever.keepsakes.append({"id": "siege_plans", "season": 1})
	c.start(91)
	ok(c.knows_siege() and c.shop().has("siege_workshop"), "and the next island starts with her")
	# In battle.
	c.home.buildings.append({"kind": "siege_workshop", "tile": -5})
	var mine: Dictionary = c.boat_squads()[0]
	mine.crew = true
	var sim := CoreSim.new(GameData.all(), 3, c.trip_setup("normal"))
	sim.add_player(0, "Ann", -1, c.perks())
	var s: CoreSquad = sim.squads_of(0).filter(func(q: CoreSquad) -> bool: return q.sid == int(mine.sid))[0]
	ok(s.kind == "catapult" and s.members.size() == 2 and s.leader == mine.name and sim.meta().siege, "the crew arrives with two catapults")
	ok(sim._fair_perks({"picks": ["catapult", "dragon"]}).picks == GameData.all().rules.start_squads, "nobody can hire catapults or dragons")
	var plain := CoreSim.new(GameData.all(), 3)
	plain.add_player(0, "Ben")
	var spot := _free_spot(plain)
	plain.players[0].supplies = 99
	ok(plain.apply(0, {"c": "build", "kind": "tower", "tile": spot}) == "" and _rise(plain, spot, "trebuchet") != "" and not plain.meta().siege, "no trebuchets without her")
	plain.add_player(1, "Ann")
	plain.players[1].perks.siege = true
	ok(plain.apply(0, {"c": "upgrade", "tile": spot, "kind": "trebuchet"}) == "", "one friend who knows her is enough for everyone")
	for q in plain.squads:
		q.tile = q.tile
	plain._start_wave()
	plain._pending_boats = [{"kind": "raider", "count": 1, "delay": 9999.0, "tough": 1.0}]
	var x := plain.island.center_x(spot)
	var y := plain.island.center_y(spot)
	plain.units.clear()
	var close := plain._add_unit("brute", x + 0.6, y)
	plain._rebuild_buckets()
	ok(plain._crowd(x, y, 6.0, 1.5, 0.7, []) == null, "it can't hit what stands at its feet")
	var lone := plain._add_unit("raider", x - 3.0, y)
	var many: Array = []
	for i in 5:
		many.append(plain._add_unit("raider", x + 3.0 + i * 0.08, y))
	ok(plain._crowd(x, y, 6.0, 1.5, 0.7, []) in many, "it throws at the crowd")
	close.dead = true
	lone.dead = true
	plain._sweep_dead()
	for i in 220:
		plain._step_buildings()
		plain._step_hits()
	ok(many.all(func(u: CoreUnit) -> bool: return u.hp <= 0.0), "and one or two boulders flatten it")
	# Barrels and rams.
	sim.dispose()
	sim = _siege_sim()
	ok(sim.buildings.values().any(func(b: CoreBuilding) -> bool: return b.kind == "trebuchet") and sim.houses_standing() == 1 and sim.knows_siege(), "a trebuchet stands ready by her workshop")
	sim.units.clear()
	for q in sim.squads:
		q.members.clear()
	var middle := sim._some_house()
	var beach: Array = sim.island.landings[0]
	var keg := sim._add_unit("sapper", sim.island.center_x(beach[0]), sim.island.center_y(beach[0]))
	var pal := sim._add_unit("raider", keg.x + 0.3, keg.y)
	var hp := pal.hp
	sim._hurt(keg, 999.0)
	sim._sweep_dead()
	ok(pal.hp < hp or pal.dead, "beat him early and the barrel goes off among his friends")
	var before: float = sim.buildings.values().reduce(func(sum: float, b: CoreBuilding) -> float: return sum + b.hp, 0.0)
	sim.units.clear()
	sim._add_unit("sapper", sim.island.center_x(beach[0]), sim.island.center_y(beach[0]))
	for i in 1200:
		sim._step_foe_only()
	ok(sim.units.is_empty() and sim.buildings.values().reduce(func(sum: float, b: CoreBuilding) -> float: return sum + b.hp, 0.0) < before - 100.0, "left alone, he blows a hole in something")
	sim.dispose()
	plain.dispose()


func _free_spot(sim: CoreSim) -> int:
	for t in range(sim.island.level.size() / 2, sim.island.level.size()):
		if sim.why_not_build(t) == "" and absf(t % sim.island.size - sim.island.size / 2.0) < 2.0:
			return t
	return -1


func _test_siege_ship() -> void:
	var sim := _siege_sim()
	ok(sim._boss_of(5) == "The Great Ram" and sim._boss_of(10) == "The Catapult Ship", "both bosses are announced")
	sim._call_ship("siege_ship", 1.0)
	var ship := sim.units[-1]
	var seen := {}
	var dry := true
	var marks: Array = []
	for i in 2400:
		for q in sim.squads:
			for m in q.members:
				m.hp = m.max_hp
		for b: CoreBuilding in sim.buildings.values():
			b.hp = b.max_hp
		sim.step()
		dry = dry and sim.island.level[sim.island.tile_at(ship.x, ship.y)] == 0
		seen[int(fposmod(ship.course, TAU) / TAU * 8)] = true
		for e: Dictionary in sim.take_events():
			seen[e.e] = true
			if e.e == "aim":
				marks.append(e)
	ok(dry and range(8).all(func(n: int) -> bool: return seen.has(n)), "it sails all the way round and never runs aground")
	ok(marks.size() > 10 and marks.all(func(e: Dictionary) -> bool: return e.wait > 2.0) and seen.has("boat"), "it warns before every boulder, and sends boats")
	ship.hp = 1.0
	ship.hurt_room = 99.0
	sim._hurt(ship, 50.0)
	sim._sweep_dead()
	ok(not ship in sim.units, "and it can be sunk")
	# Archers on the beach reach it.
	sim._call_ship("siege_ship", 1.0)
	ship = sim.units[-1]
	var reached := 0
	for l: Array in sim.island.landings:
		for i in 64:
			var at := sim._at_sea(TAU * i / 64.0)
			if Vector2(sim.island.center_x(l[0]), sim.island.center_y(l[0])).distance_to(Vector2(at[0], at[1])) < float(sim.unit_specs.archer.range):
				reached += 1
				break
	ok(reached == sim.island.landings.size(), "archers on any beach can reach it when it passes")
	sim.dispose()


func _quest(stage: int) -> CoreSim:
	var c := _campaign()
	var setup := c.trip_setup("dragon:%d" % stage)
	var sim := CoreSim.new(GameData.all(), int(setup.seed), setup)
	sim.add_player(0, "Ann", -1, c.perks())
	sim._start_wave()
	sim._pending_boats = [{"kind": "hunter", "count": 1, "delay": 9999.0, "tough": 1.0}]
	return sim


func _test_nets_and_eggs() -> void:
	var sim := _quest(2)
	var s := sim.squads_of(0)[0]
	var other := sim.squads_of(0)[1]
	for m in other.members:
		m.x = 1.0 if s.members[0].x > 8.0 else 16.0
	other.tile = -1 if false else sim.island.tile_at(sim.island.center_x(sim.island.landings[0][0]), sim.island.center_y(sim.island.landings[0][0]))
	var hunter := sim._add_unit("netter", s.members[0].x + 1.5, s.members[0].y)
	hunter.call_wait = 99.0
	sim._throw_net(hunter)
	ok(s.netted > 0.0 and other.netted <= 0.0, "a squad is netted")
	hunter.dead = true
	var was := Vector2(s.members[0].x, s.members[0].y)
	s.tile = other.tile
	for i in 10:
		sim._rebuild_buckets()
		sim._step_soldier(s.members[0])
	ok(Vector2(s.members[0].x, s.members[0].y) == was, "and stuck")
	other.members[0].x = s.members[0].x + 0.4
	other.members[0].y = s.members[0].y
	sim._step_nets()
	ok(s.netted == 0.0, "a friend cuts them loose")
	# Eggs
	var nest: CoreBuilding = sim.buildings.values()[0]
	var full := nest.hp
	var thief := sim._add_unit("thief", sim.island.center_x(nest.tile), sim.island.center_y(nest.tile))
	sim._bite(thief, nest)
	ok(nest.hp == full * 0.75 and thief.loot == [nest.tile], "a thief takes one egg")
	thief.hp = 0.1
	sim._hurt(thief, 5.0)
	sim._sweep_dead()
	ok(nest.hp == full, "beat him and it rolls back")
	thief = sim._add_unit("thief", sim.island.center_x(nest.tile), sim.island.center_y(nest.tile))
	sim._bite(thief, nest)
	thief.x = sim.island.center_x(sim.island.landings[2][0])
	thief.y = sim.island.center_y(sim.island.landings[2][0])
	sim._run_with_egg(thief)
	sim._sweep_dead()
	ok(sim.eggs_lost == 1 and nest.hp == full * 0.75 and not sim.units.has(thief), "at the boats it is gone")
	sim.players[0].supplies = 99
	ok(sim.apply(0, {"c": "repair", "tile": nest.tile}) != "" and sim.apply(0, {"c": "sell", "tile": nest.tile}) != "", "nobody can buy an egg back")
	for b: CoreBuilding in sim.buildings.values():
		b.hp = 0.0
	sim.step()
	ok(sim.phase == CoreSim.LOST, "no eggs left: lost")
	sim.dispose()


func _test_mother() -> void:
	var sim := _quest(3)
	ok(sim._boss_of(12) == "The mother dragon", "everyone is warned about her")
	var plain: Dictionary = GameData.all().units.hunter
	ok(sim.unit_specs.hunter.hp > plain.hp and sim.unit_specs.hunter.damage > plain.damage and sim.unit_specs.guard == GameData.all().units.guard, "hunters are fierce here, and only here")
	sim._call_mother({"burns": 1}, 1.0)
	var u := sim._mother
	for i in 900:
		for s in sim.squads:
			for m in s.members:
				m.hp = m.max_hp
		sim.step()
		if sim._mother == null:
			break
		sim._hurt(u, 500.0)
	ok(sim._mother == null and u.hp == u.max_hp, "she flies over, burns, and leaves. Nobody can hurt her yet")
	sim.take_events()
	sim._call_mother({"burns": -1}, 0.4)
	u = sim._mother
	var seen := {}
	var warned := 0.0
	for i in 3000:
		for s in sim.squads:
			for m in s.members:
				m.hp = m.max_hp
		sim.step()
		seen[u.mode] = true
		for e: Dictionary in sim.take_events():
			seen[e.e] = true
			if e.e == "glow":
				warned = maxf(warned, float(e.wait))
		if u.down:
			break
	ok(seen.has("dive") and seen.has("burn") and seen.has("glow") and warned >= 2.5 and u.down, "ground glows, she burns it, then she rests: %s" % [seen.keys()])
	u.wait = 9.0
	var before := u.hp
	for i in 120:
		sim.step()
	ok(u.hp < before, "on the ground anyone can reach her, and they charge by themselves (%d to %d)" % [before, u.hp])
	var guard := sim.squads_of(0)[0].members[0] if not sim.squads_of(0)[0].members.is_empty() else null
	if guard != null:
		sim.players[0].perks.cloaks = true
		ok(sim._fireproof(guard) < 0.5, "cloaks keep the fire off")
	for i in 1500:
		sim._rebuild_buckets()
		u.hurt_room = 9999.0
		sim._hurt(u, 400.0)
		if u.home:
			break
	ok(u.home and not u.dead and sim.units.has(u), "she is never killed")
	sim._pending_boats.clear()
	sim.wave = 12
	sim.units = sim.units.filter(func(o: CoreUnit) -> bool: return o.home)
	for i in 200:
		sim.step()
	ok(sim.phase == CoreSim.WON and u.down, "she settles by her nest, and the battle is won")
	CoreCodec.pack(sim)
	sim.dispose()


func _test_lasting_squads() -> void:
	var c := _campaign()
	ok(c.home.squads.size() == 3 and c.boat_squads().size() == 2 and c.boat_squads()[0].kind != c.boat_squads()[1].kind, "three squads, two on the boat, not alike")
	var names: Array = c.home.squads.map(func(s: Dictionary) -> String: return s.name)
	ok(names[0] != names[1] and names[1] != names[2] and names[0] != names[2], "each has a leader: %s" % [names])
	var spare: int = c.home.squads.filter(func(s: Dictionary) -> bool: return not s.aboard)[0].sid
	ok(c.swap_squad(spare) == "" and c.squad(spare).aboard and c.boat_squads().size() == 2, "swap someone in")
	ok(c.swap_squad(spare) == "" and c.boat_squads().size() == 1 and c.swap_squad(999) != "", "and out")
	c.fill_boat()
	var setup := c.trip_setup("normal")
	var sim := CoreSim.new(GameData.all(), 3, setup)
	sim.add_player(0, "Ann", -1, c.perks())
	var mine := sim.squads_of(0)
	ok(mine.size() == 2 and mine.all(func(s: CoreSquad) -> bool: return s.leader in names and s.sid > 0), "they come along by name")
	var first: CoreSquad = mine[0]
	for i in 20:
		sim._did_well(first, 1)
	ok(first.level == 2, "names take longer to level: %d" % first.level)
	first.members.clear()
	sim.units = sim.units.filter(func(u: CoreUnit) -> bool: return u.squad != first)
	sim.step()
	sim._add_member(first, 5.0, 5.0)
	var fought: Array = sim.meta().squads.filter(func(s: Dictionary) -> bool: return s.sid > 0 and s.owner == 0)
	c.finish(setup.trip, {"won": true, "squads": JSON.parse_string(JSON.stringify(fought))})
	var hurt := c.squad(first.sid)
	ok(hurt.level == 2 and hurt.deeds == 20, "levels last")
	ok(hurt.rest == 2 and not hurt.aboard and c.swap_squad(first.sid) != "", "beaten, even if brought back: a rest")
	ok(c.boat_squads().size() == 2, "someone else takes the place")
	c.finish(c.trip_setup("normal").trip, {"won": true})
	ok(c.squad(first.sid).rest == 1, "one trip later")
	c.home.buildings.append({"kind": "healer", "tile": _home_spot(c, "healer")})
	c.finish(c.trip_setup("normal").trip, {"won": true, "squads": [{"sid": spare, "level": 1, "beaten": true}, "junk", {"sid": 77}]})
	ok(c.squad(first.sid).rest == 0 and c.squad(spare).rest == 1, "a healer makes it quicker")
	# A bigger boat, and many friends: only two squads each. The others wait on the boat, and come ashore for nothing.
	var full := c.perks()
	full.squads = c.home.squads.map(func(s: Dictionary) -> Dictionary: return s.duplicate())
	for p in range(1, 5):
		sim.add_player(p, "P%d" % p, -1, full)
	ok(sim.squads_of(4).size() == 2 and sim.players[4].reserve.size() == full.squads.size() - 2, "the rest wait on the boat")
	for p in range(1, 4):
		sim.remove_player(p)
	var purse: int = sim.players[4].supplies
	ok(sim.apply(4, {"c": "recruit"}) == "" and sim.squads_of(4).size() == 3 and sim.players[4].supplies == purse and sim.squads_of(4)[2].leader != "", "room again: it comes ashore for nothing")
	sim.dispose()
	c.home.gold = 100
	while c.home.squads.size() < 8:
		ok(c.hire("guard") == "", "hire")
	ok(c.hire("guard") != "" and c.hire("mage") != "" and c.home.squads.size() == 8, "there is an end to it")
	var again := CoreCampaign.new(GameData.all())
	ok(again.from_dict(JSON.parse_string(JSON.stringify(c.to_dict()))) and JSON.stringify(again.home.squads) == JSON.stringify(c.home.squads), "squads are saved")
	var old: Dictionary = c.to_dict().duplicate(true)
	old.home.erase("squads")
	old.home.picks = ["spear", "archer"]
	ok(again.from_dict(old) and again.home.squads.size() == 3 and again.boat_squads().map(func(s: Dictionary) -> String: return s.kind) == ["spear", "archer"], "a home from before gets names: %s" % [again.home.squads])
	sim = c.home_sim()
	var berth := c.muster(sim)
	ok(not berth.is_empty() and sim.squads.size() == 8, "everyone is on the island")
	sim.dispose()


## Only walls shut a corner. Any other building beside a cliff or another building leaves a gap (2026-12-24).
func _test_corner_steps() -> void:
	var isle := CoreIsland.new()
	isle.size = 9
	for t in 81:
		isle.level.append(1 if t % 9 > 0 and t % 9 < 8 and t / 9 > 0 and t / 9 < 8 else 0)
		isle.ramp.append(-1)
	for t: int in [30, 31, 32]:  # a cliff along the top of row 4
		isle.level[t] = 2
	isle._find_landings()
	var sim := CoreSim.new(GameData.all(), 3, {"island": isle, "buildings": [{"kind": "house", "tile": 10}]})
	sim.add_player(0, "Ann")
	# 33 is right of the cliff and 41 is below it, to the left: they touch at a corner of the cliff (32) with 42 on the other side.
	ok(sim.nav.field_to("a", [41], true)[33] in [41, 42], "round the foot of a cliff")
	sim._add_building("tower", 42)
	sim._buildings_changed()
	ok(sim.nav.field_to("a", [41], true)[33] == 41 and sim.nav.field_to("b", [41], false)[33] == 41, "a tower against a cliff leaves a gap for everyone")
	sim.buildings.erase(42)
	sim._add_building("wall", 42)
	sim._buildings_changed()
	ok(sim.nav.field_to("a", [41], true)[33] == 41 and sim.nav.field_to("b", [41], false)[33] != 41, "a wall holds raiders, not friends")
	sim.buildings.erase(42)
	sim._add_building("tower", 42)
	sim._buildings_changed()
	var u := sim._add_unit("raider", 6.5, 3.5)
	var ticks := 0
	while sim.island.tile_at(u.x, u.y) != 41 and ticks < 200:
		sim._follow(u, sim.nav.field_to("b", [41], false))
		ticks += 1
	ok(ticks < 200, "and he really gets through: %d ticks" % ticks)
	sim.dispose()


func _test_home_keeps() -> void:
	var c := _campaign()
	c.home.gold = 500
	var spot := _home_build(c, "tower")
	var paid: int = c.home.gold
	ok(c.improve(spot, "tower+") == "" and c.upgrades_at(spot).map(func(u: Dictionary) -> String: return u.kind) == ["arrow_tower", "mage_tower"] and c.improve(spot, "arrow_tower") == "" and c.at(spot).kind == "arrow_tower" and c.home.gold < paid, "towers get better at home")
	ok(c.improve(spot, "star_tower") != "" and c.improve(9999, "wall") != "", "only what comes next")
	c.home.hearts = 1
	for step: String in ["arrow_tower+", "crossbow_tower", "crossbow_tower+"]:
		ok(c.improve(spot, step) == "", "%s at home" % step)
	ok(c.improve(spot, "crossbow_castle") == "" and c.home.hearts == 0 and c.worth_at(spot).hearts == 1, "a Star Heart makes one legendary, and comes back")
	var hall := int(c.home.buildings[0].tile)
	var free := _home_spot(c, "tower")
	var before: int = c.home.buildings.size()
	var built := [{"kind": "crystal_tower", "tile": free, "by": "Helen", "color": 3}, {"kind": "house", "tile": free + 1, "by": "x"}, {"kind": "tower", "tile": spot}, {"kind": "tower", "tile": -4}, {"kind": "keep3", "tile": hall}, "junk"]
	c.finish(c.attack_setup().trip, {"won": false, "mine": true, "built": built})
	ok(c.home.buildings.size() == before + 1 and c.at(free).by == "Helen" and c.at(spot).kind == "crossbow_castle" and c.level_of("keep") == 1, "what friends build stays, win or lose, and nothing gets worse")
	ok(c.worth_at(free).gold == 1, "gifts are not for selling")
	var again := CoreCampaign.new(GameData.all())
	ok(again.from_dict(JSON.parse_string(JSON.stringify(c.to_dict()))) and again.at(free).get("by") == "Helen" and again.home.buildings.size() == c.home.buildings.size(), "and is saved")
	c.finish(c.attack_setup().trip, {"won": true, "mine": false, "built": built})
	ok(c.home.buildings.size() == before + 1, "helping a friend brings none of it to my island")
	var sim := c.home_sim()
	var slope := -1
	for t in sim.island.level.size():
		if slope < 0 and c.why_not_slope(sim, t) == "":
			slope = t
	var many: int = c.home.slopes.size()
	ok(slope >= 0 and c.build(sim, "slope", slope) == "" and c.home.slopes.size() == many + 1 and c.island().ramp[slope] >= 0, "a slope of my own")
	sim.dispose()
	ok(again.from_dict(JSON.parse_string(JSON.stringify(c.to_dict()))) and again.island().ramp == c.island().ramp, "slopes are saved")


func _test_campaign_battles() -> void:
	var c := _campaign()
	c.home.gold = 500
	c.home.quest.farm = 1
	_home_build(c, "mine1")
	_home_build(c, "farm1")
	_home_build(c, "tower")
	var setup := c.trip_setup("normal")
	var sim := CoreSim.new(GameData.all(), int(setup.seed), setup)
	ok(sim.waves.size() == 10 and sim.squads.size() == 1 and sim.squads[0].villagers and sim.squads[0].kind == "spear", "spearmen wait at the village")
	sim.add_player(0, "Ann", -1, c.perks())
	ok(sim.players[0].supplies == 15 and sim.squads_of(0).size() == 2 and sim.squads_of(0)[0].members.size() == 6, "home helps out here")
	ok(sim.squads[0].owner == -1, "villagers stay villagers")
	ok(sim.apply(0, {"c": "move", "squad": sim.squads[0].id, "tile": sim._free_tile_near(sim.squads[0].tile)}) == "", "but anyone may lead them")
	sim.add_player(1, "Cheat", -1, {"picks": ["dragon", "raider"], "supplies": 9999, "soldiers": 99, "squads": [{"sid": -4, "name": "A very long name indeed", "kind": "archer", "level": 900, "deeds": NAN}, {"kind": "dragon"}, 7]})
	ok(sim.players[1].supplies == 32 and sim.players[1].perks.picks == ["guard", "archer"] and sim.squads_of(1)[0].members.size() == 9 and sim.squads_of(1).size() == 2 and sim.squads_of(1)[0].level == sim.rules.rank_deeds.size() + 1 and sim.squads_of(1)[0].leader.length() <= 14, "nobody brings more than there is")
	sim.phase = CoreSim.WON
	ok(sim.apply(0, {"c": "vote", "for": "stay"}) != "", "expeditions end by sailing home")
	sim.dispose()
	setup.supplies = 6
	sim = CoreSim.new(GameData.all(), 3, setup)
	sim.add_player(0, "Ann", -1, c.perks())
	ok(sim.players[0].supplies == 21, "a generous island")
	sim.dispose()
	setup = c.attack_setup()
	sim = CoreSim.new(GameData.all(), int(setup.seed), setup)
	sim.add_player(0, "Ann", -1, c.perks())
	ok(sim.buildings.size() == 4 and sim.houses_standing() == 1 and sim.waves.size() == 8, "the whole home island is there")
	ok(sim.apply(0, {"c": "claim", "tile": int(c.home.buildings[0].tile)}) != "" and sim.apply(0, {"c": "sell", "tile": int(c.home.buildings[1].tile)}) != "", "home is not for sale")
	sim._start_wave()
	sim._hurt_building(sim.buildings[int(c.home.buildings[0].tile)], 9999.0)
	sim.step()
	ok(sim.phase == CoreSim.LOST and c.home.buildings.size() == 4 and c.level_of("keep") == 1, "losing the hall ends the fight, not the island")
	sim.dispose()
	sim = _sim(3)
	sim.add_player(4, "Ed", -1, c.perks())
	ok(sim.players[4].supplies == 12 and sim.squads_of(4)[0].members.size() == 5, "quickplay is the same for everyone")
	sim.dispose()


func _test_saves() -> void:
	var c := _campaign(77)
	c.home.gold = 300
	_home_build(c, "mine1")
	_home_build(c, "cottage")
	c.finish(c.trip_setup("scary").trip, {"won": true})
	c.forever.keepsakes.append({"id": "from_the_future", "season": 3})
	var text := JSON.stringify(c.to_dict())
	var d := CoreCampaign.new(GameData.all())
	ok(d.from_dict(JSON.parse_string(text)) and JSON.stringify(d.to_dict()) == text, "a save comes back exactly the same")
	for junk: Variant in [{}, {"home": 5, "forever": {}}, {"home": {"seed": 3}, "forever": {"keepsakes": []}}, {"home": {"seed": "x", "buildings": [], "units": {}}, "forever": {"keepsakes": []}},
			{"home": {"seed": 3, "buildings": [{"kind": "mine1", "tile": 40}], "units": {}}, "forever": {"keepsakes": []}}]:
		ok(not d.from_dict(junk) and JSON.stringify(d.to_dict()) == text, "a bad save changes nothing")
	var odd: Dictionary = JSON.parse_string(text)
	odd.home.buildings.append_array([{"kind": "castle_in_the_sky", "tile": 50}, {"kind": "mine3", "tile": 51}, {"kind": "tower", "tile": 99999}, 7, {"kind": "stronghold", "tile": 60}])
	odd.home.gold = -50
	ok(d.from_dict(odd) and d.home.buildings.size() == c.home.buildings.size() and d.home.gold == 0, "odd parts are dropped, the rest is kept")


## The core must stay free of engine features, so it can move to another engine.
func _test_core_is_portable() -> void:
	var banned := RegEx.create_from_string(
		"\\b(Node\\w*|Vector[234]\\w*|Transform\\w*|Color|Input|OS|Time|Engine|FileAccess|ResourceLoader|load|preload|randi\\w*|randf\\w*|get_tree|await|signal|print)\\b\\s*[\\(\\.:]")
	for f in DirAccess.get_files_at("res://core"):
		if f.ends_with(".gd"):
			var line_number := 0
			for line in FileAccess.get_file_as_string("res://core/" + f).split("\n"):
				line_number += 1
				var hit := banned.search(line.split("#")[0])
				ok(hit == null, "core/%s:%d uses the engine: %s" % [f, line_number, line.strip_edges()])
