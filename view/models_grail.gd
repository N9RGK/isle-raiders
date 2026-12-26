class_name GrailModels
extends RefCounted
## King Arthur, his people and his rams, the Black Baron's castle, and the Grail. Called from Models.get_mesh.

const DARK := Color("85809a")  # the Baron's stone
const DARKER := Color("6f698a")
const BLOOD := Color("b5343c")
const IVORY := Color("f7efdc")
const ROYAL := Color("d8434a")
const MAIL := Color("aeb6c4")
const IRON := Color("4a4860")
const KINDS := ["arthur", "kings_ram", "my_ram", "knight", "rider", "bowman", "black_knight", "gatekeeper", "black_baron", "ram_frame1", "ram_frame2", "ram_frame3", "ram_frame4",
	"king_tent", "castle_wall", "castle_tower", "castle_gate", "castle_keep", "our_tower", "grail_hall", "grail", "crown", "kings_banner", "kings_shield", "standing_stone", "knight_shield"]


static func make(k: MeshKit, what: String) -> void:
	match what:
		"arthur": _arthur(k)
		"kings_ram": _ram(k, 4, 1.25, ROYAL, IVORY)
		"my_ram": _ram(k, 4, 0.8, MeshKit.TINT, Color("e8d3ae"))
		"knight": _knight(k, 1.0, MAIL, BLOOD)
		"rider": _rider(k, 1.0, Color("9a7a68"), MAIL, BLOOD)
		"bowman": _bowman(k)
		"black_knight": _black_knight(k)
		"gatekeeper": _gatekeeper(k)
		"black_baron": _rider(k, 1.95, Color("5d5a80"), Color("7d7aa0"), BLOOD, true)
		"ram_frame1", "ram_frame2", "ram_frame3", "ram_frame4": _ram(k, int(what.right(1)), 1.3, ROYAL, IVORY)
		"king_tent": _pavilion(k)
		"castle_wall": _wall(k)
		"castle_tower": _tower(k, DARK, DARKER, BLOOD)
		"our_tower": _tower(k, Palette.STONE, Palette.STONE_DARK, Palette.GOLD)
		"castle_gate": _gate(k)
		"castle_keep": _keep(k, DARK, DARKER, BLOOD)
		"grail_hall": _keep(k, Palette.STONE, Palette.STONE_DARK, Palette.GOLD)
		"grail": _grail(k, 1.0)
		"crown": _crown(k, Vector3.ZERO, 0.2)
		"kings_banner": _standard(k)
		"kings_shield": _big_shield(k)
		"standing_stone":
			k.box(Vector3(0.15, 0.46, 0.1), Vector3(0, 0.22, 0), Palette.STONE_DARK.lightened(0.1), Vector3(0.06, 0, 0.08))
			k.ball(0.07, Vector3(0.02, 0.43, 0), Palette.LEAF_LIGHT, Vector3(1.0, 0.35, 0.8), 6)
			k.box(Vector3(0.12, 0.12, 0.12), Vector3(0.17, 0.04, 0.1), Palette.STONE_DARK, Vector3(0, 0.6, 0.2))
		"knight_shield":
			k.box(Vector3(0.03, 0.2, 0.17), Vector3(0, 0.1, 0), ROYAL.darkened(0.1), Vector3(0, 0, 0.5))
			k.box(Vector3(0.034, 0.2, 0.035), Vector3(0, 0.1, 0), IVORY, Vector3(0, 0, 0.5))


# ---------------------------------------------------------------- people

static func _crown(k: MeshKit, at: Vector3, wide: float) -> void:
	k.cone(wide, wide * 1.08, wide * 0.55, at + Vector3(0, wide * 0.28, 0), Palette.GOLD, 10)
	for i in 6:
		var a := i * TAU / 6.0
		var way := Vector3(cos(a), 0, sin(a))
		k.cone(wide * 0.26, 0.0, wide * 0.7, at + way * wide * 0.95 + Vector3(0, wide * 0.85, 0), Palette.GOLD, 4)
		k.ball(wide * 0.12, at + way * wide * 0.98 + Vector3(0, wide * 1.22, 0), Palette.GOLD.lightened(0.4), Vector3.ONE, 5)
		k.ball(wide * 0.14, at + way * wide * 1.02 + Vector3(0, wide * 0.28, 0), ROYAL if i % 2 else Palette.CRYSTAL, Vector3.ONE, 6)


