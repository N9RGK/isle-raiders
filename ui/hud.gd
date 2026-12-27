class_name Hud
extends CanvasLayer
## Everything drawn flat on top of a match.

signal squad_picked(squad_id: int)
signal tool_picked(kind: String)  # a building, "sheep", or "" to stop
signal next_wave
signal vote(wish: String)
signal recruit
signal reinforce(squad_id: int)
signal upgrade(tile: int, kind: String)
signal gear(item: String)
signal panel_closed
signal repair(tile: int)
signal sell(tile: int)
signal claim(tile: int)
signal leave
signal sail_home
signal card(id: String)
signal auto_foom(squad: int, on: bool)
signal stomp(squad: int)
signal shift(squad: int, into: String)
signal color(index: int)
signal pause
signal kick(id: int)

var _root := Control.new()
var _wave := UiKit.label("", 28)
var _sub := UiKit.label("", 19)
var _go: Button
var _recruit: Button
var _reinforce: Button
var _reinforce_id := -1
var _rescues := VBoxContainer.new()
var _rescue_shown := ""
var _end_more: Button
var _sail: Button
var _end_votes := UiKit.label("", 20)
var _people := VBoxContainer.new()
var _people_shown := ""
var _picking := false  # choosing a new color right now
var _kicking := -1  # the friend whose name the host tapped
var _pause: Button
var _paused := PanelContainer.new()
var _paused_text := UiKit.label("", 22)
var _deal := PanelContainer.new()  # three upgrade cards
var _deal_row := HBoxContainer.new()
var _deal_open: Button
var _deal_shown := []
var _deal_later := false
var _deal_phase := ""
var _party_button: Button  # the host's way to send somebody out, well away from everything else
var _party_open := false
var _party := PanelContainer.new()
var _had := -1  # supplies shown last time
var _room := UiKit.label("", 20)
var _squads := HBoxContainer.new()
var _squads_now: Array = []
var _my_animals: Array = []  # what my squads can turn into
var _shape_row: PanelContainer  # the pictures above a squad, while it chooses
var _tools := {}
var _supplies := UiKit.label("0", 30)
var _hint := UiKit.label("", 21)
var _hint_box := PanelContainer.new()
var _banner := UiKit.label("", 64, Color.WHITE)
var _end := PanelContainer.new()
var _end_title := UiKit.label("", 44)
var _end_text := UiKit.label("", 22)
var _end_prizes := HBoxContainer.new()
var _end_again: Button
var again_words := "Sail to a new island"
var _end_home: Button
var _end_leave: Button
var _my_id := 0
var _my_color := 0
var _hosting := false
var _cards := {}
var _autos := {}  # dragons: do they FOOM by themselves?
var _hint_until := 0.0
var _standing_hint := ""
var _portraits := {}
var panel := BuildingPanel.new()
var _tip := UiKit.label("", 19, Palette.PAPER)
var _relic := UiKit.label("Star Heart ready!", 20, Palette.INK)


func setup(my_id: int, hosting: bool) -> void:
	_my_id = my_id
	_hosting = hosting
	_end.visible = false


func _ready() -> void:
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UiKit.theme()
	add_child(_root)
	_make_top()
	_make_bottom()
	_make_banner()
	_make_paused()
	_make_deal()
	_make_end()


func _corner(anchor: Control.LayoutPreset, child: Control) -> void:
	var m := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 14)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(child)
	_root.add_child(m)
	m.set_anchors_and_offsets_preset(anchor, Control.PRESET_MODE_MINSIZE)
	m.grow_horizontal = [Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BEGIN][int(m.anchor_left * 2)]
	m.grow_vertical = Control.GROW_DIRECTION_END if m.anchor_top == 0.0 else Control.GROW_DIRECTION_BEGIN


## Keeps something centered whatever its size turns out to be.
func _center(child: Control, preset: Control.LayoutPreset, top: float, bottom: float) -> void:
	var c := CenterContainer.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(child)
	_root.add_child(c)
	c.set_anchors_and_offsets_preset(preset)
	c.offset_top = top
	c.offset_bottom = bottom


func _make_top() -> void:
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	var out := UiKit.sure_button("Leave", "Really leave?", func() -> void: leave.emit())
	out.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	top.add_child(out)
	_pause = UiKit.button("Pause", func() -> void: pause.emit())
	_pause.tooltip_text = "Stops the game for everyone. Anyone can start it again."
	top.add_child(_pause)
	_party_button = UiKit.button("Party", func() -> void:
		_party_open = not _party_open
		_kicking = -1
		_people_shown = ""
		_show_people(_players))
	_party_button.tooltip_text = "Who is playing. The host can send someone out."
	_party_button.visible = false
	top.add_child(_party_button)
	left.add_child(top)
	_party.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_party.visible = false
	left.add_child(_party)
	_room.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_sail = UiKit.button("New island", func() -> void: vote.emit("sail"))
	_sail.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_sail.tooltip_text = "Vote to leave this island and start a fresh one."
	_sail.visible = false
	left.add_child(_sail)
	left.add_child(_room)
	left.add_child(_people)
	_relic.add_theme_stylebox_override("normal", UiKit._box(Palette.GOLD, 8, 10, 2))
	_relic.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_relic.mouse_filter = Control.MOUSE_FILTER_STOP
	_relic.tooltip_text = "Pays for one legendary upgrade.\nTap a level 6 tower to use it."
	_relic.visible = false
	left.add_child(_relic)
	left.add_child(_rescues)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_people.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_corner(Control.PRESET_TOP_LEFT, left)
	var panel := PanelContainer.new()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", -4)
	words.add_child(_wave)
	words.add_child(_sub)
	row.add_child(words)
	_go = UiKit.button("Start", func() -> void: next_wave.emit(), true)
	row.add_child(_go)
	panel.add_child(row)
	_corner(Control.PRESET_CENTER_TOP, panel)


