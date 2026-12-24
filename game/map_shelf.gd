class_name MapShelf
extends Node
## The islands people made: mine, kept in this browser, and the family's, kept by the home server for everyone in the house.
## On the public site there is no such server; there, maps travel as codes.

signal changed

const FILE := "user://maps.json"
const SHELF := "isle-raiders-maps"
const MARK := "ISLEMAP1-"

var mine: Array = []  # [{map, shared}], newest first. map is CoreMap.to_dict()
var friends: Array = []  # [map], from the home server

var _book: Dictionary = GameData.all().maps
var _wait := 0.0


func _ready() -> void:
	var kept := {}
	var shelf := Save._shelf()
	var json := JSON.new()
	if shelf != null and json.parse(str(shelf.getItem(SHELF))) == OK and json.data is Dictionary:
		kept = json.data
	if kept.is_empty():
		kept = Save._read(FILE)
	if kept.get("mine") is Array:
		for one: Variant in kept.mine:
			if one is Dictionary and read(one.get("map")) != null:
				mine.append({"map": read(one.map).to_dict(), "shared": one.get("shared") == true})
	fetch()


func read(d: Variant) -> CoreMap:
	return CoreMap.from_dict(_book, d)


func fresh() -> CoreMap:
	var m := CoreMap.new(_book)
	m.id = Crypto.new().generate_random_bytes(6).hex_encode()
	m.maker = Menu.player_name()
	m.title = m.random_title(CoreRng.new(randi_range(1, 999999)))
	return m


func is_mine(id: String) -> bool:
	return mine.any(func(one: Dictionary) -> bool: return one.map.id == id)


func is_shared(id: String) -> bool:
	return mine.any(func(one: Dictionary) -> bool: return one.map.id == id and one.shared)


## Keeps my map as it is now. Called after every stroke, so nothing is ever lost.
func keep(m: CoreMap, share := false) -> void:
	var was := is_shared(m.id)
	mine = mine.filter(func(one: Dictionary) -> bool: return one.map.id != m.id)
	mine.push_front({"map": m.to_dict(), "shared": was or share})
	mine = mine.slice(0, int(_book.most_kept))
	_store()


func remove(id: String) -> void:
	for one: Dictionary in mine:
		if one.map.id == id and one.shared:
			_send({"owner": Menu.device_id(), "map": one.map, "gone": true})
	mine = mine.filter(func(one: Dictionary) -> bool: return one.map.id != id)
	friends = friends.filter(func(d: Dictionary) -> bool: return d.id != id)
	_store()
	changed.emit()


## Tells the whole house about my map as it is now, if I shared it and it can be played.
func publish(id: String) -> void:
	for one: Dictionary in mine:
		if one.map.id == id and one.shared and read(one.map).problems().is_empty():
			_send({"owner": Menu.device_id(), "map": one.map})


## Every map that a trip or a quick game may land on: shared ones that can be played.
func pool() -> Array:
	var out := {}
	for d: Dictionary in friends + mine.filter(func(one: Dictionary) -> bool: return one.shared).map(func(one: Dictionary) -> Dictionary: return one.map):
		var m := read(d)
		if m != null and m.problems().is_empty() and m.is_fair(GameData.all().buildings):
			out[m.id] = m
	return out.values()


func to_code(m: CoreMap) -> String:
	return Save.pack(MARK, m.to_dict())


## A map from a code, with an id of its own. Null when the code is no good.
func from_code(code: String) -> CoreMap:
	var m := read(Save.unpack(MARK, code))
	return copy(m) if m != null else null


## Somebody else's island to change. It keeps their name until you give it your own.
func copy(m: CoreMap) -> CoreMap:
	var mine_now := read(m.to_dict())
	mine_now.id = fresh().id
	return mine_now


func _store() -> void:
	var what := {"version": 1, "mine": mine}
	var shelf := Save._shelf()
	if shelf != null:
		shelf.setItem(SHELF, JSON.stringify(what))
	Save._write(FILE, what)


# ---------------------------------------------------------------- the home server

## "" when there is no home server.
static func _url() -> String:
	var relay := OS.get_environment("ISLE_RELAY")
	if relay != "":
		return relay.replace("ws://", "http://").get_slice("/v1/", 0) + "/maps"
	if OS.has_feature("web") and Meetpoint.among_friends():
		return str(JavaScriptBridge.get_interface("location").origin) + "/maps"
	return ""


func fetch() -> void:
	_ask(HTTPClient.METHOD_GET, "", func(d: Dictionary) -> void:
		if not d.get("maps") is Array:
			return
		var there := {}
		friends = []
		for one: Variant in d.maps:
			var m := read(one)
			if m != null:
				there[m.id] = m.to_dict()
				if not is_mine(m.id):
					friends.append(m.to_dict())
		for one: Dictionary in mine:  # shared while the server was off
			if one.shared and there.get(one.map.id, {}) != one.map:
				publish(one.map.id)
		changed.emit())


func _send(what: Dictionary) -> void:
	_ask(HTTPClient.METHOD_POST, JSON.stringify(what), func(_d: Dictionary) -> void: pass)


func _ask(method: int, body: String, done: Callable) -> void:
	var url := _url()
	if url == "":
		return
	var http := HTTPRequest.new()
	http.accept_gzip = false
	http.timeout = 8.0
	add_child(http)
	http.request_completed.connect(func(_result: int, code: int, _headers: PackedStringArray, bytes: PackedByteArray) -> void:
		http.queue_free()
		var json := JSON.new()
		if code == 200 and json.parse(bytes.get_string_from_utf8()) == OK and json.data is Dictionary:
			done.call(json.data))
	if http.request(url, ["Content-Type: application/json"], method, body) != OK:
		http.queue_free()


func _process(delta: float) -> void:
	_wait += delta
	if _wait > 30.0:
		_wait = 0.0
		fetch()
