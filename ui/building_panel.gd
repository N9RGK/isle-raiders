class_name BuildingPanel
extends PanelContainer
## Opens when you tap a building: what it does, how good it is, and what you can buy there.

signal upgrade_picked(kind: String)
signal gear_picked(item: String)
signal repair_picked
signal sell_picked
signal claim_picked
signal closed

var tile := -1

var _title := UiKit.label("", 26)
var _pips := UiKit.label("", 19)
var _about := UiKit.label("", 19)
var _offers := GridContainer.new()
var _plain := VBoxContainer.new()
var _shown := ""
var _waiting := Callable()
var _portraits := {}
var _sure := false  # Sell asks once more


func _ready() -> void:
	visible = false
	custom_minimum_size.x = 318
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 6)
	add_child(stack)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", -4)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_child(_title)
	names.add_child(_pips)
	top.add_child(names)
	top.add_child(UiKit.button("Close", func() -> void: closed.emit()))
	stack.add_child(top)
	_about.autowrap_mode = TextServer.AUTOWRAP_WORD
	_about.custom_minimum_size.x = 290
	stack.add_child(_about)
	_offers.add_theme_constant_override("h_separation", 6)
	_offers.add_theme_constant_override("v_separation", 6)
	stack.add_child(_offers)
	_plain.add_theme_constant_override("separation", 6)
	stack.add_child(_plain)


## The tap is over: now it may change.
func _process(_delta: float) -> void:
	if _waiting.is_valid() and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		var later := _waiting
		_waiting = Callable()
		if visible:
			later.call()


func close() -> void:
	_waiting = Callable()
	tile = -1
	visible = false
	_shown = ""


## What this building can become right now. Legendary upgrades stay a secret until you hold a Star Heart:
## showing a locked one only makes kids feel they are missing something.
static func open_upgrades(kind: String, hearts: int, siege := false, locked: Array = []) -> Array:
	var all: Dictionary = GameData.all().buildings
	return all[kind].upgrades.filter(func(k: String) -> bool: return (hearts > 0 or not all[k].get("legendary", false)) and (siege or all[k].get("needs", "") != "siege") and not k in locked)


var locked: Array = []  # what nobody on this team has learned to build yet
var builder := ""  # the friend who built this, "" if it was me or someone gone

## building: its entry in meta.buildings. me: my entry in meta.players.
func show_for(building: Dictionary, me: Dictionary, squads: Array = [], siege := false) -> void:
	if tile != int(building.tile):
		_sure = false
	tile = int(building.tile)
	visible = true
	# Rebuild only when something changed, so a tap never lands on a button that is being replaced.
	var now := str([building.kind, building.bonus, me.get("supplies"), me.get("gear"), me.get("hearts"), building.repair, building.sell, building.owner, me.get("house"), _sure, builder, siege, locked, squads.map(func(s: Dictionary) -> Array: return [s.id, s.kind, s.count > 0])])
	if now == _shown:
		return
	if _shown != "" and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):  # a finger is on a button: swapping it now would lose the tap
		_waiting = show_for.bind(building, me, squads, siege)
		return
	_shown = now
	var spec: Dictionary = GameData.all().buildings[building.kind]
	var supplies := int(me.get("supplies", 0))
	var choices := open_upgrades(building.kind, int(me.get("hearts", 0)), siege, locked)
	_offers.columns = 3 if spec.family == "forge" else maxi(1, choices.size())
	_title.text = spec.name
	_pips.visible = int(spec.tiers) > 1
	if spec.get("legendary", false):
		_pips.text = "Legendary"
	elif spec.family == "tower":
		_pips.text = "Level %d" % int(spec.tier)  # no "of 4": that would give the secret away
	else:
		_pips.text = "Level %d of %d" % [int(spec.tier), int(spec.tiers)]
	var extra := ""
	if "high" in building.bonus:
		extra += " High ground: reaches farther."
	_about.text = spec.blurb + extra if choices.is_empty() and spec.family != "forge" else extra.strip_edges()  # the pictures say it better
	_about.visible = _about.text != ""
	_title.tooltip_text = UiKit._wrap(spec.blurb)
	_title.mouse_filter = Control.MOUSE_FILTER_PASS
	for box: Container in [_offers, _plain]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	for kind: String in choices:
		var up: Dictionary = GameData.all().buildings[kind]
		var price := [["", int(up.cost)]]
		if up.get("legendary", false):
			price.append(["star_heart", 1])
		_offers.add_child(UiKit.upgrade_card(kind, price, supplies >= int(up.cost), _picture, func() -> void: upgrade_picked.emit(kind)))
	if spec.family == "house" and not spec.get("home", false):
		if int(me.get("house", -1)) != tile:
			_small_offer("Put my flag here", "Just for fun", true, "Flies your flag on this house.", func() -> void: claim_picked.emit())
	var mend := int(building.repair)
	if mend > 0:
		_small_offer("Repair   %d supplies" % mend, "Good as new" if supplies >= mend else "Mends as much as you can pay for", supplies > 0,
			"Fixes damage right away. It costs twice as much in the middle of a fight.", func() -> void: repair_picked.emit(), "pic_heart")
	if spec.family == "forge":
		_show_gear(me, supplies)
	if spec.family != "house" and not spec.get("home", false):
		var back := int(building.sell)
		if _sure:
			_small_offer("Yes, sell it", "+%d supplies%s" % [back, " for " + builder if builder != "" else ""], true, "It will be gone.", func() -> void: sell_picked.emit())
		else:
			var same := building
			_small_offer("Sell", "+%d supplies%s" % [back, " for " + builder if builder != "" else ""], true, "Half of what it cost goes back to whoever built it, less if it is damaged.", func() -> void:
				_sure = true
				show_for(same, me, squads, siege))
	for kind: String in spec.upgrades:
		if kind in locked:
			_small_offer(str(GameData.all().buildings[kind].name), "Save the mage college to learn it" if GameData.all().buildings[kind].learn == "mage" else "Win trips to learn it", false, "", func() -> void: pass, kind)
	if spec.family != "forge" and not spec.get("home", false) and spec.upgrades.is_empty():
		_about.text += " Fully upgraded."