signal ship_tapped
var _ship_card: Button
var _ship_shown := ""
var landing_her := false

## My ship's card, once my squads are ashore: her picture, and what a tap does.
func _show_ship(me: Dictionary, over: bool) -> void:
	var state := str(me.get("ship", ""))
	_ship_card.visible = state in ["landed", "sailing", "landing"] and me.get("ashore", false) and not over and not me.get("perks", {}).get("ship", {}).is_empty()
	if not _ship_card.visible:
		return
	var kind := CoreShip.kind_of(int(me.perks.ship.get("size", 1)))
	if _ship_shown != kind + str(me.color):
		_ship_shown = kind + str(me.color)
		_ship_card.icon = _portrait(kind, int(me.color))
	_ship_card.text = {"landed": "Set sail", "landing": "Coming in", "sailing": "Pick a beach" if landing_her else "Land her"}[state]
	_ship_card.disabled = state == "landing"
	_ship_card.tooltip_text = "Your squads stay here. She shoots while she sails, sinks raider boats, and mends herself."


func _make_bottom() -> void:
	_squads.add_theme_constant_override("separation", 8)
	var army := HBoxContainer.new()
	army.add_theme_constant_override("separation", 8)
	army.add_child(_squads)
	_recruit = UiKit.button("New squad\n%d" % int(GameData.all().rules.recruit_cost), func() -> void: recruit.emit())
	_recruit.tooltip_text = "Hire another squad.\nYou can lead fewer squads when more people play."
	_recruit.custom_minimum_size = Vector2(98, 112)
	_recruit.add_theme_font_size_override("font_size", 20)
	army.add_child(_recruit)
	_ship_card = UiKit.button("", func() -> void: ship_tapped.emit())
	_ship_card.custom_minimum_size = Vector2(112, 112)
	_ship_card.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ship_card.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	_ship_card.expand_icon = true
	_ship_card.add_theme_font_size_override("font_size", 18)
	_ship_card.visible = false
	army.add_child(_ship_card)
	_reinforce = UiKit.button("Reinforce", func() -> void: reinforce.emit(_reinforce_id), true)
	_reinforce.custom_minimum_size = Vector2(112, 112)
	_reinforce.add_theme_font_size_override("font_size", 20)
	_reinforce.tooltip_text = "Fill this squad up again, one supply for each soldier."
	army.add_child(_reinforce)
	_corner(Control.PRESET_BOTTOM_LEFT, army)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	var purse := PanelContainer.new()
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", -8)
	_supplies.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(_supplies)
	stack.add_child(UiKit.label("supplies", 17))
	purse.add_child(stack)
	purse.tooltip_text = "Your own supplies. Everyone earns more after each wave,\nand every house still standing adds to it.\nBeating raiders pays right away, so you can repair in the fight."
	bar.add_child(purse)
	var data := GameData.all()
	for kind: String in data.buildings:
		if data.buildings[kind].get("buildable", false) or data.buildings[kind].family in ["garden", "horn"]:
			_add_tool(bar, kind, data.buildings[kind].name, int(data.buildings[kind].cost))
	_add_tool(bar, "sheep", "Sheep", int(data.rules.sheep_cost))
	_corner(Control.PRESET_BOTTOM_RIGHT, bar)
	_hint_box.add_child(_hint)
	_hint_box.visible = false
	_hint_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_center(_hint_box, Control.PRESET_BOTTOM_WIDE, -200, -138)
	_corner(Control.PRESET_CENTER_RIGHT, panel)
	var side: Control = panel.get_parent()
	side.grow_vertical = Control.GROW_DIRECTION_BOTH
	side.offset_top -= 46
	side.offset_bottom -= 46
	panel.upgrade_picked.connect(func(kind: String) -> void: upgrade.emit(panel.tile, kind))
	panel.gear_picked.connect(func(item: String) -> void: gear.emit(item))
	panel.repair_picked.connect(func() -> void: repair.emit(panel.tile))
	panel.sell_picked.connect(func() -> void: sell.emit(panel.tile))
	panel.claim_picked.connect(func() -> void: claim.emit(panel.tile))
	panel.closed.connect(func() -> void: panel_closed.emit())
	_tip.add_theme_stylebox_override("normal", UiKit._box(Palette.INK, 8, 12, 6))
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.visible = false
	_root.add_child(_tip)


