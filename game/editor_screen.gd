class_name EditorScreen
extends Node
## The map maker: paint an island with a finger, let it be fixed, play it, and share it with the family.
## CoreMap knows the rules; MapShelf keeps the maps. Every stroke is kept at once.

signal done  # back to where we came from
signal play(map: CoreMap)  # try it now, alone
signal ask_everyone(map: CoreMap)  # the alliance votes on playing it

const WORDS := {"small": "This island is too small", "beaches": "Ships need more beach to land on", "cut_off": "Some land can't be reached. It needs a slope",
	"no_houses": "It needs a house to defend", "in_the_way": "A house is blocking the way"}
const BRUSH_COLORS := {"sea": Color(0.16, 0.45, 0.55, 0.85), "land": Color(0.62, 0.72, 0.4, 0.9), "hill": Color(0.72, 0.8, 0.45, 0.95), "peak": Color(0.95, 0.95, 0.75, 0.95)}

var shelf: MapShelf
var map: CoreMap  # null: start with the list of islands
var together := false  # there is an alliance to ask
var world := WorldView.new()
var hud := EditorHud.new()
var sfx := Sfx.new()

var _brush := "land"
var _big := false
var _stroke := {}  # tiles painted since the finger went down
var _last := Vector2.INF
var _why := ""
var _seen: CoreIsland  # the ground as it is drawn, so hills rising under the finger don't move the aim


func _ready() -> void:
	add_child(sfx)
	add_child(world)
	add_child(hud)
	hud.together = together
	hud.shelf = shelf
	world.rig.pitch = 1.02
	world.rig.painted.connect(_paint)
	world.rig.paint_lifted.connect(_lift)
	hud.back.connect(func() -> void:
		_close_map()
		done.emit())
	hud.open_list.connect(func() -> void:
		_close_map()
		hud.show_list())
	hud.brush.connect(func(which: String) -> void:
		sfx.play("tap", -8.0)
		_brush = which
		world.rig.paint = which != "")
	hud.big.connect(func(on: bool) -> void: _big = on)
	hud.turn.connect(func(way: float) -> void: world.rig.yaw += way)
	hud.undo.connect(func() -> void:
		map.undo()
		_changed("tap"))
	hud.redo.connect(func() -> void:
		map.redo()
		_changed("tap"))
	hud.look.connect(func(which: String) -> void:
		map.remember()
		map.look = which
		map.forget_if_same()
		_changed("build"))
	hud.fix.connect(func() -> void:
		map.remember()
		map.fix()
		_changed("build")
		hud.toast("Fixed! Ready to play"))
	hud.title_changed.connect(func(title: String) -> void:
		map.title = CoreMap._clean(title, int(GameData.all().maps.name_length))
		shelf.keep(map))
	hud.play.connect(func() -> void:
		_name_it()
		play.emit(map))
	hud.ask.connect(func() -> void:
		_name_it()
		shelf.publish(map.id)
		ask_everyone.emit(map))
	hud.share.connect(func() -> void:
		_name_it()
		shelf.keep(map, true)
		shelf.publish(map.id)
		sfx.play("win", -8.0)
		hud.toast(("%s is one of our islands now! Trips will land here sometimes" if map.is_fair(GameData.all().buildings) else "%s is one of our islands now! It has so many towers that trips pass it by, but everyone can play it") % map.title, 6.0)
		_refresh())
	hud.make.connect(func(how: String) -> void:
		var m := shelf.fresh()
		if how == "surprise":
			m.surprise(randi_range(1, 900000))
		_open(m))
	hud.change.connect(func(d: Dictionary) -> void: _open(shelf.read(d) if shelf.is_mine(d.id) else shelf.copy(shelf.read(d))))
	hud.try_it.connect(func(d: Dictionary) -> void: play.emit(shelf.read(d)))
	hud.remove.connect(func(id: String) -> void:
		shelf.remove(id)
		hud.show_list())
	hud.from_code.connect(func(code: String) -> void:
		var m := shelf.from_code(code)
		if m == null:
			hud.toast("That's not a map code, or part of it is missing", 4.0)
		else:
			shelf.keep(m)
			_open(m))
	shelf.changed.connect(hud.refresh_list)
	if map != null:
		_open(map)
	else:
		var sea := CoreMap.new(GameData.all().maps)
		world.show_island(sea.copy_of_island(), 0)
		world.rig.set_process_unhandled_input(false)
		hud.show_list()


