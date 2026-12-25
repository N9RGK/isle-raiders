extends Node
## Switches between the menu, home islands and battles. Holds the campaign, and the party while friends play one together.

static var opens_at_home := true  # tests start from the menu

var _screen: Node
var _backdrop: WorldView
var _campaign: CoreCampaign
var _party: Party
var _joining: Meetpoint
var _retry := 0.0  # seconds until we look for the relay again
var _not_now := {}  # campaigns we said no to
var _maps := MapShelf.new()
var _box: CallBox  # the alliance's horn calls, over the home island and the map maker
var _back_to := ""  # the room we fell out of in the middle of a battle
var _back_tries := 0
var _battle: GameSession  # host: a battle that runs here while I am at home
var _jumping := false  # we are on our way into a friend's battle


func _ready() -> void:
	get_tree().auto_accept_quit = true
	add_child(_maps)
	_maps.changed.connect(func() -> void: _campaign.maps = _maps.pool())
	_campaign = Save.load_campaign()
	if _campaign.begun() and not Menu.has_link() and opens_at_home:
		_show_home("")  # your island is simply there
	else:
		_show_menu("")


func _swap(next: Node) -> void:
	if _screen != null:
		_screen.queue_free()
	_remove_backdrop()
	_screen = next
	add_child(next)
	_place_box()


func _remove_backdrop() -> void:
	if _backdrop != null:
		_backdrop.queue_free()
		_backdrop = null


func _show_menu(note: String) -> void:
	var menu := Menu.new()
	_swap(menu)
	_backdrop = WorldView.new()
	add_child(_backdrop)
	var sim := CoreSim.new(GameData.all(), randi_range(1, 9999))
	_backdrop.show_island(sim.island, 0)
	_backdrop.show_meta(sim.meta())
	sim.dispose()
	_backdrop.rig.set_process_unhandled_input(false)
	_backdrop.rig.aside = -2.6
	menu.campaign.connect(func(_player_name: String) -> void: _show_home(""))
	menu.alone.connect(func(player_name: String) -> void:
		_start().session.play_alone(player_name))
	menu.host.connect(func(net: Meetpoint, together: bool) -> void:
		if together:
			_load_campaign()
			_new_party()
			_party.host_on(net, _campaign)
			_show_home("")
			return
		var m := _start()
		m.add_child(net)
		m.session.host_online(net, Menu.player_name()))
	menu.join.connect(_join)
	menu.make_maps.connect(func() -> void: _show_editor(null, func() -> void: _show_menu("")))
	if note != "":
		menu.say(note)


## Only the room itself can say whether it is a shared campaign or a quick game, so get in first.
func _join(net: Meetpoint, code: String) -> void:
	_joining = net
	if net.get_parent() == null:
		add_child(net)
	net.welcomed.connect(func(you: int, host: int, room: String) -> void:
		_joining = null
		_back_to = ""
		if net.room_info.get("party") == true:
			_load_campaign()
			_new_party()
			_party.enter(net, _campaign, you, host, room, _jumping)
			_jumping = false
			if _screen is HomeScreen:
				_screen.take_party(_party)
			else:
				_show_home("")
			return
		var m := _start()
		net.reparent(m)
		m.session.is_alliance.connect(func() -> void:  # an old home server didn't tell us
			net.reparent(self)
			_load_campaign()
			_new_party()
			_party.enter(net, _campaign, you, host, room)
			_show_home(""), CONNECT_ONE_SHOT | CONNECT_DEFERRED)
		m.session.enter(net, you, host, Menu.player_name())
		m.hud.show_room(room), CONNECT_ONE_SHOT)
	net.refused.connect(func(why: String) -> void: _join_failed({"no-room": "No game has that code.", "full": "That game is full."}.get(why, "The server said: " + why)))
	net.lost.connect(func(why: String) -> void: _join_failed("Sorry, %s." % why))
	net.join_code(code, Menu.player_name())


func _join_failed(why: String) -> void:
	if _joining == null:
		return
	_joining.queue_free()
	_joining = null
	_jumping = false
	if _back_to != "" and _screen is HomeScreen:
		_retry = 6.0
		_try_back()
		return
	if _screen is HomeScreen:
		_screen.hud.toast(why, 4.0)
		_retry = 3.0
	else:
		_show_menu(why)


func _load_campaign() -> void:
	if _campaign == null:
		_campaign = Save.load_campaign()
	if not _campaign.begun():
		_campaign.start(randi_range(1, 900000))
		Save.store(_campaign)


