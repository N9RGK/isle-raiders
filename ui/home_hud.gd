class_name HomeHud
extends CanvasLayer
## Everything drawn flat over the home island: gold, squads, the shop, the horn, and friends calling.

signal quit
signal tool_picked(kind: String)
signal color_picked(index: int)
signal squad_changed(slot: int)
signal upgrade(tile: int)
signal take_down(tile: int)
signal move(tile: int)
signal panel_closed
signal horn(choice: String)
signal defend(call_friends: bool)
signal answer(code: String)
signal keep(id: String)
signal keep_going
signal restore(code: String)

const HORN_WORDS := {
	"normal": ["Normal trip", "Win %d gold and %d Star Heart", "boat"],
	"scary": ["Super scary trip", "Win %d gold and %d Star Hearts", "witch"],
	"last": ["The last battle", "Win it and keep one thing forever", "star_heart"],
}

var _root := Control.new()
var _me := HBoxContainer.new()
var _colors := VBoxContainer.new()
var _trip := UiKit.label("", 26)
var _purse := UiKit.label("", 20)
var _calls := VBoxContainer.new()
var _calls_shown := "?"
var _squads := HBoxContainer.new()
var _bar := HBoxContainer.new()
var _tools := {}
var _panel := PanelContainer.new()
var _card_box := CenterContainer.new()
var _card := PanelContainer.new()
var _hint := UiKit.label("", 21)
var _hint_box := PanelContainer.new()
var _hint_until := 0.0
var _standing_hint := ""
var _banner := UiKit.label("", 60, Color.WHITE)
var _portraits := {}
var _campaign: CoreCampaign


func _ready() -> void:
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UiKit.theme()
	add_child(_root)
	var left := _stack()
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	top.add_child(UiKit.button("Menu", func() -> void: quit.emit()))
	top.add_child(UiKit.button("Treasures", _show_treasures))
	top.add_child(UiKit.button("Island code", _show_code))
	left.add_child(top)
	left.add_child(_me)
	left.add_child(_colors)
	_corner(Control.PRESET_TOP_LEFT, left)
	var middle := _stack()
	var facts := PanelContainer.new()
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", -2)
	for l: Label in [_trip, _purse]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		words.add_child(l)
	facts.add_child(words)
	facts.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	middle.add_child(facts)
	middle.add_child(_calls)
	_corner(Control.PRESET_CENTER_TOP, middle)
	var army := HBoxContainer.new()
	army.add_theme_constant_override("separation", 8)
	_squads.add_theme_constant_override("separation", 8)
	army.add_child(_squads)
	var blow := UiKit.button("Sound\nthe horn", _ask_horn, true)
	blow.custom_minimum_size = Vector2(124, 112)
	blow.add_theme_font_size_override("font_size", 23)
	blow.tooltip_text = "Sail to a surprise island. Friends at home hear it and can come along."
	army.add_child(blow)
	_corner(Control.PRESET_BOTTOM_LEFT, army)
	_bar.add_theme_constant_override("separation", 8)
	_corner(Control.PRESET_BOTTOM_RIGHT, _bar)
	_panel.visible = false
	_corner(Control.PRESET_CENTER_RIGHT, _panel)
	_hint_box.add_child(_hint)
	_hint_box.visible = false
	_hint_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_center(_hint_box, -200, -138)
	_banner.add_theme_color_override("font_outline_color", Palette.INK)
	_banner.add_theme_constant_override("outline_size", 14)
	_banner.modulate.a = 0.0
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var high := CenterContainer.new()
	high.mouse_filter = Control.MOUSE_FILTER_IGNORE
	high.add_child(_banner)
	_root.add_child(high)
	high.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	high.offset_top = 130
	_card_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_card_box)
	_card_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card_box.add_child(_card)
	_card.visible = false


static func _stack() -> VBoxContainer:
	var s := VBoxContainer.new()
	s.add_theme_constant_override("separation", 8)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return s


func _corner(anchor: Control.LayoutPreset, child: Control) -> void:
	var m := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 14)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(child)
	_root.add_child(m)
	m.set_anchors_and_offsets_preset(anchor, Control.PRESET_MODE_MINSIZE)
	m.grow_horizontal = [Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BEGIN][int(m.anchor_left * 2)]
	m.grow_vertical = [Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BEGIN][int(m.anchor_top * 2)]


