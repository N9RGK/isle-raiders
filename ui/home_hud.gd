class_name HomeHud
extends CanvasLayer
## Everything drawn flat over the home island: gold, squads, the shop, the horn, and the friends building theirs.

signal quit
signal tool_picked(kind: String)
signal color_picked(index: int)
signal squad_swapped(sid: int)
signal squad_hired(kind: String)
signal upgrade(tile: int, kind: String)
signal take_down(tile: int)
signal move(tile: int)
signal panel_closed
signal horn(choice: String)  # "" takes it back
signal defend
signal dare  # call raiders over, just for a fight
signal make_maps
signal kick(id: int)
signal invite  # open my campaign to friends
signal join_found(code: String, into_battle: bool)
signal friend_found
signal keep(id: String)
signal keep_going
signal dragon_named(called: String)
signal rider_picked(sid: int)
signal ship_named(called: String)
signal giant_named(called: String)
signal crowned(what: String)
signal ram_picked(sid: int, on: bool)
signal kraken_named(called: String)
signal animal_unlocked(kind: String)
signal animal_picked(sid: int, kind: String)
signal crew_picked(sid: int, on: bool)
signal restore(code: String)

var _root := Control.new()
var _me := HBoxContainer.new()
var _colors := VBoxContainer.new()
var _trip := UiKit.label("", 26)
var _purse := HBoxContainer.new()
var _next_trip := UiKit.label("", 18)
var _friends := VBoxContainer.new()
var _friends_shown := ""
var _kicking := -1
var _party_open := false
var _party_button: Button
var _blow: Button
var _rams: Button  # Arthur's battering rams, once they are yours
var _animals: Button  # once the fox has given you one
var _party: Party
var _invite: Button
var _found := VBoxContainer.new()  # islands nearby that are not linked with ours
var _quiet_sea := UiKit.label("No other islands in sight", 17)
var _allies: PanelContainer
var _found_shown := ""
var _voting := {}  # the open card's choices: id -> its vote label
var _voting_shown := ""
var _squads := HBoxContainer.new()
var _roster_open := false
var _army := BoxContainer.new()  # squads and the horn: side by side, or the horn on top when three squads need the room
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
	top.add_child(UiKit.sure_button("Menu", "Really leave?", func() -> void: quit.emit()))
	top.add_child(UiKit.button("Treasures", _show_treasures))
	top.add_child(UiKit.button("Island code", _show_code))
	_party_button = UiKit.button("Party", func() -> void:
		_party_open = not _party_open
		_kicking = -1
		if _party != null:
			_show_friends(_party))
	_party_button.tooltip_text = "Lets the host send someone out."
	_party_button.visible = false
	top.add_child(_party_button)
	left.add_child(top)
	var mine := HBoxContainer.new()
	mine.add_theme_constant_override("separation", 8)
	mine.add_child(_me)
	var maps := UiKit.button("Make an island", func() -> void: make_maps.emit())
	maps.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mine.add_child(maps)
	var fight := UiKit.button("Call raiders", _ask_dare)
	fight.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fight.tooltip_text = "Raiders attack your own island, whenever you like."
	mine.add_child(fight)
	left.add_child(mine)
	var magic := HBoxContainer.new()
	magic.add_theme_constant_override("separation", 8)
	_animals = UiKit.button("Animals", func() -> void: ask_animals(_campaign), true)
	_rams = UiKit.button("Rams", func() -> void: ask_rams(_campaign), true)
	for b: Button in [_animals, _rams]:
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 56)
		b.custom_minimum_size = Vector2(170 if b == _animals else 140, 66)
		b.visible = false
		magic.add_child(b)
	left.add_child(magic)
	left.add_child(_colors)
	var allies := PanelContainer.new()
	allies.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var list := _stack()
	list.add_child(UiKit.label("Island alliance", 22))
	list.add_child(_friends)
	list.add_child(_quiet_sea)
	list.add_child(_found)
	allies.add_child(list)
	_allies = allies
	left.add_child(allies)
	_invite = UiKit.button("Start an alliance", func() -> void: invite.emit())
	_invite.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_invite.visible = false
	left.add_child(_invite)
	_corner(Control.PRESET_TOP_LEFT, left)
	var middle := _stack()
	var facts := PanelContainer.new()
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", -2)
	_purse.alignment = BoxContainer.ALIGNMENT_CENTER
	_purse.add_theme_constant_override("separation", 6)
	for l: Label in [_trip, _next_trip]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.add_child(_trip)
	words.add_child(_purse)
	words.add_child(_next_trip)
	facts.add_child(words)
	facts.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	middle.add_child(facts)
	_corner(Control.PRESET_CENTER_TOP, middle)
	var army := _army
	army.add_theme_constant_override("separation", 8)
	_squads.add_theme_constant_override("separation", 8)
	army.add_child(_squads)
	_blow = UiKit.button("Sound\nthe horn", _ask_horn, true)
	_blow.custom_minimum_size = Vector2(124, 112)
	_blow.add_theme_font_size_override("font_size", 23)
	_blow.tooltip_text = "Say you are ready, and pick where to go."
	army.add_child(_blow)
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
	_next_trip.text = "The last battle is next" if c.last_trip_next() else "Trip %d is next" % (int(home.trips) + 1) if not c.book.last_battle else "Trip %d of %d is next" % [int(home.trips) + 1, int(c.book.trips)]
	_empty(_purse)
	for one: Array in [["chest", home.gold, "Gold"], ["star_heart", home.hearts, "Star Hearts"]]:
		var pic := UiKit.big_picture(_portrait(str(one[0])), 46)
		_purse.add_child(pic)
		var many := UiKit.label("%d" % int(one[1]), 34)
		many.tooltip_text = str(one[2])
		many.mouse_filter = Control.MOUSE_FILTER_PASS
		_purse.add_child(many)
		if one[0] == "chest":
			var gap := Control.new()
			gap.custom_minimum_size.x = 20
			_purse.add_child(gap)
	var color := maxi(0, Menu.saved_color())
	_animals.visible = not c.animal_choices().is_empty()
	if _animals.visible:
		_animals.icon = _portrait(str(home.animals[-1]), color)
	_rams.visible = c.quest_done("grail")
	if _rams.visible:
		_rams.icon = _portrait("my_ram", color)
		_trip.text = "%s %s of the Britons" % [str(home.crown).capitalize(), Menu.player_name()]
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
	_army.vertical = c.boat_size() > 2
	_army.move_child(_blow, 0 if _army.vertical else 1)
	_blow.custom_minimum_size.y = 58 if _army.vertical else 112
	_blow.text = "Sound the horn" if _army.vertical else "Sound\nthe horn"
	_empty(_squads)
	for one: Dictionary in c.boat_squads():
		_squads.add_child(_squad_card(c, one, color))
	for i in c.boat_size() - c.boat_squads().size():
		var empty := UiKit.button("Empty\nplace", show_roster)
		empty.custom_minimum_size = Vector2(104, 112)
		_squads.add_child(empty)
	if _roster_open:
		show_roster()
	_empty(_bar)
	_tools.clear()
	var shop := c.shop()
	_bar.add_theme_constant_override("separation", 8 if shop.size() <= 8 else 3)
	for kind: String in shop:
		var price := int(shop[kind])
		var spec: Dictionary = c.data.buildings.get(kind, {"name": "Slope", "blurb": "A way up a hill."})
		var b := UiKit.button("%s  %s" % [str(spec.name).replace("Rock tower", "Tower").replace("Gatehouse", "Gate").replace("Gold mine", "Mine").replace("Healer's hut", "Healer").replace("Dragon nest", "Your egg").replace("Siege workshop", "Workshop"), str(price) if price > 0 else ""], func() -> void: pass)
		b.toggle_mode = true
		b.set_pressed_no_signal(kind == tool)
		b.icon = _portrait({"slope": "pic_slope", "dragon_nest": "egg"}.get(kind, kind))
		b.expand_icon = true
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.custom_minimum_size = Vector2(76, 112)
		b.add_theme_font_size_override("font_size", 20 if shop.size() <= 8 else 16)  # room for the odd extra one
		b.add_theme_constant_override("icon_max_width", 76)
		b.tooltip_text = "%s\n%s\n%d gold" % [spec.name, UiKit._wrap(spec.blurb), price]
		b.disabled = int(home.gold) < price
		b.toggled.connect(func(on: bool) -> void:
			for other: String in _tools:
				if other != kind:
					_tools[other].set_pressed_no_signal(false)
			tool_picked.emit(kind if on else ""))
		_bar.add_child(b)
		_tools[kind] = b
	var next := c.next_to_learn()
	if next != "":  # one thing to look forward to, never the whole list
		var soon := UiKit.button("Win a trip", func() -> void: pass)
		soon.icon = _portrait(next)
		soon.expand_icon = true
		soon.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		soon.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		soon.custom_minimum_size = Vector2(76, 112)
		soon.add_theme_font_size_override("font_size", 16)
		soon.add_theme_constant_override("icon_max_width", 76)
		soon.tooltip_text = "%s\nWin your next trip to learn how to build it." % c.data.buildings[next].name
		soon.disabled = true
		_bar.add_child(soon)


