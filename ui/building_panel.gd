class_name BuildingPanel
extends PanelContainer
## Opens when you tap a building: what it does, how good it is, and what you can buy there.

signal upgrade_picked(kind: String)
signal gear_picked(item: String)
signal repair_picked
signal sell_picked
signal claim_picked
signal train_picked(squad_id: int)
signal closed

var tile := -1

var _title := UiKit.label("", 26)
var _pips := UiKit.label("", 19)
var _about := UiKit.label("", 19)
var _offers := GridContainer.new()
var _shown := ""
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


func close() -> void:
	tile = -1
	visible = false
	_shown = ""


## What this building can become right now. Legendary upgrades stay a secret until you hold a Star Heart:
## showing a locked one only makes kids feel they are missing something.
static func open_upgrades(kind: String, hearts: int) -> Array:
	var all: Dictionary = GameData.all().buildings
	return all[kind].upgrades.filter(func(k: String) -> bool: return hearts > 0 or not all[k].get("legendary", false))


var alone := false  # nobody else is playing
var builder := ""  # the friend who built this, "" if it was me or someone gone
var friends_here: Array = []  # names of friends whose house this is

## building: its entry in meta.buildings. me: my entry in meta.players.
func show_for(building: Dictionary, me: Dictionary, squads: Array = []) -> void:
	if tile != int(building.tile):
		_sure = false
	tile = int(building.tile)
	visible = true
	# Rebuild only when something changed, so a tap never lands on a button that is being replaced.
	var now := str([building.kind, building.bonus, me.get("supplies"), me.get("gear"), me.get("hearts"), building.repair, building.sell, building.owner, me.get("house"), me.get("house_lost"), _sure, alone, builder, friends_here, squads.map(func(s: Dictionary) -> Array: return [s.id, s.kind, s.count > 0])])
	if now == _shown:
		return
	_shown = now
	var spec: Dictionary = GameData.all().buildings[building.kind]
	var supplies := int(me.get("supplies", 0))
	_offers.columns = 2 if spec.family == "forge" else 1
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
	if "forge" in building.bonus and spec.has("attack"):
		extra += " Beside a forge: hits harder."
	_about.text = spec.blurb + extra
	for c in _offers.get_children():
		_offers.remove_child(c)
		c.queue_free()
	if spec.family == "house" and not spec.get("home", false):
		var own := int(me.get("house", -1))
		if own == tile:
			_about.text = "Your house! Save it for half again as many points. %s " % ("Lose it and you keep only half." if alone else "If it falls, your friends lose half of theirs.") + _about.text
		elif not friends_here.is_empty():
			_about.text = "%s lives here. If this house falls, you lose half your points! " % " and ".join(friends_here) + _about.text
		if own < 0 and not me.get("house_lost", false):
			_small_offer("Make this my house", "Save it: bonus score. Lose it: half" if alone else "Save it: bonus score. Lose it: friends pay", true,
				"Puts your flag on this house.", func() -> void: claim_picked.emit())
	var mend := int(building.repair)
	if mend > 0:
		_small_offer("Repair   %d supplies" % mend, "Good as new" if supplies >= mend else "Mends as much as you can pay for", supplies > 0,
			"Fixes damage right away. It costs twice as much in the middle of a fight.", func() -> void: repair_picked.emit())
	if spec.get("trains", "") == "dragon":
		var price := int(GameData.all().rules.dragon_cost)
		for s: Dictionary in squads:
			if s.kind != "dragon":
				var id := int(s.id)
				_small_offer("%s: ride a dragon!" % GameData.all().units[s.kind].name, "%d supplies" % price, supplies >= price,
					"This squad becomes a dragon and its rider.\nPick it, then tap where it should FOOM.", func() -> void: train_picked.emit(id))
	var choices := open_upgrades(building.kind, int(me.get("hearts", 0)))
	for kind: String in choices:
		var up: Dictionary = GameData.all().buildings[kind]
		var price := ("%d and your Star Heart" if up.get("legendary", false) else "%d supplies") % int(up.cost)
		_offer(up.name, price, supplies >= int(up.cost), UiKit.building_tip(kind), kind,
			func() -> void: upgrade_picked.emit(kind))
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
				show_for(same, me, squads))
	if spec.family != "forge" and not spec.get("home", false) and spec.upgrades.is_empty() and not spec.has("trains"):
		_about.text += " Fully upgraded."


func _show_gear(me: Dictionary, supplies: int) -> void:
	for item: String in GameData.all().gear:
		var g: Dictionary = GameData.all().gear[item]
		var level := int(me.get("gear", {}).get(item, 0))
		var most: bool = level >= g.costs.size()
		var price := "Best there is" if most else "%d supplies" % int(g.costs[level])
		var b := _offer("%s  %d/%d\n%s" % [g.badge, level, g.costs.size(), g.short], price,
			not most and supplies >= int(g.costs[level]), "%s\n%s" % [g.name, UiKit._wrap(g.blurb)], "", func() -> void: gear_picked.emit(item))
		b.custom_minimum_size = Vector2(196, 88)
		b.add_theme_font_size_override("font_size", 17)


func _small_offer(title: String, under: String, can_buy: bool, tip: String, pressed: Callable) -> void:
	_offer(title, under, can_buy, tip, "", pressed).custom_minimum_size = Vector2(290, 58)


func _offer(title: String, price: String, can_buy: bool, tip: String, kind: String, pressed: Callable) -> Button:
	var b := UiKit.button("%s\n%s" % [title, price], pressed)
	b.disabled = not can_buy
	b.tooltip_text = tip
	b.custom_minimum_size = Vector2(290, 84)
	b.add_theme_font_size_override("font_size", 18)
	if kind != "":
		if not _portraits.has(kind):
			_portraits[kind] = UiKit.portrait(self, kind)
		b.icon = _portraits[kind]
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 64)
	_offers.add_child(b)
	return b