func _center(child: Control, top: float, bottom: float) -> void:
	var c := CenterContainer.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(child)
	_root.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	c.offset_top = top
	c.offset_bottom = bottom


func _portrait(kind: String, tint := -1) -> Texture2D:
	var key := kind + str(tint)
	if not _portraits.has(key):
		_portraits[key] = UiKit.portrait(self, kind, Palette.player(tint))
	return _portraits[key]


static func _empty(box: Node) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


static func _price(gold: int, hearts: int) -> String:
	var parts: Array[String] = []
	if gold > 0:
		parts.append("%d gold" % gold)
	if hearts > 0:
		parts.append("%d Star Heart%s" % [hearts, "" if hearts == 1 else "s"])
	return " and ".join(parts)


# ---------------------------------------------------------------- what is always there

func show_campaign(c: CoreCampaign, tool: String) -> void:
	_campaign = c
	var home := c.home
	_trip.text = "%s's island" % Menu.player_name()
	_purse.text = "%d gold     %d Star Heart%s     %s" % [home.gold, home.hearts, "" if int(home.hearts) == 1 else "s",
		"The last battle is next" if c.last_trip_next() else "Trip %d of %d is next" % [int(home.trips) + 1, int(c.book.trips)]]
	var color := maxi(0, Menu.saved_color())
	_empty(_me)
	_me.add_child(UiKit.portrait_button(_portrait("guard", color), Palette.player(color), func() -> void:
		if _colors.get_child_count() > 0:
			_empty(_colors)
			return
		var box := PanelContainer.new()
		box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		box.add_child(UiKit.swatches(color, {}, func(i: int) -> void:
			_empty(_colors)
			color_picked.emit(i)))
		_colors.add_child(box)))
	_empty(_squads)
	for slot in home.picks.size():
		var kind := str(home.picks[slot])
		var spec: Dictionary = c.data.units[kind]
		var b := UiKit.button(str(spec.name), func() -> void: squad_changed.emit(slot))
		b.icon = _portrait(kind, color)
		b.expand_icon = true
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.custom_minimum_size = Vector2(104, 112)
		b.add_theme_font_size_override("font_size", 20)
		b.add_theme_constant_override("icon_max_width", 72)
		b.tooltip_text = "%s\n%s\nTap to bring a different kind of squad." % [spec.name, UiKit._wrap(spec.blurb)]
		for state: String in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(state, UiKit.color_card(Palette.player(color), false))
		_squads.add_child(b)
	_empty(_bar)
	_tools.clear()
	var shop := c.shop()
	for kind: String in shop:
		var price := int(shop[kind])
		var b := UiKit.button("%s  %d" % [str(c.data.buildings[kind].name).replace("Rock tower", "Tower").replace("Gatehouse", "Gate").replace("Gold mine", "Mine"), price], func() -> void: pass)
		b.toggle_mode = true
		b.set_pressed_no_signal(kind == tool)
		b.icon = _portrait(kind)
		b.expand_icon = true
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.custom_minimum_size = Vector2(92, 112)
		b.add_theme_font_size_override("font_size", 20)
		b.add_theme_constant_override("icon_max_width", 76)
		b.tooltip_text = "%s\n%s\n%d gold" % [c.data.buildings[kind].name, UiKit._wrap(c.data.buildings[kind].blurb), price]
		b.disabled = int(home.gold) < price
		b.toggled.connect(func(on: bool) -> void:
			for other: String in _tools:
				if other != kind:
					_tools[other].set_pressed_no_signal(false)
			tool_picked.emit(kind if on else ""))
		_bar.add_child(b)
		_tools[kind] = b


func drop_tool() -> void:
	for kind: String in _tools:
		_tools[kind].set_pressed_no_signal(false)


# ---------------------------------------------------------------- one building

