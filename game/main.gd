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
		if net.room_info.get("party") == true:
			_load_campaign()
			_new_party()
			_party.enter(net, _campaign, you, host, room)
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
	_party.ended.connect(_party_ended)
	_party.old_server.connect(func() -> void:
		if _screen is HomeScreen:
			_screen.hud.toast("The main computer is running an old version. Close its black Isle Raiders window and open it again", 30.0))
	_party.found.connect(func(rooms: Array) -> void:
		if _screen is HomeScreen:
			_screen.hud.show_found(rooms, _not_now))


## The connection is gone, or the host asked us to leave. Your island is yours: carry on there, and look for friends again.
func _party_ended(why: String) -> void:
	var was_hosting := _party.hosting
	_party.queue_free()
	_party = null
	_retry = 6.0
	if _screen is HomeScreen:
		_screen.drop_party(why)
	elif _screen is EditorScreen:
		_screen.hud.together = false
	elif _screen is MatchScreen and _screen.session.party and not was_hosting and not _screen.reported():
		_show_home(why + " That trip doesn't count.")


## On the family network every campaign is open to friends from the start. Nobody has to plan it.
func _open_up() -> void:
	var net := Meetpoint.new()
	add_child(net)
	net.opened.connect(func() -> void:
		if _party != null or _joining != null or not _screen is HomeScreen:
			net.queue_free()
			return
		_new_party()
		_party.host_on(net, _campaign)
		_screen.take_party(_party), CONNECT_ONE_SHOT)
	net.lost.connect(func(_why: String) -> void:
		if _party == null:
			net.queue_free()
			_retry = 15.0)
	net.open()


## Leave my own empty room for a friend's.
func _go_to(code: String) -> void:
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


## Everyone goes at once, wherever they are: still building, or still looking at the last reward.
func _party_sails(setup: Dictionary) -> void:
	var m := _start_trip()
	m.session.party = true
	m.session.my_color = int(_party.me().get("color", Menu.saved_color()))
	m.hud.show_room(_party.code)
	if _party.hosting:
		m.session.trip = setup
		m.session.host_here(_party.net, Menu.player_name())
	else:
		m.session.enter(_party.net, _party.my_id, _party.host_id, Menu.player_name())


func _start_trip() -> MatchScreen:
	var m := _start(func(why: String) -> void:
		_show_home(why + " That trip doesn't count." if why != "" else ""))
	m.left.disconnect(_leave_match)
	m.left.connect(func() -> void:
		if _party != null and not m.reported():  # walking out of a battle leaves the alliance; once it is over, it is just going home
			_party.leave()
			_party = null
			_retry = 6.0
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


func _start(after := _show_menu) -> MatchScreen:
	var m := MatchScreen.new()
	m.session.my_color = Menu.saved_color()
	m.session.maps = _maps.pool()
	_swap(m)
	m.left.connect(_leave_match)
	m.trip_over.connect(func(trip: Dictionary, facts: Dictionary, said: Array[Dictionary]) -> void:  # however someone got here, they earned it
		_load_campaign()
		said.append_array(_campaign.finish(trip, facts))
		Save.store(_campaign)
		if _party != null:
			_party.battle_over())
	m.finished.connect(func(why: String) -> void:
		if m == _screen:  # one that is already on its way out has nothing more to say
			after.call(why))
	return m


func _process(delta: float) -> void:
	if _screen is HomeScreen and _party == null and _joining == null and Meetpoint.among_friends():
		_retry -= delta
		if _retry <= 0.0:
			_retry = 15.0
			_open_up()
	if _backdrop != null:
		_backdrop.rig.yaw += delta * 0.05
