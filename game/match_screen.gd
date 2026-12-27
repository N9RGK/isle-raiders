class_name MatchScreen
extends Node
## Wires one match together: session <-> world view and HUD. Holds what the player has picked.

signal finished(why: String)
signal pool_reached(pool: int)  # the atoll: next time it starts from here
signal left  # the player pressed Leave
## A campaign battle is over. Whoever listens fills said with what the player wins, one line each.
signal trip_over(trip: Dictionary, facts: Dictionary, said: Array[Dictionary])

var session := GameSession.new()
var world := WorldView.new()
var hud := Hud.new()
var sfx := Sfx.new()

var _meta := {}
var _rules: CoreSim = null  # only for "where may I build" hints; never stepped
var _selected := -1
var _tool := ""
var _phase := ""
var _first_order := true
var _hover_at := Vector2.ZERO
var _hover_wait := 0.0
var _reported := false
var _was_at_sea := false
var _told_sunk := false
var _told_kneel := false
var _told_lance := false
var _touch := false  # a finger, not a mouse: the outline can't follow it, so the first tap shows and the second lands
var _landing_her := false  # my squads are ashore and I am choosing another beach for the ship
var _berth := -1  # the beach where the outline of my ship lies
var _counts: Array = []  # how many soldiers we had, just now: [when, how many]
var _quiet := 0.0  # seconds since the host last sent anything


func _ready() -> void:
	add_child(sfx)
	add_child(world)
	add_child(hud)
	session.island_ready.connect(_on_island)
	session.meta_changed.connect(_on_meta)
	session.snapshot.connect(world.show_snapshot)
	session.snapshot.connect(func(_state: Dictionary) -> void: _quiet = 0.0)
	session.events.connect(_on_events)
	session.notice.connect(func(text: String) -> void: hud.toast(text.left(1).to_upper() + text.substr(1)))
	session.ended.connect(func(why: String) -> void:
		if not _reported:  # after an expedition, everyone sails home in their own time
			finished.emit(why))
	session.room_ready.connect(hud.show_room)
	hud.squad_picked.connect(_pick_squad)
	hud.tool_picked.connect(_pick_tool)
	hud.ship_tapped.connect(_ship_tapped)
	hud.next_wave.connect(func() -> void: session.command({"c": "next_wave"}))
	hud.vote.connect(func(wish: String) -> void: session.command({"c": "vote", "for": wish}))
	hud.recruit.connect(func() -> void: session.command({"c": "recruit"}))
	hud.upgrade.connect(func(tile: int, kind: String) -> void: session.command({"c": "upgrade", "tile": tile, "kind": kind}))
	hud.gear.connect(func(item: String) -> void: session.command({"c": "gear", "item": item}))
	hud.repair.connect(func(tile: int) -> void: session.command({"c": "repair", "tile": tile}))
	hud.sell.connect(func(tile: int) -> void: session.command({"c": "sell", "tile": tile}))
	hud.claim.connect(func(tile: int) -> void: session.command({"c": "claim", "tile": tile}))
	hud.panel_closed.connect(_close_panel)
	hud.reinforce.connect(func(id: int) -> void: session.command({"c": "reinforce", "squad": id}))
	hud.color.connect(func(index: int) -> void:
		Menu.save_color(index)
		session.my_color = index
		session.command({"c": "color", "color": index}))
	hud.kick.connect(session.kick)
	hud.auto_foom.connect(func(id: int, on: bool) -> void:
		sfx.play("tap", -8.0)
		session.command({"c": "auto", "squad": id, "on": on}))
	hud.shift.connect(func(id: int, into: String) -> void: session.command({"c": "shift", "squad": id, "into": into}))
	hud.stomp.connect(func(id: int) -> void: session.command({"c": "stomp", "squad": id}))
	hud.pause.connect(func() -> void: session.command({"c": "pause"}))
	hud.card.connect(func(id: String) -> void: session.command({"c": "card", "card": id}))
	hud.sail_home.connect(func() -> void: finished.emit(""))
	hud.leave.connect(func() -> void: left.emit())
	world.squad_tapped.connect(_pick_squad)
	world.tile_tapped.connect(_on_tile)
	if session.get_parent() != null:
		session.reparent(self)
	else:
		add_child(session)