func _open(m: CoreMap) -> void:
	map = m
	world.rig.set_process_unhandled_input(true)
	world.rig.paint = _brush != ""
	world.show_island(map.copy_of_island(), 0)
	hud.show_map(map)
	_refresh()


func _close_map() -> void:
	if map != null:
		_name_it()
		shelf.keep(map)
		shelf.publish(map.id)
	map = null


## A map always has a name, even when someone cleared it.
func _name_it() -> void:
	if map.title == "":
		map.title = map.random_title(CoreRng.new(randi_range(1, 999999)))


# ---------------------------------------------------------------- painting

func _paint(at: Vector2) -> void:
	if map == null:
		return
	if _last == Vector2.INF:
		map.remember()
		_stroke = {}
		_why = ""
		hud.close_card()
	var from := at if _last == Vector2.INF else _last
	var steps := maxi(1, ceili(from.distance_to(at) / 10.0))
	for i in range(1, steps + 1):
		var t := world.pick_any_tile(from.lerp(at, float(i) / steps))
		if t >= 0:
			_dab(t)
	_last = at
	var marks := {}
	for t: int in _stroke:
		marks[t] = BRUSH_COLORS.get(_brush, Color(Palette.GOLD, 0.8))
	world.show_marks(marks)


func _dab(t: int) -> void:
	var ground: bool = BRUSH_COLORS.has(_brush)
	if _stroke.has(t) or (not ground and not _stroke.is_empty() and not _brush in ["build:wall", "build:stone_wall"]):
		return  # one house, slope or squad for each tap
	var spots: Array = [t]
	if ground and _big:
		var n := map.island.size
		spots = []
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				if map.island.inside(t % n + dx, t / n + dy):
					spots.append(t + dy * n + dx)
	for s: int in spots:
		if not _stroke.has(s):
			var why := map.paint(_brush, s)
			if why == "":
				_stroke[s] = true
			elif s == t:
				_why = why


func _lift(keep: bool) -> void:
	if _last == Vector2.INF:
		return
	_last = Vector2.INF
	if not keep:  # the second finger came down: they wanted to turn the island
		map.undo()
		map._future.clear()
	else:
		map.forget_if_same()
		if _why != "" and _stroke.is_empty():
			hud.toast(_why.left(1).to_upper() + _why.substr(1))
	_changed("build" if keep and not _stroke.is_empty() else "")
	_stroke = {}


func _changed(sound: String) -> void:
	if sound != "":
		sfx.play(sound, -10.0)
	shelf.keep(map)
	if world.island.look != map.look:
		world.show_island(map.copy_of_island(), 0)
	else:
		world.redraw_ground(map.copy_of_island())
	_refresh()


## The people and houses are drawn by a battle that never starts, like the home island.
func _refresh() -> void:
	var setup := map.setup()
	setup.trip = {"kind": "map"}
	var sim := CoreSim.new(GameData.all(), 1, setup)
	world.show_meta(sim.meta())
	world.show_snapshot(CoreCodec.unpack(CoreCodec.pack(sim)))
	sim.dispose()
	var wrong := map.problems()
	var marks := {}
	for p: Dictionary in wrong:
		for t: int in p.tiles:
			marks[t] = Color(0.9, 0.25, 0.2, 0.6)
	world.show_marks(marks)
	hud.show_state(map, WORDS[wrong[0].what] if not wrong.is_empty() else "", shelf.is_shared(map.id))


func _unhandled_key_input(event: InputEvent) -> void:
	if map == null or not event.is_pressed():
		return
	if event.keycode == KEY_Z and event.is_command_or_control_pressed():
		if event.shift_pressed:
			hud.redo.emit()
		else:
			hud.undo.emit()
