class_name Terrain
extends Node3D
## Draws the island: chalk cliffs, grass tops, ramps, beaches, scattered plants and the sea around it.

const STEP := 0.6
const BEVEL := 0.07

var island: CoreIsland
const TOP := 0.28  # height of the lowest ground
const FINE := 6  # beach mesh squares along one tile

var _shore_tiles := {}  # low tiles with sea beside or diagonal to them
var look := {}  # data/looks.json: what grows here, and the colors in tone
var tone := {}
var _plants := {}  # tile -> Array of nodes, removed when something is built there


## Height of the ground in the 3D world at a spot on the island.
func ground(x: float, y: float) -> float:
	var tile := island.tile_at(x, y)
	if _shore_tiles.has(tile):
		return _beach_height(_shore_distance(x, y))
	var h := island.height_at(x, y)
	return 0.28 + (h - 1.0) * STEP if h > 0.0 else 0.0


func tile_top(t: int) -> Vector3:
	var x := island.center_x(t)
	var y := island.center_y(t)
	return Vector3(x, ground(x, y), y)


func setup(p_island: CoreIsland) -> void:
	island = p_island
	look = GameData.all().looks.get(island.look, GameData.all().looks[""])
	tone = tones(look)
	for t in island.level.size():
		if island.level[t] == 1 and island.ramp[t] < 0 and _touches(t, true):
			_shore_tiles[t] = true
	_build_low_ground()
	_build_ground()
	_build_sea()
	_scatter()
	_big_things()
	_cracks()
	if not island.lawn.is_empty():
		_mow()


static func tones(from: Dictionary) -> Dictionary:
	var out := {}
	for key: String in ["sand", "cliff", "cliff_low", "path", "sea", "deep", "foam", "sky", "shade", "sun"]:
		out[key] = Color(str(from[key]))
	out.grass = from.grass.map(func(c: String) -> Color: return Color(c))
	return out


## Whether any of the eight tiles around this one is sea (or, with sea false, land).
func _touches(t: int, sea: bool) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var x := t % island.size + dx
			var y := t / island.size + dy
			var is_sea := not island.inside(x, y) or island.level[y * island.size + x] == 0
			if is_sea == sea and (dx != 0 or dy != 0):
				return true
	return false


## Distance to the shoreline in tiles: above 0 on land, below 0 at sea. Rounded at the corners. Reaches one tile.
func _shore_distance(x: float, y: float) -> float:
	var tx := floori(x)
	var ty := floori(y)
	var here_land := island.inside(tx, ty) and island.level[ty * island.size + tx] > 0
	var best := 1.0
	for ny in range(ty - 1, ty + 2):
		for nx in range(tx - 1, tx + 2):
			var land := island.inside(nx, ny) and island.level[ny * island.size + nx] > 0
			if land != here_land:
				var gx := maxf(0.0, maxf(nx - x, x - nx - 1.0))
				var gy := maxf(0.0, maxf(ny - y, y - ny - 1.0))
				best = minf(best, sqrt(gx * gx + gy * gy))
	return best if here_land else -best


func _beach_height(d: float) -> float:
	return lerpf(-0.24, TOP, smoothstep(-0.72, 0.24, d))