## A squad may be somebody else on this trip: a dragon, or a catapult crew.
static func _looks_like(c: CoreCampaign, s: Dictionary) -> String:
	return "dragon" if c.rider() == int(s.sid) else (str(s.animal) if c.is_wild(s) else ("catapult" if c.is_crew(s) else "my_ram" if c.is_ram(s) else str(s.kind)))


func _squad_card(c: CoreCampaign, one: Dictionary, color: int) -> Button:
	var spec: Dictionary = c.data.units[one.kind]
	var b := UiKit.button("%s\nLevel %d" % [one.name, int(one.level)], show_roster)
	b.icon = _portrait(PlusModels.dressed(_looks_like(c, one), int(one.level)), color)
	b.expand_icon = true
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(104, 112)
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_constant_override("icon_max_width", 60)
	b.add_theme_constant_override("line_spacing", -4)
	b.tooltip_text = "%s leads the %s.\n%s\nTap to see all your squads." % [one.name, str(spec.name).to_lower(), UiKit._wrap(spec.blurb)]
	for state: String in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, UiKit.color_card(Palette.player(color), false))
	return b


## Everyone you lead, on the boat or at home. Tap one to swap.
func show_roster() -> void:
	var c := _campaign
	var color := maxi(0, Menu.saved_color())
	_empty(_panel)
	_roster_open = true
	var stack := _stack()
	stack.custom_minimum_size.x = 318
	var head := HBoxContainer.new()
	var title := UiKit.label("Your squads", 27)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(UiKit.button("Close", close_panel))
	stack.add_child(head)
	if c.has_ship():
		var called := UiKit.button("Your ship: %s" % c.home.ship.name, func() -> void: ask_ship(c))
		called.icon = _portrait(CoreShip.kind_of(c.ship_size()), color)
		called.expand_icon = true
		called.add_theme_constant_override("icon_max_width", 46)
		called.add_theme_font_size_override("font_size", 18)
		called.tooltip_text = "Tap to change her name"
		stack.add_child(called)
	if not c.my_giant().is_empty():
		stack.add_child(_small("Give %s a new name" % c.my_giant().name, func() -> void: ask_giant(c)))
	stack.add_child(UiKit.label("Tap to bring them along or leave them home", 17))
	var list := _stack()
	list.add_theme_constant_override("separation", 5)
	var sorted: Array = c.home.squads.duplicate()
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a.aboard and not b.aboard) or (a.aboard == b.aboard and int(a.sid) < int(b.sid)))
	for one: Dictionary in sorted:
		var sid := int(one.sid)
		var state := "On the boat" if one.aboard else ("Hurt: rests %d trip%s" % [one.rest, "" if int(one.rest) == 1 else "s"] if int(one.rest) > 0 else "At home")
		var b := UiKit.button("%s   Level %d\n%s" % [one.name, int(one.level), state], func() -> void: squad_swapped.emit(sid))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.icon = _portrait(PlusModels.dressed(_looks_like(c, one), int(one.level)), color)
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 46)
		b.add_theme_constant_override("line_spacing", -4)
		b.add_theme_font_size_override("font_size", 18)
		b.custom_minimum_size = Vector2(300, 56)
		b.modulate.a = 0.6 if int(one.rest) > 0 else 1.0
		b.tooltip_text = str(c.data.units[one.kind].name)
		if one.aboard:
			for look: String in ["normal", "hover", "pressed"]:
				b.add_theme_stylebox_override(look, UiKit._box(Palette.GOLD.lightened(0.45), 10, 10, 5))
		list.add_child(b)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(318, minf(305, sorted.size() * 61.0))
	scroll.add_child(list)
	stack.add_child(scroll)
	if c.home.squads.size() < int(c.book.most_squads):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		for kind: String in c.home.units:
			var hire := UiKit.button("+ %d" % int(c.book.squad_gold), func() -> void: squad_hired.emit(kind))
			hire.icon = _portrait(kind, color)
			hire.expand_icon = true
			hire.add_theme_constant_override("icon_max_width", 40)
			hire.custom_minimum_size = Vector2(98, 50)
			hire.tooltip_text = "A new squad of %s" % str(c.data.units[kind].name).to_lower()
			hire.disabled = int(c.home.gold) < int(c.book.squad_gold)
			row.add_child(hire)
		stack.add_child(UiKit.label("A new squad, for gold:", 17))
		stack.add_child(row)
	_panel.add_child(stack)
	_panel.visible = true