func _add_tool(bar: Control, kind: String, title: String, cost: int) -> void:
	var b := UiKit.button("%s  %d" % [title.replace("Rock tower", "Tower").replace("Gatehouse", "Gate").replace("Garden gate", "Gate").replace("Compost heap", "Compost"), cost], func() -> void: pass)
	b.toggle_mode = true
	b.tooltip_text = "Sheep\nWalks to the enemy, then goes boom.\nTap it, then tap where to drop it." if kind == "sheep" else UiKit.building_tip(kind)
	b.icon = UiKit.portrait(self, kind)
	b.expand_icon = true
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(88, 112)
	b.add_theme_font_size_override("font_size", 20)
	b.add_theme_constant_override("icon_max_width", 76)
	b.toggled.connect(func(on: bool) -> void:
		if on:
			for other: String in _tools:
				if other != kind:
					_tools[other].button.set_pressed_no_signal(false)
			tool_picked.emit(kind)
		else:
			tool_picked.emit(""))
	bar.add_child(b)
	_tools[kind] = {"button": b, "cost": cost}


func _make_banner() -> void:
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_theme_color_override("font_outline_color", Palette.INK)
	_banner.add_theme_constant_override("outline_size", 14)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.modulate.a = 0.0
	_center(_banner, Control.PRESET_TOP_WIDE, 110, 200)


func _make_paused() -> void:
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 10)
	var title := UiKit.label("Paused", 44)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_paused_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(title)
	stack.add_child(_paused_text)
	stack.add_child(UiKit.button("Keep playing", func() -> void: pause.emit(), true))
	_paused.add_child(stack)
	_paused.visible = false
	_center(_paused, Control.PRESET_TOP_WIDE, 90, 290)


var _deal_title := UiKit.label("Pick one for the whole team!", 30)

func _make_deal() -> void:
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 8)
	_deal_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(_deal_title)
	_deal_row.add_theme_constant_override("separation", 12)
	stack.add_child(_deal_row)
	stack.add_child(UiKit.button("Later", func() -> void:
		_deal_later = true
		_deal.visible = false
		_deal_open.visible = true))
	_deal.add_child(stack)
	_deal.visible = false
	_center(_deal, Control.PRESET_FULL_RECT, 0, -60)
	_deal_open = UiKit.button("Pick an upgrade!", func() -> void:
		_deal_later = false
		_deal.visible = true
		_deal_open.visible = false)
	for state: String in ["normal", "hover", "pressed"]:
		_deal_open.add_theme_stylebox_override(state, UiKit._box(Palette.GOLD, 12, 18, 10))
	_deal_open.visible = false
	_center(_deal_open, Control.PRESET_TOP_WIDE, 92, 150)


## more: how many other hands are waiting behind this one.
func _show_deal(offer: Array, phase: String, more := 0) -> void:
	if offer != _deal_shown:
		_deal_shown = offer.duplicate()
		_deal_later = false
		for c in _deal_row.get_children():
			c.queue_free()
		for id: String in offer:
			var spec: Dictionary = GameData.all().training[id]
			_deal_row.add_child(UiKit.picture_card(_portrait(str(spec.icon), _my_color), str(spec.name), str(spec.blurb), func() -> void: card.emit(id), 224))
			if spec.get("rare", false):  # a golden edge: this one doesn't come by often
				UiKit.gold_edge(_deal_row.get_child(-1))
	var on := not offer.is_empty() and not phase in ["won", "lost"]
	if phase == "fight" and _deal_phase != "fight":  # out of the way when a fight starts. After that, whoever opens it keeps it open
		_deal_later = true
	elif _deal_phase == "fight" and phase == "lull":
		_deal_later = false
	_deal_phase = phase
	_deal_open.text = "Pick an upgrade!" if more == 0 else "Pick %d upgrades!" % (more + 1)
	_deal_title.text = "Pick one for the whole team!" if more == 0 else "Pick one for the whole team!  %d more after this" % more
	_deal.visible = on and not _deal_later and not _paused.visible
	_deal_open.visible = on and _deal_later


func _make_end() -> void:
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 12)
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(_end_title)
	stack.add_child(_end_text)
	_end_prizes.alignment = BoxContainer.ALIGNMENT_CENTER
	_end_prizes.add_theme_constant_override("separation", 22)
	stack.add_child(_end_prizes)
	_end_again = UiKit.button("Sail to a new island", func() -> void: vote.emit("sail"), true)
	_end_more = UiKit.button("Keep going", func() -> void: vote.emit("stay"), true)
	_end_votes.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(_end_votes)
	stack.add_child(_end_more)
	stack.add_child(_end_again)
	_end_home = UiKit.button("Sail home", func() -> void: sail_home.emit(), true)
	_end_home.visible = false
	stack.add_child(_end_home)
	_end_leave = UiKit.button("Leave", func() -> void: leave.emit())
	stack.add_child(_end_leave)
	_end.add_child(stack)
	_end.visible = false
	_center(_end, Control.PRESET_FULL_RECT, 0, 0)