## Feet, legs, a body and a helmet. Legs are parts 1 and 2.
static func _body(k: MeshKit, armor: Color, cloth: Color) -> void:
	k.part(1, 0.13).box(Vector3(0.06, 0.13, 0.055), Vector3(0, 0.065, 0.045), armor.darkened(0.15))
	k.part(2, 0.13).box(Vector3(0.06, 0.13, 0.055), Vector3(0, 0.065, -0.045), armor.darkened(0.15))
	k.part(0).cone(0.11, 0.075, 0.2, Vector3(0, 0.215, 0), cloth, 10)
	k.cone(0.08, 0.06, 0.08, Vector3(0, 0.31, 0), armor, 10)
	k.cone(0.094, 0.092, 0.028, Vector3(0, 0.2, 0), Palette.WOOD_DARK, 10)
	for z: float in [0.085, -0.085]:
		k.ball(0.042, Vector3(0, 0.305, z), armor, Vector3(1.1, 0.8, 1), 8)


static func _helm(k: MeshKit, armor: Color, plume: Color) -> void:
	k.cone(0.068, 0.064, 0.1, Vector3(0.005, 0.385, 0), armor, 10)
	k.ball(0.065, Vector3(0.005, 0.432, 0), armor, Vector3(1, 0.7, 1), 10)
	k.box(Vector3(0.02, 0.016, 0.092), Vector3(0.064, 0.4, 0), Palette.INK)
	k.box(Vector3(0.016, 0.075, 0.014), Vector3(0.071, 0.375, 0), armor.lightened(0.3))
	for i in 4:  # a plume that bends back
		k.ball(0.032 - i * 0.003, Vector3(-0.01 - i * 0.03, 0.5 - i * i * 0.007, 0), plume, Vector3(1, 1.1, 0.7), 6)


static func _sword(k: MeshKit, long: float, blade: Color) -> void:
	k.part(3, 0.29).box(Vector3(0.04, 0.12, 0.04), Vector3(0.02, 0.235, 0.115), MAIL)
	k.box(Vector3(long, 0.032, 0.012), Vector3(0.06 + long / 2.0, 0.185, 0.115), blade)
	k.cone(0.017, 0.0, 0.05, Vector3(0.083 + long, 0.185, 0.115), blade, 4, Vector3(0, 0, -PI / 2))
	k.box(Vector3(0.02, 0.09, 0.03), Vector3(0.055, 0.185, 0.115), Palette.GOLD)
	k.part(0)


static func _knight(k: MeshKit, s: float, armor: Color, cloth: Color) -> void:
	k.size = s
	_body(k, armor, cloth)
	_helm(k, armor, cloth)
	_sword(k, 0.19, Palette.STEEL)
	k.part(4, 0.28).box(Vector3(0.026, 0.17, 0.14), Vector3(0.1, 0.23, -0.085), IRON)
	k.cone(0.07, 0.0, 0.09, Vector3(0.1, 0.105, -0.085), IRON, 4, Vector3(PI, PI / 4, 0))
	k.box(Vector3(0.03, 0.14, 0.03), Vector3(0.103, 0.23, -0.085), cloth)
	k.box(Vector3(0.03, 0.03, 0.12), Vector3(0.103, 0.25, -0.085), cloth)
	k.part(0)
	k.size = 1.0


static func _bowman(k: MeshKit) -> void:
	Models._person(k, IRON, Palette.SKIN, Palette.INK)
	k.cone(0.08, 0.0, 0.15, Vector3(-0.015, 0.41, 0), BLOOD, 8, Vector3(0, 0, 0.18))
	k.part(3, 0.25).box(Vector3(0.03, 0.12, 0.03), Vector3(0, 0.2, 0.09), IRON)
	k.box(Vector3(0.13, 0.02, 0.02), Vector3(0.05, 0.13, 0.09), Palette.THATCH, Vector3(0, 0, 0.35))
	k.box(Vector3(0.13, 0.02, 0.02), Vector3(-0.05, 0.13, 0.09), Palette.THATCH, Vector3(0, 0, -0.35))


