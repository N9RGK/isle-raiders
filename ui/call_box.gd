class_name CallBox
extends CanvasLayer
## The alliance's horn calls: who is calling, for what, and your answer. A small box in the corner that never blocks the screen.

signal rang  # someone else has just sounded a horn

var party: Party

var _root := Control.new()
var _place := MarginContainer.new()
var _panel := PanelContainer.new()
var _stack := VBoxContainer.new()
var _over := ""
var _shown := ""
var _heard := {}
var _count: Label
var _portraits := {}


func _ready() -> void:
	layer = 3
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UiKit.theme()
	add_child(_root)
	_place.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_place)
	_place.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_place.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_place.add_theme_constant_override("margin_right", 14)
	var look := UiKit._box(Color(Palette.PAPER, 0.97), 14, 14, 10)
	look.set_border_width_all(4)
	look.border_color = Palette.GOLD
	_panel.add_theme_stylebox_override("panel", look)
	_panel.visible = false
	_stack.add_theme_constant_override("separation", 7)
	_stack.custom_minimum_size.x = 286
	_panel.add_child(_stack)
	_place.add_child(_panel)
	party.changed.connect(_refresh)
	_refresh()


## "home", "maps", or "" to hide during a battle and on the menu.
func show_over(what: String) -> void:
	_over = what
	_place.add_theme_constant_override("margin_top", 14 if what == "home" else 250)
	_shown = "?"
	if is_inside_tree():
		_refresh()


static func _names(list: Array) -> String:
	var names := list.map(func(m: Dictionary) -> String: return str(m.name))
	return ", ".join(names.slice(0, -1)) + " and " + names[-1] if names.size() > 1 else ("" if names.is_empty() else names[0])


func _picture(kind: String) -> Texture2D:
	if not _portraits.has(kind):
		_portraits[kind] = UiKit.portrait(self, kind)
	return _portraits[kind]


func _refresh() -> void:
	var mine := str(party.me().get("vote", ""))
	for m: Dictionary in party.goers():
		if m.id != party.my_id and _heard.get(m.id) != m.vote:
			rang.emit.call_deferred()
	_heard = {}
	for m: Dictionary in party.goers():
		_heard[m.id] = m.vote
	var battle: bool = party.phase == "battle" and not party.me().get("in", false) and not party.in_battle().is_empty()
	var calls: bool = party.phase == "home" and not party.goers().is_empty() and party.members.size() > 1
	_panel.visible = _over != "" and (battle or calls)
	if not _panel.visible:
		_shown = ""
		return
	# Rebuilt only when something changed, so a tap never lands on a button that is being replaced.
	var now := str([battle, party.where, mine, party.go_in >= 0.0, party.leader, party.members.values().map(func(m: Dictionary) -> Array: return [m.name, m.vote, m.get("in", false), m.get("asked", false)])])
	if now != _shown:
		_shown = now
		HomeHud._empty(_stack)
		_count = null
		if battle:
			_build_battle()
		else:
			_build_calls(mine)
	if _count != null:
		_count.text = "We sail in %d" % ceili(party.go_in)


func _build_battle() -> void:
	var there := party.in_battle()
	_line("%s %s in battle: %s" % [_names(there), "is" if there.size() == 1 else "are", party.where], 21)
	_stack.add_child(UiKit.button("Jump in!", party.jump_in, true))


func _build_calls(mine: String) -> void:
	for c: Dictionary in party.choices:
		var who := party.goers().filter(func(m: Dictionary) -> bool: return m.vote == c.id)
		if who.is_empty():
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row.add_child(UiKit.big_picture(_picture(str(c.icon)), 58))
		var words := VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.add_theme_constant_override("separation", -2)
		var others := who.filter(func(m: Dictionary) -> bool: return m.id != party.my_id)
		var said := "You sounded the horn" if others.is_empty() else ("%s %s calling!" % [_names(others), "is" if others.size() == 1 else "are"] if mine != c.id else "You and %s" % _names(others))
		for text: Array in [[str(c.title), 23], [said, 17]]:
			var l := UiKit.label(text[0], text[1])
			l.autowrap_mode = TextServer.AUTOWRAP_WORD
			l.custom_minimum_size.x = 200
			words.add_child(l)
		row.add_child(words)
		_stack.add_child(row)
		if mine != c.id:
			_stack.add_child(UiKit.button("I'm in!", party.vote.bind(str(c.id)), true))
	var going := not mine in ["", Party.STAY]
	if party.go_in >= 0.0:
		_count = _line("", 24)
		if party.may_go_now(party.my_id):
			_stack.add_child(_small("Go now", party.go_now))
		if party.may_ask_more(party.my_id):
			_stack.add_child(_small("Wait, more time!", party.more_time))
	elif going:
		_line("Waiting for %s" % _names(party.waiting_for()), 17)
		_stack.add_child(_small("Go now", party.go_now))
	if mine != Party.STAY:
		_stack.add_child(_small("Never mind, I'll stay home" if going else "Not now", party.vote.bind(Party.STAY)))
	else:
		_line("You're staying home this time", 17)


func _line(text: String, size: int) -> Label:
	var l := UiKit.label(text, size)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	_stack.add_child(l)
	return l


static func _small(text: String, pressed: Callable) -> Button:
	var b := UiKit.button(text, pressed)
	b.add_theme_font_size_override("font_size", 19)
	b.custom_minimum_size.y = 42
	return b