func show_room(code: String) -> void:
	_room.text = "Game code " + code
	_room.add_theme_stylebox_override("normal", UiKit._box(Color(Palette.PAPER, 0.94), 8, 10, 2))


func show_meta(meta: Dictionary, selected: int) -> void:
	var phase := str(meta.phase)
	var wave := int(meta.wave)
	var last := int(meta.waves)
	var count := "%d of %d" % [wave, last] if last > 0 else str(wave)
	if phase != "won" and phase != "lost":
		_end.visible = false
	_go.visible = phase == "prep" or phase == "lull"
	match phase:
		"prep":
			_wave.text = "Get ready"
			_sub.text = "Build, place your squads, then start"
			_go.text = "Start"
		"lull":
			_wave.text = "Wave %s beaten" % count
			_sub.text = "Next boats in %d" % int(meta.next_in)
			_go.text = "Bring them on" + ("  +%d" % int(meta.early) if int(meta.early) > 0 else "")
		"fight":
			_wave.text = "Wave " + count
			_sub.text = _castle_task(meta) if not meta.get("grail", {}).is_empty() else "Take the raiders' fort!" if meta.buildings.any(func(b: Dictionary) -> bool: return b.kind == "raider_fort") else "Guard the sawmill" if meta.buildings.any(func(b: Dictionary) -> bool: return str(b.kind).begins_with("sawmill")) else "Guard the great ship" if meta.buildings.any(func(b: Dictionary) -> bool: return str(b.kind).begins_with("great_ship")) else "Hold our camp" if meta.buildings.any(func(b: Dictionary) -> bool: return b.kind == "war_camp") else {"caged": "Break the shipwright out!", "walking": "Bring him to the beach"}[meta.captive] if str(meta.get("captive", "")) in ["caged", "walking"] else "Protect the ship" if str(meta.get("captive", "")) == "safe" else "Protect the workshop" if meta.buildings.any(func(b: Dictionary) -> bool: return b.kind == "great_workshop") else "Guard the great crystal" if meta.buildings.any(func(b: Dictionary) -> bool: return str(b.kind).begins_with("great_crystal")) else "Guard the flock:  %d sheep" % int(meta.flock.count) if not meta.get("flock", {}).is_empty() else ["Scare the kraken on to the next pool", "Scare the kraken on to the next pool", "Scare the kraken on to the last pool", "Drive the kraken into the cage!"][int(meta.hunt.pool)] if not meta.get("hunt", {}).is_empty() and not meta.hunt.caged else "Guard the fields" if meta.buildings.any(func(b: Dictionary) -> bool: return str(b.kind).begins_with("field")) else "Hold the old keep" if meta.buildings.any(func(b: Dictionary) -> bool: return b.kind == "old_hall") else "Protect the eggs" if meta.buildings.any(func(b: Dictionary) -> bool: return GameData.all().buildings[b.kind].has("eggs")) else "Guard the great tree" if meta.buildings.any(func(b: Dictionary) -> bool: return b.kind == "great_tree") else "Guard the giant's door" if meta.buildings.any(func(b: Dictionary) -> bool: return b.kind == "giant_hill") else "Protect the houses"
		_:
			_wave.text = "Wave " + count
			_sub.text = ""
	_pause.visible = not phase in ["won", "lost"]
	_pause.text = "Play" if meta.paused else "Pause"
	_paused.visible = meta.paused and _pause.visible
	for p: Dictionary in meta.players:
		if int(p.id) == int(meta.paused_by):
			_paused_text.text = "%s paused the game. You can still build and give orders." % ("You" if int(p.id) == _my_id else str(p.name))
	_show_people(meta.players)
	var color := 0
	for p: Dictionary in meta.players:
		if int(p.id) == _my_id:
			color = int(p.color)
			_count_supplies(int(p.supplies))
			_my_color = color
			_show_deal(p.offer, phase, p.get("hands", []).size())
			_relic.visible = int(p.hearts) > 0
			var waiting: Array = p.get("reserve", [])  # my own squads still on the boat come ashore for nothing
			_recruit.text = "%s\ncome ashore" % waiting[0].name if not waiting.is_empty() else "New squad\n%d" % int(GameData.all().rules.recruit_cost)
			_recruit.disabled = waiting.is_empty() and int(p.supplies) < int(GameData.all().rules.recruit_cost)
			for kind: String in _tools:
				var tool: Dictionary = _tools[kind]
				tool.button.disabled = (int(p.supplies) < tool.cost or (kind == "foghorn" and int(p.get("horns", 1)) < 1)) and not tool.button.button_pressed
				if kind == "foghorn":
					tool.button.text = "Foghorn  %d" % tool.cost if int(p.get("horns", 1)) > 0 else "Next round"
	for p: Dictionary in meta.players:
		if int(p.id) == _my_id:
			_my_animals = p.get("perks", {}).get("animals", [])
	_show_squads(meta.squads, selected, color)
	var leading: int = meta.squads.filter(func(s: Dictionary) -> bool: return int(s.owner) == _my_id).size()
	_show_votes(meta)
	_show_reinforce(meta, selected)
	var at_sea: bool = meta.players.any(func(p: Dictionary) -> bool: return int(p.id) == _my_id and not p.get("ashore", true))
	for p: Dictionary in meta.players:
		if int(p.id) == _my_id:
			_show_ship(p, phase in ["won", "lost"])
	_recruit.visible = leading < int(meta.squad_cap) and not phase in ["won", "lost"] and not at_sea
	if at_sea and not phase in ["won", "lost"]:
		_sub.text = "Coming in to land" if meta.players.any(func(p: Dictionary) -> bool: return int(p.id) == _my_id and str(p.get("ship", "")) == "landing") else "Tap a golden beach to land"


