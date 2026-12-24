class_name Meetpoint
extends Node
## Client for the Meetpoint relay on games.julicher.net.
## Its rules: https://github.com/n9wxu/julicher-games/blob/main/docs/network-games.md
## This file knows about rooms and bytes, and nothing about the game.

signal opened
signal rooms_listed(rooms: Array)
signal hosted(code: String)
signal welcomed(you: int, host: int, code: String)
signal peer_joined(id: int, peer_name: String)
signal peer_left(id: int)
signal host_changed(id: int)
signal data(from: int, bytes: PackedByteArray)
signal refused(code: String)
signal lost(why: String)

const EVERYONE := 255

var _ws: WebSocketPeer
var _was_open := false
var _waited := 0.0
var room_info := {}  # what the host says about the room we are in


static func default_url() -> String:
	var from_env := OS.get_environment("ISLE_RELAY")
	if from_env != "":
		return from_env
	if OS.has_feature("web"):
		# get_interface, not eval: the site's security policy forbids eval.
		var loc := JavaScriptBridge.get_interface("location")
		if loc != null:
			return "%s//%s/v1/ws" % ["wss:" if str(loc.protocol) == "https:" else "ws:", str(loc.host)]
	return _config().site_relay


## True on the family's own network, where everyone who can see a game is a friend, so games find each other by themselves.
## On the public site that would invite strangers: there, playing together is always something you choose.
static func among_friends() -> bool:
	if OS.get_environment("ISLE_RELAY") != "":
		return true
	if OS.has_feature("web"):
		var loc := JavaScriptBridge.get_interface("location")
		return loc != null and str(loc.protocol) == "http:"
	return false


static func _config() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/net.json"))


func open(url: String = default_url()) -> void:
	close()
	var cfg := _config()
	_ws = WebSocketPeer.new()
	_ws.inbound_buffer_size = 1 << 20
	_ws.outbound_buffer_size = 1 << 20
	_ws.max_queued_packets = 4096
	_was_open = false
	_waited = 0.0
	if _ws.connect_to_url("%s?app=%s&ver=%s" % [url, cfg.app, cfg.version]) != OK:
		_ws = null
		lost.emit.call_deferred("could not reach the server")


func close() -> void:
	if _ws != null:
		_ws.close()
		_ws = null


func is_open() -> bool:
	return _ws != null and _ws.get_ready_state() == WebSocketPeer.STATE_OPEN


func list_rooms() -> void:
	_control({"t": "list"})


## info is shown to everyone who lists the rooms: the campaign says here which horn was sounded.
func host_room(room_name: String, max_players: int, info := {}) -> void:
	_control({"t": "host", "name": room_name.substr(0, 32), "max": max_players, "public": true, "info": info})


func join_code(code: String, player_name: String) -> void:
	_control({"t": "join", "code": code.strip_edges().to_upper(), "name": player_name})


## Host only: new facts about the room for the lists. The site's lobby of all games reads isPlaying, freeSeats and canWatch.
func describe(info: Dictionary) -> void:
	_control({"t": "info", "info": info})


## Host only: puts someone out of the room.
func kick(id: int) -> void:
	_control({"t": "kick", "id": id})


func send(to: int, bytes: PackedByteArray) -> void:
	if not is_open():
		return
	var frame := PackedByteArray([to, 0])
	frame.append_array(bytes)
	_ws.send(frame)


func _control(msg: Dictionary) -> void:
	if is_open():
		_ws.send_text(JSON.stringify(msg))


func _process(delta: float) -> void:
	if _ws == null:
		return
	_ws.poll()
	var state := _ws.get_ready_state()
	if state == WebSocketPeer.STATE_CONNECTING:
		_waited += delta
		if _waited > 8.0:
			_ws = null
			lost.emit("could not reach the server")
		return
	if state == WebSocketPeer.STATE_OPEN and not _was_open:
		_was_open = true
		opened.emit()
	while _ws != null and _ws.get_available_packet_count() > 0:
		var packet := _ws.get_packet()
		if _ws.was_string_packet():
			_on_control(packet.get_string_from_utf8())
		elif packet.size() > 2:
			data.emit(packet[1], packet.slice(2))
	if _ws != null and state == WebSocketPeer.STATE_CLOSED:
		_ws = null
		lost.emit("the connection dropped" if _was_open else "could not reach the server")


func _on_control(text: String) -> void:
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		return
	var m: Dictionary = json.data
	match str(m.get("t")):
		"rooms": rooms_listed.emit(m.rooms)
		"hosted": hosted.emit(str(m.code))
		"welcome":
			room_info = m.info if m.get("info") is Dictionary else {}
			welcomed.emit(int(m.you), int(m.host), str(m.code))
		"join": peer_joined.emit(int(m.id), str(m.name))
		"leave": peer_left.emit(int(m.id))
		"owner": host_changed.emit(int(m.id))
		"error": refused.emit(str(m.code))
		"closed": lost.emit("the host took you out of the game" if str(m.get("why")) == "kicked" else "the room closed")
