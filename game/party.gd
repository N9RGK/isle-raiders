class_name Party
extends Node
## An alliance of islands: friends playing the campaign together. One room for the whole evening: everyone builds at home at the same time, blows their
## horn to say "ready" and to vote where to go, sails together, and comes home together. Lives longer than any one battle.
## The host keeps the list and the votes. Nobody is hurried: we sail when every horn has sounded, or when the host says go. Battles run in GameSession over the same connection.
## Everyone knows the whole (small) state, so when the host goes, the player the relay picks simply carries on. Whoever is alone
## keeps an ear out for friends (found), and a friend can drop in at any time.

signal changed
signal sail(setup: Dictionary)  # time to go. Empty for guests: the host's battle tells them everything
signal said(text: String)
signal ended(why: String)
signal found(rooms: Array)  # islands nearby that are not linked with mine: [{code, who, battle, help, ask}]. ask: worth a popup
signal old_server  # the relay on the family computer is from before parties

enum Msg { HI = 20, PARTY = 21, SAY = 22, BYE = 8 }

const LISTEN_EVERY := 3.0
const ROOM_NAME := "'s alliance"
const ALL_READY_PAUSE := 1.5  # so everyone sees the last horn before leaving

var net: Meetpoint
var campaign: CoreCampaign  # mine
var hosting := false
var my_id := 0
var host_id := 0
var code := ""
var phase := "home"  # or "battle"
var members := {}  # id -> {id, name, color, vote, trips, spear, hall}. A vote means ready.
var choices: Array = []  # [{id, title, about, icon}]
var speed := 1.0  # tests use this to hurry

var _round := 0
var _go_in := -1.0
var _devices := {}
var _told := {}
var _over := false
var _asked_hall := false
var _asked_map := {}  # my own island, when I asked everyone to play it
var _wait := LISTEN_EVERY
var _checked := false


func host_on(p_net: Meetpoint, p_campaign: CoreCampaign) -> void:
	hosting = true
	_take(p_net, p_campaign)
	net.rooms_listed.connect(_on_rooms)
	members[0] = _about_me()
	net.hosted.connect(func(room: String) -> void:
		code = room
		changed.emit())
	net.host_room(Menu.player_name() + ROOM_NAME, _most(), _facts())
	_refresh()


## The room has let us in; say hello to the host.
func enter(p_net: Meetpoint, p_campaign: CoreCampaign, you: int, host: int, room: String) -> void:
	_take(p_net, p_campaign)
	my_id = you
	host_id = host
	code = room
	_send(host_id, Msg.HI, _about_me().merged({"device": Menu.device_id()}))


func _take(p_net: Meetpoint, p_campaign: CoreCampaign) -> void:
	net = p_net
	campaign = p_campaign
	if net.get_parent() != null:
		net.reparent(self)
	else:
		add_child(net)
	net.data.connect(_on_data)
	net.peer_left.connect(_on_left)
	net.lost.connect(func(why: String) -> void: _end("Sorry, %s." % why))
	net.host_changed.connect(_on_new_host)


func leave() -> void:
	_over = true
	net.close()
	queue_free()


func _end(why: String) -> void:
	if not _over:
		_over = true
		ended.emit(why)


## The host has gone. The relay has picked someone; everyone has the same list, so they just take over.
func _on_new_host(id: int) -> void:
	var gone := host_id
	host_id = id
	if members.has(gone):
		said.emit("%s left. %s" % [members[gone].name, "You keep the game going" if id == my_id else "The game goes on"])
	members.erase(gone)
	if id != my_id:
		changed.emit()
		return
	hosting = true
	net.rooms_listed.connect(_on_rooms)
	if phase == "battle":  # that battle lived on their computer
		phase = "home"
		for m: Dictionary in members.values():
			m.vote = ""
	for m: Dictionary in members.values():
		m.merge({"spear": true, "hall": {}, "map": {}, "trips": 0})  # until each says hello again
	if not members.has(my_id):
		members[my_id] = _about_me()
	members[my_id].merge(_about_me(), true)
	_told = {}
	_refresh()


