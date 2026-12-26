class_name UiKit
extends RefCounted
## The look of panels and buttons.

static var _theme: Theme


static func theme() -> Theme:
	if _theme != null:
		return _theme
	_theme = Theme.new()
	_theme.default_font = load("res://assets/fonts/grenze-600.woff2")
	_theme.default_font_size = 22
	_theme.set_color("font_color", "Label", Palette.INK)
	_theme.set_stylebox("panel", "PanelContainer", _box(Color(Palette.PAPER, 0.94), 14, 14, 10))
	var states := {"normal": Color.WHITE, "hover": Color("fff3d6"), "pressed": Palette.GOLD, "disabled": Color("d9cfc6")}
	for s: String in states:
		_theme.set_stylebox(s, "Button", _box(states[s], 10, 14, 8))
	_theme.set_stylebox("hover_pressed", "Button", _box(Palette.GOLD, 10, 14, 8))
	var focus := _box(Color(0, 0, 0, 0), 10, 14, 8)
	focus.set_border_width_all(3)
	focus.border_color = Palette.SEA
	_theme.set_stylebox("focus", "Button", focus)
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		_theme.set_color(c, "Button", Palette.INK)
	_theme.set_color("font_disabled_color", "Button", Color(Palette.INK, 0.5))
	_theme.set_stylebox("panel", "TooltipPanel", _box(Palette.INK, 8, 12, 8))
	_theme.set_color("font_color", "TooltipLabel", Palette.PAPER)
	_theme.set_font_size("font_size", "TooltipLabel", 19)
	_theme.set_stylebox("normal", "LineEdit", _box(Color.WHITE, 10, 12, 8))
	_theme.set_stylebox("focus", "LineEdit", focus)
	_theme.set_stylebox("read_only", "LineEdit", _box(Color.WHITE, 10, 12, 8))
	_theme.set_color("font_uneditable_color", "LineEdit", Palette.INK)
	_theme.set_color("font_color", "LineEdit", Palette.INK)
	_theme.set_color("font_placeholder_color", "LineEdit", Color(Palette.INK, 0.55))
	_theme.set_color("caret_color", "LineEdit", Palette.INK)
	return _theme


static func _box(color: Color, radius: int, pad_x: int, pad_y: int) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = color
	b.set_corner_radius_all(radius)
	b.content_margin_left = pad_x
	b.content_margin_right = pad_x
	b.content_margin_top = pad_y
	b.content_margin_bottom = pad_y
	return b


