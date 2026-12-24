class_name Menu
extends CanvasLayer
## First screen: play alone or with friends, a campaign or a quick game.

signal campaign(player_name: String)
signal alone(player_name: String)
signal host(net: Meetpoint, together: bool)  # together: a shared campaign, else a quick game
signal join(net: Meetpoint, code: String)

const FIRST: Array[String] = ["Captain", "Mossy", "Salty", "Brave", "Sir", "Lady", "Stormy", "Old"]
const LAST: Array[String] = ["Barnacle", "Puffin", "Lantern", "Thistle", "Kelp", "Pebble", "Heron", "Biscuit"]

var _root := Control.new()
var _name := LineEdit.new()
var _code := LineEdit.new()
var _colors := VBoxContainer.new()
var _face := HBoxContainer.new()  # your portrait: tap it to pick a color
var _list := VBoxContainer.new()
var _status := UiKit.label("", 19)
var _online := VBoxContainer.new()
var _solo := HBoxContainer.new()
var _net: Meetpoint
var _wait := 0.0
var _shown := "?"


func _ready() -> void:
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UiKit.theme()
	add_child(_root)
	var side := MarginContainer.new()
	_root.add_child(side)
	side.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	for edge: String in ["left", "top", "bottom"]:
		side.add_theme_constant_override("margin_" + edge, 44)
	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.custom_minimum_size.x = 380
	stack.add_theme_constant_override("separation", 12)
	var card := PanelContainer.new()
	var pad := UiKit._box(Color(Palette.PAPER, 0.95), 18, 30, 24)
	card.add_theme_stylebox_override("panel", pad)
	card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	card.add_child(stack)
	side.add_child(card)
	stack.add_child(UiKit.label("Isle Raiders", 72))
	var line := UiKit.label("Something is rowing in out of the fog.", 23)
	stack.add_child(line)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(_face)
	_name.text = _saved_name()
	_name.max_length = 16
	_name.custom_minimum_size = Vector2(0, 46)
	_name.placeholder_text = "Your name"
	_name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_name)
	stack.add_child(row)
	stack.add_child(_colors)
	_colors.visible = false
	_show_colors()
	stack.add_child(UiKit.button("Play with friends", _open_online, true))
	_solo.add_theme_constant_override("separation", 8)
	stack.add_child(UiKit.button("Play alone", func() -> void:
		_solo.visible = not _solo.visible
		_online.visible = false))
	_solo.add_child(_wide(UiKit.button("Campaign", func() -> void:
		_save_name()
		campaign.emit(_player_name()), true)))
	_solo.add_child(_wide(UiKit.button("Quick game", func() -> void:
		_save_name()
		alone.emit(_player_name()), true)))
	_solo.visible = false
	stack.add_child(_solo)
	_online.visible = false
	_online.add_theme_constant_override("separation", 8)
	_online.add_child(_status)
	_online.add_child(_list)
	var start := HBoxContainer.new()
	start.add_theme_constant_override("separation", 8)
	start.add_child(_wide(UiKit.button("Start a campaign", func() -> void: _host(true), true)))
	start.add_child(_wide(UiKit.button("Start a quick game", func() -> void: _host(false), true)))
	_online.add_child(start)
	var by_code := HBoxContainer.new()
	_code.placeholder_text = "Or type a code"
	_code.max_length = 6
	_code.custom_minimum_size = Vector2(0, 46)
	_code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_code.text_submitted.connect(func(_t: String) -> void: _join(_code.text))
	by_code.add_child(_code)
	by_code.add_child(UiKit.button("Join", func() -> void: _join(_code.text)))
	_online.add_child(by_code)
	stack.add_child(_online)
	# So a family can check at a glance that everyone is on the same one.
	stack.add_child(UiKit.label("Version %s" % Meetpoint._config().release, 17, Color(Palette.INK, 0.65)))
	_join_linked_game.call_deferred()


## The site's lobby and shared links open a game by its code: /play/isle-raiders/#KQ7M2X
## Only the first menu follows the link, so leaving that game does not lead straight back in.
static var _link_followed := false


static func _linked_code() -> String:
	if _link_followed or not OS.has_feature("web"):
		return ""
	_link_followed = true
	var loc := JavaScriptBridge.get_interface("location")
	var code := str(loc.hash).trim_prefix("#").to_upper() if loc != null else ""
	return code if RegEx.create_from_string("^[A-Z0-9]{6}$").search(code) != null else ""