## The low ground: one fine sheet that dips smoothly into the sea all round, sand near the water and grass inland.
func _build_low_ground() -> void:
	var n := island.size * FINE + 1
	var dist := PackedFloat32Array()
	dist.resize(n * n)
	# Only tiles beside a shore need measuring. The rest is simply far from it.
	var by_shore := {}
	for t in island.level.size():
		by_shore[t] = _touches(t, island.level[t] > 0)
	for j in n:
		for i in n:
			var tile := island.tile_at(float(i) / FINE + 0.0001, float(j) / FINE + 0.0001)
			if tile >= 0 and not by_shore[tile]:
				dist[j * n + i] = 1.0 if island.level[tile] > 0 else -1.0
				continue
			# A hair inside the tile, so a point on a border belongs to one side only.
			dist[j * n + i] = _shore_distance(float(i) / FINE + 0.0001, float(j) / FINE + 0.0001)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var rng := RandomNumberGenerator.new()
	rng.seed = island.seed_value + 5
	for t in island.level.size():
		var shade := rng.randf_range(-0.035, 0.045)
		var sea := island.level[t] == 0
		if (sea and not _touches(t, false)) or (not sea and (island.level[t] != 1 or island.ramp[t] >= 0)):
			continue
		if not sea and not by_shore[t]:  # flat grass: one square will do
			var x := float(t % island.size)
			var z := float(t / island.size)
			for at: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				verts.append(Vector3(x + at.x, TOP, z + at.y))
				normals.append(Vector3.UP)
				colors.append(tone.grass[0].lightened(maxf(0.0, shade)).darkened(maxf(0.0, -shade)))
			continue
		for j in FINE:
			for i in FINE:
				var gx := t % island.size * FINE + i
				var gy := t / island.size * FINE + j
				var corners: Array[Vector2i] = [Vector2i(gx, gy), Vector2i(gx + 1, gy), Vector2i(gx + 1, gy + 1), Vector2i(gx, gy + 1)]
				for c: int in [0, 1, 2, 0, 2, 3]:
					var p := corners[c]
					var d := dist[p.y * n + p.x]
					verts.append(Vector3(float(p.x) / FINE, _beach_height(d), float(p.y) / FINE))
					var left := _beach_height(dist[p.y * n + maxi(p.x - 1, 0)])
					var right := _beach_height(dist[p.y * n + mini(p.x + 1, n - 1)])
					var up := _beach_height(dist[maxi(p.y - 1, 0) * n + p.x])
					var down := _beach_height(dist[mini(p.y + 1, n - 1) * n + p.x])
					normals.append(Vector3(left - right, 2.0 / FINE, up - down).normalized())
					var sand: Color = tone.sand.darkened(0.07 + 0.18 * smoothstep(-0.12, -0.42, d))
					var grass: Color = tone.grass[0]
					colors.append(sand.lerp(grass, smoothstep(0.62, 0.86, d)).lightened(maxf(0.0, shade)).darkened(maxf(0.0, -shade)))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var body := MeshInstance3D.new()
	body.mesh = mesh
	body.material_override = MeshKit.matte()
	add_child(body)


func _corner(t: int, sx: int, sy: int) -> float:
	if island.ramp[t] < 0:
		return 0.28 + (island.level[t] - 1) * STEP
	var along := sx * CoreIsland.DX[island.ramp[t]] + sy * CoreIsland.DY[island.ramp[t]]
	return 0.28 + (island.level[t] - 1 + (1.0 if along > 0 else 0.0)) * STEP


func _build_ground() -> void:
	var k := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = island.seed_value
	for t in island.level.size():
		if island.level[t] == 0 or (island.level[t] == 1 and island.ramp[t] < 0):
			continue  # the low ground is drawn as one sheet
		var x := float(t % island.size)
		var z := float(t / island.size)
		var color: Color = tone.grass[island.level[t] - 1]
		var beach := false
		# exposed[d]: this side drops to lower ground or the sea
		var exposed: Array[bool] = []
		for dir in 4:
			var b := island.step_tile(t, dir)
			var other := island.level[b] if b >= 0 else 0
			beach = beach or (island.level[t] == 1 and other == 0)
			var ramp_up_to_here := b >= 0 and island.ramp[b] == (dir + 2) % 4 and other == island.level[t] - 1
			exposed.append((other < island.level[t] and not ramp_up_to_here) or (island.ramp[t] >= 0 and dir != island.ramp[t] and dir != (island.ramp[t] + 2) % 4))
		if island.ramp[t] >= 0:
			color = tone.path
		elif beach:
			color = tone.sand.lerp(color, 0.25)
		color = color.lightened(rng.randf() * 0.07).darkened(rng.randf() * 0.04)
		_tile(k, t, x, z, color, exposed)
	var body := MeshInstance3D.new()
	body.mesh = k.build()
	body.material_override = MeshKit.matte()
	add_child(body)