## True once this battle has handed out its rewards.
func reported() -> bool:
	return _reported


func _exit_tree() -> void:
	if _rules != null:
		_rules.dispose()


func _on_island(d: Dictionary, my_id: int) -> void:
	var island := CoreIsland.from_dict(d)
	_selected = -1
	_tool = ""
	_phase = ""
	_meta = {}
	hud.drop_tool()
	hud.panel.close()
	hud.setup(my_id, session.hosting)
	hud.hint("Tap a squad, then tap where it should stand")
	world.show_island(island, my_id)
	hud.show_garden(not island.lawn.is_empty(), not island.pools.is_empty())


## If a crowd of ours is ever gone within two seconds, say so in the browser's log, so the next problem report tells what was going on.
func _count_ours(meta: Dictionary) -> void:
	var now := Time.get_ticks_msec()
	var all := 0
	for s: Dictionary in meta.squads:
		all += int(s.count)
	_counts = _counts.filter(func(c: Array) -> bool: return now - int(c[0]) < 2000)
	if not _counts.is_empty() and int(_counts[0][1]) - all >= 8:
		print("OURS FELL FAST: %d to %d, %s, wave %d, %s, %d players, squads %s" % [int(_counts[0][1]), all, meta.phase, int(meta.wave), str(meta.trip.get("title", "")), meta.players.size(),
			", ".join(meta.squads.map(func(s: Dictionary) -> String: return "%d:%s %d" % [int(s.owner), s.kind, int(s.count)]))])
		_counts.clear()
	_counts.append([now, all])


func _on_meta(meta: Dictionary) -> void:
	_meta = meta
	_count_ours(meta)
	world.show_meta(meta)
	hud.show_meta(meta, _selected)
	if hud.panel.visible:
		_open_panel(hud.panel.tile)
	if _phase == "":
		hud.show_known(meta.get("locked", []))
	if not meta.get("flock", {}).is_empty() and _phase == "":
		hud.hint("The sheep graze by the flag. Rustlers carry them to the boats: beat one and the sheep hops down")
	if not meta.get("hunt", {}).is_empty() and _phase == "":
		hud.hint("Build a foghorn by the water. The kraken swims away from the noise. You get one more every round")
	if str(meta.get("captive", "")) == "caged" and _phase == "":  # the cage and the beach are far apart: show both
		world.rig.distance = maxf(world.rig.distance, 32.0)
	if _at_sea() != _was_at_sea:
		_was_at_sea = _at_sea()
		if _was_at_sea and not _me().get("ashore", false):
			world.rig.distance = maxf(world.rig.distance, 31.0)
		hud.hint("Pick a golden beach. Your ship sails on until you do" if _was_at_sea else "Tap a squad, then tap where it should stand")
	if not meta.trip.is_empty() and _phase == "" and meta.phase == "prep":
		hud.banner(str(meta.trip.title))
		hud.toast({"scary": "Super scary trip! ", "last": "", "normal": ""}.get(str(meta.trip.get("danger")), "") + str(meta.trip.story), 7.0)
	elif not meta.place.is_empty() and _phase == "" and meta.phase == "prep":
		hud.banner(str(meta.place.name))
		hud.toast("%s made this island!" % str(meta.place.maker), 6.0)
	if meta.stay + meta.sail > 0 and _phase == "won" and not hud._end.visible:
		hud.finish(true, int(meta.wave), int(meta.houses_lost) == 0, meta.players)  # a friend is already voting
	if meta.phase != _phase:
		_phase = meta.phase
		if (_phase == "won" or _phase == "lost") and not meta.trip.is_empty():
			_close_panel()
			_end_trip()
		elif _phase == "won" or _phase == "lost":
			_close_panel()
			if _phase == "won":  # let the fireworks have a moment first
				hud.banner("Perfect! Not one house lost!" if int(meta.houses_lost) == 0 else "The island is safe!")
				get_tree().create_timer(4.0).timeout.connect(func() -> void:
					if _phase == "won":
						hud.finish(true, int(_meta.wave), int(_meta.houses_lost) == 0, _meta.players))
			else:
				hud.finish(false, int(meta.wave), false, meta.players)
			hud.hint("")
	_refresh_marks()


