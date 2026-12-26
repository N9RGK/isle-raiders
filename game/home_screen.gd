class_name HomeScreen
extends Node
## Your own island between battles. Shows a CoreCampaign and passes on what the player wants to change. With a party, friends are
## building theirs at the same time, and the horn means "I'm ready" and "let's go there".

signal sail(setup: Dictionary)  # alone. A party decides for itself when to go
signal changed  # time to save
signal quit

var campaign: CoreCampaign
var party: Party  # null when playing alone
var note := ""  # something to say on arrival
var world := WorldView.new()
var hud := HomeHud.new()
var sfx := Sfx.new()

var _sim: CoreSim
var _tool := ""
var _moving := -1
var _squad := -1  # the squad that is picked, to send somewhere
var _posts := {}  # sid -> where it was told to stand
var _clock := 0.0


func _ready() -> void:
	add_child(sfx)
	add_child(world)
	add_child(hud)
	world.tile_tapped.connect(_on_tile)
	world.squad_tapped.connect(func(id: int) -> void:
		sfx.play("tap", -8.0)
		_close_panel()
		_squad = id
		world.select(id)
		hud.hint("Tap where they should stand"))
	hud.squad_hired.connect(func(kind: String) -> void:
		var why := campaign.hire(kind)
		if why != "":
			hud.toast(why.left(1).to_upper() + why.substr(1))
			return
		_done("build"))
	hud.quit.connect(func() -> void: quit.emit())
	hud.tool_picked.connect(_pick_tool)
	hud.color_picked.connect(func(i: int) -> void:
		Menu.save_color(i)
		if party != null:
			party.update_me()
		_refresh())
	hud.squad_swapped.connect(func(sid: int) -> void:
		var why := campaign.swap_squad(sid)
		if why != "":
			hud.toast(why)
			return
		_posts.erase(sid)
		_done("tap"))
	hud.upgrade.connect(_upgrade)
	hud.take_down.connect(func(tile: int) -> void:
		var why := campaign.take_down(tile)
		_close_panel()
		_say(why, "fall", true))
	hud.move.connect(func(tile: int) -> void:
		_close_panel()
		_pick_tool("")
		_moving = tile
		world.placing = true
		hud.hint("Tap its new spot")
		_refresh_marks())
	hud.panel_closed.connect(_close_panel)
	hud.horn.connect(func(choice: String) -> void:
		sfx.play("horn", -4.0)
		if party != null:
			party.vote(choice)
		elif choice != "":
			sail.emit(campaign.trip_setup(choice)))
	hud.defend.connect(func() -> void:
		sfx.play("horn", -4.0)
		if party != null:
			party.ask_for_hall()
		else:
			sail.emit(campaign.attack_setup()))
	hud.dare.connect(func() -> void:
		sfx.play("horn", -4.0)
		if party != null:
			party.ask_for_hall(true)
		else:
			sail.emit(campaign.attack_setup(true)))
	hud.friend_found.connect(func() -> void: sfx.play("horn", -4.0))
	hud.kick.connect(func(id: int) -> void:
		if party != null:
			party.kick(id))
	hud.keep.connect(func(id: String) -> void:
		var why := campaign.keep_forever(id, randi_range(1, 900000))
		if why == "":
			changed.emit()
			_arrive()
			hud.banner("A new island!")
			sfx.play("win", -6.0))
	hud.dragon_named.connect(func(called: String) -> void:
		campaign.name_dragon(called)
		_done("win")
		if campaign.rider() == 0:
			hud.ask_rider(campaign))
	hud.rider_picked.connect(func(sid: int) -> void:
		var why := campaign.ride(sid)
		if why != "":
			hud.toast(why)
			return
		_close_panel()
		_done("horn")
		if sid > 0:
			hud.banner("%s takes to the sky!" % campaign.home.dragon.name))
	hud.ship_named.connect(func(called: String) -> void:
		campaign.name_ship(called)
		_done("horn")
		hud.banner("The %s!" % campaign.home.ship.name))
	hud.animal_unlocked.connect(func(kind: String) -> void:
		campaign.unlock_animal(kind)
		_done("win")
		hud.ask_animals(campaign))
	hud.animal_picked.connect(func(sid: int, kind: String) -> void:
		campaign.set_animal(sid, kind)
		_done("win")
		for s in _sim.squads:  # poof! right where they stand
			if s.sid == sid and not s.members.is_empty():
				world.show_events([{"e": "shift", "x": s.members[0].x, "y": s.members[0].y, "kind": s.kind}])
				hud.banner("%s!" % GameData.all().units[s.kind].name))
	hud.kraken_named.connect(func(called: String) -> void:
		campaign.name_kraken(called)
		_done("horn")
		hud.banner("Welcome, %s!" % campaign.home.kraken.name))
	hud.crowned.connect(func(what: String) -> void:
		campaign.set_crown(what)
		_done("win")
		world.effects.fireworks(world.terrain.tile_top(int(campaign.home.buildings[0].tile)), 9)
		hud.banner("Long live the %s!" % what)
		hud.toast("Tap Rams to give a squad your new battering rams", 7.0))
	hud.ram_picked.connect(func(sid: int, on: bool) -> void:
		campaign.set_ram(sid, on)
		if on:
			campaign.squad(sid).wild = false
		_done("tap"))
	hud.giant_named.connect(func(called: String) -> void:
		campaign.name_giant(called)
		_done("horn")
		hud.banner("Welcome, %s!" % campaign.my_giant().name))
	hud.crew_picked.connect(func(sid: int, on: bool) -> void:
		var why := campaign.set_crew(sid, on)
		if why != "":
			hud.toast(why)
			return
		_done("build"))
	hud.keep_going.connect(func() -> void:
		campaign.keep_going()
		_done("tap"))
	hud.restore.connect(func(code: String) -> void:
		var why := Save.from_code(campaign, code)
		if why == "" and not campaign.begun():
			campaign.start(randi_range(1, 900000))
		if why == "":
			changed.emit()
			_arrive()
			hud.banner("Welcome back!")
		else:
			hud.toast(why, 4.0))
	_arrive()
	if party != null:
		take_party(party)
	hud.show_alone(party == null)
	if note != "":
		hud.toast(note, 5.0)