static func _arthur(k: MeshKit) -> void:
	k.size = 1.6
	_body(k, Palette.STEEL.lightened(0.25), IVORY)
	k.box(Vector3(0.012, 0.13, 0.05), Vector3(0.098, 0.235, 0), ROYAL, Vector3(0, 0, 0.17))  # a cross on his chest
	k.box(Vector3(0.012, 0.03, 0.12), Vector3(0.094, 0.26, 0), ROYAL, Vector3(0, 0, 0.17))
	k.box(Vector3(0.022, 0.27, 0.19), Vector3(-0.115, 0.2, 0), ROYAL, Vector3(0, 0, -0.16))  # a cape
	k.box(Vector3(0.05, 0.045, 0.17), Vector3(-0.055, 0.335, 0), Color.WHITE)
	k.ball(0.065, Vector3(0.005, 0.385, 0), Palette.SKIN, Vector3.ONE, 10)
	k.ball(0.06, Vector3(0.028, 0.35, 0), Color("efe6da"), Vector3(0.9, 1.0, 1.0), 9)  # a white beard
	k.cone(0.0, 0.04, 0.08, Vector3(0.05, 0.3, 0), Color("efe6da"), 7)
	k.ball(0.066, Vector3(-0.018, 0.395, 0), Color("efe6da"), Vector3(0.9, 1.0, 1.08), 9)
	Models._eyes(k, Vector3(0.062, 0.4, 0), 0.024, 0.01)
	_crown(k, Vector3(0, 0.425, 0), 0.062)
	_sword(k, 0.27, Color("dffcff"))  # Excalibur
	k.size = 1.0


static func _black_knight(k: MeshKit) -> void:
	k.size = 2.5
	_body(k, Color("77749a"), Color("55527a"))
	_helm(k, Color("77749a"), BLOOD)
	for z: float in [1.0, -1.0]:
		k.cone(0.02, 0.0, 0.13, Vector3(0, 0.5, 0.06 * z), Palette.CHALK, 6, Vector3(z * 0.6, 0, 0))
		k.cone(0.02, 0.0, 0.07, Vector3(0, 0.35, 0.095 * z), Palette.STEEL, 5, Vector3(z * 0.5, 0, 0))
		k.ball(0.011, Vector3(0.068, 0.4, 0.022 * z), Palette.FOE_GLOW, Vector3.ONE, 5)
	k.box(Vector3(0.02, 0.26, 0.17), Vector3(-0.115, 0.19, 0), BLOOD.darkened(0.2), Vector3(0, 0, -0.16))
	_sword(k, 0.32, Palette.STEEL)
	k.part(4, 0.28).cone(0.1, 0.1, 0.025, Vector3(0.1, 0.23, -0.09), Color("66638a"), 10, Vector3(0, 0, PI / 2))
	k.cone(0.035, 0.0, 0.06, Vector3(0.13, 0.23, -0.09), Palette.STEEL, 6, Vector3(0, 0, -PI / 2))
	k.part(0)
	k.size = 1.0


## As big as the door he guards. In fact he carries one of its doors.
static func _gatekeeper(k: MeshKit) -> void:
	k.size = 3.6
	_body(k, DARKER, IRON)
	k.cone(0.12, 0.1, 0.12, Vector3(0, 0.27, 0), DARKER, 10)
	for z: float in [0.105, -0.105]:
		k.ball(0.058, Vector3(0, 0.32, z), DARKER.lightened(0.1), Vector3(1, 0.85, 1), 8)
	k.cone(0.062, 0.058, 0.1, Vector3(0.01, 0.375, 0), DARKER.lightened(0.15), 8)
	k.cone(0.07, 0.03, 0.03, Vector3(0.01, 0.438, 0), IRON, 8)
	for i in 4:  # bars for a face
		k.box(Vector3(0.012, 0.08, 0.01), Vector3(0.072, 0.375, -0.033 + i * 0.022), Palette.INK)
	for z: float in [0.02, -0.02]:
		k.ball(0.01, Vector3(0.066, 0.395, z), Palette.EMBER, Vector3.ONE, 5)
	k.cone(0.035, 0.035, 0.008, Vector3(0.1, 0.19, 0.03), Palette.GOLD, 9, Vector3(0, 0, PI / 2))  # his keys
	for i in 3:
		k.box(Vector3(0.008, 0.055, 0.014), Vector3(0.105, 0.145, 0.01 + i * 0.022), Palette.GOLD, Vector3((i - 1) * 0.4, 0, 0))
	k.part(4, 0.3).box(Vector3(0.035, 0.34, 0.2), Vector3(0.12, 0.22, -0.13), Palette.WOOD)
	for y: float in [0.1, 0.22, 0.34]:
		k.box(Vector3(0.042, 0.022, 0.205), Vector3(0.12, y, -0.13), IRON)
	k.ball(0.018, Vector3(0.145, 0.22, -0.07), Palette.GOLD, Vector3.ONE, 6)
	k.part(3, 0.3).box(Vector3(0.05, 0.13, 0.05), Vector3(0.02, 0.24, 0.13), DARKER)
	k.box(Vector3(0.3, 0.025, 0.025), Vector3(0.16, 0.185, 0.13), Palette.WOOD_DARK)
	k.ball(0.058, Vector3(0.32, 0.185, 0.13), Palette.STEEL, Vector3.ONE, 8)
	for i in 5:
		var a := i * TAU / 5.0
		k.cone(0.014, 0.0, 0.045, Vector3(0.32, 0.185 + cos(a) * 0.065, 0.13 + sin(a) * 0.065), Palette.STEEL, 4, Vector3(a, 0, 0))
	k.part(0)
	k.size = 1.0