func show_panel(c: CoreCampaign, tile: int) -> void:
	var kind := str(c.at(tile).kind)
	var spec: Dictionary = c.data.buildings[kind]
	_empty(_panel)
	var stack := _stack()
	stack.custom_minimum_size.x = 250
	var head := HBoxContainer.new()
	var title := UiKit.label(str(spec.name), 27)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(UiKit.button("Close", func() -> void: panel_closed.emit()))
	stack.add_child(head)
	var about := UiKit.label(str(spec.blurb), 19)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD
	stack.add_child(about)
	var next := c.next_level(kind)
	if not next.is_empty():
		var up: Dictionary = c.data.buildings[next.kind]
		var why := c.why_not_upgrade(tile)
		var b := UiKit.button("%s\n%s" % [up.name, _price(next.gold, next.hearts)], func() -> void: upgrade.emit(tile))
		b.icon = _portrait(next.kind)
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 60)
		b.custom_minimum_size.y = 72
		b.add_theme_font_size_override("font_size", 19)
		b.disabled = why != ""
		stack.add_child(b)
		var more := UiKit.label(str(up.blurb) if c.main_of(kind) != "keep" else "Raiders will come for it, so get ready.", 18)
		if why != "":
			more.text = why.left(1).to_upper() + why.substr(1) + "."
		more.autowrap_mode = TextServer.AUTOWRAP_WORD
		stack.add_child(more)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var shift := UiKit.button("Move\n%d gold" % int(c.book.move_gold), func() -> void: move.emit(tile))
	shift.disabled = int(c.home.gold) < int(c.book.move_gold)
	var both: Array[Button] = [shift]
	if c.main_of(kind) != "keep":
		var back := c.worth(kind)
		both.append(UiKit.button("Take down\n+%s" % _price(back.gold, back.hearts).replace(" and ", ", "), func() -> void: take_down.emit(tile)))
	for b in both:
		b.add_theme_font_size_override("font_size", 17)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	stack.add_child(row)
	_panel.add_child(stack)
	_panel.visible = true


func close_panel() -> void:
	_panel.visible = false


# ---------------------------------------------------------------- cards in the middle

func _open_card(title: String, about := "") -> VBoxContainer:
	_empty(_card)
	var stack := _stack()
	stack.custom_minimum_size.x = 430
	var head := UiKit.label(title, 38)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(head)
	if about != "":
		var text := UiKit.label(about, 21)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.autowrap_mode = TextServer.AUTOWRAP_WORD
		stack.add_child(text)
	_card.add_child(stack)
	_card.visible = true
	return stack


func close_card() -> bool:
	var was := _card.visible
	_card.visible = false
	return was


func _row(stack: VBoxContainer) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	stack.add_child(row)
	return row


func _choice(stack: VBoxContainer, text: String, picked: Callable, main := false) -> Button:
	var b := UiKit.button(text, picked, main)
	stack.add_child(b)
	return b


func _ask_horn() -> void:
	var c := _campaign
	if c.home.won:
		show_offer(c)
		return
	var last := c.last_trip_next()
	var stack := _open_card("The last battle" if last else "Where to?", str(c.book.last.story) if last else "The horn calls your friends. The island is a surprise.")
	var row := _row(stack)
	for choice: String in c.choices():
		var words: Array = HORN_WORDS[choice]
		row.add_child(UiKit.picture_card(_portrait(words[2], 0), words[0], words[1] % [int(c.book.gold[choice]), int(c.book.hearts[choice])] if choice != "last" else words[1],
			func() -> void: horn.emit(choice)))
	_choice(stack, "Not yet", close_card)


func ask_defend(c: CoreCampaign, online: bool) -> void:
	var next := c.next_level(str(c.home.buildings[0].kind))
	var stack := _open_card("Raiders will come!", "Building the %s takes %s, and it draws raiders to your island. Defend your hall to finish it. You only pay if you win." % [
		str(c.data.buildings[next.kind].name).to_lower(), _price(next.gold, next.hearts)])
	if online:
		_choice(stack, "Sound the help horn", func() -> void: defend.emit(true), true)
	_choice(stack, "Fight alone, for %d more gold" % int(c.book.gold.alone), func() -> void: defend.emit(false), not online)
	_choice(stack, "Not yet", close_card)


## The campaign is won: choose what to keep.
func show_offer(c: CoreCampaign) -> void:
	var stack := _open_card("You won the campaign!", "Pick one thing to keep forever. Then a new island is waiting for you.")
	var row := _row(stack)
	for id: String in c.home.offer:
		var k: Dictionary = c.book.keepsakes[id]
		row.add_child(UiKit.picture_card(_portrait(str(k.icon), 0), str(k.name), str(k.blurb), func() -> void:
			close_card()
			keep.emit(id)))
	_choice(stack, "Not yet: stay on this island", func() -> void:
		close_card()
		keep_going.emit())


