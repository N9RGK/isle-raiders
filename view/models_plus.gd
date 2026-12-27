class_name PlusModels
extends RefCounted
## The steps in between: every kind of building that ends in "+" is the one before it with something added. And the gear squads wear as they
## gain levels. Called from Models.get_mesh.

const RED := Color("cf4a44")
const BANNER := Color("4f7fc4")


static func add(k: MeshKit, what: String, arms: int) -> void:
	k.part(0)
	match what:
		"tower":
			Models._stakes(k, 0.33, 10, 0.22)
			_shields(k, 0.3, 0.64, 6, 0.13)
			_pennant(k, Vector3(-0.2, 0.62, -0.02), 0.42, RED)
			k.cone(0.235, 0.215, 0.05, Vector3(0, 0.3, 0), Palette.STEEL.darkened(0.15), 8)
		"arrow_tower":
			_shields(k, 0.31, 0.95, 6, 0.15)
			k.cone(0.235, 0.215, 0.05, Vector3(0, 0.36, 0), Palette.STEEL.darkened(0.15), 8)
			_windows(k, 0.21, 0.56, 4)
			k.ball(0.04, Vector3(0, 1.49, 0), Palette.GOLD, Vector3.ONE, 7)
			_pennant(k, Vector3(0, 1.45, 0), 0.32, RED)
			k.cone(0.3, 0.27, 0.05, Vector3(0, 1.215, 0), RED, 8)
		"crossbow_tower":
			k.cone(0.26, 0.255, 0.045, Vector3(0, 0.3, 0), Palette.GOLD, 8)
			k.cone(0.325, 0.325, 0.035, Vector3(0, 1.08, 0), Palette.GOLD, 8)
			_banners(k, 0.262, 0.93, 4, 0.13, 0.36, RED)
			_shields(k, 0.325, 1.14, 8, 0.12)
			for i in 4:
				var a := i * PI / 2.0 + PI / 4.0
				_torch(k, Vector3(cos(a) * 0.49, 0.22, sin(a) * 0.49))
		"mage_tower":
			k.cone(0.262, 0.255, 0.04, Vector3(0, 0.945, 0), Palette.GOLD, 6)
			k.cone(0.2, 0.19, 0.04, Vector3(0, 0.36, 0), Palette.GOLD, 6)
			_windows(k, 0.172, 0.55, 5)
			for i in 6:  # crystals that grew out of the ground around it
				var a := i * TAU / 6.0 + 0.3
				k.cone(0.045, 0.0, 0.2 + (i % 2) * 0.1, Vector3(cos(a) * 0.32, 0.1 + (i % 2) * 0.05, sin(a) * 0.32), Palette.CRYSTAL if i % 2 else Palette.MAGE.lightened(0.35), 5, Vector3(sin(a) * 0.35, 0, -cos(a) * 0.35))
			_banners(k, 0.185, 0.82, 3, 0.1, 0.26, Palette.MAGE.lightened(0.2))
		"crystal_tower":
			for y: float in [0.24, 0.62, 0.93]:
				k.cone(0.235 - y * 0.09, 0.225 - y * 0.09, 0.04, Vector3(0, y, 0), Palette.GOLD, 6)
			_banners(k, 0.215, 0.55, 3, 0.11, 0.3, Palette.MAGE.lightened(0.2))
			for i in 4:
				var a := i * PI / 2.0 + PI / 4.0
				k.cone(0.06, 0.0, 0.42, Vector3(cos(a) * 0.45, 0.32, sin(a) * 0.45), Palette.CRYSTAL, 5, Vector3(sin(a) * 0.2, 0, -cos(a) * 0.2))
				k.cone(0.045, 0.0, 0.24, Vector3(cos(a + 0.4) * 0.45, 0.2, sin(a + 0.4) * 0.45), Palette.MAGE.lightened(0.35), 5)
			for i in 3:
				var a := TAU * i / 3.0
				k.ball(0.035, Vector3(cos(a) * 0.27, 1.4, sin(a) * 0.27), Palette.GOLD, Vector3.ONE, 6)
		"trebuchet":
			_shields(k, 0.42, 0.15, 8, 0.13)
			for z: float in [-0.33, 0.33]:
				_pennant(k, Vector3(-0.26, 0.2, z), 0.5, RED)
			for p: Vector3 in [Vector3(0.28, 0.25, 0.31), Vector3(0.2, 0.25, 0.35), Vector3(0.25, 0.33, 0.33), Vector3(0.28, 0.25, -0.31), Vector3(0.2, 0.25, -0.35)]:
				k.ball(0.062, p, Palette.STONE_DARK, Vector3.ONE, 6)
		"great_trebuchet":
			k.cone(0.485, 0.48, 0.05, Vector3(0, 0.34, 0), Palette.GOLD, 10)
			_banners(k, 0.475, 0.32, 6, 0.15, 0.24, RED)
			_shields(k, 0.47, 0.5, 6, 0.13)
			for i in 4:
				var a := i * PI / 2.0 + PI / 4.0
				_torch(k, Vector3(cos(a) * 0.44, 0.44, sin(a) * 0.44))
		"wall":
			for dir in 8:
				if arms & (1 << dir):
					var way := Models._way(dir)
					var side := Vector3(-way.z, 0, way.x)
					var far := 0.5 if dir < 4 else 0.707
					Models._beam(k, way * 0.02 + Vector3(0, 0.25, 0), way * far + Vector3(0, 0.25, 0), 0.05, 0.145, Palette.STEEL.darkened(0.15))
					Models._beam(k, Vector3.ZERO, way * far, 0.15, 0.22, Palette.STONE)
					for n in 3:
						for s: float in [-1.0, 1.0]:  # stakes that lean outward
							k.cone(0.026, 0.0, 0.26, way * (0.1 + n * 0.16) + side * s * 0.16 + Vector3(0, 0.17, 0), Palette.THATCH.lightened(0.25), 5, Basis(way, s * 0.75).get_euler())
			_shields(k, 0.1, 0.33, 4, 0.13)
		"stone_wall": _fine_wall(k, arms, 0.46)
		"gatehouse":
			var gate := Models.gate_way(arms)
			for side: float in [-1.0, 1.0]:
				var at := gate * 0.36 * side
				k.from(at)
				_shields(k, 0.165, 0.42, 4, 0.13)
				k.cone(0.165, 0.16, 0.045, Vector3(0, 0.55, 0), Palette.GOLD, 8)
				_pennant(k, Vector3(0, 0.78, 0), 0.32, RED)
				k.from(Vector3.ZERO)
				for front: float in [-1.0, 1.0]:
					_torch(k, at * 0.62 + Vector3(-gate.z, 0, gate.x) * front * 0.17 + Vector3(0, 0.36, 0))
			for i in 6:
				var a := i * TAU / 6.0
				for side: float in [-1.0, 1.0]:
					var way := Vector3(cos(a), 0, sin(a))
					k.cone(0.022, 0.0, 0.18, gate * 0.36 * side + way * 0.2 + Vector3(0, 0.12, 0), Palette.THATCH.lightened(0.25), 5, Basis(Vector3(-way.z, 0, way.x), -1.0).get_euler())


