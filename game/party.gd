class_name Party
extends Node
## An alliance of islands: friends playing the campaign together, for as long as they like. Everyone lives on their own island. Now and then
## someone sounds the horn, and each friend answers: "I'm in" or "not now". Whoever is in sails; the rest carry on at home, and may jump in later.
## Nobody is ever taken along without saying so, and leaving a battle never means leaving the alliance.
## The host keeps the list and the votes, and battles run in a GameSession on the host's computer, whether the host sails or not.
## Everyone knows the whole (small) state, so when the host goes, the player the relay picks simply carries on.

signal changed
signal sail(setup: Dictionary)  # I am going. Empty for guests, and for a host who jumps back in: the running battle tells them everything
signal set_off(setup: Dictionary)  # host only: the others sail and I stay home, but the battle runs here
signal stepped_out(id: int)  # host only: this player left the battle but not the alliance
signal deserted  # host only: nobody is left in the battle
signal said(text: String)
signal ended(why: String)
signal found(rooms: Array)  # islands nearby that are not linked with mine: [{code, who, battle, help, ask}]. ask: worth a popup
signal old_server  # the relay on the family computer is from before parties

enum Msg { HI = 20, PARTY = 21, SAY = 22, MORE = 23, GO = 24, BYE = 8 }

const LISTEN_EVERY := 3.0
const HURRY := 3.0  # seconds left after "Go now"
const ROOM_NAME := "'s alliance"
const STAY := "stay"  # the answer "not now"

var net: Meetpoint
var campaign: CoreCampaign  # mine
var hosting := false
var my_id := 0
var host_id := 0
var code := ""
var phase := "home"  # or "battle"
var members := {}  # id -> {id, name, color, vote, in, asked, trips, spear, hall, map}. asked: had their extra time. vote: "" (no answer yet), STAY, or a choice. in: in the battle
var leader := -1  # who sounded the horn first; -1 when nobody is calling
var choices: Array = []  # [{id, title, about, icon}]
var dropped := false  # it was the network, not anyone's wish
static var one_browser := false  # tests: both players share a browser, so their rooms have the same key
var speed := 1.0  # tests use this to hurry

var _round := 0
var go_in := -1.0  # seconds until we sail, below 0 when no countdown is running
var where := ""  # what the running battle is called
var _in := false  # I want to be in the battle
var _aboard := false  # my battle screen has been asked for
var _hurry := false  # someone said "go now": stop waiting for answers
var _devices := {}
var _told := {}
var _over := false
var _asked_hall := false
var _asked_dare := false  # raiders called just for fun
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


## The room has let us in; say hello to the host. jump: straight into the battle that is going on.
func enter(p_net: Meetpoint, p_campaign: CoreCampaign, you: int, host: int, room: String, jump := false) -> void:
	_in = jump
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
	net.lost.connect(func(why: String) -> void:
		dropped = why == "the connection dropped"
		_end("Sorry, %s." % why))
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
		_in = false
		_aboard = false
		for m: Dictionary in members.values():
			m.vote = ""
			m.in = false
	for m: Dictionary in members.values():
		m.merge({"spear": true, "hall": {}, "map": {}, "trips": 0, "quest": {}})  # until each says hello again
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
			if r.get("info") is Dictionary and r.info.get("key") == _key() and not one_browser:
				continue  # that is me: another window, or one I closed a moment ago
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
		hall = {"seed": campaign.home.seed, "buildings": campaign.home.buildings, "slopes": campaign.home.slopes, "quest": campaign.home.quest, "dares": campaign.home.get("dares", 0), "units": {}, "dare": _asked_dare}
	return {"id": my_id, "name": Menu.player_name(), "color": Menu.saved_color(), "vote": me().get("vote", ""), "trips": int(campaign.home.trips), "quest": campaign.home.quest, "met": campaign.home.met, "more": campaign.book.quests.keys().filter(campaign.more_from),
		"spear": campaign.home.units.has("spear"), "hall": hall, "map": _asked_map, "in": _in}


func me() -> Dictionary:
	return members.get(my_id, {})


## Everyone who said where they want to go.
func goers() -> Array:
	return members.values().filter(func(m: Dictionary) -> bool: return m.vote != "" and m.vote != STAY)


func waiting_for() -> Array:
	return members.values().filter(func(m: Dictionary) -> bool: return m.vote == "")


func in_battle() -> Array:
	return members.values().filter(func(m: Dictionary) -> bool: return m.get("in", false))


## Tells this browser's own rooms from a friend's, without giving the id away.
static func _key() -> String:
	return Menu.device_id().md5_text().left(8)


