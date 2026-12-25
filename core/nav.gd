class_name CoreNav
extends RefCounted
## Path finding. A "field" lists, for every tile, the next tile on the way to the nearest goal.
## Fields are cached until a building appears or falls.

var island: CoreIsland
var blocked := {}
var gates := {}  # tiles that stop raiders and let your side through
var walls := {}  # walls and gatehouses: the only buildings that shut the gap at a corner
var tunnels := {}  # tile -> [tiles]: burrows and magic doors, for soldiers only
var _cliffs := {}  # a * 4096 + b: steps round a corner where one side is a cliff or the sea, so there is no walking straight across
var _adjacent: Array = []  # per tile: flat [tile, cost, corner a, corner b, ...]
var _near := {}
var _cache := {}


func _init(p_island: CoreIsland) -> void:
	island = p_island
	for t in island.level.size():
		var list := PackedInt32Array()
		for dir in 4:
			if island.can_step(t, dir):
				list.append_array([island.step_tile(t, dir), 10, -1, -1])
		for dir in 4:
			var turn := (dir + 1) % 4
			if island.can_step(t, dir) and island.can_step(t, turn):
				var a := island.step_tile(t, dir)
				var b := island.step_tile(t, turn)
				if island.can_step(a, turn) and island.can_step(b, dir):
					list.append_array([island.step_tile(a, turn), 14, a, b])
					continue
			_add_cliff_corner(t, dir, turn, list)
		_adjacent.append(list)
		_near[t * 4096 + t] = true
		for i in range(0, list.size(), 4):
			_near[t * 4096 + list[i]] = true


## Two flat tiles of the same height that touch at a corner, where one way round is open ground and the other is a cliff or water. Or a strip
## of beach with a hill on one side of the corner and the sea on the other: the sand runs on round the foot of the hill (Dan, 2026-12-25).
func _add_cliff_corner(t: int, dir: int, turn: int, list: PackedInt32Array) -> void:
	var a := island.step_tile(t, dir)
	var b := island.step_tile(t, turn)
	if a < 0 or b < 0 or island.level[t] == 0 or island.ramp[t] >= 0:
		return
	var to := island.step_tile(a, turn)
	if to < 0 or island.level[to] != island.level[t] or island.ramp[to] >= 0:
		return
	var foot := island.level[t] == 1 and ((island.level[a] == 0 and island.level[b] > 1) or (island.level[b] == 0 and island.level[a] > 1))
	if foot or (island.can_step(t, dir) and island.can_step(a, turn)) or (island.can_step(t, turn) and island.can_step(b, dir)):
		list.append_array([to, 14, a, b])
		_cliffs[t * 4096 + to] = true


func set_blocked(p_blocked: Dictionary, p_gates: Dictionary, p_walls: Dictionary) -> void:
	walls = p_walls
	blocked = p_blocked
	gates = p_gates
	_cache.clear()


func forget(key: String) -> void:
	_cache.erase(key)


## Same tile, or one walkable step apart.
func is_near(a: int, b: int) -> bool:
	return _near.has(a * 4096 + b)


func shut(t: int, home: bool) -> bool:
	return blocked.has(t) and not (home and gates.has(t))


func may_enter(from: int, to: int, home: bool) -> bool:
	return from == to or (to >= 0 and not shut(to, home) and _near.has(from * 4096 + to))


## A step round a corner that can't be walked straight, because something stands on one side of it. It goes by the corner itself.
func squeezes(a: int, b: int, home: bool) -> bool:
	if a % island.size == b % island.size or a / island.size == b / island.size:
		return false
	return _cliffs.has(a * 4096 + b) or shut(a / island.size * island.size + b % island.size, home) or shut(b / island.size * island.size + a % island.size, home)


## The way for a giant, who steps over walls and between houses: only cliffs and the sea matter. Never through the middle of a building that isn't a wall.
func stride_to(goal: int) -> PackedInt32Array:
	var key := "stride%d" % goal
	if _cache.has(key):
		return _cache[key]
	var next := PackedInt32Array()
	next.resize(island.level.size())
	next.fill(-1)
	var seen := {goal: true}
	var queue: Array[int] = [goal]
	var head := 0
	while head < queue.size():
		var t := queue[head]
		head += 1
		for dir in 4:
			if island.can_step(t, dir):
				var b := island.step_tile(t, dir)
				if not seen.has(b):
					seen[b] = true
					next[b] = t
					if not blocked.has(b) or walls.has(b):  # out of a building, but not on through it
						queue.append(b)
	_cache[key] = next
	return next


## home: soldiers and sheep, who may use gatehouses, and slip past the corners of walls. Raiders slip past any building but a wall. Give each key to only one side.
func field_to(key: String, goals: Array, home: bool) -> PackedInt32Array:
	if _cache.has(key):
		return _cache[key]
	var n := island.level.size()
	var dist := PackedInt32Array()
	dist.resize(n)
	dist.fill(1 << 29)
	var next := PackedInt32Array()
	next.resize(n)
	next.fill(-1)
	var queue: Array = goals.duplicate()
	for g: int in goals:
		dist[g] = 0
	var head := 0
	while head < queue.size():
		var t: int = queue[head]
		head += 1
		if shut(t, home) and dist[t] > 0:
			continue  # a unit may walk out of a blocked tile, never through one
		var list: PackedInt32Array = _adjacent[t]
		for i in range(0, list.size(), 4):
			var b := list[i]
			if list[i + 1] == 14 and not home:
				if walls.has(list[i + 2]) or walls.has(list[i + 3]) or blocked.has(t) or blocked.has(b):
					continue
			var d := dist[t] + list[i + 1]
			if d < dist[b]:
				dist[b] = d
				next[b] = t
				queue.append(b)
		if home and tunnels.has(t):
			for b: int in tunnels[t]:
				if dist[t] + 14 < dist[b]:
					dist[b] = dist[t] + 14
					next[b] = t
					queue.append(b)
	_cache[key] = next
	return next