## Names and scores. Yours has your portrait: tap it to change your color.
## Rebuilt only when something changed, or a tap could land just as its button is replaced.
var _players: Array = []

func _show_people(players: Array) -> void:
	_players = players
	var now := str([_picking, _party_open, _kicking, players.map(func(p: Dictionary) -> Array: return [p.id, p.name, p.color, p.score])])
	if now == _people_shown:
		return
	_people_shown = now
	_show_party(players)
	for c in _people.get_children():
		c.queue_free()
	var taken := {}
	for p: Dictionary in players:
		if int(p.id) != _my_id:
			taken[int(p.color)] = true
	for p: Dictionary in players:
		var tint := int(p.color)
		var text := "%s  %d" % [str(p.name), int(p.score)]
		var tag: Control
		if int(p.id) == _my_id:
			tag = HBoxContainer.new()
			tag.add_child(UiKit.portrait_button(_portrait("guard", tint), Palette.player(tint), func() -> void:
				_picking = not _picking
				_show_people(players)))
			var words := _name_tag(text, tint)
			words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			tag.add_child(words)
		else:
			tag = _name_tag(text, tint)
		tag.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_people.add_child(tag)
		if int(p.id) == _my_id and _picking:
			var card := PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			card.add_child(UiKit.swatches(tint, taken, func(i: int) -> void:
				_picking = false
				color.emit(i)
				_show_people(players)))
			_people.add_child(card)


## Only the host sees this, only with friends around, and only after opening it.
func _show_party(players: Array) -> void:
	var friends := players.filter(func(p: Dictionary) -> bool: return int(p.id) != _my_id)
	_party_button.visible = _hosting and not friends.is_empty()
	_party.visible = _party_button.visible and _party_open
	for c in _party.get_children():
		_party.remove_child(c)
		c.queue_free()
	if not _party.visible:
		return
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 6)
	for p: Dictionary in friends:
		var id := int(p.id)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row.add_child(_name_tag(str(p.name), int(p.color)))
		if _kicking == id:
			row.add_child(UiKit.label("Out for %d minutes?" % int(GameData.all().rules.kick_minutes), 18))
			row.add_child(UiKit.button("Yes, kick", func() -> void:
				_kicking = -1
				_party_open = false
				kick.emit(id)))
			row.add_child(UiKit.button("No", func() -> void:
				_kicking = -1
				_show_people(_players)))
		else:
			row.add_child(UiKit.button("Kick", func() -> void:
				_kicking = id
				_show_people(_players)))
		for b in row.get_children():
			if b is Button:
				b.add_theme_font_size_override("font_size", 17)
		stack.add_child(row)
	_party.add_child(stack)


func _name_tag(text: String, tint: int) -> Label:
	var l := UiKit.label(text, 20, Palette.on_player(tint))
	l.add_theme_stylebox_override("normal", UiKit._box(Palette.player(tint), 8, 10, 2))
	return l


## The number hops when you earn something.
func _count_supplies(now: int) -> void:
	_supplies.text = str(now)
	if _had >= 0 and now > _had:
		_supplies.pivot_offset = _supplies.size / 2.0
		_supplies.scale = Vector2(1.5, 1.5)
		create_tween().tween_property(_supplies, "scale", Vector2.ONE, 0.35)
	_had = now


func _show_votes(meta: Dictionary) -> void:
	var many: bool = meta.players.size() > 1
	var tally := func(wish: String, votes: int) -> String:
		var mine := ""
		for p: Dictionary in meta.players:
			if int(p.id) == _my_id and p.vote == wish:
				mine = "  (your vote)"
		return "   %d of %d%s" % [votes, int(meta.enough), mine] if many and (votes > 0 or mine != "") else ""
	_end_votes.text = "Everyone votes. %d votes decide." % int(meta.enough) if many else ""
	_end_votes.visible = many and meta.trip.is_empty()
	_end_more.text = "Keep going" + str(tally.call("stay", int(meta.stay)))
	_end_again.text = again_words + str(tally.call("sail", int(meta.sail)))
	_sail.visible = meta.endless and not _end.visible
	_sail.text = "New island" + str(tally.call("sail", int(meta.sail)))