func _tile(k: MeshKit, t: int, x: float, z: float, color: Color, exposed: Array[bool]) -> void:
	var e := 0.0 if island.ramp[t] >= 0 else BEVEL
	var x0 := x + (e if exposed[2] else 0.0)
	var x1 := x + 1.0 - (e if exposed[0] else 0.0)
	var z0 := z + (e if exposed[3] else 0.0)
	var z1 := z + 1.0 - (e if exposed[1] else 0.0)
	var a := Vector3(x0, _corner(t, -1, -1), z0)
	var b := Vector3(x1, _corner(t, 1, -1), z0)
	var c := Vector3(x1, _corner(t, 1, 1), z1)
	var d := Vector3(x0, _corner(t, -1, 1), z1)
	k.quad(a, b, c, d, color)
	# Each open side: a soft lip, then the cliff face down to below the waterline.
	var sides: Array = [[c, b, Vector3(x + 1, 0, z + 1), Vector3(x + 1, 0, z), 1, 3], [d, c, Vector3(x, 0, z + 1), Vector3(x + 1, 0, z + 1), 2, 0],
		[a, d, Vector3(x, 0, z), Vector3(x, 0, z + 1), 3, 1], [b, a, Vector3(x + 1, 0, z), Vector3(x, 0, z), 0, 2]]
	for dir in 4:
		if not exposed[dir]:
			continue
		var top_l: Vector3 = sides[dir][0]
		var top_r: Vector3 = sides[dir][1]
		var lip_l := Vector3(sides[dir][2].x, top_l.y - e, sides[dir][2].z)
		var lip_r := Vector3(sides[dir][3].x, top_r.y - e, sides[dir][3].z)
		var lip_color := color.lightened(0.12)
		k.quad(top_l, top_r, lip_r, lip_l, lip_color)
		if e > 0.0:  # close the little gap where the lip meets a neighbour at the same height
			if not exposed[sides[dir][4]] and _carries_on(t, sides[dir][4], dir):
				k.quad(top_l, lip_l, Vector3(lip_l.x, top_l.y, lip_l.z), top_l, lip_color)
			if not exposed[sides[dir][5]] and _carries_on(t, sides[dir][5], dir):
				k.quad(top_r, lip_r, Vector3(lip_r.x, top_r.y, lip_r.z), top_r, lip_color)
		var other := island.step_tile(t, dir)
		var foot := 0.28 + (island.level[other] - 1) * STEP if other >= 0 and island.level[other] > 0 else -0.35
		var out_l := Vector3(lip_l.x, foot, lip_l.z)
		var out_r := Vector3(lip_r.x, foot, lip_r.z)
		if foot < 0.0:  # shores spread a little under water
			var push := Vector3(CoreIsland.DX[dir], 0, CoreIsland.DY[dir]) * 0.12
			out_l += push
			out_r += push
		var face: Color = tone.sand if island.level[t] == 1 else tone.cliff
		k.quad(lip_l, lip_r, out_r, out_l, face, tone.cliff_low)


## True when the neighbour on one side has ground, not an edge, in the direction this tile drops off.
func _carries_on(t: int, side: int, dir: int) -> bool:
	var beside := island.step_tile(t, side)
	var beyond := island.step_tile(beside, dir) if beside >= 0 else -1
	return beyond >= 0 and island.level[beyond] >= island.level[beside]


func _build_sea() -> void:
	# How far each spot of water is from shore, for the foam rings.
	var res := 72
	var span := island.size + 8.0
	var shore: Array[Vector2] = []
	for t in island.level.size():
		if island.level[t] > 0:
			for dir in 4:
				var b := island.step_tile(t, dir)
				if b < 0 or island.level[b] == 0:
					shore.append(Vector2(island.center_x(t), island.center_y(t)))
					break
	var img := Image.create(res, res, false, Image.FORMAT_R8)
	for py in res:
		for px in res:
			var p := Vector2(px + 0.5, py + 0.5) / res * span - Vector2(4, 4)
			var best := 9.0
			for s in shore:
				var q := (p - s).abs() - Vector2(0.5, 0.5)
				best = minf(best, maxf(0.0, q.max(Vector2.ZERO).length() - 0.27))  # the sand meets the water this far out
				if best <= 0.0:
					break
			img.set_pixel(px, py, Color(clampf(best / 4.0, 0, 1), 0, 0))
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://view/sea.gdshader")
	mat.set_shader_parameter("shore", ImageTexture.create_from_image(img))
	mat.set_shader_parameter("span", span)
	mat.set_shader_parameter("reach", maxf(1.0, island.size / 13.0))
	mat.set_shader_parameter("sea", tone.sea)
	mat.set_shader_parameter("deep", tone.deep)
	mat.set_shader_parameter("foam", tone.foam)
	mat.set_shader_parameter("fog_color", tone.sky)
	mat.set_shader_parameter("middle", Vector2(island.size, island.size) / 2.0)
	var plane := PlaneMesh.new()
	plane.size = Vector2(240, 240)
	var sea := MeshInstance3D.new()
	sea.mesh = plane
	sea.material_override = mat
	sea.position = Vector3(island.size / 2.0, 0, island.size / 2.0)
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)