## Rewards are handed out the moment the battle ends, so nobody loses them if the host hurries off.
func _end_trip() -> void:
	if _reported:
		return
	_reported = true
	var won := _phase == "won"
	var said: Array[Dictionary] = []
	trip_over.emit(_meta.trip, {"built": _built(), "squads": _meta.squads.filter(func(s: Dictionary) -> bool: return int(s.owner) == session.my_id and int(s.sid) > 0), "won": won, "mine": int(_meta.trip.get("owner", 0)) == session.my_id, "alone": _meta.players.size() == 1, "hearts": int(_me().get("hearts", 0))}, said)
	hud.hint("")
	if won:
		hud.banner("Perfect! Not one house lost!" if int(_meta.houses_lost) == 0 and _meta.trip.kind not in ["attack", "quest"] else "Victory!")
	get_tree().create_timer(4.0 if won else 1.5).timeout.connect(func() -> void: hud.finish_trip(won, _meta.trip, said))


## Everything standing at the end, and who built it. On a home island it stays.
func _built() -> Array:
	return _meta.buildings.map(func(b: Dictionary) -> Dictionary:
		var out := {"kind": b.kind, "tile": int(b.tile), "by": "", "color": -1}
		for p: Dictionary in _meta.players:
			if int(p.id) == int(b.owner) and int(p.id) != session.my_id:
				out.by = str(p.name)
				out.color = int(p.color)
		return out)


