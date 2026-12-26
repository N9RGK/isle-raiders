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
signal is_alliance  # we came in as if to a quick game, but this room is an alliance

enum Msg { HELLO = 1, FULL = 2, META = 3, SNAP = 4, EVENTS = 5, CMD = 6, NOTICE = 7, BYE = 8 }

const ABOUT_A_BATTLE := [Msg.FULL, Msg.META, Msg.SNAP, Msg.EVENTS, Msg.CMD]
const KICKED := "user://kicked.cfg"  # device id -> when they may come back, in seconds since 1970
const TICKS_PER_SNAPSHOT := 2

var my_id := 0
var my_name := "Captain"
## For the campaign. trip: how this battle starts, from CoreCampaign (host only). perks: what I bring from home.
var trip := {}
var perks := {}
## Islands the family made. ground: play exactly this one (from the map maker). maps: a quick game sometimes lands on one of these.
var ground: CoreMap
var maps: Array = []
var my_color := -1  # the color this player likes, -1 for any
var hosting := false  # true when this computer runs the game, alone or not
var sim: CoreSim
var speed := 1.0  # tests use this to hurry

var _net: Meetpoint
var _host_id := 0
var _devices := {}  # host only: player id -> the id of their browser, to know them again after a kick
var _over := false
var _quiet := false
var _told := {}  # the room facts the relay has now
## Host only, shared campaigns: I am not in the battle myself, but it runs here.
var _at_home := false
var party := false  # this battle is part of a shared campaign: Party owns the room and its comings and goings
var _has_island := false  # a guest ignores everything until the island itself has arrived
var _clock := 0.0
var _sent_meta := -1
var _events: Array = []
## Every battle has a number, and all its messages carry it. Late news from an earlier one is thrown away: its dead have the same numbers as our living.
var _battle := 0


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
	_told = _room_facts()
	_net.host_room(player_name + "'s islands", int(GameData.all().rules.max_players), _told)


## A battle in a room that is open already: for a shared campaign. me_too: false when the host stays home and only runs it.
func host_here(net: Meetpoint, player_name: String, me_too := true) -> void:
	_at_home = not me_too
	_net = net
	my_name = player_name
	hosting = true
	party = true
	_wire()
	new_island()


## The same for a guest who is in the room already.
func enter(net: Meetpoint, you: int, host: int, player_name: String) -> void:
	_net = net
	my_name = player_name
	my_id = you
	_host_id = host
	_wire()
	_say_hello()


func _say_hello() -> void:
	_send(_host_id, Msg.HELLO, {"name": my_name, "color": my_color, "device": Menu.device_id(), "perks": perks})


## What the lists show about this room: the first three for the site's lobby of all games, party for our own menu.
func _room_facts() -> Dictionary:
	var here := sim.players.size() if sim != null else 1
	var info := {"isPlaying": sim != null and sim.phase != CoreSim.PREP, "freeSeats": maxi(0, int(GameData.all().rules.max_players) - here), "canWatch": false}
	if party:
		info.party = true
		info.key = Party._key()
		info.help = sim != null and sim.trip.get("kind") == "attack"  # a hall is under attack: neighbors get called
		info.who = ", ".join(sim.players.values().map(func(p: Dictionary) -> String: return str(p.name))).left(100) if sim != null else my_name
	return info


func join_online(net: Meetpoint, code: String, player_name: String) -> void:
	_net = net
	my_name = player_name
	hosting = false
	_wire()
	_net.welcomed.connect(func(you: int, host: int, room_code: String) -> void:
		my_id = you
		_host_id = host
		room_ready.emit(room_code)
		_say_hello())
	_net.join_code(code, player_name)


func _end(why: String) -> void:
	if not _over:  # a kick arrives twice, once from the host and once from the relay
		_over = true
		ended.emit(why)


## Host only. They can't come back for kick_minutes, not even to a new game started on this computer.
func kick(id: int) -> void:
	if not hosting or id == my_id or not sim.players.has(id):
		return
	var minutes := shut_out(_devices.get(id, "?"))
	var who := str(sim.players[id].name)
	sim.remove_player(id)
	_turn_away(id, minutes)
	notice.emit("%s is out for %d minutes" % [who, minutes])
	_maybe_sail.call_deferred()


## Remembers a browser that was kicked. Returns for how many minutes.
static func shut_out(device: String) -> int:
	var minutes := int(GameData.all().rules.kick_minutes)
	var f := ConfigFile.new()
	f.load(KICKED)
	f.set_value("until", device, int(Time.get_unix_time_from_system()) + minutes * 60)
	f.save(KICKED)
	return minutes


static func kicked_words(minutes: int) -> String:
	return "The host took you out of the game. You can come back in %s." % ("a minute" if minutes <= 1 else "%d minutes" % minutes)


func _turn_away(id: int, minutes: int) -> void:
	_send(id, Msg.BYE, {"text": kicked_words(minutes)})
	_net.kick(id)


## Minutes until this browser may join again, 0 for right now.
static func minutes_out(device: String) -> int:
	var f := ConfigFile.new()
	if f.load(KICKED) != OK:
		return 0
	return maxi(0, ceili((int(f.get_value("until", device, 0)) - Time.get_unix_time_from_system()) / 60.0))


func _wire() -> void:
	_net.data.connect(_on_data)
	_net.peer_left.connect(_on_left)
	_net.host_changed.connect(func(_id: int) -> void:
		if not hosting:
			_end("The host left the game."))
	_net.lost.connect(_on_lost)
	_net.refused.connect(func(code: String) -> void:
		if sim == null:
			_end({"no-room": "No game has that code.", "full": "That game is full."}.get(code, "The server said: " + code)))