func _exit_tree() -> void:
	if _sim != null:
		_sim.dispose()


func _arrive() -> void:
	_tool = ""
	_moving = -1
	var isle := campaign.island()
	world.show_island(isle, 0)
	_refresh()
	if campaign.home.won:
		hud.show_offer(campaign)
	elif int(campaign.home.get("nests_gone", 0)) > 0:
		campaign.home.erase("nests_gone")
		changed.emit()
		hud.toast("Your dragon nest is a mage tower again, and you got the gold back. Win the dragon quest to get a dragon of your own!", 9.0)
	elif int(campaign.home.get("farm_gone", 0)) > 0:
		campaign.home.erase("farm_gone")
		changed.emit()
		hud.toast("Your farm is packed away. Save the hungry valley on a trip, and it comes back just as big as it was!", 10.0)
	elif campaign.home.get("mage_new", false):
		campaign.home.erase("mage_new")
		changed.emit()
		hud.banner("Mages have moved in!")
		hud.toast("Tap a squad to take mages along. Rock towers can become mage towers now", 8.0)
	elif campaign.home.get("sheep_new", false):
		campaign.home.erase("sheep_new")
		changed.emit()
		hud.banner("Your very own sheep farm!")
		hud.toast("In every battle it sends out exploding sheep, all by itself", 7.0)
	elif campaign.home.get("keep_new", false):
		campaign.home.erase("keep_new")
		changed.emit()
		hud.banner("The Crenellator has moved in!")
		hud.toast("Tap your hall to see what he can make of it", 7.0)
	elif campaign.home.get("raised", false):
		campaign.home.erase("raised")
		changed.emit()
		hud.banner("%s!" % GameData.all().buildings[campaign.home.buildings[0].kind].name)
		world.effects.fireworks(world.terrain.tile_top(int(campaign.home.buildings[0].tile)), 6)
	elif campaign.home.get("kraken_new", false):
		campaign.home.erase("kraken_new")
		changed.emit()
		hud.ask_kraken(campaign, true)
	elif campaign.home.get("crown_new", false):
		campaign.home.erase("crown_new")
		changed.emit()
		hud.ask_crown(campaign)
	elif campaign.home.get("giant_new", false):
		campaign.home.erase("giant_new")
		changed.emit()
		hud.ask_giant(campaign, true)
	elif campaign.home.get("ship_new", false):
		campaign.home.erase("ship_new")
		changed.emit()
		hud.ask_ship(campaign, true)
	elif campaign.home.egg:
		hud.banner("Your egg is home!")
		hud.hint("Tap Your egg, then tap where its nest should go")
	elif campaign.quest_done("fox") and not campaign.has_den():
		hud.banner("The fairy fox came along!")
		hud.hint("Tap Fox den, then tap where she should live")
	elif int(campaign.home.picks) > 0:
		hud.ask_unlock(campaign)
	elif campaign.knows_siege() and not campaign.has_workshop():
		hud.hint("The engineer is here! Tap Workshop, then tap where she should live")
	elif int(campaign.home.trips) == 0 and campaign.home.buildings.size() == 1:
		hud.hint("This is your island. Build a gold mine, then sound the horn")