## A knight on a horse with a long lance. The Baron is the same, only much worse.
static func _rider(k: MeshKit, s: float, coat: Color, armor: Color, cloth: Color, baron := false) -> void:
	k.size = s * 1.1
	for x: float in [0.12, -0.12]:
		for z: float in [0.05, -0.05]:
			k.part(1 if (x > 0) == (z > 0) else 2, 0.2).cone(0.026, 0.021, 0.2, Vector3(x, 0.1, z), coat, 6)
			k.cone(0.03, 0.026, 0.035, Vector3(x, 0.018, z), Palette.INK, 6)
	k.part(0).ball(0.1, Vector3(0, 0.255, 0), coat, Vector3(1.75, 0.95, 0.9), 11)
	k.cone(0.062, 0.045, 0.17, Vector3(0.18, 0.335, 0), coat, 8, Vector3(0, 0, -0.6))
	k.ball(0.052, Vector3(0.24, 0.41, 0), coat, Vector3(1.5, 0.95, 0.85), 9)
	k.ball(0.034, Vector3(0.3, 0.388, 0), coat.lightened(0.2), Vector3(1.1, 0.9, 0.95), 7)
	Models._eyes(k, Vector3(0.262, 0.43, 0), 0.036, 0.011)
	for z: float in [0.022, -0.022]:
		k.cone(0.015, 0.0, 0.05, Vector3(0.2, 0.468, z), coat, 4)
	for i in 5:
		k.ball(0.026, Vector3(0.195 - i * 0.026, 0.452 - i * 0.034, 0), Palette.INK if not baron else BLOOD, Vector3(1, 1.1, 0.5), 6)
	k.box(Vector3(0.21, 0.11, 0.2), Vector3(-0.02, 0.27, 0), cloth)  # a blanket down to its knees
	k.box(Vector3(0.23, 0.02, 0.205), Vector3(-0.02, 0.212, 0), Palette.GOLD)
	k.box(Vector3(0.07, 0.06, 0.1), Vector3(0.255, 0.445, 0), armor) if baron else k.box(Vector3(0.05, 0.02, 0.09), Vector3(0.25, 0.42, 0), cloth)
	k.part(4, 0.3).cone(0.03, 0.012, 0.2, Vector3(-0.21, 0.23, 0), Palette.INK, 6, Vector3(0, 0, -0.5))
	k.part(0).from(Vector3(-0.02, 0.19, 0))
	k.cone(0.075, 0.07, 0.14, Vector3(0, 0.22, 0), armor, 10)
	for z: float in [0.09, -0.09]:
		k.ball(0.04, Vector3(0, 0.29, z), armor.lightened(0.1), Vector3(1.1, 0.85, 1), 8)
		k.box(Vector3(0.045, 0.13, 0.04), Vector3(0.03, 0.1, z), armor.darkened(0.15), Vector3(0, 0, 0.3))
	_helm(k, armor, cloth)
	if baron:
		_crown(k, Vector3(0, 0.455, 0), 0.05)
		k.box(Vector3(0.02, 0.3, 0.2), Vector3(-0.11, 0.2, 0), cloth.darkened(0.15), Vector3(0, 0, -0.35))
		for z: float in [0.02, -0.02]:
			k.ball(0.011, Vector3(0.073, 0.4, z), Palette.EMBER, Vector3.ONE, 5)
	k.box(Vector3(0.62, 0.026, 0.026), Vector3(0.24, 0.23, 0.115), Palette.CHALK if not baron else Palette.INK)
	for i in 4:
		k.box(Vector3(0.05, 0.029, 0.029), Vector3(0.05 + i * 0.13, 0.23, 0.115), cloth)
	k.cone(0.05, 0.02, 0.07, Vector3(0.05, 0.23, 0.115), armor, 8, Vector3(0, 0, -PI / 2))
	k.cone(0.026, 0.0, 0.1, Vector3(0.6, 0.23, 0.115), Palette.STEEL, 6, Vector3(0, 0, -PI / 2))
	k.from(Vector3.ZERO)
	k.size = 1.0


