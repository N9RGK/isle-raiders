class_name CoreNav
extends RefCounted
## Path finding. A "field" lists, for every tile, the next tile on the way to the nearest goal.
## Fields are cached until a building appears or falls.

var island: CoreIsland
var blocked := {}
var gates := {}  # tiles that stop raiders and let your side through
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
		_adjacent.append(list)
		_near[t * 4096 + t] = true
		for i in range(0, list.size(), 4):
			_near[t * 4096 + list[i]] = true


func set_blocked(p_blocked: Dictionary, p_gates: Dictionary) -> void:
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


## Your own side slips through the gap where two buildings only touch at their corners. Raiders do not fit: they must break in.
func squeezes(a: int, b: int, home: bool) -> bool:
	if not home or a % island.size == b % island.size or a / island.size == b / island.size:
		return false
	return shut(a / island.size * island.size + b % island.size, true) or shut(b / island.size * island.size + a % island.size, true)


## home: soldiers and sheep, who may use gatehouses and corner gaps. Give each key to only one side.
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
				if blocked.has(list[i + 2]) or blocked.has(list[i + 3]) or blocked.has(t) or blocked.has(b):
					continue
			var d := dist[t] + list[i + 1]
			if d < dist[b]:
				dist[b] = d
				next[b] = t
				queue.append(b)
	_cache[key] = next
	return next
