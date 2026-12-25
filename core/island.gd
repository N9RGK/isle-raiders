class_name CoreIsland
extends RefCounted
## The ground: a square grid of tiles. Generation uses whole numbers only, so ports match exactly.
## level: 0 is sea, 1 to 3 is land. ramp: -1 is none, else the direction (index into DX/DY) that goes up.
## A tile's index is y * size + x. Its center is (x + 0.5, y + 0.5).

const DX: Array[int] = [1, 0, -1, 0]
const DY: Array[int] = [0, 1, 0, -1]

var size: int
var seed_value: int
var level := PackedInt32Array()
var ramp := PackedInt32Array()
var look := ""  # which set of colors, plants and rocks it is drawn with: data/looks.json. "" is the usual green
## The giant's lawn only: {rows: [y], mound: x, clutter: [[tile, model]]}, see core/lawn.gd.
var lawn := {}
## The atoll only: {tiles: [[tile, pool]], gaps: [[tiles]], cage: tile}, see core/kraken.gd.
var pools := {}
## Boats land here: [tile, direction out to sea]
var landings: Array = []


## Nobody should have to walk farther than this to reach the top of a cliff beside them, or a slope is added.
const LONGEST_WAY_ROUND := 9


## more_slopes: off only to rebuild a home island saved before 0.7.1, which keeps its own list of added slopes.
## cliffs: a hill may reach the coast and drop straight into the sea. Off for home islands, which must never change shape.
static func generate(p_size: int, p_seed: int, more_slopes := true, cliffs := false) -> CoreIsland:
	var rng := CoreRng.new(p_seed)
	for attempt in 200:
		var isle := CoreIsland.new()
		isle.size = p_size
		isle.seed_value = p_seed
		if isle._try_generate(rng, more_slopes, cliffs):
			return isle
	assert(false, "no island found")
	return null


static func from_dict(d: Dictionary) -> CoreIsland:
	var isle := CoreIsland.new()
	isle.size = int(d.size)
	isle.seed_value = int(d.seed)
	for v: Variant in d.level:
		isle.level.append(int(v))
	for v: Variant in d.ramp:
		isle.ramp.append(int(v))
	isle.look = str(d.get("look", ""))
	if d.get("pools") is Dictionary and not d.pools.is_empty():
		var whole := func(list: Array) -> Array: return list.map(func(n: Variant) -> int: return int(n))
		isle.pools = {"tiles": d.pools.tiles.map(whole), "gaps": d.pools.gaps.map(whole), "cage": int(d.pools.cage)}
	if d.get("lawn") is Dictionary and not d.lawn.is_empty():
		isle.lawn = {"rows": d.lawn.rows.map(func(n: Variant) -> int: return int(n)), "mound": int(d.lawn.mound), "clutter": d.lawn.clutter.map(func(c: Array) -> Array: return [int(c[0]), str(c[1])])}
	isle._find_landings()
	return isle


func to_dict() -> Dictionary:
	var out := {"size": size, "seed": seed_value, "level": Array(level), "ramp": Array(ramp)}
	if look != "":
		out.look = look
	if not lawn.is_empty():
		out.lawn = lawn
	if not pools.is_empty():
		out.pools = pools
	return out