## The best wall there is: thick, tall, with a gold-edged walk along the top.
static func rampart(k: MeshKit, arms: int) -> void:
	k.part(0)
	for dir in 8:
		if arms & (1 << dir):
			var way := Models._way(dir)
			var side := Vector3(-way.z, 0, way.x)
			var far := 0.5 if dir < 4 else 0.707
			Models._beam(k, Vector3.ZERO, way * far, 0.6, 0.34, Palette.STONE)
			Models._beam(k, Vector3.ZERO, way * far, 0.12, 0.44, Palette.STONE_DARK)
			Models._beam(k, Vector3(0, 0.56, 0), way * far + Vector3(0, 0.56, 0), 0.08, 0.44, Palette.STONE_DARK)
			Models._beam(k, Vector3(0, 0.53, 0), way * far + Vector3(0, 0.53, 0), 0.03, 0.46, Palette.GOLD)
			for i in 2 if dir < 4 else 3:
				for s: float in [-1.0, 1.0]:
					k.box(Vector3(0.13, 0.15, 0.08), way * (0.15 + i * 0.24) + side * s * 0.18 + Vector3(0, 0.71, 0), Palette.CHALK, Vector3(0, -atan2(way.z, way.x), 0))
			for s: float in [-1.0, 1.0]:
				k.box(Vector3(0.14, 0.34, 0.02), way * 0.32 + side * s * 0.18 + Vector3(0, 0.33, 0), RED, Vector3(0, -atan2(way.z, way.x), 0))
				k.box(Vector3(0.18, 0.025, 0.03), way * 0.32 + side * s * 0.18 + Vector3(0, 0.505, 0), Palette.GOLD, Vector3(0, -atan2(way.z, way.x), 0))
				for n in 2:
					k.cone(0.026, 0.0, 0.3, way * (0.12 + n * 0.26) + side * s * 0.27 + Vector3(0, 0.16, 0), Palette.STEEL, 5, Basis(way, s * 0.95).get_euler())
	k.cone(0.27, 0.24, 0.72, Vector3(0, 0.36, 0), Palette.STONE, 10)
	k.cone(0.24, 0.3, 0.09, Vector3(0, 0.74, 0), Palette.STONE_DARK, 10)
	k.cone(0.305, 0.305, 0.025, Vector3(0, 0.785, 0), Palette.GOLD, 10)
	for i in 8:
		var a := (i + 0.5) * TAU / 8.0
		k.box(Vector3(0.06, 0.12, 0.12), Vector3(cos(a) * 0.27, 0.85, sin(a) * 0.27), Palette.CHALK, Vector3(0, -a, 0))