func _join_linked_game() -> void:
	var code := _linked_code()
	if code == "":
		return
	_open_online()
	_status.text = "Joining the game..."
	_net.opened.connect(func() -> void: _join(code), CONNECT_DEFERRED)


func say(text: String) -> void:
	_status.text = text
	_online.visible = true
	_colors.visible = false


func _player_name() -> String:
	var n := _name.text.strip_edges()
	return n if n != "" else "Captain"


static func player_name() -> String:
	var f := ConfigFile.new()
	return str(f.get_value("player", "name", "Captain")) if f.load("user://player.cfg") == OK else "Captain"


func _saved_name() -> String:
	var f := ConfigFile.new()
	if f.load("user://player.cfg") == OK:
		return str(f.get_value("player", "name", "Captain"))
	return "%s %s" % [FIRST.pick_random(), LAST.pick_random()]


func _save_name() -> void:
	var f := ConfigFile.new()
	f.load("user://player.cfg")
	f.set_value("player", "name", _player_name())
	f.save("user://player.cfg")


func _show_colors() -> void:
	for c in _colors.get_children() + _face.get_children():
		c.queue_free()
	var now := maxi(0, saved_color())
	_face.add_child(UiKit.portrait_button(UiKit.portrait(self, "guard", Palette.player(now)), Palette.player(now), func() -> void:
		_colors.visible = not _colors.visible))
	_colors.add_child(UiKit.swatches(now, {}, func(i: int) -> void:
		save_color(i)
		_colors.visible = false
		_show_colors()))


## A made-up id that stays with this browser. Only a host sees it, to recognize someone they kicked.
static func device_id() -> String:
	var f := ConfigFile.new()
	f.load("user://player.cfg")
	var id := str(f.get_value("player", "device", ""))
	if id == "":
		id = Crypto.new().generate_random_bytes(8).hex_encode()
		f.set_value("player", "device", id)
		f.save("user://player.cfg")
	return id


## -1 until they pick one.
static func saved_color() -> int:
	var f := ConfigFile.new()
	return int(f.get_value("player", "color", -1)) if f.load("user://player.cfg") == OK else -1


static func save_color(index: int) -> void:
	var f := ConfigFile.new()
	f.load("user://player.cfg")
	f.set_value("player", "color", index)
	f.save("user://player.cfg")


static func _wide(b: Button) -> Button:
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b


func _open_online() -> void:
	_solo.visible = false
	_colors.visible = false  # makes room for the list of games
	_online.visible = true
	_status.text = "Looking for games..."
	_shown = "?"
	if _net != null:
		_net.queue_free()
	_net = Meetpoint.new()
	add_child(_net)
	_net.opened.connect(func() -> void: _net.list_rooms())
	_net.rooms_listed.connect(_show_rooms)
	_net.lost.connect(func(why: String) -> void:
		_status.text = "Sorry, %s." % why
		_net = null)
	_net.open()


func _show_rooms(rooms: Array) -> void:
	# Rebuild only when something changed, or a tap could land just as its button is replaced.
	var now := str(rooms.map(func(r: Dictionary) -> Array: return [r.get("code"), r.name, r.players]))
	if now == _shown:
		return
	_shown = now
	for c in _list.get_children():
		c.queue_free()
	_status.text = "Pick a game to join:" if not rooms.is_empty() else "No games open yet. Start one, and your friends will see it here."
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD
	for r: Dictionary in rooms.slice(0, 5):
		if not r.has("code"):
			continue
		var code := str(r.code)
		var full := int(r.players) >= int(r.max)
		var b := UiKit.button("%s   %d of %d" % [str(r.name), int(r.players), int(r.max)], func() -> void: _join(code))
		b.disabled = full
		_list.add_child(b)


func _process(delta: float) -> void:
	if _net != null and _net.is_open():
		_wait += delta
		if _wait > 3.0:
			_wait = 0.0
			_net.list_rooms()


## The open connection moves to the match, so the menu lets go of it.
func _hand_over() -> Meetpoint:
	var net := _net
	_net = null
	remove_child(net)
	net.rooms_listed.disconnect(_show_rooms)
	for c in net.lost.get_connections():
		net.lost.disconnect(c.callable)
	_save_name()
	return net


func _host(together: bool) -> void:
	if _net != null and _net.is_open():
		host.emit(_hand_over(), together)


func _join(code: String) -> void:
	if _net != null and _net.is_open() and code.strip_edges() != "":
		join.emit(_hand_over(), code)