func _on_events(list: Array) -> void:
	world.show_events(list)
	sfx.on_events(list)
	for e: Dictionary in list:
		match str(e.e):
			"wave":
				hud.banner("Wave %d" % int(e.n))
				# Ends up in problem reports from the web page.
				print("wave %d, %d players, %d squads, %d buildings, %d fps, %d nodes, zoom %.0f" % [int(e.n), _meta.players.size(), _meta.squads.size(),
					_meta.buildings.size(), Engine.get_frames_per_second(), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), world.rig.distance])
			"relic":
				hud.banner("Something golden washed ashore!")
				hud.toast("Send a squad to the golden light")
			"found":
				hud.banner("A Star Heart for everyone!")
				hud.toast("Tap a level 6 tower to make it legendary")
			"early": hud.toast("Brave! +%d supplies for calling them early" % int(e.pay))
			"downed":
				hud.banner("Your dragon was shot down!" if int(e.owner) == session.my_id else "A dragon was shot down!")
				if int(e.owner) == session.my_id:
					hud.toast("Tap its card to bring it back")
			"bought":
				var item: Dictionary = GameData.all().gear[e.item]
				for p: Dictionary in _meta.players:
					if int(p.id) == int(e.by):
						hud.toast("%s bought %s for everyone" % ["You" if int(p.id) == session.my_id else str(p.name), str(item.name).to_lower()])
			"fell":
				if GameData.all().buildings[e.kind].family == "house" and not GameData.all().buildings[e.kind].has("eggs") and _meta.trip.get("kind", "") != "attack":
					hud.banner({"great_workshop": "The workshop fell!", "great_barn": "The barn fell!", "great_crystal1": "The crystal broke!", "great_crystal2": "The crystal broke!", "great_crystal3": "The crystal broke!", "great_crystal4": "The crystal broke!", "old_hall": "The old keep has fallen!", "great_tree": "The great tree fell!", "giant_hill": "They broke down his door!", "sawmill1": "The sawmill fell!", "sawmill2": "The sawmill fell!", "sawmill3": "The sawmill fell!", "sawmill4": "The sawmill fell!", "war_camp": "They wrecked our camp!", "king_tent": "A tent fell!", "grail_hall": "The castle is lost!", "ram_frame1": "They burned the ram!", "ram_frame2": "They burned the ram!", "ram_frame3": "They burned the ram!", "ram_frame4": "They burned the ram!"}.get(e.kind, "They wrecked the ship!" if str(e.kind).begins_with("ship_frame") or str(e.kind).begins_with("great_ship") else "A house fell!"))
				elif CoreShip.is_ship(e.kind):
					hud.toast("A ship is sinking! She will be as good as new at home", 5.0)
			"sold":
				if int(e.to) == session.my_id and int(e.by) != session.my_id:
					for p: Dictionary in _meta.players:
						if int(p.id) == int(e.by):
							hud.toast("%s sold your %s. You got %d supplies" % [str(p.name), str(GameData.all().buildings[e.kind].name).to_lower(), int(e.pay)])
			"trained":
				var what: Dictionary = GameData.all().training[e.card]
				for p: Dictionary in _meta.players:
					if int(p.id) == int(e.by):
						hud.toast(("%s! %s" % [what.name, what.blurb]) if _meta.players.size() == 1 else "%s picked %s for the whole team!" % ["You" if int(p.id) == session.my_id else str(p.name), str(what.name).to_lower()], 3.5)
			"mother":
				if e.angry:
					hud.banner("The mother dragon is here!")
					hud.toast("She thinks you want her eggs! Run when the ground glows. Archers and towers can reach her", 8.0)
				else:
					hud.banner("Something huge flies over...")
			"glow":
				hud.toast("The ground is glowing. Get off it!", 2.4)
			"mother_lands":
				hud.banner("She has landed. Charge!")
			"calmed":
				hud.banner("She sees her eggs are safe")
				hud.toast("The mother dragon stops fighting. You did it!", 8.0)
			"fox":
				hud.banner("There she goes!")
				hud.toast("Catch the fox! Come at her from two sides with two squads", 6.0)
			"fox_caught":
				hud.banner("Got her!  +%d supplies" % int(e.pay))
				hud.toast("She giggles, and turns one of your squads into animals for this round", 5.0)
			"pool":
				pool_reached.emit(int(e.pool))
				hud.banner("It swam on to pool %d of 4!" % (int(e.pool) + 1))
				hud.toast("If you stop now, you can start from here next time. +%d supplies" % int(GameData.all().rules.pool_supplies), 6.0)
			"kraken_caged":
				hud.hint("")
				hud.banner("You caught it!")
				hud.toast("You throw it some fish. It looks at you... and likes it. Next round the Wreck Queen comes to steal it!", 9.0)
			"kraken_grab":
				if e.queen:
					hud.banner("The kraken is holding her still!")
					hud.toast("It trusts you now. Finish her!", 6.0)
				elif e.get("holds", false):
					hud.toast("Your kraken is holding her still!", 3.0)
				else:
					hud.toast("The kraken has got a boat!", 4.0)
			"swam":
				hud.toast("%s swam ashore, soaked and sore!" % str(GameData.all().units[e.kind].boss), 5.0)
			"mended":
				hud.toast("%s is mended!" % str(GameData.all().buildings[e.kind].name).replace("Mended ", "The ").replace("Great", "The great"), 3.0)
			"climbed":
				hud.toast("They're over the wall! Stand a squad behind it", 3.0)
			"crystal_grows":
				hud.banner("The great crystal is whole again!" if e.kind == "great_crystal4" else "The crystal is mending!")
				hud.toast("It shoots by itself now. Keep raiders away from it" if e.kind != "great_crystal4" else "Stand back and watch what it does to raiders", 5.0)
			"hushed":
				hud.toast("Shhh! A husher makes towers stop shooting. Send a squad to it", 4.0)
			"meadow":
				hud.toast("The flock moves to fresh grass. Follow the flag", 5.0)
			"rustled":
				hud.toast("They've got a sheep! Stop them before they reach a boat", 3.0)
			"unmasked":
				hud.toast("That was no sheep!", 3.0)
			"huffs":
				hud.toast("He huffs... step out of the circle!", 3.0)
			"crops_grow":
				hud.banner("Look how the crops have grown!")
			"giant":
				hud.banner("Here he comes!" if e.angry else "THUMP! A giant!")
				if e.angry:
					hud.toast("Step out of the red circles, and spread out before he stomps", 7.0)
			"giant_tired":
				hud.banner("He's worn out. Off he goes")
			"giant_calm":
				hud.banner("The giant sits down and cries")
				hud.toast("\"I'm sorry! Zombies took over my lawn, and I had to leave my island...\"", 9.0)
			"giant_helps":
				hud.banner("The giant has had enough!")
				hud.toast("He bursts out of his hill to help. Anyone can lead him", 8.0)
			"roll":
				hud.toast("The giant rolled his boulder down that row. He has only one for each row!", 4.0)
			"ambush":
				if _building_at(int(e.tile)).get("kind", "") == "raider_fort":
					hud.banner("Storm the fort!")
					hud.toast("Beat the guards, then stand beside the fort. It shoots at you, so go in together", 8.0)
				else:
					hud.banner("It's an ambush!")
					hud.toast("Beat the guards, then stand beside the cage to open it", 8.0)
			"freed":
				hud.banner("The shipwright is free!")
				hud.toast("He walks to the beach by himself. Keep raiders away from him", 6.0)
			"aboard":
				hud.banner("He gets to work!")
				hud.toast("Guard the ship while he builds it", 5.0)
			"ship_grows":
				hud.banner("The ship is growing!")
			"wood_grows":
				hud.banner("The ram is growing!" if str(e.kind).begins_with("ram_frame") else "More wood is ready!")
			"fort_taken":
				hud.banner("The fort is ours!")
				hud.toast("It shoots for us now. Hold on, they want it back!", 6.0)
			"gate_down":
				hud.banner("The gate is down!")
			"tower_taken":
				hud.banner("A tower is ours!" if int(e.left) > 0 else "All four towers!")
				if int(e.left) == 0:
					hud.toast("Now walk with the king's ram to the keep", 5.0)
			"grail":
				hud.banner("The Grail!")
				hud.toast("Every squad stands up again. The Baron is coming back for his castle. Hold it!", 7.0)
			"grail_loose":
				hud.banner("The Baron is beaten!")
				hud.toast("Send a squad to the Grail, then bring it to King Arthur", 8.0)
			"grail_taken":
				hud.toast("They have it! Now bring it to King Arthur", 6.0)
			"grail_given":
				hud.banner("The Grail is home!")
				hud.toast("King Arthur can rest at last", 6.0)
			"kneels":
				if not _told_kneel:
					_told_kneel = true
					hud.toast("The king is down! Stand a squad beside him and he gets up", 5.0)
			"lance":
				if not _told_lance:
					_told_lance = true
					hud.toast("He's going to charge! Get off the red ground", 4.0)
			"boat_sunk":
				if not _told_sunk:
					_told_sunk = true
					hud.toast("You sank a boat! Ships and big rock throwers can do that", 4.0)
			"gunboat":
				hud.toast("A raider ship! It stays at sea and throws rocks. Your own ship can sink it", 6.0)
			"alight":
				hud.toast("Fire! A squad beside it puts it out faster", 3.0)
			"ship":
				hud.toast("It throws from out at sea! " + ("Set sail and fight it, or" if _me().get("ship", "") == "landed" else "Build trebuchets, or") + " send archers to the shore. Step out of the red circles", 9.0)
			"net":
				for s: Dictionary in _meta.squads:
					if int(s.id) == int(e.squad) and int(s.owner) == session.my_id:
						hud.toast("Your squad is caught in a net! Send another squad to free them", 5.0)
			"egg_taken":
				hud.toast(("Chomp! Some of the crops are gone. Plant them again for a few supplies" if e.get("eaten", false) else "Stop, thief! Catch it before it reaches the boats") if e.get("crop", false) else "A thief has an egg! Stop it before it reaches the boats", 3.0)
			"egg_gone":
				hud.banner("They got away with a sheep!" if not _meta.get("flock", {}).is_empty() else "They got away with an egg!" if not _meta.buildings.any(func(b: Dictionary) -> bool: return str(b.kind).begins_with("field")) else "They got away with some crops!")
			"cleared":
				hud.banner(("The flock is safe!  +%d supplies" % int(e.pay)) if not _meta.get("flock", {}).is_empty() else ("The crystal is safe!  +%d supplies" % int(e.pay)) if _meta.buildings.any(func(b: Dictionary) -> bool: return str(b.kind).begins_with("great_crystal")) else ("The hill is safe!  +%d supplies" % int(e.pay)) if not world.island.lawn.is_empty() else ("The harvest is safe!  +%d supplies" % int(e.pay)) if _meta.buildings.any(func(b: Dictionary) -> bool: return str(b.kind).begins_with("field")) else ("The keep still stands!  +%d supplies" % int(e.pay)) if _meta.buildings.any(func(b: Dictionary) -> bool: return b.kind == "old_hall") else ("The ship is safe!  +%d supplies" % int(e.pay)) if str(_meta.get("captive", "")) != "" else ("The workshop stands!  +%d supplies" % int(e.pay)) if _meta.buildings.any(func(b: Dictionary) -> bool: return b.kind == "great_workshop") else ("The eggs are safe!  +%d supplies" % int(e.pay)) if _meta.buildings.any(func(b: Dictionary) -> bool: return GameData.all().buildings[b.kind].has("eggs")) else "%d house%s saved!  +%d supplies" % [int(e.saved), "" if int(e.saved) == 1 else "s", int(e.pay)])
				if int(_me().get("builds", 0)) > 0 and not _to_mend().is_empty():
					hud.hint("Tap a golden ruin and the Crenellator builds it back. You can pick %d" % int(_me().builds))
				if str(_meta.get("boss_next", "")) != "":
					hud.toast("Next: the mother dragon herself. Get your archers and towers ready!" if str(_meta.boss_next) == "The mother dragon" else "Something big is rowing this way: %s!" % str(_meta.boss_next).replace("The ", "the "), 8.0)
			"boss":
				hud.banner("%s is here!" % str(GameData.all().units[e.kind].boss))


