class_name HomeScreen
extends Node
## Your own island between battles. Shows a CoreCampaign, passes on what the player wants to change, and listens for friends' horns.

signal sail(net: Meetpoint, setup: Dictionary)  # net is null when nobody can be called
signal join(net: Meetpoint, code: String)
signal changed  # time to save
signal quit

const LISTEN_EVERY := 3.0

var campaign: CoreCampaign
var note := ""  # something to say on arrival
var world := WorldView.new()
var hud := HomeHud.new()
var sfx := Sfx.new()

var _sim: CoreSim
var _tool := ""
var _moving := -1
var _net: Meetpoint
var _wait := 0.0


func _ready() -> void:
	add_child(sfx)
	add_child(world)
	add_child(hud)
	world.tile_tapped.connect(_on_tile)
	world.squad_tapped.connect(func(_id: int) -> void: hud.toast("Your squads. Tap their cards to bring a different kind"))
	hud.quit.connect(func() -> void: quit.emit())
	hud.tool_picked.connect(_pick_tool)
	hud.color_picked.connect(func(i: int) -> void:
		Menu.save_color(i)
		_refresh())
	hud.squad_changed.connect(func(slot: int) -> void:
		campaign.next_pick(slot)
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
	hud.horn.connect(func(choice: String) -> void: _sail(campaign.trip_setup(choice), true))
	hud.defend.connect(func(call_friends: bool) -> void: _sail(campaign.attack_setup(), call_friends))
	hud.answer.connect(func(code: String) -> void:
		if _net != null and _net.is_open():
			sfx.play("horn", -6.0)
			join.emit(_hand_over(), code))
	hud.keep.connect(func(id: String) -> void:
		var why := campaign.keep_forever(id, randi_range(1, 900000))
		if why == "":
			changed.emit()
			_arrive()
			hud.banner("A new island!")
			sfx.play("win", -6.0))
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
	_listen()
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
	elif int(campaign.home.trips) == 0 and campaign.home.buildings.size() == 1:
		hud.hint("This is your island. Build a gold mine or a farm, then sound the horn")


## The home island is drawn from a battle that never starts, so it looks and measures exactly like the real thing.
func _refresh() -> void:
	if _sim != null:
		_sim.dispose()
	_sim = campaign.home_sim()
	_sim.add_player(0, Menu.player_name(), Menu.saved_color(), campaign.perks())
	world.show_meta(_sim.meta())
	world.show_snapshot(CoreCodec.unpack(CoreCodec.pack(_sim)))
	hud.show_campaign(campaign, _tool)
	_refresh_marks()


func _done(sound: String) -> void:
	sfx.play(sound, -6.0)
	changed.emit()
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
			if _sim.why_not_build(t, kind) == "":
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
	hud.hint(str(GameData.all().buildings[kind].blurb) if kind != "" else "")
	_refresh_marks()


func _on_tile(tile: int) -> void:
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
		if campaign.shop().get(kind, 9999) > int(campaign.home.gold) or campaign.main_of(kind) != "":
			_pick_tool("")
		_done("build")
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


func _upgrade(tile: int) -> void:
	var why := campaign.why_not_upgrade(tile)
	if why == "" and campaign.main_of(campaign.at(tile).kind) == "keep":
		_close_panel()
		hud.ask_defend(campaign, _net != null and _net.is_open())
		return
	if why == "":
		why = campaign.upgrade(tile)
		world.effects.puff(world.terrain.tile_top(tile) + Vector3(0, 0.5, 0), Palette.GOLD, 14, 0.17)
	_say(why, "build")
	if why == "":
		hud.show_panel(campaign, tile)


# ---------------------------------------------------------------- horns

func _sail(setup: Dictionary, call_friends: bool) -> void:
	sfx.play("horn", -4.0)
	sail.emit(_hand_over() if call_friends and _net != null and _net.is_open() else null, setup)


## Quietly asks the relay every few seconds whether a friend has sounded a horn. No relay, no problem: you can sail alone.
func _listen() -> void:
	_net = Meetpoint.new()
	add_child(_net)
	_net.rooms_listed.connect(func(rooms: Array) -> void:
		hud.show_calls(rooms.filter(func(r: Dictionary) -> bool:
			return r.get("info") is Dictionary and r.info.has("horn") and r.has("code") and int(r.players) < int(r.max))))
	_net.opened.connect(func() -> void: _net.list_rooms())
	_net.lost.connect(func(_why: String) -> void:
		hud.show_calls([])
		_net.queue_free()
		_net = null
		_wait = -20.0)
	_net.open()


func _process(delta: float) -> void:
	_wait += delta
	if _net == null:
		if _wait > 0.0:
			_wait = 0.0
			_listen()
	elif _wait > LISTEN_EVERY and _net.is_open():
		_wait = 0.0
		_net.list_rooms()


## The open connection moves to the battle, so home lets go of it.
func _hand_over() -> Meetpoint:
	var net := _net
	_net = null
	set_process(false)
	remove_child(net)
	for s: Signal in [net.rooms_listed, net.opened, net.lost]:
		for c: Dictionary in s.get_connections():
			s.disconnect(c.callable)
	return net


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and event.keycode == KEY_ESCAPE:
		if not hud.close_card():
			_pick_tool("")
