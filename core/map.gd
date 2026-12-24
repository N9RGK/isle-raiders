class_name CoreMap
extends RefCounted
## An island someone made. Painting, undo, what is wrong with it (problems), and putting that right (fix).
## A map that has no problems can be played: setup() is what CoreSim needs. Numbers are in data/maps.json.

const LOOKS := "0123456789ab"  # one letter a tile: 0 sea, 1 to 3 flat ground, then slopes on level 1 and level 2, four ways each

var book: Dictionary
var id := ""  # stays the same for as long as the map lives
var title := ""
var maker := ""
var island: CoreIsland
var houses: Array = []  # tiles
var villagers := ""  # the kind of squad that lives here, or ""
var villager_tile := -1
var look := ""  # its tile set, a name in data/looks.json
var buildings := {}  # tile -> kind: towers, walls and forges that stand there from the start

var _past: Array = []
var _future: Array = []


## p_book: data/maps.json. Starts as a small round island.
func _init(p_book: Dictionary) -> void:
	book = p_book
	island = CoreIsland.new()
	island.size = int(book.size)
	island.level.resize(island.size * island.size)
	island.ramp.resize(island.size * island.size)
	island.ramp.fill(-1)
	var c := island.size / 2
	for t in island.level.size():
		var dx := t % island.size - c
		var dy := t / island.size - c
		island.level[t] = 1 if dx * dx + dy * dy <= 22 else 0
	island._find_landings()


## A random island to start from.
func surprise(seed_value: int) -> void:
	island = CoreIsland.generate(int(book.size), seed_value)
	houses = []
	villagers = ""
	villager_tile = -1
	buildings = {}
	_add_houses(int(book.houses), CoreRng.new(seed_value + 3))


# ---------------------------------------------------------------- painting

## Call before a stroke of the brush, so undo takes the whole stroke back.
func remember() -> void:
	_past.append(_look())
	if _past.size() > int(book.undo_steps):
		_past.pop_front()
	_future.clear()


func can_undo() -> bool:
	return not _past.is_empty()


func can_redo() -> bool:
	return not _future.is_empty()


func undo() -> void:
	if can_undo():
		_future.append(_look())
		_wear(_past.pop_back())


func redo() -> void:
	if can_redo():
		_past.append(_look())
		_wear(_future.pop_back())


## A stroke that changed nothing is not worth an undo step.
func forget_if_same() -> void:
	if can_undo() and _past[-1] == _look():
		_past.pop_back()


func _look() -> Dictionary:
	return {"tiles": _tiles(), "houses": houses.duplicate(), "villagers": villagers, "at": villager_tile, "look": look, "buildings": buildings.duplicate()}


func _wear(was: Dictionary) -> void:
	_read_tiles(was.tiles)
	houses = was.houses.duplicate()
	villagers = was.villagers
	villager_tile = was.at
	look = was.look
	buildings = was.buildings.duplicate()


## tool: sea, land, hill, peak, slope, house, villagers, or "build:" and a kind of building. Returns "" when it worked, else why not.
func paint(tool: String, t: int) -> String:
	if t < 0 or t >= island.level.size():
		return "that's off the map"
	var want: int = {"sea": 0, "land": 1, "hill": 2, "peak": 3}.get(tool, -1)
	if want >= 0:
		if want > 0 and _on_edge(t):
			return "ships need water all around"
		island.level[t] = want
		island.ramp[t] = -1
		_tidy()
		return ""
	if island.level[t] == 0:
		return "needs land"
	if tool.begins_with("build:"):
		return _build(tool.trim_prefix("build:"), t)
	match tool:
		"slope":
			return _turn_slope(t)
		"house":
			if houses.has(t):
				houses.erase(t)
				return ""
			if island.ramp[t] >= 0:
				return "keep the slope clear"
			if houses.size() >= int(book.most_houses):
				return "that's enough houses"
			buildings.erase(t)
			houses.append(t)
			if villager_tile == t:
				villager_tile = -1
				villagers = ""
		"villagers":  # tap them again for another kind, and once more round to send them away
			if houses.has(t) or buildings.has(t):
				return "something stands here already"
			var next: int = book.villagers.find(villagers) + 1 if villager_tile == t else maxi(0, book.villagers.find(villagers))
			villagers = str(book.villagers[next]) if next < book.villagers.size() else ""
			villager_tile = t if villagers != "" else -1
		_:
			return "no such brush"
	return ""