func _building_at(tile: int) -> Dictionary:
	for b: Dictionary in _meta.get("buildings", []):
		if int(b.tile) == tile:
			return b
	return {}


func _open_panel(tile: int) -> void:
	var b := _building_at(tile)
	if b.is_empty():
		_close_panel()
		return
	hud.panel.builder = ""
	hud.panel.locked = _meta.get("locked", [])
	for p: Dictionary in _meta.players:
		if int(p.id) == int(b.owner) and int(p.id) != session.my_id:
			hud.panel.builder = str(p.name)
	hud.panel.show_for(b, _me(), _meta.squads.filter(func(s: Dictionary) -> bool: return int(s.owner) == session.my_id), _meta.get("siege", false))
	var reach := 0.0
	if GameData.all().buildings[b.kind].has("attack"):
		_sync_rules()
		_rules.gear = _me().get("gear", {})
		_rules.training = _me().get("training", {})
		reach = _rules.range_of(b.kind, tile)
	world.mark_building(tile, reach)


## My ship is going round and I am choosing her beach: the next tap says where she lands. With my squads ashore, only after I tapped her card.
func _at_sea() -> bool:
	return str(_me().get("ship", "")) == "sailing" and (not _me().get("ashore", false) or _landing_her)


func _ship_kind() -> String:
	return CoreShip.kind_of(int(_me().get("perks", {}).get("ship", {}).get("size", 1)))