func _scatter() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = island.seed_value + 1
	for t in island.level.size():
		if island.level[t] == 0 or island.ramp[t] >= 0:
			continue
		_plants[t] = []
		if not island.lawn.is_empty() and t / island.size in island.lawn.rows:  # the lawn is mown: only what is in the rules stands there
			continue
		var beach := false
		for dir in 4:
			var b := island.step_tile(t, dir)
			beach = beach or b < 0 or island.level[b] == 0 or _shore_tiles.has(t)
		var roll := rng.randf()
		var what := ""
		var odds: Dictionary = look.beach if beach else look.inland
		for kind: String in odds:
			if what == "" and roll < float(odds[kind]):
				what = kind
			roll -= float(odds[kind])
		if what == "":
			continue
		for i in (rng.randi_range(1, 3) if what in ["tree", "pine"] else 1):
			var node := MeshInstance3D.new()
			node.mesh = Models.get_mesh(what)
			node.material_override = _plant_material()
			var side := rng.randf() * TAU
			var at := tile_top(t) + Vector3(cos(side), 0, sin(side)) * rng.randf_range(0.3, 0.4)
			node.position = Vector3(at.x, ground(at.x, at.z), at.z)
			node.rotation.y = rng.randf() * TAU
			node.scale = Vector3.ONE * rng.randf_range(0.7, 1.15)
			add_child(node)
			_plants[t].append(node)


## Rib cages and skulls: a few on land, over a tile you can still walk on (they go when someone builds there), more out in the shallows.
func _big_things() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = island.seed_value + 3
	var middle := island.size / 2.0
	for what: String in look.tall:
		var left := int(look.tall[what])
		for tries in 200:
			var t := rng.randi_range(0, island.level.size() - 1)
			if left <= 0:
				break
			if not _plants.has(t) or island.level[t] == 0 or not _plants[t].is_empty() or absf(island.center_x(t) - middle) + absf(island.center_y(t) - middle) < 3.0:
				continue
			_plants[t].append(_stand(what, tile_top(t), rng.randf() * TAU, rng.randf_range(0.8, 1.0)))
			left -= 1
	for what: String in look.around:
		for i in int(look.around[what]):
			for tries in 60:
				var a := rng.randf() * TAU
				var far := middle * rng.randf_range(1.0, 1.5)
				var x := middle + cos(a) * far
				var y := middle + sin(a) * far
				var d := -_shore_distance(x, y) if island.inside(floori(x), floori(y)) else 1.0
				var landing := island.landings.any(func(l: Array) -> bool: return Vector2(island.center_x(l[0]) + CoreIsland.DX[l[1]] * 2.0 - x, island.center_y(l[0]) + CoreIsland.DY[l[1]] * 2.0 - y).length() < 1.6)
				if d < 0.95 or (landing and tries < 50):
					continue
				_stand(what, Vector3(x, -0.12, y), rng.randf() * TAU, rng.randf_range(0.9, 1.5))
				break


