class_name EditorHud
extends CanvasLayer
## Everything drawn flat over the map maker: brushes, the name, "Play it now", and the list of islands.

signal back
signal open_list
signal brush(which: String)  # "" to look around
signal look(which: String)  # a tile set
signal big(on: bool)
signal turn(way: float)
signal undo
signal redo
signal fix
signal title_changed(title: String)
signal play
signal ask
signal share
signal make(how: String)  # new or surprise
signal change(map: Dictionary)
signal try_it(map: Dictionary)
signal remove(id: String)
signal from_code(code: String)

const BRUSHES: Array = [["land", "Land", "pic_land"], ["sea", "Water", "pic_sea"], ["hill", "Hill", "pic_hill"], ["peak", "High hill", "pic_peak"],
	["slope", "Slope", "pic_slope"], ["house", "House", "house"], ["villagers", "Villagers", "spear"], ["building", "Towers", "trebuchet"]]
const HINTS := {"land": "Drag to paint land", "sea": "Drag to wash land away", "hill": "Drag to paint a hill", "peak": "Drag to paint the highest ground",
	"slope": "Tap at the foot of a hill. Tap again to turn it", "house": "Tap to build a house. Tap it again to take it away",
	"villagers": "Tap where a squad lives. Tap again for another kind", "building": "Tap to place it. Tap it again to take it away", "": "Drag to turn the island, scroll or pinch to zoom"}

var shelf: MapShelf
var together := false

var _root := Control.new()
var _tools := {}
var _editing: Array[Control] = []  # what only shows while a map is open
var _name := LineEdit.new()
var _undo: Button
var _redo: Button
var _state := UiKit.label("", 21)
var _fix: Button
var _play: Button
var _ask: Button
var _share: Button
var _hint := UiKit.label("", 21)
var _hint_box := PanelContainer.new()
var _standing := ""
var _toast_until := 0.0
var _card_box := CenterContainer.new()
var _card := PanelContainer.new()
var _listing := false
var _portraits := {}
var _map: CoreMap
var _building := "trebuchet"  # what the Towers brush places


func _ready() -> void:
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UiKit.theme()
	add_child(_root)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	top.add_child(UiKit.button("Done", func() -> void: back.emit()))
	top.add_child(UiKit.button("Islands", func() -> void: open_list.emit()))
	_undo = UiKit.button("Undo", func() -> void: undo.emit())
	_redo = UiKit.button("Redo", func() -> void: redo.emit())
	top.add_child(_undo)
	top.add_child(_redo)
	_corner(Control.PRESET_TOP_LEFT, top)
	_name.max_length = int(GameData.all().maps.name_length)
	_name.custom_minimum_size = Vector2(270, 48)
	_name.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.placeholder_text = "Name your island"
	_name.text_changed.connect(func(t: String) -> void: title_changed.emit(t))
	_name.text_submitted.connect(func(_t: String) -> void: _name.release_focus())
	_corner(Control.PRESET_CENTER_TOP, _name)
	var side := PanelContainer.new()
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 8)
	stack.custom_minimum_size.x = 224
	_state.autowrap_mode = TextServer.AUTOWRAP_WORD
	_state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(_state)
	_fix = UiKit.button("Fix it for me", func() -> void: fix.emit(), true)
	_play = UiKit.button("Play it now", func() -> void: play.emit(), true)
	_ask = UiKit.button("Play it together", func() -> void: ask.emit())
	_share = UiKit.button("Add to our islands", func() -> void: share.emit())
	for b: Button in [_fix, _play, _ask, _share]:
		stack.add_child(b)
	stack.add_child(UiKit.button("Change the look", _show_looks))
	stack.add_child(UiKit.button("Map code", _show_code))
	side.add_child(stack)
	side.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_corner(Control.PRESET_TOP_RIGHT, side)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 7)
	for b: Array in BRUSHES:
		var one := UiKit.button(str(b[1]), func() -> void: pass)
		one.toggle_mode = true
		one.icon = _portrait(str(b[2]))
		one.expand_icon = true
		one.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		one.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		one.custom_minimum_size = Vector2(98, 116)
		one.add_theme_font_size_override("font_size", 20)
		one.add_theme_constant_override("icon_max_width", 80)
		one.toggled.connect(func(on: bool) -> void: _pick(str(b[0]) if on else ""))
		_tools[str(b[0])] = one
		bar.add_child(one)
	var more := VBoxContainer.new()
	more.add_theme_constant_override("separation", 7)
	var size := UiKit.button("Big brush", func() -> void: pass)
	size.toggle_mode = true
	size.toggled.connect(func(on: bool) -> void: big.emit(on))
	more.add_child(size)
	var turns := HBoxContainer.new()
	turns.add_theme_constant_override("separation", 7)
	for way: Array in [["< Turn", PI / 4.0], ["Turn >", -PI / 4.0]]:
		turns.add_child(UiKit.button(str(way[0]), func() -> void: turn.emit(float(way[1]))))
	more.add_child(turns)
	bar.add_child(more)
	_corner(Control.PRESET_CENTER_BOTTOM, bar)
	_hint_box.add_child(_hint)
	_hint_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var low := CenterContainer.new()
	low.mouse_filter = Control.MOUSE_FILTER_IGNORE
	low.add_child(_hint_box)
	_root.add_child(low)
	low.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	low.offset_top = -196
	low.offset_bottom = -142
	_card_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_card_box)
	_card_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card_box.add_child(_card)
	_card.visible = false
	_editing = [top, _name, side, bar]
	_pick("land")


