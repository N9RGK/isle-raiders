extends SceneTree
## A real host and a real guest over the relay, with the full screen on both sides. The guest builds, upgrades, repairs, trains a
## dragon and calls a FOOM. Needs tools/play.mjs running.  ISLE_RELAY=ws://127.0.0.1:8090/v1/ws godot -s tests/online.gd

var host: MatchScreen
var guest: MatchScreen
var code := ""
var seen := {}


func _init() -> void:
	_run.call_deferred()


func _until(what: String, test: Callable, seconds := 20.0) -> void:
	var waited := 0.0
	while not test.call():
		await create_timer(0.1).timeout
		waited += 0.1
		if waited > seconds:
			printerr("FAILED: " + what)
			quit(1)
			return
	print("ok: ", what)


func _net() -> Meetpoint:
	var net := Meetpoint.new()
	root.add_child(net)
	net.open()
	return net


func _run() -> void:
	Party.one_browser = true
	var a := _net()
	var b := _net()
	await _until("both reach the relay", func() -> bool: return a.is_open() and b.is_open())
	host = MatchScreen.new()
	root.add_child(host)
	host.session.room_ready.connect(func(c: String) -> void: code = c)
	host.session.host_online(a, "Ann")
	await _until("room open", func() -> bool: return code != "" and host.session.sim != null)
	guest = MatchScreen.new()
	root.add_child(guest)
	guest.session.events.connect(func(list: Array) -> void:
		for e: Dictionary in list:
			seen[e.e] = true)
	guest.session.join_online(b, code, "Ben")
	await _until("guest sees the island", func() -> bool: return guest.world.island != null and not guest._meta.is_empty())
	var sim := host.session.sim
	var me := guest.session.my_id
	await _until("guest is in the game", func() -> bool: return sim.players.has(me))
	sim.players[me].supplies = 200
	var spot := -1
	for t in sim.island.level.size():
		if spot < 0 and sim.why_not_build(t) == "":
			spot = t
	guest.session.command({"c": "build", "kind": "tower", "tile": spot})
	await _until("tower built", func() -> bool: return not guest._building_at(spot).is_empty())
	guest._on_tile(spot)
	guest.hud.upgrade.emit(spot, "tower+")
	await _until("a sturdier tower", func() -> bool: return guest._building_at(spot).kind == "tower+")
	guest.hud.upgrade.emit(spot, "mage_tower")
	await _until("mage tower", func() -> bool: return guest._building_at(spot).kind == "mage_tower")
	sim.buildings[spot].hp = 100.0
	guest.hud.repair.emit(spot)
	await _until("repaired", func() -> bool: return seen.has("repaired"))
	var mine: int = sim.squads_of(me)[1].id
	var flyer := sim.squad_by_id(mine)  # as if they had picked a rider at home
	sim.units = sim.units.filter(func(u: CoreUnit) -> bool: return u.squad != flyer)
	flyer.members.clear()
	flyer.kind = "dragon"
	flyer.tile = -1
	sim._add_member(flyer, 6.0, 6.0)
	sim.meta_version += 1
	await _until("the guest has a dragon", func() -> bool: return guest._meta.squads.any(func(s: Dictionary) -> bool: return int(s.id) == mine and s.kind == "dragon"))
	guest._close_panel()
	guest._pick_squad(mine)
	await create_timer(1.5).timeout
	guest._on_tile(sim.island.landings[0][0])
	await _until("FOOM seen by the guest", func() -> bool: return seen.has("foom"))
	guest.session.command({"c": "next_wave"})
	await _until("a wave lands", func() -> bool: return seen.has("landed"), 30.0)
	sim.squads_of(me)[0].members.clear()
	sim.units = sim.units.filter(func(u: CoreUnit) -> bool: return u.squad == null or u.squad.members.has(u))
	sim.meta_version += 1
	await create_timer(0.5).timeout
	host.hud.reinforce.emit(sim.squads_of(me)[0].id)
	await _until("host rescues the guest's squad", func() -> bool: return sim.squads_of(me)[0].members.size() == 5)
	sim.phase = CoreSim.WON
	sim.meta_version += 1
	guest.hud.vote.emit("stay")
	await _until("one vote is not enough", func() -> bool: return int(guest._meta.stay) == 1 and sim.phase == CoreSim.WON)
	host.hud.vote.emit("stay")
	await _until("two votes keep going", func() -> bool: return guest._phase == "lull")
	guest.hud.vote.emit("sail")
	host.hud.vote.emit("sail")
	await _until("two votes sail to a new island", func() -> bool: return host.session.sim != sim and guest._phase == "prep")
	var bye := [""]
	guest.session.ended.connect(func(why: String) -> void: bye[0] = why)
	host.hud.kick.emit(me)
	await _until("a kicked guest is told so", func() -> bool: return "15 minutes" in bye[0] and not host.session.sim.players.has(me))
	guest.queue_free()
	bye[0] = ""
	var c := _net()
	await _until("they try again", func() -> bool: return c.is_open())
	var again := MatchScreen.new()
	root.add_child(again)
	again.session.ended.connect(func(why: String) -> void: bye[0] = why)
	again.session.join_online(c, code, "Sneaky Ben")
	await _until("and are kept out, even under a new name", func() -> bool: return "minutes" in bye[0] and host.session.sim.players.size() == 1)
	again.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameSession.KICKED))
	bye[0] = ""
	var d := _net()
	await _until("later", func() -> bool: return d.is_open())
	var back := MatchScreen.new()
	root.add_child(back)
	back.session.join_online(d, code, "Ben")
	await _until("back in when the time is up", func() -> bool: return host.session.sim.players.size() == 2)
	await _quests()
	await _old_server()
	await _expedition()
	print("online test passed")
	quit()