func _stand(what: String, at: Vector3, turn: float, big: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = Models.get_mesh(what)
	node.material_override = _plant_material()
	node.position = at
	node.rotation.y = turn
	node.scale = Vector3.ONE * big
	add_child(node)
	return node


## Glowing cracks in the ground, and sharp rocks along the cliffs.
func _cracks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = island.seed_value + 9
	var hot := MeshKit.new()
	var rocks := MeshKit.new()
	for t in island.level.size():
		if island.level[t] == 0 or island.ramp[t] >= 0:
			continue
		var top := tile_top(t)
		if rng.randf() < float(look.cracks) and not _shore_tiles.has(t):
			var at := Vector2(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.4, 0.4))
			var way := rng.randf() * TAU
			for i in rng.randi_range(3, 5):
				var next := at + Vector2(cos(way), sin(way)) * rng.randf_range(0.14, 0.26)
				if maxf(absf(next.x), absf(next.y)) > 0.47:
					break
				var middle := (at + next) / 2.0
				hot.box(Vector3(at.distance_to(next) + 0.02, 0.008, 0.045 - i * 0.007), top + Vector3(middle.x, 0.006, middle.y), Color("ff7a2a") if i % 2 else Color("ffb046"), Vector3(0, -way, 0))
				at = next
				way += rng.randf_range(-0.9, 0.9)
		if island.level[t] > 1:
			for dir in 4:
				var b := island.step_tile(t, dir)
				if b >= 0 and island.level[b] >= island.level[t]:
					continue
				if b >= 0 and island.ramp[b] >= 0 or rng.randf() > float(look.spikes):
					continue
				var side := Vector3(CoreIsland.DX[dir], 0, CoreIsland.DY[dir])
				var along := Vector3(-side.z, 0, side.x) * rng.randf_range(-0.35, 0.35)
				for n in 2:
					var slide := along + Vector3(-side.z, 0, side.x) * rng.randf_range(-0.2, 0.2)
					var high := rng.randf_range(0.35, 0.95)
					rocks.cone(high * 0.16, 0.0, high, top + side * 0.46 + slide + Vector3(0, high * 0.3, 0), tone.cliff.lightened(rng.randf() * 0.14), 5, Vector3(side.z * 0.38, 0, -side.x * 0.38))
	for one: Array in [[hot, true], [rocks, false]]:
		var body := MeshInstance3D.new()
		body.mesh = one[0].build()
		if one[1]:
			var mat := MeshKit.glow(Color.WHITE)
			mat.vertex_color_use_as_albedo = true
			mat.vertex_color_is_srgb = true
			body.material_override = mat
			body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			body.material_override = MeshKit.matte()
		add_child(body)


## Striped rows, a grave at each end, and the clutter that keeps you from building.
func _mow() -> void:
	var k := MeshKit.new()
	var rows: Array = island.lawn.rows
	for n in rows.size():
		for x in range(1, island.size - 1):
			var t: int = int(rows[n]) * island.size + x
			var green: Color = tone.grass[0].lightened(0.13) if (n + x / 2) % 2 else tone.grass[0].darkened(0.06)
			k.box(Vector3(1.0, 0.012, 0.93), tile_top(t) + Vector3(0, 0.004, 0), green)
		for x: float in [1.5, island.size - 1.5]:
			var side := 1.0 if x > island.size / 2.0 else -1.0
			var top := Vector3(x, ground(x, rows[n] + 0.5), rows[n] + 0.5)
			k.ball(0.36, top, Color("6b5140"), Vector3(1.15, 0.22, 0.85), 10)
			_stand("gravestone", top + Vector3(side * 0.38, 0, 0), 0.0 if side < 0 else PI, 1.25)
	var stripes := MeshInstance3D.new()
	stripes.mesh = k.build()
	stripes.material_override = MeshKit.matte()
	add_child(stripes)
	var rng := RandomNumberGenerator.new()
	rng.seed = island.seed_value + 5
	for c: Array in island.lawn.clutter:
		_stand(str(c[1]), tile_top(int(c[0])), rng.randf_range(-0.6, 0.6) + (PI if rng.randf() < 0.5 else 0.0), 1.15)


static var _plant_mat: StandardMaterial3D


static func _plant_material() -> StandardMaterial3D:
	if _plant_mat == null:
		_plant_mat = MeshKit.matte()
	return _plant_mat


func clear_tile(t: int) -> void:
	for node: Node in _plants.get(t, []):
		node.queue_free()
	_plants.erase(t)