## A button for the squad you picked, and one for each friend's fallen squad.
func _show_reinforce(meta: Dictionary, selected: int) -> void:
	var over: bool = str(meta.phase) in ["won", "lost"]
	var names := {}
	var purse := 0
	for p: Dictionary in meta.players:
		names[int(p.id)] = str(p.name)
		if int(p.id) == _my_id:
			purse = int(p.supplies)
	_reinforce.visible = false
	for s: Dictionary in meta.squads:
		if int(s.id) == selected and s.kind == "my_giant" and int(s.count) > 0 and float(s.get("hp", 1.0)) < 0.97:
			_reinforce_id = selected
			_reinforce.visible = true
			_reinforce.disabled = false
			_reinforce.text = "A snack\n(by a house)"
			return
	var fallen: Array = []
	for s: Dictionary in meta.squads:
		var missing := int(s.max) - int(s.count)
		var each := int(s.each)
		if int(s.id) == selected and missing > 0 and not over:
			_reinforce_id = selected
			_reinforce.visible = true
			_reinforce.disabled = purse < each
			_reinforce.text = "%s\n+%d for %d" % ["Bring back" if int(s.count) == 0 else "Reinforce", mini(missing, maxi(1, purse / each)), mini(missing, maxi(1, purse / each)) * each]
		if int(s.count) == 0 and int(s.owner) != _my_id and names.has(int(s.owner)) and not over:
			fallen.append([int(s.id), "Rescue %s's %s  %d" % [names[int(s.owner)], str(GameData.all().units[s.kind].name).to_lower(), int(s.max) * each], purse >= each])
	if str(fallen) == _rescue_shown:
		return
	_rescue_shown = str(fallen)
	for c in _rescues.get_children():
		c.queue_free()
	for f: Array in fallen:
		var id: int = f[0]
		var b := UiKit.button(f[1], func() -> void: reinforce.emit(id))
		b.disabled = not f[2]
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.add_theme_font_size_override("font_size", 18)
		_rescues.add_child(b)