## Every new quest island, seen by a guest.
func _quests() -> void:
	var c := CoreCampaign.new(GameData.all())
	c.start(11)
	c.home["kraken"] = {"name": "Inky", "grown": 2}
	for place: String in ["giant:1", "giant:2", "fox:1", "fox:2", "fox:3", "farm:1", "mage:1", "sheep:1", "keep:1", "boat:2", "boat:3", "kraken:1", "grail:1", "grail:2", "grail:3"]:
		c.home.quest.boat = 2 if place.begins_with("boat") else 0
		c.home.ship = {"name": "Duck"} if place.begins_with("boat") else {}
		var a := _net()
		var b := _net()
		await _until("on the relay for " + place, func() -> bool: return a.is_open() and b.is_open())
		var h := MatchScreen.new()
		root.add_child(h)
		var there := [""]
		h.session.trip = c.trip_setup(place)
		h.session.perks = c.perks()
		h.session.room_ready.connect(func(found: String) -> void: there[0] = found)
		h.session.host_online(a, "Ann")
		await _until("room open", func() -> bool: return there[0] != "" and h.session.sim != null)
		var g := MatchScreen.new()
		root.add_child(g)
		var heard := {}
		g.session.events.connect(func(list: Array) -> void:
			for e: Dictionary in list:
				heard[e.e] = true)
		g.session.perks = c.perks()
		g.session.join_online(b, there[0], "Ben")
		await _until("the guest sees it", func() -> bool: return g.world.island != null and not g._meta.is_empty() and h.session.sim.players.has(g.session.my_id))
		var sim := h.session.sim
		ok_or_quit(JSON.stringify(g.world.island.to_dict()) == JSON.stringify(sim.island.to_dict()), "the very same island")
		g.session.command({"c": "next_wave"})
		await _until("raiders come", func() -> bool: return heard.has("boat_sunk") or sim.phase == CoreSim.FIGHT and sim.units.any(func(u: CoreUnit) -> bool: return not u.home), 40.0)
		await create_timer(2.0).timeout
		if place.begins_with("boat"):  # the guest's ship sails, lands where told, and sets sail again
			ok_or_quit(str(g._me().ship) == "sailing" and g.world._sailing.size() == 2, "two ships go round")
			g.session.command({"c": "land", "tile": g._berths()[2]})
			await _until("the guest's ship lands", func() -> bool: return str(g._me().ship) == "landed" and not sim.squads_of(g.session.my_id).is_empty())
			g._ship_tapped()
			await _until("and sets sail again", func() -> bool: return str(g._me().ship) == "sailing" and g.world._sailing.size() == 2)
		if place == "kraken:1":
			var there_now: int = sim.hunt.by_pool[1][sim.hunt.by_pool[1].size() / 2]
			sim.kraken.x = sim.island.center_x(there_now)
			sim.kraken.y = sim.island.center_y(there_now)
			sim.kraken.post = there_now
			await _until("the guest sees it swim on", func() -> bool: return heard.has("pool") and int(g._meta.hunt.pool) == 1)
		g.queue_free()
		h.queue_free()
		await create_timer(0.3).timeout