# ---------------------------------------------------------------- what a player can say

## Sound the horn or join a call: I want to go, and this is where. STAY means "not now", "" takes any answer back.
func vote(choice: String) -> void:
	_say(choice)


## Join the battle that is going on.
func jump_in() -> void:
	_in = true
	_say(str(me().get("vote", "")))


## Leave the battle, stay in the alliance.
func step_out() -> void:
	_in = false
	_aboard = false
	_say("")


## Whoever is coming along may ask for more time, once for each trip. It sets the clock back to more_seconds and never adds up,
## so nobody can hold the others up by tapping on and on.
func more_time() -> void:
	if not hosting:
		_send(host_id, Msg.MORE, {})
	else:
		_more_for(my_id)


func may_ask_more(id: int) -> bool:
	var m: Dictionary = members.get(id, {})
	return go_in >= 0.0 and not m.get("vote", "") in ["", STAY] and not m.get("asked", false)


func _more_for(id: int) -> void:
	if may_ask_more(id) and not _hurry:
		members[id].asked = true
		go_in = maxf(go_in, float(campaign.book.more_seconds))
		_publish()
		changed.emit()


func may_go_now(id: int) -> bool:
	return not members.get(id, {}).get("vote", "") in ["", STAY] and (go_in < 0.0 or id == leader)


## Sail without waiting: for answers (anyone who is going), or for the clock (only the leader, so nobody else rushes friends off). Whoever has not answered stays home.
func go_now() -> void:
	if not hosting:
		_send(host_id, Msg.GO, {})
	else:
		_go_now_for(my_id)


func _go_now_for(id: int) -> void:
	if phase == "home" and may_go_now(id):
		_hurry = true
		go_in = minf(go_in, HURRY)  # the clock may be running already
		_refresh()


## Ask everyone to come and defend my hall, so it can be made better.
func ask_for_hall(dare := false) -> void:
	_asked_hall = true
	_asked_dare = dare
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
		members[id] = {"id": id, "vote": "", "in": false}
	var m: Dictionary = members[id]
	m.name = str(d.get("name", "Friend")).left(16)
	m.color = _free_color(id, _whole(d.get("color")))
	m.trips = clampi(_whole(d.get("trips")), 0, int(campaign.book.trips))
	m.quest = {}
	for quest: String in campaign.book.quests:
		m.quest[quest] = clampi(_whole(d.quest.get(quest)), 0, campaign.book.quests[quest].islands.size()) if d.get("quest") is Dictionary else 0
	m.met = d.met.filter(func(q: Variant) -> bool: return campaign.book.quests.has(q)) if d.get("met") is Array else []
	m.more = d.more.filter(func(q: Variant) -> bool: return campaign.book.quests.has(q)) if d.get("more") is Array else []
	m.spear = d.get("spear") == true
	m.hall = _good_hall(d.get("hall"))
	m.map = _good_map(d.get("map"))
	_make_choices()
	var wish := str(d.get("vote", ""))
	m.vote = wish if phase == "home" and (wish == STAY or choices.any(func(c: Dictionary) -> bool: return c.id == wish)) else ""
	if phase == "battle":
		var was: bool = m.in
		m.in = d.get("in") == true
		if was and not m.in:
			stepped_out.emit(id)
		if in_battle().is_empty():
			deserted.emit()
			battle_over()
			return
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
	if not c.from_dict({"home": hall, "forever": {"keepsakes": []}}) or (c.next_level(str(c.home.buildings[0].kind)).is_empty() and hall.get("dare") != true):
		return {}
	return {"seed": c.home.seed, "buildings": c.home.buildings, "slopes": c.home.slopes, "quest": c.home.quest, "dares": c.home.dares, "units": {}, "dare": hall.get("dare") == true}


func _good_map(map: Variant) -> Dictionary:
	var m := CoreMap.from_dict(campaign.data.maps, map)
	return m.to_dict() if m != null and m.problems().is_empty() else {}