static func _fine_wall(k: MeshKit, arms: int, top: float) -> void:
	for dir in 8:
		if arms & (1 << dir):
			var way := Models._way(dir)
			var side := Vector3(-way.z, 0, way.x)
			var turn := Vector3(0, -atan2(way.z, way.x), 0)
			var far := 0.5 if dir < 4 else 0.707
			Models._beam(k, way * 0.1 + Vector3(0, 0.36, 0), way * far + Vector3(0, 0.36, 0), 0.035, 0.27, Palette.GOLD)
			for s: float in [-1.0, 1.0]:
				_shield(k, way * 0.33 + side * s * 0.14 + Vector3(0, 0.24, 0), side * s, 0.15, RED if s > 0 else BANNER)
				for n in 2:
					k.cone(0.024, 0.0, 0.26, way * (0.2 + n * 0.24) + side * s * 0.22 + Vector3(0, 0.14, 0), Palette.STEEL, 5, Basis(way, s * 1.0).get_euler())
	k.cone(0.2, 0.2, 0.035, Vector3(0, top, 0), Palette.GOLD, 8)
	_shields(k, 0.19, 0.3, 4, 0.14)


# ---------------------------------------------------------------- what they are made of

## A pointed shield on a wall, facing outward.
static func _shield(k: MeshKit, at: Vector3, out: Vector3, big: float, color: Color) -> void:
	var a := atan2(out.z, out.x)
	var turn := Vector3(0, -a, 0)
	k.box(Vector3(0.022, big * 0.8, big), at + Vector3(0, big * 0.15, 0), color, turn)
	k.box(Vector3(0.021, big * 0.7, big * 0.7), at - Vector3(0, big * 0.26, 0), color, (Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, PI / 4.0)).get_euler())
	k.box(Vector3(0.03, big * 0.95, big * 0.16), at - Vector3(0, big * 0.02, 0), Palette.GOLD, turn)
	k.ball(big * 0.15, at + out * 0.018 + Vector3(0, big * 0.12, 0), Palette.GOLD, Vector3.ONE, 6)


static func _shields(k: MeshKit, wide: float, high: float, count: int, big: float) -> void:
	for i in count:
		var a := (i + 0.5) * TAU / count
		var out := Vector3(cos(a), 0, sin(a))
		_shield(k, out * wide + Vector3(0, high, 0), out, big, RED if i % 2 else BANNER)


static func _pennant(k: MeshKit, foot: Vector3, high: float, color: Color) -> void:
	k.cone(0.013, 0.011, high, foot + Vector3(0, high / 2.0, 0), Palette.WOOD_DARK, 5)
	k.ball(0.022, foot + Vector3(0, high, 0), Palette.GOLD, Vector3.ONE, 6)
	k.roof(Vector3(0.13, 0.22, 0.014), foot + Vector3(-0.11, high - 0.09, 0), color, Vector3(0, 0, PI / 2))


static func _torch(k: MeshKit, at: Vector3) -> void:
	k.cone(0.014, 0.02, 0.15, at + Vector3(0, 0.03, 0), Palette.WOOD_DARK, 5)
	k.cone(0.036, 0.0, 0.11, at + Vector3(0, 0.15, 0), Palette.EMBER, 6)
	k.cone(0.02, 0.0, 0.07, at + Vector3(0, 0.14, 0), Palette.GOLD, 5)