## A home server from before campaigns doesn't say what kind of room it is. A guest used to end up on an empty sea.
func _old_server() -> void:
	var ann := _player(41)
	var ben := _player(42)
	var a := _net()
	var b := _net()
	await _until("a third pair on the relay", func() -> bool: return a.is_open() and b.is_open())
	ann._screen.host.emit(a, true)
	await _until("Ann's alliance is open", func() -> bool: return ann._party != null and ann._party.code != "")
	b.welcomed.connect(func(_y: int, _h: int, _r: String) -> void: b.room_info = {})  # before the game looks at it
	ben._screen.join.emit(b, ann._party.code)
	await _until("Ben lands on his own island, linked with Ann's", func() -> bool: return ben._screen is HomeScreen and ben._party != null and ben._party.members.size() == 2 and ann._party.members.size() == 2)
	ann._party.speed = 8.0
	ann._party.vote("normal")
	ben._party.vote("normal")
	await _until("and they sail", func() -> bool: return ben._screen is MatchScreen and not ben._screen._meta.is_empty() and ann._screen is MatchScreen and ann._screen.session.sim.players.size() == 2)
	ann._screen.session.sim.remove_player(ben._party.my_id)
	await _until("a guest the host never heard of speaks up again", func() -> bool: return ann._screen.session.sim.players.has(ben._party.my_id))
	var gold := int(ben._campaign.home.gold)
	_win(ann)
	await _until("and is paid like everyone else", func() -> bool: return int(ben._campaign.home.gold) >= gold + 30 and int(ben._campaign.home.hearts) >= 1)
	for n: Node in [ann, ben]:
		n.queue_free()
	await create_timer(0.5).timeout