func inside(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < size and y < size


## Neighbour index in a direction, or -1 off the map.
func step_tile(t: int, dir: int) -> int:
	var x := t % size + DX[dir]
	var y := t / size + DY[dir]
	return y * size + x if inside(x, y) else -1


func tile_at(x: float, y: float) -> int:
	var tx := floori(x)
	var ty := floori(y)
	return ty * size + tx if inside(tx, ty) else -1


func center_x(t: int) -> float:
	return t % size + 0.5


func center_y(t: int) -> float:
	return t / size + 0.5


func is_land(t: int) -> bool:
	return t >= 0 and level[t] > 0


func can_step(a: int, dir: int) -> bool:
	var b := step_tile(a, dir)
	if b < 0 or level[a] == 0 or level[b] == 0:
		return false
	if ramp[a] >= 0 and ramp[b] >= 0:
		return false
	if ramp[a] >= 0:
		if dir == ramp[a]:
			return level[b] == level[a] + 1
		return dir == (ramp[a] + 2) % 4 and level[b] == level[a]
	if ramp[b] >= 0:
		if dir == (ramp[b] + 2) % 4:
			return level[a] == level[b] + 1
		return dir == ramp[b] and level[a] == level[b]
	return level[a] == level[b]


## Ground height in levels (ramps slope smoothly). The view multiplies this by its own step height.
func height_at(x: float, y: float) -> float:
	var t := tile_at(x, y)
	if t < 0:
		return 0.0
	var h := float(level[t])
	if ramp[t] >= 0:
		var along := (x - center_x(t)) * DX[ramp[t]] + (y - center_y(t)) * DY[ramp[t]]
		h += clampf(along + 0.5, 0.0, 1.0)
	return h


func _try_generate(rng: CoreRng, more_slopes: bool, cliffs: bool) -> bool:
	var n := size * size
	level.resize(n)
	ramp.resize(n)
	ramp.fill(-1)
	var c := size / 2
	var reach := (size / 2 - 1) * (size / 2 - 1)
	for t in n:
		var y := t / size
		var x := t % size
		var d := (x - c) * (x - c) + (y - c) * (y - c)
		var edge := x == 0 or y == 0 or x == size - 1 or y == size - 1
		level[t] = 1 if not edge and d * 10 + rng.below(110) < reach * 10 else 0
	_smooth(1)
	# One hill off to a side, with a smaller peak on it.
	var hx := c - 2 + rng.below(5)
	var hy := c - 2 + rng.below(5)
	for t in n:
		var y := t / size
		var x := t % size
		var d := (x - hx) * (x - hx) + (y - hy) * (y - hy)
		if level[t] == 1 and d * 10 + rng.below(50) < 90:
			level[t] = 2
	if cliffs:  # the hill runs on to the coast on one side: raiders can't land there, and there is a view
		var dir := rng.below(4)
		for t in n:
			var out := (t % size - hx) * DX[dir] + (t / size - hy) * DY[dir]
			var side := absi((t % size - hx) * DY[dir]) + absi((t / size - hy) * DX[dir])
			if level[t] == 1 and out >= 0 and side <= 1:
				level[t] = 2
	if size >= 15:  # bigger islands get a second hill, across from the first
		var ox := clampi(size - 1 - hx + (rng.below(3) - 1) * 2, 3, size - 4)
		var oy := clampi(size - 1 - hy + (rng.below(3) - 1) * 2, 3, size - 4)
		if absi(ox - hx) + absi(oy - hy) < 6:
			ox = clampi(hx + (6 if hx < size / 2 else -6), 3, size - 4)
		for t in n:
			var d := (t % size - ox) * (t % size - ox) + (t / size - oy) * (t / size - oy)
			if level[t] == 1 and d * 10 + rng.below(40) < 60:
				level[t] = 2
	_smooth(2)
	for t in n:
		var y := t / size
		var x := t % size
		var d := (x - hx) * (x - hx) + (y - hy) * (y - hy)
		if level[t] == 2 and d * 10 + rng.below(20) < 30 and _lowest_neighbour(t) >= 2:
			level[t] = 3
	if not _add_ramps(rng):
		return false
	if more_slopes:
		add_shortcuts(rng)
	_find_landings()
	var land := 0
	for t in n:
		land += 1 if level[t] > 0 else 0
	return land >= 45 and landings.size() >= 7


## Fill notches and shave spikes, so shores and cliffs read clearly.
func _smooth(at: int) -> void:
	for pass_index in 3:
		var next := level.duplicate()
		for t in level.size():
			var around := 0
			for dir in 4:
				var b := step_tile(t, dir)
				if b >= 0 and level[b] >= at:
					around += 1
			if level[t] == at and around <= 1:
				next[t] = at - 1
			elif level[t] == at - 1 and around >= 3:
				next[t] = at
		level = next


func _lowest_neighbour(t: int) -> int:
	var low := 9
	for dir in 4:
		var b := step_tile(t, dir)
		low = mini(low, level[b] if b >= 0 else 0)
	return low


## The tile diagonally between dir and the next direction round, or -1 unless every way round the corner is level ground.
func diagonal(t: int, dir: int) -> int:
	var turn := (dir + 1) % 4
	if not can_step(t, dir) or not can_step(t, turn):
		return -1
	var a := step_tile(t, dir)
	if not can_step(a, turn) or not can_step(step_tile(t, turn), dir):
		return -1
	return step_tile(a, turn)


## gates: tiles people may also leave or enter cornerwise, when walls meet there at a corner.
func reachable_from(start: int, blocked: Dictionary = {}, gates: Dictionary = {}) -> Dictionary:
	var seen := {start: true}
	var queue: Array[int] = [start]
	while not queue.is_empty():
		var t: int = queue.pop_back()
		for dir in 4:
			if can_step(t, dir):
				var b := step_tile(t, dir)
				if not seen.has(b) and not blocked.has(b):
					seen[b] = true
					queue.append(b)
			if not gates.is_empty():
				var c := diagonal(t, dir)
				if c >= 0 and not seen.has(c) and not blocked.has(c) and (gates.has(t) or gates.has(c)) \
						and blocked.has(step_tile(t, dir)) and blocked.has(step_tile(t, (dir + 1) % 4)):
					seen[c] = true
					queue.append(c)
	return seen


func _ramp_spots() -> Array:
	var spots: Array = []
	for t in level.size():
		if level[t] == 0 or ramp[t] >= 0:
			continue
		for dir in 4:
			var up := step_tile(t, dir)
			var down := step_tile(t, (dir + 2) % 4)
			if up >= 0 and down >= 0 and level[up] == level[t] + 1 and level[down] == level[t] \
					and ramp[up] < 0 and ramp[down] < 0:
				spots.append([t, dir])
	return spots


func _add_ramps(rng: CoreRng) -> bool:
	var start := -1
	var land := 0
	for t in level.size():
		if level[t] > 0:
			land += 1
			if start < 0 and level[t] == 1:
				start = t
	if start < 0:
		return false
	var seen := reachable_from(start)
	var guard := 0
	var extra := 2
	while guard < 60:
		guard += 1
		if seen.size() == land:
			if extra == 0:
				return true
			extra -= 1
		var spots := _ramp_spots()
		if spots.is_empty():
			return seen.size() == land
		var pick: Array = spots[rng.below(spots.size())]
		if pick[0] == start:
			continue
		ramp[pick[0]] = pick[1]
		var after := reachable_from(start)
		if after.size() < seen.size() or (after.size() == seen.size() and seen.size() < land):
			ramp[pick[0]] = -1
		else:
			seen = after
	return seen.size() == land


## Adds slopes where the way up a cliff is a long walk round. keep_clear: tiles with buildings. Returns what it added: [[tile, direction]].
func add_shortcuts(rng: CoreRng, keep_clear := {}) -> Array:
	var added: Array = []
	var no_good := {}
	while added.size() < 16:
		var far: Array = _ramp_spots().filter(func(s: Array) -> bool:
			var top := step_tile(s[0], s[1])
			return not no_good.has(s[0] * 4 + s[1]) and not keep_clear.has(s[0]) and not keep_clear.has(top) \
				and not keep_clear.has(step_tile(s[0], (s[1] + 2) % 4)) and not _walks(s[0], top, LONGEST_WAY_ROUND))
		if far.is_empty():
			break
		var pick: Array = far[rng.below(far.size())]
		var below := step_tile(pick[0], (pick[1] + 2) % 4)
		var before := reachable_from(below).size()
		ramp[pick[0]] = pick[1]
		if reachable_from(below).size() < before:  # the slope itself would cut something off
			ramp[pick[0]] = -1
			no_good[pick[0] * 4 + pick[1]] = true
		else:
			added.append(pick)
	return added


## Whether you can walk from a to b in at most this many steps.
func _walks(a: int, b: int, steps: int) -> bool:
	var seen := {a: true}
	var edge: Array[int] = [a]
	for i in steps:
		var next: Array[int] = []
		for t in edge:
			for dir in 4:
				if can_step(t, dir):
					var to := step_tile(t, dir)
					if to == b:
						return true
					if not seen.has(to):
						seen[to] = true
						next.append(to)
		edge = next
	return false


func _find_landings() -> void:
	landings.clear()
	for t in level.size():
		if level[t] != 1 or ramp[t] >= 0:
			continue
		for dir in 4:
			var b := step_tile(t, dir)
			var clear_water := b >= 0 and level[b] == 0
			while clear_water and b >= 0:
				clear_water = level[b] == 0
				b = step_tile(b, dir)
			if clear_water:
				landings.append([t, dir])