func drop_tool() -> void:
	for kind: String in _tools:
		_tools[kind].set_pressed_no_signal(false)


# ---------------------------------------------------------------- one building

func show_panel(c: CoreCampaign, tile: int) -> void:
	_roster_open = false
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
	var ups := c.upgrades_at(tile)
	if ups.is_empty():  # nothing to buy: say what it is. Otherwise the pictures do the talking
		var about := UiKit.label(str(spec.blurb), 19)
		about.autowrap_mode = TextServer.AUTOWRAP_WORD
		stack.add_child(about)
	if str(c.at(tile).get("by", "")) != "":
		stack.add_child(UiKit.label("Built by %s" % c.at(tile).by, 19, Palette.player(int(c.at(tile).get("color", 0))).darkened(0.25)))
	var why := c.why_not_upgrade(tile) if c.main_of(kind) != "" else ""
	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 6)
	for up: Dictionary in ups:
		var price := [["chest", int(up.gold)]]
		if int(up.hearts) > 0:
			price.append(["star_heart", int(up.hearts)])
		var can: bool = why == "" and int(c.home.gold) >= int(up.gold) and int(c.home.hearts) >= int(up.hearts)
		cards.add_child(UiKit.upgrade_card(str(up.kind), price, can, _portrait, func() -> void: upgrade.emit(tile, str(up.kind))))
	if not ups.is_empty():
		stack.add_child(cards)
	if not ups.is_empty() and (why != "" or c.main_of(kind) == "keep"):
		var more := UiKit.label("Raiders will come for it, so get ready." if why == "" else why.left(1).to_upper() + why.substr(1) + ".", 18)
		more.autowrap_mode = TextServer.AUTOWRAP_WORD
		stack.add_child(more)
	for later: String in c.locked_at(tile):
		var row_later := HBoxContainer.new()
		row_later.modulate.a = 0.75
		row_later.add_child(UiKit.big_picture(_portrait(later), 52))
		var how := UiKit.label("%s:\n%s" % [c.data.buildings[later].name, c.how_to_learn(later)], 17)
		row_later.add_child(how)
		stack.add_child(row_later)
	if kind == "dragon_nest" and not c.home.dragon.is_empty():
		stack.add_child(UiKit.label("%s lives here" % c.home.dragon.name, 21))
		stack.add_child(UiKit.button("Who rides %s?" % c.home.dragon.name, func() -> void: ask_rider(c), true))
		stack.add_child(UiKit.button("Change the name", func() -> void: ask_name(c)))
	if kind == "fox_den":
		if int(c.home.picks) > 0:
			stack.add_child(UiKit.button("Unlock an animal!", func() -> void: ask_unlock(c), true))
		if not c.home.animals.is_empty():
			stack.add_child(UiKit.button("Turn into animals", func() -> void: ask_animals(c), true))
	if kind == "siege_workshop":
		stack.add_child(UiKit.button("Pick catapult crews", func() -> void: ask_crews(c), true))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var shift := UiKit.button("Move\n%d gold" % int(c.book.move_gold), func() -> void: move.emit(tile))
	shift.disabled = int(c.home.gold) < int(c.book.move_gold)
	var both: Array[Button] = [shift]
	if c.main_of(kind) != "keep":
		var back := c.worth_at(tile)
		both.append(UiKit.button("Take down\n+%s" % _price(back.gold, back.hearts).replace(" and ", ", "), func() -> void: take_down.emit(tile)))
	for b in both:
		b.add_theme_font_size_override("font_size", 17)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	stack.add_child(row)
	_panel.add_child(stack)
	_panel.visible = true