func _corner(anchor: Control.LayoutPreset, child: Control) -> void:
	var m := MarginContainer.new()
	for edge: String in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + edge, 14)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(child)
	_root.add_child(m)
	m.set_anchors_and_offsets_preset(anchor, Control.PRESET_MODE_MINSIZE)
	m.grow_horizontal = [Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BEGIN][int(m.anchor_left * 2)]
	m.grow_vertical = [Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BEGIN][int(m.anchor_top * 2)]


func _portrait(kind: String) -> Texture2D:
	if not _portraits.has(kind):
		_portraits[kind] = UiKit.portrait(self, kind, Palette.player(maxi(0, Menu.saved_color())))
	return _portraits[kind]


func _pick(which: String) -> void:
	for id: String in _tools:
		_tools[id].set_pressed_no_signal(id == which)
	_standing = HINTS[which]
	_toast_until = 0.0
	if which == "building":
		brush.emit("build:" + _building)
		_show_buildings()
	else:
		close_card()
		brush.emit(which)


# ---------------------------------------------------------------- while painting

func show_map(m: CoreMap) -> void:
	_map = m
	_listing = false
	close_card()
	_name.text = m.title
	for c in _editing:
		c.visible = true


func show_state(m: CoreMap, wrong: String, shared: bool) -> void:
	_undo.disabled = not m.can_undo()
	_redo.disabled = not m.can_redo()
	_state.text = wrong if wrong != "" else "Ready to play!"
	_fix.visible = wrong != ""
	_play.visible = wrong == ""
	_ask.visible = wrong == "" and together
	_share.disabled = wrong != "" or shared
	_share.text = "One of our islands" if shared else "Add to our islands"


func toast(text: String, seconds := 2.6) -> void:
	_hint.text = text
	_toast_until = Time.get_ticks_msec() / 1000.0 + seconds


func _process(_delta: float) -> void:
	if Time.get_ticks_msec() / 1000.0 >= _toast_until:
		_hint.text = _standing if _map != null else ""
	_hint_box.visible = _hint.text != "" and (not _card.visible or Time.get_ticks_msec() / 1000.0 < _toast_until)


# ---------------------------------------------------------------- cards

func close_card() -> void:
	_card.visible = false


func _open_card(title: String, about := "") -> VBoxContainer:
	HomeHud._empty(_card)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 8)
	stack.custom_minimum_size.x = 430
	for words: Array in [[title, 34], [about, 20]]:
		if words[0] != "":
			var l := UiKit.label(words[0], words[1])
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.autowrap_mode = TextServer.AUTOWRAP_WORD
			stack.add_child(l)
	_card.add_child(stack)
	_card.visible = true
	return stack


## Every island we know: start a new one, change mine, play a friend's.
func show_list() -> void:
	_map = null
	_listing = true
	for c in _editing:
		c.visible = false
	var stack := _open_card("Make an island")
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(836, 440)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(grid)
	stack.add_child(scroll)
	grid.add_child(UiKit.picture_card(_portrait("pic_land"), "New island", "Start small", func() -> void: make.emit("new"), 208))
	grid.add_child(UiKit.picture_card(_portrait("pic_map"), "Surprise me", "Change a random one", func() -> void: make.emit("surprise"), 208))
	for one: Dictionary in shelf.mine:
		var d: Dictionary = one.map
		grid.add_child(UiKit.picture_card(picture_of(shelf.read(d)), str(d.title), "Shared" if one.shared else "Only you", func() -> void: change.emit(d), 208))
	for d: Dictionary in shelf.friends:
		grid.add_child(UiKit.picture_card(picture_of(shelf.read(d)), str(d.title), "by " + str(d.maker), func() -> void: _show_friends_map(d), 208))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var code := LineEdit.new()
	code.placeholder_text = "Paste a map code"
	code.custom_minimum_size.y = 48
	code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(code)
	row.add_child(UiKit.button("Open", func() -> void:
		if code.text.strip_edges() != "":
			from_code.emit(code.text)))
	row.add_child(UiKit.button("Go back", func() -> void: back.emit()))
	stack.add_child(row)