func _make_choices() -> void:
	var gold: Dictionary = campaign.book.gold
	var hearts: Dictionary = campaign.book.hearts
	var final := int(campaign.book.trips) - 1
	choices = []
	if members.values().any(func(m: Dictionary) -> bool: return int(m.get("trips", 0)) < final):
		choices.append({"id": "quick", "title": "Short trip", "about": "Only five waves. Win %d gold and %d Star Heart" % [int(gold.quick), int(hearts.quick)], "icon": "my_boat"})
		choices.append({"id": "normal", "title": "Normal trip", "about": "Win %d gold and %d Star Heart" % [int(gold.normal), int(hearts.normal)], "icon": "boat"})
		choices.append({"id": "scary", "title": "Super scary trip", "about": "Win %d gold and %d Star Hearts" % [int(gold.scary), int(hearts.scary)], "icon": "witch"})
	if members.values().any(func(m: Dictionary) -> bool: return int(m.get("trips", 0)) >= final):
		choices.append({"id": "last", "title": "The last battle", "about": "Win it to keep one thing forever", "icon": "star_heart"})
	for id: String in campaign.book.quests:
		var quest: Dictionary = campaign.book.quests[id]
		var many: int = quest.islands.size()
		var stages := {}  # friends can be at different points in the story: each point is a choice of its own
		for m: Dictionary in members.values():
			var far := int(m.get("quest", {}).get(id, 0))
			if far < many and (id in m.get("met", []) or far > 0):  # a quest is a surprise, until you have been there once
				stages[far + 1] = true
		for stage: int in stages:
			var isle: Dictionary = quest.islands[stage - 1]
			choices.append({"id": "%s:%d" % [id, stage], "title": str(isle.title), "about": "%s%s. %s" % [quest.name, ", %d of %d" % [stage, many] if many > 1 else "", isle.about], "icon": str(quest.get("last_icon", quest.icon)) if stage == many else str(quest.icon)})
	for m: Dictionary in members.values():
		if not m.get("hall", {}).is_empty():
			var dare: bool = m.hall.get("dare", false)
			choices.append({"id": "hall:%d" % m.id, "title": ("Raiders at %s's island" if dare else "Defend %s's hall") % m.name, "about": "%s called them for a fight! Helpers win %d gold" % [m.name, int(gold.visit)] if dare else "Raiders are coming for it! Helpers win %d gold and a Star Heart" % int(gold.helped), "icon": str(m.hall.buildings[0].kind) if dare else "keep2"})
		if not m.get("map", {}).is_empty():
			choices.append({"id": "map:%d" % m.id, "title": "Play %s" % m.map.title, "about": "%s made this island! Win %d gold" % [m.map.maker, int(gold.visit)], "icon": "pic_map"})


func _refresh() -> void:
	_make_choices()
	for m: Dictionary in members.values():
		if m.vote != "" and m.vote != STAY and not choices.any(func(c: Dictionary) -> bool: return c.id == m.vote):
			m.vote = ""
	var going := goers().map(func(m: Dictionary) -> int: return m.id)
	if not leader in going:
		leader = -1 if going.is_empty() else going[0]
	if phase != "home" or going.is_empty():
		go_in = -1.0
		_hurry = false
		for m: Dictionary in members.values():
			m.vote = ""  # nothing to say no to any more
			m.asked = false
	elif not waiting_for().is_empty() and not _hurry:
		go_in = -1.0
	elif go_in < 0.0:
		go_in = 0.4 if members.size() == 1 else (HURRY if _hurry else float(campaign.book.sail_seconds))
	_publish()
	changed.emit()
	_board()


## Opens my battle, once, when I am in it.
func _board() -> void:
	if phase == "battle" and me().get("in", false) and not _aboard:
		_aboard = true
		sail.emit({})


func _publish() -> void:
	if not hosting:
		return
	_tell(Meetpoint.EVERYONE)
	if _facts() != _told and phase == "home":  # during a battle, GameSession keeps these up to date
		_told = _facts()
		net.describe(_told)


func _tell(who: int) -> void:
	_send(who, Msg.PARTY, {"members": members.values().map(func(m: Dictionary) -> Dictionary: return {"id": m.id, "name": m.name, "color": m.color, "vote": m.vote, "in": m.in, "asked": m.get("asked", false), "trips": m.trips, "quest": m.get("quest", {}), "met": m.get("met", []), "more": m.get("more", [])}),
		"choices": choices, "phase": phase, "round": _round, "go_in": go_in, "leader": leader, "where": where})


func _facts() -> Dictionary:
	return {"isPlaying": phase == "battle", "freeSeats": maxi(0, _most() - members.size()), "canWatch": false, "party": true, "key": _key(), "who": ", ".join(members.values().map(func(m: Dictionary) -> String: return str(m.name))).left(100)}


func title_of(choice: String) -> String:
	for c: Dictionary in choices:
		if c.id == choice:
			return str(c.title)
	return ""