func _picture(kind: String) -> Texture2D:
	if not _portraits.has(kind):
		_portraits[kind] = UiKit.portrait(self, kind)
	return _portraits[kind]


func _show_gear(me: Dictionary, supplies: int) -> void:
	for item: String in GameData.all().gear:
		var g: Dictionary = GameData.all().gear[item]
		var level := int(me.get("gear", {}).get(item, 0))
		var most: bool = level >= g.costs.size()
		var price := "Best there is" if most else "%d supplies" % int(g.costs[level])
		_offers.add_child(_gear_card(g, level, price, not most and supplies >= int(g.costs[level]), func() -> void: gear_picked.emit(item)))


## A big picture, a word or two, a row of dots for how far it has come, and the price.
func _gear_card(g: Dictionary, level: int, price: String, can_buy: bool, pressed: Callable) -> Button:
	var b := UiKit.button("", pressed)
	b.disabled = not can_buy
	b.tooltip_text = "%s\n%s" % [g.name, UiKit._wrap(g.blurb)]
	b.custom_minimum_size = Vector2(118, 146)
	var stack := VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
	stack.add_theme_constant_override("separation", -3)
	if not _portraits.has(g.icon):
		_portraits[g.icon] = UiKit.portrait(self, str(g.icon))
	stack.add_child(UiKit.big_picture(_portraits[g.icon], 66))
	for words: Array in [[str(g.badge), 18], [price.replace(" supplies", ""), 22 if price.ends_with("supplies") else 15]]:
		var l := UiKit.label(words[0], words[1])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.add_child(l)
	var dots := HBoxContainer.new()
	dots.alignment = BoxContainer.ALIGNMENT_CENTER
	dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dots.add_theme_constant_override("separation", 4)
	for i in g.costs.size():
		var dot := Panel.new()
		dot.custom_minimum_size = Vector2(10, 10)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.add_theme_stylebox_override("panel", UiKit._box(Palette.GOLD.darkened(0.15) if i < level else Color(Palette.INK, 0.2), 5, 0, 0))
		dots.add_child(dot)
	stack.add_child(dots)
	stack.modulate.a = 1.0 if can_buy or price == "Best there is" else 0.55
	b.add_child(stack)
	return b


func _small_offer(title: String, under: String, can_buy: bool, tip: String, pressed: Callable, icon := "") -> void:
	var b := UiKit.button("%s\n%s" % [title, under], pressed)
	b.disabled = not can_buy
	b.tooltip_text = tip
	b.custom_minimum_size = Vector2(290, 58)
	b.add_theme_font_size_override("font_size", 18)
	if icon != "":
		b.icon = _picture(icon)
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 56)
		b.custom_minimum_size.y = 72
	_plain.add_child(b)