static func label(text: String, size := 22, color := Palette.INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func button(text: String, pressed: Callable, main := false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(52, 48)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(pressed)
	if main:
		b.add_theme_stylebox_override("normal", _box(Palette.SEA_DEEP, 10, 20, 8))
		b.add_theme_stylebox_override("hover", _box(Palette.SEA, 10, 20, 8))
		b.add_theme_stylebox_override("pressed", _box(Palette.INK, 10, 20, 8))
		for c: String in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(c, Color.WHITE)
	return b


## A choice with a big picture, so nobody has to read to know what it is.
static func picture_card(picture: Texture2D, title: String, about: String, picked: Callable, tall := 236) -> Button:
	var b := button("", picked)
	b.custom_minimum_size = Vector2(186, tall)
	for state: String in ["normal", "hover", "pressed"]:
		var box := _box(Color.WHITE if state == "normal" else Color("fff3d6"), 16, 8, 8)
		box.set_border_width_all(4)
		box.border_color = Palette.GOLD if state != "normal" else Color(Palette.INK, 0.15)
		b.add_theme_stylebox_override(state, box)
	var stack := VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	stack.add_theme_constant_override("separation", 0)
	stack.add_child(big_picture(picture, tall - 108))
	for words: Array in [[title, 24], [about, 17]]:
		var l := label(words[0], words[1])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.add_child(l)
	b.add_child(stack)
	stack.minimum_size_changed.connect(func() -> void:  # long names wrap onto more lines, so the card grows with them
		b.custom_minimum_size.y = maxf(tall, stack.get_combined_minimum_size().y + 16))
	return b


## A golden edge round a card that is something special.
static func gold_edge(b: Button) -> void:
	var box: StyleBoxFlat = b.get_theme_stylebox("normal").duplicate()
	box.border_color = Palette.GOLD
	box.bg_color = Color("fff6dc")
	box.set_border_width_all(6)
	b.add_theme_stylebox_override("normal", box)


## What a building is good for, as pictures: a bow, a flame, a staff, a shield.
static func good_for(kind: String) -> Array[String]:
	var spec: Dictionary = GameData.all().buildings[kind]
	var out: Array[String] = []
	match str(spec.get("attack", "")):
		"arrow", "bolt": out.append("pic_bow")
		"fire": out.append("pic_fire")
		"beam": out.append("pic_staff")
	match str(spec.family):
		"wall": out.append("pic_shield")
		"mine": out.append("chest")
		"farm": out.append("pic_friends")
		"house": out.append_array(["pic_shield", "pic_heart"] if not spec.get("home", false) else ["pic_shield"])
	return out


## An upgrade you can read without reading: the building it becomes, a green arrow up, what it is good for, and the price.
## picture: kind -> Texture2D. price: [[picture or "", number]].
static func upgrade_card(kind: String, price: Array, can_buy: bool, picture: Callable, pressed: Callable) -> Button:
	var b := button("", pressed)
	b.disabled = not can_buy
	b.tooltip_text = building_tip(kind)
	b.custom_minimum_size = Vector2(142, 226)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var stack := VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	stack.add_theme_constant_override("separation", 0)
	stack.add_child(big_picture(picture.call(kind), 104))
	var signs := HBoxContainer.new()
	signs.alignment = BoxContainer.ALIGNMENT_CENTER
	signs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for one: String in good_for(kind):
		signs.add_child(big_picture(picture.call(one), 46))
	stack.add_child(signs)
	var title := label(str(GameData.all().buildings[kind].name), 18)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(title)
	var cost := HBoxContainer.new()
	cost.alignment = BoxContainer.ALIGNMENT_CENTER
	cost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part: Array in price:
		if part[0] != "":
			cost.add_child(big_picture(picture.call(part[0]), 30))
		var number := label(str(part[1]), 25)
		number.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cost.add_child(number)
	stack.add_child(cost)
	stack.modulate.a = 1.0 if can_buy else 0.55
	b.add_child(stack)
	var up := big_picture(picture.call("pic_up"), 44)
	up.position = Vector2(4, 4)
	up.modulate.a = stack.modulate.a
	b.add_child(up)
	return b


static func big_picture(picture: Texture2D, size: int) -> TextureRect:
	var r := TextureRect.new()
	r.texture = picture
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(size, size)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Your own little guard. Tap it to change your color.
static func portrait_button(picture: Texture2D, color: Color, pressed: Callable) -> Button:
	var b := button("", pressed)
	b.icon = picture
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(60, 60)
	b.tooltip_text = "Change your color"
	for state: String in ["normal", "hover", "pressed"]:
		var box := _box(Color.WHITE if state == "normal" else Color("fff3d6"), 12, 3, 3)
		box.set_border_width_all(4)
		box.border_color = color
		b.add_theme_stylebox_override(state, box)
	return b


## A row of colors to pick from. taken: color -> true for those a friend already has.
static func swatches(current: int, taken: Dictionary, picked: Callable) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 5
	for i in Palette.PLAYERS.size():
		var b := button("", func() -> void: picked.call(i))
		b.custom_minimum_size = Vector2(48, 40)
		b.disabled = taken.has(i)
		b.modulate.a = 0.25 if taken.has(i) else 1.0
		for state: String in ["normal", "hover", "pressed", "disabled"]:
			var box := _box(Palette.PLAYERS[i], 10, 4, 4)
			box.set_border_width_all(5 if i == current else (3 if state == "hover" else 1))
			box.border_color = Palette.INK
			b.add_theme_stylebox_override(state, box)
		grid.add_child(b)
	return grid


## For things that are sad to do by accident: the first tap only asks.
static func sure_button(text: String, ask: String, pressed: Callable) -> Button:
	var b := button(text, func() -> void: pass)
	b.pressed.connect(func() -> void:
		if b.text == ask:
			pressed.call()
			return
		b.text = ask
		var wait := b.create_tween()  # goes away together with the button
		wait.tween_interval(3.0)
		wait.tween_callback(b.set_text.bind(text)))
	return b


static func color_card(color: Color, picked: bool) -> StyleBoxFlat:
	var b := _box(Palette.GOLD.lightened(0.55) if picked else Color.WHITE, 10, 10, 6)
	b.border_width_bottom = 7
	b.border_color = color
	return b


## What a building does, in words and a few numbers. Used wherever one can be hovered.
static func building_tip(kind: String) -> String:
	var spec: Dictionary = GameData.all().buildings[kind]
	var lines: Array[String] = [spec.name, _wrap(spec.blurb), "Health %d" % int(spec.hp)]
	if spec.has("attack"):
		var each := float(spec.damage) / float(spec.cooldown) * int(spec.shots)
		lines.append("Damage %d a second, reach %.1f tiles" % [roundi(each), float(spec.range)])
	if float(spec.rat_damage) < 1.0:
		lines.append("Rats do only %d%% damage" % roundi(float(spec.rat_damage) * 100.0))
	if float(spec.spikes) > 0.0:
		lines.append("Spikes hurt whatever bites it")
	return "\n".join(lines)


static func _wrap(text: String) -> String:
	var out := ""
	var line := 0
	for word in text.split(" "):
		if line + word.length() > 44:
			out += "\n"
			line = 0
		elif out != "":
			out += " "
			line += 1
		out += word
		line += word.length()
	return out


## A picture of a real model, for buttons. Drawn once.
static func portrait(parent: Node, kind: String, tint := Palette.PLAYERS[0]) -> Texture2D:
	var view := SubViewport.new()
	view.size = Vector2i(192, 192)
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	var tall := 1.0
	var node: Node3D
	if GameData.all().buildings.has(kind):
		node = WorldView.make_building(kind, -1, Menu.saved_color() if Models.FLAGS.has(kind) else -1)
		tall = maxf(1.0, WorldView.building_height(kind))
	else:
		node = MeshInstance3D.new()
		node.mesh = Models.get_mesh(kind)
		var mat := ShaderMaterial.new()
		mat.shader = load("res://view/units.gdshader")
		mat.set_shader_parameter("tint", tint)
		node.material_override = mat
		tall = {"arthur": 0.78, "my_ram": 0.62, "kings_ram": 0.95, "rider": 0.8, "knight": 0.55, "black_knight": 1.35, "gatekeeper": 1.75, "black_baron": 1.5, "grail": 0.5, "crown": 0.4, "kings_banner": 0.7, "kings_shield": 0.62, "mage": 0.62, "woolly": 0.42, "wild_kraken": 2.6, "tame_kraken": 2.6, "wreck_queen": 3.0, "raccoon": 0.5, "crenellator": 0.56, "cow": 0.55, "bear": 0.62, "dog": 0.4, "cat": 0.4, "bunny": 0.36, "owl": 0.42, "fairy_fox": 0.52, "my_giant": 1.7, "hill_giant": 1.7, "catapult": 0.62, "ram": 0.8, "siege_ship": 3.0, "iron_lobster": 3.0, "gunboat": 1.7, "big_beaver": 1.1, "king_gnaw": 1.6, "engineer": 0.5, "dragon": 1.5, "boat": 1.7, "my_boat": 1.3, "mother": 3.6, "egg": 0.3}.get(kind.get_slice(":", 0), 0.5)
		if kind == "mother":
			node.position.y = 1.4
		if kind == "dragon":
			node.position.y = 0.55
	view.add_child(node)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = tall * 1.12
	camera.position = Vector3(2.4, 1.5 + tall / 2.0, 2.4)
	view.add_child(camera)
	camera.look_at_from_position(camera.position, Vector3(0, tall * 0.47, 0))
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 1.2, 0)
	view.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("d5c6e6")
	env.environment.ambient_light_energy = 0.6
	view.add_child(env)
	parent.add_child(view)
	return view.get_texture()