## The same kind again takes it away; another kind takes its place.
func _build(kind: String, t: int) -> String:
	if not kind in book.buildings:
		return "no such building"
	if buildings.get(t, "") == kind:
		buildings.erase(t)
		return ""
	if island.ramp[t] >= 0:
		return "keep the slope clear"
	if houses.has(t):
		return "there's a house here"
	if not buildings.has(t) and buildings.size() >= int(book.most_buildings):
		return "that's enough buildings"
	buildings[t] = kind
	if villager_tile == t:
		villager_tile = -1
		villagers = ""
	return ""


## Trips and quick games only land where the towers don't win by themselves. costs: data/buildings.json.
func is_fair(costs: Dictionary) -> bool:
	var sum := 0
	for t: int in buildings:
		var step := str(buildings[t])
		for i in 5:  # a grand tower costs what all the steps up to it cost
			sum += int(costs[step].get("cost", 0)) + (12 if costs[step].get("legendary", false) else 0)
			var from: Array = costs.keys().filter(func(k: String) -> bool: return step in costs[k].upgrades)
			if from.is_empty():
				break
			step = from[0]
	return sum <= int(book.fair_cost)


func _on_edge(t: int) -> bool:
	var x := t % island.size
	var y := t / island.size
	return x == 0 or y == 0 or x == island.size - 1 or y == island.size - 1


## Each tap turns the slope to the next way that works, then takes it away.
func _turn_slope(t: int) -> String:
	var was := island.ramp[t]
	island.ramp[t] = -1
	for dir in range(was + 1, 4):
		if _slope_fits(t, dir):
			island.ramp[t] = dir
			houses.erase(t)
			buildings.erase(t)
			island._find_landings()
			return ""
	island._find_landings()
	return "" if was >= 0 else "a slope goes at the foot of a hill"


func _slope_fits(t: int, dir: int) -> bool:
	var up := island.step_tile(t, dir)
	var down := island.step_tile(t, (dir + 2) % 4)
	return up >= 0 and down >= 0 and island.level[t] > 0 and island.level[up] == island.level[t] + 1 and island.level[down] == island.level[t] \
		and island.ramp[up] < 0 and island.ramp[down] < 0


## After the ground changes: slopes that lead nowhere go, and nothing stands in the sea.
func _tidy() -> void:
	for t in island.level.size():
		if island.ramp[t] >= 0 and not _slope_fits(t, island.ramp[t]):
			island.ramp[t] = -1
	houses = houses.filter(func(h: int) -> bool: return island.level[h] > 0 and island.ramp[h] < 0)
	for t: int in buildings.keys():
		if island.level[t] == 0 or island.ramp[t] >= 0:
			buildings.erase(t)
	if villager_tile >= 0 and island.level[villager_tile] == 0:
		villager_tile = -1
		villagers = ""
	island._find_landings()


# ---------------------------------------------------------------- can it be played?

## What stands in the way of playing it: [{what, tiles}]. what: small, beaches, cut_off, no_houses or in_the_way.
func problems() -> Array:
	var out: Array = []
	var land := _land()
	if land.size() < int(book.min_land):
		out.append({"what": "small", "tiles": []})
	if _open_beaches() < int(book.min_beaches):
		out.append({"what": "beaches", "tiles": []})
	var lost := _cut_off({})
	if not lost.is_empty():
		out.append({"what": "cut_off", "tiles": lost})
	if houses.is_empty():
		out.append({"what": "no_houses", "tiles": []})
	elif lost.is_empty():
		var bad := _houses_in_the_way()
		if not bad.is_empty():
			out.append({"what": "in_the_way", "tiles": bad})
	return out


func _land() -> Array:
	return range(island.level.size()).filter(func(t: int) -> bool: return island.level[t] > 0)


func _open_beaches() -> int:
	var seen := {}
	for l: Array in island.landings:
		if not houses.has(l[0]) and not buildings.has(l[0]):
			seen[l[0]] = true
	return seen.size()