## Someone else's campaign, while I am still alone in mine. When two start at once, the younger one is asked to join the older,
## so they never both leave to look for each other.
func _on_rooms(rooms: Array) -> void:
	var mine: Array = rooms.filter(func(r: Dictionary) -> bool: return r.get("code") == code)
	if mine.is_empty():
		return
	if not _checked:
		_checked = true
		if not (mine[0].get("info") is Dictionary and mine[0].info.has("party")):
			old_server.emit()
	var friends: Array = []
	if members.size() == 1:
		for r: Dictionary in rooms:
			var facts: Dictionary = r.info if r.get("info") is Dictionary else {}  # an old home server leaves these out; the name still tells
			if (facts.get("party") == true or str(r.get("name")).ends_with(ROOM_NAME)) and r.has("code") and r.code != code and int(r.players) < int(r.max):
				var older: bool = float(r.get("age", 0)) > float(mine[0].get("age", 0)) or (float(r.get("age", 0)) == float(mine[0].get("age", 0)) and str(r.code) < code)
				friends.append({"code": str(r.code), "who": str(facts.get("who", str(r.name).trim_suffix(ROOM_NAME))).left(60), "battle": facts.get("isPlaying") == true or facts.get("help") == true, "help": facts.get("help") == true, "ask": older or int(r.players) > 1})
	found.emit(friends)


func _most() -> int:
	return int(campaign.data.rules.max_players)


func _about_me() -> Dictionary:
	var hall := {}
	if _asked_hall:
		hall = {"seed": campaign.home.seed, "buildings": campaign.home.buildings, "slopes": campaign.home.slopes, "units": {}}
	return {"id": my_id, "name": Menu.player_name(), "color": Menu.saved_color(), "vote": me().get("vote", ""), "trips": int(campaign.home.trips),
		"spear": campaign.home.units.has("spear"), "hall": hall, "map": _asked_map}


func me() -> Dictionary:
	return members.get(my_id, {})


func ready_count() -> int:
	return members.values().filter(func(m: Dictionary) -> bool: return m.vote != "").size()


# ---------------------------------------------------------------- what a player can say

## Blow the horn: ready to go, and this is where I want to go. "" takes it back.
func vote(choice: String) -> void:
	_say(choice)


## Ask everyone to come and defend my hall, so it can be made better.
func ask_for_hall() -> void:
	_asked_hall = true
	_say("hall:%d" % my_id)


## Ask everyone to come and play an island I made.
func ask_for_map(map: CoreMap) -> void:
	_asked_map = map.to_dict()
	_say("map:%d" % my_id)


## Something about me changed: my color, or what my campaign knows.
func update_me() -> void:
	_say(str(me().get("vote", "")))


func _say(choice: String) -> void:
	var mine := _about_me()
	mine.vote = choice
	if hosting:
		_hear(my_id, mine)
	else:
		_send(host_id, Msg.SAY, mine)


# ---------------------------------------------------------------- the host's side

func _hear(id: int, d: Dictionary) -> void:
	if not members.has(id):
		if members.size() >= _most():
			return
		if id != my_id:
			said.emit("%s joined the alliance!" % str(d.get("name", "A friend")).left(16))
		members[id] = {"id": id, "vote": ""}
	var m: Dictionary = members[id]
	m.name = str(d.get("name", "Friend")).left(16)
	m.color = _free_color(id, _whole(d.get("color")))
	m.trips = clampi(_whole(d.get("trips")), 0, int(campaign.book.trips))
	m.spear = d.get("spear") == true
	m.hall = _good_hall(d.get("hall"))
	m.map = _good_map(d.get("map"))
	_make_choices()
	var wish := str(d.get("vote", ""))
	m.vote = wish if phase == "home" and choices.any(func(c: Dictionary) -> bool: return c.id == wish) else ""
	_refresh()


static func _whole(v: Variant) -> int:
	return int(v) if (v is int or v is float) and is_finite(float(v)) and absf(float(v)) < 1e9 else -1


func _free_color(id: int, wish: int) -> int:
	var used: Array = members.values().filter(func(m: Dictionary) -> bool: return m.id != id and m.has("color")).map(func(m: Dictionary) -> int: return m.color)
	var many := int(campaign.data.rules.player_colors)
	var color := wish if wish >= 0 and wish < many and not wish in used else 0
	while color in used:
		color += 1
	return color