func close_panel() -> void:
	_roster_open = false
	_panel.visible = false


# ---------------------------------------------------------------- cards in the middle

func _open_card(title: String, about := "") -> VBoxContainer:
	_voting = {}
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
	if _party == null:
		var alone := Party.new()  # nobody else here, but the choices are the same
		alone.campaign = c
		alone.members[0] = {"id": 0, "name": Menu.player_name(), "trips": int(c.home.trips), "quest": c.home.quest, "met": c.home.met, "vote": ""}
		alone._make_choices()
		_open_horn(alone.choices, "The island is a surprise.")
		alone.free()
		return
	_voting_shown = ""
	_open_horn(_party.choices, "Your friends get a call and can come along. If you pick different trips, the most votes wins.")


func _open_horn(choices: Array, about: String) -> void:
	var stack := _open_card("Where to?", about)
	var row := _row(stack)
	_voting = {}
	for choice: Dictionary in choices:
		var one := _stack()
		one.add_child(UiKit.picture_card(_portrait(str(choice.icon), 0), str(choice.title), str(choice.about), func() -> void:
			close_card()
			horn.emit(str(choice.id))))
		var votes := UiKit.label("", 18)
		votes.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		votes.autowrap_mode = TextServer.AUTOWRAP_WORD
		votes.visible = _party != null
		one.add_child(votes)
		_voting[str(choice.id)] = votes
		row.add_child(one)
	if _party != null and not _party.me().get("vote", "") in ["", Party.STAY]:
		_choice(stack, "Wait, I'm still building", func() -> void:
			close_card()
			horn.emit(""))
	_choice(stack, "Not yet" if _party == null or _party.me().get("vote", "") in ["", Party.STAY] else "Close", close_card)
	_show_votes()