func _show_treasures() -> void:
	var c := _campaign
	var stack := _open_card("Treasures")
	var known: Array[String] = []
	for kind: String in c.home.units:
		known.append(str(c.data.units[kind].name) + (" (veterans)" if int(c.home.units[kind]) > 1 else ""))
	var lines: Array[String] = ["You can lead: " + ", ".join(known), ""]
	if c.forever.keepsakes.is_empty():
		lines.append("Win a whole campaign to keep something forever.")
	else:
		lines.append("Yours forever:")
	var text := UiKit.label("\n".join(lines), 21)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD
	stack.add_child(text)
	var counts := {}
	for k: Dictionary in c.forever.keepsakes:
		counts[k.id] = counts.get(k.id, 0) + 1
	var row := _row(stack)
	for id: String in counts:
		var k: Dictionary = c.book.keepsakes.get(id, {"name": id, "blurb": "", "icon": "chest"})
		var one := VBoxContainer.new()
		one.tooltip_text = str(k.blurb)
		one.add_child(UiKit.big_picture(_portrait(str(k.icon), 0), 84))
		var name_tag := UiKit.label(str(k.name) + (" x%d" % counts[id] if counts[id] > 1 else ""), 17)
		name_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		one.add_child(name_tag)
		row.add_child(one)
	_choice(stack, "Close", close_card)


## Browsers keep saves separately for each computer and address, so a code carries an island over.
func _show_code() -> void:
	var stack := _open_card("Island code", "Your island is saved in this browser. To move it to another computer, copy this code and paste it there.")
	var mine := LineEdit.new()
	mine.text = Save.to_code(_campaign)
	mine.editable = false
	mine.select_all_on_focus = true
	mine.custom_minimum_size.y = 46
	stack.add_child(mine)
	_choice(stack, "Copy my code", func() -> void:
		DisplayServer.clipboard_set(mine.text)
		mine.grab_focus()
		mine.select_all()
		toast("Copied. If pasting doesn't work, press Control or Command and C"))
	var theirs := LineEdit.new()
	theirs.placeholder_text = "Paste a code here"
	theirs.custom_minimum_size.y = 46
	stack.add_child(theirs)
	var sure := [false]
	var use := UiKit.button("Use this code", func() -> void: pass)
	use.pressed.connect(func() -> void:
		if theirs.text.strip_edges() == "":
			return
		if not sure[0]:
			sure[0] = true
			use.text = "This replaces the island here. Really?"
			return
		close_card()
		restore.emit(theirs.text))
	stack.add_child(use)
	_choice(stack, "Close", close_card)


# ---------------------------------------------------------------- friends calling

func show_calls(rooms: Array) -> void:
	# Rebuild only when something changed, or a tap could land just as its button is replaced.
	var now := str(rooms.map(func(r: Dictionary) -> Array: return [r.code, r.players]))
	if now == _calls_shown:
		return
	_calls_shown = now
	_empty(_calls)
	for r: Dictionary in rooms.slice(0, 3):
		var info: Dictionary = r.info
		var code := str(r.code)
		var who := str(info.get("by", "A friend")).left(16)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UiKit._box(Palette.GOLD, 12, 14, 8))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		row.add_child(UiKit.label("%s needs help at home!" % who if info.get("horn") == "attack"
			else "%s sounds the horn!%s" % [who, "  Super scary" if info.get("danger") == "scary" else ("  The last battle" if info.get("danger") == "last" else "")], 21))
		row.add_child(UiKit.button("Go", func() -> void: answer.emit(code), true))
		card.add_child(row)
		_calls.add_child(card)


# ---------------------------------------------------------------- words that come and go

func hint(text: String) -> void:
	_standing_hint = text


func toast(text: String, seconds := 2.6) -> void:
	_hint.text = text
	_hint_until = Time.get_ticks_msec() / 1000.0 + seconds


func banner(text: String) -> void:
	_banner.text = text
	var show := create_tween()
	show.tween_property(_banner, "modulate:a", 1.0, 0.25)
	show.tween_interval(1.6)
	show.tween_property(_banner, "modulate:a", 0.0, 0.7)


func _process(_delta: float) -> void:
	if Time.get_ticks_msec() / 1000.0 >= _hint_until:
		_hint.text = _standing_hint
	_hint_box.visible = _hint.text != "" and not _card.visible