func _new_party() -> void:
	_party = Party.new()
	add_child(_party)
	_party.sail.connect(_party_sails)
	_party.set_off.connect(func(setup: Dictionary) -> void:
		_drop_battle()
		_battle = GameSession.new()
		add_child(_battle)
		_battle.trip = setup
		_watch_battle()
		_battle.host_here(_party.net, Menu.player_name(), false))
	_party.stepped_out.connect(func(id: int) -> void:
		if _battle != null:
			_battle.step_out(id)
		elif _screen is MatchScreen and _screen.session.party:
			_screen.session.step_out(id))
	_party.deserted.connect(_drop_battle)
	_box = CallBox.new()
	_box.party = _party
	_party.add_child(_box)
	_box.rang.connect(func() -> void:
		if _screen is HomeScreen or _screen is EditorScreen:
			_screen.sfx.play("horn", -8.0))
	_place_box()
	_party.ended.connect(_party_ended)
	_party.old_server.connect(func() -> void:
		if _screen is HomeScreen:
			_screen.hud.toast("The main computer is running an old version. Close its black Isle Raiders window and open it again", 30.0))
	_party.found.connect(func(rooms: Array) -> void:
		if _screen is HomeScreen:
			_screen.hud.show_found(rooms, _not_now))


## A battle that runs here without me: when it is decided, everyone is at home again.
func _watch_battle() -> void:
	var b := _battle
	b.meta_changed.connect(func(meta: Dictionary) -> void:
		if b == _battle and meta.phase in ["won", "lost"]:
			_battle = null
			b.queue_free()  # at the end of this frame, when the others have been told
			if _party != null:
				_party.battle_over())


func _drop_battle() -> void:
	if _battle != null:
		_battle.queue_free()
		_battle = null


func _place_box() -> void:
	if _party != null and is_instance_valid(_box):
		_box.show_over("home" if _screen is HomeScreen else ("maps" if _screen is EditorScreen else ""))


## The connection is gone, or the host asked us to leave. Your island is yours: carry on there, and look for friends again.
func _party_ended(why: String) -> void:
	var was_hosting := _party.hosting
	var back := _party.code if _party.dropped and _party._in and not was_hosting else ""
	_party.queue_free()
	_party = null
	_drop_battle()
	_retry = 6.0
	if _screen is HomeScreen:
		_screen.drop_party(why)
	elif _screen is EditorScreen:
		_screen.hud.together = false
	elif _screen is MatchScreen and _screen.session.party and not was_hosting and not _screen.reported():
		_show_home(why + (" Going back in..." if back != "" else " That trip doesn't count."))
	if back != "":  # a hiccup: straight back to the friends, where your squads are waiting
		_back_to = back
		_back_tries = 6
		_try_back()


func _try_back() -> void:
	get_tree().create_timer(1.5).timeout.connect(func() -> void:
		if _back_to != "" and _back_tries > 0 and _screen is HomeScreen and _joining == null and (_party == null or _party.members.size() < 2):
			_back_tries -= 1
			_go_to(_back_to, true)
		else:
			_back_to = "")


## On the family network every campaign is open to friends from the start. Nobody has to plan it.
func _open_up() -> void:
	var net := Meetpoint.new()
	add_child(net)
	net.opened.connect(func() -> void:
		if _party != null or _joining != null or not (_screen is HomeScreen or _screen is EditorScreen):
			net.queue_free()
			return
		_new_party()
		_party.host_on(net, _campaign)
		if _screen is HomeScreen:
			_screen.take_party(_party)
		else:
			_screen.hud.together = true, CONNECT_ONE_SHOT)
	net.lost.connect(func(_why: String) -> void:
		if _party == null:
			net.queue_free()
			_retry = 15.0)
	net.open()


## Leave my own empty room for a friend's.
func _go_to(code: String, into_battle := false) -> void:
	_jumping = into_battle
	if _party != null:
		_party.leave()
		_party = null
	_screen.drop_party("")
	var net := Meetpoint.new()
	add_child(net)
	_joining = net
	net.opened.connect(func() -> void: _join(net, code), CONNECT_ONE_SHOT)
	net.lost.connect(func(_why: String) -> void: _join_failed("That didn't work. Trying again soon."))
	net.open()


func _leave_party() -> void:
	_drop_battle()
	if _party != null:
		_party.leave()
		_party = null
	_show_menu("")