## Land that can't be walked to from the biggest piece. Asked very often while fixing, so it is written to be quick:
## the ways between tiles are looked up once for each shape of the ground.
func _cut_off(blocked: Dictionary) -> Array:
	var ways := _ways()
	var piece := PackedInt32Array()
	piece.resize(ways.size())  # 0: not seen yet
	var sizes: Array[int] = [0]
	for start in ways.size():
		if piece[start] != 0 or island.level[start] == 0 or blocked.has(start):
			continue
		var number := sizes.size()
		var queue := PackedInt32Array([start])
		piece[start] = number
		var head := 0
		while head < queue.size():
			for to: int in ways[queue[head]]:
				if piece[to] == 0 and not blocked.has(to):
					piece[to] = number
					queue.append(to)
			head += 1
		sizes.append(queue.size())
	if sizes.size() <= 2:
		return []
	var biggest := sizes.find(sizes.max())
	var out: Array = []
	for t in piece.size():
		if piece[t] != 0 and piece[t] != biggest:
			out.append(t)
	return out


var _known_ways: Array = []
var _known_level := PackedInt32Array()
var _known_ramp := PackedInt32Array()


## tile -> the tiles one step away. Only what changed since last time is worked out again.
func _ways() -> Array:
	var n := island.level.size()
	var stale := {}
	if _known_ways.size() != n:
		_known_ways.resize(n)
		for t in n:
			stale[t] = true
	elif _known_level != island.level or _known_ramp != island.ramp:
		for t in n:
			if _known_level[t] != island.level[t] or _known_ramp[t] != island.ramp[t]:
				stale[t] = true
				for dir in 4:
					var b := island.step_tile(t, dir)
					if b >= 0:
						stale[b] = true
	for t: int in stale:
		var list := PackedInt32Array()
		for dir in 4:
			if island.can_step(t, dir):
				list.append(island.step_tile(t, dir))
		_known_ways[t] = list
	if not stale.is_empty():
		_known_level = island.level.duplicate()
		_known_ramp = island.ramp.duplicate()
	return _known_ways


## Houses that shut a way for everyone, taken in the order they were built.
func _houses_in_the_way() -> Array:
	var fine := {}
	var bad: Array = []
	for h: int in houses:
		fine[h] = true
		if not _cut_off(fine).is_empty():
			fine.erase(h)
			bad.append(h)
	return bad


# ---------------------------------------------------------------- putting it right

## Changes as little as it can until the map can be played.
func fix() -> void:
	var rng := CoreRng.new(4211)
	for round_index in 8:
		var wrong := problems()
		if wrong.is_empty():
			return
		match str(wrong[0].what):
			"small": _grow(rng)
			"beaches": _open_beach(rng)
			"cut_off":
				_join_pieces()
				_make_ways_up(rng)
			"no_houses": _add_houses(int(book.houses), rng)
			"in_the_way":
				var many := houses.size()
				for h: int in wrong[0].tiles:
					houses.erase(h)
				_add_houses(many, rng)
	if not problems().is_empty():  # very odd shapes: keep the outline, flatten the hills
		for t: int in _land():
			island.level[t] = 1
			island.ramp[t] = -1
		houses = []
		_grow(rng)
		_join_pieces()
		_tidy()
		_add_houses(int(book.houses), rng)


func _grow(rng: CoreRng) -> void:
	while _land().size() < int(book.min_land) + 6:
		var shore := range(island.level.size()).filter(func(t: int) -> bool:
			return island.level[t] == 0 and not _on_edge(t) and range(4).any(func(d: int) -> bool: return island.is_land(island.step_tile(t, d))))
		island.level[shore[rng.below(shore.size())] if not shore.is_empty() else island.level.size() / 2] = 1
	_tidy()


## The shore comes down to the water, one tile at a time.
func _open_beach(rng: CoreRng) -> void:
	var tries := 0
	while _open_beaches() < int(book.min_beaches) + 1 and tries < 200:
		tries += 1
		var steep := _land().filter(func(t: int) -> bool:
			return (island.level[t] > 1 or island.ramp[t] >= 0) and range(4).any(func(d: int) -> bool:
				var b := island.step_tile(t, d)
				return b >= 0 and island.level[b] == 0))
		if steep.is_empty():
			var in_way := island.landings.filter(func(l: Array) -> bool: return buildings.has(l[0]))
			if not in_way.is_empty():
				buildings.erase(in_way[0][0])
				continue
			if houses.is_empty():
				return
			houses.pop_back()  # they stand on every beach
			continue
		var pick: int = steep[rng.below(steep.size())]
		island.level[pick] = 1
		island.ramp[pick] = -1
		_tidy()


