extends Node
## Switches between the menu and a match.

var _screen: Node
var _backdrop: WorldView
var _campaign: CoreCampaign


func _ready() -> void:
	get_tree().auto_accept_quit = true
	_show_menu("")


func _swap(next: Node) -> void:
	if _screen != null:
		_screen.queue_free()
	_screen = next
	add_child(next)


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
	menu.host.connect(func(net: Meetpoint, player_name: String) -> void:
		var m := _start()
		m.add_child(net)
		m.session.host_online(net, player_name))
	menu.join.connect(func(net: Meetpoint, code: String, player_name: String) -> void:
		# A code can lead to a friend's expedition too, so bring what your campaign gives you.
		if _campaign == null:
			_campaign = Save.load_campaign()
		var m := _start_trip(_show_menu) if _campaign.begun() else _start()
		m.add_child(net)
		m.session.join_online(net, code, player_name))
	if note != "":
		menu.say(note)


## The campaign's own screen: your island, between battles.
func _show_home(note: String) -> void:
	if _backdrop != null:
		_backdrop.queue_free()
		_backdrop = null
	if _campaign == null:
		_campaign = Save.load_campaign()
	if not _campaign.begun():
		_campaign.start(randi_range(1, 900000))
		Save.store(_campaign)
	var home := HomeScreen.new()
	home.campaign = _campaign
	home.note = note
	home.changed.connect(func() -> void: Save.store(_campaign))
	home.quit.connect(_show_menu.bind(""))
	home.sail.connect(func(net: Meetpoint, setup: Dictionary) -> void:
		var m := _start_trip()
		m.session.trip = setup
		if net == null:
			m.session.play_alone(Menu.player_name())
		else:
			m.add_child(net)
			m.session.host_online(net, Menu.player_name()))
	home.join.connect(func(net: Meetpoint, code: String) -> void:
		var m := _start_trip()
		m.add_child(net)
		m.session.join_online(net, code, Menu.player_name()))
	_swap(home)


func _start_trip(after := _show_home) -> MatchScreen:
	var m := _start(after)
	m.session.perks = _campaign.perks()
	m.trip_over.connect(func(trip: Dictionary, facts: Dictionary, said: Array[Dictionary]) -> void:
		said.append_array(_campaign.finish(trip, facts))
		Save.store(_campaign))
	return m


func _start(after := _show_menu) -> MatchScreen:
	if _backdrop != null:
		_backdrop.queue_free()
		_backdrop = null
	var m := MatchScreen.new()
	m.session.my_color = Menu.saved_color()
	_swap(m)
	m.finished.connect(after)
	return m


func _process(delta: float) -> void:
	if _backdrop != null:
		_backdrop.rig.yaw += delta * 0.05