# ---------------------------------------------------------------- rams

## steps: 1 wheels, 2 a frame, 3 a roof, 4 the log with its great ram's head. cloth and pale: the stripes on its roof.
static func _ram(k: MeshKit, steps: int, s: float, cloth: Color, pale: Color) -> void:
	k.size = s
	k.part(0)
	for z: float in [-0.17, 0.17]:
		k.box(Vector3(0.64, 0.05, 0.05), Vector3(0, 0.12, z), Models.PLANK_DARK)
		for x: float in [-0.2, 0.2]:
			Models._wheel(k, Vector3(x, 0.09, z * 1.28), 0.09)
	for x: float in [-0.27, 0.0, 0.27]:
		k.box(Vector3(0.05, 0.04, 0.36), Vector3(x, 0.135, 0), Models.PLANK)
	if steps == 1:  # what comes next lies beside it
		k.cone(0.07, 0.07, 0.55, Vector3(0.02, 0.07, 0.33), Models.PLANK, 8, Vector3(0, 0, -PI / 2))
	if steps >= 2:
		for z: float in [-0.17, 0.17]:
			for x: float in [-0.24, 0.24]:
				k.box(Vector3(0.045, 0.34, 0.045), Vector3(x, 0.3, z), Models.PLANK_DARK)
			k.box(Vector3(0.58, 0.04, 0.05), Vector3(0, 0.47, z), Models.PLANK_DARK)
	if steps == 2:
		k.cone(0.012, 0.012, 0.52, Vector3(0.34, 0.24, 0.1), Models.ROPE, 5, Vector3(0, 0, 0.3))
	if steps >= 3:
		for i in 5:  # a striped roof
			k.roof(Vector3(0.46, 0.21, 0.125), Vector3(-0.248 + i * 0.124, 0.585, 0), cloth if i % 2 == 0 else pale, Vector3(0, PI / 2, 0))
		k.box(Vector3(0.68, 0.03, 0.04), Vector3(0, 0.695, 0), Palette.GOLD)
		for x: float in [-0.34, 0.34]:
			k.ball(0.032, Vector3(x, 0.7, 0), Palette.GOLD, Vector3.ONE, 7)
	if steps >= 4:
		for x: float in [-0.16, 0.16]:
			for z: float in [-0.05, 0.05]:
				k.box(Vector3(0.012, 0.17, 0.012), Vector3(x, 0.39, z), Models.ROPE)
		k.part(8).cone(0.075, 0.08, 0.74, Vector3(0.08, 0.28, 0), Models.PLANK, 9, Vector3(0, 0, -PI / 2))
		for x: float in [-0.12, 0.1, 0.32]:
			k.cone(0.084, 0.084, 0.03, Vector3(x, 0.28, 0), Palette.STEEL.darkened(0.2), 9, Vector3(0, 0, -PI / 2))
		var wool := Color("f6e8cc")
		k.ball(0.115, Vector3(0.47, 0.3, 0), wool, Vector3(1.0, 1.05, 0.95), 10)  # a proper ram, horns and all
		k.cone(0.085, 0.055, 0.2, Vector3(0.575, 0.262, 0), wool.darkened(0.08), 9, Vector3(0, 0, -PI / 2 - 0.35))
		k.ball(0.05, Vector3(0.655, 0.232, 0), Color("c9a68c"), Vector3(0.7, 0.8, 1.0), 8)
		for side: float in [1.0, -1.0]:
			for i in 10:  # horns that curl back, down and round
				var a := 1.9 - i * 0.52
				var r := 0.125 - i * 0.0075
				k.ball(0.043 - i * 0.0026, Vector3(0.45 - cos(a) * r * 0.9, 0.315 + sin(a) * r, side * (0.105 + i * 0.006)), Palette.GOLD if i % 2 else Palette.GOLD.darkened(0.16), Vector3.ONE, 7)
			k.ball(0.017, Vector3(0.553, 0.332, side * 0.062), Palette.INK, Vector3.ONE, 6)
		k.part(0)
	k.size = 1.0