## The home island is drawn from a battle that never starts, so it looks and measures exactly like the real thing.
func _refresh() -> void:
	if _sim != null:
		_sim.dispose()
	_sim = campaign.home_sim()
	_sim.add_player(0, Menu.player_name(), Menu.saved_color(), campaign.perks())
	var berth := campaign.muster(_sim, _posts)
	world.show_my_boat(berth, maxi(0, Menu.saved_color()), campaign.home.egg, campaign.ship_size())
	world.show_my_kraken(berth, maxi(0, Menu.saved_color()), int(campaign.home.kraken.grown) if not campaign.home.kraken.is_empty() else -1)
	world.show_meta(_sim.meta())
	world.show_gifts(campaign.home.buildings)
	world.show_crown(int(campaign.home.buildings[0].tile), WorldView.building_height(str(campaign.home.buildings[0].kind)), campaign.quest_done("grail"))
	world.show_snapshot(CoreCodec.unpack(CoreCodec.pack(_sim)))
	hud.show_campaign(campaign, _tool)
	if party != null:
		hud.show_party(party)
	_refresh_marks()


## Time only passes for the squads: they walk where they are sent.
func _process(delta: float) -> void:
	if _sim == null:
		return
	_clock = minf(_clock + delta, 0.2)
	while _clock >= _sim.dt:
		_clock -= _sim.dt
		_sim.step()
		_sim.take_events()
		if _sim.tick % 2 == 0:
			world.show_snapshot(CoreCodec.unpack(CoreCodec.pack(_sim)))


func _done(sound: String) -> void:
	sfx.play(sound, -6.0)
	changed.emit()
	if party != null and sound != "build":
		party.update_me()
	_refresh()


func _say(why: String, sound: String, rebuilt := false) -> void:
	if why != "":
		hud.toast(why.left(1).to_upper() + why.substr(1))
		return
	if rebuilt:  # nothing is destroyed here, so no rubble: draw the island again
		world.show_island(campaign.island(), 0)
	_done(sound)


func _refresh_marks() -> void:
	var colors := {}
	var kind := _tool if _moving < 0 else str(campaign.at(_moving).get("kind", ""))
	if kind != "":
		for t in _sim.island.level.size():
			if (campaign.why_not_slope(_sim, t) if kind == "slope" else _sim.why_not_build(t, kind)) == "":
				colors[t] = Color(1, 1, 1, 0.3)
	world.show_marks(colors)


func _pick_tool(kind: String) -> void:
	sfx.play("tap", -8.0)
	_tool = kind
	_moving = -1
	world.placing = kind != ""
	_close_panel()
	if kind == "":
		hud.drop_tool()
	hud.hint(("Tap at the foot of a hill" if kind == "slope" else str(GameData.all().buildings[kind].blurb)) if kind != "" else "")
	_refresh_marks()