static func _banners(k: MeshKit, wide: float, top: float, count: int, broad: float, long: float, color: Color) -> void:
	for i in count:
		var a := i * TAU / count + (0.0 if count != 3 else 0.5)
		var way := Vector3(cos(a), 0, sin(a))
		k.box(Vector3(0.02, long, broad), way * wide + Vector3(0, top - long / 2.0, 0), color, Vector3(0, -a, 0))
		k.box(Vector3(0.03, 0.025, broad * 1.3), way * wide + Vector3(0, top, 0), Palette.GOLD, Vector3(0, -a, 0))
		k.ball(broad * 0.24, way * (wide + 0.01) + Vector3(0, top - long * 0.45, 0), Palette.GOLD, Vector3(0.5, 1, 1), 6)


static func _windows(k: MeshKit, wide: float, high: float, count: int) -> void:
	for i in count:
		var a := (i + 0.5) * TAU / count
		k.box(Vector3(0.03, 0.11, 0.05), Vector3(cos(a) * wide, high, sin(a) * wide), Palette.GOLD.lightened(0.15), Vector3(0, -a, 0))


# ---------------------------------------------------------------- gear that comes with levels

const PEOPLE := ["guard", "archer", "spear", "mage"]
## Where an animal's back and head are, and how big: [back, half its width, head, how big its head is].
const BEASTS := {
	"cow": [Vector3(-0.01, 0.335, 0), 0.15, Vector3(0.25, 0.4, 0), 0.085],
	"dog": [Vector3(-0.01, 0.2, 0), 0.07, Vector3(0.125, 0.28, 0), 0.06],
	"cat": [Vector3(-0.01, 0.185, 0), 0.065, Vector3(0.12, 0.27, 0), 0.058],
	"bear": [Vector3(-0.04, 0.44, 0), 0.19, Vector3(0.22, 0.485, 0), 0.12],
	"bunny": [Vector3(-0.025, 0.145, 0), 0.065, Vector3(0.068, 0.195, 0), 0.044],
	"owl": [Vector3(-0.09, 0.2, 0), 0.08, Vector3(0.0, 0.365, 0), 0.075],
}


## 0 for new recruits, then 1, 2 and 3 at the levels in gear_levels (data/rules.json). Dragons and giants grow in their own way.
static func gear_at(kind: String, level: int) -> int:
	if not kind in PEOPLE and not BEASTS.has(kind) and not kind in ["catapult", "my_ram"]:
		return 0
	return GameData.all().rules.gear_levels.filter(func(n: Variant) -> bool: return level >= int(n)).size()


## The name of the picture for a squad of this level.
static func dressed(kind: String, level: int) -> String:
	var gear := gear_at(kind, level)
	return kind if gear == 0 else "%s:gear%d" % [kind, gear]


static func gear(k: MeshKit, kind: String, level: int) -> void:
	if kind in PEOPLE:
		_dress(k, kind, level)
	elif BEASTS.has(kind):
		_harness(k, kind, level)
	else:
		_trim(k, kind, level)