## Someone else's island, checked the same way as a save. {} when there is none or it is nonsense.
func _good_hall(hall: Variant) -> Dictionary:
	if not hall is Dictionary or hall.is_empty():
		return {}
	var c := CoreCampaign.new(campaign.data)
	if not c.from_dict({"home": hall, "forever": {"keepsakes": []}}) or c.next_level(str(c.home.buildings[0].kind)).is_empty():
		return {}
	return {"seed": c.home.seed, "buildings": c.home.buildings, "slopes": c.home.slopes, "units": {}}


func _good_map(map: Variant) -> Dictionary:
	var m := CoreMap.from_dict(campaign.data.maps, map)
	return m.to_dict() if m != null and m.problems().is_empty() else {}


func _make_choices() -> void:
	var gold: Dictionary = campaign.book.gold
	var hearts: Dictionary = campaign.book.hearts
	var final := int(campaign.book.trips) - 1
	choices = []
	if members.values().any(func(m: Dictionary) -> bool: return int(m.get("trips", 0)) < final):
		choices.append({"id": "normal", "title": "Normal trip", "about": "Win %d gold and %d Star Heart" % [int(gold.normal), int(hearts.normal)], "icon": "boat"})
		choices.append({"id": "scary", "title": "Super scary trip", "about": "Win %d gold and %d Star Hearts" % [int(gold.scary), int(hearts.scary)], "icon": "witch"})
	if members.values().any(func(m: Dictionary) -> bool: return int(m.get("trips", 0)) >= final):
		choices.append({"id": "last", "title": "The last battle", "about": "Win it to keep one thing forever", "icon": "star_heart"})
	for m: Dictionary in members.values():
		if not m.get("hall", {}).is_empty():
			choices.append({"id": "hall:%d" % m.id, "title": "Defend %s's hall" % m.name, "about": "Raiders are coming for it! Helpers win %d gold" % int(gold.helped), "icon": "keep2"})
		if not m.get("map", {}).is_empty():
			choices.append({"id": "map:%d" % m.id, "title": "Play %s" % m.map.title, "about": "%s made this island! Win %d gold" % [m.map.maker, int(gold.helped)], "icon": "pic_map"})


func _refresh() -> void:
	_make_choices()
	for m: Dictionary in members.values():
		if m.vote != "" and not choices.any(func(c: Dictionary) -> bool: return c.id == m.vote):
			m.vote = ""
	if phase != "home" or ready_count() < members.size():
		_go_in = -1.0
	elif _go_in < 0.0:
		_go_in = ALL_READY_PAUSE if members.size() > 1 else 0.4
	_publish()
	changed.emit()


func _publish() -> void:
	if not hosting:
		return
	_tell(Meetpoint.EVERYONE)
	if _facts() != _told and phase == "home":  # during a battle, GameSession keeps these up to date
		_told = _facts()
		net.describe(_told)


func _tell(who: int) -> void:
	_send(who, Msg.PARTY, {"members": members.values().map(func(m: Dictionary) -> Dictionary: return {"id": m.id, "name": m.name, "color": m.color, "vote": m.vote, "trips": m.trips}),
		"choices": choices, "phase": phase, "round": _round})


func _facts() -> Dictionary:
	return {"isPlaying": phase == "battle", "freeSeats": maxi(0, _most() - members.size()), "canWatch": false, "party": true, "who": ", ".join(members.values().map(func(m: Dictionary) -> String: return str(m.name))).left(100)}


## What the votes say right now: [{title, count}], most votes first.
func tally() -> Array:
	var out: Array = []
	for c: Dictionary in choices:
		var n := members.values().filter(func(m: Dictionary) -> bool: return m.vote == c.id).size()
		if n > 0:
			out.append({"title": str(c.title), "count": n})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.count > b.count)
	return out


func title_of(choice: String) -> String:
	for c: Dictionary in choices:
		if c.id == choice:
			return str(c.title)
	return ""


## Host only: someone is away from their computer, so sail without waiting for their horn. They come along.
func go_now() -> void:
	if hosting and phase == "home" and ready_count() > 0:
		_go()


func _process(delta: float) -> void:
	_wait += delta
	if hosting and code != "" and members.size() == 1 and _wait > LISTEN_EVERY:
		_wait = 0.0
		net.list_rooms()
	if not hosting or phase != "home":
		return
	if _go_in >= 0.0:
		_go_in -= delta * speed
		if _go_in < 0.0:
			_go()