func _on_tile(tile: int) -> void:
	if _squad >= 0:
		var s := _sim.squad_by_id(_squad)
		_squad = -1
		world.select(-1)
		hud.hint("")
		if s != null and _sim.can_stand(tile):
			sfx.play("tap", -8.0)
			_posts[s.sid] = tile
			_sim.apply(0, {"c": "move", "squad": s.id, "tile": tile})
			world.show_meta(_sim.meta())
			return
	if _moving >= 0:
		var from := _moving
		if tile < 0:
			_pick_tool("")
			return
		var why := campaign.move(_sim, from, tile)
		if why == "":
			_pick_tool("")
		_say(why, "build", why == "")
	elif _tool != "":
		if tile < 0:
			_pick_tool("")
			return
		var kind := _tool
		var why := campaign.build(_sim, kind, tile)
		if why != "":
			_say(why, "")
			return
		world.effects.puff(world.terrain.tile_top(tile), Palette.CHALK, 9, 0.17)
		if int(campaign.shop().get(kind, 9999)) > int(campaign.home.gold) or campaign.main_of(kind) != "" or not campaign.shop().has(kind):
			_pick_tool("")
		if kind == "slope":
			world.show_island(campaign.island(), 0)
		_done("build")
		if kind == "dragon_nest":
			sfx.play("roar", -4.0)
			world.effects.puff(world.terrain.tile_top(tile) + Vector3(0, 0.8, 0), Palette.EMBER, 20, 0.22)
			hud.ask_name(campaign, true)
		elif kind == "fox_den":
			if int(campaign.home.picks) > 0:
				hud.ask_unlock(campaign)
		elif kind == "siege_workshop":
			world.effects.puff(world.terrain.tile_top(tile) + Vector3(0, 0.6, 0), Palette.GOLD, 18, 0.2)
			hud.banner("The engineer moves in!")
			hud.ask_crews(campaign)
	elif not campaign.at(tile).is_empty():
		sfx.play("tap", -8.0)
		hud.hint("")
		world.mark_building(tile, 0.0)
		hud.show_panel(campaign, tile)
	else:
		_close_panel()


func _close_panel() -> void:
	hud.close_panel()
	world.mark_building(-1, 0.0)


func _upgrade(tile: int, kind: String) -> void:
	if campaign.main_of(kind) == "":  # a tower or a wall
		var no := campaign.improve(tile, kind)
		if no == "":
			world.effects.puff(world.terrain.tile_top(tile) + Vector3(0, 0.5, 0), Palette.GOLD, 14, 0.17)
		_say(no, "build")
		if no == "":
			hud.show_panel(campaign, tile)
		return
	var why := campaign.why_not_upgrade(tile)
	if why == "" and campaign.main_of(campaign.at(tile).kind) == "keep":
		_close_panel()
		hud.ask_defend(campaign, party != null)
		return
	if why == "":
		why = campaign.upgrade(tile)
		world.effects.puff(world.terrain.tile_top(tile) + Vector3(0, 0.5, 0), Palette.GOLD, 14, 0.17)
	_say(why, "build")
	if why == "":
		hud.show_panel(campaign, tile)


## Friends can come and go while you build: your island stays as it is.
func take_party(p: Party) -> void:
	party = p
	p.changed.connect(_on_party)
	p.said.connect(func(text: String) -> void:
		hud.toast(text, 3.5)
		if text.ends_with("joined the alliance!"):
			hud.banner(text)
			sfx.play("horn", -8.0))
	p.update_me()  # the last trip may have changed what we know
	hud.show_alone(false)
	_on_party()


func drop_party(why: String) -> void:
	party = null
	hud.show_alone(true)
	if why != "":
		hud.toast(why + " Your island is safe here.", 5.0)


func _on_party() -> void:
	if party == null:
		return
	hud.show_party(party)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and event.keycode == KEY_ESCAPE:
		if not hud.close_card():
			_pick_tool("")