## Only at the very end. Leaving the tree is not the end: a battle moves house when its host sails home and the friends fight on, and clearing
## it then wiped out everybody's army (found 2026-12-26, after the family had reported it for days).
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and sim != null:
		sim.dispose()


## Host only: a fresh island with the same players.
func new_island(seed_value: int = 0) -> void:
	if not hosting:
		return
	var people := {} if _at_home else {my_id: [my_name, my_color, perks]}
	if sim != null:
		for p: Dictionary in sim.players.values():
			people[p.id] = [p.name, p.color, p.perks]
		sim.dispose()
	if not trip.is_empty():
		seed_value = int(trip.seed)
	var setup := trip
	if trip.is_empty():
		var made := ground
		if made == null and not maps.is_empty() and randf() < float(GameData.all().maps.quick_chance):
			made = maps.pick_random()
		if made != null:
			setup = made.setup()
	sim = CoreSim.new(GameData.all(), seed_value if seed_value > 0 else randi_range(1, 999999), setup)
	for id: int in people:
		sim.add_player(id, people[id][0], people[id][1], people[id][2])
	_events.clear()
	_sent_meta = -1
	_clock = 0.0
	_battle = randi_range(1, 255)
	island_ready.emit(sim.island.to_dict(), my_id)
	_send(Meetpoint.EVERYONE, Msg.FULL, {"island": sim.island.to_dict()})
	_publish()


## The battle is decided and everyone knows. From now on it neither speaks nor listens, or it would be mistaken for the alliance's next one.
func go_quiet() -> void:
	_quiet = true


## Someone leaves the battle but not the alliance. Their squads stay for the others to lead.
func step_out(id: int) -> void:
	if id == my_id:
		_at_home = true
	if sim != null and sim.players.has(id):
		notice.emit("%s sailed home. Anyone can lead their squads" % sim.players[id].name)
		sim.remove_player(id)


## The host joins the battle that has been running here all along. Whoever shows it hears everything again.
func come_aboard() -> void:
	_at_home = false
	sim.add_player(my_id, my_name, my_color, perks)
	island_ready.emit(sim.island.to_dict(), my_id)
	_sent_meta = -1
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
		if _net != null and not _quiet and _room_facts() != _told:
			_told = _room_facts()
			_net.describe(_told)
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
	if _net == null or _quiet:
		return
	var out := PackedByteArray([type])
	if type in ABOUT_A_BATTLE:
		out.append(_battle)
	out.append_array(body)
	_net.send(to, out)


func _on_data(from: int, bytes: PackedByteArray) -> void:
	if _quiet:
		return
	var type := bytes[0]
	var body := bytes.slice(1)
	if type in ABOUT_A_BATTLE:
		if bytes.size() < 3:
			return
		if type == Msg.FULL and not hosting and from == _host_id:
			_battle = bytes[1]
		elif bytes[1] != _battle:
			return
		body = bytes.slice(2)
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
		if type == Msg.HELLO and sim != null and sim.players.has(from):  # they lost the island somehow: tell them everything again
			_send(from, Msg.FULL, {"island": sim.island.to_dict()})
			_send(from, Msg.META, sim.meta())
		elif type == Msg.HELLO and sim != null:
			var device := str(d.get("device", "?")).validate_filename().left(40)
			if minutes_out(device) > 0:
				_turn_away(from, minutes_out(device))
				return
			for old: int in _devices:  # back after a hiccup, and we never noticed they were gone: this is the same person, not one more
				if old != from and sim.players.has(old) and _devices[old] == device and sim.players[old].name == str(d.get("name", "Friend")).left(16):
					sim.remove_player(old)
			_devices[from] = device
			sim.add_player(from, str(d.get("name", "Friend")), sim._whole(d.get("color")), d.perks if d.get("perks") is Dictionary else {})
			_send(from, Msg.FULL, {"island": sim.island.to_dict()})
			_send(from, Msg.META, sim.meta())
			notice.emit("%s joined" % sim.players[from].name)
		elif type == Msg.CMD and sim != null:
			var why := sim.apply(from, d)
			if why != "":
				_send(from, Msg.NOTICE, {"text": why})
			_maybe_sail()
		return
	if from == _host_id and type == Msg.BYE:
		_end(str(d.text))
		return
	if from == _host_id and type == Party.Msg.PARTY and not party:
		is_alliance.emit()
		return
	if from != _host_id or (type != Msg.FULL and not _has_island):
		return
	match type:
		Msg.FULL:
			_has_island = true
			island_ready.emit(d.island, my_id)
		Msg.META:
			if not d.players.any(func(p: Dictionary) -> bool: return int(p.id) == my_id):
				_say_hello()  # the host never heard us arrive, so nothing we press would count
			meta_changed.emit(d)
		Msg.EVENTS: events.emit(d.list)
		Msg.NOTICE: notice.emit(str(d.text))


## A host who loses the connection still has the whole battle here, so it goes on without the others.
func _on_lost(why: String) -> void:
	if not hosting or sim == null:
		_end("Sorry, %s." % why)
		return
	_net = null
	for id: int in sim.players.keys():
		if id != my_id:
			sim.remove_player(id)
	notice.emit("Your friends lost the connection. You can finish this alone")


func _on_left(id: int) -> void:
	if hosting and sim != null and sim.players.has(id):
		notice.emit("%s left. Anyone can lead their squads." % sim.players[id].name)
		sim.remove_player(id)
		_maybe_sail.call_deferred()
	elif not hosting and id == _host_id:
		_end("The host left the game.")