## The campaign's own screen: your island, between battles. With a party, friends are building theirs at the same time.
func _show_home(note: String) -> void:
	_load_campaign()
	var home := HomeScreen.new()
	home.campaign = _campaign
	home.party = _party
	home.note = note
	home.changed.connect(func() -> void: Save.store(_campaign))
	home.quit.connect(_leave_party)
	home.hud.make_maps.connect(func() -> void: _show_editor(null, func() -> void: _show_home("")))
	home.hud.join_found.connect(_go_to)
	home.hud.invite.connect(_open_up)
	home.sail.connect(func(setup: Dictionary) -> void:
		var m := _start_trip()
		m.session.trip = setup
		m.session.play_alone(Menu.player_name()))
	_swap(home)


## I am in: everyone who said so goes at once.
func _party_sails(setup: Dictionary) -> void:
	if _party.hosting and setup.is_empty():  # back into the battle that runs here
		if _battle != null:
			var running := _battle
			_battle = null
			var back := _start_trip(running)
			back.session.my_color = int(_party.me().get("color", Menu.saved_color()))
			back.session.come_aboard()
			back.hud.show_room(_party.code)
		return
	_drop_battle()
	var m := _start_trip()
	m.session.party = true
	m.session.my_color = int(_party.me().get("color", Menu.saved_color()))
	m.hud.show_room(_party.code)
	if _party.hosting:
		m.session.trip = setup
		m.session.host_here(_party.net, Menu.player_name())
	else:
		m.session.enter(_party.net, _party.my_id, _party.host_id, Menu.player_name())


func _start_trip(running: GameSession = null) -> MatchScreen:
	var m := _start(func(why: String) -> void:
		_show_home(why + " That trip doesn't count." if why != "" else ""), running)
	m.left.disconnect(_leave_match)
	m.left.connect(func() -> void:
		if _party != null and m.session.party and not m.reported():  # you can always sail home. The alliance stays
			if _party.hosting:
				_battle = m.session
				_battle.reparent(self)
				_watch_battle()
			_party.step_out()
		_show_home(""))
	m.session.perks = _campaign.perks()
	return m


## The map maker. after: where "Done" leads.
func _show_editor(map: CoreMap, after: Callable) -> void:
	_load_campaign()
	var e := EditorScreen.new()
	e.shelf = _maps
	e.map = map
	e.together = _party != null
	e.done.connect(func() -> void:
		_campaign.maps = _maps.pool()
		after.call())
	e.play.connect(func(m: CoreMap) -> void:
		var again := func(_why := "") -> void: _show_editor(m if _maps.is_mine(m.id) else null, after)
		var trial := _start(again)
		trial.left.disconnect(_leave_match)
		trial.left.connect(again)
		trial.hud.again_words = "Play it again"
		trial.session.ground = m
		trial.session.play_alone(Menu.player_name()))
	e.ask_everyone.connect(func(m: CoreMap) -> void:
		_show_home("Waiting for the other horns")
		if _party != null:
			_party.ask_for_map(m))
	_swap(e)


func _leave_match() -> void:
	_show_menu("")


func _start(after := _show_menu, running: GameSession = null) -> MatchScreen:
	var m := MatchScreen.new()
	if running != null:
		m.session.free()
		m.session = running
	m.session.my_color = Menu.saved_color()
	m.session.maps = _maps.pool()
	_swap(m)
	m.left.connect(_leave_match)
	m.trip_over.connect(func(trip: Dictionary, facts: Dictionary, said: Array[Dictionary]) -> void:  # however someone got here, they earned it
		_load_campaign()
		said.append_array(_campaign.finish(trip, facts))
		said.append({"icon": "star_heart", "text": "Now you have %d gold and %d Star Heart%s" % [_campaign.home.gold, _campaign.home.hearts, "" if int(_campaign.home.hearts) == 1 else "s"]})
		Save.store(_campaign)
		if _party != null:
			_party.battle_over()
			m.session.go_quiet.call_deferred())  # the others hear the end of it first
	m.pool_reached.connect(func(pool: int) -> void:
		_load_campaign()
		_campaign.reached_pool(pool)
		Save.store(_campaign))
	m.finished.connect(func(why: String) -> void:
		if m == _screen:  # one that is already on its way out has nothing more to say
			after.call(why))
	return m


func _process(delta: float) -> void:
	if (_screen is HomeScreen or _screen is EditorScreen) and _party == null and _joining == null and Meetpoint.among_friends():
		_retry -= delta
		if _retry <= 0.0:
			_retry = 15.0
			_open_up()
	if _backdrop != null:
		_backdrop.rig.yaw += delta * 0.05