## A shared campaign, with the whole game running twice: join, build, blow the horns, vote, sail, come home, defend a friend's hall.
func _expedition() -> void:
	var ann := _player(31)
	var ben := _player(32)
	var a := _net()
	var b := _net()
	await _until("both reach the relay again", func() -> bool: return a.is_open() and b.is_open())
	ann._screen.host.emit(a, true)
	await _until("Ann's campaign is open", func() -> bool: return ann._party != null and ann._party.code != "" and ann._screen is HomeScreen)
	b.list_rooms()
	var rooms: Array = [[]]
	b.rooms_listed.connect(func(r: Array) -> void: rooms[0] = r)
	await _until("it is on the list as a campaign", func() -> bool: return rooms[0].any(func(r: Dictionary) -> bool: return r.code == ann._party.code and r.info.party == true))
	ben._screen.join.emit(b, ann._party.code)
	await _until("Ben builds at his home, in the same game", func() -> bool: return ben._party != null and ben._screen is HomeScreen and ben._party.members.size() == 2 and ann._party.members.size() == 2)
	var home: Node = ann._screen
	ann._party.speed = 5.0
	ann._screen.hud.horn.emit("normal")
	await _until("Ben sees the call in a small box", func() -> bool: return ben._box._panel.visible and not ben._screen.hud._card.visible)
	await _until("Ben sees that Ann is ready", func() -> bool: return ben._party.members[0].vote == "normal")
	await create_timer(2.5).timeout
	ok_or_quit(ann._screen == home, "nobody leaves without Ben")
	ben._screen.hud.horn.emit("normal")
	await _until("all horns blown: they sail together", func() -> bool: return ann._screen is MatchScreen and ben._screen is MatchScreen and not ben._screen._meta.is_empty() and ben._screen._meta.players.size() == 2)
	ok_or_quit(ben._screen._meta.trip.island == "village" and ben._screen._meta.squads.any(func(s: Dictionary) -> bool: return s.villagers), "it is the village, and its spearmen are there")
	_win(ann)
	await _until("both learned spearmen", func() -> bool: return ann._campaign.home.units.has("spear") and ben._campaign.home.units.has("spear"))
	ok_or_quit(ann._party.phase == "home", "building time again")
	ann._screen.hud.leave.emit()
	await create_timer(1.0).timeout
	ok_or_quit(ann._screen is HomeScreen and ann._party != null, "Leave after a battle goes home, not out of the game")
	ok_or_quit(ben._screen is MatchScreen, "Ben can look at his reward as long as he likes")
	ben._screen.hud.sail_home.emit()
	await _until("home again, still together", func() -> bool: return ann._screen is HomeScreen and ben._screen is HomeScreen and ben._party.members.size() == 2)
	ben._campaign.home.gold = 100
	ben._campaign.home.hearts = 1
	ben._screen.hud.defend.emit()
	await _until("Ben asks for help with his hall", func() -> bool: return ann._party.choices.any(func(c: Dictionary) -> bool: return str(c.id).begins_with("hall:")))
	ann._screen.hud.horn.emit(str(ann._party.choices[-1].id))
	await _until("they defend it on Ben's island", func() -> bool: return ben._screen is MatchScreen and not ben._screen._meta.is_empty() and ben._screen._meta.trip.kind == "attack" and ann._screen is MatchScreen)
	ok_or_quit(int(ann._screen.session.sim.island.seed_value) == int(ben._campaign.home.seed), "it really is his island")
	var gold := int(ann._campaign.home.gold)
	_win(ann)
	await _until("Ben's hall is better, and Ann was paid", func() -> bool: return ben._campaign.level_of("keep") == 2 and ann._campaign.level_of("keep") == 1 and int(ann._campaign.home.gold) == gold + 45)
	ann._screen.hud.sail_home.emit()
	ben._screen.hud.sail_home.emit()
	await _until("home once more", func() -> bool: return ann._screen is HomeScreen and ben._screen is HomeScreen)
	var made := CoreMap.new(GameData.all().maps)
	made.surprise(12)
	made.title = "Goose Bay"
	made.maker = "Ben"
	ben._party.ask_for_map(made)
	await _until("Ben asks everyone to play an island he made", func() -> bool: return ann._party.choices.any(func(c: Dictionary) -> bool: return c.title == "Play Goose Bay"))
	ann._party.vote("map:%d" % ben._party.my_id)
	await _until("and they land on it", func() -> bool: return ann._screen is MatchScreen and ben._screen is MatchScreen and not ben._screen._meta.is_empty() and ben._screen._meta.place.get("maker") == "Ben")
	ok_or_quit(ben._screen.world.island.level == made.island.level, "it is the very same ground")
	_win(ann)
	await _until("the visit pays", func() -> bool: return ben._screen.reported())
	ann._screen.hud.sail_home.emit()
	ben._screen.hud.sail_home.emit()
	await _until("home from the visit", func() -> bool: return ann._screen is HomeScreen and ben._screen is HomeScreen and ann._party.phase == "home")
	ann._party.vote("normal")
	await create_timer(2.5).timeout
	ok_or_quit(ann._screen is HomeScreen, "no clock: nobody sails while Ben is building")
	ben._party.vote("normal")
	await _until("the clock runs", func() -> bool: return ben._party.go_in > 0.0)
	for n in 40:
		ben._party.more_time()
	await _until("Ben has had his extra time", func() -> bool: return ben._party.me().get("asked", false))
	ok_or_quit(ann._party.go_in <= float(ann._campaign.book.more_seconds), "tapping on and on adds nothing")
	ben._party.vote(Party.STAY)
	await _until("Ben stays home after all", func() -> bool: return ann._party.members[ben._party.my_id].vote == Party.STAY)
	ann._party.go_now()
	await _until("Ann sails without waiting", func() -> bool: return ann._screen is MatchScreen and ann._party.phase == "battle")
	await create_timer(1.5).timeout
	ok_or_quit(ben._screen is HomeScreen and ann._screen.session.sim.players.size() == 1, "and nobody drags Ben along")
	ben._party.jump_in()
	await _until("Ben jumps in when he likes", func() -> bool: return ben._screen is MatchScreen and not ben._screen._meta.is_empty() and ann._screen.session.sim.players.size() == 2)
	ben._screen.hud.leave.emit()
	await _until("Ben sails home and is still an ally", func() -> bool: return ben._screen is HomeScreen and ben._party != null and ann._screen.session.sim.players.size() == 1 and ann._party.members.size() == 2)
	ben._party.jump_in()
	await _until("back again", func() -> bool: return ben._screen is MatchScreen and not ben._screen._meta.is_empty() and ann._screen.session.sim.players.size() == 2)
	var army := func(sim: CoreSim) -> int: return sim.units.filter(func(u: CoreUnit) -> bool: return u.squad != null).size()
	var strong: int = army.call(ann._screen.session.sim)
	ann._screen.hud.leave.emit()
	await _until("the host goes home, and the battle goes on for Ben", func() -> bool: return ann._screen is HomeScreen and ann._battle != null and ann._battle.sim.players.size() == 1 and ann._battle.sim.players.has(ben._party.my_id))
	ok_or_quit(strong > 0 and army.call(ann._battle.sim) == strong, "and not one soldier is lost over it (%d)" % strong)
	var ticks: int = ann._battle.sim.tick
	ben._screen.session.command({"c": "next_wave"})
	await _until("he can still give orders", func() -> bool: return ann._battle.sim.phase == CoreSim.FIGHT and ann._battle.sim.tick > ticks + 20)
	strong = army.call(ann._battle.sim)
	ann._party.jump_in()
	await _until("the host comes back too", func() -> bool: return ann._screen is MatchScreen and ann._battle == null and ann._screen.session.sim.players.size() == 2 and not ann._screen._meta.is_empty())
	ok_or_quit(strong > 0 and army.call(ann._screen.session.sim) >= strong - 6, "with everyone still standing (%d)" % strong)
	ann._screen.hud.leave.emit()
	await _until("and leaves again", func() -> bool: return ann._screen is HomeScreen and ann._battle != null)
	var bens_gold := int(ben._campaign.home.gold)  # it may have turned into a quest, which is not one of the ten trips
	ann._battle.sim.phase = CoreSim.WON
	ann._battle.sim.meta_version += 1
	await _until("Ben wins it and is paid, everyone is at peace", func() -> bool: return ben._screen.reported() and int(ben._campaign.home.gold) > bens_gold and ann._party.phase == "home")
	ben._screen.hud.sail_home.emit()
	await _until("home", func() -> bool: return ben._screen is HomeScreen)
	ann._party.vote("normal")
	ben._party.vote(Party.STAY)
	await _until("Ben says not now, so Ann sails alone", func() -> bool: return ann._screen is MatchScreen and ben._screen is HomeScreen and ann._party.phase == "battle")
	ben._party.jump_in()
	await _until("and Ben changes his mind", func() -> bool: return ben._screen is MatchScreen and not ben._screen._meta.is_empty())
	ann._leave_party()
	await _until("Ann leaves in the middle: Ben is home, safe, and runs the game now", func() -> bool: return ben._screen is HomeScreen and ben._party != null and ben._party.hosting and ben._party.phase == "home" and ben._party.members.size() == 1)
	ann._show_home("")
	await _until("Ann is back at her island and gets a popup", func() -> bool: return ann._screen is HomeScreen and ann._screen.hud._found.get_child_count() == 1 and ann._screen.hud._card.visible)
	ann._screen.hud.join_found.emit(ben._party.code, false)
	await _until("one tap and they are together again", func() -> bool: return ann._party != null and not ann._party.hosting and ben._party.members.size() == 2 and ann._party.members.size() == 2)
	var isle := int(ann._campaign.home.seed)
	ann._party.net._ws.close()
	await _until("Ann's connection drops: she keeps her island", func() -> bool: return ann._screen is HomeScreen and int(ann._campaign.home.seed) == isle and ben._party.members.size() == 1)
	await _until("and finds Ben again by herself", func() -> bool: return ann._screen.hud._found.get_child_count() == 1, 40.0)
	ben._screen.hud.horn.emit("normal")
	await _until("Ben sails alone", func() -> bool: return ben._screen is MatchScreen)
	ann._screen.hud.join_found.emit(ben._party.code, true)
	await _until("Ann drops into his battle", func() -> bool: return ann._screen is MatchScreen and ben._screen.session.sim.players.size() == 2, 40.0)
	var theirs: Array = ben._screen.session.sim.squads.filter(func(s: CoreSquad) -> bool: return s.owner != 0 and ben._screen.session.sim.players.has(s.owner) and ben._screen.session.sim.players[s.owner].name == ann._screen.session.my_name).map(func(s: CoreSquad) -> int: return s.id)
	ann._party.net._ws.close()
	await _until("a hiccup in the middle of a battle: Ann is gone for a moment", func() -> bool: return ann._screen is HomeScreen)
	await _until("and comes back by herself, to the same squads", func() -> bool:
		if not (ann._screen is MatchScreen and ben._screen.session.sim.players.size() == 2 and not ann._screen._meta.is_empty()):
			return false
		return ben._screen.session.sim.squads.filter(func(s: CoreSquad) -> bool: return s.owner == ann._screen.session.my_id).map(func(s: CoreSquad) -> int: return s.id) == theirs, 40.0)
	ben._party.net._ws.close()
	await _until("Ben loses the connection but keeps fighting, Ann goes home", func() -> bool: return ben._screen is MatchScreen and ben._screen.session.sim.players.size() == 1 and ann._screen is HomeScreen, 30.0)
	for n: Node in [ann, ben]:
		n.queue_free()


func _player(seed_value: int) -> Node:
	var main: Node = load("res://game/main.tscn").instantiate()
	main.opens_at_home = false
	root.add_child(main)
	main._campaign = CoreCampaign.new(GameData.all())
	main._campaign.start(seed_value)
	return main


func _win(who: Node) -> void:
	who._screen.session.sim.phase = CoreSim.WON
	who._screen.session.sim.meta_version += 1


func ok_or_quit(good: bool, what: String) -> void:
	print("ok: " if good else "FAILED: ", what)
	if not good:
		quit(1)