# ---------------------------------------------------------------- buildings

static func _pavilion(k: MeshKit) -> void:
	for i in 12:
		var a := (i + 0.5) * TAU / 12.0
		k.box(Vector3(0.02, 0.4, 0.2), Vector3(cos(a) * 0.37, 0.2, sin(a) * 0.37), ROYAL if i % 2 else IVORY, Vector3(0, -a, 0))
		var out := Vector3(cos(a), 0, sin(a))
		k.quad(out.rotated(Vector3.UP, 0.262) * 0.42 + Vector3(0, 0.39, 0), Vector3(0, 0.78, 0), Vector3(0, 0.78, 0), out.rotated(Vector3.UP, -0.262) * 0.42 + Vector3(0, 0.39, 0), IVORY if i % 2 else ROYAL)
		k.quad(out.rotated(Vector3.UP, -0.262) * 0.42 + Vector3(0, 0.39, 0), Vector3(0, 0.78, 0), Vector3(0, 0.78, 0), out.rotated(Vector3.UP, 0.262) * 0.42 + Vector3(0, 0.39, 0), IVORY if i % 2 else ROYAL)
		k.box(Vector3(0.02, 0.07, 0.17), out * 0.41 + Vector3(0, 0.36, 0), Palette.GOLD, Vector3(0, -a, 0))
	k.box(Vector3(0.03, 0.27, 0.16), Vector3(0.362, 0.135, 0), Palette.INK)
	k.cone(0.014, 0.012, 0.3, Vector3(0, 0.88, 0), Palette.WOOD_DARK, 5)
	k.ball(0.035, Vector3(0, 1.04, 0), Palette.GOLD, Vector3.ONE, 7)
	k.box(Vector3(0.2, 0.1, 0.012), Vector3(0.11, 0.96, 0), ROYAL)


static func _battlements(k: MeshKit, half: float, y: float, color: Color, count := 5) -> void:
	for i in count:
		var along := lerpf(-half, half, i / float(count - 1))
		for side: float in [-half, half]:
			k.box(Vector3(0.12, 0.13, 0.08), Vector3(along, y, side), color)
			k.box(Vector3(0.08, 0.13, 0.12), Vector3(side, y, along), color)


static func _wall(k: MeshKit) -> void:
	k.box(Vector3(1.0, 0.78, 1.0), Vector3(0, 0.39, 0), DARK)
	k.box(Vector3(1.04, 0.1, 1.04), Vector3(0, 0.05, 0), DARKER)
	k.box(Vector3(1.03, 0.05, 1.03), Vector3(0, 0.74, 0), DARKER)
	_battlements(k, 0.45, 0.84, DARK.lightened(0.12), 4)
	for i in 7:  # a few stones that stand out
		var a := i * 2.4
		for side: float in [1.0, -1.0]:
			k.box(Vector3(0.17, 0.09, 0.02), Vector3(sin(a) * 0.36, 0.2 + (i % 4) * 0.13, 0.5 * side), DARK.darkened(0.08) if i % 2 else DARK.lightened(0.08))
			k.box(Vector3(0.02, 0.09, 0.17), Vector3(0.5 * side, 0.2 + (i % 4) * 0.13, cos(a) * 0.36), DARK.darkened(0.08) if i % 2 else DARK.lightened(0.08))