## The ship's card: on a beach she sets sail, at sea I get to pick a beach.
func _ship_tapped() -> void:
	_close_panel()
	_pick_tool("")
	hud.drop_tool()
	if str(_me().get("ship", "")) == "landed":
		session.command({"c": "cast_off"})
		sfx.play("tap", -8.0)
		hud.hint("Your ship shoots while she sails. Tap her card to land her somewhere else")
	else:
		_landing_her = not _landing_her
		hud.hint("Pick a golden beach for your ship" if _landing_her else "")
	hud.landing_her = _landing_her
	hud.show_meta(_meta, _selected)
	_refresh_marks()


func _me() -> Dictionary:
	for p: Dictionary in _meta.players:
		if int(p.id) == session.my_id:
			return p
	return {}


## True when the picked squad is a dragon: then a tap means FOOM, buildings or not.
func _has_dragon() -> bool:
	return _meta.get("squads", []).any(func(s: Dictionary) -> bool: return int(s.id) == _selected and s.kind == "dragon")


func _close_panel() -> void:
	hud.panel.close()
	world.mark_building(-1, 0.0)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_touch = true
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		_touch = false


## Every beach my ship could land on.
func _berths() -> Array:
	_sync_rules()
	return world.island.landings.map(func(l: Array) -> int: return l[0]).filter(func(t: int) -> bool: return _rules.why_not_build(t, "landed_ship") == "" and not _meta.players.any(func(p: Dictionary) -> bool: return str(p.get("ship", "")) == "landing" and int(p.berth) == t))


