extends SceneTree
## Plays a real match on screen and saves pictures. Run: tools/check.sh shots
## A person or an AI can then look at build/shots/*.png.

func _init() -> void:
	_run.call_deferred()


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _save(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://build/shots")
	root.get_texture().get_image().save_png("res://build/shots/%s.png" % shot_name)
	print("saved ", shot_name)


func _run() -> void:
	seed(11)
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _wait(1.5)
	await _save("1-menu")
	var m: MatchScreen = main._start()
	m.session.play_alone("Ann", 7)
	await _wait(1.5)
	await _save("2-ready")
	var home: int = m.session.sim.buildings.keys()[0]
	m._on_tile(home)
	await _wait(0.4)
	await _save("19-house")
	m.session.command({"c": "claim", "tile": home})
	m._close_panel()
	m.world.rig.distance = 17.0
	await _wait(1.0)
	await _save("20-flag")
	m.world.rig.distance = 27.0
	m.session.sim.players[0].supplies = 60
	m.session.sim.meta_version += 1
	await _wait(0.3)
	m._pick_tool("tower")
	await _wait(0.8)
	await _save("3-placing")
	m._pick_tool("")
	await _line_up(m)
	await _fort(m)
	await _landing(m)
	await _dragon(m)
	var bot := TestBot.new(m.session.sim, 0)
	for i in 3000:
		bot.think()
		if m.session.sim.wave == 3 and m.session.sim.units.filter(func(u: CoreUnit) -> bool: return not u.home and u.fighting).size() > 3:
			break
		m.session.speed = 4.0
		await process_frame
	m.session.speed = 1.0
	for t: int in m.session.sim.buildings.keys():
		if m.session.sim.buildings[t].spec.family == "house":
			m.session.command({"c": "sheep", "tile": m.session.sim.island.step_tile(t, 0)})
	await _wait(0.5)
	await _save("4-fight")
	var close: CoreSquad = m.session.sim.squads[0]
	m.world.rig.position = m.world.terrain.tile_top(close.tile)
	m.world.rig.distance = 13.0
	m.world.rig.yaw += 0.9
	await _wait(1.2)
	await _save("5-close")
	quit()


## One of everything, side by side, then the two kinds of panel.
func _line_up(m: MatchScreen) -> void:
	var sim := m.session.sim
	var kinds: Array = sim.building_specs.keys().filter(func(k: String) -> bool: return k != "house")
	var placed: Array[int] = []
	for t in sim.island.level.size():
		if placed.size() < kinds.size() and sim.island.level[t] == 1 and (t % 2 == 0 or t % 5 == 0) and sim.why_not_build(t) == "":
			sim._add_building(kinds[placed.size()], t)
			placed.append(t)
	await _wait(1.0)
	m.world.rig.distance = 21.0
	await _wait(1.0)
	await _save("6-buildings")
	for look: Array in [["crossbow_castle", "arrow_tower"], ["star_tower", "crystal_tower"]]:
		m.world.rig.position = (m.world.terrain.tile_top(placed[kinds.find(look[0])]) + m.world.terrain.tile_top(placed[kinds.find(look[1])])) / 2.0
		m.world.rig.distance = 13.0
		await _wait(1.2)
		await _save("9-close-" + look[0])
	m.world.rig.frame_island(sim.island.size)
	m.world.rig.distance = 24.0
	await _wait(1.0)
	m._on_tile(placed[kinds.find("tower")])
	await _wait(0.4)
	await _save("7-upgrade-panel")
	m._on_tile(placed[kinds.find("crystal_tower")])
	await _wait(0.4)
	await _save("10-secret")
	sim.players[0].hearts = 1
	sim.meta_version += 1
	await _wait(0.5)
	await _save("11-found")
	sim.players[0].hearts = 0
	m._on_tile(placed[kinds.find("forge")])
	await _wait(0.4)
	await _save("8-forge-panel")
	m._close_panel()
	for t in placed:
		sim.buildings.erase(t)
	sim._buildings_changed()
	m.world.rig.distance = 27.0
	await _wait(0.8)


## A little walled village with a gatehouse.
func _fort(m: MatchScreen) -> void:
	var sim := m.session.sim
	var made: Array[int] = []
	for y in range(3, 8):
		for x in range(6, 11):
			var t := y * sim.island.size + x
			if (y in [3, 7] or x in [6, 10]) and sim.island.level[t] > 0 and sim.can_stand(t) and sim.island.ramp[t] < 0:
				sim._add_building("crossbow_tower" if made.size() == 5 else "gatehouse" if made.size() == 1 else ("great_gatehouse" if made.size() == 8 else ("stone_wall" if made.size() % 5 > 1 else "wall")), t)
				made.append(t)
	# A ring that turns corners, one of them a gatehouse.
	for corner: Array in [[8, 5, "gatehouse"], [9, 5, "wall"], [8, 6, "stone_wall"]]:
		var c: int = corner[1] * sim.island.size + corner[0]
		if sim.can_stand(c) and sim.island.ramp[c] < 0:
			sim._add_building(corner[2], c)
			made.append(c)
	m.world.rig.position = m.world.terrain.tile_top(made[made.size() / 2])
	m.world.rig.distance = 14.0
	await _wait(1.4)
	await _save("12-walls")
	for t in made:
		sim.buildings.erase(t)
	sim._buildings_changed()
	m.world.rig.frame_island(sim.island.size)
	m.world.rig.distance = 27.0
	await _wait(0.8)


## A boat on the sand and a rock tower mid throw.
func _landing(m: MatchScreen) -> void:
	var sim := m.session.sim
	var l: Array = sim.island.landings[0]
	for spot: Array in sim.island.landings:
		if sim.can_stand(spot[0]) and sim.island.step_tile(spot[0], (spot[1] + 2) % 4) >= 0 and sim.why_not_build(sim.island.step_tile(spot[0], (spot[1] + 2) % 4)) == "":
			l = spot
	var behind := sim.island.step_tile(l[0], (l[1] + 2) % 4)
	sim._add_building("tower", behind)
	sim.phase = CoreSim.FIGHT
	sim._launch_boat("raider", 6)
	var b: Dictionary = sim.boats[0]
	var out := Vector2(CoreIsland.DX[l[1]], CoreIsland.DY[l[1]])
	b.tile = l[0]
	b.x1 = sim.island.center_x(l[0]) + out.x * 1.32
	b.y1 = sim.island.center_y(l[0]) + out.y * 1.32
	b.x0 = b.x1 + out.x * 8.0
	b.y0 = b.y1 + out.y * 8.0
	b.facing = atan2(-out.y, -out.x)
	m.world.rig.position = m.world.terrain.tile_top(l[0])
	m.world.rig.distance = 13.0
	m.world.rig.pitch = 0.5
	for i in 900:
		await process_frame
		if b.landed:
			break
	await _wait(0.8)
	await _save("13-landing")
	for i in 200:
		await process_frame
		if m.world._buildings.has(behind) and m.world._buildings[behind].act > 0.2 and m.world._buildings[behind].act < 0.5:
			break
	await _save("14-throw")
	sim.buildings.erase(behind)
	sim._buildings_changed()
	sim.units = sim.units.filter(func(u: CoreUnit) -> bool: return u.home)
	sim.boats.clear()
	sim.phase = CoreSim.PREP
	m.world.rig.pitch = 0.72
	m.world.rig.frame_island(sim.island.size)
	m.world.rig.distance = 27.0
	await _wait(1.0)


## A dragon in the air, then a FOOM.
func _dragon(m: MatchScreen) -> void:
	var sim := m.session.sim
	var spot := -1
	for t in sim.island.level.size():
		if spot < 0 and sim.island.level[t] == 1 and sim.why_not_build(t) == "" and t % 13 > 6:
			spot = t
	sim.players[0].supplies = 90
	var s := sim.squads_of(0)[1]
	await _wait(0.8)
	m._on_tile(spot)
	await _wait(0.5)
	await _save("15-nest-panel")
	sim.units = sim.units.filter(func(u: CoreUnit) -> bool: return u.squad != s)  # as if picked as the rider at home
	s.members.clear()
	s.kind = "dragon"
	sim._add_member(s, sim.island.center_x(spot), sim.island.center_y(spot))
	m._close_panel()
	m.world.rig.distance = 17.0
	await _wait(3.0)
	await _save("16-dragon")
	var land: int = sim.island.landings[2][0]
	for i in 9:
		sim._add_unit("raider", sim.island.center_x(land) + (i % 3 - 1) * 0.3, sim.island.center_y(land) + (i / 3 - 1) * 0.3)
	s.wait = 0.0
	sim.apply(0, {"c": "move", "squad": s.id, "tile": land})
	for i in 400:
		await process_frame
		if s.wait > 0.0:
			break
	await _wait(0.22)
	await _save("17-foom")
	await _wait(0.9)
	await _save("18-burning")
	sim.units = sim.units.filter(func(u: CoreUnit) -> bool: return u.home)
	sim.buildings.erase(spot)
	sim._buildings_changed()
	m.world.rig.distance = 27.0
	await _wait(0.8)