func _show_votes() -> void:
	if _party == null or not _card.visible or _voting.is_empty():
		return
	if _voting.keys() != _party.choices.map(func(c: Dictionary) -> String: return str(c.id)):
		_ask_horn()  # something new to vote for, such as a friend's hall
		return
	for id: String in _voting:
		if is_instance_valid(_voting[id]):
			_voting[id].text = ", ".join(_party.members.values().filter(func(m: Dictionary) -> bool: return m.vote == id).map(func(m: Dictionary) -> String: return str(m.name)))


func _ask_dare() -> void:
	var stack := _open_card("Call raiders?", "They attack your island right away. Beat them for %d gold. If they win, nothing is lost. What you build in the fight stays." % int(_campaign.book.gold.dare))
	_choice(stack, "Ask everyone to join the fight" if _party != null and _party.members.size() > 1 else "Bring them on!", func() -> void:
		close_card()
		dare.emit(), true)
	_choice(stack, "Not now", close_card)


func ask_defend(c: CoreCampaign, together: bool) -> void:
	var next := c.next_level(str(c.home.buildings[0].kind))
	_voting = {}
	var stack := _open_card("Raiders will come!", "Building the %s takes %s, and it draws raiders to your island. Defend your hall to finish it. You only pay if you win." % [
		str(c.data.buildings[next.kind].name).to_lower(), _price(next.gold, next.hearts)])
	_choice(stack, "Ask everyone to help defend it" if together else "Bring them on!", func() -> void:
		close_card()
		defend.emit(), true)
	_choice(stack, "Not yet", close_card)


# ---------------------------------------------------------------- playing together

func show_party(p: Party) -> void:
	_party = p
	if p.members.size() > 1:
		show_found([], {})  # already linked: nobody left to link up with
	var mine := str(p.me().get("vote", ""))
	_blow.text = ("Sound the horn" if _army.vertical else "Sound\nthe horn") if mine in ["", Party.STAY] else "Ready!"
	if p.phase == "battle":
		_blow.text = "They're\nsailing"
	_blow.disabled = p.phase == "battle"
	_show_friends(p)
	_show_votes()


func show_alone(alone: bool) -> void:
	if alone:
		_party = null
		_empty(_friends)
		_friends_shown = ""
		_blow.text = "Sound the horn" if _army.vertical else "Sound\nthe horn"
		_blow.disabled = false
		show_found([], {})
	_invite.visible = alone and not Meetpoint.among_friends()
	_allies.visible = not _invite.visible


## Friends are playing without us: a big popup once, and a button that stays.
func show_found(rooms: Array, not_now: Dictionary) -> void:
	var now := str(rooms)
	if now == _found_shown:
		return
	_found_shown = now
	_empty(_found)
	for r: Dictionary in rooms.slice(0, 3):
		var code := str(r.code)
		var who := str(r.who)
		var b := UiKit.button("%s: %s" % [who, "help them!" if r.help else ("jump in" if r.battle else "link up")], func() -> void:
			close_card()
			join_found.emit(code, r.battle))
		for state: String in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(state, UiKit._box(Palette.GOLD, 12, 18, 10))
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_found.add_child(b)
		var key := code + (" help" if r.help else "")  # saying no to an alliance is not saying no to a cry for help
		if r.ask and not not_now.has(key) and not _card.visible:
			not_now[key] = true
			friend_found.emit()
			var many := "," in who
			var whose := "%s %s" % [who, "are" if many else "is"]
			var stack := _open_card(("%s calling for help!" if r.help else "%s in sight!") % whose, "Raiders are attacking the hall! Sail over and fight beside them." if r.help
				else ("They're in a battle right now. You can jump in!" if r.battle else "Link your islands and form an alliance. Everyone keeps their own island, and you sail into battle together."))
			var picture := UiKit.big_picture(_portrait("pic_friends", 0), 130)
			picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			stack.add_child(picture)
			_choice(stack, "I'm coming!" if r.help else ("Jump in!" if r.battle else "Link our islands!"), func() -> void:
				close_card()
				join_found.emit(code, r.battle), true)
			_choice(stack, "Not now", close_card)