## The outline of my ship is the cursor while she sails: it floats along, and lies down on the beach she would land on.
func _aim_ship(at: Vector2) -> void:
	var spot := world.flat_spot(at)
	_berth = -1
	var best := 2.6
	for t: int in _berths():
		var off := Vector2(world.island.center_x(t), world.island.center_y(t)).distance_to(spot)
		if off < best:
			best = off
			_berth = t
	world.show_ghost(_berth, spot, int(_me().get("color", 0)), _ship_kind())


## Hovering a building with a mouse says what it is. Touch screens get the same from a tap.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_hover_at = event.position
		_hover_wait = 0.15
		if world.island != null and not _meta.is_empty() and _at_sea() and _tool == "" and not _touch:
			_aim_ship(event.position)
		hud.point_out("", Vector2.ZERO)


func _process(delta: float) -> void:
	_quiet += delta
	if not session.hosting and world.island == null:  # never leave anyone looking at an empty sea
		hud.hint("Rowing over to the others...")
		if _quiet > 12.0:
			_quiet = 0.0
			finished.emit("We couldn't reach the others. Try again.")
		return
	if _quiet > 2.5 and not _reported and not session.hosting and not _meta.is_empty() and not _meta.paused:
		hud.toast("Waiting for the host. Is the game still showing on their screen?")
	if _hover_wait <= 0.0:
		return
	_hover_wait -= delta
	if _hover_wait > 0.0 or world.island == null or _tool != "" or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return
	if get_viewport().gui_get_hovered_control() != null:
		return
	var b := _building_at(world.pick_tile(_hover_at))
	if not b.is_empty() and int(b.tile) != hud.panel.tile:
		var spec: Dictionary = GameData.all().buildings[b.kind]
		var more := "Tap to buy gear" if spec.family == "forge" else "Tap to upgrade"
		if spec.family != "forge" and BuildingPanel.open_upgrades(b.kind, int(_me().get("hearts", 0)), _meta.get("siege", false)).is_empty():
			more = "Fully upgraded" if spec.upgrades.is_empty() else ""
		hud.point_out(("%s\n%s\n%s" % [spec.name, UiKit._wrap(spec.blurb), more]).strip_edges(), _hover_at)


func _pick_squad(id: int) -> void:
	_close_panel()
	world.placing = false
	sfx.play("tap", -8.0)
	_tool = ""
	hud.drop_tool()
	_selected = -1 if id == _selected else id
	world.select(_selected)
	hud.show_meta(_meta, _selected)
	hud.hint(("Tap where the dragon should FOOM" if _has_dragon() else "Tap a tile to send them there") if _selected >= 0 else "")
	_refresh_marks()


func _pick_tool(kind: String) -> void:
	sfx.play("tap", -8.0)
	_tool = kind
	_close_panel()
	world.placing = kind != ""
	_selected = -1
	world.select(-1)
	hud.show_meta(_meta, _selected)
	if kind == "sheep":
		hud.hint("It walks to the enemy, then... boom")
	elif kind != "":
		hud.hint(GameData.all().buildings[kind].blurb + " Gold tiles are the best spots.")
	else:
		hud.hint("")
	_refresh_marks()


## Ruins of the old keep that I may ask to have rebuilt.
func _to_mend() -> Array:
	if int(_me().get("builds", 0)) < 1:
		return []
	return _meta.get("works", []).filter(func(w: Dictionary) -> bool: return not w.asked).map(func(w: Dictionary) -> int: return int(w.tile))