## Level 3: steel shoulders and knees. Level 6: a cape and a plume. Level 9: gold all over, and wings on the helmet.
static func _dress(k: MeshKit, kind: String, level: int) -> void:
	var metal := Palette.STEEL.lightened(0.2) if level < 3 else Palette.GOLD
	k.part(0)
	for z: float in [0.082, -0.082]:
		k.ball(0.048, Vector3(0, 0.285, z), metal, Vector3(1.15, 0.8, 1), 8)
		k.cone(0.02, 0.0, 0.05, Vector3(0, 0.325, z * 1.15), metal, 5, Vector3(signf(z) * 0.5, 0, 0))
	k.cone(0.083, 0.066, 0.07, Vector3(0.012, 0.255, 0), metal, 9)
	k.part(1, 0.12).ball(0.034, Vector3(0.022, 0.085, 0.04), metal, Vector3.ONE, 6)
	k.part(2, 0.12).ball(0.034, Vector3(0.022, 0.085, -0.04), metal, Vector3.ONE, 6)
	k.part(0)
	if level >= 2:
		k.box(Vector3(0.018, 0.24, 0.17), Vector3(-0.115, 0.195, 0), Color("fff4d8") if level < 3 else RED, Vector3(0, 0, -0.2))
		k.box(Vector3(0.024, 0.022, 0.18), Vector3(-0.138, 0.085, 0), Palette.GOLD, Vector3(0, 0, -0.2))
		var top := {"guard": 0.44, "archer": 0.5, "spear": 0.46, "mage": 0.55}[kind] as float
		for i in 4:
			k.ball(0.034 - i * 0.004, Vector3(-0.005 - i * 0.032, top + 0.035 - i * i * 0.008, 0), RED if level < 3 else Color("fff4d8"), Vector3(1, 1.1, 0.7), 6)
	if level >= 3:
		var side := {"guard": 0.385, "archer": 0.385, "spear": 0.4, "mage": 0.385}[kind] as float
		for z: float in [1.0, -1.0]:
			for i in 3:
				k.box(Vector3(0.022, 0.11 - i * 0.025, 0.012), Vector3(-0.02 - i * 0.024, side + 0.06 - i * 0.012, 0.075 * z), Color("fffaf0"), Vector3(z * 0.35, 0, 0.5))
		k.ball(0.02, Vector3(0.075, 0.262, 0), Palette.CRYSTAL, Vector3.ONE, 6)


static func _harness(k: MeshKit, kind: String, level: int) -> void:
	var b: Array = BEASTS[kind]
	var back: Vector3 = b[0]
	var wide: float = b[1]
	var head: Vector3 = b[2]
	var big: float = b[3]
	var metal := Palette.STEEL.lightened(0.2) if level < 3 else Palette.GOLD
	var parts: Array = [11, 12] if kind == "owl" else [0, 0]
	k.part(parts[1])
	k.cone(big * 1.02, big * 0.55, big * 0.6, head, metal, 9)  # a little helmet
	k.ball(big * 0.2, head + Vector3(0, big * 0.42, 0), Palette.GOLD, Vector3.ONE, 6)
	k.box(Vector3(big * 0.16, big * 0.55, big * 0.16), head + Vector3(big * 0.88, -big * 0.35, 0), metal)
	if level >= 2:
		for i in 3:
			k.ball(big * (0.42 - i * 0.06), head + Vector3(-i * big * 0.42, big * (0.75 - i * i * 0.1), 0), RED if level < 3 else Color("fff4d8"), Vector3(1, 1.1, 0.7), 6)
		k.part(parts[0])
		k.box(Vector3(wide * 1.5, 0.022, wide * 1.75), back + Vector3(0, 0.008, 0), RED if level < 3 else Color("fff4d8"))
		k.box(Vector3(wide * 1.6, 0.014, wide * 1.9), back, Palette.GOLD)
	if level >= 3:
		k.part(parts[0])
		for z: float in [1.0, -1.0]:
			k.ball(wide * 0.42, back + Vector3(wide * 0.6, -wide * 0.25, z * wide * 0.85), Palette.GOLD, Vector3(1.1, 1.0, 0.45), 8)
			k.cone(wide * 0.16, 0.0, wide * 0.5, back + Vector3(wide * 0.6, 0, z * wide * 1.05), Palette.GOLD, 5, Vector3(z * 0.8, 0, 0))
	k.part(0)


## Machines get shields, then flags, then gold.
static func _trim(k: MeshKit, kind: String, level: int) -> void:
	var s := 0.8 if kind == "my_ram" else 1.0
	k.part(0)
	for z: float in [1.0, -1.0]:
		for x: float in [-0.12, 0.12]:
			_shield(k, Vector3(x * s, 0.21 * s, z * 0.235 * s), Vector3(0, 0, z), 0.13 * s, RED if (x > 0) == (z > 0) else BANNER)
	if level >= 2:
		for z: float in [1.0, -1.0]:
			_pennant(k, Vector3(-0.27 * s, 0.2 * s, z * 0.2 * s), 0.62 * s, RED)
	if level >= 3:
		for z: float in [1.0, -1.0]:
			k.box(Vector3(0.66 * s, 0.035 * s, 0.035 * s), Vector3(0, 0.155 * s, z * 0.215 * s), Palette.GOLD)
			for x: float in [-0.33, 0.33]:
				k.ball(0.04 * s, Vector3(x * s, 0.155 * s, z * 0.215 * s), Palette.GOLD, Vector3.ONE, 7)
