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
	guest.hud.upgrade.emit(spot, "mage_tower")
	await _until("mage tower", func() -> bool: return guest._building_at(spot).kind == "mage_tower")
	guest.hud.upgrade.emit(spot, "dragon_nest")
	await _until("dragon nest", func() -> bool: return guest._building_at(spot).kind == "dragon_nest")
	sim.buildings[spot].hp = 100.0
	guest.hud.repair.emit(spot)
	await _until("repaired", func() -> bool: return seen.has("repaired"))
	var mine: int = sim.squads_of(me)[1].id
	guest.hud.train.emit(mine)
	await _until("dragon hatched", func() -> bool: return seen.has("hatched"))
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
	await _expedition()
	print("online test passed")
	quit()


## Ann sounds the horn at home, Ben hears it at his, and they sail together. Both bring something home.
func _expedition() -> void:
	var homes: Array = []
	for who: String in ["Ann", "Ben"]:
		var h := HomeScreen.new()
		h.campaign = CoreCampaign.new(GameData.all())
		h.campaign.start(31 if who == "Ann" else 32)
		h.campaign._gift("farm")
		root.add_child(h)
		homes.append(h)
	var ann: HomeScreen = homes[0]
	var ben: HomeScreen = homes[1]
	var trip: Array = [null, null]
	var said: Array = [[], []]
	ann.sail.connect(func(net: Meetpoint, setup: Dictionary) -> void:
		trip[0] = _battle(ann.campaign, said[0])
		trip[0].add_child(net)
		trip[0].session.trip = setup
		trip[0].session.host_online(net, "Ann"))
	ben.join.connect(func(net: Meetpoint, room: String) -> void:
		trip[1] = _battle(ben.campaign, said[1])
		trip[1].add_child(net)
		trip[1].session.join_online(net, room, "Ben"))
	await _until("both homes can hear", func() -> bool: return ann._net != null and ann._net.is_open() and ben._net != null and ben._net.is_open())
	ann.hud.horn.emit("normal")
	await _until("Ben hears the horn", func() -> bool: return ben.hud._calls.get_child_count() == 1)
	ben.hud._calls.get_child(0).find_children("*", "Button", true, false)[0].pressed.emit()
	await _until("they are on the same island", func() -> bool: return trip[1] != null and not trip[1]._meta.is_empty() and trip[1]._meta.players.size() == 2)
	ok_or_quit(trip[1]._meta.trip.island == "village" and trip[1]._meta.squads.any(func(s: Dictionary) -> bool: return s.villagers), "it is the village, and its spearmen are there")
	ok_or_quit(int(trip[0].session.sim.squads_of(trip[1].session.my_id)[0].members.size()) == 6, "Ben's farm came along")
	trip[0].session.sim.phase = CoreSim.WON
	trip[0].session.sim.meta_version += 1
	await _until("both bring something home", func() -> bool: return ann.campaign.home.units.has("spear") and ben.campaign.home.units.has("spear") and not said[1].is_empty())
	trip[0].queue_free()
	await _until("the reward stays on screen when the host has gone", func() -> bool: return trip[1].hud._end.visible)
	for n: Node in homes + [trip[1]]:
		n.queue_free()


func _battle(c: CoreCampaign, said: Array) -> MatchScreen:
	var m := MatchScreen.new()
	root.add_child(m)
	m.session.perks = c.perks()
	m.trip_over.connect(func(t: Dictionary, facts: Dictionary, lines: Array[Dictionary]) -> void:
		lines.append_array(c.finish(t, facts))
		said.append_array(lines))
	return m


func ok_or_quit(good: bool, what: String) -> void:
	print("ok: " if good else "FAILED: ", what)
	if not good:
		quit(1)