func _on_tile(tile: int) -> void:
	if _tool == "" and _selected < 0 and tile in _to_mend():
		session.command({"c": "rebuild", "tile": tile})
		sfx.play("build", -8.0)
		hud.toast("The Crenellator is on his way! Keep raiders off him", 3.0)
		return
	if _at_sea() and _tool == "" and _building_at(tile).is_empty():
		var before := _berth
		_aim_ship(get_viewport().get_mouse_position())
		if _berth < 0:
			hud.toast("Your ship needs a golden beach")
		elif _touch and _berth != before:
			hud.hint("Tap the ship again to land her there")
		else:
			session.command({"c": "land", "tile": _berth})
			_landing_her = false
			hud.landing_her = false
		return
	if _tool == "sheep":
		if tile >= 0:
			session.command({"c": "sheep", "tile": tile})
		else:
			_pick_tool("")
			hud.drop_tool()
	elif _tool != "":
		if tile >= 0:
			_sync_rules()
			var why := _rules.why_not_build(tile, _tool)
			if why != "":
				hud.toast(why.left(1).to_upper() + why.substr(1))
				return  # keep the tool in hand for another try
			session.command({"c": "build", "kind": _tool, "tile": tile})
			if GameData.all().buildings[_tool].family == "wall" and int(_me().get("supplies", 0)) >= 2 * int(GameData.all().buildings[_tool].cost):
				_refresh_marks()
				return  # walls come in rows: stay ready for the next piece
		_pick_tool("")
		hud.drop_tool()
	elif not _building_at(tile).is_empty() and not _has_dragon():
		sfx.play("tap", -8.0)
		if _selected >= 0:
			_pick_squad(_selected)
		hud.hint("")
		if hud.panel.tile == tile:
			_close_panel()
		else:
			_open_panel(tile)
	elif _selected < 0:
		_close_panel()
	else:
		if tile >= 0:
			session.command({"c": "move", "squad": _selected, "tile": tile})
			sfx.play("tap", -8.0)
			if _first_order:
				_first_order = false
				hud.toast("Drag to turn the island, scroll or pinch to zoom")
		_selected = -1
		world.select(-1)
		hud.show_meta(_meta, _selected)
		hud.hint("")
	_refresh_marks()


## Light up the tiles a tap would work on. Gold means a bonus.
func _refresh_marks() -> void:
	var colors := {}
	if world.island != null and not _meta.is_empty() and _at_sea() and _tool == "":
		for t: int in _berths():
			colors[t] = Color(Palette.GOLD, 0.85)
		world.show_marks(colors)
		return
	world.show_ghost(-1, Vector2.INF, 0)
	_berth = -1
	if world.island == null or _meta.is_empty() or (_tool == "" and _selected < 0):
		if world.island != null:
			for t: int in _to_mend() if not _meta.is_empty() else []:
				colors[t] = Color(Palette.GOLD, 0.85)
			world.show_marks(colors)
		return
	_sync_rules()
	for t in world.island.level.size():
		if world.island.level[t] == 0:
			continue
		if _tool == "" and _has_dragon():
			colors[t] = Color(Palette.EMBER, 0.4)
		elif _tool == "" or _tool == "sheep":
			if _rules.can_stand(t):
				colors[t] = Color(1, 1, 1, 0.26)
		elif _rules.why_not_build(t, _tool) == "":
			colors[t] = Color(Palette.GOLD, 0.85) if not _rules.bonuses_for(_tool, t).is_empty() else Color(1, 1, 1, 0.3)
	world.show_marks(colors)


## Guests have no running game to ask, so a still copy of the core answers "may I build here?".
## Using the core itself means the hint and the host can never disagree about the rules.
func _sync_rules() -> void:
	if _rules == null:
		_rules = CoreSim.new(GameData.all(), 1)
	_rules.island = world.island
	if _rules._buckets.size() != world.island.level.size():  # home islands are bigger than most: without this, their far end could not be built on
		_rules._buckets.resize(world.island.level.size())
		_rules._rebuild_buckets()
	_rules.buildings.clear()
	for b: Dictionary in _meta.buildings:
		var copy := CoreBuilding.new()
		copy.kind = b.kind
		copy.spec = _rules.building_specs[b.kind]
		copy.tile = int(b.tile)
		_rules.buildings[copy.tile] = copy


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo() or _meta.is_empty():
		return
	if event.keycode == KEY_ESCAPE:
		if hud.panel.visible:
			_close_panel()
		elif _tool != "":
			hud.drop_tool()
			_pick_tool("")
		elif _selected >= 0:
			_pick_squad(_selected)
	elif event.keycode >= KEY_1 and event.keycode <= KEY_9:
		var mine: Array = _meta.squads.filter(func(s: Dictionary) -> bool: return int(s.owner) in [session.my_id, -1])
		if event.keycode - KEY_1 < mine.size():
			_pick_squad(int(mine[event.keycode - KEY_1].id))
	elif event.keycode == KEY_P:
		session.command({"c": "pause"})
	elif event.keycode == KEY_SPACE:
		session.command({"c": "next_wave"})