## A sandbar between separate pieces of land, by the shortest way.
func _join_pieces() -> void:
	while true:
		var land := _land()
		var home := {land[0]: true}
		var edge: Array = [land[0]]
		while not edge.is_empty():
			var t: int = edge.pop_back()
			for dir in 4:
				var b := island.step_tile(t, dir)
				if island.is_land(b) and not home.has(b):
					home[b] = true
					edge.append(b)
		if home.size() == land.size():
			_tidy()
			return
		var from := {}
		var queue: Array = home.keys()
		var head := 0
		var found := -1
		while head < queue.size() and found < 0:
			var t: int = queue[head]
			head += 1
			for dir in 4:
				var b := island.step_tile(t, dir)
				if b < 0 or _on_edge(b) or home.has(b) or from.has(b):
					continue
				from[b] = t
				if island.level[b] > 0:
					found = b
					break
				queue.append(b)
		var step: int = from[found]
		while not home.has(step):
			island.level[step] = 1
			step = from[step]


## Slopes up to every hill. A cliff that has no room for one comes down a level.
func _make_ways_up(rng: CoreRng) -> void:
	var no_good := {}  # spots that were tried since the ground last changed
	for i in 60:
		var piece := _pieces()
		var lost := _cut_off({})
		if lost.is_empty():
			break
		if _slope_that_joins(piece, lost.size(), rng, no_good) or _slope_that_shuts(piece, lost):
			continue
		no_good.clear()
		var highest: int = lost.map(func(t: int) -> int: return island.level[t]).max()
		for t: int in lost:
			if highest > 1 and island.level[t] == highest:
				island.level[t] = highest - 1
				island.ramp[t] = -1
			elif highest <= 1:  # a pit: fill it up to the ground beside it
				for dir in 4:
					var b := island.step_tile(t, dir)
					if b >= 0 and island.level[b] > island.level[t] and island.ramp[b] < 0:
						island.level[t] = island.level[b]
						island.ramp[t] = -1
						break
		_tidy()
	_tidy()


## tile -> a number shared by all the land you can walk to from there.
func _pieces() -> Dictionary:
	var out := {}
	for t: int in _land():
		if not out.has(t):
			for r: int in island.reachable_from(t):
				out[r] = t
	return out


func _slope_that_joins(piece: Dictionary, lost: int, rng: CoreRng, no_good: Dictionary) -> bool:
	var spots := island._ramp_spots().filter(func(s: Array) -> bool: return not no_good.has(s[0] * 4 + s[1]) and not houses.has(s[0]) and piece[s[0]] != piece[island.step_tile(s[0], s[1])])
	for tries in 6:
		if spots.is_empty():
			return false
		var spot: Array = spots.pop_at(rng.below(spots.size()))
		island.ramp[spot[0]] = spot[1]
		if _cut_off({}).size() < lost:
			return true
		island.ramp[spot[0]] = -1
		no_good[spot[0] * 4 + spot[1]] = true
	return false


## A slope someone made may be what shuts the way.
func _slope_that_shuts(piece: Dictionary, lost: Array) -> bool:
	for t in island.ramp.size():
		if island.ramp[t] < 0 or not range(4).any(func(d: int) -> bool:
				var b := island.step_tile(t, d)
				return island.is_land(b) and piece[b] != piece[t]):
			continue
		var was := island.ramp[t]
		island.ramp[t] = -1
		if _cut_off({}).size() < lost.size():
			return true
		island.ramp[t] = was
	return false


## Up to this many houses, spread out, off the beach if there is room.
func _add_houses(wanted: int, rng: CoreRng) -> void:
	var beach := {}
	for l: Array in island.landings:
		beach[l[0]] = true
	for i in 500:
		if houses.size() >= wanted or (i > 300 and not houses.is_empty()):  # a crowded island makes do with fewer
			return
		var t := rng.below(island.level.size())
		if island.level[t] == 0 or island.ramp[t] >= 0 or t == villager_tile or buildings.has(t) or (i < 350 and beach.has(t)):
			continue
		var gap := 4 if i < 150 else (3 if i < 300 else 1)
		if houses.any(func(h: int) -> bool: return absi(h % island.size - t % island.size) + absi(h / island.size - t / island.size) < gap):
			continue
		var standing := {t: true}  # the others are known to be fine, so one look with this one added is enough
		for h: int in houses:
			standing[h] = true
		if not _cut_off(standing).is_empty():
			continue
		houses.append(t)
		if beach.has(t) and _open_beaches() < int(book.min_beaches):
			houses.erase(t)