func _show_squads(squads: Array, selected: int, color: int) -> void:
	var buttons := squads.any(func(s: Dictionary) -> bool: return int(s.owner) in [_my_id, -1] and (s.kind in ["dragon", "my_giant"] or str(s.get("animal", "")) != ""))
	var hints: Control = _hint_box.get_parent()  # above the buttons that sit on top of the cards
	hints.offset_top = -262.0 if buttons else -200.0
	hints.offset_bottom = -200.0 if buttons else -138.0
	var wanted := {}
	_squads_now = squads
	if _shape_row != null and is_instance_valid(_shape_row) and not squads.any(func(s: Dictionary) -> bool: return int(s.id) == int(_shape_row.get_meta("squad")) and int(s.count) > 0):
		close_shapes()
	for s: Dictionary in squads:
		var owner_id := int(s.owner)
		if owner_id != _my_id and owner_id != -1:
			continue
		var id := int(s.id)
		wanted[id] = true
		var tint := color if owner_id == _my_id else -1
		if _cards.has(id) and (_cards[id].get_meta("tint") != tint or _cards[id].get_meta("kind") != PlusModels.dressed(s.kind, int(s.level))):
			_cards[id].queue_free()
			_cards.erase(id)
		if not _cards.has(id):
			var made := UiKit.button("", func() -> void: squad_picked.emit(id))
			made.icon = _portrait(PlusModels.dressed(s.kind, int(s.level)), tint)
			made.expand_icon = true
			made.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
			made.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			made.custom_minimum_size = Vector2(98, 112)
			made.tooltip_text = "%s\n%s" % [GameData.all().units[s.kind].name, UiKit._wrap(GameData.all().units[s.kind].blurb)] \
				+ "\nStand them beside a house to refill the squad."
			made.add_theme_constant_override("icon_max_width", 72)
			made.add_theme_font_size_override("font_size", 20)
			made.set_meta("tint", tint)
			made.set_meta("kind", PlusModels.dressed(s.kind, int(s.level)))
			_squads.add_child(made)
			_cards[id] = made
			if str(s.get("animal", "")) != "" and not s.kind in ["dragon", "my_giant"]:
				var paw := UiKit.button("", func() -> void: _ask_shape(id), true)
				paw.name = "Paw"
				paw.position = Vector2(0, -68)
				paw.size = Vector2(98, 62)
				paw.custom_minimum_size = Vector2(98, 62)
				paw.expand_icon = true
				paw.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
				paw.add_theme_constant_override("icon_max_width", 58)
				paw.tooltip_text = "Turn into animals, and back again."
				made.add_child(paw)
			if s.kind == "my_giant":
				var foot := UiKit.button("Stomp!", func() -> void: stomp.emit(id), true)
				foot.name = "Stomp"
				foot.add_theme_font_size_override("font_size", 18)
				foot.position = Vector2(0, -60)
				foot.size = Vector2(98, 54)
				foot.custom_minimum_size = Vector2(98, 54)
				foot.tooltip_text = "Everyone around him falls over.\nHe also does it by himself when a crowd is near."
				made.add_child(foot)
			if s.kind == "dragon":  # a switch just above its card
				var switch := UiKit.button("", func() -> void: auto_foom.emit(id, not _autos.get(id, true)))
				switch.name = "Auto"
				switch.add_theme_font_size_override("font_size", 15)
				switch.add_theme_constant_override("line_spacing", -6)
				switch.position = Vector2(0, -60)
				switch.size = Vector2(98, 54)
				switch.custom_minimum_size = Vector2(98, 54)
				switch.tooltip_text = "On: your dragon FOOMs by itself.\nOff: the big FOOM waits until you say where."
				made.add_child(switch)
		var card: Button = _cards[id]
		if s.kind == "dragon":
			_autos[id] = s.get("auto", true)
			var switch: Button = card.get_node("Auto")
			switch.text = "Auto FOOM\nON" if _autos[id] else "Auto FOOM\nOFF"
			switch.modulate = Color.WHITE if _autos[id] else Color(0.8, 0.78, 0.82)
			var called := str(s.get("dragon", "")) if str(s.get("dragon", "")) != "" else "Dragon"
			card.text = called + ("\nFallen" if int(s.count) == 0 else ("\nFOOM in %d" % int(s.wait) if int(s.wait) > 0 else "\nFOOM ready"))
		else:
			card.text = "%s  %d%s" % [str(s.leader) if str(s.leader) != "" else str(GameData.all().units[s.kind].name), int(s.count), "\nLevel %d" % int(s.level) if int(s.level) > 1 else ""] if int(s.count) > 0 else "Fallen"
		if card.has_node("Paw"):
			var shapes := _shapes(s)
			card.get_node("Paw").icon = _portrait("fairy_fox" if shapes.size() > 1 else str(shapes[0]), tint)  # a picture of what they turn into, or the fox when there is a choice
			card.get_node("Paw").disabled = int(s.count) == 0
		if s.kind == "my_giant":
			card.text = "%s\n%s" % [s.leader if str(s.leader) != "" else "Giant", "Fallen" if int(s.count) == 0 else ("Level %d" % int(s.level) if int(s.level) > 1 else "Giant")]
			var foot: Button = card.get_node("Stomp")
			foot.disabled = int(s.wait) > 0 or int(s.count) == 0
			foot.text = "Stomp in %d" % int(s.wait) if int(s.wait) > 0 else "Stomp!"
		if s.get("netted", false):
			card.text = "In a net!\nSend help"
		var look := UiKit.color_card(Palette.player(tint), id == selected)
		for state: String in ["normal", "hover", "pressed"]:
			card.add_theme_stylebox_override(state, look)
	for id: int in _cards.keys():
		if not wanted.has(id):
			_cards[id].queue_free()
			_cards.erase(id)


## What King Arthur needs right now.
func _castle_task(meta: Dictionary) -> String:
	var g: Dictionary = meta.grail
	match int(g.part):
		1: return "Guard the king's ram"
		2: return "Walk with the ram to the gate" if int(g.gates) == 1 else "Walk with the rams to the gates" if int(g.gates) > 1 else "Beat the Gatekeeper!"
	match str(g.state):
		"loose": return "Pick up the Grail!"
		"carried": return "Bring the Grail to King Arthur"
		"given": return "The king has his Grail!"
		"found": return "Hold the castle!"
	return "Take the towers: %d to go" % int(g.towers) if int(g.towers) > 0 else "Walk with the ram to the keep"


## Everything a squad could be, other than what it is now.
func _shapes(s: Dictionary) -> Array:
	var own := str(s.base) if s.get("shifted", false) else str(s.kind)
	var out: Array = [own] + _my_animals
	if not str(s.animal) in out:
		out.append(str(s.animal))
	out.erase(str(s.kind))
	return out


## One tap on the button above a squad opens a row of pictures, the next picks one. With a single choice it happens at once.
func _ask_shape(id: int) -> void:
	var was := _shape_row != null and is_instance_valid(_shape_row) and int(_shape_row.get_meta("squad")) == id
	close_shapes()
	var s: Dictionary = {}
	for one: Dictionary in _squads_now:
		if int(one.id) == id:
			s = one
	if was or s.is_empty():
		return
	var shapes := _shapes(s)
	if shapes.size() == 1:
		shift.emit(id, str(shapes[0]))
		return
	_shape_row = PanelContainer.new()
	_shape_row.set_meta("squad", id)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	for kind: String in shapes:
		var b := UiKit.button("", func() -> void:
			close_shapes()
			shift.emit(id, kind))
		b.icon = _portrait(kind, int(_cards[id].get_meta("tint")))
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_constant_override("icon_max_width", 80)
		b.custom_minimum_size = Vector2(96, 96)
		b.tooltip_text = str(GameData.all().units[kind].name)
		row.add_child(b)
	_shape_row.add_child(row)
	_root.add_child(_shape_row)
	var at: Vector2 = _cards[id].global_position
	var room := _root.get_viewport_rect().size.x - _shape_row.get_combined_minimum_size().x - 10.0
	_shape_row.position = Vector2(clampf(at.x, 10.0, maxf(10.0, room)), at.y - 72.0 - _shape_row.get_combined_minimum_size().y)