static func _tower(k: MeshKit, stone: Color, dark: Color, cloth: Color) -> void:
	k.cone(0.52, 0.46, 1.12, Vector3(0, 0.56, 0), stone, 14)
	k.cone(0.55, 0.53, 0.12, Vector3(0, 0.06, 0), dark, 14)
	k.cone(0.46, 0.56, 0.14, Vector3(0, 1.16, 0), dark, 14)
	for i in 10:
		var a := i * TAU / 10.0
		k.box(Vector3(0.08, 0.15, 0.15), Vector3(cos(a) * 0.5, 1.29, sin(a) * 0.5), stone.lightened(0.12), Vector3(0, -a, 0))
	for i in 4:
		var a := i * TAU / 4.0 + PI / 4.0
		var way := Vector3(cos(a), 0, sin(a))
		k.box(Vector3(0.03, 0.18, 0.06), way * 0.485 + Vector3(0, 0.82, 0), Palette.INK, Vector3(0, -a, 0))
	for i in 4:
		var a := i * TAU / 4.0
		var way := Vector3(cos(a), 0, sin(a))
		k.box(Vector3(0.02, 0.42, 0.18), way * 0.505 + Vector3(0, 0.8, 0), cloth, Vector3(0, -a, 0))
		k.box(Vector3(0.026, 0.03, 0.22), way * 0.505 + Vector3(0, 1.01, 0), Palette.GOLD, Vector3(0, -a, 0))


static func _gate(k: MeshKit) -> void:
	for x: float in [-0.4, 0.4]:
		k.cone(0.2, 0.17, 1.15, Vector3(x, 0.575, 0), DARK, 10)
		k.cone(0.17, 0.22, 0.1, Vector3(x, 1.19, 0), DARKER, 10)
		k.cone(0.21, 0.0, 0.34, Vector3(x, 1.41, 0), BLOOD, 10)
		k.ball(0.03, Vector3(x, 1.59, 0), Palette.GOLD, Vector3.ONE, 6)
	k.box(Vector3(0.7, 0.3, 0.6), Vector3(0, 0.92, 0), DARK)
	for i in 4:
		for side: float in [-0.27, 0.27]:
			k.box(Vector3(0.1, 0.11, 0.07), Vector3(-0.24 + i * 0.16, 1.12, side), DARK.lightened(0.12))
	for side: float in [1.0, -1.0]:  # great doors, front and back
		for i in 6:
			k.box(Vector3(0.095, 0.78, 0.05), Vector3(-0.245 + i * 0.098, 0.39, 0.24 * side), Palette.WOOD if i % 2 else Palette.WOOD.lightened(0.13))
		for y: float in [0.18, 0.42, 0.66]:
			k.box(Vector3(0.6, 0.05, 0.07), Vector3(0, y, 0.245 * side), IRON)
			for i in 4:
				k.ball(0.024, Vector3(-0.22 + i * 0.147, y, 0.285 * side), Palette.STEEL, Vector3.ONE, 5)
		for x: float in [-0.08, 0.08]:
			k.cone(0.05, 0.05, 0.02, Vector3(x, 0.52, 0.29 * side), Palette.GOLD, 9, Vector3(PI / 2, 0, 0))
		k.box(Vector3(0.24, 0.22, 0.03), Vector3(0, 0.95, 0.31 * side), BLOOD)
		k.ball(0.06, Vector3(0, 0.97, 0.325 * side), Palette.INK, Vector3(1, 1, 0.4), 7)  # his crest: a black horned helm
		for z: float in [-0.05, 0.05]:
			k.cone(0.018, 0.0, 0.08, Vector3(z, 1.02, 0.33 * side), Palette.INK, 4, Vector3(0, 0, -z * 9.0))