## Who is here, and whose horn has sounded. The host can kick.
func _show_friends(p: Party) -> void:
	var now := str([p.code, _party_open, _kicking, p.choices.map(func(c: Dictionary) -> String: return str(c.title)), p.members.values().map(func(m: Dictionary) -> Array: return [m.id, m.name, m.color, m.vote, m.get("in", false)])])
	if now == _friends_shown:
		return
	_friends_shown = now
	_empty(_friends)
	var others := false
	if not Meetpoint.among_friends():  # at home, islands find each other without it
		_friends.add_child(UiKit.label("Code for friends: " + p.code, 18))
	for m: Dictionary in p.members.values():
		var id := int(m.id)
		var row := HBoxContainer.new()
		var tag := UiKit.label(str(m.name), 20, Palette.on_player(int(m.color)))
		tag.add_theme_stylebox_override("normal", UiKit._box(Palette.player(int(m.color)), 8, 10, 2))
		row.add_child(tag)
		var state := UiKit.label("in battle" if m.get("in", false) else ("staying home" if m.vote == Party.STAY else (p.title_of(m.vote) if m.vote != "" else ("you" if id == p.my_id and p.members.size() == 1 else "building"))), 18, Palette.INK)
		state.add_theme_stylebox_override("normal", UiKit._box(Palette.GOLD if not m.vote in ["", Party.STAY] else Color(Palette.PAPER, 0.8), 8, 8, 3))
		row.add_child(state)
		if p.hosting and id != p.my_id:
			others = true
			if _party_open:
				row.add_child(_small("Kick", func() -> void:
					_kicking = -1 if _kicking == id else id
					_show_friends(p)))
		_friends.add_child(row)
		if _kicking == id:
			var sure := HBoxContainer.new()
			sure.add_child(_small("Kick for %d minutes" % int(p.campaign.data.rules.kick_minutes), func() -> void:
				_kicking = -1
				kick.emit(id)))
			sure.add_child(_small("No", func() -> void:
				_kicking = -1
				_show_friends(p)))
			_friends.add_child(sure)
	_party_button.visible = others


static func _small(text: String, pressed: Callable) -> Button:
	var b := UiKit.button(text, pressed)
	b.add_theme_font_size_override("font_size", 16)
	b.custom_minimum_size = Vector2(44, 34)
	return b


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


## The egg has hatched: what is it called?
func ask_name(c: CoreCampaign, fresh := false) -> void:
	var stack := _open_card("It hatched!" if fresh else "A new name", "Your very own dragon. What is it called?" if fresh else "")
	stack.add_child(UiKit.big_picture(_portrait("dragon", maxi(0, Menu.saved_color())), 190))
	var line := LineEdit.new()
	line.text = str(c.home.dragon.name)
	line.max_length = 14
	line.alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.custom_minimum_size.y = 50
	stack.add_child(line)
	_choice(stack, "Another idea", func() -> void: line.text = str(c.book.dragon_names.pick_random()))
	var done := func() -> void:
		close_card()
		dragon_named.emit(line.text)
	line.text_submitted.connect(func(_text: String) -> void: done.call())
	_choice(stack, "That's the one!", done, true)


## What is she called? Shown when you win her, and any time from the list of squads.
func ask_ship(c: CoreCampaign, fresh := false) -> void:
	var stack := _open_card(["", "Your own ship!", "A bigger ship!", "Your own warship!"][c.ship_size()] if fresh else "A new name", "She carries %s squads." % ["", "", "", "three", "four", "five"][c.boat_size()] + " Sail round an island, tap a beach, and she fights beside you there. What is she called?" if fresh else "")
	stack.add_child(UiKit.big_picture(_portrait(CoreShip.kind_of(c.ship_size()), maxi(0, Menu.saved_color())), 190))
	var line := LineEdit.new()
	line.text = str(c.home.ship.name)
	line.max_length = 16
	line.alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.custom_minimum_size.y = 50
	stack.add_child(line)
	_choice(stack, "Another idea", func() -> void: line.text = str(c.book.ship_names.pick_random()))
	var done := func() -> void:
		close_card()
		ship_named.emit(line.text)
	line.text_submitted.connect(func(_text: String) -> void: done.call())
	_choice(stack, "That's the one!", done, true)


## A kraken of your own has followed you home.
func ask_kraken(c: CoreCampaign, fresh := false) -> void:
	var stack := _open_card("Your own kraken!" if fresh else "A new name", "It comes along to every battle and pulls raider boats under, all by itself. What is it called?" if fresh else "")
	stack.add_child(UiKit.big_picture(_portrait("tame_kraken", maxi(0, Menu.saved_color())), 190))
	var line := LineEdit.new()
	line.text = str(c.home.kraken.name)
	line.max_length = 14
	line.alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.custom_minimum_size.y = 50
	stack.add_child(line)
	_choice(stack, "Another idea", func() -> void: line.text = str(c.book.kraken_names.pick_random()))
	var done := func() -> void:
		close_card()
		kraken_named.emit(line.text)
	line.text_submitted.connect(func(_text: String) -> void: done.call())
	_choice(stack, "That's the one!", done, true)


