extends Node
## Switches between the menu and a match.

var _screen: Node
var _backdrop: WorldView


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
	menu.alone.connect(func(player_name: String) -> void:
		_start().session.play_alone(player_name))
	menu.host.connect(func(net: Meetpoint, player_name: String) -> void:
		var m := _start()
		m.add_child(net)
		m.session.host_online(net, player_name))
	menu.join.connect(func(net: Meetpoint, code: String, player_name: String) -> void:
		var m := _start()
		m.add_child(net)
		m.session.join_online(net, code, player_name))
	if note != "":
		menu.say(note)


func _start() -> MatchScreen:
	if _backdrop != null:
		_backdrop.queue_free()
		_backdrop = null
	var m := MatchScreen.new()
	m.session.my_color = Menu.saved_color()
	_swap(m)
	m.finished.connect(_show_menu)
	return m


func _process(delta: float) -> void:
	if _backdrop != null:
		_backdrop.rig.yaw += delta * 0.05