static func _keep(k: MeshKit, stone: Color, dark: Color, cloth: Color) -> void:
	k.box(Vector3(1.1, 0.12, 1.1), Vector3(0, 0.06, 0), dark)
	k.box(Vector3(0.94, 1.05, 0.94), Vector3(0, 0.6, 0), stone)
	k.box(Vector3(1.0, 0.08, 1.0), Vector3(0, 1.12, 0), dark)
	_battlements(k, 0.46, 1.22, stone.lightened(0.12), 5)
	k.box(Vector3(0.6, 0.5, 0.6), Vector3(0, 1.38, 0), stone)
	_battlements(k, 0.29, 1.67, stone.lightened(0.12), 4)
	k.cone(0.44, 0.0, 0.55, Vector3(0, 1.93, 0), cloth, 4, Vector3(0, PI / 4, 0))
	k.ball(0.05, Vector3(0, 2.22, 0), Palette.GOLD, Vector3.ONE, 7)
	for x: float in [-0.47, 0.47]:
		for z: float in [-0.47, 0.47]:
			k.cone(0.13, 0.115, 1.45, Vector3(x, 0.72, z), stone, 9)
			k.cone(0.16, 0.0, 0.32, Vector3(x, 1.6, z), cloth, 9)
	for i in 4:
		var a := i * PI / 2.0
		var turn := Vector3(0, -a, 0)
		var way := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a))
		k.box(Vector3(0.06, 0.56, 0.42), way * 0.475 + Vector3(0, 0.32, 0), dark, turn)
		k.box(Vector3(0.07, 0.48, 0.32), way * 0.48 + Vector3(0, 0.28, 0), Palette.WOOD_DARK, turn)
		for y: float in [0.16, 0.38]:
			k.box(Vector3(0.08, 0.03, 0.33), way * 0.482 + Vector3(0, y, 0), Palette.GOLD, turn)
		for s: float in [-0.28, 0.28]:
			k.box(Vector3(0.03, 0.2, 0.09), way * 0.475 + side * s + Vector3(0, 0.78, 0), Palette.GOLD.lightened(0.2), turn)  # something shines in there
		k.box(Vector3(0.03, 0.2, 0.09), way * 0.305 + Vector3(0, 1.42, 0), Palette.GOLD.lightened(0.2), turn)
		k.box(Vector3(0.02, 0.3, 0.2), way * 0.485 + Vector3(0, 0.86, 0), cloth, turn)


static func _grail(k: MeshKit, s: float) -> void:
	k.size = s
	k.cone(0.13, 0.07, 0.05, Vector3(0, 0.025, 0), Palette.GOLD, 14)
	k.cone(0.045, 0.03, 0.18, Vector3(0, 0.13, 0), Palette.GOLD, 10)
	k.ball(0.052, Vector3(0, 0.15, 0), Palette.GOLD.lightened(0.25), Vector3(1, 0.7, 1), 9)
	k.cone(0.05, 0.16, 0.2, Vector3(0, 0.31, 0), Palette.GOLD, 14)
	k.cone(0.172, 0.172, 0.035, Vector3(0, 0.41, 0), Palette.GOLD.lightened(0.35), 14)
	k.cone(0.14, 0.14, 0.01, Vector3(0, 0.43, 0), Color("fffbe0"), 14)
	for i in 6:
		var a := i * TAU / 6.0
		k.ball(0.024, Vector3(cos(a) * 0.125, 0.33, sin(a) * 0.125), [ROYAL, Palette.CRYSTAL, Color("6f8cf0")][i % 3], Vector3.ONE, 6)
	k.size = 1.0


static func _standard(k: MeshKit) -> void:
	var turn := Vector3(0, PI / 4.0, 0)
	k.cone(0.018, 0.018, 0.62, Vector3(-0.16, 0.31, 0.16), Palette.WOOD_DARK, 6)
	k.ball(0.035, Vector3(-0.16, 0.64, 0.16), Palette.GOLD, Vector3.ONE, 7)
	k.box(Vector3(0.38, 0.3, 0.02), Vector3(-0.02, 0.44, 0.02), IVORY, turn)
	k.box(Vector3(0.38, 0.07, 0.03), Vector3(-0.02, 0.44, 0.02), ROYAL, turn)
	k.box(Vector3(0.07, 0.3, 0.03), Vector3(-0.02, 0.44, 0.02), ROYAL, turn)


static func _big_shield(k: MeshKit) -> void:
	var turn := Vector3(0, PI / 4.0, 0)
	k.box(Vector3(0.34, 0.3, 0.04), Vector3(0, 0.36, 0), ROYAL, turn)
	k.box(Vector3(0.24, 0.24, 0.038), Vector3(0, 0.21, 0), ROYAL, Vector3(0, PI / 4.0, PI / 4.0))
	k.box(Vector3(0.36, 0.05, 0.05), Vector3(0, 0.5, 0), Palette.GOLD, turn)
	_crown(k, Vector3(0.05, 0.3, 0.05), 0.075)