## The fox gives you one animal each time you help her.
func ask_unlock(c: CoreCampaign) -> void:
	var stack := _open_card("The fox gives you her magic!", "Pick one animal. Meet the fox again to unlock another.")
	var row := _row(stack)
	for kind: String in c.book.animals:
		if kind in c.home.animals:
			continue
		var spec: Dictionary = c.data.units[kind]
		row.add_child(UiKit.picture_card(_portrait(kind, maxi(0, Menu.saved_color())), "Dogs or cats" if kind == "dog" else str(spec.name), str(spec.blurb), func() -> void:
			close_card()
			animal_unlocked.emit(kind), 196))



## First tap a squad, then tap what it should be. It changes right there on your island, and sails and fights like that too.
func ask_animals(c: CoreCampaign) -> void:
	var stack := _open_card("Turn into animals!", "Tap a squad.")
	var row := _row(stack)
	for s: Dictionary in c.boat_squads() + c.home.squads.filter(func(s: Dictionary) -> bool: return not s.aboard):
		if s.kind == "my_giant" or c.rider() == int(s.sid):
			continue
		if row.get_child_count() == 5:
			row = _row(stack)
		var kind := _looks_like(c, s)
		row.add_child(UiKit.picture_card(_portrait(PlusModels.dressed(kind, int(s.level)), maxi(0, Menu.saved_color())), str(s.name), "On the boat" if s.aboard else "Staying home", func() -> void: _ask_animal(c, int(s.sid)), 196))
	_choice(stack, "Done", close_card, true)


func _ask_animal(c: CoreCampaign, sid: int) -> void:
	var s := c.squad(sid)
	var stack := _open_card("What should %s's squad be?" % s.name, "")
	var row := _row(stack)
	var plain := "catapult" if c.is_crew(s) else "my_ram" if c.is_ram(s) else str(s.kind)
	var now := str(s.animal) if c.is_wild(s) else ""
	for kind: String in [""] + c.animal_choices():
		if row.get_child_count() == 4:
			row = _row(stack)
		var shown := kind if kind != "" else plain
		var b := UiKit.picture_card(_portrait(shown, maxi(0, Menu.saved_color())), str(c.data.units[shown].name), "", func() -> void:
			close_card()
			animal_picked.emit(sid, kind), 210)
		if kind == now:
			UiKit.gold_edge(b)
		row.add_child(b)


## A giant has come to live here. What is he called?
func ask_giant(c: CoreCampaign, fresh := false) -> void:
	var stack := _open_card("Your own giant!" if fresh else "A new name", "He is one of a kind, and he takes one squad's place on the boat. What is he called?" if fresh else "")
	stack.add_child(UiKit.big_picture(_portrait("my_giant", maxi(0, Menu.saved_color())), 190))
	var line := LineEdit.new()
	line.text = str(c.my_giant().name)
	line.max_length = 14
	line.alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.custom_minimum_size.y = 50
	stack.add_child(line)
	_choice(stack, "Another idea", func() -> void: line.text = str(c.book.giant_names.pick_random()))
	var done := func() -> void:
		close_card()
		giant_named.emit(line.text)
	line.text_submitted.connect(func(_text: String) -> void: done.call())
	_choice(stack, "That's the one!", done, true)


## Arthur has retired, and somebody has to rule the Britons.
func ask_crown(c: CoreCampaign) -> void:
	var stack := _open_card("King Arthur retires!", "He has his Grail, and he is off to look at it by the sea. He hands you his crown. From now on you rule the Britons!")
	var row := _row(stack)
	for what: String in ["king", "queen"]:
		row.add_child(UiKit.picture_card(_portrait("crown"), "%s %s" % [what.capitalize(), Menu.player_name()], "of the Britons", func() -> void:
			close_card()
			crowned.emit(what)))


## Tap a squad and it brings a battering ram, on every trip until you tap again.
func ask_rams(c: CoreCampaign) -> void:
	var stack := _open_card("Battering rams", "Tap a squad to give it rams, and tap again to change back.")
	var row := _row(stack)
	for s: Dictionary in c.boat_squads() + c.home.squads.filter(func(s: Dictionary) -> bool: return not s.aboard):
		if s.kind == "my_giant" or c.rider() == int(s.sid):
			continue
		if row.get_child_count() == 5:
			row = _row(stack)
		var on := c.is_ram(s)
		var card := UiKit.picture_card(_portrait(PlusModels.dressed(_looks_like(c, s), int(s.level)), maxi(0, Menu.saved_color())), str(s.name), "On the boat" if s.aboard else "Staying home", func() -> void:
			ram_picked.emit(int(s.sid), not on)
			ask_rams(c), 196)
		if on:
			UiKit.gold_edge(card)
		row.add_child(card)
	_choice(stack, "Done", close_card, true)