func close_shapes() -> void:
	if _shape_row != null and is_instance_valid(_shape_row):
		_shape_row.queue_free()
	_shape_row = null


func _portrait(kind: String, tint: int) -> Texture2D:
	var key := kind + str(tint)
	if not _portraits.has(key):
		_portraits[key] = UiKit.portrait(self, kind, Palette.player(tint))
	return _portraits[key]


## A small label by the pointer, for things on the island. "" hides it.
func point_out(text: String, at: Vector2) -> void:
	_tip.visible = text != ""
	if _tip.visible:
		_tip.text = text
		_tip.reset_size()
		_tip.position = (at + Vector2(18, 14)).min(_root.size - _tip.size - Vector2(8, 8))


## On the giant's lawn there are garden helpers to build, and fewer of the usual things, so they all fit.
func show_garden(on: bool, horns := false) -> void:
	_tools["foghorn"].button.visible = horns
	for kind: String in _tools:
		if kind == "foghorn":
			continue
		var garden: bool = GameData.all().buildings.get(kind, {}).get("family", "") == "garden"
		_tools[kind].button.visible = garden or kind == "tower" if on else not garden
	for kind: String in _tools:  # seven of them, next to as many as five squads
		_tools[kind].button.custom_minimum_size.x = 70.0 if on else 88.0
		_tools[kind].button.add_theme_font_size_override("font_size", 16 if on else 20)
	var corner: Control = _tools["tower"].button.get_parent().get_parent()  # fewer buttons: pull the row back into its corner
	await get_tree().process_frame
	corner.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE)
	corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	corner.grow_vertical = Control.GROW_DIRECTION_BEGIN


## Things nobody here has learned to build yet stay out of the bar.
func show_known(locked: Array) -> void:
	for kind: String in _tools:
		if kind in locked:
			_tools[kind].button.visible = false


func drop_tool() -> void:
	for kind: String in _tools:
		_tools[kind].button.set_pressed_no_signal(false)


## A hint that stays until replaced. "" clears it.
func hint(text: String) -> void:
	_standing_hint = text


## A hint for a couple of seconds.
func toast(text: String, seconds := 2.4) -> void:
	_hint.text = text
	_hint_until = Time.get_ticks_msec() / 1000.0 + seconds


func banner(text: String) -> void:
	_banner.text = text
	var show := create_tween()
	show.tween_property(_banner, "modulate:a", 1.0, 0.25)
	show.tween_interval(1.4)
	show.tween_property(_banner, "modulate:a", 0.0, 0.7)


func finish(won: bool, wave: int, perfect: bool, players: Array) -> void:
	_end_title.text = ("Perfect defense!" if perfect else "The island is safe!") if won else "The last house fell"
	_end_text.text = (("Every boat turned back, and not one house lost." if perfect else "Every boat was turned back.") if won else "You held until wave %d." % wave)

	var ranked := players.duplicate()
	ranked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.score) > int(b.score))
	_end_text.text += "\n"
	for p: Dictionary in ranked:
		_end_text.text += "\n%s   %d" % [str(p.name), int(p.score)]
	_end_more.visible = won
	_end.visible = true


## The end of an expedition: what you bring home.
func finish_trip(won: bool, trip: Dictionary, said: Array[Dictionary]) -> void:
	_end_title.text = ("The last battle is won!" if trip.get("last", false) else "You won: %s!" % str(trip.title) if trip.kind == "quest" else "You saved %s!" % str(trip.title) if trip.kind != "attack" else "The hall stands!") if won \
		else ("The raiders took it" if trip.kind != "attack" else "The hall fell")
	_end_text.text = "You bring home:" if won else ("You still bring home a small prize:" if not said.is_empty() else "You can try it again any time.")
	for c in _end_prizes.get_children():
		c.queue_free()
	for prize: Dictionary in said:
		var one := VBoxContainer.new()
		one.add_child(UiKit.big_picture(_portrait(str(prize.icon), 0), 112))
		var words := UiKit.label(str(prize.text), 21)
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		words.autowrap_mode = TextServer.AUTOWRAP_WORD
		words.custom_minimum_size.x = 170
		one.add_child(words)
		_end_prizes.add_child(one)
	for b: Button in [_end_more, _end_again, _end_leave]:
		b.visible = false
	_end_votes.visible = false
	_end_home.visible = true
	_end.visible = true


func _process(_delta: float) -> void:
	var fresh := Time.get_ticks_msec() / 1000.0 < _hint_until
	if not fresh:
		_hint.text = _standing_hint
	_hint_box.visible = _hint.text != ""