## Most votes wins; a tie is settled by luck.
func _go() -> void:
	_go_in = -1.0
	var votes := {}
	for m: Dictionary in members.values():
		if m.vote != "":
			votes[m.vote] = int(votes.get(m.vote, 0)) + 1
	var best: Array = votes.keys().filter(func(v: String) -> bool: return votes[v] == votes.values().max())
	var pick: String = best.pick_random() if not best.is_empty() else str(choices[0].id)
	phase = "battle"
	_round += 1
	var setup := _setup_for(pick)
	sail.emit(setup)  # our own battle must be running before the others knock
	_publish()


func _setup_for(pick: String) -> Dictionary:
	if pick.begins_with("hall:"):
		var id := int(pick.trim_prefix("hall:"))
		var theirs := CoreCampaign.new(campaign.data)
		theirs.from_dict({"home": members[id].hall, "forever": {"keepsakes": []}})
		var fight := theirs.attack_setup()
		fight.trip.owner = id
		fight.trip.title = "Defend %s's hall" % members[id].name
		return fight
	if pick.begins_with("map:"):
		return campaign.visit_setup(CoreMap.from_dict(campaign.data.maps, members[int(pick.trim_prefix("map:"))].map))
	var someone_new := members.values().any(func(m: Dictionary) -> bool: return not m.spear and int(m.trips) < 3)
	return campaign.trip_setup(pick, someone_new)


## The battle is decided: building time again.
func battle_over() -> void:
	_asked_hall = false
	_asked_map = {}
	if not hosting:
		return
	phase = "home"
	for m: Dictionary in members.values():
		m.vote = ""
		m.hall = {}
		m.map = {}
	members[my_id].merge(_about_me(), true)
	members[my_id].vote = ""
	_refresh()


## Host only. They can't come back for a while, not even to another game on this computer.
func kick(id: int) -> void:
	if not hosting or id == my_id or not members.has(id):
		return
	var minutes := GameSession.shut_out(_devices.get(id, "?"))
	said.emit("%s is out for %d minutes" % [members[id].name, minutes])
	_turn_away(id, minutes)
	members.erase(id)
	_refresh()


func _turn_away(id: int, minutes: int) -> void:
	_send(id, Msg.BYE, {"text": GameSession.kicked_words(minutes)})
	net.kick(id)


# ---------------------------------------------------------------- messages

func _send(to: int, type: Msg, what: Dictionary) -> void:
	var out := PackedByteArray([type])
	out.append_array(JSON.stringify(what).to_utf8_buffer())
	net.send(to, out)


func _on_data(from: int, bytes: PackedByteArray) -> void:
	var type := bytes[0]
	if hosting and type == GameSession.Msg.HELLO and not members.has(from):
		_tell(from)  # they think this is a quick game: now they know better
	if not type in [Msg.HI, Msg.PARTY, Msg.SAY, Msg.BYE]:
		return
	var json := JSON.new()
	if json.parse(bytes.slice(1).get_string_from_utf8()) != OK or not json.data is Dictionary:
		return
	var d: Dictionary = json.data
	if hosting:
		if type == Msg.HI:
			var device := str(d.get("device", "?")).validate_filename().left(40)
			if GameSession.minutes_out(device) > 0:
				_turn_away(from, GameSession.minutes_out(device))
				return
			_devices[from] = device
			_hear(from, d)
		elif type == Msg.SAY and members.has(from):
			_hear(from, d)
	elif from == host_id:
		if type == Msg.BYE:
			_end(str(d.get("text", "")))
		elif type == Msg.PARTY:
			_learn(d)


func _learn(d: Dictionary) -> void:
	var before := members
	members = {}
	for m: Dictionary in d.members:
		m.id = int(m.id)
		m.color = int(m.color)
		members[m.id] = m
		if not before.is_empty() and not before.has(m.id) and m.id != my_id:
			said.emit("%s joined the alliance!" % m.name)
	choices = d.choices
	phase = str(d.phase)
	if phase == "battle" and int(d.round) != _round:
		_round = int(d.round)
		sail.emit({})
	changed.emit()


func _on_left(id: int) -> void:
	if hosting and members.has(id):
		said.emit("%s left" % members[id].name)
		members.erase(id)
		_refresh()