## Whoever rides stays a dragon for the whole trip, and every trip after, until someone else is picked.
func ask_rider(c: CoreCampaign) -> void:
	var stack := _open_card("Who rides %s?" % c.home.dragon.name, "That squad turns into your dragon for the whole trip.")
	var row := _row(stack)
	for s: Dictionary in c.home.squads:
		if int(s.rest) > 0 or s.kind == "my_giant":
			continue
		row.add_child(UiKit.picture_card(_portrait(str(s.kind), maxi(0, Menu.saved_color())), str(s.name), ("Riding now. " if c.rider() == int(s.sid) else "") + "%s, level %d" % [c.data.units[s.kind].name, int(s.level)], func() -> void:
			close_card()
			rider_picked.emit(int(s.sid)), 196))
		if row.get_child_count() == 4:
			row = _row(stack)
	_choice(stack, "Nobody for now", func() -> void:
		close_card()
		rider_picked.emit(0))


## Any squad can bring catapults instead. Tap one to change it, and tap again to change it back.
func ask_crews(c: CoreCampaign) -> void:
	var stack := _open_card("Catapult crews", "Tap a squad to give them catapults. They keep them on every trip, until you tap again.")
	var row := _row(stack)
	for s: Dictionary in c.home.squads:
		if c.rider() == int(s.sid) or s.kind == "my_giant":
			continue
		if row.get_child_count() == 4:
			row = _row(stack)
		var on := c.is_crew(s)
		row.add_child(UiKit.picture_card(_portrait(PlusModels.dressed(_looks_like(c, s), int(s.level)), maxi(0, Menu.saved_color())), str(s.name), "Catapults!" if on else "%s, level %d" % [c.data.units[s.kind].name, int(s.level)], func() -> void:
			crew_picked.emit(int(s.sid), not on)
			ask_crews(c), 196))
	_choice(stack, "Done", close_card, true)


func _show_treasures() -> void:
	var c := _campaign
	var stack := _open_card("Treasures")
	var known: Array[String] = []
	for kind: String in c.home.units:
		known.append(str(c.data.units[kind].name))
	var lines: Array[String] = ["You can lead: " + ", ".join(known), ""]
	var far := int(c.home.quest.dragon)
	if far > 0:
		lines.append("Dragon quest: " + ", ".join(["sky bows", "dragon-scale cloaks", "a dragon egg"].slice(0, far)))
		lines.append("")
	if not c.home.animals.is_empty():
		lines.append("Fairy fox: " + ", ".join(c.home.animals.map(func(a: String) -> String: return "dogs and cats" if a == "dog" else str(c.data.units[a].name).to_lower())))
		lines.append("")
	if not c.my_giant().is_empty():
		lines.append("Giant quest: heavy boots, and %s the giant" % c.my_giant().name)
		lines.append("")
	if not c.home.kraken.is_empty():
		lines.append("Kraken quest: %s, who sinks raider boats in every battle" % c.home.kraken.name)
		lines.append("")
	if int(c.home.quest.grail) > 0:
		lines.append("Grail quest: " + ", ".join(["Arthur's banner", "the king's shield", "his crown and battering rams"].slice(0, int(c.home.quest.grail))))
		lines.append("")
	if c.quest_done("mage"):
		lines.append("Mage college: mages, mage towers and crystal towers")
		lines.append("")
	if c.quest_done("sheep"):
		lines.append("Sheep meadows: a farm that sends out exploding sheep")
		lines.append("")
	if c.quest_done("keep"):
		lines.append("Old keep: a License to Crenellate, and the Crenellator himself")
		lines.append("")
	if c.quest_done("farm"):
		lines.append("Farm quest: you can build a farm up to level %d" % int(c.home.farm_size))
		lines.append("")
	if c.has_ship():
		lines.append("Ship quest: the %s, with room for %d squads" % [c.home.ship.name, c.boat_size()])
		lines.append("")
	if c.knows_siege():
		lines.append("Siege quest: the engineer, trebuchets and catapults")
		lines.append("")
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
	_quiet_sea.visible = _found.get_child_count() == 0 and (_party == null or _party.members.size() < 2)
	if Time.get_ticks_msec() / 1000.0 >= _hint_until:
		_hint.text = _standing_hint
	_hint_box.visible = _hint.text != "" and not _card.visible