## Friends' islands arrive from the home server a moment later.
func refresh_list() -> void:
	if _listing and _card.visible and not get_viewport().gui_get_focus_owner() is LineEdit:
		show_list()


func _show_friends_map(d: Dictionary) -> void:
	_listing = false
	var stack := _open_card(str(d.title), "%s made this island" % str(d.maker))
	var picture := UiKit.big_picture(picture_of(shelf.read(d)), 220)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stack.add_child(picture)
	stack.add_child(UiKit.button("Play it now", func() -> void: try_it.emit(d), true))
	stack.add_child(UiKit.button("Make my own copy to change", func() -> void: change.emit(d)))
	stack.add_child(UiKit.button("Go back", show_list))


## Every tower, wall and forge there is, as pictures.
func _show_buildings() -> void:
	if _map == null:
		return
	var all: Dictionary = GameData.all().buildings
	var stack := _open_card("What stands here?")
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	stack.add_child(grid)
	for kind: String in GameData.all().maps.buildings:
		var b := UiKit.button(str(all[kind].name), func() -> void:
			_building = kind
			_tools["building"].icon = _portrait(kind)
			_tools["building"].set_pressed_no_signal(true)
			close_card()
			_standing = "%s: %s" % [all[kind].name, "drag to build a row" if kind in ["wall", "stone_wall"] else "tap to place it, tap it again to take it away"]
			brush.emit("build:" + kind))
		b.icon = _portrait(kind)
		b.expand_icon = true
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.custom_minimum_size = Vector2(158, 114)
		b.add_theme_font_size_override("font_size", 17)
		b.add_theme_constant_override("icon_max_width", 72)
		b.tooltip_text = UiKit.building_tip(kind)
		grid.add_child(b)


## The tile sets: the same island, dressed another way.
func _show_looks() -> void:
	var stack := _open_card("What kind of island?")
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	stack.add_child(row)
	var was := _map.look
	for which: String in GameData.all().maps.looks:
		_map.look = which
		var card := UiKit.picture_card(picture_of(_map), str(GameData.all().maps.looks[which]), "", func() -> void:
			close_card()
			look.emit(which), 190)
		if which == was:
			UiKit.gold_edge(card)
		row.add_child(card)
	_map.look = was
	stack.add_child(UiKit.button("Close", close_card))


func _show_code() -> void:
	var stack := _open_card("Map code", "Send this code to a friend anywhere. They paste it under Make an island.")
	var code := LineEdit.new()
	code.text = shelf.to_code(_map)
	code.editable = false
	code.select_all_on_focus = true
	code.custom_minimum_size.y = 46
	stack.add_child(code)
	stack.add_child(UiKit.button("Copy the code", func() -> void:
		DisplayServer.clipboard_set(code.text)
		code.grab_focus()
		code.select_all()
		toast("Copied. If pasting doesn't work, press Control or Command and C", 4.0)))
	var id := _map.id
	stack.add_child(UiKit.sure_button("Throw this island away", "Really throw it away?", func() -> void: remove.emit(id)))
	stack.add_child(UiKit.button("Close", close_card))


## The island from above, a few dots for each tile.
static func picture_of(m: CoreMap) -> Texture2D:
	var n := m.island.size
	var small := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	var dress: Dictionary = GameData.all().looks[m.look]
	for t in m.island.level.size():
		var color := Color(str(dress.sea))
		if m.island.level[t] > 0:
			color = Color(str(dress.grass[m.island.level[t] - 1])).lightened(0.06 * (m.island.level[t] - 1))
			if m.island.ramp[t] >= 0:
				color = Color(str(dress.sand)).darkened(0.12)
			elif m.island.level[t] == 1 and range(4).any(func(d: int) -> bool: return not m.island.is_land(m.island.step_tile(t, d))):
				color = Color(str(dress.sand))
		if m.houses.has(t):
			color = Palette.EMBER
		if m.buildings.has(t):
			color = Palette.STONE_DARK if GameData.all().buildings[m.buildings[t]].family == "wall" else Palette.MAGE
		small.set_pixel(t % n, t / n, color)
	small.resize(n * 10, n * 10, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(small)