# ---------------------------------------------------------------- playing and keeping it

## What CoreSim needs to play here.
func setup() -> Dictionary:
	var out := {"island": copy_of_island(), "buildings": houses.map(func(t: int) -> Dictionary: return {"kind": "house", "tile": t})
		+ buildings.keys().map(func(t: int) -> Dictionary: return {"kind": buildings[t], "tile": t}), "place": {"name": title, "maker": maker}}
	if villagers != "":
		out.villagers = villagers
		out.villager_tile = villager_tile
	if villagers == "catapult" or buildings.values().any(func(k: String) -> bool: return k.ends_with("trebuchet")):
		out.siege = true  # where there are trebuchets, people know how to build them
	return out


func copy_of_island() -> CoreIsland:
	island.seed_value = 1 + absi(id.hash()) % 900000
	island.look = look
	return CoreIsland.from_dict(island.to_dict())


func _tiles() -> String:
	var out := ""
	for t in island.level.size():
		out += LOOKS[island.level[t] if island.ramp[t] < 0 else 4 * island.level[t] + island.ramp[t]]
	return out


func _read_tiles(tiles: String) -> void:
	for t in island.level.size():
		var look := LOOKS.find(tiles[t])
		island.level[t] = look if look < 4 else look / 4
		island.ramp[t] = -1 if look < 4 else look % 4
	island._find_landings()


func to_dict() -> Dictionary:
	return {"id": id, "title": title, "maker": maker, "size": island.size, "tiles": _tiles(), "houses": houses.duplicate(), "villagers": villagers, "at": villager_tile,
		"look": look, "buildings": buildings.keys().map(func(t: int) -> Array: return [t, buildings[t]])}


## Maps come from other computers and from pasted codes, so nothing in them is trusted. Null when it is not a map.
static func from_dict(p_book: Dictionary, d: Variant) -> CoreMap:
	if not d is Dictionary or not d.get("tiles") is String or _whole(d.get("size")) != int(p_book.size):
		return null
	var m := CoreMap.new(p_book)
	if d.tiles.length() != m.island.level.size():
		return null
	for i in d.tiles.length():
		if not d.tiles[i] in LOOKS or (d.tiles[i] != "0" and m._on_edge(i)):
			return null
	m.id = _clean(d.get("id"), 24)
	m.title = _clean(d.get("title"), int(p_book.name_length))
	m.maker = _clean(d.get("maker"), 16)
	m._read_tiles(d.tiles)
	if d.get("houses") is Array:
		for h: Variant in d.houses.slice(0, int(p_book.most_houses)):
			var t := _whole(h)
			if t >= 0 and t < m.island.level.size() and not m.houses.has(t):
				m.houses.append(t)
	if d.get("villagers") in p_book.villagers and _whole(d.get("at")) >= 0 and _whole(d.get("at")) < m.island.level.size():
		m.villagers = d.villagers
		m.villager_tile = _whole(d.at)
	if d.get("look") is String and p_book.looks.has(d.look):
		m.look = d.look
	if d.get("buildings") is Array:
		for b: Variant in d.buildings.slice(0, int(p_book.most_buildings)):
			if b is Array and b.size() == 2 and b[1] is String and b[1] in p_book.buildings:
				var t := _whole(b[0])
				if t >= 0 and t < m.island.level.size() and not m.houses.has(t) and m.villager_tile != t:
					m.buildings[t] = b[1]
	m._tidy()
	return m


static func _whole(v: Variant) -> int:
	return int(v) if (v is int or v is float) and is_finite(float(v)) and absf(float(v)) < 1e6 else -1


static func _clean(v: Variant, most: int) -> String:
	var out := ""
	if v is String:
		for c: String in v:
			if c.unicode_at(0) >= 32 and out.length() < most:
				out += c
	return out.strip_edges()


func random_title(rng: CoreRng) -> String:
	return "%s %s" % [book.first_names[rng.below(book.first_names.size())], book.last_names[rng.below(book.last_names.size())]]
