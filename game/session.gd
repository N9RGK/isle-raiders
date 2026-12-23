class_name GameSession
extends Node
## One match, seen the same way whether you play alone, host, or join.
## The view and HUD only listen to these signals and call command(). They never touch the core.
##   alone or host: runs CoreSim here, and (hosting) sends what it sees to everyone.
##   joined:        sends commands to the host and shows what comes back.

signal island_ready(island: Dictionary, my_id: int)
signal meta_changed(meta: Dictionary)
signal snapshot(state: Dictionary)
signal events(list: Array)
signal notice(text: String)
signal ended(why: String)
signal room_ready(code: String)

enum Msg { HELLO = 1, FULL = 2, META = 3, SNAP = 4, EVENTS = 5, CMD = 6, NOTICE = 7 }

const TICKS_PER_SNAPSHOT := 2

var my_id := 0
var my_name := "Captain"
var my_color := -1  # the color this player likes, -1 for any
var hosting := false  # true when this computer runs the game, alone or not
var sim: CoreSim
var speed := 1.0  # tests use this to hurry

var _net: Meetpoint
var _host_id := 0
var _has_island := false  # a guest ignores everything until the island itself has arrived
var _clock := 0.0
var _sent_meta := -1
var _events: Array = []


func play_alone(player_name: String, seed_value: int = 0) -> void:
	my_name = player_name
	hosting = true
	new_island(seed_value)


func host_online(net: Meetpoint, player_name: String) -> void:
	_net = net
	my_name = player_name
	hosting = true
	_wire()
	_net.hosted.connect(func(code: String) -> void:
		room_ready.emit(code)
		new_island())
	_net.host_room(player_name + "'s islands", int(GameData.all().rules.max_players))


func join_online(net: Meetpoint, code: String, player_name: String) -> void:
	_net = net
	my_name = player_name
	hosting = false
	_wire()
	_net.welcomed.connect(func(you: int, host: int, room_code: String) -> void:
		my_id = you
		_host_id = host
		room_ready.emit(room_code)
		_send(_host_id, Msg.HELLO, {"name": my_name, "color": my_color}))
	_net.join_code(code, player_name)


func _wire() -> void:
	_net.data.connect(_on_data)
	_net.peer_left.connect(_on_left)
	_net.host_changed.connect(func(_id: int) -> void:
		if not hosting:
			ended.emit("The host left the game."))
	_net.lost.connect(func(why: String) -> void: ended.emit("Sorry, %s." % why))
	_net.refused.connect(func(code: String) -> void:
		if sim == null:
			ended.emit({"no-room": "No game has that code.", "full": "That game is full."}.get(code, "The server said: " + code)))


func _exit_tree() -> void:
	if sim != null:
		sim.dispose()


## Host only: a fresh island with the same players.
func new_island(seed_value: int = 0) -> void:
	if not hosting:
		return
	var people := {my_id: [my_name, my_color]}
	if sim != null:
		for p: Dictionary in sim.players.values():
			people[p.id] = [p.name, p.color]
		sim.dispose()
	sim = CoreSim.new(GameData.all(), seed_value if seed_value > 0 else randi_range(1, 999999))
	for id: int in people:
		sim.add_player(id, people[id][0], people[id][1])
	_events.clear()
	_sent_meta = -1
	_clock = 0.0
	island_ready.emit(sim.island.to_dict(), my_id)
	_send(Meetpoint.EVERYONE, Msg.FULL, {"island": sim.island.to_dict()})
	_publish()


func command(cmd: Dictionary) -> void:
	if hosting:
		var why := sim.apply(my_id, cmd)
		if why != "":
			notice.emit(why)
		_maybe_sail()
	else:
		_send(_host_id, Msg.CMD, cmd)


## Starts the new island once the group has voted for it.
func _maybe_sail() -> void:
	if sim != null and sim.sail_away:
		new_island()


func _process(delta: float) -> void:
	if not hosting or sim == null:
		return
	if sim.paused:  # nothing moves, but orders still count and everyone must see them
		_clock = 0.0
		_events.append_array(sim.take_events())
		if sim.meta_version != _sent_meta or not _events.is_empty():
			_publish()
		return
	# Never try to catch up more than a quarter second, or a slow machine falls further behind.
	_clock = minf(_clock + delta * speed, 0.25 * maxf(1.0, speed))
	while _clock >= sim.dt:
		_clock -= sim.dt
		sim.step()
		_events.append_array(sim.take_events())
		if sim.tick % TICKS_PER_SNAPSHOT == 0:
			_publish()


func _publish() -> void:
	if sim.meta_version != _sent_meta:
		_sent_meta = sim.meta_version
		var facts := sim.meta()
		meta_changed.emit(facts)
		_send(Meetpoint.EVERYONE, Msg.META, facts)
	var packed := CoreCodec.pack(sim)
	snapshot.emit(CoreCodec.unpack(packed))  # the host sees exactly what guests see
	_send_bytes(Meetpoint.EVERYONE, Msg.SNAP, packed)
	if not _events.is_empty():
		var list := _events
		_events = []
		events.emit(list)
		_send(Meetpoint.EVERYONE, Msg.EVENTS, {"list": list})


func _send(to: int, type: Msg, what: Dictionary) -> void:
	_send_bytes(to, type, JSON.stringify(what).to_utf8_buffer())


func _send_bytes(to: int, type: Msg, body: PackedByteArray) -> void:
	if _net == null:
		return
	var out := PackedByteArray([type])
	out.append_array(body)
	_net.send(to, out)


func _on_data(from: int, bytes: PackedByteArray) -> void:
	var type := bytes[0]
	var body := bytes.slice(1)
	if type == Msg.SNAP:
		if not hosting and from == _host_id and _has_island:
			var state := CoreCodec.unpack(body)
			if not state.is_empty():
				snapshot.emit(state)
		return
	var json := JSON.new()
	if json.parse(body.get_string_from_utf8()) != OK or not json.data is Dictionary:
		return
	var d: Dictionary = json.data
	if hosting:
		if type == Msg.HELLO and sim != null and not sim.players.has(from):
			sim.add_player(from, str(d.get("name", "Friend")), sim._whole(d.get("color")))
			_send(from, Msg.FULL, {"island": sim.island.to_dict()})
			_send(from, Msg.META, sim.meta())
			notice.emit("%s joined" % sim.players[from].name)
		elif type == Msg.CMD and sim != null:
			var why := sim.apply(from, d)
			if why != "":
				_send(from, Msg.NOTICE, {"text": why})
			_maybe_sail()
		return
	if from != _host_id or (type != Msg.FULL and not _has_island):
		return
	match type:
		Msg.FULL:
			_has_island = true
			island_ready.emit(d.island, my_id)
		Msg.META: meta_changed.emit(d)
		Msg.EVENTS: events.emit(d.list)
		Msg.NOTICE: notice.emit(str(d.text))


func _on_left(id: int) -> void:
	if hosting and sim != null and sim.players.has(id):
		notice.emit("%s left. Anyone can lead their squads." % sim.players[id].name)
		sim.remove_player(id)
		_maybe_sail.call_deferred()
	elif not hosting and id == _host_id:
		ended.emit("The host left the game.")