func _process(delta: float) -> void:
	_wait += delta
	if hosting and code != "" and members.size() == 1 and _wait > LISTEN_EVERY:
		_wait = 0.0
		net.list_rooms()
	if phase != "home" or go_in < 0.0:
		return
	var before := ceili(go_in)
	go_in = maxf(0.0, go_in - delta * speed)
	if hosting and go_in <= 0.0:
		_go()
	elif ceili(go_in) != before:
		changed.emit()


## Most votes wins; a tie is settled by luck. Only those who said they are in sail.
func _go() -> void:
	go_in = -1.0
	_hurry = false
	var votes := {}
	for m: Dictionary in goers():
		votes[m.vote] = int(votes.get(m.vote, 0)) + 1
	var best: Array = votes.keys().filter(func(v: String) -> bool: return votes[v] == votes.values().max())
	var pick: String = best.pick_random()
	where = title_of(pick)
	var setup := _setup_for(pick)
	setup.coming = goers().size()  # so nobody brings a squad ashore that has to leave again when the next friend arrives
	phase = "battle"
	_round += 1
	for m: Dictionary in members.values():
		m.in = m.vote != "" and m.vote != STAY
		m.vote = ""
		m.asked = false
	_in = me().in
	_aboard = _in
	if _in:
		sail.emit(setup)  # our own battle must be running before the others knock
	else:
		set_off.emit(setup)
	_publish()
	changed.emit()


func _setup_for(pick: String) -> Dictionary:
	if pick.begins_with("hall:"):
		var id := int(pick.trim_prefix("hall:"))
		var theirs := CoreCampaign.new(campaign.data)
		theirs.from_dict({"home": members[id].hall, "forever": {"keepsakes": []}})
		var fight := theirs.attack_setup(members[id].hall.get("dare", false))
		fight.trip.owner = id
		fight.trip.title = ("Raiders at %s's island" if fight.trip.get("dare", false) else "Defend %s's hall") % members[id].name
		return fight
	if pick.begins_with("map:"):
		return campaign.visit_setup(CoreMap.from_dict(campaign.data.maps, members[int(pick.trim_prefix("map:"))].map))
	var someone_new := goers().any(func(m: Dictionary) -> bool: return not m.spear and int(m.trips) < 3)
	var needs := {}
	for m: Dictionary in goers():
		var theirs := campaign.needs_of(m.get("quest", {}), m.get("met", []), int(m.trips), m.get("more", []))
		for q: String in theirs:
			needs[q] = mini(int(needs.get(q, 99)), int(theirs[q]))
	return campaign.trip_setup(pick, someone_new, needs if not needs.is_empty() else {"": 0})


## The battle is decided: building time again.
func battle_over() -> void:
	_asked_hall = false
	_asked_dare = false
	_asked_map = {}
	if not hosting:
		return
	phase = "home"
	_in = false
	_aboard = false
	for m: Dictionary in members.values():
		m.vote = ""
		m.in = false
		m.hall = {}
		m.map = {}
	members[my_id].merge(_about_me(), true)
	members[my_id].vote = ""
	_refresh()


func _end_if_empty() -> void:
	if phase == "battle" and in_battle().is_empty():
		deserted.emit()
		battle_over()


## Host only. They can't come back for a while, not even to another game on this computer.
func kick(id: int) -> void:
	if not hosting or id == my_id or not members.has(id):
		return
	var minutes := GameSession.shut_out(_devices.get(id, "?"))
	said.emit("%s is out for %d minutes" % [members[id].name, minutes])
	_turn_away(id, minutes)
	members.erase(id)
	_end_if_empty()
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
	if not type in [Msg.HI, Msg.PARTY, Msg.SAY, Msg.MORE, Msg.GO, Msg.BYE]:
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
			for old: int in _devices:  # back after a hiccup, and we never noticed they were gone
				if old != from and members.has(old) and _devices[old] == device and members[old].name == str(d.get("name", "Friend")).left(16):
					members.erase(old)
			_devices[from] = device
			_hear(from, d)
		elif type == Msg.SAY and members.has(from):
			_hear(from, d)
		elif type == Msg.MORE and members.has(from):
			_more_for(from)
		elif type == Msg.GO:
			_go_now_for(from)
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
	go_in = float(d.go_in)
	where = str(d.where)
	leader = int(d.get("leader", -1))
	_round = int(d.round)
	if phase == "home":
		_in = false
		_aboard = false
	elif me().get("in", false):
		_in = true
	changed.emit()
	_board()


func _on_left(id: int) -> void:
	if hosting and members.has(id):
		said.emit("%s left" % members[id].name)
		members.erase(id)
		_end_if_empty()
		_refresh()
