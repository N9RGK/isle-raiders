class_name Models
extends RefCounted
## Every model in the game, built from simple shapes. No model files to lose or license.

static var _cache := {}

## Buildings with a little wall of their own, and how far out it stands. Walls next to them join on.
const WALLED := {"crossbow_tower": 0.35, "crossbow_castle": 0.42, "crystal_tower": 0.35, "star_tower": 0.42, "crossbow_tower+": 0.35, "crystal_tower+": 0.35, "hall": 0.42, "stronghold": 0.44}

## Floating stones: [place, size]. Beams start from these.
const GEMS := {
	"mage_tower": [[Vector3(0.03, 1.5, 0), 0.6]],
	"mage_tower+": [[Vector3(0.03, 1.55, 0), 0.75]],
	"crystal_tower": [[Vector3(0, 1.6, 0), 1.1]],
	"crystal_tower+": [[Vector3(0, 1.72, 0), 1.25], [Vector3(0.26, 1.4, 0.16), 0.65]],
	"keep3": [[Vector3(0, 2.72, -0.1), 1.0]],
	"keep4": [[Vector3(0, 3.02, -0.1), 1.3]],
	"great_crystal2": [[Vector3(0, 1.5, 0), 0.7]],
	"great_crystal3": [[Vector3(0, 1.66, 0), 0.8], [Vector3(0.36, 0.95, 0), 0.5]],
	"great_crystal4": [[Vector3(0, 1.85, 0), 1.2], [Vector3(0.38, 1.0, 0.2), 0.7], [Vector3(-0.38, 1.0, 0.2), 0.7], [Vector3(0, 1.0, -0.42), 0.7]],
	"star_tower": [[Vector3(0, 2.05, 0), 1.35], [Vector3(0.34, 1.75, 0.2), 0.7], [Vector3(-0.34, 1.75, -0.2), 0.7]],
}


## Trebuchets have an arm that swings about this point: [height, how long the throwing end is].
const ARMS := {"trebuchet+": [0.86, 0.77], "great_trebuchet+": [1.199, 0.91], "trebuchet": [0.86, 0.77], "great_trebuchet": [1.199, 0.91], "comet_trebuchet": [1.375, 0.96]}
const ARM_REST := 3.62
const ARM_THROWN := 1.0

## Where flags wave on the halls at home.
const FLAGS := {
	"keep1": [Vector3(-0.1, 0.92, -0.42)],
	"landed_ship": [Vector3(0.05, 1.45, 0)],
	"landed_ship2": [Vector3(0.06, 1.77, 0)],
	"landed_ship3": [Vector3(0.07, 2.08, 0), Vector3(-0.72, 1.75, 0)],
	"war_camp": [Vector3(-0.3, 1.1, -0.3)],
	"captured_fort": [Vector3(-0.36, 1.25, -0.36), Vector3(0.36, 1.25, 0.36)],
	"keep2": [Vector3(0, 1.4, -0.16)],
	"keep3": [Vector3(-0.41, 1.42, -0.41), Vector3(0.41, 1.42, -0.41)],
	"keep4": [Vector3(-0.43, 1.8, -0.43), Vector3(0.43, 1.8, -0.43), Vector3(-0.43, 1.8, 0.43), Vector3(0.43, 1.8, 0.43)],
}


static func get_mesh(key: String) -> ArrayMesh:
	if not _cache.has(key):
		var k := MeshKit.new()
		# Walls join their neighbours: "wall:5" has arms toward directions 0 and 2 (bits 1 and 4).
		var parts := key.split(":")
		var arms := int(parts[1]) if parts.size() > 1 else (0 if parts[0] in WALLED else 5)
		if parts[0] in WALLED and arms > 0:  # reach out to the walls next door
			_stone_arms(k, arms, WALLED[parts[0]])
		var plus := parts[0].ends_with("+")
		match parts[0].trim_suffix("+"):
			"rampart": PlusModels.rampart(k, arms)
			"wall": _plain_wall(k, arms)
			"stone_wall": _archer_wall(k, arms)
			"gatehouse": _gatehouse(k, arms, false)
			"great_gatehouse": _gatehouse(k, arms, true)
			"guard": _guard(k)
			"archer": _archer(k)
			"raider": _raider(k)
			"rat": _rat(k)
			"sheep": _sheep(k)
			"mage": _mage(k)
			"spellbook": _spellbook(k)
			"empty_armor": _empty_armor(k)
			"golem": _golem(k, 1.0)
			"great_golem": _golem(k, 1.75, true)
			"pebble": _pebble(k)
			"husher": _husher(k, 1.0)
			"great_hush": _husher(k, 3.1, true)
			"great_crystal1", "great_crystal2", "great_crystal3", "great_crystal4": _great_crystal(k, int(parts[0].right(1)))
			"book_pile": _book_pile(k)
			"crystal_bits": _crystal_bits(k, 1.0)
			"tall_crystal": _crystal_bits(k, 3.2)
			"arch": _arch(k)
			"woolly": _woolly(k)
			"false_sheep": _false_sheep(k)
			"wolf": _wolf(k)
			"rustler": _rustler(k)
			"shear_terror": _shear_terror(k)
			"big_bad_wolf": _big_bad_wolf(k)
			"great_barn": _barn(k)
			"fold1": _fold(k, 1)
			"fold2": _fold(k, 2)
			"fold3": _fold(k, 3)
			"meadow_flag": _meadow_flag(k)
			"daisies": _daisies(k)
			"wool_pile": _wool_pile(k)
			"cow": _cow(k)
			"dog": _dog(k)
			"cat": _cat(k)
			"bear": _bear(k)
			"owl": _owl(k)
			"bunny": _bunny(k)
			"fairy_fox": _fairy_fox(k)
			"thornling": _thornling(k)
			"puffcap": _puffcap(k)
			"wisp": _wisp(k)
			"roller": _roller(k)
			"bramble": _bramble(k)
			"toad_baron": _toad_baron(k)
			"trickster": _trickster(k)
			"bramble_king": _bramble_king(k)
			"great_tree": _great_tree(k)
			"fox_den": _fox_den(k)
			"burrow": _burrow(k)
			"magic_door": _magic_door(k)
			"mushroom": _mushroom(k, 1.0, Palette.PLAYERS[4])
			"great_mushroom": _mushroom(k, 3.6, Color("8a5fd0"))
			"fairy_tree": _fairy_tree(k)
			"glow_flower": _glow_flower(k)
			"field1", "field2", "field3", "field4": _field(k, int(parts[0].right(1)))
			"crop1", "crop2", "crop3", "crop4": _crop(k, int(parts[0].right(1)), int(parts[1]) if parts.size() > 1 else 0)
			"crow": _crow(k)
			"raccoon": _raccoon(k, false)
			"raccoon_boss": _raccoon(k, true)
			"goat": _goat(k)
			"hog": _hog(k)
			"gobbler": _gobbler(k)
			"haystack": _haystack(k)
			"farm_fence": _farm_fence(k)
			"old_hall": _old_hall(k)
			"keep_wall": _archer_wall(k, arms)
			"keep_tower": _turret(k, k, k, Vector3.ZERO, 0.3, 0.86, 0.0)
			"keep_ruin": _keep_ruin(k)
			"ladder": _ladder_man(k)
			"hammerer": _hammerer(k)
			"siege_tower": _siege_tower(k)
			"wall_breaker": _wall_breaker(k)
			"warlord": _warlord(k)
			"crenellator": _crenellator(k)
			"wild_kraken": _kraken(k, Color("f2b8a6"))
			"tame_kraken": _kraken(k, MeshKit.TINT)
			"tentacle": _tentacle(k, Color("e88f7c"))
			"my_tentacle": _tentacle(k, MeshKit.TINT)
			"boat_bow": _boat_half(k, 1.0)
			"boat_stern": _boat_half(k, -1.0)
			"wrecker": _wrecker(k)
			"diver": _diver(k)
			"hooker": _hooker(k)
			"crab_rider": _crab_rider(k)
			"horn_breaker": _horn_breaker(k)
			"old_pincher": _crab(k, 3.4, Color("e07a5a"))
			"chain_captain": _chain_captain(k)
			"wreck_queen": _queen_ship(k)
			"foghorn": _foghorn(k)
			"mast": _old_mast(k)
			"wreck_plank": _wreck_plank(k)
			"kraken_cage": _kraken_cage(k)
			"hill_giant": _giant(k, Color("a9c178"))
			"my_giant": _giant(k, MeshKit.TINT)
			"zombie": _zombie(k, Color("93a8cc"))
			"soggy": _zombie(k, Color("7fbcc0"), "weed")
			"digger": _zombie(k, Color("cba676"), "spade")
			"bone_thrower": _zombie(k, Color("c09aca"), "bones")
			"wheelbarrow": _wheelbarrow(k)
			"gravedigger": _gravedigger(k)
			"bell_ringer": _bell_ringer(k)
			"giant_hill": _giant_hill(k)
			"beehive": _beehive(k)
			"scarecrow": _scarecrow(k)
			"sprinkler": _sprinkler(k)
			"compost": _compost(k)
			"garden_gate": _garden_gate(k)
			"gravestone": _gravestone(k)
			"stump": _stump(k)
			"broken_fence": _broken_fence(k)
			"old_urn": _old_urn(k)
			"bare_tree": _bare_tree(k)
			"old_lantern": _old_lantern(k)
			"footprint": _footprint(k)
			"house": _house(k)
			"stone_house": _stone_house(k)
			"hall": _hall(k)
			"tower": _rock_tower(k)
			"arrow_tower": _arrow_tower(k)
			"crossbow_tower": _crossbow_tower(k)
			"crossbow_castle": _crossbow_castle(k)
			"mage_tower": _mage_tower(k)
			"crystal_tower": _crystal_tower(k)
			"star_tower": _star_tower(k)
			"forge": _forge(k)
			"witch": _witch(k)
			"shield": _shield_raider(k)
			"brute": _brute(k, 1.0)
			"captain", "giant": _brute(k, 1.5)
			"rat_king":
				_rat(k)
				k.part(0).cone(0.034, 0.042, 0.022, Vector3(0.062, 0.148, 0), Palette.GOLD, 7)
				for i in 5:
					k.cone(0.009, 0.0, 0.028, Vector3(0.062 + cos(i * TAU / 5) * 0.034, 0.17, sin(i * TAU / 5) * 0.034), Palette.GOLD, 4)
			"witch_queen":
				_witch(k)
				k.part(0).cone(0.092, 0.082, 0.03, Vector3(0, 0.42, 0), Palette.GOLD, 9)
				k.ball(0.05, Vector3(0.05, 0.43, 0.11), Palette.CRYSTAL, Vector3.ONE, 8)
				k.cone(0.17, 0.09, 0.22, Vector3(-0.03, 0.17, 0), Palette.MAGE.darkened(0.3), 8)
			"thrower": _thrower(k)
			"crossbow": _crossbow(k, Vector3.ZERO, 0.0, 1.8)
			"small_crossbow": _crossbow(k, Vector3.ZERO, 0.0, 1.3)
			"dragon": _dragon(k)
			"dragon_nest": _dragon_nest(k)
			"stronghold": _stronghold(k)
			"sentry": _sentry(k)
			"spear": _spear(k)
			"keep1": _keep(k, 1, "stone" if parts.size() < 2 else parts[1])
			"keep2": _keep(k, 2, "stone" if parts.size() < 2 else parts[1])
			"keep3": _keep(k, 3, "stone" if parts.size() < 2 else parts[1])
			"keep4": _keep(k, 4, "stone" if parts.size() < 2 else parts[1])
			"mine4": _mine(k, 4)
			"farm4": _farm(k, 4)
			"mine1": _mine(k, 1)
			"mine2": _mine(k, 2)
			"mine3": _mine(k, 3)
			"farm1": _farm(k, 1)
			"farm2": _farm(k, 2)
			"farm3": _farm(k, 3)
			"cottage": _cottage(k)
			"healer": _healer(k)
			"my_boat": _my_boat(k)
			"star_heart": _star_heart(k)
			"chest": _chest(k)
			"pic_sword", "pic_axe", "pic_shield", "pic_boots", "pic_fire", "pic_horn", "pic_friends", "pic_sea", "pic_land", "pic_hill", "pic_peak", "pic_slope", "pic_map", "pic_heart", "pic_bow", "pic_staff", "pic_up": _picture(k, parts[0])
			"boat": _boat(k)
			"hunter": _hunter(k)
			"thief": _thief(k)
			"netter": _netter(k)
			"trapper": _big_hunter(k, 1.0, "club")
			"harpooner": _big_hunter(k, 1.4, "harpoon")
			"snatcher": _big_hunter(k, 1.25, "sack")
			"net_master": _big_hunter(k, 1.5, "net")
			"hunter_king": _big_hunter(k, 2.05, "king")
			"mother": _mother(k)
			"egg": _egg(k, Vector3.ZERO, 1.0, int(parts[1]) if parts.size() > 1 else 0)
			"egg_clutch": _straw(k, 0.36, 9)
			"great_nest": _great_nest(k)
			"net": _net(k)
			"catapult": _catapult(k)
			"landed_ship": _landed_ship(k, "stone" if parts.size() < 2 else parts[1])
			"landed_ship2": _big_ship(k, "stone" if parts.size() < 2 else parts[1])
			"landed_ship3": _warship(k, "stone" if parts.size() < 2 else parts[1])
			"sawmill1", "sawmill2", "sawmill3", "sawmill4": _sawmill(k, int(parts[0].right(1)))
			"great_ship1", "great_ship2", "great_ship3", "great_ship4": _great_ship(k, int(parts[0].right(1)))
			"giant_tree": _giant_tree(k, true)
			"felled_tree": _giant_tree(k, false)
			"war_camp": _war_camp(k, "stone" if parts.size() < 2 else parts[1])
			"raider_fort": _raider_fort(k, "theirs")
			"captured_fort": _raider_fort(k, "stone" if parts.size() < 2 else parts[1])
			"beaver": _beaver(k, 1.0)
			"big_beaver": _beaver(k, 2.6)
			"king_gnaw": _beaver(k, 3.7, true)
			"gunboat": _gunboat(k)
			"iron_lobster": _iron_lobster(k)
			"ship_frame1": _ship_frame(k, 1)
			"ship_frame2": _ship_frame(k, 2)
			"ship_frame3": _ship_frame(k, 3)
			"ship_frame4": _ship_frame(k, 4)
			"cage": _cage(k)
			"shipwright": _shipwright(k)
			"torch": _torcher(k)
			"jailer": _jailer(k)
			"admiral": _admiral(k)
			"palm": _palm(k)
			"barrel": _barrel(k)
			"anchor": _anchor(k)
			"wreck": _wreck(k)
			"sea_rock": _sea_rock(k)
			"trebuchet": _trebuchet(k, 1) if parts.size() < 2 else _treb_arm(k, 1)
			"great_trebuchet": _trebuchet(k, 2) if parts.size() < 2 else _treb_arm(k, 2)
			"comet_trebuchet": _trebuchet(k, 3) if parts.size() < 2 else _treb_arm(k, 3)
			"engineer": _engineer(k)
			"siege_workshop": _workshop(k, false)
			"great_workshop": _workshop(k, true)
			"ram": _ram(k, 1.0, false)
			"great_ram": _ram(k, 2.0, true)
			"sapper": _sapper(k)
			"firepot": _firepot(k)
			"siege_ship": _siege_ship(k)
			"crane": _crane(k)
			"stone_blocks": _stone_blocks(k)
			"log_pile": _log_pile(k)
			"old_wheel": _old_wheel(k)
			"ribs": _ribs(k)
			"skull": _skull(k)
			"spine": _spine(k)
			"bone": _bone(k)
			"spire": _spire(k)
			"burned_tree": _burned_tree(k)
			"rock_dark": _rock_dark(k)
			"ruin": _ruin(k)
			"tent": _tent(k)
			"totem": _totem(k)
			"pine": _pine(k)
			"tree": _tree(k)
			"bush": _bush(k)
			"rock": _rock(k)
			"rubble": _rubble(k)
			_:
				assert(parts[0] in GrailModels.KINDS, "no model called " + key)
				GrailModels.make(k, parts[0])
		if plus and not (ARMS.has(parts[0]) and parts.size() > 1):  # the same building with something added
			PlusModels.add(k, parts[0].trim_suffix("+"), arms)
		if parts.size() > 1 and parts[1].begins_with("gear"):  # a squad that has been through a lot
			PlusModels.gear(k, parts[0], arms)
		_cache[key] = k.build()
	return _cache[key]


static func _person(k: MeshKit, cloth: Color, skin: Color, boots: Color) -> void:
	k.part(1, 0.12).box(Vector3(0.055, 0.12, 0.05), Vector3(0, 0.06, 0.04), boots)
	k.part(2, 0.12).box(Vector3(0.055, 0.12, 0.05), Vector3(0, 0.06, -0.04), boots)
	k.part(0).cone(0.105, 0.055, 0.2, Vector3(0, 0.2, 0), cloth, 8)
	k.ball(0.062, Vector3(0.005, 0.335, 0), skin)
	k.cone(0.091, 0.086, 0.026, Vector3(0, 0.185, 0), Palette.WOOD_DARK, 8)
	k.cone(0.107, 0.1, 0.02, Vector3(0, 0.11, 0), Palette.GOLD, 8)


static func _guard(k: MeshKit) -> void:
	_person(k, MeshKit.TINT, Palette.SKIN, Palette.INK)
	k.cone(0.074, 0.035, 0.07, Vector3(0, 0.385, 0), Palette.STEEL, 8)
	k.ball(0.018, Vector3(0, 0.43, 0), MeshKit.TINT)
	k.part(3, 0.25).box(Vector3(0.035, 0.1, 0.035), Vector3(0.02, 0.21, 0.1), MeshKit.TINT)
	k.box(Vector3(0.2, 0.022, 0.014), Vector3(0.13, 0.17, 0.1), Palette.STEEL)
	k.box(Vector3(0.015, 0.05, 0.05), Vector3(0.045, 0.17, 0.1), Palette.WOOD_DARK)
	k.part(4, 0.25).cone(0.1, 0.1, 0.022, Vector3(0.085, 0.2, -0.07), MeshKit.TINT, 10, Vector3(0, 0, PI / 2))
	k.cone(0.03, 0.02, 0.03, Vector3(0.1, 0.2, -0.07), Palette.GOLD, 8, Vector3(0, 0, -PI / 2))


static func _archer(k: MeshKit) -> void:
	_person(k, MeshKit.TINT, Palette.SKIN, Palette.WOOD_DARK)
	k.cone(0.075, 0.0, 0.15, Vector3(-0.015, 0.415, 0), MeshKit.TINT, 8, Vector3(0, 0, 0.18))
	k.cone(0.03, 0.03, 0.15, Vector3(-0.09, 0.25, 0.02), Palette.WOOD, 6, Vector3(0.3, 0, 0.2))
	# A bow held low; the shader lifts it when aiming.
	k.part(3, 0.25).box(Vector3(0.03, 0.12, 0.03), Vector3(0, 0.2, 0.09), MeshKit.TINT)
	k.box(Vector3(0.12, 0.018, 0.018), Vector3(0.05, 0.13, 0.09), Palette.WOOD_DARK, Vector3(0, 0, 0.35))
	k.box(Vector3(0.12, 0.018, 0.018), Vector3(-0.05, 0.13, 0.09), Palette.WOOD_DARK, Vector3(0, 0, -0.35))


## Tall crest and a very long spear, so nobody mistakes them for guards.
static func _spear(k: MeshKit) -> void:
	_person(k, MeshKit.TINT, Palette.SKIN, Palette.WOOD)
	k.cone(0.145, 0.115, 0.022, Vector3(0, 0.365, 0), Palette.STEEL, 12)  # a wide iron hat, nothing like an archer's pointed hood
	k.cone(0.078, 0.05, 0.065, Vector3(0, 0.4, 0), Palette.STEEL.lightened(0.15), 10)
	k.ball(0.022, Vector3(0, 0.44, 0), Palette.GOLD, Vector3.ONE, 6)
	k.part(3, 0.25).box(Vector3(0.035, 0.1, 0.035), Vector3(0.02, 0.21, 0.1), MeshKit.TINT)
	k.box(Vector3(0.62, 0.02, 0.02), Vector3(0.16, 0.19, 0.1), Palette.WOOD_DARK)
	k.cone(0.03, 0.0, 0.1, Vector3(0.52, 0.19, 0.1), Palette.STEEL, 4, Vector3(0, 0, -PI / 2))
	k.box(Vector3(0.05, 0.04, 0.012), Vector3(0.43, 0.165, 0.1), MeshKit.TINT)


## The main hall at home: a timber lodge, then a stone keep, then a castle. It has three layers, so that roofs and banners can
## take their owner's color and windows can shine: "stone", "cloth" (white, to be dyed) and "light".
static func _keep(k: MeshKit, level: int, layer: String) -> void:
	var stone := k if layer == "stone" else MeshKit.new()
	var cloth := k if layer == "cloth" else MeshKit.new()
	var light := k if layer == "light" else MeshKit.new()
	match level:
		1: _lodge(stone, cloth, light)
		2: _stone_keep(stone, cloth, light)
		3: _castle(stone, cloth, light)
		4: _crenellated(stone, cloth, light)


## A round tower with a crown of teeth and a pointed roof.
static func _turret(stone: MeshKit, cloth: MeshKit, light: MeshKit, at: Vector3, wide: float, high: float, roof: float, windows := 1) -> void:
	stone.cone(wide * 1.12, wide, high, at + Vector3(0, high / 2, 0), Palette.STONE, 10)
	stone.cone(wide, wide * 1.3, wide * 0.6, at + Vector3(0, high, 0), Palette.STONE_DARK, 10)
	for i in 8:
		var a := TAU * i / 8.0
		stone.box(Vector3(wide * 0.3, wide * 0.55, wide * 0.5), at + Vector3(cos(a) * wide * 1.12, high + wide * 0.5, sin(a) * wide * 1.12), Palette.CHALK, Vector3(0, -a, 0))
	if roof > 0.0:
		stone.cone(wide * 0.8, wide * 0.8, wide * 0.9, at + Vector3(0, high + wide * 0.6, 0), Palette.STONE, 8)
		cloth.cone(wide * 1.12, 0.0, roof, at + Vector3(0, high + wide + roof / 2, 0), Color.WHITE, 8)
		stone.ball(wide * 0.2, at + Vector3(0, high + wide + roof, 0), Palette.GOLD)
	for n in windows:
		for a: float in [PI * 0.25, PI * 0.75, PI * 1.5]:
			var way := Vector3(cos(a), 0, sin(a))
			light.box(Vector3(0.02, 0.085, 0.04), at + way * wide * 1.04 + Vector3(0, high * (0.78 - n * 0.32), 0), Palette.GOLD, Vector3(0, -a, 0))


## Teeth all round the top of a square wall.
static func _teeth(stone: MeshKit, half: Vector2, y: float, count: int) -> void:
	for i in count:
		var along := lerpf(-1.0, 1.0, i / float(count - 1))
		for side: float in [-1.0, 1.0]:
			stone.box(Vector3(0.075, 0.09, 0.06), Vector3(along * half.x, y, side * half.y), Palette.CHALK)
			stone.box(Vector3(0.06, 0.09, 0.075), Vector3(side * half.x, y, along * half.y), Palette.CHALK)


## A long banner with a gold rod and a swallow tail, hanging on a wall that looks along +z.
static func _banner(stone: MeshKit, cloth: MeshKit, at: Vector3, wide: float, long: float) -> void:
	stone.box(Vector3(wide * 1.35, 0.022, 0.03), at + Vector3(0, 0.005, 0.005), Palette.GOLD)
	cloth.box(Vector3(wide, long * 0.8, 0.016), at + Vector3(0, -long * 0.4, 0.005), Color.WHITE)
	for side: float in [-1.0, 1.0]:
		cloth.box(Vector3(wide * 0.36, long * 0.24, 0.016), at + Vector3(side * wide * 0.32, -long * 0.88, 0.005), Color.WHITE)
	stone.ball(wide * 0.22, at + Vector3(0, -long * 0.38, 0.012), Palette.GOLD, Vector3(1, 1, 0.4), 6)


static func _torch(stone: MeshKit, light: MeshKit, at: Vector3) -> void:
	stone.cone(0.012, 0.02, 0.12, at, Palette.WOOD_DARK, 5)
	light.cone(0.028, 0.0, 0.085, at + Vector3(0, 0.1, 0), Palette.EMBER, 5)


## An arched gate with a gold-studded door, looking along +z.
static func _gate(stone: MeshKit, at: Vector3, wide: float, high: float) -> void:
	stone.box(Vector3(wide * 1.5, high * 1.12, 0.05), at + Vector3(0, high * 0.56, 0), Palette.STONE_DARK)
	stone.box(Vector3(wide, high * 0.8, 0.03), at + Vector3(0, high * 0.4, 0.02), Palette.WOOD_DARK)
	stone.cone(wide / 2, wide / 2, 0.03, at + Vector3(0, high * 0.78, 0.02), Palette.WOOD_DARK, 12, Vector3(PI / 2, 0, 0))
	for y: float in [0.25, 0.6]:
		stone.box(Vector3(wide, 0.02, 0.012), at + Vector3(0, high * y, 0.04), Palette.GOLD)


## Level 1: a chief's lodge of logs, with a lookout tower.
static func _lodge(stone: MeshKit, cloth: MeshKit, light: MeshKit) -> void:
	stone.box(Vector3(0.96, 0.09, 0.84), Vector3(0, 0.045, 0), Palette.STONE_DARK)
	stone.box(Vector3(0.88, 0.06, 0.76), Vector3(0, 0.12, 0), Palette.STONE)
	for i in 5:  # log walls
		stone.box(Vector3(0.62, 0.066, 0.5 + (i % 2) * 0.03), Vector3(-0.1, 0.18 + i * 0.07, -0.06), Palette.WOOD if i % 2 else Palette.WOOD.lightened(0.12))
	for x: float in [-0.41, 0.21]:
		for z: float in [-0.32, 0.2]:
			stone.cone(0.04, 0.035, 0.42, Vector3(x, 0.35, z), Palette.WOOD_DARK, 6)
	# The big roof, its front end toward the door, and carved beasts on the ridge.
	stone.roof(Vector3(0.82, 0.46, 0.78), Vector3(-0.1, 0.75, -0.06), Palette.THATCH)
	cloth.roof(Vector3(0.86, 0.48, 0.12), Vector3(-0.1, 0.755, -0.06), Color.WHITE)
	stone.box(Vector3(0.05, 0.05, 0.92), Vector3(-0.1, 0.985, -0.06), Palette.WOOD_DARK)
	for z: float in [-0.52, 0.4]:
		stone.cone(0.035, 0.0, 0.24, Vector3(-0.1, 1.06, z), Palette.GOLD, 5, Vector3(signf(z + 0.06) * 0.6, 0, 0))
	stone.box(Vector3(0.12, 0.36, 0.12), Vector3(-0.34, 0.88, -0.24), Palette.STONE_DARK)  # chimney
	stone.box(Vector3(0.15, 0.04, 0.15), Vector3(-0.34, 1.07, -0.24), Palette.STONE)
	# Front: steps, door, shields and torches.
	stone.box(Vector3(0.2, 0.28, 0.04), Vector3(-0.1, 0.29, 0.205), Palette.WOOD_DARK)
	stone.box(Vector3(0.25, 0.035, 0.05), Vector3(-0.1, 0.445, 0.21), Palette.GOLD)
	for i in 2:
		stone.box(Vector3(0.26, 0.06, 0.08), Vector3(-0.1, 0.12 - i * 0.05, 0.4 + i * 0.05), Palette.CHALK)
	light.ball(0.06, Vector3(-0.1, 0.62, 0.325), Palette.GOLD, Vector3(1, 1, 0.3), 8)
	for x: float in [-0.31, 0.11]:
		cloth.cone(0.07, 0.07, 0.025, Vector3(x, 0.36, 0.225), Color.WHITE, 10, Vector3(PI / 2, 0, 0))
		stone.ball(0.026, Vector3(x, 0.36, 0.24), Palette.GOLD)
	for x: float in [-0.26, 0.06]:
		_torch(stone, light, Vector3(x, 0.21, 0.35))
	# The lookout: four legs, a floor, a little roof.
	for x: float in [0.27, 0.45]:
		for z: float in [-0.3, -0.1]:
			stone.cone(0.026, 0.02, 1.36, Vector3(x, 0.72, z), Palette.WOOD_DARK, 5)
	for y: float in [0.35, 0.62]:
		stone.box(Vector3(0.21, 0.025, 0.025), Vector3(0.36, y, -0.1), Palette.WOOD, Vector3(0, 0, 0.7))
		stone.box(Vector3(0.025, 0.025, 0.23), Vector3(0.45, y, -0.2), Palette.WOOD, Vector3(0.7, 0, 0))
	stone.box(Vector3(0.32, 0.05, 0.34), Vector3(0.36, 0.86, -0.2), Palette.WOOD)
	for side: float in [-1.0, 1.0]:
		stone.box(Vector3(0.32, 0.09, 0.025), Vector3(0.36, 0.93, -0.2 + side * 0.16), Palette.WOOD_DARK)
		stone.box(Vector3(0.025, 0.09, 0.34), Vector3(0.36 + side * 0.15, 0.93, -0.2), Palette.WOOD_DARK)
	cloth.cone(0.25, 0.0, 0.3, Vector3(0.36, 1.53, -0.2), Color.WHITE, 4, Vector3(0, PI / 4, 0))
	for i in 5:  # a stack of firewood
		stone.cone(0.03, 0.03, 0.2, Vector3(0.28 + (i % 3) * 0.062 + (i / 3) * 0.03, 0.18 + (i / 3) * 0.052, 0.24), Palette.WOOD.lightened(0.2), 6, Vector3(PI / 2, 0, 0))


## Level 2: a square stone keep, with a great gate between two round towers.
static func _stone_keep(stone: MeshKit, cloth: MeshKit, light: MeshKit) -> void:
	stone.box(Vector3(1.0, 0.1, 0.96), Vector3(0, 0.05, 0), Palette.STONE_DARK)
	stone.box(Vector3(0.76, 0.86, 0.62), Vector3(0, 0.5, -0.1), Palette.STONE)
	stone.box(Vector3(0.82, 0.1, 0.68), Vector3(0, 0.16, -0.1), Palette.STONE_DARK)
	stone.box(Vector3(0.84, 0.07, 0.7), Vector3(0, 0.93, -0.1), Palette.STONE_DARK)
	for i in 6:
		var along := lerpf(-1.0, 1.0, i / 5.0)
		for side: float in [-1.0, 1.0]:
			stone.box(Vector3(0.08, 0.1, 0.06), Vector3(along * 0.38, 1.01, -0.1 + side * 0.32), Palette.CHALK)
			stone.box(Vector3(0.06, 0.1, 0.075), Vector3(side * 0.39, 1.01, -0.1 + along * 0.31), Palette.CHALK)
	# The hall itself rises out of the walls.
	stone.box(Vector3(0.5, 0.22, 0.34), Vector3(0, 1.04, -0.16), Palette.PAPER)
	for x: float in [-0.24, 0.0, 0.24]:
		stone.box(Vector3(0.035, 0.22, 0.36), Vector3(x, 1.04, -0.16), Palette.WOOD_DARK)
	cloth.roof(Vector3(0.48, 0.32, 0.6), Vector3(0, 1.3, -0.16), Color.WHITE, Vector3(0, PI / 2, 0))
	stone.box(Vector3(0.64, 0.04, 0.05), Vector3(0, 1.46, -0.16), Palette.GOLD)
	for x: float in [-0.12, 0.12]:
		light.box(Vector3(0.08, 0.1, 0.02), Vector3(x, 1.05, 0.015), Palette.GOLD)
	for x: float in [-0.36, 0.36]:
		_turret(stone, cloth, light, Vector3(x, 0.08, 0.26), 0.125, 0.92, 0.42)
	for x: float in [-0.38, 0.38]:
		stone.cone(0.11, 0.07, 0.8, Vector3(x, 0.45, -0.4), Palette.STONE_DARK, 6)
	_gate(stone, Vector3(0, 0.1, 0.225), 0.22, 0.4)
	for i in 2:
		stone.box(Vector3(0.3 + i * 0.06, 0.07 - i * 0.03, 0.09), Vector3(0, 0.12 - i * 0.05, 0.31 + i * 0.09), Palette.CHALK)
	_banner(stone, cloth, Vector3(0, 0.86, 0.225), 0.16, 0.26)
	for x: float in [-0.175, 0.175]:
		_torch(stone, light, Vector3(x, 0.4, 0.26))
	for side: float in [-1.0, 1.0]:  # the long sides have windows, and a banner each
		for z: float in [-0.28, 0.04]:
			light.box(Vector3(0.02, 0.14, 0.07), Vector3(side * 0.383, 0.6, z - 0.02), Palette.GOLD)
	for x: float in [-0.2, 0.2]:
		light.box(Vector3(0.07, 0.14, 0.02), Vector3(x, 0.6, -0.413), Palette.GOLD)


## Level 3: a castle on its rock. Four towers, a wall, and a great tower in the middle with a star over it.
static func _castle(stone: MeshKit, cloth: MeshKit, light: MeshKit) -> void:
	stone.box(Vector3(1.04, 0.12, 1.04), Vector3(0, 0.06, 0), Palette.STONE_DARK)
	stone.box(Vector3(0.96, 0.1, 0.96), Vector3(0, 0.16, 0), Palette.STONE)
	for side: float in [-1.0, 1.0]:  # the outer wall
		stone.box(Vector3(0.84, 0.36, 0.07), Vector3(0, 0.38, side * 0.4), Palette.STONE)
		stone.box(Vector3(0.07, 0.36, 0.84), Vector3(side * 0.4, 0.38, 0), Palette.STONE)
	_teeth(stone, Vector2(0.4, 0.4), 0.6, 8)
	for x: float in [-0.41, 0.41]:
		for z: float in [-0.41, 0.41]:
			_turret(stone, cloth, light, Vector3(x, 0.1, z), 0.095, 0.72 if z > 0.0 else 0.98, 0.36)
	# The inner keep, a step higher, and a hall with a steep roof on either side of the great tower.
	stone.box(Vector3(0.56, 0.96, 0.5), Vector3(0, 0.68, -0.04), Palette.CHALK)
	stone.box(Vector3(0.62, 0.06, 0.56), Vector3(0, 1.17, -0.04), Palette.GOLD)
	for i in 5:
		var along := lerpf(-1.0, 1.0, i / 4.0)
		for side: float in [-1.0, 1.0]:
			stone.box(Vector3(0.07, 0.09, 0.05), Vector3(along * 0.275, 1.24, -0.04 + side * 0.255), Palette.STONE)
			stone.box(Vector3(0.05, 0.09, 0.07), Vector3(side * 0.285, 1.24, -0.04 + along * 0.245), Palette.STONE)
	for x: float in [-0.29, 0.29]:  # small towers that hang from the corners
		stone.cone(0.0, 0.075, 0.2, Vector3(x, 0.86, 0.22), Palette.STONE_DARK, 8)
		stone.cone(0.075, 0.075, 0.42, Vector3(x, 1.17, 0.22), Palette.STONE, 8)
		cloth.cone(0.1, 0.0, 0.32, Vector3(x, 1.54, 0.22), Color.WHITE, 8)
		stone.ball(0.022, Vector3(x, 1.7, 0.22), Palette.GOLD)
		light.box(Vector3(0.035, 0.08, 0.02), Vector3(x, 1.2, 0.295), Palette.GOLD)
	_turret(stone, cloth, light, Vector3(0, 1.0, -0.1), 0.17, 0.72, 0.62, 2)
	# Front: a stair, the gate, a round window and long banners.
	_gate(stone, Vector3(0, 0.2, 0.42), 0.22, 0.4)
	for i in 3:
		stone.box(Vector3(0.3 + i * 0.05, 0.19 - i * 0.06, 0.05), Vector3(0, 0.095 - i * 0.03, 0.5 + i * 0.03), Palette.CHALK)
	stone.cone(0.125, 0.125, 0.03, Vector3(0, 0.98, 0.215), Palette.GOLD, 12, Vector3(PI / 2, 0, 0))
	light.cone(0.1, 0.1, 0.03, Vector3(0, 0.98, 0.225), Palette.CRYSTAL, 12, Vector3(PI / 2, 0, 0))
	for a: float in [0.0, PI / 3, PI * 2 / 3]:
		stone.box(Vector3(0.2, 0.014, 0.012), Vector3(0, 0.98, 0.243), Palette.GOLD, Vector3(0, 0, a))
	for x: float in [-0.2, 0.2]:
		_banner(stone, cloth, Vector3(x, 1.08, 0.215), 0.11, 0.42)
		_torch(stone, light, Vector3(x * 0.85, 0.46, 0.455))
	for x: float in [-0.27, 0.27]:
		_banner(stone, cloth, Vector3(x, 0.52, 0.437), 0.1, 0.24)
	for side: float in [-1.0, 1.0]:
		for z: float in [-0.2, -0.04, 0.12]:
			light.box(Vector3(0.02, 0.15, 0.06), Vector3(side * 0.282, 0.9, z), Palette.GOLD)
	for x: float in [-0.16, 0.0, 0.16]:
		light.box(Vector3(0.06, 0.15, 0.02), Vector3(x, 0.9, -0.292), Palette.GOLD)


## A hole in a heap of rock, with a cart of what comes out of it.
static func _mine(k: MeshKit, level: int) -> void:
	var shine: Color = Palette.CRYSTAL if level > 2 else Palette.GOLD
	k.ball(0.34, Vector3(-0.08, 0.1, -0.04), Palette.STONE_DARK, Vector3(1.1, 1.0 + level * 0.12, 1.0), 7)
	k.ball(0.22, Vector3(-0.24, 0.12, 0.16), Palette.STONE, Vector3(1.0, 0.9, 1.0), 6)
	k.ball(0.2, Vector3(-0.16, 0.14, -0.26), Palette.STONE, Vector3(1.0, 1.1, 1.0), 6)
	k.box(Vector3(0.05, 0.3, 0.05), Vector3(0.24, 0.15, 0.13), Palette.WOOD)
	k.box(Vector3(0.05, 0.3, 0.05), Vector3(0.24, 0.15, -0.13), Palette.WOOD)
	k.box(Vector3(0.07, 0.05, 0.36), Vector3(0.24, 0.32, 0), Palette.WOOD_DARK)
	k.box(Vector3(0.05, 0.26, 0.22), Vector3(0.215, 0.14, 0), Palette.INK)
	for i in 4 + level * 3:
		var a := i * 2.4
		k.ball(0.03 + (i % 3) * 0.012, Vector3(-0.1 + cos(a) * 0.29, 0.2 + (i % 4) * 0.07, sin(a) * 0.29), shine, Vector3.ONE, 5)
	k.box(Vector3(0.2, 0.1, 0.15), Vector3(0.4, 0.1, 0), Palette.WOOD)
	k.ball(0.08, Vector3(0.4, 0.17, 0), shine, Vector3(1.1, 0.7, 0.8), 6)
	for x: float in [0.34, 0.46]:
		for z: float in [-0.085, 0.085]:
			k.cone(0.035, 0.035, 0.02, Vector3(x, 0.04, z), Palette.INK, 8, Vector3(PI / 2, 0, 0))


static func _farm(k: MeshKit, level: int) -> void:
	k.box(Vector3(0.9, 0.04, 0.42), Vector3(0, 0.02, 0.22), Palette.WOOD)
	for row in 3:
		for i in 5 + level:
			var x := -0.4 + 0.8 * i / (4.0 + level)
			k.cone(0.035, 0.012, 0.12 + level * 0.03, Vector3(x, 0.1, 0.09 + row * 0.13), Palette.GOLD if (row + level) % 2 else Palette.LEAF_LIGHT, 5)
	k.box(Vector3(0.36, 0.26, 0.28), Vector3(-0.2, 0.13, -0.22), Color("b5533f"))
	k.roof(Vector3(0.34, 0.2, 0.42), Vector3(-0.2, 0.36, -0.22), Palette.THATCH, Vector3(0, PI / 2, 0))
	k.box(Vector3(0.12, 0.17, 0.02), Vector3(-0.2, 0.09, -0.075), Palette.PAPER)
	if level == 2:
		k.cone(0.1, 0.1, 0.36, Vector3(0.2, 0.18, -0.24), Palette.STONE, 8)
		k.cone(0.13, 0.0, 0.14, Vector3(0.2, 0.43, -0.24), Palette.THATCH, 8)
	elif level > 2:
		k.cone(0.15, 0.1, 0.62, Vector3(0.22, 0.31, -0.22), Palette.PAPER, 8)
		k.cone(0.14, 0.0, 0.18, Vector3(0.22, 0.71, -0.22), Palette.SEA_DEEP, 8)
		for i in 4:
			var a := i * PI / 2 + 0.4
			k.box(Vector3(0.34, 0.09, 0.015), Vector3(0.22 + cos(a) * 0.19, 0.58 + sin(a) * 0.19, -0.08), Palette.THATCH.lightened(0.3), Vector3(0, 0, a))
		k.ball(0.035, Vector3(0.22, 0.58, -0.075), Palette.WOOD_DARK)


## Only seen as pictures on cards. Half a tile tall, like a soldier.
## A red heart with a deep notch and a sharp point, and a gold star on it.
static func _star_heart(k: MeshKit) -> void:
	_heart(k, 0.27, Color("e23b46"))
	var side := Vector3(0.7071, 0, -0.7071)
	var out := Vector3(0.7071, 0, 0.7071)
	var middle := Vector3(0, 0.29, 0) + out * 0.1
	for i in 5:  # five points, each two flat pieces
		var a := PI / 2.0 + TAU * i / 5.0
		var tip := middle + (side * cos(a) + Vector3.UP * sin(a)) * 0.115 - out * 0.02
		for way: float in [-1.0, 1.0]:
			var b := a + way * TAU / 10.0
			var dent := middle + (side * cos(b) + Vector3.UP * sin(b)) * 0.05 - out * 0.02
			var color := Palette.GOLD if way > 0 else Palette.GOLD.lightened(0.3)
			k.quad(middle + out * 0.03, tip, dent, dent, color)
			k.quad(middle + out * 0.03, dent, dent, tip, color)


## The outline everyone draws, not two balls side by side. Square to the picture's camera, thicker in the middle.
static func _heart(k: MeshKit, wide: float, color: Color) -> void:
	var side := Vector3(0.7071, 0, -0.7071)
	var out := Vector3(0.7071, 0, 0.7071)
	var middle := Vector3(0, 0.28, 0)
	var rim: Array[Vector3] = []
	for i in 36:
		var t := TAU * i / 36.0
		rim.append((side * 16.0 * pow(sin(t), 3) + Vector3.UP * (13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t))) / 17.0 * wide)
	for i in 36:
		var p := rim[i]
		var q := rim[(i + 1) % 36]
		var lit := color.lightened(0.16) if (p + q).dot(Vector3.UP - side) > 0 else color
		for face: float in [1.0, -1.0]:
			var ring := [middle + p, middle + q, middle + q * 0.72 + out * 0.07 * face, middle + p * 0.72 + out * 0.07 * face]
			k.quad(ring[0], ring[1], ring[2], ring[3], lit)
			k.quad(ring[3], ring[2], ring[1], ring[0], lit)
			var top := middle + out * 0.085 * face
			k.quad(ring[3], ring[2], top, top, color)
			k.quad(top, top, ring[2], ring[3], color)


## Big plain pictures for the upgrade cards, square to the picture's camera (which looks along -1, 0, -1).
static func _picture(k: MeshKit, what: String) -> void:
	var turn := PI / 4.0
	match what:
		"pic_sea", "pic_land", "pic_hill", "pic_peak", "pic_slope", "pic_map":  # little blocks of ground for the map maker
			k.box(Vector3(0.52, 0.05, 0.52), Vector3(0, 0.025, 0), Palette.SEA.lightened(0.35))
			if what == "pic_sea":
				for i in 3:
					k.box(Vector3(0.13, 0.012, 0.025), Vector3(-0.12 + i * 0.12, 0.055, 0.1 - i * 0.12), Color.WHITE)
				return
			k.box(Vector3(0.42, 0.06, 0.42), Vector3(0, 0.07, 0), Palette.SAND)
			k.box(Vector3(0.34, 0.03, 0.34), Vector3(0, 0.11, 0), Palette.GRASS[0].lightened(0.3))
			var tops: int = {"pic_hill": 1, "pic_peak": 2}.get(what, 0)
			for i in tops:
				var wide := 0.3 - i * 0.11
				k.box(Vector3(wide, 0.13, wide), Vector3(-0.01 - i * 0.02, 0.19 + i * 0.16, -0.01 - i * 0.02), Palette.CHALK)
				k.box(Vector3(wide, 0.03, wide), Vector3(-0.01 - i * 0.02, 0.27 + i * 0.16, -0.01 - i * 0.02), Palette.GRASS[i + 1].lightened(0.3))
			if what == "pic_slope":
				k.box(Vector3(0.15, 0.16, 0.34), Vector3(-0.095, 0.2, 0), Palette.CHALK)
				k.box(Vector3(0.15, 0.03, 0.34), Vector3(-0.095, 0.29, 0), Palette.GRASS[1].lightened(0.3))
				for i in 5:
					k.box(Vector3(0.035, 0.16 - i * 0.03, 0.2), Vector3(-0.003 + i * 0.034, 0.2 - i * 0.015, 0), Palette.SAND.darkened(0.12))
			if what == "pic_map":
				k.box(Vector3(0.13, 0.12, 0.13), Vector3(-0.03, 0.18, -0.03), Palette.PAPER)
				k.cone(0.12, 0.0, 0.11, Vector3(-0.03, 0.295, -0.03), Palette.EMBER, 4, Vector3(0, turn, 0))
				k.cone(0.022, 0.022, 0.36, Vector3(0.12, 0.33, 0.12), Palette.WOOD, 6, Vector3(0.35, 0, -0.35))
				k.ball(0.04, Vector3(0.055, 0.15, 0.055), Palette.GOLD, Vector3.ONE, 8)
		"pic_up":  # better!
			var green := Color("4fb548")
			k.box(Vector3(0.17, 0.26, 0.06), Vector3(0, 0.15, 0), green, Vector3(0, turn, 0))
			for i in 9:
				k.box(Vector3(0.44 - i * 0.052, 0.028, 0.06), Vector3(0, 0.285 + i * 0.027, 0), green, Vector3(0, turn, 0))
		"pic_heart":
			_heart(k, 0.27, Palette.PLAYERS[0])
		"pic_bow":
			var side := Vector3(0.7071, 0, -0.7071)
			for i in 13:
				var a := -1.15 + i * 2.3 / 12.0
				k.ball(0.026, side * (cos(a) * 0.24 - 0.12) + Vector3(0, 0.27 + sin(a) * 0.27, 0), Palette.WOOD, Vector3.ONE, 8)
			k.box(Vector3(0.008, 0.48, 0.008), side * -0.022 + Vector3(0, 0.27, 0), Palette.PAPER)
			k.box(Vector3(0.44, 0.02, 0.02), Vector3(0, 0.27, 0), Palette.WOOD_DARK, Vector3(0, turn, 0))
			k.cone(0.045, 0.0, 0.1, side * 0.25 + Vector3(0, 0.27, 0), Palette.STEEL, 4, Basis(Quaternion(Vector3.UP, side)).get_euler())
		"pic_staff":
			k.cone(0.02, 0.02, 0.42, Vector3(0, 0.2, 0), Palette.WOOD_DARK, 8)
			k.ball(0.1, Vector3(0, 0.45, 0), Palette.CRYSTAL, Vector3.ONE, 14)
			for i in 6:
				var a := i * TAU / 6.0
				k.ball(0.022, Vector3(0.7071, 0, -0.7071) * cos(a) * 0.17 + Vector3(0, 0.45 + sin(a) * 0.17, 0), Palette.GOLD, Vector3.ONE, 6)
		"pic_sword":
			k.box(Vector3(0.055, 0.34, 0.02), Vector3(0, 0.31, 0), Palette.STEEL, Vector3(0, turn, 0.0))
			k.cone(0.03, 0.0, 0.06, Vector3(0, 0.505, 0), Palette.STEEL, 4, Vector3(0, 0, 0))
			k.box(Vector3(0.2, 0.035, 0.05), Vector3(0, 0.14, 0), Palette.GOLD, Vector3(0, turn, 0))
			k.cone(0.02, 0.02, 0.11, Vector3(0, 0.07, 0), Palette.WOOD_DARK, 8)
			k.ball(0.032, Vector3(0, 0.01, 0), Palette.GOLD)
		"pic_axe":
			k.cone(0.018, 0.018, 0.5, Vector3(0, 0.25, 0), Palette.WOOD, 8)
			for way: float in [-1.0, 1.0]:
				k.cone(0.13, 0.03, 0.15, Vector3(0.7071, 0, -0.7071) * 0.09 * way + Vector3(0, 0.39, 0), Palette.STEEL, 4, Vector3(0, turn, PI / 2.0 * way))
			k.ball(0.03, Vector3(0, 0.51, 0), Palette.GOLD)
		"pic_shield":
			var out := Vector3(0.7071, 0, 0.7071)
			var face := Basis(Quaternion(Vector3.UP, out)).get_euler()
			k.cone(0.23, 0.23, 0.04, Vector3(0, 0.25, 0), Palette.WOOD_DARK, 20, face)
			k.cone(0.2, 0.2, 0.05, out * 0.01 + Vector3(0, 0.25, 0), MeshKit.TINT, 20, face)
			k.cone(0.085, 0.05, 0.06, out * 0.05 + Vector3(0, 0.25, 0), Palette.GOLD, 14, face)
		"pic_boots":
			for way: float in [-1.0, 1.0]:
				var at := Vector3(0.7071, 0, -0.7071) * 0.11 * way
				k.cone(0.07, 0.085, 0.24, at + Vector3(0, 0.2, 0), Palette.WOOD, 10)
				k.box(Vector3(0.2, 0.1, 0.13), at + Vector3(0.05, 0.05, 0.05), Palette.WOOD, Vector3(0, -turn, 0))
				k.cone(0.092, 0.092, 0.05, at + Vector3(0, 0.33, 0), Palette.PAPER, 10)
				for i in 3:  # little wings
					k.ball(0.05 - i * 0.008, at * 1.0 + Vector3(0.7071, 0, -0.7071) * way * (0.1 + i * 0.035) + Vector3(0, 0.22 + i * 0.05, 0), Color.WHITE, Vector3(0.6, 1.2, 0.6), 8)
		"pic_fire":
			k.cone(0.014, 0.014, 0.44, Vector3(0, 0.24, 0), Palette.WOOD, 6, Vector3(0, 0, 0.0))
			k.ball(0.13, Vector3(0, 0.36, 0), Palette.EMBER, Vector3(1, 1.15, 1), 12)
			k.cone(0.115, 0.0, 0.2, Vector3(0, 0.49, 0), Palette.EMBER, 10)
			k.ball(0.075, Vector3(0.06, 0.34, 0.06), Palette.GOLD, Vector3(1, 1.3, 1), 10)
			for i in 3:
				k.box(Vector3(0.1, 0.05, 0.012), Vector3(0, 0.03 + i * 0.035, 0), Palette.PAPER, Vector3(0, turn, 0))
		"pic_horn":
			for i in 11:
				var f := i / 10.0
				var a := f * 2.3 + 0.25
				k.ball(0.028 + f * 0.062, Vector3(0.7071, 0, -0.7071) * cos(a) * -0.2 + Vector3(0, 0.33 - sin(a) * 0.17, 0), Palette.GOLD if i in [3, 7, 10] else Palette.PAPER, Vector3.ONE, 10)
			for i in 3:
				k.ball(0.028, Vector3(0.7071, 0, -0.7071) * (0.18 + i * 0.03) + Vector3(0, 0.36 + i * 0.05, 0), Palette.LEAF_LIGHT, Vector3.ONE, 8)
		"pic_friends":
			for i in 3:
				var at := Vector3(0.7071, 0, -0.7071) * (i - 1) * 0.16 + Vector3(0.7071, 0, 0.7071) * (0.08 if i == 1 else 0.0)
				k.cone(0.09, 0.045, 0.24, at + Vector3(0, 0.12, 0), MeshKit.TINT, 10)
				k.ball(0.065, at + Vector3(0, 0.3, 0), Palette.SKIN, Vector3.ONE, 10)
				k.cone(0.075, 0.03, 0.07, at + Vector3(0, 0.355, 0), Palette.STEEL, 10)


static func _chest(k: MeshKit) -> void:
	k.box(Vector3(0.26, 0.17, 0.4), Vector3(0, 0.085, 0), Palette.WOOD)
	k.cone(0.13, 0.13, 0.4, Vector3(-0.12, 0.27, 0), Palette.WOOD, 10, Vector3(PI / 2, 0, 0))
	for z: float in [-0.17, 0.0, 0.17]:
		k.box(Vector3(0.275, 0.18, 0.03), Vector3(0, 0.086, z), Palette.GOLD)
	for i in 16:
		var a := i * 2.4
		k.ball(0.045, Vector3(0.03 + cos(a) * 0.07, 0.19 + (i % 4) * 0.014, sin(a) * 0.03 * (i % 6)), Palette.GOLD, Vector3(1, 0.6, 1), 6)
	k.box(Vector3(0.02, 0.07, 0.06), Vector3(0.135, 0.12, 0), Palette.INK)


## A white hut with a big red heart over the door.
static func _healer(k: MeshKit) -> void:
	k.box(Vector3(0.46, 0.26, 0.4), Vector3(0, 0.13, 0), Color.WHITE.darkened(0.04))
	k.roof(Vector3(0.52, 0.26, 0.58), Vector3(0, 0.39, 0), Palette.LEAF_LIGHT, Vector3(0, PI / 2, 0))
	k.box(Vector3(0.12, 0.17, 0.02), Vector3(0, 0.085, 0.21), Palette.WOOD)
	for x: float in [-0.035, 0.035]:
		k.ball(0.052, Vector3(x, 0.31, 0.24), Palette.PLAYERS[0], Vector3(1, 1, 0.5), 10)
	k.cone(0.0, 0.082, 0.1, Vector3(0, 0.245, 0.24), Palette.PLAYERS[0], 8)
	for i in 4:
		k.ball(0.035, Vector3(-0.28, 0.03, -0.15 + i * 0.1), Palette.LEAF_LIGHT if i % 2 else Palette.PLAYERS[4], Vector3.ONE, 6)


## A plain rowing boat in your color, bow toward the sea.
static func _my_boat(k: MeshKit) -> void:
	k.box(Vector3(0.95, 0.05, 0.36), Vector3(0, 0.04, 0), Palette.WOOD_DARK)
	for z: float in [0.19, -0.19]:
		k.box(Vector3(0.98, 0.17, 0.04), Vector3(0, 0.13, z), Palette.WOOD, Vector3(signf(z) * 0.18, 0, 0))
		k.box(Vector3(1.0, 0.045, 0.055), Vector3(0, 0.225, z * 1.09), MeshKit.TINT)
		k.box(Vector3(0.28, 0.17, 0.04), Vector3(-0.58, 0.13, z * 0.5), Palette.WOOD, Vector3(0, signf(z) * 0.72, 0))
	k.box(Vector3(0.04, 0.17, 0.36), Vector3(0.49, 0.13, 0), Palette.WOOD)
	k.box(Vector3(0.05, 0.32, 0.05), Vector3(-0.7, 0.19, 0), Palette.WOOD_DARK)
	k.ball(0.045, Vector3(-0.7, 0.37, 0), Palette.GOLD, Vector3.ONE, 8)
	for x: float in [-0.22, 0.18]:
		k.box(Vector3(0.1, 0.025, 0.36), Vector3(x, 0.17, 0), Palette.WOOD)
	for z: float in [0.28, -0.28]:
		k.cone(0.012, 0.012, 0.7, Vector3(0.05, 0.25, z), Palette.WOOD, 6, Vector3(signf(z) * 1.25, 0, 0.3))
	k.cone(0.015, 0.012, 0.8, Vector3(0.36, 0.5, 0), Palette.WOOD_DARK, 6)
	k.box(Vector3(0.3, 0.2, 0.014), Vector3(0.52, 0.78, 0), MeshKit.TINT)


static func _cottage(k: MeshKit) -> void:
	k.box(Vector3(0.44, 0.24, 0.36), Vector3(0, 0.12, 0), Palette.PAPER)
	for x: float in [-0.21, 0.21]:
		k.box(Vector3(0.035, 0.26, 0.38), Vector3(x, 0.13, 0), Palette.WOOD)
	k.roof(Vector3(0.5, 0.28, 0.56), Vector3(0, 0.38, 0), Palette.SEA, Vector3(0, PI / 2, 0))
	k.box(Vector3(0.1, 0.16, 0.02), Vector3(0.06, 0.08, 0.19), Palette.WOOD_DARK)
	k.box(Vector3(0.08, 0.08, 0.02), Vector3(-0.1, 0.15, 0.19), Palette.GOLD)
	k.box(Vector3(0.08, 0.22, 0.08), Vector3(-0.13, 0.48, -0.08), Palette.STONE)
	for i in 5:
		k.ball(0.035, Vector3(0.3, 0.03, -0.16 + i * 0.09), Palette.PLAYERS[4] if i % 2 else Palette.GOLD, Vector3.ONE, 5)


## The fog-folk: hooded, faceless, with one pale glow behind the mask.
static func _raider(k: MeshKit) -> void:
	k.part(1, 0.1).box(Vector3(0.05, 0.1, 0.05), Vector3(0, 0.05, 0.04), Palette.INK)
	k.part(2, 0.1).box(Vector3(0.05, 0.1, 0.05), Vector3(0, 0.05, -0.04), Palette.INK)
	k.part(0).cone(0.12, 0.05, 0.27, Vector3(0, 0.2, 0), Palette.FOE, 7)
	k.cone(0.085, 0.0, 0.2, Vector3(-0.01, 0.4, 0), Palette.FOE, 7, Vector3(0, 0, 0.12))
	k.ball(0.058, Vector3(0.028, 0.345, 0), Palette.FOE_MASK, Vector3(0.8, 1.15, 0.9))
	k.box(Vector3(0.012, 0.016, 0.018), Vector3(0.075, 0.355, 0.022), Palette.INK)
	k.box(Vector3(0.012, 0.016, 0.018), Vector3(0.075, 0.355, -0.022), Palette.INK)
	k.part(3, 0.25).box(Vector3(0.035, 0.1, 0.035), Vector3(0.02, 0.21, 0.1), Palette.FOE)
	k.box(Vector3(0.18, 0.02, 0.02), Vector3(0.1, 0.17, 0.1), Palette.WOOD)
	k.box(Vector3(0.05, 0.1, 0.014), Vector3(0.18, 0.19, 0.1), Palette.FOE_GLOW)


## A raider behind a big door of a shield: arrows mostly bounce off.
static func _shield_raider(k: MeshKit) -> void:
	_raider(k)
	k.part(4, 0.25).box(Vector3(0.03, 0.3, 0.24), Vector3(0.13, 0.2, -0.02), Palette.WOOD_DARK)
	k.box(Vector3(0.034, 0.04, 0.25), Vector3(0.131, 0.28, -0.02), Palette.STEEL)
	k.box(Vector3(0.034, 0.04, 0.25), Vector3(0.131, 0.12, -0.02), Palette.STEEL)
	k.ball(0.035, Vector3(0.15, 0.2, -0.02), Palette.FOE_GLOW)


## Twice the size of anyone else, with a tree trunk for a club. The captain is bigger still, horned and crowned.
static func _brute(k: MeshKit, s: float) -> void:
	for side: float in [1.0, -1.0]:
		k.part(1 if side > 0 else 2, 0.22 * s).box(Vector3(0.13, 0.22, 0.12) * s, Vector3(0, 0.11, 0.09 * side) * s, Palette.INK)
	k.part(0).ball(0.23 * s, Vector3(0, 0.42, 0) * s, Palette.FOE.lightened(0.14), Vector3(0.95, 1.05, 1.15), 9)
	k.cone(0.2 * s, 0.13 * s, 0.14 * s, Vector3(0, 0.27, 0) * s, Palette.WOOD_DARK, 9)
	k.ball(0.12 * s, Vector3(0.07, 0.68, 0) * s, Palette.FOE_MASK, Vector3(0.85, 1.05, 0.95), 9)
	k.cone(0.15 * s, 0.05 * s, 0.17 * s, Vector3(0.0, 0.75, 0) * s, Palette.FOE.lightened(0.14), 8, Vector3(0, 0, 0.2))
	for z: float in [0.045, -0.045]:
		k.box(Vector3(0.02, 0.03, 0.035) * s, Vector3(0.165, 0.69, z) * s, Palette.FOE_GLOW)
		k.cone(0.03 * s, 0.0, (0.14 if s < 1.2 else 0.24) * s, Vector3(0.02, 0.86, z * 2.6) * s, Palette.CHALK, 6, Vector3(signf(z) * 0.55, 0, 0))
	if s > 1.2:
		k.cone(0.26 * s, 0.17 * s, 0.4 * s, Vector3(-0.09, 0.38, 0) * s, Palette.PLAYERS[0].darkened(0.35), 9)
		k.cone(0.1 * s, 0.12 * s, 0.05 * s, Vector3(0.0, 0.83, 0) * s, Palette.GOLD, 8)
	k.part(4, 0.52 * s).cone(0.06 * s, 0.075 * s, 0.32 * s, Vector3(0.03, 0.37, -0.27) * s, Palette.FOE.lightened(0.14), 7)
	k.part(3, 0.52 * s).cone(0.06 * s, 0.075 * s, 0.32 * s, Vector3(0.03, 0.37, 0.27) * s, Palette.FOE.lightened(0.14), 7)
	k.cone(0.035 * s, 0.085 * s, 0.6 * s, Vector3(0.27, 0.27, 0.27) * s, Palette.WOOD, 7, Vector3(0, 0, -PI / 2 + 0.25))
	for i in 4:
		k.cone(0.025 * s, 0.0, 0.08 * s, Vector3(0.42 + (i % 2) * 0.08, 0.37 if i < 2 else 0.26, 0.27) * s, Palette.STEEL, 5, Vector3(0, 0, 0.0 if i < 2 else PI))


## Throws green hexes from a distance. Tall crooked hat, lantern staff.
static func _witch(k: MeshKit) -> void:
	k.part(1, 0.1).box(Vector3(0.05, 0.1, 0.05), Vector3(0, 0.05, 0.04), Palette.INK)
	k.part(2, 0.1).box(Vector3(0.05, 0.1, 0.05), Vector3(0, 0.05, -0.04), Palette.INK)
	k.part(0).cone(0.13, 0.045, 0.28, Vector3(0, 0.2, 0), Palette.MAGE, 7)
	k.ball(0.058, Vector3(0.012, 0.35, 0), Palette.FOE_MASK, Vector3(0.9, 1.1, 0.9))
	k.box(Vector3(0.012, 0.016, 0.018), Vector3(0.062, 0.36, 0.022), Palette.INK)
	k.box(Vector3(0.012, 0.016, 0.018), Vector3(0.062, 0.36, -0.022), Palette.INK)
	k.cone(0.14, 0.12, 0.018, Vector3(0, 0.395, 0), Palette.INK, 9)
	k.cone(0.075, 0.03, 0.14, Vector3(-0.005, 0.465, 0), Palette.INK, 7)
	k.cone(0.03, 0.0, 0.12, Vector3(-0.035, 0.57, 0), Palette.INK, 6, Vector3(0, 0, 0.55))
	k.part(3, 0.25).box(Vector3(0.035, 0.1, 0.035), Vector3(0.02, 0.21, 0.1), Palette.MAGE)
	k.box(Vector3(0.02, 0.36, 0.02), Vector3(0.05, 0.22, 0.11), Palette.WOOD)
	k.ball(0.035, Vector3(0.05, 0.42, 0.11), Palette.FOE_GLOW)


## The player's color, so you always know whose dragon that is. The rider holds on tight.
static func _dragon(k: MeshKit) -> void:
	var belly := Palette.THATCH.lightened(0.35)
	k.part(0).ball(0.2, Vector3(0, 0, 0), MeshKit.TINT, Vector3(1.9, 0.9, 0.95), 10)
	k.ball(0.17, Vector3(0.02, -0.06, 0), belly, Vector3(1.9, 0.8, 0.8), 10)
	k.cone(0.13, 0.08, 0.36, Vector3(0.42, 0.13, 0), MeshKit.TINT, 8, Vector3(0, 0, -0.85))
	k.ball(0.115, Vector3(0.6, 0.27, 0), MeshKit.TINT, Vector3(1.25, 0.9, 0.95), 8)
	k.cone(0.08, 0.045, 0.2, Vector3(0.76, 0.24, 0), MeshKit.TINT, 7, Vector3(0, 0, -PI / 2 - 0.15))
	for z: float in [0.05, -0.05]:
		k.cone(0.024, 0.0, 0.2, Vector3(0.52, 0.41, z * 1.2), belly, 5, Vector3(0, 0, 0.8))
		k.ball(0.024, Vector3(0.67, 0.32, z * 1.5), Palette.GOLD, Vector3.ONE, 6)
		k.ball(0.012, Vector3(0.688, 0.322, z * 1.62), Palette.INK, Vector3.ONE, 5)
		k.cone(0.035, 0.02, 0.17, Vector3(0.16, -0.18, z * 2.4), MeshKit.TINT, 5, Vector3(0, 0, 0.5))
		k.cone(0.04, 0.02, 0.17, Vector3(-0.2, -0.17, z * 2.4), MeshKit.TINT, 5, Vector3(0, 0, 0.6))
	for i in 5:  # tail, thinning out
		k.ball(0.115 - i * 0.02, Vector3(-0.38 - i * 0.15, 0.01 + sin(i * 0.9) * 0.05, 0), MeshKit.TINT, Vector3(1.5, 0.85, 0.85), 7)
	k.cone(0.09, 0.0, 0.16, Vector3(-1.12, -0.01, 0), belly, 4, Vector3(0, 0, PI / 2))
	for i in 7:
		k.cone(0.035, 0.0, 0.1, Vector3(0.36 - i * 0.17 if i > 2 else 0.5 - i * 0.1, 0.2 - absf(i - 3) * 0.012 + (0.1 if i < 2 else 0.0), 0), belly, 4)
	for side: float in [1.0, -1.0]:
		k.part(5 if side > 0 else 6, 0.08)
		var root_a := Vector3(0.2, 0.08, 0.12 * side)
		var root_b := Vector3(-0.22, 0.08, 0.12 * side)
		var elbow := Vector3(0.24, 0.16, 0.52 * side)
		var tip := Vector3(-0.02, 0.1, 1.05 * side)
		var mid := Vector3(-0.3, 0.08, 0.72 * side)
		var low := Vector3(-0.36, 0.07, 0.4 * side)
		for face: Array in [[root_a, elbow, low, root_b], [elbow, tip, mid, low]]:
			k.quad(face[0], face[1], face[2], face[3], belly, Palette.THATCH)
			k.quad(face[3], face[2], face[1], face[0], belly, Palette.THATCH)
		k.cone(0.03, 0.022, 0.42, (root_a + elbow) / 2.0, MeshKit.TINT, 5, Vector3(1.38 * side, 0, 0))
		k.cone(0.022, 0.008, 0.6, (elbow + tip) / 2.0, MeshKit.TINT, 5, Basis(Quaternion(Vector3.UP, (tip - elbow).normalized())).get_euler())
	k.part(0).from(Vector3(-0.03, 0.12, 0))
	k.cone(0.1, 0.09, 0.05, Vector3(0, 0.05, 0), Palette.WOOD_DARK, 8)
	k.cone(0.085, 0.05, 0.17, Vector3(0, 0.15, 0), Palette.STEEL, 8)
	k.ball(0.058, Vector3(0.005, 0.27, 0), Palette.SKIN)
	k.cone(0.068, 0.0, 0.1, Vector3(0, 0.33, 0), Palette.GOLD, 8)
	k.from(Vector3.ZERO)


const FUR := Color("a98262")
const FUR_DARK := Color("75564c")
const BONE := Color("efe6d2")
const BONE_LOW := Color("c9b79c")
const CHAR := Color("3a3238")
const HIDE := Color("c04a3a")
const HIDE_DARK := Color("9a3d42")
const EGGS: Array[Color] = [Color("e8734a"), Color("8b6fd0"), Color("4fb0a8"), Color("f0c050")]


## Dragon hunters: furs, a bone mask with little horns, nothing like the raiders' pointed hoods.
static func _hunter_body(k: MeshKit, cloak: Color) -> void:
	k.part(1, 0.1).box(Vector3(0.055, 0.1, 0.055), Vector3(0, 0.05, 0.042), FUR_DARK)
	k.part(2, 0.1).box(Vector3(0.055, 0.1, 0.055), Vector3(0, 0.05, -0.042), FUR_DARK)
	k.part(0).cone(0.115, 0.075, 0.2, Vector3(0, 0.19, 0), cloak, 8)
	k.cone(0.125, 0.1, 0.06, Vector3(-0.005, 0.285, 0), FUR.lightened(0.25), 9)  # a thick collar
	k.ball(0.07, Vector3(0.0, 0.365, 0), FUR_DARK, Vector3(1, 1, 1), 8)
	k.ball(0.055, Vector3(0.028, 0.36, 0), BONE, Vector3(0.8, 1.05, 0.95), 8)
	for z: float in [0.024, -0.024]:
		k.box(Vector3(0.014, 0.022, 0.018), Vector3(0.07, 0.368, z), Palette.INK)
		k.cone(0.016, 0.0, 0.09, Vector3(-0.005, 0.445, z * 2.4), BONE, 5, Vector3(signf(z) * 0.5, 0, 0.2))


static func _hunter(k: MeshKit) -> void:
	_hunter_body(k, HIDE_DARK)
	k.part(3, 0.25).box(Vector3(0.035, 0.1, 0.035), Vector3(0.02, 0.21, 0.105), FUR)
	k.cone(0.011, 0.011, 0.46, Vector3(0.09, 0.19, 0.105), Palette.WOOD, 5, Vector3(0, 0, -PI / 2 + 0.15))
	k.cone(0.028, 0.0, 0.1, Vector3(0.36, 0.23, 0.105), BONE, 4, Vector3(0, 0, -PI / 2 + 0.15))


## Small, quick, with an empty sack.
static func _thief(k: MeshKit) -> void:
	_hunter_body(k, Color("7d9558"))
	k.part(4, 0.25).ball(0.07, Vector3(-0.11, 0.2, 0), Palette.THATCH.darkened(0.15), Vector3(0.9, 1.2, 1.1), 7)
	k.part(3, 0.25).box(Vector3(0.03, 0.1, 0.03), Vector3(0.03, 0.21, 0.1), FUR)


static func _netter(k: MeshKit) -> void:
	_hunter_body(k, Color("5d8596"))
	k.part(3, 0.25).box(Vector3(0.035, 0.12, 0.035), Vector3(0.03, 0.24, 0.11), FUR)
	for i in 3:  # a rolled net, ready to throw
		k.cone(0.075 - i * 0.018, 0.075 - i * 0.018, 0.022, Vector3(0.06, 0.3 + i * 0.022, 0.12), Palette.THATCH.lightened(0.2 * (i % 2)), 9)
	k.part(4, 0.25).cone(0.012, 0.012, 0.4, Vector3(0.05, 0.22, -0.12), Palette.WOOD, 5, Vector3(0, 0, -0.3))


## with: club, harpoon, sack, net, or king (all of it, in dragon bone).
static func _big_hunter(k: MeshKit, s: float, with: String) -> void:
	var cloak: Color = {"club": FUR, "harpoon": Color("5d8596"), "sack": Color("7d9558"), "net": HIDE_DARK, "king": HIDE}[with]
	for side: float in [1.0, -1.0]:
		k.part(1 if side > 0 else 2, 0.22 * s).box(Vector3(0.13, 0.22, 0.12) * s, Vector3(0, 0.11, 0.09 * side) * s, FUR_DARK)
	k.part(0).ball(0.22 * s, Vector3(0, 0.42, 0) * s, cloak, Vector3(0.95, 1.05, 1.15), 10)
	k.cone(0.215 * s, 0.17 * s, 0.13 * s, Vector3(0, 0.27, 0) * s, FUR_DARK, 9)
	k.cone(0.25 * s, 0.18 * s, 0.1 * s, Vector3(-0.01, 0.57, 0) * s, FUR.lightened(0.25), 10)
	k.ball(0.13 * s, Vector3(0.02, 0.7, 0) * s, FUR_DARK, Vector3.ONE, 9)
	k.ball(0.115 * s, Vector3(0.065, 0.69, 0) * s, BONE, Vector3(0.8, 1.05, 0.95), 9)
	for z: float in [0.045, -0.045]:
		k.box(Vector3(0.024, 0.036, 0.034) * s, Vector3(0.15, 0.705, z) * s, Palette.INK)
		k.cone(0.03 * s, 0.0, (0.16 if with == "club" else 0.26) * s, Vector3(0.0, 0.86, z * 2.5) * s, BONE, 6, Vector3(signf(z) * 0.6, 0, 0.15))
	k.part(4, 0.52 * s).cone(0.06 * s, 0.075 * s, 0.32 * s, Vector3(0.03, 0.37, -0.27) * s, cloak.darkened(0.15), 7)
	k.part(3, 0.52 * s).cone(0.06 * s, 0.075 * s, 0.32 * s, Vector3(0.03, 0.37, 0.27) * s, cloak.darkened(0.15), 7)
	match with:
		"club":
			k.cone(0.035 * s, 0.07 * s, 0.55 * s, Vector3(0.27, 0.27, 0.27) * s, BONE, 7, Vector3(0, 0, -PI / 2 + 0.25))
			for z: float in [0.05, -0.05]:
				k.ball(0.06 * s, Vector3(0.53, 0.34, 0.27 + z) * s, BONE, Vector3.ONE, 7)
		"harpoon":
			k.cone(0.022 * s, 0.022 * s, 1.0 * s, Vector3(0.2, 0.3, 0.27) * s, Palette.WOOD, 6, Vector3(0, 0, -PI / 2 + 0.2))
			k.cone(0.06 * s, 0.0, 0.2 * s, Vector3(0.78, 0.42, 0.27) * s, Palette.STEEL, 4, Vector3(0, 0, -PI / 2 + 0.2))
			k.part(0)
			for i in 3:  # spare ones on the back
				k.cone(0.016 * s, 0.016 * s, 0.8 * s, Vector3(-0.2, 0.6, (i - 1) * 0.08) * s, Palette.WOOD, 5, Vector3((i - 1) * 0.25, 0, 0.25))
				k.cone(0.04 * s, 0.0, 0.12 * s, Vector3(-0.31, 1.03, (i - 1) * 0.19) * s, Palette.STEEL, 4)
		"sack", "net", "king":
			if with != "net":
				k.part(0).cone(0.13 * s, 0.2 * s, 0.32 * s, Vector3(-0.25, 0.5, 0) * s, Palette.THATCH, 10)  # the basket
				k.cone(0.215 * s, 0.215 * s, 0.05 * s, Vector3(-0.25, 0.66, 0) * s, Palette.WOOD, 10)
				for i in 4:
					var a := i * TAU / 4.0 + 0.4
					_egg(k, Vector3(-0.25 + cos(a) * 0.09, 0.68, sin(a) * 0.09) * s, 0.8 * s, i)
			if with == "net":
				k.part(3, 0.52 * s)
				for i in 4:
					k.cone((0.16 - i * 0.03) * s, (0.16 - i * 0.03) * s, 0.04 * s, Vector3(0.12, 0.2 + i * 0.035, 0.3) * s, Palette.THATCH.lightened(0.2 * (i % 2)), 11)
				k.part(0)
				for i in 5:  # a cape of netting
					k.box(Vector3(0.02, 0.5, 0.02) * s, Vector3(-0.22, 0.4, (i - 2) * 0.09) * s, Palette.THATCH.lightened(0.2), Vector3(0, 0, -0.2))
					k.box(Vector3(0.02, 0.02, 0.42) * s, Vector3(-0.17 - i * 0.022, 0.6 - i * 0.1, 0) * s, Palette.THATCH.lightened(0.2))
			if with == "king":
				k.part(0)
				for i in 3:  # ribs for armor
					for side: float in [1.0, -1.0]:
						k.cone(0.03 * s, 0.015 * s, 0.26 * s, Vector3(0.16, 0.34 + i * 0.09, 0.09 * side) * s, BONE, 6, Vector3(1.2 * side, 0.7 * side, 0))
				k.ball(0.11 * s, Vector3(0.0, 0.6, 0.24) * s, BONE, Vector3(1.2, 0.8, 1), 8)
				k.ball(0.11 * s, Vector3(0.0, 0.6, -0.24) * s, BONE, Vector3(1.2, 0.8, 1), 8)
				for i in 5:
					var a := (i - 2) * 0.55
					k.cone(0.025 * s, 0.0, 0.2 * s, Vector3(-0.02 + cos(a) * 0.02, 0.9, sin(a) * 0.12) * s, BONE, 5, Vector3(sin(a) * 0.5, 0, 0.1))
				k.part(3, 0.52 * s).cone(0.03 * s, 0.03 * s, 0.75 * s, Vector3(0.25, 0.28, 0.27) * s, FUR_DARK, 6, Vector3(0, 0, -PI / 2 + 0.25))
				for side: float in [1.0, -1.0]:  # an axe of two dragon teeth
					k.cone(0.09 * s, 0.0, 0.3 * s, Vector3(0.55, 0.36 + 0.14 * side, 0.27) * s, BONE, 5, Vector3(0, 0, 0.25 if side > 0 else PI + 0.25))


static func _egg(k: MeshKit, at: Vector3, s: float, which: int) -> void:
	var c: Color = EGGS[which % EGGS.size()]
	k.ball(0.085 * s, at + Vector3(0, 0.09, 0) * s, c, Vector3(1, 1.32, 1), 10)
	for i in 5:
		var a := i * 2.4
		k.ball(0.022 * s, at + Vector3(cos(a) * 0.072, 0.06 + i * 0.022, sin(a) * 0.072) * s, c.lightened(0.45), Vector3.ONE, 5)


## A ring of straw and sticks. The eggs themselves are its crew, so they can go missing one by one.
static func _straw(k: MeshKit, out: float, sticks: int) -> void:
	k.cone(out * 0.95, out * 0.8, 0.07, Vector3(0, 0.035, 0), Palette.THATCH.darkened(0.2), 14)
	for ring in 3:
		for i in sticks + 4:
			var a := (i + ring * 0.37) * TAU / (sticks + 4)
			k.box(Vector3(out * 0.72, 0.045, 0.05), Vector3(cos(a) * out, 0.06 + ring * 0.055, sin(a) * out), [Palette.THATCH, Palette.WOOD, Palette.THATCH.lightened(0.2)][(i + ring) % 3], Vector3(0.1 * (i % 3 - 1), -a + PI / 2.0 + 0.25 * (ring - 1), 0.1 * (i % 2)))


## The nest at home, big enough for a dragon to land in, with a bowl of straw on a rocky perch.
static func _dragon_nest(k: MeshKit) -> void:
	k.cone(0.44, 0.3, 0.4, Vector3(0, 0.2, 0), Palette.STONE_DARK, 8)
	for i in 5:
		var a := TAU * i / 5.0 + 0.3
		k.cone(0.07, 0.0, 0.42, Vector3(cos(a) * 0.36, 0.42, sin(a) * 0.36), Palette.STONE, 5, Vector3(sin(a) * 0.3, 0, cos(a) * -0.3))
	k.from(Vector3(0, 0.38, 0))
	_straw(k, 0.3, 8)
	k.ball(0.07, Vector3(0.1, 0.12, 0.05), BONE, Vector3(1, 0.5, 1), 8)  # the shell it came out of
	k.ball(0.05, Vector3(-0.08, 0.12, -0.1), BONE, Vector3(1, 0.5, 1), 7)
	k.from(Vector3.ZERO)


## The mother's nest: bones and burned logs round twelve eggs.
static func _great_nest(k: MeshKit) -> void:
	k.cone(0.5, 0.44, 0.1, Vector3(0, 0.05, 0), CHAR, 14)
	for i in 16:
		var a := i * TAU / 16.0
		k.box(Vector3(0.36, 0.08, 0.08), Vector3(cos(a) * 0.44, 0.12 + (i % 3) * 0.05, sin(a) * 0.44), CHAR.lightened(0.06 * (i % 3)), Vector3(0.1 * (i % 3 - 1), -a + PI / 2.0 + 0.2, 0.08 * (i % 2)))
	for i in 9:  # big ribs standing round it, leaning in
		var a := (i + 0.5) * TAU / 9.0
		var foot := Vector3(cos(a) * 0.5, 0.0, sin(a) * 0.5)
		k.cone(0.045, 0.034, 0.36, foot + Vector3(cos(a) * 0.03, 0.18, sin(a) * 0.03), BONE, 6, Vector3(sin(a) * 0.18, 0, -cos(a) * 0.18))
		k.cone(0.034, 0.0, 0.34, foot + Vector3(-cos(a) * 0.03, 0.48, -sin(a) * 0.03), BONE, 6, Vector3(-sin(a) * 0.5, 0, cos(a) * 0.5))
	for i in 3:
		k.box(Vector3(0.012, 0.012, 0.012), Vector3.ZERO, BONE)


## Over a trapped soldier.
static func _net(k: MeshKit) -> void:
	for i in 6:
		var a := i * PI / 6.0
		for part in 8:
			var b := part * PI / 8.0
			var c := (part + 1) * PI / 8.0
			var p := Vector3(cos(a) * cos(b) * 0.19, 0.02 + sin(b) * 0.44, sin(a) * cos(b) * 0.19)
			var q := Vector3(cos(a) * cos(c) * 0.19, 0.02 + sin(c) * 0.44, sin(a) * cos(c) * 0.19)
			k.cone(0.009, 0.009, p.distance_to(q), (p + q) / 2.0, Palette.PAPER, 4, Basis(Quaternion(Vector3.UP, (q - p).normalized())).get_euler())
	for ring in 3:
		var y := 0.1 + ring * 0.12
		var r := 0.19 * cos(asin(minf(0.98, (y - 0.02) / 0.44)))
		for i in 10:
			var a := i * TAU / 10.0
			k.box(Vector3(0.012, 0.012, r * 0.65), Vector3(cos(a) * r, y, sin(a) * r), Palette.PAPER, Vector3(0, -a, 0))


## The mother dragon. Three times a ridden one: long neck, crown of horns, scarred wings.
static func _mother(k: MeshKit) -> void:
	var belly := Color("e8a860")
	var spike := Color("54424f")
	var skin := HIDE
	k.part(0).ball(0.42, Vector3(0, 0, 0), skin, Vector3(1.75, 0.92, 1.0), 14)
	k.ball(0.37, Vector3(0.04, -0.12, 0), belly, Vector3(1.75, 0.8, 0.82), 12)
	for i in 6:  # neck, curving up and forward
		var t := i / 5.0
		k.ball(0.25 - t * 0.09, Vector3(0.6 + t * 0.62, 0.12 + sin(t * 1.7) * 0.42, 0), skin, Vector3(1.15, 1, 0.95), 10)
		k.ball(0.2 - t * 0.07, Vector3(0.64 + t * 0.62, 0.04 + sin(t * 1.7) * 0.42, 0), belly, Vector3(1.1, 1, 0.8), 8)
	k.ball(0.2, Vector3(1.4, 0.58, 0), skin, Vector3(1.3, 0.85, 1.0), 11)
	k.cone(0.15, 0.09, 0.34, Vector3(1.66, 0.52, 0), skin, 9, Vector3(0, 0, -PI / 2 - 0.12))
	k.cone(0.11, 0.06, 0.28, Vector3(1.6, 0.41, 0), belly, 8, Vector3(0, 0, -PI / 2 - 0.3))  # jaw
	for side: float in [1.0, -1.0]:
		k.ball(0.045, Vector3(1.5, 0.67, 0.13 * side), Palette.GOLD, Vector3.ONE, 8)
		k.ball(0.022, Vector3(1.532, 0.675, 0.15 * side), Palette.INK, Vector3(0.7, 1.4, 0.7), 6)
		k.cone(0.05, 0.02, 0.12, Vector3(1.46, 0.75, 0.13 * side), skin.darkened(0.2), 5, Vector3(0, 0, 0.9))  # brows
		for h in 3:
			k.cone(0.055 - h * 0.012, 0.0, 0.46 - h * 0.12, Vector3(1.2 - h * 0.05, 0.8 - h * 0.12, (0.09 + h * 0.06) * side), spike, 6, Vector3(0.25 * side + h * 0.25 * side, 0, 1.0))
		k.cone(0.025, 0.0, 0.08, Vector3(1.78, 0.42, 0.05 * side), Palette.PAPER, 4)
		for leg: float in [0.42, -0.42]:
			k.cone(0.12, 0.07, 0.36, Vector3(leg, -0.36, 0.26 * side), skin.darkened(0.12), 8, Vector3(0, 0, 0.25))
			for toe in 3:
				k.cone(0.03, 0.0, 0.13, Vector3(leg + 0.1, -0.54, (0.2 + toe * 0.06) * side), spike, 5, Vector3(0, 0, -PI / 2 + 0.2))
	for i in 9:  # tail
		var t := i / 8.0
		k.ball(0.27 - t * 0.21, Vector3(-0.72 - t * 1.35, 0.02 + sin(t * 2.6) * 0.14, sin(t * 3.0) * 0.16), skin, Vector3(1.35, 0.9, 0.95), 9)
	k.cone(0.17, 0.0, 0.34, Vector3(-2.22, 0.08, 0.02), spike, 4, Vector3(0, 0, PI / 2))
	for i in 13:  # spikes down the back
		var x := 1.05 - i * 0.24
		k.cone(0.06, 0.0, 0.24 - absf(i - 5) * 0.012, Vector3(x, (0.72 if i == 0 else (0.56 if i == 1 else 0.42 - maxf(0.0, i - 6) * 0.045)), 0), spike, 5, Vector3(0, 0, 0.35))
	for side: float in [1.0, -1.0]:
		k.part(5 if side > 0 else 6, 0.2)
		var root_a := Vector3(0.45, 0.2, 0.26 * side)
		var root_b := Vector3(-0.5, 0.18, 0.26 * side)
		var elbow := Vector3(0.62, 0.42, 1.15 * side)
		var tips: Array[Vector3] = [Vector3(0.25, 0.24, 2.45 * side), Vector3(-0.42, 0.18, 2.0 * side), Vector3(-0.8, 0.14, 1.35 * side), Vector3(-0.85, 0.14, 0.7 * side)]
		var last := elbow
		for tip in tips:
			for face: Array in [[elbow, last, tip, elbow], [elbow, tip, last, elbow]]:
				if last != elbow:
					k.quad(face[0], face[1], face[2], face[2], HIDE_DARK.lightened(0.18), HIDE_DARK)
			k.cone(0.04, 0.012, elbow.distance_to(tip), (elbow + tip) / 2.0, skin.darkened(0.1), 5, Basis(Quaternion(Vector3.UP, (tip - elbow).normalized())).get_euler())
			last = tip
		for face: Array in [[root_a, elbow, last, root_b], [root_b, last, elbow, root_a]]:
			k.quad(face[0], face[1], face[2], face[3], HIDE_DARK.lightened(0.18), HIDE_DARK)
		k.cone(0.09, 0.06, root_a.distance_to(elbow), (root_a + elbow) / 2.0, skin, 7, Basis(Quaternion(Vector3.UP, (elbow - root_a).normalized())).get_euler())
		k.cone(0.05, 0.0, 0.2, elbow + Vector3(0.08, 0.1, 0), spike, 5, Vector3(0, 0, -0.6))


# ---------------------------------------------------------------- a dragon graveyard

## Ribs to walk under: a tile wide and taller than a soldier.
static func _ribs(k: MeshKit) -> void:
	for i in 5:
		var x := (i - 2) * 0.36
		var big := 1.0 - absf(i - 1.6) * 0.13
		for side: float in [1.0, -1.0]:
			var from := Vector3(x, 1.12 * big, 0)
			for part in 5:
				var a := (part + 1) / 5.0 * 1.75
				var to := Vector3(x + part * 0.02, 1.12 * big * cos(a * 0.92) + 0.02, sin(a) * 0.72 * big * side)
				k.cone(0.06 - part * 0.009, 0.052 - part * 0.009, from.distance_to(to) + 0.03, (from + to) / 2.0, BONE if part < 3 else BONE_LOW, 6, Basis(Quaternion(Vector3.UP, (to - from).normalized())).get_euler())
				from = to
		k.ball(0.11, Vector3(x, 1.14 * big, 0), BONE, Vector3(1.3, 0.9, 1), 8)
		k.cone(0.05, 0.0, 0.2, Vector3(x, 1.28 * big, 0), BONE, 5)


## As big as a house, half sunk in the ash.
static func _skull(k: MeshKit) -> void:
	k.ball(0.42, Vector3(-0.2, 0.34, 0), BONE, Vector3(1.15, 0.85, 1.0), 12)
	k.box(Vector3(0.62, 0.26, 0.44), Vector3(0.36, 0.28, 0), BONE)
	k.cone(0.24, 0.17, 0.3, Vector3(0.72, 0.27, 0), BONE, 8, Vector3(0, 0, -PI / 2))
	k.box(Vector3(0.75, 0.1, 0.36), Vector3(0.38, 0.05, 0), BONE_LOW)
	for side: float in [1.0, -1.0]:
		k.ball(0.13, Vector3(0.08, 0.42, 0.29 * side), Palette.INK, Vector3(1.1, 1, 0.7), 9)
		k.ball(0.045, Vector3(0.1, 0.42, 0.35 * side), Palette.EMBER, Vector3.ONE, 6)
		k.ball(0.045, Vector3(0.8, 0.36, 0.09 * side), Palette.INK, Vector3.ONE, 6)
		k.cone(0.11, 0.0, 0.7, Vector3(-0.55, 0.7, 0.28 * side), BONE_LOW, 7, Vector3(0.35 * side, 0, 0.95))
		for i in 5:
			k.cone(0.045, 0.0, 0.16, Vector3(0.18 + i * 0.13, 0.13, 0.2 * side), Palette.PAPER, 5, Vector3(PI, 0, 0))


static func _spine(k: MeshKit) -> void:
	for i in 9:
		var t := i / 8.0
		var at := Vector3((t - 0.5) * 1.7, 0.1 + sin(t * PI) * 0.12, sin(t * 4.0) * 0.16)
		var big := 0.13 - absf(t - 0.35) * 0.09
		k.ball(big, at, BONE if i % 2 else BONE_LOW, Vector3(0.85, 1, 1.15), 7)
		k.cone(big * 0.55, 0.0, big * 2.4, at + Vector3(0, big * 1.4, 0), BONE, 5, Vector3(0, 0, 0.3))


static func _bone(k: MeshKit) -> void:
	k.cone(0.028, 0.028, 0.3, Vector3(0, 0.035, 0), BONE, 6, Vector3(0, 0, PI / 2 - 0.1))
	for x: float in [0.15, -0.15]:
		for z: float in [0.028, -0.028]:
			k.ball(0.036, Vector3(x, 0.04 + x * 0.1, z), BONE, Vector3.ONE, 6)


## A black tooth of rock standing in the sea.
static func _spire(k: MeshKit) -> void:
	k.cone(0.5, 0.05, 2.3, Vector3(0, 0.9, 0), Color("3b323c"), 6, Vector3(0.08, 0.4, 0.1))
	k.cone(0.34, 0.0, 1.3, Vector3(0.42, 0.45, 0.12), Color("4a4049"), 5, Vector3(0.1, 0, -0.18))
	k.cone(0.3, 0.0, 0.9, Vector3(-0.3, 0.3, -0.28), Color("2f2831"), 5, Vector3(-0.15, 0, 0.2))


static func _burned_tree(k: MeshKit) -> void:
	k.cone(0.05, 0.025, 0.55, Vector3(0, 0.27, 0), CHAR, 6, Vector3(0.05, 0, 0.08))
	k.cone(0.022, 0.0, 0.26, Vector3(0.09, 0.42, 0.02), CHAR, 5, Vector3(0, 0, -0.95))
	k.cone(0.02, 0.0, 0.22, Vector3(-0.09, 0.36, 0.03), CHAR.lightened(0.06), 5, Vector3(0.3, 0, 0.9))
	k.cone(0.018, 0.0, 0.2, Vector3(-0.02, 0.5, -0.07), CHAR, 5, Vector3(-0.8, 0, 0))
	k.cone(0.085, 0.045, 0.07, Vector3(0, 0.03, 0), CHAR.darkened(0.2), 7)


static func _rock_dark(k: MeshKit) -> void:
	k.ball(0.14, Vector3(0, 0.05, 0), Color("443a45"), Vector3(1.2, 0.8, 1), 5)
	k.cone(0.07, 0.0, 0.26, Vector3(0.08, 0.13, 0.05), Color("564a55"), 5, Vector3(0.1, 0, -0.2))


## What is left of a house: two black walls and fallen beams.
static func _ruin(k: MeshKit) -> void:
	k.box(Vector3(0.05, 0.26, 0.42), Vector3(-0.2, 0.13, 0), CHAR.lightened(0.12))
	k.box(Vector3(0.36, 0.17, 0.05), Vector3(0, 0.085, -0.2), CHAR.lightened(0.18))
	k.box(Vector3(0.05, 0.14, 0.12), Vector3(-0.2, 0.3, -0.12), CHAR)
	k.box(Vector3(0.56, 0.05, 0.05), Vector3(0.03, 0.12, 0.05), CHAR, Vector3(0, 0.5, 0.4))
	k.box(Vector3(0.44, 0.045, 0.045), Vector3(0.1, 0.05, 0.14), Palette.WOOD_DARK, Vector3(0, -0.4, 0.08))
	k.ball(0.1, Vector3(0.08, 0.02, -0.04), CHAR.darkened(0.2), Vector3(1.5, 0.5, 1.2), 6)
	k.ball(0.022, Vector3(0.12, 0.075, 0.0), Palette.EMBER, Vector3.ONE, 5)
	k.ball(0.018, Vector3(0.02, 0.07, -0.06), Palette.EMBER, Vector3.ONE, 5)


static func _tent(k: MeshKit) -> void:
	k.cone(0.3, 0.02, 0.48, Vector3(0, 0.24, 0), FUR.lightened(0.2), 6)
	k.cone(0.305, 0.24, 0.1, Vector3(0, 0.05, 0), HIDE_DARK, 6)
	k.box(Vector3(0.03, 0.24, 0.14), Vector3(0.24, 0.12, 0), Palette.INK, Vector3(0, 0, 0.5))
	for i in 3:
		k.cone(0.012, 0.01, 0.2, Vector3(cos(i * 2.1) * 0.03, 0.53, sin(i * 2.1) * 0.03), Palette.WOOD_DARK, 4, Vector3(sin(i * 2.1) * 0.4, 0, -cos(i * 2.1) * 0.4))


static func _totem(k: MeshKit) -> void:
	k.cone(0.03, 0.025, 0.6, Vector3(0, 0.3, 0), Palette.WOOD_DARK, 6)
	k.ball(0.09, Vector3(0.02, 0.62, 0), BONE, Vector3(1.2, 0.9, 1), 8)
	k.cone(0.05, 0.035, 0.1, Vector3(0.12, 0.59, 0), BONE, 6, Vector3(0, 0, -PI / 2))
	for z: float in [0.05, -0.05]:
		k.ball(0.022, Vector3(0.075, 0.645, z), Palette.INK, Vector3.ONE, 5)
		k.cone(0.02, 0.0, 0.18, Vector3(-0.04, 0.72, z * 1.6), BONE_LOW, 5, Vector3(signf(z) * 0.7, 0, 0.5))
	k.box(Vector3(0.02, 0.2, 0.12), Vector3(0.03, 0.42, 0), HIDE)


static func _pine(k: MeshKit) -> void:
	k.cone(0.035, 0.03, 0.16, Vector3(0, 0.08, 0), Palette.WOOD_DARK, 5)
	for i in 3:
		k.cone(0.2 - i * 0.05, 0.0, 0.28, Vector3(0, 0.26 + i * 0.15, 0), Palette.LEAF.darkened(0.22 - i * 0.05), 7)


static func _stronghold(k: MeshKit) -> void:
	_stakes(k, 0.48, 20, 0.28)
	_wall(k, 0.44, 0.3, 0.2)
	k.box(Vector3(0.66, 0.72, 0.5), Vector3(0, 0.36, 0), Palette.STONE)
	k.box(Vector3(0.7, 0.06, 0.54), Vector3(0, 0.62, 0), Palette.WOOD)
	k.box(Vector3(0.74, 0.08, 0.58), Vector3(0, 0.86, 0), Palette.WOOD_DARK)
	k.box(Vector3(0.68, 0.14, 0.52), Vector3(0, 0.77, 0), Palette.PAPER)
	for x: float in [-0.33, -0.11, 0.11, 0.33]:
		for z: float in [-0.26, 0.26]:
			k.box(Vector3(0.11, 0.1, 0.06), Vector3(x, 0.95, z), Palette.STONE)
	for x: float in [-0.35, 0.35]:
		k.box(Vector3(0.06, 0.1, 0.14), Vector3(x, 0.95, 0), Palette.STONE)
	for x: float in [-0.18, 0.0, 0.18]:
		for z: float in [-0.255, 0.255]:
			k.box(Vector3(0.07, 0.13, 0.02), Vector3(x, 0.45, z), Palette.GOLD)
	k.cone(0.02, 0.02, 0.5, Vector3(0, 1.12, 0), Palette.WOOD_DARK, 5)
	k.box(Vector3(0.24, 0.16, 0.012), Vector3(0.13, 1.28, 0), Palette.GOLD)


static func _rat(k: MeshKit) -> void:
	k.part(1, 0.05).box(Vector3(0.025, 0.05, 0.09), Vector3(0.05, 0.025, 0), Palette.INK)
	k.part(2, 0.05).box(Vector3(0.025, 0.05, 0.09), Vector3(-0.05, 0.025, 0), Palette.INK)
	k.part(0).ball(0.065, Vector3(-0.01, 0.075, 0), Palette.RAT, Vector3(1.5, 0.95, 1.0))
	k.cone(0.042, 0.008, 0.09, Vector3(0.115, 0.085, 0), Palette.RAT, 6, Vector3(0, 0, -PI / 2))
	k.ball(0.022, Vector3(0.08, 0.13, 0.035), Color("d99a9a"))
	k.ball(0.022, Vector3(0.08, 0.13, -0.035), Color("d99a9a"))
	k.ball(0.01, Vector3(0.125, 0.1, 0.022), Palette.FOE_GLOW)
	k.ball(0.01, Vector3(0.125, 0.1, -0.022), Palette.FOE_GLOW)
	k.part(4, 0.07).cone(0.014, 0.003, 0.17, Vector3(-0.17, 0.09, 0), Color("d99a9a"), 5, Vector3(0, 0, 1.3))


## Something is not right about this sheep: it has a fuse.
static func _sheep(k: MeshKit) -> void:
	for z: float in [0.05, -0.05]:
		k.part(1, 0.09).box(Vector3(0.03, 0.09, 0.03), Vector3(0.07 * signf(z), 0.045, z), Palette.INK)
		k.part(2, 0.09).box(Vector3(0.03, 0.09, 0.03), Vector3(-0.07 * signf(z), 0.045, z), Palette.INK)
	k.part(0).ball(0.12, Vector3(0, 0.17, 0), Palette.WOOL, Vector3(1.25, 0.95, 1.0), 10)
	for p: Vector3 in [Vector3(0.08, 0.23, 0.05), Vector3(-0.08, 0.23, -0.04), Vector3(-0.1, 0.17, 0.07), Vector3(0.05, 0.18, -0.09)]:
		k.ball(0.065, p, Palette.WOOL)
	k.ball(0.055, Vector3(0.17, 0.21, 0), Palette.INK, Vector3(1.2, 1, 0.85))
	k.box(Vector3(0.02, 0.018, 0.17), Vector3(0.15, 0.24, 0), Palette.INK)
	k.ball(0.013, Vector3(0.215, 0.23, 0.028), Color.WHITE)
	k.ball(0.013, Vector3(0.215, 0.23, -0.028), Color.WHITE)
	k.cone(0.01, 0.01, 0.12, Vector3(-0.03, 0.33, 0), Palette.WOOD_DARK, 5, Vector3(0, 0, 0.35))
	k.ball(0.026, Vector3(-0.055, 0.39, 0), Palette.EMBER)


static func _house(k: MeshKit) -> void:
	k.box(Vector3(0.6, 0.12, 0.48), Vector3(0, 0.06, 0), Palette.STONE_DARK)
	k.box(Vector3(0.54, 0.3, 0.42), Vector3(0, 0.25, 0), Palette.PAPER)
	for x: float in [-0.26, 0.0, 0.26]:
		k.box(Vector3(0.035, 0.32, 0.45), Vector3(x, 0.26, 0), Palette.WOOD)
	k.roof(Vector3(0.62, 0.36, 0.72), Vector3(0, 0.56, 0), Palette.THATCH, Vector3(0, PI / 2, 0))
	k.box(Vector3(0.74, 0.04, 0.05), Vector3(0, 0.735, 0), Palette.WOOD_DARK)
	k.box(Vector3(0.12, 0.2, 0.02), Vector3(-0.13, 0.2, 0.225), Palette.WOOD_DARK)
	k.box(Vector3(0.1, 0.1, 0.02), Vector3(0.13, 0.29, 0.225), Palette.GOLD)
	k.box(Vector3(0.1, 0.1, 0.02), Vector3(0.13, 0.29, -0.225), Palette.GOLD)
	k.box(Vector3(0.1, 0.3, 0.1), Vector3(0.18, 0.72, -0.1), Palette.STONE)


## Sharpened stakes leaning outward. Every tier has more of them, and longer.
static func _stakes(k: MeshKit, out: float, count: int, length: float) -> void:
	for i in count:
		var a := TAU * (i + 0.5) / count
		var way := Vector3(cos(a), 0, sin(a))
		k.cone(0.034, 0.0, length * 1.5, way * (out + length * 0.42) + Vector3(0, length * 0.5, 0), Palette.THATCH.lightened(0.25),
			5, Basis(Vector3(-way.z, 0, way.x), -0.85).get_euler())


## A square wall with a gate, like a tiny castle.
static func _wall(k: MeshKit, half: float, height: float, turrets: float) -> void:
	for side in 4:
		var a := side * PI / 2.0
		var way := Vector3(cos(a), 0, sin(a))
		k.box(Vector3(0.07, height, half * 2.0), way * half + Vector3(0, height / 2.0, 0), Palette.STONE_DARK, Vector3(0, -a, 0))
		for n in 5:
			var along := Vector3(-way.z, 0, way.x) * (n - 2) * half * 0.42
			k.box(Vector3(0.08, 0.055, 0.075), way * half + along + Vector3(0, height + 0.025, 0), Palette.STONE, Vector3(0, -a, 0))
		var corner := (way + Vector3(-way.z, 0, way.x)) * half
		k.cone(0.085, 0.075, height + turrets, corner + Vector3(0, (height + turrets) / 2.0, 0), Palette.STONE, 6)
		if turrets > 0.1:
			k.cone(0.115, 0.0, 0.16, corner + Vector3(0, height + turrets + 0.08, 0), Palette.THATCH, 6)
	k.box(Vector3(0.03, height * 0.75, 0.16), Vector3(half + 0.035, height * 0.37, 0), Palette.WOOD_DARK)


static func _crossbow(k: MeshKit, at: Vector3, turn: float, size := 1.0) -> void:
	var spin := Basis(Vector3.UP, -turn)
	var parts: Array = [[Vector3(0.34, 0.035, 0.045), Vector3(0.05, 0, 0), 0.0, Palette.WOOD],
		[Vector3(0.03, 0.03, 0.2), Vector3(0.15, 0.01, 0.09), 0.45, Palette.WOOD_DARK],
		[Vector3(0.03, 0.03, 0.2), Vector3(0.15, 0.01, -0.09), -0.45, Palette.WOOD_DARK],
		[Vector3(0.24, 0.014, 0.014), Vector3(0.12, 0.03, 0), 0.0, Palette.STEEL]]
	for p: Array in parts:
		k.box(p[0] * size, at + spin * (p[1] * size), p[3], Vector3(0, -turn - p[2], 0))


static func _rock_tower(k: MeshKit) -> void:
	k.cone(0.31, 0.27, 0.12, Vector3(0, 0.06, 0), Palette.STONE_DARK, 8)
	k.cone(0.22, 0.19, 0.42, Vector3(0, 0.32, 0), Palette.STONE, 8)
	k.box(Vector3(0.02, 0.18, 0.11), Vector3(0.215, 0.2, 0), Palette.WOOD_DARK)
	k.cone(0.2, 0.28, 0.07, Vector3(0, 0.56, 0), Palette.WOOD, 8)
	for i in 8:
		if i % 2 == 0:
			var a := TAU * (i + 0.5) / 8.0
			k.box(Vector3(0.04, 0.09, 0.15), Vector3(cos(a) * 0.26, 0.63, sin(a) * 0.26), Palette.WOOD_DARK, Vector3(0, -a, 0))
	k.from(Vector3(0.1, 0.6, -0.13))
	for p: Vector3 in [Vector3.ZERO, Vector3(0.06, 0, 0.03), Vector3(0.02, 0.05, 0.01)]:
		k.ball(0.04, p + Vector3(0, 0.02, 0), Palette.STONE_DARK, Vector3.ONE, 5)
	k.from(Vector3.ZERO)


static func _arrow_tower(k: MeshKit) -> void:
	_stakes(k, 0.27, 8, 0.2)
	k.cone(0.31, 0.25, 0.14, Vector3(0, 0.07, 0), Palette.STONE_DARK, 8)
	k.cone(0.22, 0.18, 0.7, Vector3(0, 0.46, 0), Palette.STONE, 8)
	k.box(Vector3(0.02, 0.2, 0.12), Vector3(0.225, 0.2, 0), Palette.WOOD_DARK)
	k.box(Vector3(0.02, 0.12, 0.04), Vector3(0.195, 0.6, 0), Palette.INK)
	k.cone(0.2, 0.29, 0.1, Vector3(0, 0.86, 0), Palette.WOOD, 8)
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		k.box(Vector3(0.05, 0.11, 0.12), Vector3(cos(a) * 0.26, 0.95, sin(a) * 0.26), Palette.WOOD, Vector3(0, -a, 0))
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		k.cone(0.016, 0.016, 0.28, Vector3(cos(a) * 0.2, 1.04, sin(a) * 0.2), Palette.WOOD_DARK, 5)
	k.cone(0.34, 0.0, 0.3, Vector3(0, 1.32, 0), Palette.THATCH, 8)


static func _crossbow_tower(k: MeshKit) -> void:
	_stakes(k, 0.36, 12, 0.24)
	_wall(k, 0.35, 0.16, 0.05)
	k.cone(0.25, 0.21, 0.95, Vector3(0, 0.5, 0), Palette.STONE, 8)
	k.cone(0.235, 0.235, 0.05, Vector3(0, 0.5, 0), Palette.WOOD_DARK, 8)
	k.box(Vector3(0.02, 0.14, 0.05), Vector3(0.22, 0.75, 0), Palette.INK)
	k.cone(0.22, 0.32, 0.12, Vector3(0, 1.02, 0), Palette.WOOD, 8)
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		k.box(Vector3(0.05, 0.12, 0.13), Vector3(cos(a) * 0.29, 1.13, sin(a) * 0.29), Palette.STONE, Vector3(0, -a, 0))
	k.cone(0.03, 0.03, 0.2, Vector3(0, 1.17, 0), Palette.WOOD_DARK, 6)


static func _crossbow_castle(k: MeshKit) -> void:
	_stakes(k, 0.46, 20, 0.3)
	_wall(k, 0.42, 0.3, 0.22)
	k.cone(0.29, 0.24, 1.1, Vector3(0, 0.55, 0), Palette.STONE, 8)
	for level: Array in [[0.72, 0.36], [1.2, 0.31]]:
		k.cone(0.24, level[1], 0.1, Vector3(0, level[0], 0), Palette.WOOD, 8)
		for i in 8:
			var a := TAU * (i + 0.5) / 8.0
			k.box(Vector3(0.05, 0.1, 0.12), Vector3(cos(a) * (level[1] - 0.03), level[0] + 0.1, sin(a) * (level[1] - 0.03)), Palette.GOLD if i % 2 else Palette.STONE, Vector3(0, -a, 0))
	k.cone(0.025, 0.025, 0.55, Vector3(-0.12, 1.5, -0.1), Palette.WOOD_DARK, 5)
	k.box(Vector3(0.22, 0.15, 0.012), Vector3(-0.24, 1.69, -0.1), Palette.GOLD)


static func _mage_tower(k: MeshKit) -> void:
	_stakes(k, 0.27, 8, 0.2)
	k.cone(0.31, 0.24, 0.14, Vector3(0, 0.07, 0), Palette.STONE_DARK, 6)
	k.cone(0.2, 0.15, 0.75, Vector3(0, 0.48, 0), Palette.MAGE_STONE, 6)
	k.box(Vector3(0.02, 0.2, 0.11), Vector3(0.175, 0.2, 0), Palette.INK)
	k.box(Vector3(0.02, 0.1, 0.05), Vector3(0.15, 0.62, 0), Palette.EMBER)
	k.cone(0.16, 0.24, 0.1, Vector3(0, 0.88, 0), Palette.MAGE, 6)
	k.cone(0.28, 0.06, 0.32, Vector3(0, 1.09, 0), Palette.MAGE, 6)
	k.cone(0.07, 0.03, 0.12, Vector3(0.01, 1.3, 0), Palette.MAGE, 6, Vector3(0, 0, -0.15))


static func _crystal_tower(k: MeshKit) -> void:
	_stakes(k, 0.36, 12, 0.24)
	_wall(k, 0.35, 0.16, 0.05)
	k.cone(0.24, 0.13, 0.95, Vector3(0, 0.5, 0), Palette.MAGE_STONE, 6)
	for i in 3:
		var a := TAU * i / 3.0
		k.cone(0.05, 0.0, 0.6, Vector3(cos(a) * 0.2, 1.1, sin(a) * 0.2), Palette.STONE_DARK, 5, Vector3(sin(a) * -0.25, 0, cos(a) * 0.25))
		k.box(Vector3(0.03, 0.2, 0.06), Vector3(cos(a + 1) * 0.2, 0.5, sin(a + 1) * 0.2), Palette.CRYSTAL, Vector3(0, -a - 1, 0))


static func _star_tower(k: MeshKit) -> void:
	_stakes(k, 0.46, 20, 0.3)
	_wall(k, 0.42, 0.3, 0.22)
	k.cone(0.29, 0.14, 1.25, Vector3(0, 0.62, 0), Palette.MAGE_STONE, 6)
	k.cone(0.24, 0.24, 0.05, Vector3(0, 0.62, 0), Palette.GOLD, 6)
	k.cone(0.14, 0.27, 0.12, Vector3(0, 1.28, 0), Palette.MAGE, 6)
	k.cone(0.28, 0.28, 0.03, Vector3(0, 1.35, 0), Palette.GOLD, 6)
	for i in 3:
		var a := TAU * i / 3.0
		k.cone(0.045, 0.0, 0.5, Vector3(cos(a) * 0.24, 1.58, sin(a) * 0.24), Palette.GOLD, 5, Vector3(sin(a) * 0.3, 0, cos(a) * -0.3))
		k.box(Vector3(0.03, 0.26, 0.07), Vector3(cos(a + 1) * 0.225, 0.42, sin(a + 1) * 0.225), Palette.CRYSTAL, Vector3(0, -a - 1, 0))


static func _stone_house(k: MeshKit) -> void:
	_stakes(k, 0.36, 10, 0.18)
	k.box(Vector3(0.62, 0.3, 0.5), Vector3(0, 0.15, 0), Palette.STONE_DARK)
	k.from(Vector3(0, 0.12, 0))
	_house(k)
	k.from(Vector3.ZERO)


static func _hall(k: MeshKit) -> void:
	_stakes(k, 0.42, 14, 0.24)
	_wall(k, 0.42, 0.2, 0.12)
	k.box(Vector3(0.6, 0.42, 0.44), Vector3(0, 0.21, 0), Palette.STONE)
	k.box(Vector3(0.62, 0.24, 0.46), Vector3(0, 0.52, 0), Palette.PAPER)
	for x: float in [-0.29, -0.1, 0.1, 0.29]:
		k.box(Vector3(0.035, 0.26, 0.48), Vector3(x, 0.52, 0), Palette.WOOD)
	k.roof(Vector3(0.64, 0.42, 0.8), Vector3(0, 0.85, 0), Palette.THATCH, Vector3(0, PI / 2, 0))
	k.box(Vector3(0.84, 0.045, 0.055), Vector3(0, 1.055, 0), Palette.GOLD)
	for x: float in [-0.2, 0.0, 0.2]:
		k.box(Vector3(0.07, 0.11, 0.02), Vector3(x, 0.52, 0.235), Palette.GOLD)
		k.box(Vector3(0.07, 0.11, 0.02), Vector3(x, 0.52, -0.235), Palette.GOLD)


static func crystal() -> ArrayMesh:
	if not _cache.has("crystal"):
		var k := MeshKit.new()
		k.cone(0.0, 0.13, 0.17, Vector3(0, -0.085, 0), Color("4fcfc4"), 5)
		k.cone(0.13, 0.0, 0.28, Vector3(0, 0.14, 0), Palette.CRYSTAL, 5)
		_cache["crystal"] = k.build()
	return _cache["crystal"]


static func _forge(k: MeshKit) -> void:
	k.box(Vector3(0.66, 0.08, 0.58), Vector3(0, 0.04, 0), Palette.STONE_DARK)
	k.box(Vector3(0.4, 0.34, 0.5), Vector3(-0.1, 0.24, 0), Palette.STONE)
	k.box(Vector3(0.03, 0.2, 0.24), Vector3(0.1, 0.2, 0), Palette.EMBER)
	k.box(Vector3(0.06, 0.05, 0.32), Vector3(0.11, 0.33, 0), Palette.STONE_DARK)
	k.box(Vector3(0.52, 0.05, 0.62), Vector3(-0.08, 0.44, 0), Palette.WOOD, Vector3(0, 0, -0.16))
	k.cone(0.13, 0.09, 0.55, Vector3(-0.18, 0.62, -0.12), Palette.STONE_DARK, 6)
	k.cone(0.07, 0.07, 0.02, Vector3(-0.18, 0.9, -0.12), Palette.EMBER, 6)
	k.box(Vector3(0.07, 0.1, 0.07), Vector3(0.25, 0.13, 0.14), Palette.WOOD_DARK)
	k.box(Vector3(0.14, 0.05, 0.07), Vector3(0.25, 0.2, 0.14), Palette.INK)


## Directions 0 to 3 are the sides of a tile. 4 to 7 are its corners: 4 is between 0 and 1, and so on round.
static func _way(dir: int) -> Vector3:
	if dir < 4:
		return Vector3(CoreIsland.DX[dir], 0, CoreIsland.DY[dir])
	return (_way(dir - 4) + _way((dir - 3) % 4)).normalized()


## A straight piece of something from one spot to another.
static func _beam(k: MeshKit, a: Vector3, b: Vector3, height: float, thick: float, color: Color) -> void:
	var way := b - a
	k.box(Vector3(way.length(), height, thick), (a + b) / 2.0 + Vector3(0, height / 2.0, 0), color, Vector3(0, -atan2(way.z, way.x), 0))


static func _plain_wall(k: MeshKit, arms: int) -> void:
	for dir in 8:
		if arms & (1 << dir):
			var way := _way(dir)
			var far := 0.5 if dir < 4 else 0.707
			_beam(k, Vector3.ZERO, way * far, 0.1, 0.16, Palette.STONE_DARK)
			for i in (4 if dir < 4 else 6):  # upright logs with sharpened tops
				var at := way * (0.06 + i * 0.125)
				k.cone(0.058, 0.055, 0.36, at + Vector3(0, 0.2, 0), Palette.WOOD if i % 2 else Palette.WOOD.lightened(0.12), 6)
				k.cone(0.055, 0.0, 0.1, at + Vector3(0, 0.43, 0), Palette.THATCH.lightened(0.2), 6)
	k.cone(0.09, 0.08, 0.46, Vector3(0, 0.23, 0), Palette.WOOD_DARK, 6)
	k.cone(0.08, 0.0, 0.12, Vector3(0, 0.52, 0), Palette.THATCH.lightened(0.2), 6)


## A stone wall with battlements between two spots.
static func _stone_piece(k: MeshKit, a: Vector3, b: Vector3) -> void:
	var way := (b - a).normalized()
	var side := Vector3(-way.z, 0, way.x)
	_beam(k, a, b, 0.42, 0.24, Palette.STONE)
	_beam(k, a, b, 0.08, 0.3, Palette.STONE_DARK)
	var long := a.distance_to(b)
	for i in maxi(1, roundi(long / 0.24)):
		for edge: float in [-0.1, 0.1]:
			k.box(Vector3(0.09, 0.09, 0.05), a.lerp(b, (i + 0.5) / maxi(1, roundi(long / 0.24))) + side * edge + Vector3(0, 0.46, 0),
				Palette.STONE_DARK, Vector3(0, -atan2(way.z, way.x), 0))


static func _stone_arms(k: MeshKit, arms: int, from: float) -> void:
	for dir in 8:
		if arms & (1 << dir):
			var far := 0.5 if dir < 4 else 0.707
			if far - from > 0.02:
				_stone_piece(k, _way(dir) * from, _way(dir) * far)


static func _archer_wall(k: MeshKit, arms: int) -> void:
	_stone_arms(k, arms, 0.0)
	k.cone(0.19, 0.16, 0.46, Vector3(0, 0.23, 0), Palette.STONE, 8)
	k.cone(0.17, 0.2, 0.06, Vector3(0, 0.47, 0), Palette.WOOD, 8)
	for i in 6:  # spikes on the faces with no neighbour
		var a := TAU * (i + 0.5) / 6.0
		var way := Vector3(cos(a), 0, sin(a))
		k.cone(0.022, 0.0, 0.2, way * 0.22 + Vector3(0, 0.16, 0), Palette.THATCH.lightened(0.25), 5, Basis(Vector3(-way.z, 0, way.x), -1.1).get_euler())


## Leans back and hurls, using the same swinging arm as the soldiers.
static func _thrower(k: MeshKit) -> void:
	_person(k, Palette.LEAF, Palette.SKIN, Palette.INK)
	k.cone(0.07, 0.03, 0.05, Vector3(0, 0.39, 0), Palette.WOOD, 8)
	k.part(3, 0.26).box(Vector3(0.036, 0.15, 0.036), Vector3(0.01, 0.2, 0.095), Palette.LEAF)
	k.ball(0.05, Vector3(0.015, 0.1, 0.095), Palette.STONE_DARK, Vector3.ONE, 5)


# ---------------------------------------------------------------- siege

const TIMBER := Color("a8774f")
const TIMBER_DARK := Color("6f4c3a")
const ROPE := Color("e6cf9d")
## People and machines are drawn darker than buildings, so theirs is a lighter wood.
const PLANK := Color("d3a273")
const PLANK_DARK := Color("a87a5c")


## Somebody working a machine. He stands still, so his legs don't swing like a walker's.
static func _hand(k: MeshKit, at: Vector3, cloth: Color, hat: Color) -> void:
	k.part(0).cone(0.085, 0.05, 0.22, at + Vector3(0, 0.13, 0), cloth, 7)
	k.ball(0.052, at + Vector3(0, 0.275, 0), Palette.SKIN)
	k.cone(0.062, 0.03, 0.055, at + Vector3(0, 0.315, 0), hat, 7)


static func _wheel(k: MeshKit, at: Vector3, big: float, wood := PLANK, rim := PLANK_DARK) -> void:
	k.cone(big, big, 0.045, at, rim, 10, Vector3(PI / 2, 0, 0))
	k.cone(big * 0.62, big * 0.62, 0.05, at, wood, 10, Vector3(PI / 2, 0, 0))
	k.cone(big * 0.2, big * 0.2, 0.07, at, Palette.GOLD, 6, Vector3(PI / 2, 0, 0))


## A catapult on wheels with one of your people behind it. Its arm is part 7, which the shader flings.
static func _catapult(k: MeshKit) -> void:
	for z: float in [-0.12, 0.12]:
		k.part(0).box(Vector3(0.5, 0.05, 0.045), Vector3(0, 0.1, z), PLANK)
		k.box(Vector3(0.04, 0.24, 0.04), Vector3(0.06, 0.21, z), PLANK_DARK)
		k.box(Vector3(0.04, 0.26, 0.035), Vector3(0.13, 0.2, z), PLANK_DARK, Vector3(0, 0, 0.45))
		for x: float in [-0.17, 0.17]:
			_wheel(k, Vector3(x, 0.075, z * 1.45), 0.075)
	for x: float in [-0.22, 0.0, 0.22]:
		k.box(Vector3(0.05, 0.04, 0.27), Vector3(x, 0.11, 0), PLANK_DARK)
	k.box(Vector3(0.05, 0.05, 0.3), Vector3(0.07, 0.325, 0), PLANK_DARK)
	k.box(Vector3(0.06, 0.07, 0.16), Vector3(0.07, 0.34, 0), MeshKit.TINT)
	k.cone(0.012, 0.012, 0.3, Vector3(0.24, 0.27, 0.12), PLANK_DARK, 5)
	k.box(Vector3(0.13, 0.09, 0.012), Vector3(0.18, 0.37, 0.12), MeshKit.TINT)
	k.part(7, 0.14).box(Vector3(0.36, 0.04, 0.05), Vector3(-0.17, 0.17, 0), PLANK, Vector3(0, 0, -0.12))
	k.cone(0.045, 0.085, 0.06, Vector3(-0.34, 0.215, 0), PLANK_DARK, 8)
	k.ball(0.062, Vector3(-0.34, 0.265, 0), Palette.STONE_DARK, Vector3.ONE, 6)
	_hand(k, Vector3(-0.3, 0, 0.23), MeshKit.TINT, Palette.THATCH)


## The frame of a trebuchet, looking along +x. big: 1 for the first one.
static func _treb_frame(k: MeshKit, big: float, high: float, wood: Color, trim: Color) -> void:
	for z: float in [-0.19 * big, 0.19 * big]:
		k.box(Vector3(0.72 * big, 0.06, 0.06), Vector3(0, high + 0.03, z), TIMBER_DARK)
		for side: float in [-1.0, 1.0]:
			var lean := 0.42 * side
			k.box(Vector3(0.055, 0.72 * big, 0.055), Vector3(0.145 * big * side, high + 0.34 * big, z), wood, Vector3(0, 0, lean))
		k.box(Vector3(0.3 * big, 0.04, 0.045), Vector3(0, high + 0.26 * big, z), TIMBER_DARK)
		k.ball(0.05 * big, Vector3(0, high + 0.66 * big, z), trim)
	for x: float in [-0.3 * big, 0.3 * big]:
		k.box(Vector3(0.06, 0.05, 0.44 * big), Vector3(x, high + 0.03, 0), TIMBER_DARK)
	k.cone(0.03, 0.03, 0.44 * big, Vector3(0, high + 0.66 * big, 0), Palette.STEEL, 8, Vector3(PI / 2, 0, 0))


static func _stone_base(k: MeshKit, wide: float, high: float, teeth: int) -> void:
	k.cone(wide * 1.1, wide * 1.02, high * 0.4, Vector3(0, high * 0.2, 0), Palette.STONE_DARK, 10)
	k.cone(wide, wide * 0.94, high, Vector3(0, high / 2, 0), Palette.STONE, 10)
	for i in teeth:
		var a := TAU * (i + 0.5) / teeth
		if absf(sin(a)) > 0.45:  # the arm needs room in front and behind
			k.box(Vector3(0.07, 0.1, 0.13), Vector3(cos(a) * wide * 0.9, high + 0.04, sin(a) * wide * 0.9), Palette.CHALK, Vector3(0, -a, 0))


static func _trebuchet(k: MeshKit, level: int) -> void:
	match level:
		1:
			_stakes(k, 0.36, 10, 0.18)
			_stone_base(k, 0.4, 0.2, 0)
			_treb_frame(k, 1.0, 0.2, TIMBER, Palette.GOLD)
			for p: Vector3 in [Vector3(-0.3, 0.24, 0.3), Vector3(-0.22, 0.24, 0.34), Vector3(-0.26, 0.31, 0.31)]:
				k.ball(0.055, p, Palette.STONE_DARK, Vector3.ONE, 6)
		2:
			_stakes(k, 0.42, 14, 0.24)
			_stone_base(k, 0.46, 0.42, 14)
			_treb_frame(k, 1.18, 0.42, TIMBER, Palette.GOLD)
			for z: float in [-0.36, 0.36]:
				k.cone(0.014, 0.014, 0.5, Vector3(-0.2, 0.68, z), TIMBER_DARK, 5)
				k.box(Vector3(0.18, 0.12, 0.012), Vector3(-0.29, 0.86, z), Palette.GOLD)
		3:
			_stakes(k, 0.44, 18, 0.3)
			_stone_base(k, 0.48, 0.55, 16)
			k.cone(0.5, 0.5, 0.05, Vector3(0, 0.42, 0), Palette.GOLD, 10)
			_treb_frame(k, 1.25, 0.55, Palette.MAGE.lightened(0.12), Palette.EMBER)
			for i in 4:
				var a := PI / 4 + i * PI / 2
				k.cone(0.05, 0.075, 0.1, Vector3(cos(a) * 0.42, 0.62, sin(a) * 0.42), Palette.INK, 7)
				k.cone(0.06, 0.0, 0.17, Vector3(cos(a) * 0.42, 0.74, sin(a) * 0.42), Palette.EMBER, 6)


## The swinging arm: the long end along +x, a box of rocks on the short end.
static func _treb_arm(k: MeshKit, level: int) -> void:
	var big: float = [1.0, 1.18, 1.25][level - 1]
	var wood := TIMBER if level < 3 else Palette.MAGE.lightened(0.12)
	k.box(Vector3(1.06 * big, 0.06 * big, 0.06 * big), Vector3(0.24 * big, 0, 0), wood)
	k.box(Vector3(0.24 * big, 0.08 * big, 0.08 * big), Vector3(-0.1 * big, 0, 0), TIMBER_DARK)
	k.box(Vector3(0.24, 0.24, 0.27) * big, Vector3(-0.34 * big, 0, 0), TIMBER_DARK)
	k.box(Vector3(0.26, 0.05, 0.29) * big, Vector3(-0.34 * big, 0.07 * big, 0), Palette.STEEL if level < 3 else Palette.GOLD)
	for i in 3:
		k.box(Vector3(0.03, 0.075, 0.075) * big, Vector3(0.2 + i * 0.2, 0, 0) * big, ROPE)
	for n in ([0.0] if level < 3 else [-0.13, 0.0, 0.13]):
		k.cone(0.05 * big, 0.09 * big, 0.06 * big, Vector3(0.77 * big, 0.03, n * big), TIMBER_DARK, 8)
		k.ball((0.075 if level < 3 else 0.06) * big, Vector3(0.77 * big, 0.08 * big, n * big), Palette.STONE_DARK if level < 3 else Palette.EMBER, Vector3.ONE, 7)


## The engineer: a yellow hard hat, goggles, and a wrench as long as she is.
static func _engineer(k: MeshKit) -> void:
	_person(k, Color("3f7f8c"), Palette.SKIN, Palette.WOOD_DARK)
	k.box(Vector3(0.03, 0.13, 0.1), Vector3(0.075, 0.18, 0), Color("c98f4b"))
	k.cone(0.078, 0.05, 0.06, Vector3(-0.004, 0.39, 0), Palette.GOLD, 9)
	k.cone(0.1, 0.095, 0.014, Vector3(0.008, 0.363, 0), Palette.GOLD, 9)
	for z: float in [0.026, -0.026]:
		k.ball(0.022, Vector3(0.056, 0.345, z), Palette.CRYSTAL, Vector3(0.6, 1, 1), 7)
	k.ball(0.045, Vector3(-0.065, 0.33, 0), Color("a4502f"), Vector3(0.9, 1.3, 1.2), 6)
	k.part(3, 0.25).box(Vector3(0.035, 0.1, 0.035), Vector3(0.02, 0.21, 0.1), Color("3f7f8c"))
	k.box(Vector3(0.24, 0.022, 0.022), Vector3(0.13, 0.17, 0.1), Palette.STEEL)
	k.box(Vector3(0.05, 0.03, 0.075), Vector3(0.26, 0.17, 0.1), Palette.STEEL)


## Her workshop: an open barn, with a half-built catapult and a crane. big: the one on her own island.
static func _workshop(k: MeshKit, big: bool) -> void:
	k.box(Vector3(0.98, 0.08, 0.9), Vector3(0, 0.04, 0), Palette.STONE_DARK)
	k.box(Vector3(0.94, 0.03, 0.86), Vector3(0, 0.09, 0), Color("c3a077"))
	for x: float in [-0.42, 0.0]:
		for z: float in [-0.36, 0.1]:
			k.box(Vector3(0.06, 0.5, 0.06), Vector3(x, 0.34, z), TIMBER_DARK)
	k.box(Vector3(0.44, 0.44, 0.04), Vector3(-0.21, 0.32, -0.37), TIMBER)
	k.box(Vector3(0.04, 0.44, 0.46), Vector3(-0.43, 0.32, -0.13), TIMBER.lightened(0.08))
	k.roof(Vector3(0.6, 0.3, 0.58), Vector3(-0.21, 0.73, -0.13), Color("3f7f8c"))
	k.box(Vector3(0.05, 0.05, 0.64), Vector3(-0.21, 0.88, -0.13), Palette.GOLD)
	k.box(Vector3(0.13, 0.42, 0.13), Vector3(-0.36, 0.86, -0.3), Palette.STONE)  # the forge's chimney
	k.box(Vector3(0.16, 0.04, 0.16), Vector3(-0.36, 1.08, -0.3), Palette.STONE_DARK)
	k.box(Vector3(0.2, 0.12, 0.12), Vector3(-0.28, 0.16, -0.25), Palette.INK)
	k.ball(0.05, Vector3(-0.24, 0.235, -0.25), Palette.EMBER, Vector3(1.3, 0.7, 1))
	k.cone(0.09, 0.09, 0.03, Vector3(-0.21, 0.7, 0.175), Palette.GOLD, 8, Vector3(PI / 2, 0, 0))  # a cogwheel over the door
	for i in 8:
		k.box(Vector3(0.035, 0.035, 0.03), Vector3(-0.21 + cos(i * TAU / 8) * 0.1, 0.7 + sin(i * TAU / 8) * 0.1, 0.175), Palette.GOLD)
	k.cone(0.035, 0.035, 0.04, Vector3(-0.21, 0.7, 0.18), Color("3f7f8c"), 8, Vector3(PI / 2, 0, 0))
	# A crane on the corner, with a beam hanging from it.
	k.box(Vector3(0.06, 1.05, 0.06), Vector3(0.38, 0.6, -0.34), TIMBER_DARK)
	k.box(Vector3(0.05, 0.05, 0.62), Vector3(0.38, 1.1, -0.1), TIMBER)
	k.box(Vector3(0.04, 0.34, 0.04), Vector3(0.38, 0.96, -0.22), TIMBER_DARK, Vector3(0.75, 0, 0))
	k.box(Vector3(0.012, 0.4, 0.012), Vector3(0.38, 0.9, 0.16), ROPE)
	k.box(Vector3(0.34, 0.05, 0.05), Vector3(0.38, 0.69, 0.16), TIMBER)
	# What she is working on.
	k.from(Vector3(0.24, 0.1, 0.24))
	for z: float in [-0.1, 0.1]:
		k.box(Vector3(0.36, 0.045, 0.04), Vector3(0, 0.08, z), TIMBER)
		k.box(Vector3(0.035, 0.2, 0.035), Vector3(0.04, 0.18, z), TIMBER_DARK)
	_wheel(k, Vector3(-0.12, 0.07, 0.15), 0.07)
	_wheel(k, Vector3(0.12, 0.07, 0.15), 0.07)
	k.from(Vector3.ZERO)
	for i in 5:
		k.cone(0.032, 0.032, 0.3, Vector3(-0.3 + (i % 3) * 0.066 + (i / 3) * 0.033, 0.135 + (i / 3) * 0.056, 0.32), TIMBER.lightened(0.15), 7, Vector3(PI / 2, 0, 0))
	if big:
		for x: float in [-0.47, 0.47]:
			k.cone(0.016, 0.016, 0.9, Vector3(x, 0.5, 0.42), TIMBER_DARK, 5)
			k.box(Vector3(0.02, 0.24, 0.17), Vector3(x, 0.82, 0.33), Palette.GOLD)
			k.ball(0.04, Vector3(x, 0.97, 0.42), Palette.GOLD)
		k.roof(Vector3(0.34, 0.2, 0.36), Vector3(-0.21, 0.99, -0.13), Color("3f7f8c").lightened(0.12))


## A log on wheels under a roof of hides, and the raiders who push it. The log is part 8: it thumps when they stop.
static func _ram(k: MeshKit, s: float, great: bool) -> void:
	for z: float in [-0.17, 0.17]:
		k.part(0).box(Vector3(0.62, 0.05, 0.05) * s, Vector3(0, 0.12, z) * s, PLANK_DARK)
		for x: float in [-0.2, 0.2]:
			_wheel(k, Vector3(x, 0.085, z * 1.25) * s, 0.085 * s)
			k.box(Vector3(0.045, 0.3, 0.045) * s, Vector3(x, 0.27, z) * s, PLANK_DARK)
	k.roof(Vector3(0.46, 0.22, 0.66) * s, Vector3(0, 0.51, 0) * s, HIDE if not great else Palette.PLAYERS[0], Vector3(0, PI / 2, 0))
	k.box(Vector3(0.7, 0.035, 0.05) * s, Vector3(0, 0.62, 0) * s, Palette.INK)
	for x: float in [-0.22, 0.0, 0.22]:
		k.cone(0.02 * s, 0.0, 0.13 * s, Vector3(x, 0.68, 0) * s, Palette.CHALK, 5)
	k.part(8).cone(0.075 * s, 0.075 * s, 0.72 * s, Vector3(0.12, 0.26, 0) * s, PLANK, 8, Vector3(0, 0, -PI / 2))
	k.cone(0.1 * s, 0.07 * s, 0.12 * s, Vector3(0.5, 0.26, 0) * s, Palette.STEEL, 8, Vector3(0, 0, -PI / 2))
	if great:  # a head with horns on the end of it
		k.ball(0.15 * s, Vector3(0.58, 0.28, 0) * s, Palette.STEEL.darkened(0.25), Vector3(1.15, 1, 0.95), 8)
		for z: float in [-0.12, 0.12]:
			k.cone(0.045 * s, 0.0, 0.26 * s, Vector3(0.58, 0.4, z * 1.25) * s, Palette.GOLD, 6, Vector3(signf(z) * 0.9, 0, -0.35))
			k.ball(0.03 * s, Vector3(0.69, 0.32, z * 0.55) * s, Palette.EMBER, Vector3.ONE, 6)
	else:
		k.ball(0.07 * s, Vector3(0.56, 0.26, 0) * s, Palette.STEEL.darkened(0.2))
	for z: float in [-0.27, 0.27]:
		_hand(k, Vector3(-0.2 * s, 0, z * s), Palette.FOE, Palette.FOE.lightened(0.2))
	if great:
		for z: float in [-0.27, 0.27]:
			_hand(k, Vector3(0.1 * s, 0, z * s), Palette.FOE, Palette.FOE.lightened(0.2))


## A raider hugging a barrel with a burning fuse.
static func _sapper(k: MeshKit) -> void:
	_person(k, Palette.FOE, Palette.FOE_MASK, Palette.INK)
	k.cone(0.07, 0.02, 0.08, Vector3(-0.01, 0.395, 0), Palette.PLAYERS[0], 7)
	k.part(0).cone(0.085, 0.085, 0.2, Vector3(0.125, 0.23, 0), PLANK_DARK, 9)
	for y: float in [0.17, 0.29]:
		k.cone(0.09, 0.09, 0.025, Vector3(0.125, y, 0), Palette.PLAYERS[0], 9)
	k.cone(0.008, 0.008, 0.08, Vector3(0.125, 0.365, 0), ROPE, 4)
	k.ball(0.028, Vector3(0.125, 0.415, 0), Palette.EMBER, Vector3.ONE, 6)
	k.ball(0.015, Vector3(0.125, 0.44, 0), Palette.GOLD, Vector3.ONE, 5)


## Throws burning pots.
static func _firepot(k: MeshKit) -> void:
	_person(k, Palette.FOE, Palette.FOE_MASK, Palette.INK)
	k.cone(0.085, 0.06, 0.12, Vector3(-0.09, 0.24, 0), HIDE_DARK, 7)
	k.ball(0.045, Vector3(-0.09, 0.33, 0), Palette.EMBER, Vector3.ONE, 6)
	k.cone(0.075, 0.05, 0.05, Vector3(0, 0.385, 0), Palette.EMBER.darkened(0.35), 7)
	k.part(3, 0.25).box(Vector3(0.035, 0.12, 0.035), Vector3(0.02, 0.2, 0.1), Palette.FOE)
	k.ball(0.055, Vector3(0.03, 0.12, 0.1), Color("7a4a3a"), Vector3(1, 0.9, 1), 7)
	k.ball(0.03, Vector3(0.03, 0.17, 0.1), Palette.EMBER, Vector3.ONE, 5)


## The boss that never lands: a long black hull, a torn red sail with a boulder on it, and two catapults on deck.
static func _siege_ship(k: MeshKit) -> void:
	var hull := Color("3a3142")
	k.box(Vector3(2.0, 0.34, 0.7), Vector3(-0.05, 0.16, 0), hull)
	k.box(Vector3(2.1, 0.07, 0.8), Vector3(-0.05, 0.35, 0), PLANK_DARK)
	k.box(Vector3(1.9, 0.05, 0.62), Vector3(-0.05, 0.385, 0), PLANK)
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(0.62, 0.36, 0.07), Vector3(1.12, 0.2, side * 0.2), hull, Vector3(0, side * 0.62, 0))
		k.box(Vector3(0.62, 0.08, 0.1), Vector3(1.12, 0.38, side * 0.2), PLANK_DARK, Vector3(0, side * 0.62, 0))
		for i in 6:  # shields along the side
			k.cone(0.095, 0.095, 0.04, Vector3(-0.8 + i * 0.3, 0.33, side * 0.42), Palette.PLAYERS[0].darkened(0.15) if i % 2 else Palette.FOE.lightened(0.18), 9, Vector3(PI / 2, 0, 0))
			k.ball(0.03, Vector3(-0.8 + i * 0.3, 0.33, side * 0.45), Palette.GOLD)
	k.cone(0.09, 0.0, 0.62, Vector3(1.62, 0.26, 0), Palette.STEEL, 6, Vector3(0, 0, -PI / 2 + 0.12))  # a ram at the front
	k.ball(0.15, Vector3(1.36, 0.56, 0), Palette.FOE_MASK, Vector3(1.1, 1, 0.9), 8)  # and a skull above it
	for z: float in [-0.06, 0.06]:
		k.ball(0.04, Vector3(1.48, 0.6, z), Palette.EMBER, Vector3.ONE, 6)
		k.cone(0.04, 0.0, 0.3, Vector3(1.3, 0.74, z * 2.2), Palette.CHALK, 6, Vector3(signf(z) * 0.6, 0, 0.2))
	k.box(Vector3(0.42, 0.34, 0.66), Vector3(-0.92, 0.55, 0), hull.lightened(0.08))  # the stern castle
	for x: float in [-1.1, -0.92, -0.74]:
		for z: float in [-0.31, 0.31]:
			k.box(Vector3(0.09, 0.1, 0.06), Vector3(x, 0.77, z), PLANK_DARK)
	for z: float in [-0.18, 0.18]:
		k.box(Vector3(0.02, 0.1, 0.1), Vector3(-0.705, 0.58, z), Palette.GOLD)
	k.cone(0.05, 0.035, 1.9, Vector3(-0.05, 1.3, 0), PLANK_DARK, 7)
	k.box(Vector3(0.05, 0.05, 1.35), Vector3(-0.05, 2.0, 0), PLANK_DARK)
	k.box(Vector3(0.05, 0.05, 1.2), Vector3(0.02, 1.08, 0), PLANK_DARK)
	for i in 5:  # the sail, bellied out
		var y := 1.18 + i * 0.185
		k.box(Vector3(0.025, 0.2, 1.24), Vector3(0.02 + sin((i + 0.5) / 5.0 * PI) * 0.17, y, 0), Palette.PLAYERS[0].darkened(0.28) if i % 2 else Palette.FOE.lightened(0.12), Vector3(0, 0, cos((i + 0.5) / 5.0 * PI) * -0.5))
	k.ball(0.2, Vector3(0.2, 1.55, 0), Palette.STONE, Vector3(0.3, 1, 1), 9)
	k.cone(0.2, 0.12, 0.16, Vector3(-0.05, 2.24, 0), PLANK_DARK, 8)
	k.box(Vector3(0.34, 0.16, 0.014), Vector3(-0.24, 2.46, 0), Palette.EMBER)
	k.cone(0.014, 0.014, 0.3, Vector3(-0.06, 2.42, 0), PLANK_DARK, 5)
	for x: float in [0.55, -0.42]:  # the catapults
		k.from(Vector3(x, 0.4, 0))
		for z: float in [-0.12, 0.12]:
			k.box(Vector3(0.42, 0.05, 0.045), Vector3(0, 0.04, z), PLANK)
			k.box(Vector3(0.045, 0.24, 0.045), Vector3(0.05, 0.16, z), PLANK_DARK)
		k.box(Vector3(0.36, 0.045, 0.05), Vector3(-0.1, 0.16, 0), PLANK, Vector3(0, 0, -0.4))
		k.ball(0.1, Vector3(-0.27, 0.28, 0), Palette.STONE_DARK, Vector3.ONE, 7)
		k.from(Vector3.ZERO)
	for at: Vector3 in [Vector3(0.22, 0.4, 0.2), Vector3(0.2, 0.4, -0.2), Vector3(-0.92, 0.72, 0.12), Vector3(0.95, 0.4, 0)]:
		_hand(k, at, Palette.FOE, Palette.PLAYERS[0].darkened(0.2))


static func _crane(k: MeshKit) -> void:
	k.box(Vector3(0.44, 0.07, 0.44), Vector3(0, 0.035, 0), TIMBER_DARK)
	k.box(Vector3(0.09, 1.5, 0.09), Vector3(0, 0.78, 0), TIMBER)
	for a: float in [0.0, PI / 2]:
		k.box(Vector3(0.05, 0.42, 0.05), Vector3(cos(a) * 0.12, 0.2, sin(a) * 0.12), TIMBER_DARK, Vector3(-sin(a) * 0.5, 0, cos(a) * 0.5))
	k.box(Vector3(1.1, 0.07, 0.07), Vector3(0.28, 1.5, 0), TIMBER)
	k.box(Vector3(0.05, 0.62, 0.05), Vector3(0.22, 1.3, 0), TIMBER_DARK, Vector3(0, 0, -0.85))
	k.box(Vector3(0.2, 0.2, 0.2), Vector3(-0.28, 1.42, 0), Palette.STONE_DARK)
	k.box(Vector3(0.014, 0.7, 0.014), Vector3(0.74, 1.13, 0), ROPE)
	k.box(Vector3(0.26, 0.2, 0.22), Vector3(0.74, 0.7, 0), Palette.CHALK, Vector3(0, 0.4, 0))


static func _stone_blocks(k: MeshKit) -> void:
	k.box(Vector3(0.24, 0.17, 0.2), Vector3(-0.1, 0.085, 0.03), Palette.CHALK, Vector3(0, 0.2, 0))
	k.box(Vector3(0.2, 0.15, 0.2), Vector3(0.14, 0.075, -0.04), Palette.STONE, Vector3(0, -0.3, 0))
	k.box(Vector3(0.19, 0.14, 0.17), Vector3(0.0, 0.235, 0.0), Palette.CHALK.darkened(0.06), Vector3(0, 0.5, 0))


static func _log_pile(k: MeshKit) -> void:
	for i in 6:
		var row := 0 if i < 3 else (1 if i < 5 else 2)
		var n := i if i < 3 else (i - 3 if i < 5 else 0)
		var at := Vector3(0, 0.05 + row * 0.085, (n - (2 - row) / 2.0) * 0.1)
		k.cone(0.05, 0.05, 0.46, at, TIMBER_DARK if i % 2 else TIMBER_DARK.lightened(0.08), 7, Vector3(0, 0, PI / 2))
		for x: float in [-0.232, 0.232]:
			k.cone(0.04, 0.04, 0.01, at + Vector3(x, 0, 0), ROPE, 7, Vector3(0, 0, PI / 2))


static func _old_wheel(k: MeshKit) -> void:
	k.cone(0.2, 0.2, 0.05, Vector3(0, 0.17, 0), TIMBER_DARK, 12, Vector3(PI / 2 - 0.35, 0, 0))
	k.cone(0.13, 0.13, 0.055, Vector3(0, 0.17, 0), TIMBER, 12, Vector3(PI / 2 - 0.35, 0, 0))
	k.cone(0.04, 0.04, 0.08, Vector3(0, 0.17, 0), Palette.STEEL, 8, Vector3(PI / 2 - 0.35, 0, 0))


# ---------------------------------------------------------------- ships and the palm cove

const HULL: Array = [[-0.98, 0.2, 0.5, 0.02], [-0.6, 0.31, 0.36, -0.08], [-0.1, 0.35, 0.3, -0.1], [0.4, 0.31, 0.33, -0.08], [0.8, 0.17, 0.43, 0.02], [1.08, 0.02, 0.58, 0.3]]


## Planks between the ribs, from [along, half width, rail height, keel height]. rows: how many strakes are on yet, of 3.
static func _planks(k: MeshKit, rows: int) -> void:
	for i in HULL.size() - 1:
		var a: Array = HULL[i]
		var b: Array = HULL[i + 1]
		for side: float in [1.0, -1.0]:
			for row in rows:
				var low := row / 3.0
				var high := (row + 1) / 3.0
				var p: Array = []
				for q: Array in [[a, low], [b, low], [b, high], [a, high]]:
					var rib: Array = q[0]
					var h: float = q[1]
					p.append(Vector3(rib[0], lerpf(rib[3], rib[2], h), rib[1] * sqrt(h) * side))
				var color := [Palette.WOOD_DARK, Palette.WOOD, TIMBER][row] as Color
				if side > 0:
					k.quad(p[3], p[2], p[1], p[0], color)
				else:
					k.quad(p[0], p[1], p[2], p[3], color)


static func _ribs_of_ship(k: MeshKit) -> void:
	k.box(Vector3(1.8, 0.07, 0.07), Vector3(-0.05, -0.06, 0), TIMBER_DARK)
	for i in 6:
		var x := -0.85 + i * 0.32
		var wide := 0.33 - absf(i - 2.4) * 0.035
		for side: float in [1.0, -1.0]:
			k.box(Vector3(0.045, 0.24, 0.045), Vector3(x, 0.03, side * wide * 0.62), TIMBER, Vector3(side * 0.85, 0, 0))
			k.box(Vector3(0.045, 0.28, 0.045), Vector3(x, 0.23, side * wide), TIMBER, Vector3(side * 0.12, 0, 0))
	k.box(Vector3(0.05, 0.6, 0.06), Vector3(1.0, 0.24, 0), TIMBER_DARK, Vector3(0, 0, -0.35))


static func _mast(k: MeshKit) -> void:
	k.cone(0.035, 0.022, 1.35, Vector3(0.05, 0.9, 0), Palette.WOOD_DARK, 7)
	k.box(Vector3(0.035, 0.035, 0.95), Vector3(0.05, 1.42, 0), Palette.WOOD_DARK)
	k.box(Vector3(0.035, 0.035, 0.8), Vector3(0.06, 0.72, 0), Palette.WOOD_DARK)
	k.cone(0.1, 0.07, 0.08, Vector3(0.05, 1.53, 0), Palette.WOOD, 8)


## The ship on the slip, a bit more of it each time. stage 1 to 4.
static func _ship_frame(k: MeshKit, stage: int) -> void:
	for x: float in [-0.7, -0.1, 0.5]:  # the logs she stands on
		k.cone(0.05, 0.05, 0.85, Vector3(x, 0.05, 0), TIMBER_DARK, 7, Vector3(PI / 2, 0, 0))
	k.from(Vector3(0, 0.2, 0))
	_ribs_of_ship(k)
	if stage > 1:
		_planks(k, 1 if stage == 2 else 3)
	if stage > 2:
		k.box(Vector3(1.5, 0.03, 0.52), Vector3(-0.12, 0.24, 0), Palette.WOOD)
		_mast(k)
	if stage > 3:
		_deck(k)
	k.from(Vector3.ZERO)
	if stage < 4:  # scaffolding, a ladder and a heap of planks
		for x: float in [-0.55, 0.35]:
			k.box(Vector3(0.035, 0.75, 0.035), Vector3(x, 0.37, 0.46), TIMBER)
		k.box(Vector3(1.05, 0.03, 0.12), Vector3(-0.1, 0.52, 0.46), ROPE.darkened(0.12))
		for i in 4:
			k.box(Vector3(0.44, 0.03, 0.09), Vector3(-0.35 + (i % 2) * 0.03, 0.03 + i * 0.032, -0.46), TIMBER.lightened(0.06 * i))


static func _deck(k: MeshKit) -> void:
	k.box(Vector3(0.36, 0.2, 0.46), Vector3(-0.74, 0.4, 0), TIMBER)  # the cabin
	k.box(Vector3(0.42, 0.035, 0.52), Vector3(-0.74, 0.51, 0), Palette.WOOD_DARK)
	for z: float in [-0.13, 0.13]:
		k.box(Vector3(0.02, 0.09, 0.09), Vector3(-0.555, 0.41, z), Palette.GOLD)
	for side: float in [1.0, -1.0]:
		for i in HULL.size() - 1:  # a golden rail
			var a := Vector3(HULL[i][0], HULL[i][2] + 0.02, HULL[i][1] * side)
			var b := Vector3(HULL[i + 1][0], HULL[i + 1][2] + 0.02, HULL[i + 1][1] * side)
			var way := b - a
			k.box(Vector3(way.length() + 0.02, 0.035, 0.045), (a + b) / 2.0, Palette.GOLD, Vector3(0, -atan2(way.z, way.x), asin(way.y / way.length())))
	k.cone(0.03, 0.012, 0.5, Vector3(1.24, 0.68, 0), Palette.WOOD_DARK, 6, Vector3(0, 0, -1.15))
	k.ball(0.075, Vector3(1.06, 0.62, 0), Palette.GOLD, Vector3(1.2, 1, 0.9), 8)
	k.cone(0.012, 0.012, 0.18, Vector3(-0.92, 0.62, 0), Palette.WOOD_DARK, 5)
	k.ball(0.045, Vector3(-0.92, 0.73, 0), Palette.EMBER, Vector3.ONE, 7)


## Your own ship. Three layers like the halls: "stone" for wood, "cloth" for what takes your color, "light".
static func _landed_ship(k: MeshKit, layer: String) -> void:
	if layer == "stone":
		_planks(k, 3)
		k.box(Vector3(1.5, 0.03, 0.54), Vector3(-0.12, 0.24, 0), Palette.WOOD)
		_mast(k)
		_deck(k)
		k.box(Vector3(0.3, 0.05, 0.3), Vector3(0.62, 0.3, 0), Palette.WOOD_DARK)
	elif layer == "cloth":
		for i in 5:  # the sail, full of wind
			var at := (i + 0.5) / 5.0
			k.box(Vector3(0.02, 0.155, 0.86 - at * 0.06), Vector3(0.09 + sin(at * PI) * 0.17, 0.72 + at * 0.7, 0), Color.WHITE if i % 2 == 0 else Color(0.86, 0.86, 0.86), Vector3(0, 0, cos(at * PI) * -0.5))
		for side: float in [1.0, -1.0]:
			for i in 4:  # shields along the side
				k.cone(0.07, 0.07, 0.025, Vector3(-0.45 + i * 0.27, 0.27, side * 0.365), Color.WHITE, 9, Vector3(PI / 2, 0, 0))
	else:
		k.ball(0.05, Vector3(-0.92, 0.73, 0), Palette.EMBER, Vector3.ONE, 7)
		for z: float in [-0.13, 0.13]:
			k.box(Vector3(0.022, 0.08, 0.08), Vector3(-0.553, 0.41, z), Palette.GOLD)


## One size up, with a stone tower amidships.
static func _big_ship(k: MeshKit, layer: String) -> void:
	k.size = 1.22
	_landed_ship(k, layer)
	if layer == "stone":
		k.cone(0.2, 0.17, 0.62, Vector3(-0.33, 0.55, 0), Palette.STONE, 10)
		k.cone(0.23, 0.23, 0.05, Vector3(-0.33, 0.88, 0), Palette.STONE_DARK, 10)
		for i in 7:
			var a := i * TAU / 7
			k.box(Vector3(0.07, 0.09, 0.07), Vector3(-0.33 + cos(a) * 0.2, 0.94, sin(a) * 0.2), Palette.STONE, Vector3(0, -a, 0))
		k.box(Vector3(0.02, 0.12, 0.05), Vector3(-0.15, 0.6, 0), Palette.INK)
	k.size = 1.0


## The warship: two masts, a golden ram, and rock throwers fore and aft.
static func _warship(k: MeshKit, layer: String) -> void:
	k.size = 1.44
	_landed_ship(k, layer)
	if layer == "stone":
		k.cone(0.03, 0.02, 1.1, Vector3(-0.5, 0.8, 0), Palette.WOOD_DARK, 7)
		k.box(Vector3(0.03, 0.03, 0.72), Vector3(-0.5, 1.2, 0), Palette.WOOD_DARK)
		k.cone(0.08, 0.0, 0.42, Vector3(1.3, 0.3, 0), Palette.GOLD, 7, Vector3(0, 0, -PI / 2))
		for x: float in [0.55, -0.2]:
			for z: float in [-0.1, 0.1]:
				k.box(Vector3(0.3, 0.045, 0.04), Vector3(x, 0.29, z), Palette.WOOD_DARK)
				k.box(Vector3(0.04, 0.2, 0.04), Vector3(x + 0.03, 0.38, z), Palette.WOOD)
			k.box(Vector3(0.3, 0.04, 0.045), Vector3(x - 0.07, 0.4, 0), TIMBER, Vector3(0, 0, -0.45))
			k.ball(0.075, Vector3(x - 0.2, 0.5, 0), Palette.STONE_DARK, Vector3.ONE, 7)
		for side: float in [1.0, -1.0]:  # plates along her sides
			for i in 5:
				k.box(Vector3(0.2, 0.09, 0.02), Vector3(-0.62 + i * 0.25, 0.14, side * (0.29 - absf(i - 2) * 0.012)), Palette.STEEL, Vector3(side * 0.3, 0, 0))
	elif layer == "cloth":
		for i in 4:
			var at := (i + 0.5) / 4.0
			k.box(Vector3(0.02, 0.15, 0.66 - at * 0.05), Vector3(-0.47 + sin(at * PI) * 0.12, 0.66 + at * 0.54, 0), Color.WHITE if i % 2 == 0 else Color(0.86, 0.86, 0.86), Vector3(0, 0, cos(at * PI) * -0.45))
	k.size = 1.0


static func _great_ship(k: MeshKit, stage: int) -> void:
	k.size = 1.5
	_ship_frame(k, stage)
	if stage == 4:
		k.from(Vector3(0, 0.2, 0))
		k.cone(0.03, 0.02, 1.1, Vector3(-0.42, 0.8, 0), Palette.WOOD_DARK, 7)
		for x: float in [0.55, -0.2]:
			for z: float in [-0.1, 0.1]:
				k.box(Vector3(0.3, 0.045, 0.04), Vector3(x, 0.29, z), Palette.WOOD_DARK)
				k.box(Vector3(0.04, 0.2, 0.04), Vector3(x + 0.03, 0.38, z), Palette.WOOD)
			k.box(Vector3(0.3, 0.04, 0.045), Vector3(x - 0.07, 0.4, 0), TIMBER, Vector3(0, 0, -0.45))
			k.ball(0.075, Vector3(x - 0.2, 0.5, 0), Palette.STONE_DARK, Vector3.ONE, 7)
		k.from(Vector3.ZERO)
	k.size = 1.0


## A long shed with a saw as tall as a man, and more and more planks outside.
static func _sawmill(k: MeshKit, stage: int) -> void:
	k.box(Vector3(0.92, 0.05, 0.66), Vector3(0, 0.025, -0.08), TIMBER_DARK)
	for x: float in [-0.4, 0.0, 0.4]:
		for z: float in [-0.36, 0.18]:
			k.box(Vector3(0.06, 0.52, 0.06), Vector3(x, 0.3, z), TIMBER_DARK)
	k.box(Vector3(0.86, 0.4, 0.04), Vector3(0, 0.25, -0.37), TIMBER)
	k.roof(Vector3(0.78, 0.32, 1.06), Vector3(0, 0.72, -0.09), Palette.THATCH.darkened(0.1), Vector3(0, PI / 2, 0))
	k.cone(0.24, 0.24, 0.02, Vector3(0.08, 0.3, 0.0), Palette.STEEL, 16, Vector3(PI / 2, 0, 0))
	for i in 12:
		var a := i * TAU / 12
		k.cone(0.035, 0.0, 0.07, Vector3(0.08 + cos(a) * 0.25, 0.3 + sin(a) * 0.25, 0), Palette.STEEL.darkened(0.2), 4, Vector3(0, 0, a - PI / 2))
	k.cone(0.04, 0.04, 0.05, Vector3(0.08, 0.3, 0), Palette.GOLD, 8, Vector3(PI / 2, 0, 0))
	k.cone(0.08, 0.08, 0.6, Vector3(-0.2, 0.17, 0.02), TIMBER.lightened(0.1), 8, Vector3(0, 0, PI / 2))
	for heap in stage:  # planks, sorted by nobody
		for i in 3 + heap:
			k.box(Vector3(0.36, 0.035, 0.085), Vector3(-0.32 + (heap % 2) * 0.62 + (i % 2) * 0.03, 0.02 + i * 0.037, 0.32 + (heap / 2) * 0.13), TIMBER.lightened(0.05 * (i % 3)))
	_hand(k, Vector3(0.36, 0.03, 0.08), Color("b8483c"), Color("3f5f52"))


## Taller than anything on the island, with a wedge cut out of the side it will fall to (+X), and sawdust where it will land.
static func _giant_tree(k: MeshKit, standing: bool) -> void:
	if standing:
		for i in 7:
			k.cone(0.2 - i * 0.012, 0.2 - i * 0.012, 0.012, Vector3(0.45 + i * 0.3, 0.008, sin(i * 2.3) * 0.07), ROPE.lightened(0.12), 7)
		k.cone(0.19, 0.16, 0.2, Vector3(0, 0.1, 0), TIMBER_DARK, 9)
		k.box(Vector3(0.05, 0.1, 0.02), Vector3(0.16, 0.24, 0.1), Palette.STEEL, Vector3(0, 0.4, 0.3))
		k.box(Vector3(0.26, 0.022, 0.022), Vector3(0.28, 0.27, 0.13), TIMBER, Vector3(0, -0.3, 0.25))
	else:
		k.from(Vector3(0, -0.2, 0))
	k.cone(0.07, 0.15, 0.1, Vector3(-0.03, 0.25, 0), TIMBER.lightened(0.22), 9)
	k.cone(0.155, 0.08, 1.5, Vector3(0, 1.05, 0), TIMBER_DARK.lightened(0.04), 9)
	for i in 4:
		k.cone(0.52 - i * 0.1, 0.06, 0.62 - i * 0.05, Vector3(0, 1.15 + i * 0.4, 0), [Palette.LEAF.darkened(0.18), Palette.LEAF.darkened(0.08), Palette.LEAF, Palette.LEAF_LIGHT][i], 9)
	k.from(Vector3.ZERO)


static func _war_camp(k: MeshKit, layer: String) -> void:
	if layer == "stone":
		for at: Array in [[Vector3(-0.22, 0, -0.18), 0.4], [Vector3(0.26, 0, -0.2), 0.3]]:
			k.cone(0.02, 0.02, at[1] * 1.5, at[0] + Vector3(0, at[1] * 0.8, 0), Palette.WOOD_DARK, 5)
			k.box(Vector3(0.09, at[1] * 0.6, 0.12), at[0] + Vector3(0.02, at[1] * 0.3, at[1] * 0.56), Palette.INK, Vector3(-0.45, 0, 0))
		for i in 5:
			var a := i * TAU / 5
			k.ball(0.04, Vector3(0.12 + cos(a) * 0.1, 0.02, 0.28 + sin(a) * 0.1), Palette.STONE_DARK, Vector3.ONE, 6)
		k.box(Vector3(0.22, 0.16, 0.16), Vector3(-0.3, 0.08, 0.28), Palette.WOOD)
		k.box(Vector3(0.23, 0.03, 0.17), Vector3(-0.3, 0.12, 0.28), Palette.GOLD)
	elif layer == "cloth":
		k.cone(0.34, 0.0, 0.62, Vector3(-0.22, 0.31, -0.18), Color.WHITE, 8)
		k.cone(0.24, 0.0, 0.46, Vector3(0.26, 0.23, -0.2), Color(0.88, 0.88, 0.88), 8)
	else:
		k.cone(0.07, 0.0, 0.2, Vector3(0.12, 0.12, 0.28), Palette.EMBER, 6)


## Sharp logs all round, and a lookout in the middle.
static func _raider_fort(k: MeshKit, layer: String) -> void:
	if layer in ["stone", "theirs"]:
		for i in 18:
			var a := i * TAU / 18
			if i != 0:
				k.cone(0.06, 0.055, 0.42 + (i % 3) * 0.05, Vector3(cos(a) * 0.44, 0.2, sin(a) * 0.44), TIMBER if i % 2 else TIMBER_DARK, 6)
				k.cone(0.055, 0.0, 0.12, Vector3(cos(a) * 0.44, 0.47 + (i % 3) * 0.025, sin(a) * 0.44), TIMBER.lightened(0.15), 6)
		for x: float in [-0.17, 0.17]:
			for z: float in [-0.17, 0.17]:
				k.box(Vector3(0.06, 1.1, 0.06), Vector3(x, 0.55, z), TIMBER_DARK)
		k.box(Vector3(0.5, 0.05, 0.5), Vector3(0, 1.1, 0), TIMBER)
		for side: float in [-0.24, 0.24]:
			k.box(Vector3(0.5, 0.12, 0.03), Vector3(0, 1.18, side), TIMBER_DARK)
			k.box(Vector3(0.03, 0.12, 0.5), Vector3(side, 1.18, 0), TIMBER_DARK)
	if layer == "theirs":
		_hand(k, Vector3(0, 1.12, 0), Palette.FOE, Palette.PLAYERS[0].darkened(0.2))
		for side: float in [-1.0, 1.0]:
			k.cone(0.02, 0.02, 0.9, Vector3(0.36 * side, 0.8, 0.36 * side), TIMBER_DARK, 5)
			k.box(Vector3(0.26, 0.2, 0.014), Vector3(0.36 * side - 0.13, 1.12, 0.36 * side), Palette.PLAYERS[0].darkened(0.25))
			k.ball(0.05, Vector3(0.36 * side - 0.13, 1.12, 0.36 * side + 0.012), Palette.FOE_MASK, Vector3(1, 1, 0.3), 7)
	elif layer == "cloth":
		for side: float in [-1.0, 1.0]:
			k.box(Vector3(0.3, 0.26, 0.012), Vector3(0, 0.98, 0.26 * side), Color.WHITE)
	elif layer == "light":
		k.ball(0.05, Vector3(0.24, 1.32, 0.24), Palette.GOLD, Vector3.ONE, 7)


## A flat tail, very good teeth, and no manners. With a crown he is their king.
static func _beaver(k: MeshKit, s := 1.0, king := false) -> void:
	k.size = s
	var fur := Color("c98d5e")
	_legs(k, 0.06, 0.05, 0.06, 0.024, fur.darkened(0.3))
	k.ball(0.105, Vector3(-0.01, 0.14, 0), fur, Vector3(1.25, 1.05, 0.95), 9)
	k.ball(0.075, Vector3(0.05, 0.12, 0), fur.lightened(0.25), Vector3(1.1, 1.0, 0.85), 8)
	k.ball(0.075, Vector3(0.11, 0.24, 0), fur, Vector3(1.05, 0.95, 1.0), 9)
	k.ball(0.042, Vector3(0.175, 0.222, 0), fur.lightened(0.3), Vector3(0.9, 0.8, 1.2), 7)
	k.ball(0.017, Vector3(0.212, 0.243, 0), Palette.INK, Vector3.ONE, 5)
	k.box(Vector3(0.012, 0.045, 0.036), Vector3(0.202, 0.178, 0), Color.WHITE)
	_eyes(k, Vector3(0.165, 0.272, 0), 0.036, 0.012)
	for z: float in [0.055, -0.055]:
		k.ball(0.022, Vector3(0.075, 0.305, z), fur.darkened(0.2), Vector3.ONE, 6)
	k.part(4, 0.09).ball(0.075, Vector3(-0.2, 0.09, 0), Color("7d6258"), Vector3(1.55, 0.22, 0.95), 8)
	k.part(0)
	if king:
		k.cone(0.052, 0.058, 0.035, Vector3(0.095, 0.325, 0), Palette.GOLD, 9)
		for i in 5:
			var a := i * TAU / 5
			k.cone(0.013, 0.0, 0.04, Vector3(0.095 + cos(a) * 0.05, 0.36, sin(a) * 0.05), Palette.GOLD, 4)
	k.size = 1.0


static func _gunboat(k: MeshKit) -> void:
	var hull := Color("75607e")
	k.size = 1.25
	k.box(Vector3(1.0, 0.22, 0.42), Vector3(-0.05, 0.1, 0), hull)
	k.box(Vector3(1.06, 0.05, 0.48), Vector3(-0.05, 0.22, 0), PLANK_DARK)
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(0.36, 0.23, 0.05), Vector3(0.56, 0.13, side * 0.12), hull, Vector3(0, side * 0.62, 0))
	k.cone(0.03, 0.02, 0.95, Vector3(-0.12, 0.68, 0), PLANK_DARK, 6)
	for i in 3:
		k.box(Vector3(0.02, 0.18, 0.6), Vector3(-0.08 + sin((i + 0.5) / 3.0 * PI) * 0.1, 0.62 + i * 0.17, 0), Palette.PLAYERS[0].darkened(0.28) if i % 2 else Palette.FOE.lightened(0.12))
	for z: float in [-0.08, 0.08]:
		k.box(Vector3(0.26, 0.04, 0.035), Vector3(0.3, 0.27, z), PLANK)
	k.box(Vector3(0.26, 0.035, 0.04), Vector3(0.24, 0.35, 0), PLANK, Vector3(0, 0, -0.4))
	k.ball(0.07, Vector3(0.12, 0.43, 0), Palette.STONE_DARK, Vector3.ONE, 7)
	_hand(k, Vector3(-0.38, 0.24, 0), Palette.FOE, Palette.PLAYERS[0].darkened(0.2))
	k.size = 1.0


## A ship built like a lobster, all red iron plates. Two great claws in front, a chimney, and a catapult on its back.
static func _iron_lobster(k: MeshKit) -> void:
	var iron := Color("ee5a48")
	var dark := iron.darkened(0.25)
	k.ball(0.5, Vector3(0.45, 0.22, 0), iron, Vector3(1.5, 0.72, 0.95), 12)
	for i in 5:  # the tail, plate behind plate
		var w := 0.45 - i * 0.055
		k.ball(w, Vector3(-0.2 - i * 0.27, 0.2 + i * 0.015, 0), iron if i % 2 else dark, Vector3(0.62, 0.62, 1.0), 10)
	for a: float in [-0.7, -0.35, 0.0, 0.35, 0.7]:
		k.box(Vector3(0.42, 0.04, 0.16), Vector3(-1.62 - cos(a) * 0.08, 0.26, sin(a) * 0.3), iron if absf(a) != 0.35 else dark, Vector3(0, a, 0.12))
	for side: float in [-1.0, 1.0]:
		k.cone(0.09, 0.08, 0.62, Vector3(1.05, 0.24, side * 0.52), dark, 8, Vector3(0, side * -0.35, -PI / 2))
		k.ball(0.27, Vector3(1.52, 0.3, side * 0.62), iron, Vector3(1.35, 0.62, 0.8), 10)  # claws
		k.cone(0.13, 0.0, 0.5, Vector3(1.92, 0.33, side * 0.74), iron, 7, Vector3(0, side * -0.12, -PI / 2))
		k.cone(0.09, 0.0, 0.42, Vector3(1.88, 0.33, side * 0.5), Palette.CHALK, 7, Vector3(0, side * 0.2, -PI / 2))
		k.cone(0.03, 0.03, 0.3, Vector3(1.0, 0.62, side * 0.17), dark, 6, Vector3(0, 0, -0.3))
		k.ball(0.1, Vector3(1.05, 0.8, side * 0.17), Palette.GOLD, Vector3.ONE, 8)
		k.ball(0.05, Vector3(1.12, 0.81, side * 0.17), Palette.INK, Vector3.ONE, 6)
		k.cone(0.015, 0.005, 1.1, Vector3(1.5, 0.95, side * 0.3), dark, 5, Vector3(0, side * -0.3, -1.05))
		for i in 4:  # legs that are really oars
			k.cone(0.025, 0.02, 0.6, Vector3(0.55 - i * 0.3, 0.12, side * 0.62), dark, 5, Vector3(side * 1.1, 0, 0))
		for i in 6:
			k.ball(0.025, Vector3(0.95 - i * 0.2, 0.4, side * 0.33), Palette.GOLD, Vector3.ONE, 5)
	k.cone(0.13, 0.1, 0.62, Vector3(-0.28, 0.75, 0), Palette.INK.lightened(0.12), 9)
	k.cone(0.14, 0.14, 0.07, Vector3(-0.28, 1.05, 0), Palette.GOLD, 9)
	k.box(Vector3(0.5, 0.05, 0.44), Vector3(0.36, 0.6, 0), PLANK)
	for z: float in [-0.12, 0.12]:
		k.box(Vector3(0.42, 0.05, 0.045), Vector3(0.38, 0.65, z), PLANK_DARK)
		k.box(Vector3(0.045, 0.26, 0.045), Vector3(0.42, 0.76, z), PLANK_DARK)
	k.box(Vector3(0.42, 0.045, 0.05), Vector3(0.28, 0.77, 0), PLANK, Vector3(0, 0, -0.4))
	k.ball(0.12, Vector3(0.09, 0.9, 0), Palette.STONE_DARK, Vector3.ONE, 7)
	_hand(k, Vector3(0.6, 0.6, 0.16), Palette.FOE, Palette.PLAYERS[0].darkened(0.2))


static func _cage(k: MeshKit) -> void:
	k.box(Vector3(0.76, 0.08, 0.76), Vector3(0, 0.04, 0), TIMBER_DARK)
	k.box(Vector3(0.8, 0.07, 0.8), Vector3(0, 0.8, 0), TIMBER_DARK)
	k.cone(0.58, 0.0, 0.26, Vector3(0, 0.96, 0), HIDE_DARK, 4, Vector3(0, PI / 4, 0))
	for i in 5:
		var at := -0.32 + i * 0.16
		for side: float in [-0.34, 0.34]:
			k.cone(0.02, 0.02, 0.72, Vector3(at, 0.42, side), Palette.STEEL.darkened(0.35), 5)
			k.cone(0.02, 0.02, 0.72, Vector3(side, 0.42, at), Palette.STEEL.darkened(0.35), 5)
	k.box(Vector3(0.04, 0.15, 0.13), Vector3(0.36, 0.42, 0), Palette.GOLD)
	k.cone(0.05, 0.05, 0.02, Vector3(0.36, 0.53, 0), Palette.STEEL, 8, Vector3(0, 0, PI / 2))
	for side: float in [-1.0, 1.0]:
		k.cone(0.02, 0.02, 1.25, Vector3(0.42 * side, 0.62, -0.42), TIMBER_DARK, 5)
		k.ball(0.07, Vector3(0.42 * side, 1.27, -0.42), Palette.FOE_MASK, Vector3(1, 1.1, 0.9), 7)


## The shipwright: a big white beard, a leather apron and a mallet.
static func _shipwright(k: MeshKit) -> void:
	_person(k, Color("c9603f"), Palette.SKIN, Palette.WOOD_DARK)
	k.box(Vector3(0.03, 0.17, 0.12), Vector3(0.075, 0.17, 0), Color("b8864f"))
	k.ball(0.062, Vector3(0.035, 0.295, 0), Palette.WOOL, Vector3(0.75, 1.15, 1.05), 7)
	k.cone(0.068, 0.045, 0.05, Vector3(-0.005, 0.385, 0), Color("3f7f8c"), 8)
	k.part(3, 0.25).box(Vector3(0.036, 0.1, 0.036), Vector3(0.02, 0.21, 0.1), Color("c9603f"))
	k.box(Vector3(0.17, 0.024, 0.024), Vector3(0.1, 0.17, 0.1), Palette.THATCH)
	k.box(Vector3(0.06, 0.11, 0.07), Vector3(0.19, 0.17, 0.1), PLANK)


## Runs for the ship with a burning torch in each hand.
static func _torcher(k: MeshKit) -> void:
	_person(k, Palette.FOE, Palette.FOE_MASK, Palette.INK)
	k.cone(0.078, 0.03, 0.09, Vector3(-0.01, 0.395, 0), Palette.EMBER.darkened(0.3), 7)
	for side: float in [1.0, -1.0]:
		k.part(3 if side > 0 else 4, 0.25).box(Vector3(0.035, 0.1, 0.035), Vector3(0.02, 0.21, 0.1 * side), Palette.FOE)
		k.box(Vector3(0.2, 0.022, 0.022), Vector3(0.11, 0.2, 0.1 * side), PLANK_DARK, Vector3(0, 0, 0.6))
		k.ball(0.045, Vector3(0.2, 0.265, 0.1 * side), Palette.EMBER, Vector3(1, 1.4, 1), 6)
		k.ball(0.026, Vector3(0.2, 0.3, 0.1 * side), Palette.GOLD, Vector3(1, 1.5, 1), 5)


static func _jailer(k: MeshKit) -> void:
	_brute(k, 1.42)
	k.part(0).cone(0.2, 0.2, 0.018, Vector3(0.24, 0.42, 0), Palette.GOLD, 12, Vector3(0, 0, PI / 2))  # a ring of keys
	for i in 4:
		var a := -PI / 2 + (i - 1.5) * 0.5
		k.box(Vector3(0.02, 0.13, 0.035), Vector3(0.26, 0.42 + sin(a) * 0.26, cos(a) * 0.26), Palette.STEEL, Vector3(-cos(a) * 0.6, 0, 0))
	k.cone(0.2, 0.17, 0.14, Vector3(0.05, 1.14, 0), Palette.STEEL.darkened(0.3), 8)
	for z: float in [-0.08, 0.0, 0.08]:
		k.box(Vector3(0.02, 0.18, 0.022), Vector3(0.24, 1.0, z), Palette.STEEL.darkened(0.3))


static func _admiral(k: MeshKit) -> void:
	_brute(k, 1.8)
	k.part(0).box(Vector3(0.2, 0.17, 0.72), Vector3(0.02, 1.5, 0), Palette.INK)  # a hat as wide as his shoulders
	k.box(Vector3(0.24, 0.06, 0.92), Vector3(0.02, 1.43, 0), Palette.INK)
	k.box(Vector3(0.02, 0.05, 0.86), Vector3(0.15, 1.44, 0), Palette.GOLD)
	k.ball(0.075, Vector3(0.13, 1.54, 0), Palette.FOE_MASK, Vector3(0.6, 1.1, 1), 7)
	k.cone(0.03, 0.0, 0.36, Vector3(-0.05, 1.7, 0.2), Palette.PLAYERS[0], 6, Vector3(0.4, 0, 0.4))
	for z: float in [-0.36, 0.36]:
		k.ball(0.13, Vector3(-0.02, 1.0, z), Palette.GOLD, Vector3(1, 0.6, 1.1), 8)
	k.part(3, 0.94).box(Vector3(0.09, 0.52, 0.09), Vector3(0.95, 0.52, 0.48), Palette.STEEL.darkened(0.25), Vector3(0, 0, 0.2))  # an anchor for a club
	k.box(Vector3(0.1, 0.08, 0.5), Vector3(1.0, 0.3, 0.48), Palette.STEEL.darkened(0.25))
	for z: float in [0.24, 0.72]:
		k.cone(0.07, 0.0, 0.18, Vector3(1.0, 0.38, z), Palette.STEEL, 5)


static func _palm(k: MeshKit) -> void:
	for i in 5:
		k.cone(0.042 - i * 0.003, 0.036 - i * 0.003, 0.17, Vector3(0.02 * i * i * 0.5, 0.08 + i * 0.145, 0), TIMBER if i % 2 else TIMBER.darkened(0.12), 6, Vector3(0, 0, -0.07 * i))
	var top := Vector3(0.18, 0.76, 0)
	for i in 7:
		var a := i * TAU / 7.0
		var way := Vector3(cos(a), 0, sin(a))
		k.box(Vector3(0.24, 0.02, 0.1), top + way * 0.12 + Vector3(0, 0.03, 0), Palette.LEAF_LIGHT if i % 2 else Palette.LEAF, Vector3(0, -a, 0.12))
		k.box(Vector3(0.22, 0.018, 0.07), top + way * 0.31 + Vector3(0, -0.03, 0), Palette.LEAF if i % 2 else Palette.LEAF_LIGHT, Vector3(0, -a, -0.55))
	for i in 3:
		k.ball(0.04, top + Vector3(cos(i * 2.1) * 0.05, -0.03, sin(i * 2.1) * 0.05), TIMBER_DARK, Vector3.ONE, 6)


static func _barrel(k: MeshKit) -> void:
	for p: Array in [[Vector3(0, 0.13, 0), Vector3.ZERO], [Vector3(0.24, 0.1, 0.1), Vector3(PI / 2, 0.5, 0)]]:
		k.cone(0.1, 0.1, 0.24, p[0], TIMBER, 9, p[1])
		for y: float in [-0.08, 0.08]:
			var off: Vector3 = Basis.from_euler(p[1]) * Vector3(0, y, 0)
			k.cone(0.106, 0.106, 0.025, p[0] + off, Palette.STEEL.darkened(0.3), 9, p[1])


static func _anchor(k: MeshKit) -> void:
	var iron := Palette.STEEL.darkened(0.3)
	k.from(Vector3(0, 0.0, 0))
	k.box(Vector3(0.09, 0.95, 0.09), Vector3(0, 0.45, 0), iron, Vector3(0.35, 0, 0))
	k.box(Vector3(0.5, 0.08, 0.08), Vector3(0, 0.76, 0.12), TIMBER_DARK)
	k.cone(0.11, 0.11, 0.05, Vector3(0, 0.95, 0.18), iron, 9, Vector3(PI / 2 + 0.35, 0, 0))
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(0.34, 0.09, 0.09), Vector3(side * 0.16, 0.1, -0.14), iron, Vector3(0, 0, side * 0.55))
		k.cone(0.09, 0.0, 0.2, Vector3(side * 0.32, 0.25, -0.12), iron, 4, Vector3(0, 0, side * -0.3))


## An old ship that didn't make it.
static func _wreck(k: MeshKit) -> void:
	k.from(Vector3(0, 0.05, 0))
	for i in 6:
		var x := -0.9 + i * 0.34
		for side: float in [1.0, -1.0]:
			if (i * 3 + int(side)) % 5 != 0:
				k.box(Vector3(0.07, 0.62 - absf(i - 2.5) * 0.06, 0.07), Vector3(x, 0.25, side * 0.34), TIMBER_DARK, Vector3(side * 0.3, 0, 0.12))
	k.box(Vector3(2.0, 0.1, 0.12), Vector3(-0.05, 0.0, 0), TIMBER_DARK, Vector3(0, 0, 0.05))
	for i in 3:
		k.box(Vector3(0.9, 0.09, 0.03), Vector3(-0.35 + i * 0.08, 0.14 + i * 0.12, 0.36 + i * 0.02), TIMBER.darkened(0.12), Vector3(0.2, 0, 0.05))
	k.cone(0.05, 0.03, 1.3, Vector3(0.25, 0.62, 0), TIMBER_DARK, 6, Vector3(0.45, 0, -0.35))
	k.box(Vector3(0.02, 0.42, 0.36), Vector3(0.42, 0.95, 0.42), Palette.PAPER.darkened(0.12), Vector3(0.45, 0.2, -0.35))


static func _sea_rock(k: MeshKit) -> void:
	k.ball(0.36, Vector3(0, 0.08, 0), Palette.STONE, Vector3(1.1, 1.3, 0.9), 7)
	k.ball(0.24, Vector3(0.32, 0.02, 0.12), Palette.STONE_DARK, Vector3(1, 1, 1), 6)
	k.ball(0.18, Vector3(-0.3, 0.02, 0.18), Palette.STONE, Vector3(1.2, 0.8, 1), 6)


static func _sentry(k: MeshKit) -> void:
	_person(k, Palette.LEAF, Palette.SKIN, Palette.WOOD_DARK)
	k.cone(0.075, 0.0, 0.14, Vector3(-0.012, 0.41, 0), Palette.LEAF, 8)
	k.part(3, 0.25).box(Vector3(0.03, 0.12, 0.03), Vector3(0, 0.2, 0.09), Palette.LEAF)
	k.box(Vector3(0.12, 0.018, 0.018), Vector3(0.05, 0.13, 0.09), Palette.WOOD_DARK, Vector3(0, 0, 0.35))
	k.box(Vector3(0.12, 0.018, 0.018), Vector3(-0.05, 0.13, 0.09), Palette.WOOD_DARK, Vector3(0, 0, -0.35))


## Who stands on a building, and where: [model, place].
static func crew(kind: String, arms: int) -> Array:
	match kind:
		"landed_ship": return [["crossbow", Vector3(0.62, 0.34, 0)]]
		"landed_ship2": return [["crossbow", Vector3(0.78, 0.42, 0)], ["crossbow", Vector3(-0.4, 1.18, 0)]]
		"great_ship2": return [["crossbow", Vector3(0.6, 0.72, 0)]]
		"great_ship3": return [["crossbow", Vector3(0.6, 0.72, 0)], ["crossbow", Vector3(-0.6, 0.72, 0)]]
		"captured_fort": return [["crossbow", Vector3(0, 1.22, 0)]]
		"our_tower": return [["crossbow", Vector3(0, 1.24, 0)]]
		"castle_tower": return [["bowman", Vector3(-0.12, 1.22, 0.1)], ["bowman", Vector3(0.14, 1.22, -0.08)]]
		"cage": return [["shipwright", Vector3(0, 0.08, 0)]]
		"siege_workshop": return [["engineer", Vector3(0.02, 0.1, 0.24)]]
		"great_workshop": return [["engineer", Vector3(0.02, 0.1, 0.24)]]
		"egg_clutch": return range(4).map(func(i: int) -> Array: return ["egg:%d" % i, Vector3(cos(i * PI / 2.0 + 0.4) * 0.14, 0.05, sin(i * PI / 2.0 + 0.4) * 0.14)])
		"great_nest": return range(12).map(func(i: int) -> Array: return ["egg:%d" % (i % 4), Vector3(cos(i * 2.4) * 0.09 * sqrt(i + 0.6), 0.08 + (0.04 if i < 4 else 0.0), sin(i * 2.4) * 0.09 * sqrt(i + 0.6))])
		"field1", "field2", "field3", "field4":
			return range(5).map(func(i: int) -> Array: return ["crop%s:%d" % [kind.right(1), i], Vector3(0.05 + (i % 3) * 0.17 - 0.08, 0.03, 0.27 - (i / 3) * 0.3 - (0.0 if i < 3 else 0.02)) if i < 3 else Vector3(0.3, 0.03, -0.05 - (i - 3) * 0.2)])
		"keep_tower": return [["sentry", Vector3(-0.1, 1.0, 0.08)], ["sentry", Vector3(0.12, 1.0, -0.08)]]
		"keep4": return [["archer", Vector3(-0.42, 0.62, 0.0)], ["archer", Vector3(0.42, 0.62, 0.0)], ["archer", Vector3(0.0, 0.62, 0.44)]]
		"keep1": return [["archer", Vector3(0.36, 0.88, -0.2)]]
		"keep2": return [["archer", Vector3(-0.3, 0.97, -0.02)], ["archer", Vector3(0.3, 0.97, -0.32)]]
		"stronghold": return [["sentry", Vector3(-0.2, 0.92, 0)], ["sentry", Vector3(0.2, 0.92, 0)]]
		"crossbow_tower": return [["crossbow", Vector3(0, 1.3, 0)]]
		"crossbow_castle":
			var all: Array = [["crossbow", Vector3(0, 1.42, 0)]]
			for i in 4:
				var a := i * PI / 2.0 + PI / 4.0
				all.append(["small_crossbow", Vector3(cos(a) * 0.3, 0.88, sin(a) * 0.3)])
			return all
		"tower": return [["thrower", Vector3(-0.02, 0.59, 0.02)]]
		"tower+": return [["thrower", Vector3(-0.08, 0.59, 0.1)], ["thrower", Vector3(0.02, 0.59, -0.1)]]
		"crossbow_tower+": return [["crossbow", Vector3(0.02, 1.32, 0.14)], ["crossbow", Vector3(0.02, 1.32, -0.14)]]
		"stone_wall+": return [["sentry", Vector3(0, 0.49, 0)]]
		"rampart": return [["sentry", Vector3(-0.1, 0.8, 0.09)], ["sentry", Vector3(0.1, 0.8, -0.09)]]
		"stone_wall": return [["sentry", Vector3(0, 0.49, 0)]]
		"great_gatehouse":
			var way := gate_way(arms) * 0.36
			return [["sentry", way + Vector3(0, 0.84, 0)], ["sentry", Vector3(0, 0.84, 0) - way]]
	return []


## The line a gatehouse's two towers stand on; people pass across it. Where walls meet at a corner it runs diagonally.
static func gate_way(arms: int) -> Vector3:
	match arms & 15:
		3, 12: return Vector3(1, 0, -1).normalized()
		6, 9: return Vector3(1, 0, 1).normalized()
		10, 2, 8: return Vector3(0, 0, 1)
	return Vector3(1, 0, 0)


static func _gatehouse(k: MeshKit, arms: int, great: bool) -> void:
	var way := gate_way(arms)
	var turn := -atan2(way.z, way.x)
	var tall := 0.78 if great else 0.6
	for dir in 4:  # join each wall to the nearer tower
		if arms & (1 << dir):
			var edge := _way(dir) * 0.5
			var post := way * 0.36 if edge.distance_to(way * 0.36) < edge.distance_to(way * -0.36) else way * -0.36
			_stone_piece(k, post, edge)
	for side: float in [-1.0, 1.0]:
		var at := way * 0.36 * side
		k.cone(0.16, 0.14, tall, at + Vector3(0, tall / 2.0, 0), Palette.STONE, 8)
		k.cone(0.175, 0.175, 0.06, at + Vector3(0, 0.03, 0), Palette.STONE_DARK, 8)
		if great:
			k.cone(0.14, 0.19, 0.07, at + Vector3(0, tall + 0.03, 0), Palette.WOOD, 8)
		else:
			k.cone(0.19, 0.0, 0.22, at + Vector3(0, tall + 0.11, 0), Palette.THATCH, 8)
	k.box(Vector3(0.6, 0.12, 0.26), Vector3(0, 0.56, 0), Palette.STONE_DARK, Vector3(0, turn, 0))
	for i in 3:
		k.box(Vector3(0.1, 0.07, 0.28), way * (i - 1) * 0.17 + Vector3(0, 0.65, 0), Palette.STONE, Vector3(0, turn, 0))
	if great:
		k.box(Vector3(0.16, 0.2, 0.29), Vector3(0, 0.55, 0), Palette.GOLD, Vector3(0, turn, 0))


## The part of a gatehouse that slides up and down.
static func gate_door(arms: int) -> ArrayMesh:
	var way := gate_way(arms)
	var key := "door%s" % way
	if not _cache.has(key):
		var k := MeshKit.new()
		var turn := Vector3(0, -atan2(way.z, way.x), 0)
		for i in 5:
			k.box(Vector3(0.05, 0.5, 0.05), way * (i - 2) * 0.1 + Vector3(0, 0.25, 0), Palette.WOOD_DARK, turn)
		for h: float in [0.12, 0.28, 0.44]:
			k.box(Vector3(0.48, 0.045, 0.07), Vector3(0, h, 0), Palette.INK, turn)
		_cache[key] = k.build()
	return _cache[key]


## Half of a raider boat, after the kraken is done with it. end: 1 for the bow, -1 for the stern.
static func _boat_half(k: MeshKit, end: float) -> void:
	var ribs: Array = [[0.0, 0.28, 0.22, -0.1], [0.3, 0.27, 0.23, -0.08], [0.65, 0.18, 0.34, 0.0], [0.95, 0.02, 0.7, 0.48]]
	for i in 3:
		for side: float in [1.0, -1.0]:
			var a: Array = ribs[i]
			var b: Array = ribs[i + 1]
			var p := [Vector3(a[0] * end, a[2], a[1] * side), Vector3(b[0] * end, b[2], b[1] * side), Vector3(b[0] * end, b[3], 0), Vector3(a[0] * end, a[3], 0)]
			k.quad(p[0], p[1], p[2], p[3], Palette.WOOD_DARK)
			k.quad(p[3], p[2], p[1], p[0], Palette.WOOD)
	for i in 5:  # splinters where it broke
		k.box(Vector3(0.16, 0.03, 0.05), Vector3(-0.05 * end, 0.02 + (i % 3) * 0.08, -0.2 + i * 0.1), Palette.WOOD if i % 2 else Palette.THATCH, Vector3(0, i * 0.5 - 1.0, 0.25 * end))
	if end < 0:
		k.cone(0.022, 0.018, 0.7, Vector3(-0.2, 0.45, 0), Palette.WOOD_DARK, 5, Vector3(0, 0, 0.5))


static func _boat(k: MeshKit) -> void:
	# The hull is lofted through these cross sections: [along, half width, rail height, keel height]
	var ribs: Array = [[-0.95, 0.02, 0.62, 0.42], [-0.7, 0.17, 0.33, 0.02], [-0.3, 0.27, 0.22, -0.1],
		[0.2, 0.28, 0.22, -0.1], [0.62, 0.18, 0.34, 0.0], [0.95, 0.02, 0.72, 0.5]]
	for i in ribs.size() - 1:
		var a: Array = ribs[i]
		var b: Array = ribs[i + 1]
		for side: float in [1.0, -1.0]:
			var a_top := Vector3(a[0], a[2], a[1] * side)
			var b_top := Vector3(b[0], b[2], b[1] * side)
			var a_mid := Vector3(a[0], (a[2] + a[3]) / 2.0, a[1] * 0.85 * side)
			var b_mid := Vector3(b[0], (b[2] + b[3]) / 2.0, b[1] * 0.85 * side)
			var a_low := Vector3(a[0], a[3], 0)
			var b_low := Vector3(b[0], b[3], 0)
			if side > 0:
				k.quad(a_top, b_top, b_mid, a_mid, Palette.WOOD_DARK)
				k.quad(a_mid, b_mid, b_low, a_low, Palette.INK)
			else:
				k.quad(b_top, a_top, a_mid, b_mid, Palette.WOOD_DARK)
				k.quad(b_mid, a_mid, a_low, b_low, Palette.INK)
		if i > 0 and i < 4:
			k.quad(Vector3(a[0], 0.12, -a[1] * 0.9), Vector3(b[0], 0.12, -b[1] * 0.9),
				Vector3(b[0], 0.12, b[1] * 0.9), Vector3(a[0], 0.12, a[1] * 0.9), Palette.WOOD)
	k.cone(0.022, 0.018, 1.0, Vector3(-0.1, 0.6, 0), Palette.WOOD_DARK, 5)
	k.box(Vector3(0.03, 0.03, 0.8), Vector3(-0.1, 1.05, 0), Palette.WOOD_DARK)
	# A torn sail, bellied forward.
	for i in 4:
		var z0 := -0.36 + i * 0.18
		var x0 := -0.08 + sin((i) / 4.0 * PI) * 0.12
		var x1 := -0.08 + sin((i + 1) / 4.0 * PI) * 0.12
		var tear: float = [0.42, 0.34, 0.46, 0.37][i]
		k.quad(Vector3(-0.08, 1.04, z0), Vector3(-0.08, 1.04, z0 + 0.18), Vector3(x1, tear + 0.05, z0 + 0.18),
			Vector3(x0, tear, z0), Palette.FOE_MASK, Color("b9c2b4"))
	k.ball(0.055, Vector3(0.97, 0.82, 0), Palette.FOE_GLOW)


static func _tree(k: MeshKit) -> void:
	k.cone(0.035, 0.02, 0.24, Vector3(0, 0.12, 0), Palette.WOOD_DARK, 5)
	k.cone(0.19, 0.03, 0.3, Vector3(0, 0.33, 0), Palette.LEAF, 7)
	k.cone(0.14, 0.0, 0.3, Vector3(0.01, 0.52, 0), Palette.LEAF_LIGHT, 7)


static func _bush(k: MeshKit) -> void:
	k.ball(0.07, Vector3(0, 0.05, 0), Palette.LEAF, Vector3(1.2, 0.8, 1), 6)
	k.ball(0.05, Vector3(0.07, 0.04, 0.04), Palette.LEAF_LIGHT, Vector3.ONE, 6)


static func _rock(k: MeshKit) -> void:
	k.ball(0.09, Vector3(0, 0.03, 0), Palette.CHALK, Vector3(1.3, 0.8, 1), 5)
	k.ball(0.05, Vector3(0.1, 0.02, 0.05), Palette.STONE, Vector3(1.1, 0.8, 1), 5)


static func _rubble(k: MeshKit) -> void:
	for i in 9:
		var a := i * 2.4
		k.box(Vector3(0.14, 0.08, 0.1), Vector3(cos(a) * i * 0.03, 0.04, sin(a) * i * 0.03),
			[Palette.STONE_DARK, Palette.WOOD_DARK, Palette.INK][i % 3], Vector3(0.2 * i, a, 0.3))


# ---------------------------------------------------------------- the giant and his lawn

const ROT := Color("c3dc9c")
const DIRT := Color("6b5140")


## Gentle, grumpy, and as tall as a tower: a big nose, a mossy beard, a daisy on his head. shirt is his color, or his owner's.
static func _giant(k: MeshKit, shirt: Color) -> void:
	var skin := Color("f0c4a2")
	for side: float in [1.0, -1.0]:
		k.part(1 if side > 0 else 2, 0.5).cone(0.15, 0.17, 0.46, Vector3(0, 0.29, 0.17 * side), Color("b98a6c"), 9)
		k.ball(0.16, Vector3(0.06, 0.07, 0.17 * side), Palette.WOOD_DARK, Vector3(1.4, 0.62, 0.95), 9)
	k.part(0).ball(0.4, Vector3(0, 0.82, 0), shirt, Vector3(0.95, 1.02, 1.08), 12)
	k.cone(0.39, 0.4, 0.13, Vector3(0, 0.6, 0), Palette.WOOD_DARK, 12)
	k.box(Vector3(0.05, 0.11, 0.15), Vector3(0.39, 0.6, 0), Palette.GOLD)
	k.box(Vector3(0.03, 0.15, 0.15), Vector3(0.33, 0.92, 0.17), Palette.THATCH, Vector3(0.2, 0, 0.35))  # a patch
	k.ball(0.25, Vector3(0.09, 1.3, 0), skin, Vector3(0.95, 1.02, 1.0), 12)
	k.ball(0.085, Vector3(0.34, 1.27, 0), skin.darkened(0.12), Vector3(1.1, 0.95, 0.95), 8)
	k.ball(0.24, Vector3(0.12, 1.14, 0), Color("8fae6a"), Vector3(0.95, 0.8, 0.98), 10)
	k.cone(0.0, 0.13, 0.26, Vector3(0.2, 0.98, 0), Color("8fae6a"), 8)
	k.ball(0.26, Vector3(0.0, 1.4, 0), Color("9dbd74"), Vector3(0.95, 0.62, 1.02), 10)
	for z: float in [0.1, -0.1]:
		k.ball(0.036, Vector3(0.31, 1.36, z), Palette.INK, Vector3.ONE, 7)
		k.ball(0.012, Vector3(0.342, 1.372, z), Color.WHITE, Vector3.ONE, 5)
		k.box(Vector3(0.05, 0.03, 0.12), Vector3(0.31, 1.43, z), Color("6f8a50"), Vector3(-signf(z) * 0.35, 0, 0))
		k.ball(0.07, Vector3(0.06, 1.29, z * 2.6), skin.darkened(0.06), Vector3(0.7, 1.1, 0.6), 7)
	for i in 6:  # the daisy
		k.ball(0.032, Vector3(-0.02 + cos(i * TAU / 6) * 0.05, 1.58, sin(i * TAU / 6) * 0.05), Color.WHITE, Vector3(1, 0.5, 1), 5)
	k.ball(0.03, Vector3(-0.02, 1.59, 0), Palette.GOLD, Vector3.ONE, 6)
	k.part(4, 1.02).cone(0.1, 0.12, 0.5, Vector3(0.04, 0.78, -0.46), shirt, 8)
	k.ball(0.12, Vector3(0.05, 0.5, -0.47), skin, Vector3.ONE, 8)
	k.part(3, 1.02).cone(0.1, 0.12, 0.5, Vector3(0.04, 0.78, 0.46), shirt, 8)
	k.ball(0.12, Vector3(0.05, 0.5, 0.47), skin, Vector3.ONE, 8)
	k.cone(0.055, 0.15, 0.86, Vector3(0.36, 0.52, 0.47), Palette.WOOD_DARK, 8, Vector3(0, 0, -PI / 2 + 0.15))  # half a tree for a club
	k.ball(0.1, Vector3(0.66, 0.66, 0.5), Palette.LEAF_LIGHT, Vector3.ONE, 6)


## Mossy and clumsy. Arms out in front, one eye bigger than the other.
static func _zombie(k: MeshKit, cloth: Color, extra := "") -> void:
	k.part(1, 0.12).box(Vector3(0.055, 0.12, 0.05), Vector3(0, 0.06, 0.045), cloth.darkened(0.35))
	k.part(2, 0.12).box(Vector3(0.055, 0.1, 0.05), Vector3(0, 0.07, -0.045), ROT.darkened(0.15))
	k.part(0).cone(0.1, 0.07, 0.2, Vector3(0.005, 0.21, 0), cloth, 7, Vector3(0, 0, -0.12))
	k.box(Vector3(0.05, 0.07, 0.05), Vector3(0.07, 0.17, 0.05), cloth.lightened(0.25), Vector3(0.2, 0, 0.2))
	k.ball(0.074, Vector3(0.045, 0.36, 0), ROT, Vector3(0.95, 1.08, 0.95), 8)
	k.ball(0.024, Vector3(0.108, 0.378, 0.03), Palette.PAPER, Vector3.ONE, 6)
	k.ball(0.016, Vector3(0.11, 0.372, -0.03), Palette.PAPER, Vector3.ONE, 6)
	for z: float in [0.03, -0.03]:
		k.ball(0.008, Vector3(0.13, 0.376, z), Palette.INK, Vector3.ONE, 4)
	k.box(Vector3(0.012, 0.014, 0.05), Vector3(0.113, 0.325, 0), Palette.INK, Vector3(0.15, 0, 0))
	k.ball(0.05, Vector3(0.02, 0.425, -0.02), Palette.LEAF, Vector3(1.1, 0.45, 1.1), 6)
	k.part(4, 0.28).box(Vector3(0.17, 0.036, 0.036), Vector3(0.12, 0.265, -0.07), ROT)
	k.part(3, 0.28).box(Vector3(0.17, 0.036, 0.036), Vector3(0.12, 0.285, 0.07), ROT)
	match extra:
		"weed":
			k.part(0).cone(0.09, 0.05, 0.03, Vector3(0.03, 0.42, 0), Color("2f8f72"), 6)
			for z: float in [-0.05, 0.0, 0.06]:
				k.box(Vector3(0.014, 0.13, 0.02), Vector3(-0.04, 0.35, z), Color("2f8f72"), Vector3(0, 0, 0.15))
		"spade":
			k.box(Vector3(0.3, 0.022, 0.022), Vector3(0.2, 0.3, 0.09), Palette.WOOD_DARK)
			k.box(Vector3(0.1, 0.016, 0.08), Vector3(0.38, 0.3, 0.09), Palette.STEEL)
			k.part(0).cone(0.085, 0.07, 0.05, Vector3(0.03, 0.43, 0), Palette.GOLD, 8)
			k.ball(0.022, Vector3(0.1, 0.44, 0), Palette.FOAM, Vector3.ONE, 5)
		"bones":
			k.cone(0.012, 0.012, 0.13, Vector3(0.2, 0.33, 0.07), Palette.CHALK, 5, Vector3(0.3, 0, 0))
			k.ball(0.02, Vector3(0.2, 0.395, 0.09), Palette.CHALK, Vector3.ONE, 5)
			k.ball(0.02, Vector3(0.2, 0.265, 0.05), Palette.CHALK, Vector3.ONE, 5)
			k.part(0).cone(0.07, 0.08, 0.14, Vector3(-0.1, 0.24, 0), Palette.WOOD, 7)
			for z: float in [-0.03, 0.03]:
				k.cone(0.012, 0.012, 0.12, Vector3(-0.1, 0.34, z), Palette.CHALK, 5, Vector3(z * 6.0, 0, 0))


static func _wheelbarrow(k: MeshKit) -> void:
	k.part(0).box(Vector3(0.34, 0.12, 0.24), Vector3(0.12, 0.2, 0), Palette.WOOD)
	k.box(Vector3(0.38, 0.03, 0.28), Vector3(0.12, 0.27, 0), Palette.WOOD_DARK)
	k.cone(0.09, 0.09, 0.05, Vector3(0.34, 0.09, 0), Palette.WOOD_DARK, 10, Vector3(PI / 2, 0, 0))
	for z: float in [0.1, -0.1]:
		k.box(Vector3(0.36, 0.025, 0.025), Vector3(-0.15, 0.23, z), Palette.WOOD_DARK, Vector3(0, 0, -0.15))
	k.ball(0.085, Vector3(0.14, 0.4, 0), ROT, Vector3(0.95, 1.08, 0.95), 8)  # the lucky one, riding
	k.cone(0.09, 0.07, 0.12, Vector3(0.12, 0.3, 0), Color("a8644e"), 7)
	for z: float in [0.035, -0.035]:
		k.ball(0.022, Vector3(0.21, 0.42, z), Palette.PAPER, Vector3.ONE, 6)
		k.ball(0.008, Vector3(0.23, 0.42, z), Palette.INK, Vector3.ONE, 4)
	k.from(Vector3(-0.36, 0, 0))
	_zombie(k, Color("93a8cc"))
	k.from(Vector3.ZERO)


static func _big_zombie(k: MeshKit, s: float, cloth: Color) -> void:
	for side: float in [1.0, -1.0]:
		k.part(1 if side > 0 else 2, 0.2 * s).box(Vector3(0.12, 0.2, 0.11) * s, Vector3(0, 0.1, 0.09 * side) * s, cloth.darkened(0.4))
	k.part(0).ball(0.22 * s, Vector3(0, 0.4, 0) * s, cloth, Vector3(0.95, 1.1, 1.1), 10)
	k.ball(0.13 * s, Vector3(0.1, 0.7, 0) * s, ROT, Vector3(0.95, 1.08, 0.98), 9)
	k.ball(0.04 * s, Vector3(0.21, 0.73, 0.05) * s, Palette.PAPER, Vector3.ONE, 7)
	k.ball(0.028 * s, Vector3(0.215, 0.72, -0.05) * s, Palette.PAPER, Vector3.ONE, 7)
	for z: float in [0.05, -0.05]:
		k.ball(0.013 * s, Vector3(0.245, 0.727, z) * s, Palette.INK, Vector3.ONE, 5)
	k.box(Vector3(0.02, 0.022, 0.1) * s, Vector3(0.22, 0.64, 0) * s, Palette.INK)
	k.part(4, 0.5 * s).cone(0.05 * s, 0.065 * s, 0.3 * s, Vector3(0.05, 0.38, -0.25) * s, cloth, 7)
	k.ball(0.06 * s, Vector3(0.06, 0.23, -0.25) * s, ROT, Vector3.ONE, 7)
	k.part(3, 0.5 * s).cone(0.05 * s, 0.065 * s, 0.3 * s, Vector3(0.05, 0.38, 0.25) * s, cloth, 7)
	k.ball(0.06 * s, Vector3(0.06, 0.23, 0.25) * s, ROT, Vector3.ONE, 7)


static func _gravedigger(k: MeshKit) -> void:
	var s := 1.5
	_big_zombie(k, s, Color("b08a68"))
	k.box(Vector3(0.72, 0.035, 0.035) * s, Vector3(0.28, 0.25, 0.25) * s, Palette.WOOD_DARK)
	k.box(Vector3(0.2, 0.025, 0.17) * s, Vector3(0.7, 0.25, 0.25) * s, Palette.STEEL)
	k.part(0).cone(0.24 * s, 0.24 * s, 0.025 * s, Vector3(0.08, 0.8, 0) * s, Color("7a6a92"), 11)
	k.cone(0.13 * s, 0.11 * s, 0.16 * s, Vector3(0.07, 0.88, 0) * s, Color("7a6a92"), 9)
	k.cone(0.133 * s, 0.13 * s, 0.03 * s, Vector3(0.07, 0.83, 0) * s, Palette.PLAYERS[0], 9)


static func _bell_ringer(k: MeshKit) -> void:
	var s := 2.0
	_big_zombie(k, s, Color("9a88c8"))
	k.cone(0.045 * s, 0.12 * s, 0.05 * s, Vector3(0.12, 0.05, 0.25) * s, Palette.GOLD, 10)
	k.cone(0.13 * s, 0.06 * s, 0.17 * s, Vector3(0.12, 0.13, 0.25) * s, Palette.GOLD, 11)
	k.ball(0.03 * s, Vector3(0.12, 0.035, 0.25) * s, Palette.WOOD_DARK, Vector3.ONE, 6)
	k.part(0).cone(0.26 * s, 0.19 * s, 0.34 * s, Vector3(-0.05, 0.36, 0) * s, Color("7565a8"), 9)
	k.cone(0.15 * s, 0.0, 0.34 * s, Vector3(0.05, 0.9, 0) * s, Color("7565a8"), 9, Vector3(0, 0, 0.25))
	k.ball(0.04 * s, Vector3(-0.01, 1.07, 0) * s, Palette.GOLD, Vector3.ONE, 7)
	k.cone(0.05 * s, 0.05 * s, 0.02 * s, Vector3(0.18, 0.48, 0) * s, Palette.GOLD, 9, Vector3(0, 0, PI / 2))


## As long as the lawn is wide. A round door on both sides, a chimney, and what is left of his flowers.
static func _giant_hill(k: MeshKit) -> void:
	var green := Color("86a95a")
	k.ball(1.0, Vector3(0, -0.05, 0), green, Vector3(0.72, 1.45, 2.35), 20)
	k.ball(0.7, Vector3(0, -0.05, -1.75), green.darkened(0.05), Vector3(0.85, 1.05, 1.2), 14)
	k.ball(0.7, Vector3(0, -0.05, 1.75), green.lightened(0.05), Vector3(0.85, 1.05, 1.2), 14)
	for side: float in [1.0, -1.0]:
		k.cone(0.5, 0.5, 0.16, Vector3(0.6 * side, 0.46, 0), Palette.STONE, 16, Vector3(0, 0, PI / 2))
		k.cone(0.41, 0.41, 0.2, Vector3(0.61 * side, 0.45, 0), Palette.WOOD, 16, Vector3(0, 0, PI / 2))
		for z: float in [-0.2, 0.0, 0.2]:
			k.box(Vector3(0.02, 0.7, 0.02), Vector3(0.715 * side, 0.45, z), Palette.WOOD_DARK)
		k.ball(0.05, Vector3(0.73 * side, 0.45, 0.28 * side), Palette.GOLD, Vector3.ONE, 7)
		for z: float in [-0.95, 0.95]:  # round windows, all lit up
			k.cone(0.19, 0.19, 0.1, Vector3(0.6 * side, 0.62, z), Palette.STONE_DARK, 12, Vector3(0, 0, PI / 2))
			k.cone(0.14, 0.14, 0.12, Vector3(0.61 * side, 0.62, z), Palette.GOLD, 12, Vector3(0, 0, PI / 2))
			k.box(Vector3(0.02, 0.27, 0.025), Vector3(0.68 * side, 0.62, z), Palette.WOOD_DARK)
	k.cone(0.13, 0.1, 0.42, Vector3(-0.1, 1.42, -0.6), Palette.STONE_DARK, 8)
	k.cone(0.13, 0.13, 0.06, Vector3(-0.1, 1.63, -0.6), Palette.STONE, 8)
	for i in 16:
		var z := -2.0 + i * 0.27
		var side := 1.0 if i % 2 else -1.0
		var x := side * (0.45 + 0.14 * sin(i * 2.1))
		var high := 1.35 * sqrt(maxf(0.0, 1.0 - (x / 0.72) ** 2 - (z / 2.35) ** 2))
		var bloom: Color = [Palette.PLAYERS[4], Palette.GOLD, Color.WHITE, Palette.PLAYERS[0]][i % 4]
		k.cone(0.012, 0.012, 0.14, Vector3(x, high + 0.03, z), Palette.LEAF, 4)
		k.ball(0.05, Vector3(x, high + 0.11, z), bloom, Vector3(1, 0.6, 1), 6)


static func _beehive(k: MeshKit) -> void:
	for x: float in [-0.13, 0.13]:
		for z: float in [-0.13, 0.13]:
			k.cone(0.02, 0.02, 0.18, Vector3(x, 0.09, z), Palette.WOOD_DARK, 5)
	k.box(Vector3(0.36, 0.04, 0.36), Vector3(0, 0.19, 0), Palette.WOOD)
	for i in 5:
		var wide: float = [0.17, 0.19, 0.18, 0.14, 0.08][i]
		k.ball(wide, Vector3(0, 0.27 + i * 0.075, 0), Palette.THATCH if i % 2 else Palette.THATCH.lightened(0.18), Vector3(1, 0.45, 1), 10)
	k.ball(0.04, Vector3(0.17, 0.31, 0), Palette.INK, Vector3(0.5, 1, 1), 7)
	for i in 5:
		var a := i * TAU / 5
		var at := Vector3(cos(a) * 0.3, 0.4 + 0.08 * sin(i * 2.3), sin(a) * 0.3)
		k.ball(0.022, at, Palette.GOLD, Vector3(1.4, 1, 1), 5)
		k.box(Vector3(0.012, 0.03, 0.045), at, Palette.INK)
		k.box(Vector3(0.02, 0.006, 0.08), at + Vector3(0, 0.024, 0), Color.WHITE)


static func _scarecrow(k: MeshKit) -> void:
	k.cone(0.03, 0.03, 0.6, Vector3(0, 0.3, 0), Palette.WOOD_DARK, 6)
	k.box(Vector3(0.04, 0.04, 0.72), Vector3(0, 0.46, 0), Palette.WOOD_DARK)
	k.cone(0.16, 0.1, 0.3, Vector3(0, 0.39, 0), Palette.PLAYERS[0].lightened(0.1), 8)
	k.box(Vector3(0.03, 0.09, 0.09), Vector3(0.12, 0.36, 0.03), Palette.GOLD, Vector3(0.3, 0, 0.2))
	for z: float in [0.27, -0.27]:
		k.cone(0.06, 0.05, 0.22, Vector3(0, 0.46, z * 0.85), Palette.PLAYERS[0].lightened(0.1), 7, Vector3(PI / 2, 0, 0))
		for i in 3:
			k.box(Vector3(0.012, 0.012, 0.12), Vector3((i - 1) * 0.025, 0.45, signf(z) * 0.38), Palette.THATCH, Vector3((i - 1) * 0.3, 0, 0))
	k.ball(0.12, Vector3(0, 0.66, 0), Palette.SAND, Vector3.ONE, 9)
	for z: float in [0.04, -0.04]:
		k.ball(0.02, Vector3(0.105, 0.68, z), Palette.INK, Vector3.ONE, 5)
	k.box(Vector3(0.012, 0.015, 0.09), Vector3(0.112, 0.62, 0), Palette.INK)
	k.cone(0.21, 0.19, 0.025, Vector3(0, 0.745, 0), Palette.THATCH, 10)
	k.cone(0.12, 0.05, 0.14, Vector3(0, 0.82, 0), Palette.THATCH, 8)


static func _sprinkler(k: MeshKit) -> void:
	k.cone(0.3, 0.3, 0.012, Vector3(0, 0.008, 0), DIRT, 12)
	k.cone(0.14, 0.12, 0.22, Vector3(0, 0.12, 0), Palette.WOOD, 9)
	for y: float in [0.06, 0.18]:
		k.cone(0.143, 0.14, 0.022, Vector3(0, y, 0), Palette.STEEL, 9)
	k.cone(0.025, 0.02, 0.2, Vector3(0, 0.32, 0), Palette.STEEL, 6)
	k.box(Vector3(0.24, 0.025, 0.025), Vector3(0, 0.42, 0), Palette.STEEL)
	for i in 12:
		var a := i * TAU / 6
		var out := 0.14 + (i / 6) * 0.13
		k.ball(0.018, Vector3(cos(a + i / 6 * 0.4) * out, 0.47 - (i / 6) * 0.1, sin(a + i / 6 * 0.4) * out), Color("9fdcec"), Vector3.ONE, 5)


static func _compost(k: MeshKit) -> void:
	for side: float in [1.0, -1.0]:
		for y: float in [0.05, 0.14, 0.23]:
			k.box(Vector3(0.52, 0.055, 0.025), Vector3(0, y, 0.24 * side), Palette.WOOD)
			k.box(Vector3(0.025, 0.055, 0.52), Vector3(0.24 * side, y, 0), Palette.WOOD.lightened(0.08))
	k.ball(0.25, Vector3(0, 0.2, 0), DIRT, Vector3(1, 0.7, 1), 9)
	for i in 6:
		var a := i * 2.4
		k.ball(0.05, Vector3(cos(a) * 0.13, 0.33 - (i % 3) * 0.02, sin(a) * 0.13), [Palette.LEAF_LIGHT, Palette.EMBER, Palette.PLAYERS[0], Palette.GOLD][i % 4], Vector3(1, 0.7, 1), 6)
	k.cone(0.01, 0.01, 0.14, Vector3(0.02, 0.44, 0), Palette.LEAF, 4)
	k.ball(0.05, Vector3(0.05, 0.5, 0), Palette.LEAF_LIGHT, Vector3(1.3, 0.4, 0.8), 6)


static func _garden_gate(k: MeshKit) -> void:
	for z: float in [0.42, -0.42]:
		k.box(Vector3(0.1, 0.52, 0.1), Vector3(0, 0.26, z), Palette.WOOD_DARK)
		k.ball(0.06, Vector3(0, 0.55, z), Palette.GOLD, Vector3.ONE, 7)
	for i in 6:
		var z := -0.31 + i * 0.124
		k.box(Vector3(0.035, 0.4, 0.085), Vector3(0, 0.24, z), Palette.PAPER)
		k.roof(Vector3(0.085, 0.06, 0.035), Vector3(0, 0.47, z), Palette.PAPER, Vector3(0, PI / 2, 0))
	for y: float in [0.13, 0.33]:
		k.box(Vector3(0.055, 0.045, 0.76), Vector3(-0.02, y, 0), Palette.PAPER.darkened(0.1))
	for i in 3:  # the spring
		k.cone(0.05, 0.05, 0.02, Vector3(-0.07 - i * 0.045, 0.23, 0), Palette.STEEL, 8, Vector3(0, 0, PI / 2))


static func _gravestone(k: MeshKit) -> void:
	var stone := Palette.STONE_DARK.lightened(0.05)
	k.box(Vector3(0.09, 0.34, 0.26), Vector3(0, 0.16, 0), stone, Vector3(0.1, 0, 0.12))
	k.cone(0.13, 0.13, 0.09, Vector3(-0.04, 0.33, -0.034), stone, 12, Vector3(0.1, 0, PI / 2 + 0.12))
	k.box(Vector3(0.02, 0.025, 0.14), Vector3(0.03, 0.27, -0.02), stone.darkened(0.3), Vector3(0.1, 0, 0.12))
	k.box(Vector3(0.02, 0.025, 0.1), Vector3(0.036, 0.21, -0.02), stone.darkened(0.3), Vector3(0.1, 0, 0.12))
	k.box(Vector3(0.36, 0.05, 0.28), Vector3(0.2, 0.02, 0), DIRT)
	k.ball(0.06, Vector3(-0.02, 0.05, 0.14), Palette.LEAF, Vector3(1.2, 0.7, 1), 6)


static func _stump(k: MeshKit) -> void:
	k.cone(0.2, 0.15, 0.24, Vector3(0, 0.12, 0), Palette.WOOD, 9)
	k.cone(0.14, 0.14, 0.02, Vector3(0, 0.245, 0), Palette.SAND, 9)
	k.cone(0.07, 0.07, 0.025, Vector3(0, 0.247, 0), Palette.THATCH, 8)
	for i in 4:
		var a := i * TAU / 4 + 0.4
		k.cone(0.05, 0.02, 0.2, Vector3(cos(a) * 0.2, 0.03, sin(a) * 0.2), Palette.WOOD_DARK, 5, Vector3(0, -a, -PI / 2 + 0.3))
	k.ball(0.05, Vector3(0.16, 0.18, 0.08), Palette.PLAYERS[0], Vector3(1, 0.5, 1), 7)


static func _broken_fence(k: MeshKit) -> void:
	for i in 4:
		var z := -0.36 + i * 0.24
		k.box(Vector3(0.035, [0.4, 0.2, 0.36, 0.28][i], 0.05), Vector3(0, [0.2, 0.1, 0.18, 0.14][i], z), Palette.INK.lightened(0.1), Vector3([0.0, 0.3, -0.12, 0.25][i], 0, 0))
	k.box(Vector3(0.03, 0.03, 0.5), Vector3(0, 0.27, 0.16), Palette.INK.lightened(0.1), Vector3(0.22, 0, 0))
	k.box(Vector3(0.03, 0.03, 0.36), Vector3(0.08, 0.02, -0.2), Palette.INK.lightened(0.1), Vector3(0, 0.6, 0))


static func _old_urn(k: MeshKit) -> void:
	k.box(Vector3(0.24, 0.1, 0.24), Vector3(0, 0.05, 0), Palette.STONE_DARK)
	k.cone(0.06, 0.15, 0.2, Vector3(0, 0.2, 0), Palette.STONE, 9)
	k.cone(0.16, 0.13, 0.07, Vector3(0, 0.33, 0), Palette.STONE, 9)
	k.ball(0.11, Vector3(0, 0.37, 0), Palette.LEAF, Vector3(1.1, 0.6, 1.1), 7)
	k.box(Vector3(0.02, 0.2, 0.02), Vector3(0.12, 0.27, 0.05), Palette.LEAF)


static func _bare_tree(k: MeshKit) -> void:
	var bark := Palette.WOOD_DARK.darkened(0.1)
	k.cone(0.085, 0.05, 0.62, Vector3(0, 0.3, 0), bark, 6, Vector3(0, 0, 0.08))
	for b: Array in [[0.5, 0.8, 0.44], [0.62, -0.75, 0.4], [0.74, 0.4, 0.34], [0.8, -0.3, 0.32]]:
		var tip: float = b[1]
		k.cone(0.03, 0.01, b[2], Vector3(-0.04 - sin(tip) * b[2] / 2, b[0] + cos(tip) * b[2] / 2 - 0.05, tip * 0.05), bark, 5, Vector3(0, 0, tip))
		k.cone(0.014, 0.004, 0.18, Vector3(-0.04 - sin(tip) * b[2] * 0.7, b[0] + cos(tip) * b[2] * 0.7, 0.06), bark, 4, Vector3(0.8, 0, tip * 0.4))


static func _old_lantern(k: MeshKit) -> void:
	k.cone(0.03, 0.025, 0.6, Vector3(0, 0.3, 0), Palette.INK, 6)
	k.cone(0.07, 0.05, 0.05, Vector3(0, 0.025, 0), Palette.INK, 7)
	k.box(Vector3(0.12, 0.15, 0.12), Vector3(0, 0.67, 0), Palette.GOLD.lightened(0.25))
	for x: float in [-0.06, 0.06]:
		for z: float in [-0.06, 0.06]:
			k.box(Vector3(0.018, 0.16, 0.018), Vector3(x, 0.67, z), Palette.INK)
	k.cone(0.12, 0.0, 0.09, Vector3(0, 0.79, 0), Palette.INK, 4, Vector3(0, PI / 4, 0))


## Somebody very big came this way.
static func _footprint(k: MeshKit) -> void:
	k.cone(0.2, 0.2, 0.012, Vector3(0, 0.007, 0), DIRT, 12, Vector3.ZERO)
	k.cone(0.15, 0.15, 0.012, Vector3(-0.2, 0.0065, 0), DIRT, 10)
	for i in 4:
		k.cone(0.05, 0.05, 0.012, Vector3(0.23 - absf(i - 1.2) * 0.03, 0.007, -0.14 + i * 0.095), DIRT, 7)


# ---------------------------------------------------------------- animals, all with a scarf or saddle in their owner's color

## Four legs that trot. long and wide: where they stand.
static func _legs(k: MeshKit, long: float, wide: float, high: float, thick: float, color: Color) -> void:
	for x: float in [long, -long]:
		for z: float in [wide, -wide]:
			k.part(1 if (x > 0) == (z > 0) else 2, high).cone(thick, thick * 0.9, high, Vector3(x, high / 2, z), color, 6)
	k.part(0)


static func _eyes(k: MeshKit, at: Vector3, apart: float, size := 0.014) -> void:
	for z: float in [apart, -apart]:
		k.ball(size, at + Vector3(0, 0, z), Palette.INK, Vector3.ONE, 5)


static func _cow(k: MeshKit) -> void:
	_legs(k, 0.13, 0.075, 0.13, 0.03, Palette.PAPER)
	k.ball(0.16, Vector3(-0.01, 0.23, 0), Palette.PAPER, Vector3(1.35, 0.85, 0.85), 10)
	for p: Vector3 in [Vector3(0.05, 0.3, 0.08), Vector3(-0.12, 0.25, -0.1), Vector3(-0.1, 0.32, 0.03)]:
		k.ball(0.07, p, Color("7a5a4e"), Vector3(1.2, 0.6, 0.8), 7)
	k.box(Vector3(0.15, 0.03, 0.29), Vector3(-0.01, 0.335, 0), MeshKit.TINT)
	k.ball(0.085, Vector3(0.25, 0.32, 0), Palette.PAPER, Vector3(1.15, 1, 0.9), 8)
	k.ball(0.055, Vector3(0.33, 0.295, 0), Color("f0b4a4"), Vector3(0.8, 0.8, 1.1), 7)
	for z: float in [0.08, -0.08]:
		k.cone(0.02, 0.0, 0.13, Vector3(0.27, 0.41, z * 1.2), Palette.SAND, 6, Vector3(signf(z) * 0.7, 0, -0.5))
		k.ball(0.03, Vector3(0.22, 0.36, z * 1.35), Color("7a5a4e"), Vector3(0.7, 0.5, 1.4), 5)
	_eyes(k, Vector3(0.325, 0.35, 0), 0.045)
	k.cone(0.075, 0.075, 0.03, Vector3(0.18, 0.3, 0), MeshKit.TINT, 9, Vector3(0, 0, PI / 2 - 0.4))
	k.ball(0.026, Vector3(0.22, 0.215, 0), Palette.GOLD, Vector3.ONE, 6)
	k.part(4, 0.28).box(Vector3(0.14, 0.015, 0.015), Vector3(-0.26, 0.26, 0), Palette.PAPER, Vector3(0, 0, 0.7))


static func _dog(k: MeshKit) -> void:
	var fur := Color("d9a566")
	_legs(k, 0.07, 0.04, 0.09, 0.018, fur)
	k.ball(0.075, Vector3(0, 0.14, 0), fur, Vector3(1.5, 0.85, 0.85), 8)
	k.ball(0.062, Vector3(0.13, 0.225, 0), fur, Vector3(1.05, 1, 0.95), 8)
	k.ball(0.034, Vector3(0.185, 0.21, 0), Palette.PAPER, Vector3(1.2, 0.8, 0.9), 6)
	k.ball(0.014, Vector3(0.22, 0.222, 0), Palette.INK, Vector3.ONE, 5)
	for z: float in [0.055, -0.055]:
		k.ball(0.032, Vector3(0.105, 0.235, z), Color("8a5f4b"), Vector3(0.6, 1.4, 0.5), 6)
	_eyes(k, Vector3(0.18, 0.245, 0), 0.028, 0.01)
	k.cone(0.05, 0.05, 0.025, Vector3(0.085, 0.18, 0), MeshKit.TINT, 8, Vector3(0, 0, PI / 2 - 0.7))
	k.part(4, 0.16).cone(0.016, 0.01, 0.12, Vector3(-0.14, 0.21, 0), fur, 5, Vector3(0, 0, 0.6))


static func _cat(k: MeshKit) -> void:
	var fur := Color("ccc6dc")
	_legs(k, 0.065, 0.035, 0.085, 0.016, fur)
	k.ball(0.068, Vector3(0, 0.13, 0), fur, Vector3(1.5, 0.85, 0.8), 8)
	for x: float in [-0.05, 0.0, 0.05]:
		k.box(Vector3(0.018, 0.012, 0.09), Vector3(x, 0.187, 0), Color("6a6480"))
	k.ball(0.062, Vector3(0.12, 0.215, 0), fur, Vector3(0.95, 0.95, 1.05), 8)
	for z: float in [0.036, -0.036]:
		k.cone(0.024, 0.0, 0.055, Vector3(0.115, 0.285, z), fur, 4)
		k.box(Vector3(0.005, 0.004, 0.07), Vector3(0.17, 0.2, z * 1.6), Palette.PAPER)
	k.ball(0.009, Vector3(0.18, 0.21, 0), Color("f0a4a4"), Vector3.ONE, 5)
	_eyes(k, Vector3(0.17, 0.23, 0), 0.026, 0.011)
	k.cone(0.045, 0.045, 0.022, Vector3(0.078, 0.17, 0), MeshKit.TINT, 8, Vector3(0, 0, PI / 2 - 0.7))
	k.part(4, 0.14).cone(0.014, 0.012, 0.19, Vector3(-0.13, 0.22, 0), fur, 5, Vector3(0, 0, 0.25))


static func _bear(k: MeshKit) -> void:
	var fur := Color("c99a72")
	_legs(k, 0.13, 0.1, 0.13, 0.05, fur.darkened(0.12))
	k.ball(0.2, Vector3(-0.02, 0.26, 0), fur, Vector3(1.25, 0.95, 0.95), 11)
	k.ball(0.125, Vector3(0.23, 0.37, 0), fur, Vector3.ONE, 9)
	k.ball(0.06, Vector3(0.335, 0.34, 0), Color("d8ae88"), Vector3(1.1, 0.8, 1), 7)
	k.ball(0.022, Vector3(0.395, 0.355, 0), Palette.INK, Vector3.ONE, 5)
	for z: float in [0.09, -0.09]:
		k.ball(0.042, Vector3(0.2, 0.475, z), fur.darkened(0.12), Vector3(0.6, 1, 1), 7)
	_eyes(k, Vector3(0.325, 0.41, 0), 0.05, 0.016)
	k.cone(0.13, 0.13, 0.045, Vector3(0.13, 0.31, 0), MeshKit.TINT, 10, Vector3(0, 0, PI / 2 - 0.45))
	k.box(Vector3(0.03, 0.12, 0.06), Vector3(0.17, 0.2, 0.09), MeshKit.TINT, Vector3(0, 0, 0.2))
	k.ball(0.04, Vector3(-0.27, 0.28, 0), fur.darkened(0.12), Vector3.ONE, 6)


## Modeled sitting on the ground, with its wings spread flat. The shader folds them, or lifts it off and beats them.
static func _owl(k: MeshKit) -> void:
	var back := Color("cdb59a")
	var light := Color("f7e8cf")
	k.part(11).ball(0.095, Vector3(0, 0.145, 0), back, Vector3(0.95, 1.2, 1.0), 12)
	k.ball(0.082, Vector3(0.028, 0.14, 0), light, Vector3(0.95, 1.2, 0.95), 12)
	for spot: Vector2 in [Vector2(0.17, 0.0), Vector2(0.145, 0.03), Vector2(0.145, -0.03), Vector2(0.115, 0.0), Vector2(0.09, 0.03), Vector2(0.09, -0.03)]:  # a speckled chest
		k.ball(0.011, Vector3(0.028 + 0.078 * sqrt(maxf(0.1, 1.0 - pow((spot.x - 0.14) / 0.1, 2) - pow(spot.y / 0.08, 2))), spot.x, spot.y), back, Vector3(0.5, 0.8, 1.2), 5)
	for z: float in [0.036, -0.036]:
		for x: float in [0.0, 0.028]:
			k.ball(0.014, Vector3(0.035 + x, 0.014, z), Palette.GOLD, Vector3(1.3, 0.8, 0.8), 5)
	for z: float in [-0.03, 0.0, 0.03]:  # the tail, a fan
		k.box(Vector3(0.022, 0.12, 0.036), Vector3(-0.085, 0.055, z), back.darkened(0.15 if z == 0.0 else 0.28), Vector3(z * 5.0, 0, -0.45))
	k.part(12)
	k.ball(0.092, Vector3(0.012, 0.285, 0), back, Vector3(0.95, 0.9, 1.12), 12)
	for side: float in [1.0, -1.0]:
		k.ball(0.052, Vector3(0.062, 0.29, 0.04 * side), light, Vector3(0.6, 1.12, 1.0), 12)  # the face: two pale plates
		k.ball(0.034, Vector3(0.083, 0.295, 0.041 * side), Palette.GOLD, Vector3(0.5, 1, 1), 12)
		k.ball(0.02, Vector3(0.096, 0.295, 0.04 * side), Palette.INK, Vector3(0.5, 1, 1), 10)
		k.ball(0.006, Vector3(0.106, 0.304, 0.034 * side), Color.WHITE, Vector3.ONE, 5)
		k.box(Vector3(0.02, 0.016, 0.085), Vector3(0.077, 0.341, 0.052 * side), back.darkened(0.35), Vector3(-0.4 * side, 0, 0))  # brows that sweep outward
	k.cone(0.017, 0.0, 0.045, Vector3(0.107, 0.262, 0), Palette.EMBER, 5, Vector3(0, 0, PI + 0.35))
	k.cone(0.085, 0.09, 0.028, Vector3(0.008, 0.212, 0), MeshKit.TINT, 12)  # a scarf in its owner's color
	for side: float in [1.0, -1.0]:
		k.part(9 if side > 0 else 10, 0.2)
		_bird_wing(k, side, back, light)
	k.part(0)


## Broad and round, darker toward the edge, with loose feathers at the tip.
static func _bird_wing(k: MeshKit, side: float, back: Color, light: Color) -> void:
	var spots := 8
	var edge := func(s: float, across: float) -> Vector3:  # s: from shoulder to tip. across: from the front edge to the back
		var front := 0.07 + 0.025 * sin(PI * s) - 0.06 * s * s * s
		var rear := -0.1 - 0.035 * sin(PI * s) + 0.08 * s * s * s
		return Vector3(lerpf(front, rear, across), 0.2 + 0.018 * sin(PI * across), side * (0.06 + 0.3 * s))
	var bands: Array = [0.0, 0.34, 0.64, 1.0]
	for i in spots:
		for j in 3:
			var p: Vector3 = edge.call(i / float(spots), bands[j])
			var q: Vector3 = edge.call((i + 1.0) / spots, bands[j])
			var r: Vector3 = edge.call((i + 1.0) / spots, bands[j + 1])
			var t: Vector3 = edge.call(i / float(spots), bands[j + 1])
			var top: Color = [back, back.lightened(0.16), back.darkened(0.2 if i % 2 else 0.4)][j]
			_leaf(k, p, q, r, t, top, light.darkened(0.0 if j < 2 or i % 2 else 0.14), side)
	for i in 6:  # the long feathers at the end, spread like fingers
		var a := lerpf(0.35, -1.0, i / 5.0)
		var root: Vector3 = edge.call(1.0, i / 5.0) - Vector3(0, 0, 0.03 * side)
		var way := Vector3(sin(a), 0, cos(a) * side)
		var wide := Vector3(cos(a), 0, -sin(a) * side) * 0.017
		var long := 0.12 - absf(i - 2.0) * 0.012
		_leaf(k, root + wide, root + way * long + wide * 0.55, root + way * long - wide * 0.55, root - wide, back.darkened(0.16 if i % 2 else 0.32), light, side)


static func _leaf(k: MeshKit, p: Vector3, q: Vector3, r: Vector3, t: Vector3, top: Color, under: Color, side: float) -> void:
	if side < 0:
		k.quad(p, t, r, q, top)
		k.quad(p, q, r, t, under)
	else:
		k.quad(p, q, r, t, top)
		k.quad(p, t, r, q, under)


static func _bunny(k: MeshKit) -> void:
	var fur := Palette.PAPER
	k.part(1, 0.04).ball(0.032, Vector3(-0.02, 0.025, 0.035), fur, Vector3(1.6, 0.7, 0.8), 6)
	k.part(2, 0.04).ball(0.032, Vector3(-0.02, 0.025, -0.035), fur, Vector3(1.6, 0.7, 0.8), 6)
	k.part(0).ball(0.065, Vector3(-0.015, 0.085, 0), fur, Vector3(1.2, 1, 0.95), 8)
	k.ball(0.048, Vector3(0.065, 0.155, 0), fur, Vector3(1.05, 1, 0.95), 8)
	for z: float in [0.02, -0.02]:
		k.ball(0.018, Vector3(0.045, 0.25, z * 1.3), fur, Vector3(0.6, 3.3, 0.9), 6)
		k.ball(0.01, Vector3(0.056, 0.25, z * 1.3), Color("f0b4b4"), Vector3(0.5, 4.2, 0.9), 5)
	k.ball(0.009, Vector3(0.115, 0.155, 0), Color("f0a4a4"), Vector3.ONE, 5)
	_eyes(k, Vector3(0.102, 0.172, 0), 0.024, 0.009)
	k.ball(0.028, Vector3(-0.09, 0.09, 0), Color.WHITE, Vector3.ONE, 6)
	k.cone(0.045, 0.04, 0.02, Vector3(0.04, 0.12, 0), MeshKit.TINT, 8, Vector3(0, 0, -0.5))
	k.part(3, 0.11).ball(0.02, Vector3(0.07, 0.11, 0.058), fur, Vector3(1.5, 0.9, 0.9), 6)  # a paw, and a knife as long as it is
	k.cone(0.011, 0.011, 0.05, Vector3(0.1, 0.122, 0.062), Palette.WOOD_DARK, 6, Vector3(0, 0, -0.95))
	k.box(Vector3(0.012, 0.012, 0.045), Vector3(0.121, 0.137, 0.062), Palette.GOLD, Vector3(0, 0, 0.6))
	k.box(Vector3(0.1, 0.028, 0.009), Vector3(0.163, 0.167, 0.062), Palette.STEEL.lightened(0.3), Vector3(0, 0, 0.62))
	k.cone(0.02, 0.0, 0.04, Vector3(0.219, 0.207, 0.062), Palette.STEEL.lightened(0.3), 4, Vector3(0, 0, -0.95))
	k.part(0)


## Bright as a lantern, with your flag in her teeth.
static func _fairy_fox(k: MeshKit) -> void:
	var fur := Color("ffb066")
	_legs(k, 0.09, 0.045, 0.13, 0.017, Color("a0603a"))
	k.ball(0.085, Vector3(0, 0.19, 0), fur, Vector3(1.6, 0.85, 0.85), 9)
	k.ball(0.07, Vector3(0.17, 0.28, 0), fur, Vector3(1, 0.95, 1.05), 8)
	k.cone(0.045, 0.012, 0.1, Vector3(0.245, 0.262, 0), Palette.PAPER, 6, Vector3(0, 0, -PI / 2))
	k.ball(0.014, Vector3(0.295, 0.265, 0), Palette.INK, Vector3.ONE, 5)
	for z: float in [0.045, -0.045]:
		k.cone(0.032, 0.0, 0.1, Vector3(0.15, 0.375, z), fur, 4)
		k.cone(0.016, 0.0, 0.06, Vector3(0.162, 0.37, z), Color("a0603a"), 4)
	_eyes(k, Vector3(0.225, 0.3, 0), 0.032, 0.012)
	k.part(4, 0.2)
	for i in 4:
		k.ball([0.05, 0.07, 0.065, 0.045][i], Vector3(-0.15 - i * 0.065, 0.22 + i * 0.05, 0), [fur, fur, fur.lightened(0.2), Color("fff6c8")][i], Vector3.ONE, 7)
	k.part(0)
	for i in 6:
		var a := i * TAU / 6
		k.ball(0.014, Vector3(cos(a) * 0.24, 0.3 + sin(i * 2.0) * 0.12, sin(a) * 0.2), Color("fff6a8"), Vector3.ONE, 4)
	k.box(Vector3(0.012, 0.2, 0.012), Vector3(0.27, 0.23, 0.0), Palette.WOOD_DARK, Vector3(PI / 2, 0, 0))
	k.box(Vector3(0.01, 0.09, 0.12), Vector3(0.27, 0.19, 0.12), Palette.PLAYERS[0])


# ---------------------------------------------------------------- who lives in the fairy forest

const VINE := Color("c79ad0")
const THORN := Color("f08a9c")


static func _thornling(k: MeshKit) -> void:
	k.part(1, 0.08).box(Vector3(0.025, 0.08, 0.025), Vector3(0, 0.04, 0.035), VINE)
	k.part(2, 0.08).box(Vector3(0.025, 0.08, 0.025), Vector3(0, 0.04, -0.035), VINE)
	k.part(0).ball(0.085, Vector3(0, 0.15, 0), VINE, Vector3.ONE, 8)
	for i in 11:
		var a := i * 2.4
		var y := -0.7 + i * 0.16
		var out := Vector3(cos(a) * sqrt(maxf(0.0, 1 - y * y)), y, sin(a) * sqrt(maxf(0.0, 1 - y * y)))
		if out.x < 0.75:
			k.cone(0.02, 0.0, 0.075, Vector3(0, 0.15, 0) + out * 0.11, THORN, 4, Vector3(atan2(out.z, maxf(0.01, absf(out.y))) * signf(out.y + 0.01), 0, -asin(clampf(out.x, -1, 1))))
	for z: float in [0.032, -0.032]:
		k.ball(0.024, Vector3(0.072, 0.17, z), Palette.PAPER, Vector3.ONE, 6)
		k.ball(0.01, Vector3(0.094, 0.17, z), Palette.INK, Vector3.ONE, 4)


static func _puffcap(k: MeshKit) -> void:
	k.part(1, 0.06).ball(0.03, Vector3(0.01, 0.025, 0.045), Palette.SAND, Vector3(1.4, 0.8, 1), 6)
	k.part(2, 0.06).ball(0.03, Vector3(0.01, 0.025, -0.045), Palette.SAND, Vector3(1.4, 0.8, 1), 6)
	k.part(0).cone(0.085, 0.065, 0.2, Vector3(0, 0.13, 0), Palette.PAPER, 9)
	k.ball(0.17, Vector3(0, 0.24, 0), Color("e58fb8"), Vector3(1, 0.68, 1), 11)
	for i in 6:
		var a := i * TAU / 6
		k.ball(0.028, Vector3(cos(a) * 0.12, 0.3, sin(a) * 0.12), Palette.PAPER, Vector3(1, 0.5, 1), 6)
	k.ball(0.035, Vector3(0, 0.35, 0), Palette.PAPER, Vector3(1, 0.5, 1), 6)
	for z: float in [0.03, -0.03]:  # half asleep itself
		k.box(Vector3(0.01, 0.008, 0.032), Vector3(0.076, 0.15, z), Palette.INK)
	k.ball(0.014, Vector3(0.078, 0.11, 0), Palette.INK, Vector3(0.5, 1.2, 1), 5)


static func _wisp(k: MeshKit) -> void:
	k.part(0).ball(0.075, Vector3(0, 0.36, 0), Color("b6f4ff"), Vector3.ONE, 9)
	k.cone(0.07, 0.0, 0.17, Vector3(-0.015, 0.48, 0), Color("8fdcf4"), 8, Vector3(0, 0, 0.25))
	for i in 3:
		k.ball(0.03 - i * 0.007, Vector3(-0.03 - i * 0.03, 0.25 - i * 0.055, 0), Color("d8fbff"), Vector3.ONE, 5)
	_eyes(k, Vector3(0.068, 0.37, 0), 0.027, 0.014)
	k.box(Vector3(0.008, 0.008, 0.03), Vector3(0.073, 0.335, 0), Palette.INK)
	k.part(3, 0.36).cone(0.01, 0.01, 0.12, Vector3(0.08, 0.31, 0.08), Palette.WOOD, 4, Vector3(0, 0, PI / 2))
	k.box(Vector3(0.05, 0.065, 0.05), Vector3(0.14, 0.265, 0.08), Palette.GOLD.lightened(0.2))


static func _roller(k: MeshKit) -> void:
	k.part(1, 0.2).ball(0.2, Vector3(0, 0.2, 0), VINE, Vector3.ONE, 9)
	for i in 5:
		k.cone(0.205, 0.205, 0.025, Vector3(0, 0.2, 0), VINE.darkened(0.2) if i % 2 else VINE.lightened(0.15), 12, Vector3(i * 0.63, 0, i * 1.1))
	for i in 14:
		var a := i * 2.4
		var y := -0.9 + i * 0.138
		var out := Vector3(cos(a) * sqrt(maxf(0.0, 1 - y * y)), y, sin(a) * sqrt(maxf(0.0, 1 - y * y)))
		k.ball(0.03, Vector3(0, 0.2, 0) + out * 0.215, THORN, Vector3.ONE, 4)


static func _bramble(k: MeshKit) -> void:
	for i in 7:
		var a := i * TAU / 7
		var way := Vector3(cos(a), 0, sin(a))
		k.part(0).cone(0.045, 0.03, 0.3, way * 0.16 + Vector3(0, 0.13, 0), VINE, 6, Vector3(sin(a) * 0.7, 0, -cos(a) * 0.7))
		k.cone(0.03, 0.012, 0.24, way * 0.31 + Vector3(0, 0.2, 0), VINE.lightened(0.1), 5, Vector3(sin(a) * 2.0, 0, -cos(a) * 2.0))
		k.cone(0.02, 0.0, 0.08, way * 0.2 + Vector3(0, 0.27, 0), THORN, 4)
		k.cone(0.018, 0.0, 0.07, way * 0.3 + Vector3(0, 0.29, 0), THORN, 4, Vector3(0.3, 0, 0.2))
	k.ball(0.11, Vector3(0, 0.12, 0), VINE.darkened(0.15), Vector3.ONE, 8)
	k.part(3, 0.1).cone(0.05, 0.02, 0.4, Vector3(0.03, 0.3, 0), VINE, 6, Vector3(0, 0, -0.25))
	k.ball(0.06, Vector3(0.09, 0.5, 0), THORN, Vector3(1.2, 0.9, 1), 7)


static func _toad_baron(k: MeshKit) -> void:
	var skin := Color("a8d080")
	for z: float in [1.0, -1.0]:
		k.part(1 if z > 0 else 2, 0.2).ball(0.16, Vector3(-0.1, 0.14, 0.3 * z), skin.darkened(0.1), Vector3(1.4, 0.9, 0.8), 8)
		k.ball(0.09, Vector3(0.14, 0.05, 0.31 * z), skin.darkened(0.1), Vector3(1.7, 0.45, 1.1), 7)
	k.part(0).ball(0.38, Vector3(0, 0.42, 0), skin, Vector3(1, 0.9, 1.08), 13)
	k.ball(0.32, Vector3(0.12, 0.35, 0), Color("e8eab0"), Vector3(0.9, 0.9, 0.98), 12)
	k.ball(0.27, Vector3(0.12, 0.76, 0), skin, Vector3(1.05, 0.72, 1.3), 11)
	k.box(Vector3(0.03, 0.022, 0.46), Vector3(0.395, 0.71, 0), Palette.INK)
	for z: float in [0.19, -0.19]:
		k.ball(0.095, Vector3(0.17, 0.95, z), skin, Vector3.ONE, 8)
		k.ball(0.065, Vector3(0.235, 0.97, z), Palette.GOLD, Vector3.ONE, 8)
		k.ball(0.03, Vector3(0.29, 0.97, z), Palette.INK, Vector3(0.6, 1.3, 1), 6)
	k.cone(0.2, 0.2, 0.025, Vector3(0.05, 1.02, 0), Color("5a4a86"), 12)
	k.cone(0.13, 0.13, 0.26, Vector3(0.04, 1.15, 0), Color("5a4a86"), 11)
	k.cone(0.134, 0.134, 0.045, Vector3(0.04, 1.05, 0), Palette.GOLD, 11)
	k.box(Vector3(0.05, 0.09, 0.2), Vector3(0.42, 0.55, 0), Palette.PLAYERS[0], Vector3(0.0, 0, 0.2))
	k.part(3, 0.5).cone(0.025, 0.025, 0.62, Vector3(0.36, 0.31, 0.4), Palette.WOOD_DARK, 6)
	k.ball(0.055, Vector3(0.36, 0.64, 0.4), Palette.GOLD, Vector3.ONE, 7)


static func _trickster(k: MeshKit) -> void:
	k.from(Vector3.ZERO)
	for z: float in [1.0, -1.0]:
		k.part(1 if z > 0 else 2, 0.3).cone(0.04, 0.05, 0.3, Vector3(0, 0.15, 0.07 * z), Color("8fd0b0") if z > 0 else Color("e8a0c8"), 7)
		k.cone(0.045, 0.0, 0.16, Vector3(0.08, 0.04, 0.07 * z), Palette.GOLD, 6, Vector3(0, 0, -PI / 2 + 0.35))
	k.part(0).cone(0.17, 0.09, 0.36, Vector3(0, 0.46, 0), Color("8fd0b0"), 9)
	k.cone(0.175, 0.13, 0.17, Vector3(0, 0.37, 0), Color("e8a0c8"), 9)
	k.ball(0.115, Vector3(0.02, 0.73, 0), Palette.PAPER, Vector3.ONE, 9)
	k.ball(0.03, Vector3(0.135, 0.72, 0), Color("e8a0c8"), Vector3.ONE, 6)
	_eyes(k, Vector3(0.118, 0.765, 0), 0.04, 0.017)
	k.box(Vector3(0.012, 0.014, 0.1), Vector3(0.12, 0.675, 0), Palette.INK)
	for z: float in [1.0, -1.0]:
		k.cone(0.07, 0.0, 0.32, Vector3(-0.01, 0.92, 0.13 * z), Color("8fd0b0") if z > 0 else Color("e8a0c8"), 7, Vector3(0.95 * z, 0, 0.1))
		k.ball(0.032, Vector3(-0.02, 1.01, 0.26 * z), Palette.GOLD, Vector3.ONE, 6)
	k.part(4, 0.6).cone(0.035, 0.04, 0.26, Vector3(0.02, 0.48, -0.17), Color("e8a0c8"), 7)
	k.part(3, 0.6).cone(0.035, 0.04, 0.26, Vector3(0.02, 0.48, 0.17), Color("8fd0b0"), 7)
	k.cone(0.02, 0.02, 0.42, Vector3(0.18, 0.36, 0.18), Palette.WOOD, 5, Vector3(0, 0, -PI / 2))
	k.ball(0.07, Vector3(0.4, 0.36, 0.18), Palette.GOLD, Vector3.ONE, 6)


static func _bramble_king(k: MeshKit) -> void:
	var s := 2.0
	for z: float in [1.0, -1.0]:
		k.part(1 if z > 0 else 2, 0.24 * s).cone(0.09 * s, 0.06 * s, 0.24 * s, Vector3(0, 0.12, 0.1 * z) * s, VINE.darkened(0.15), 7)
	k.part(0).ball(0.22 * s, Vector3(0, 0.42, 0) * s, VINE, Vector3(0.95, 1.15, 1.1), 10)
	for i in 4:
		k.cone(0.225 * s, 0.225 * s, 0.03 * s, Vector3(0, 0.33 + i * 0.07, 0) * s, VINE.lightened(0.14) if i % 2 else VINE.darkened(0.2), 11, Vector3(0.2 - i * 0.13, 0, 0.15 * (i % 3 - 1)))
	k.ball(0.13 * s, Vector3(0.05, 0.73, 0) * s, Color("8a6aa0"), Vector3.ONE, 9)
	for z: float in [0.05, -0.05]:
		k.ball(0.03 * s, Vector3(0.155, 0.75, z) * s, Palette.GOLD, Vector3(0.6, 0.8, 1.1), 6)
	k.box(Vector3(0.02, 0.02, 0.1) * s, Vector3(0.165, 0.68, 0) * s, THORN)
	for i in 8:
		var a := i * TAU / 8
		k.cone(0.03 * s, 0.0, (0.2 if i % 2 else 0.13) * s, Vector3(0.03 + cos(a) * 0.1, 0.89, sin(a) * 0.1) * s, THORN, 5, Vector3(sin(a) * 0.35, 0, -cos(a) * 0.35))
	for z: float in [1.0, -1.0]:
		k.part(3 if z > 0 else 4, 0.55 * s).cone(0.04 * s, 0.065 * s, 0.38 * s, Vector3(0.06, 0.38, 0.27 * z) * s, VINE, 7, Vector3(-0.15 * z, 0, 0))
		for i in 4:
			k.cone(0.02 * s, 0.0, 0.1 * s, Vector3(0.1, 0.16 + i * 0.07, 0.3 * z) * s, THORN, 4, Vector3(0, 0, -1.2))


static func _great_tree(k: MeshKit) -> void:
	var bark := Color("a9808c")
	k.cone(0.4, 0.2, 1.1, Vector3(0, 0.5, 0), bark, 11)
	for i in 6:
		var a := i * TAU / 6 + 0.3
		k.cone(0.13, 0.03, 0.55, Vector3(cos(a) * 0.36, 0.07, sin(a) * 0.36), bark.darkened(0.12), 6, Vector3(0, -a, -PI / 2 + 0.35))
	for i in 5:
		var a := i * TAU / 5
		k.cone(0.09, 0.04, 0.5, Vector3(cos(a) * 0.2, 1.15, sin(a) * 0.2), bark, 6, Vector3(sin(a) * 0.7, 0, -cos(a) * 0.7))
	for i in 9:
		var a := i * 2.4
		var out := 0.2 + (i % 3) * 0.2
		k.ball(0.4 - (i % 3) * 0.05, Vector3(cos(a) * out, 1.55 + sin(i * 1.7) * 0.2, sin(a) * out), [Color("e8a8d0"), Color("d488c8"), Color("f4c4dc")][i % 3], Vector3(1, 0.8, 1), 9)
	k.cone(0.11, 0.11, 0.05, Vector3(0.3, 0.42, 0), Palette.WOOD_DARK, 10, Vector3(0, 0, PI / 2 - 0.18))
	for i in 7:
		var a := i * TAU / 7
		var at := Vector3(cos(a) * 0.55, 1.12 + sin(i * 2.6) * 0.1, sin(a) * 0.55)
		k.cone(0.006, 0.006, 0.2, at + Vector3(0, 0.13, 0), Palette.WOOD_DARK, 4)
		k.ball(0.05, at, Palette.GOLD.lightened(0.3), Vector3(1, 1.3, 1), 6)


static func _fox_den(k: MeshKit) -> void:
	k.ball(0.48, Vector3(0, 0.02, 0), Palette.LEAF_LIGHT, Vector3(1, 0.85, 1), 13)
	k.cone(0.23, 0.23, 0.14, Vector3(0.38, 0.17, 0), Palette.WOOD, 12, Vector3(0, 0, PI / 2 - 0.2))
	k.cone(0.17, 0.17, 0.16, Vector3(0.385, 0.17, 0), Palette.INK, 12, Vector3(0, 0, PI / 2 - 0.2))
	k.from(Vector3(0.0, 0.4, 0.04))
	_mushroom(k, 0.7, Palette.PLAYERS[4])
	k.from(Vector3(0.36, 0.0, -0.3))
	_glow_flower(k)
	k.from(Vector3(0.62, 0.0, 0.18))  # asleep in front, curled up
	k.ball(0.12, Vector3(0, 0.07, 0), Color("ffb066"), Vector3(1.15, 0.6, 1), 9)
	k.ball(0.06, Vector3(0.09, 0.1, 0.06), Color("ffb066"), Vector3.ONE, 7)
	k.ball(0.05, Vector3(0.02, 0.09, 0.12), Color("fff6c8"), Vector3(1.6, 0.8, 0.8), 6)
	for z: float in [0.03, 0.09]:
		k.cone(0.022, 0.0, 0.06, Vector3(0.08, 0.17, z), Color("ffb066"), 4)
	k.from(Vector3.ZERO)


static func _burrow(k: MeshKit) -> void:
	k.ball(0.27, Vector3(0, 0, 0), DIRT, Vector3(1, 0.3, 1), 11)
	k.cone(0.16, 0.14, 0.02, Vector3(0.02, 0.08, 0), Palette.INK, 11, Vector3(0, 0, -0.12))
	for i in 5:
		var a := i * TAU / 5
		k.ball(0.045, Vector3(cos(a) * 0.27, 0.02, sin(a) * 0.27), DIRT.lightened(0.15), Vector3.ONE, 5)


static func _magic_door(k: MeshKit) -> void:
	for z: float in [0.27, -0.27]:
		k.cone(0.06, 0.045, 0.72, Vector3(0, 0.36, z), Color("a9808c"), 7)
		k.ball(0.07, Vector3(0, 0.74, z), Color("e8a8d0"), Vector3.ONE, 7)
	k.cone(0.3, 0.3, 0.08, Vector3(0, 0.66, 0), Color("a9808c"), 14, Vector3(0, 0, PI / 2))
	k.box(Vector3(0.03, 0.6, 0.46), Vector3(0, 0.32, 0), Color("8ff0e8"))
	k.cone(0.23, 0.23, 0.035, Vector3(0, 0.63, 0), Color("8ff0e8"), 14, Vector3(0, 0, PI / 2))
	for i in 5:
		k.ball(0.025, Vector3(0.03 * (1 if i % 2 else -1), 0.2 + i * 0.12, 0.14 * sin(i * 2.2)), Color.WHITE, Vector3.ONE, 5)


static func _mushroom(k: MeshKit, s: float, cap: Color) -> void:
	k.cone(0.06 * s, 0.045 * s, 0.24 * s, Vector3(0, 0.12, 0) * s, Palette.PAPER, 8)
	k.ball(0.15 * s, Vector3(0, 0.24, 0) * s, cap, Vector3(1, 0.62, 1), 11)
	for i in 5:
		var a := i * TAU / 5
		k.ball(0.026 * s, Vector3(cos(a) * 0.105, 0.295, sin(a) * 0.105) * s, Palette.PAPER, Vector3(1, 0.6, 1), 6)
	k.from(Vector3(0.13 * s, 0, 0.07 * s))
	k.cone(0.03 * s, 0.024 * s, 0.12 * s, Vector3(0, 0.06, 0) * s, Palette.PAPER, 6)
	k.ball(0.075 * s, Vector3(0, 0.13, 0) * s, cap.lightened(0.2), Vector3(1, 0.62, 1), 8)
	k.from(Vector3.ZERO)


static func _fairy_tree(k: MeshKit) -> void:
	var bark := Color("8a6a86")
	k.cone(0.075, 0.045, 0.34, Vector3(0, 0.16, 0), bark, 7, Vector3(0, 0, 0.18))
	k.cone(0.05, 0.03, 0.3, Vector3(-0.02, 0.42, 0), bark, 6, Vector3(0, 0, -0.32))
	for i in 5:
		var a := i * 2.4
		k.ball(0.17 - (i % 2) * 0.03, Vector3(cos(a) * 0.13, 0.62 + (i % 3) * 0.08, sin(a) * 0.13), [Color("9a7ac8"), Color("b490dc"), Color("7f9fd8")][i % 3], Vector3(1, 0.85, 1), 8)
	k.cone(0.005, 0.005, 0.12, Vector3(0.2, 0.52, 0.05), bark, 4)
	k.ball(0.036, Vector3(0.2, 0.45, 0.05), Palette.GOLD.lightened(0.3), Vector3(1, 1.3, 1), 6)


static func _glow_flower(k: MeshKit) -> void:
	for i in 3:
		var a := i * TAU / 3
		var at := Vector3(cos(a) * 0.08, 0, sin(a) * 0.08)
		k.cone(0.01, 0.008, 0.16 + i * 0.03, at + Vector3(0, 0.08, 0), Palette.LEAF, 4)
		k.ball(0.036, at + Vector3(0, 0.17 + i * 0.03, 0), [Color("a8f8f0"), Color("fff0a8"), Color("f8b8e8")][i], Vector3(1, 0.8, 1), 6)


# ---------------------------------------------------------------- the hungry valley

static func _field(k: MeshKit, level: int) -> void:
	k.box(Vector3(0.94, 0.035, 0.94), Vector3(0, 0.015, 0), DIRT.lightened(0.08))
	for i in 5:
		k.box(Vector3(0.9, 0.03, 0.07), Vector3(0, 0.04, -0.36 + i * 0.18), DIRT.lightened(0.2))
	for side: float in [1.0, -1.0]:
		for i in 4:
			k.box(Vector3(0.03, 0.15, 0.03), Vector3(-0.45 + i * 0.3, 0.08, 0.46 * side), Palette.WOOD)
		k.box(Vector3(0.92, 0.025, 0.02), Vector3(0, 0.12, 0.46 * side), Palette.WOOD)
	k.box(Vector3(0.34, 0.28, 0.34), Vector3(-0.27, 0.16, -0.25), Color("c25a44"))  # the barn
	k.roof(Vector3(0.4, 0.2, 0.4), Vector3(-0.27, 0.4, -0.25), Palette.WOOD_DARK.lightened(0.15))
	k.box(Vector3(0.16, 0.19, 0.02), Vector3(-0.27, 0.11, -0.075), Palette.PAPER)
	k.box(Vector3(0.02, 0.21, 0.025), Vector3(-0.27, 0.11, -0.072), Color("c25a44"), Vector3(0, 0, 0.7))
	if level > 2:
		k.ball(0.1, Vector3(-0.32, 0.09, 0.12), Palette.THATCH, Vector3(1.2, 0.9, 1), 8)


## One of five things growing in a field. Each is carried off whole.
static func _crop(k: MeshKit, level: int, n: int) -> void:
	k.part(0)
	match level:
		1:
			for i in 3:
				k.cone(0.012, 0.004, 0.08, Vector3((i - 1) * 0.045, 0.04, 0), Palette.LEAF_LIGHT, 4, Vector3(0, 0, (1 - i) * 0.4))
		2:
			for i in 4:
				k.cone(0.02, 0.004, 0.2, Vector3((i % 2 - 0.5) * 0.08, 0.1, (i / 2 - 0.5) * 0.08), Palette.LEAF_LIGHT, 4, Vector3(0.1 * (i - 1.5), 0, 0.12))
		_:
			var big := 1.0 if level == 3 else 1.45
			if n % 2:
				k.ball(0.075 * big, Vector3(0, 0.06 * big, 0), Color("f08a3c"), Vector3(1.15, 0.85, 1.15), 9)
				for i in 5:
					var a := i * TAU / 5
					k.ball(0.04 * big, Vector3(cos(a) * 0.05, 0.06, sin(a) * 0.05) * big, Color("ffa050"), Vector3(1, 1.3, 1), 6)
				k.cone(0.012, 0.009, 0.05 * big, Vector3(0, 0.135 * big, 0), Palette.LEAF, 5)
			else:
				k.cone(0.016, 0.01, 0.3 * big, Vector3(0, 0.15 * big, 0), Palette.LEAF_LIGHT, 5)
				for side: float in [1.0, -1.0]:
					k.ball(0.028 * big, Vector3(0.035 * side, 0.2, 0) * big, Palette.GOLD, Vector3(0.9, 2.1, 0.9), 7)
					k.box(Vector3(0.15, 0.01, 0.03) * big, Vector3(0.06 * side, 0.12, 0) * big, Palette.LEAF_LIGHT, Vector3(0, 0, 0.8 * side))


static func _crow(k: MeshKit) -> void:
	var coat := Color("5a5478")
	k.part(0).ball(0.07, Vector3(-0.01, 0, 0), coat, Vector3(1.9, 0.85, 0.9), 10)
	k.ball(0.052, Vector3(0.13, 0.035, 0), coat, Vector3(1.1, 1, 1), 9)
	k.cone(0.022, 0.0, 0.1, Vector3(0.22, 0.025, 0), Palette.GOLD, 5, Vector3(0, 0, -PI / 2 - 0.12))
	for z: float in [0.034, -0.034]:
		k.ball(0.014, Vector3(0.16, 0.055, z), Palette.PAPER, Vector3.ONE, 6)
		k.ball(0.007, Vector3(0.171, 0.057, z * 1.12), Palette.INK, Vector3.ONE, 5)
	for i in 5:  # a wedge of tail feathers
		var a := (i - 2) * 0.2
		k.box(Vector3(0.15 - absf(i - 2.0) * 0.018, 0.008, 0.03), Vector3(-0.17, 0.005 + 0.002 * (i % 2), sin(a) * 0.09), coat.darkened(0.2 if i % 2 else 0.35), Vector3(0, a, 0))
	for side: float in [1.0, -1.0]:
		k.part(14 if side > 0 else 15, 0.02).from(Vector3(0.02, -0.18, -0.03 * side))
		_bird_wing(k, side, coat.lightened(0.06), coat.darkened(0.25))
	k.part(0).from(Vector3.ZERO)


static func _raccoon(k: MeshKit, boss: bool) -> void:
	var s := 2.7 if boss else 1.0
	var fur := Color("b4aebc")
	for z: float in [1.0, -1.0]:
		k.part(1 if z > 0 else 2, 0.09 * s).box(Vector3(0.045, 0.09, 0.04) * s, Vector3(0, 0.045, 0.04 * z) * s, Color("6a6478"))
	k.part(0).ball(0.095 * s, Vector3(0, 0.17, 0) * s, fur, Vector3(0.95, 1.1, 1), 9)
	k.ball(0.075 * s, Vector3(0.03, 0.31, 0) * s, fur, Vector3(1, 0.9, 1.15), 9)
	k.box(Vector3(0.03, 0.035, 0.14) * s, Vector3(0.09, 0.325, 0) * s, Color("4a4458"))  # the mask
	k.cone(0.03 * s, 0.012 * s, 0.06 * s, Vector3(0.115, 0.29, 0) * s, Palette.PAPER, 6, Vector3(0, 0, -PI / 2))
	k.ball(0.012 * s, Vector3(0.148, 0.295, 0) * s, Palette.INK, Vector3.ONE, 5)
	for z: float in [0.035, -0.035]:
		k.ball(0.013 * s, Vector3(0.108, 0.33, z) * s, Palette.PAPER, Vector3.ONE, 5)
		k.ball(0.026 * s, Vector3(0.02, 0.385, z * 1.7) * s, fur, Vector3(0.6, 1, 1), 6)
	k.part(4, 0.15 * s)
	for i in 4:
		k.ball((0.045 - i * 0.004) * s, Vector3(-0.11 - i * 0.045, 0.15 + i * 0.03, 0) * s, Color("5a546a") if i % 2 else fur, Vector3.ONE, 7)
	k.part(3, 0.22 * s).box(Vector3(0.035, 0.1, 0.035) * s, Vector3(0.03, 0.19, 0.095) * s, fur)
	k.part(0).ball(0.075 * s, Vector3(-0.08, 0.25, 0.06) * s, Palette.THATCH, Vector3(0.9, 1.15, 1), 8)  # the sack
	if boss:
		k.cone(0.1 * s, 0.1 * s, 0.012 * s, Vector3(0.02, 0.39, 0) * s, Color("7a4a86"), 11)
		k.cone(0.065 * s, 0.06 * s, 0.07 * s, Vector3(0.02, 0.43, 0) * s, Color("7a4a86"), 9)
		k.cone(0.067 * s, 0.066 * s, 0.018 * s, Vector3(0.02, 0.405, 0) * s, Palette.GOLD, 9)
		k.ball(0.03 * s, Vector3(0.08, 0.16, 0) * s, Palette.GOLD, Vector3(0.4, 1, 1), 8)


static func _goat(k: MeshKit) -> void:
	_legs(k, 0.11, 0.055, 0.13, 0.02, Palette.PAPER.darkened(0.15))
	k.ball(0.115, Vector3(0, 0.2, 0), Palette.PAPER, Vector3(1.5, 0.9, 0.85), 9)
	k.ball(0.065, Vector3(0.2, 0.32, 0), Palette.PAPER, Vector3(1.25, 0.95, 0.85), 8)
	k.cone(0.0, 0.025, 0.09, Vector3(0.235, 0.235, 0), Palette.STONE, 5)
	for z: float in [0.035, -0.035]:
		k.cone(0.02, 0.012, 0.09, Vector3(0.17, 0.4, z), Palette.WOOD, 5, Vector3(0, 0, 0.5))
		k.cone(0.012, 0.0, 0.07, Vector3(0.125, 0.455, z * 1.3), Palette.WOOD, 5, Vector3(0, 0, 1.2))
		k.ball(0.022, Vector3(0.155, 0.32, z * 2.0), Palette.PAPER.darkened(0.15), Vector3(0.5, 0.5, 1.5), 5)
	_eyes(k, Vector3(0.245, 0.345, 0), 0.036, 0.012)
	k.ball(0.03, Vector3(-0.18, 0.25, 0), Palette.PAPER, Vector3(1, 1.3, 0.7), 5)


static func _hog(k: MeshKit) -> void:
	var skin := Color("e8a4a0")
	_legs(k, 0.17, 0.12, 0.13, 0.045, skin.darkened(0.15))
	k.ball(0.25, Vector3(0, 0.29, 0), skin, Vector3(1.35, 0.9, 0.95), 11)
	k.ball(0.15, Vector3(0.31, 0.33, 0), skin, Vector3.ONE, 9)
	k.cone(0.075, 0.07, 0.09, Vector3(0.45, 0.3, 0), skin.darkened(0.12), 9, Vector3(0, 0, -PI / 2))
	for z: float in [0.03, -0.03]:
		k.ball(0.014, Vector3(0.5, 0.31, z), Palette.INK, Vector3.ONE, 4)
		k.cone(0.02, 0.0, 0.08, Vector3(0.43, 0.27, z * 2.6), Palette.CHALK, 5)
		k.cone(0.055, 0.0, 0.1, Vector3(0.27, 0.48, z * 3.2), skin.darkened(0.12), 5, Vector3(z * 8, 0, -0.5))
	_eyes(k, Vector3(0.42, 0.4, 0), 0.06, 0.018)
	for i in 5:
		k.cone(0.03, 0.0, 0.08, Vector3(0.18 - i * 0.09, 0.52, 0), Color("8a5a5a"), 4)


static func _gobbler(k: MeshKit) -> void:
	for z: float in [1.0, -1.0]:
		k.part(1 if z > 0 else 2, 0.4).cone(0.04, 0.05, 0.4, Vector3(0, 0.2, 0.15 * z), Palette.EMBER, 6)
		for t: float in [-0.5, 0.0, 0.5]:
			k.cone(0.028, 0.01, 0.2, Vector3(0.09, 0.02, 0.15 * z + t * 0.12), Palette.EMBER, 5, Vector3(0, t, -PI / 2))
	k.part(0)
	for i in 9:  # the great fan of a tail
		var a := -1.25 + i * 0.3125
		k.ball(0.3, Vector3(-0.42, 0.9 + cos(a) * 0.55, sin(a) * 0.72), [Color("d0683c"), Color("e8a04c"), Color("b8503c")][i % 3], Vector3(0.18, 1.15, 0.52), 8)
		k.ball(0.09, Vector3(-0.36, 0.9 + cos(a) * 0.76, sin(a) * 0.95), Palette.PAPER, Vector3(0.4, 1, 1), 6)
	k.ball(0.45, Vector3(0, 0.78, 0), Color("b07a5a"), Vector3(1.1, 1, 0.95), 13)
	k.ball(0.36, Vector3(0.16, 0.74, 0), Color("d8a070"), Vector3(0.95, 1, 0.9), 11)
	k.cone(0.14, 0.09, 0.55, Vector3(0.36, 1.2, 0), Color("88a8d8"), 9, Vector3(0, 0, -0.25))
	k.ball(0.15, Vector3(0.44, 1.5, 0), Color("88a8d8"), Vector3.ONE, 9)
	k.cone(0.07, 0.0, 0.2, Vector3(0.63, 1.48, 0), Palette.GOLD, 6, Vector3(0, 0, -PI / 2 - 0.15))
	k.ball(0.055, Vector3(0.6, 1.36, 0.02), Color("f06a5a"), Vector3(0.8, 2.3, 0.8), 7)  # the wobbly bit
	k.ball(0.08, Vector3(0.52, 1.25, 0), Color("f06a5a"), Vector3(0.7, 1.4, 0.9), 7)
	for z: float in [0.07, -0.07]:
		k.ball(0.045, Vector3(0.545, 1.56, z), Palette.PAPER, Vector3.ONE, 7)
		k.ball(0.02, Vector3(0.58, 1.56, z), Palette.INK, Vector3.ONE, 5)
	for z: float in [1.0, -1.0]:
		k.part(3 if z > 0 else 4, 0.95).ball(0.27, Vector3(-0.04, 0.8, 0.41 * z), Color("8a5a44"), Vector3(1.25, 0.8, 0.32), 9)


static func _haystack(k: MeshKit) -> void:
	k.ball(0.22, Vector3(0, 0.12, 0), Palette.THATCH.lightened(0.12), Vector3(1, 1, 1), 9)
	k.cone(0.225, 0.04, 0.28, Vector3(0, 0.24, 0), Palette.THATCH, 9)
	k.cone(0.01, 0.01, 0.5, Vector3(0.12, 0.28, 0.05), Palette.WOOD_DARK, 4, Vector3(0, 0, 0.35))


static func _farm_fence(k: MeshKit) -> void:
	for z: float in [-0.3, 0.0, 0.3]:
		k.box(Vector3(0.045, 0.26, 0.045), Vector3(0, 0.13, z), Palette.WOOD)
	for y: float in [0.1, 0.2]:
		k.box(Vector3(0.025, 0.035, 0.72), Vector3(0, y, 0), Palette.WOOD.lightened(0.12))


# ---------------------------------------------------------------- the old keep, and what comes of yours

## Everything the castle has, on a bigger base, with a round tower at every corner and teeth on all of it.
static func _crenellated(stone: MeshKit, cloth: MeshKit, light: MeshKit) -> void:
	stone.box(Vector3(1.08, 0.3, 1.08), Vector3(0, 0.15, 0), Palette.STONE_DARK)
	stone.box(Vector3(1.03, 0.26, 1.03), Vector3(0, 0.43, 0), Palette.STONE)
	_teeth(stone, Vector2(0.5, 0.5), 0.6, 11)
	for k: MeshKit in [stone, cloth, light]:
		k.from(Vector3(0, 0.3, 0))
	_castle(stone, cloth, light)
	for k: MeshKit in [stone, cloth, light]:
		k.from(Vector3.ZERO)
	for x: float in [-0.43, 0.43]:
		for z: float in [-0.43, 0.43]:
			_turret(stone, cloth, light, Vector3(x, 0, z), 0.105, 1.35, 0.3)
	_gate(stone, Vector3(0, 0.0, 0.54), 0.26, 0.42)
	for x: float in [-0.27, 0.27]:
		_banner(stone, cloth, Vector3(x, 0.54, 0.525), 0.13, 0.34)


static func _old_hall(k: MeshKit) -> void:
	k.box(Vector3(0.92, 0.12, 0.92), Vector3(0, 0.06, 0), Palette.STONE_DARK)
	k.box(Vector3(0.74, 0.8, 0.7), Vector3(0, 0.48, 0), Palette.STONE)
	for i in 6:  # half its teeth are missing
		if i != 2 and i != 3:
			for side: float in [1.0, -1.0]:
				k.box(Vector3(0.09, 0.12, 0.07), Vector3(-0.33 + i * 0.132, 0.93, 0.32 * side), Palette.CHALK)
	k.box(Vector3(0.4, 0.3, 0.36), Vector3(-0.06, 1.02, -0.04), Palette.PAPER)
	k.roof(Vector3(0.44, 0.26, 0.5), Vector3(-0.06, 1.3, -0.04), Palette.THATCH.darkened(0.15), Vector3(0, PI / 2, 0.06))
	k.box(Vector3(0.2, 0.05, 0.16), Vector3(0.08, 1.3, 0.1), Palette.WOOD_DARK, Vector3(0.3, 0.4, 0.5))  # a hole, badly patched
	_gate(k, Vector3(0, 0.1, 0.35), 0.24, 0.42)
	for x: float in [-0.24, 0.24]:
		k.box(Vector3(0.09, 0.14, 0.02), Vector3(x, 0.62, 0.355), Palette.GOLD)
	for i in 7:
		k.ball(0.07, Vector3(-0.37, 0.2 + i * 0.09, -0.25 + (i % 3) * 0.08), Palette.LEAF if i % 2 else Palette.LEAF_LIGHT, Vector3(0.5, 1, 1), 6)
	for x: float in [0.44, 0.44]:
		k.cone(0.018, 0.018, 1.0, Vector3(x, 0.5, -0.3), Palette.WOOD, 5)
	k.cone(0.018, 0.018, 1.0, Vector3(0.44, 0.5, 0.3), Palette.WOOD, 5)
	for y: float in [0.45, 0.85]:
		k.box(Vector3(0.16, 0.025, 0.7), Vector3(0.43, y, 0), Palette.WOOD.lightened(0.15))


static func _keep_ruin(k: MeshKit) -> void:
	k.box(Vector3(0.5, 0.1, 0.34), Vector3(0, 0.05, 0), Palette.STONE_DARK)
	for b: Array in [[-0.17, 0.17, 0.05, 0.3], [0.05, 0.13, -0.06, -0.5], [0.24, 0.07, 0.14, 0.9], [-0.28, 0.06, -0.17, 0.2], [0.14, 0.07, -0.24, 1.2]]:
		k.box(Vector3(0.18, 0.13, 0.14), Vector3(b[0], b[1], b[2]), Palette.STONE if b[1] > 0.1 else Palette.CHALK.darkened(0.12), Vector3(0.1, b[3], 0.12))
	k.ball(0.07, Vector3(-0.1, 0.12, 0.16), Palette.LEAF_LIGHT, Vector3(1.3, 0.7, 1), 6)


static func _ladder_man(k: MeshKit) -> void:
	_raider(k)
	k.part(0)
	for z: float in [0.05, -0.05]:
		k.box(Vector3(0.022, 0.62, 0.022), Vector3(-0.14, 0.36, z), Palette.WOOD.lightened(0.15), Vector3(0, 0, 0.18))
	for i in 5:
		k.box(Vector3(0.018, 0.02, 0.11), Vector3(-0.09 - i * 0.022, 0.13 + i * 0.12, 0), Palette.WOOD.lightened(0.15))


static func _hammerer(k: MeshKit) -> void:
	_brute(k, 0.72)
	k.part(3, 0.37).box(Vector3(0.18, 0.17, 0.17), Vector3(0.36, 0.25, 0.195), Palette.STEEL)


static func _siege_tower(k: MeshKit) -> void:
	k.part(0).box(Vector3(0.62, 0.12, 0.56), Vector3(0, 0.16, 0), Palette.WOOD_DARK)
	for x: float in [-0.21, 0.21]:
		for z: float in [-0.28, 0.28]:
			k.cone(0.11, 0.11, 0.06, Vector3(x, 0.11, z), Palette.WOOD, 10, Vector3(PI / 2, 0, 0))
			k.cone(0.04, 0.04, 0.07, Vector3(x, 0.11, z), Palette.STEEL, 7, Vector3(PI / 2, 0, 0))
	for i in 3:
		var wide := 0.5 - i * 0.05
		k.box(Vector3(wide, 0.34, wide), Vector3(-0.02, 0.4 + i * 0.35, 0), Palette.WOOD if i % 2 else Palette.WOOD.lightened(0.12))
		k.box(Vector3(wide + 0.06, 0.04, wide + 0.06), Vector3(-0.02, 0.58 + i * 0.35, 0), Palette.WOOD_DARK)
	k.box(Vector3(0.03, 0.34, 0.3), Vector3(0.21, 1.1, 0), Palette.WOOD_DARK, Vector3(0, 0, -0.2))
	for z: float in [-0.12, 0.05]:
		k.ball(0.07, Vector3(0.02, 1.36, z), Palette.FOE.lightened(0.2), Vector3.ONE, 7)
		k.box(Vector3(0.012, 0.02, 0.05), Vector3(0.085, 1.37, z), Palette.FOE_GLOW)
	k.box(Vector3(0.02, 0.24, 0.24), Vector3(0.235, 0.62, 0), Palette.PLAYERS[0].darkened(0.15))


static func _wall_breaker(k: MeshKit) -> void:
	_brute(k, 1.6)
	k.part(3, 0.83).box(Vector3(0.44, 0.4, 0.4), Vector3(0.82, 0.55, 0.43), Palette.STONE_DARK)
	k.box(Vector3(0.47, 0.07, 0.43), Vector3(0.82, 0.55, 0.43), Palette.STEEL)


static func _warlord(k: MeshKit) -> void:
	_brute(k, 1.95)
	k.part(0).box(Vector3(0.06, 0.95, 0.06), Vector3(-0.42, 1.35, 0), Palette.WOOD_DARK)
	k.box(Vector3(0.03, 0.5, 0.62), Vector3(-0.42, 1.6, 0.3), Palette.PLAYERS[0])
	k.ball(0.08, Vector3(-0.42, 1.86, 0), Palette.GOLD, Vector3.ONE, 7)
	for z: float in [0.5, -0.5]:
		k.ball(0.22, Vector3(0, 1.08, z), Palette.STEEL, Vector3(1, 0.8, 1), 8)
		k.cone(0.06, 0.0, 0.22, Vector3(0, 1.3, z * 1.1), Palette.STEEL, 5)


## Round, proud, white-bearded, with a tower for a hat and a mallet.
static func _crenellator(k: MeshKit) -> void:
	k.part(1, 0.1).box(Vector3(0.06, 0.1, 0.055), Vector3(0, 0.05, 0.045), Palette.WOOD_DARK)
	k.part(2, 0.1).box(Vector3(0.06, 0.1, 0.055), Vector3(0, 0.05, -0.045), Palette.WOOD_DARK)
	k.part(0).ball(0.115, Vector3(0, 0.19, 0), Color("6a8ac8"), Vector3(1, 1, 1.05), 9)
	k.box(Vector3(0.03, 0.15, 0.13), Vector3(0.1, 0.17, 0), Palette.WOOD.lightened(0.2))
	k.ball(0.07, Vector3(0.01, 0.34, 0), Palette.SKIN, Vector3.ONE, 8)
	k.ball(0.065, Vector3(0.045, 0.285, 0), Color.WHITE, Vector3(0.9, 1.15, 1.05), 7)
	k.ball(0.02, Vector3(0.085, 0.345, 0), Color("f0a08a"), Vector3.ONE, 5)
	_eyes(k, Vector3(0.068, 0.365, 0), 0.027, 0.01)
	k.cone(0.075, 0.085, 0.09, Vector3(0, 0.435, 0), Palette.STONE, 9)
	for i in 6:
		var a := i * TAU / 6
		k.box(Vector3(0.03, 0.035, 0.035), Vector3(cos(a) * 0.075, 0.495, sin(a) * 0.075), Palette.CHALK, Vector3(0, -a, 0))
	k.part(3, 0.25).box(Vector3(0.035, 0.1, 0.035), Vector3(0.02, 0.21, 0.12), Color("6a8ac8"))
	k.box(Vector3(0.2, 0.022, 0.022), Vector3(0.12, 0.17, 0.12), Palette.WOOD_DARK)
	k.cone(0.045, 0.045, 0.11, Vector3(0.22, 0.17, 0.12), Palette.WOOD, 8)


# ---------------------------------------------------------------- the ship graveyard

## A big round head and eight curling arms. Its middle is at the water line.
## A giant squid. Its long pointed body lies in the water behind it with only the top showing, two big eyes look out in front, and ten arms
## snake over the water: eight long ones, and two much longer ones with a paddle at the end. Y 0 is the surface.
static func _kraken(k: MeshKit, skin: Color) -> void:
	var belly := Color("ffd8c4")
	for i in 9:  # the body, from the head back to the tip
		var f := i / 8.0
		k.part(0).ball(0.44 * (1.0 - f * f * 0.86), Vector3(-0.15 - f * 1.55, -0.12 - f * 0.02, 0), skin, Vector3(1.0, 0.72, 0.9), 12)
	for side: float in [1.0, -1.0]:  # two fins at the back, like an arrow head
		for i in 5:
			k.ball(0.2 - i * 0.03, Vector3(-1.42 - i * 0.02, 0.0 + i * 0.03, side * (0.16 + i * 0.1)), skin, Vector3(1.35, 0.22, 0.9), 8)
	for i in 6:
		k.ball(0.06, Vector3(-0.3 - i * 0.17, 0.19 - i * 0.04, sin(i * 2.4) * 0.13), belly, Vector3(1, 0.4, 1), 6)
	k.ball(0.36, Vector3(0.2, 0.04, 0), skin, Vector3(1.05, 0.85, 1.05), 12)  # the head
	for z: float in [0.25, -0.25]:
		k.ball(0.17, Vector3(0.3, 0.3, z), Color.WHITE, Vector3(0.9, 1.05, 0.8), 10)
		k.ball(0.095, Vector3(0.4, 0.32, z * 1.08), Palette.INK, Vector3(0.7, 1.15, 0.8), 8)
		k.ball(0.032, Vector3(0.45, 0.37, z * 1.0), Color.WHITE, Vector3.ONE, 5)
	for i in 10:
		var feeler := i in [4, 5]
		var a := (i - 4.5) * 0.42
		var long := 3.0 if feeler else 2.15 - absf(i - 4.5) * 0.06
		k.part(1 if i % 2 else 2, 0.1)
		var many := 52 if feeler else 38
		for n in many:
			var f := n / float(many - 1)
			var bend := a + sin(f * 5.2 + i * 1.7) * 0.2 * f + a * f * 0.35
			var at := Vector3(0.3 + cos(bend) * f * long, 0.05 + sin(f * 9.0 + i * 2.1) * 0.13 * f + maxf(0.0, f - 0.72) * (1.5 if i % 3 == 0 else 0.5), sin(bend) * f * long)
			var thick := 0.12 - f * 0.075
			if feeler:
				thick = 0.075 - f * 0.02 if f < 0.86 else 0.11 - absf(f - 0.93) * 0.8  # a paddle at the end
			k.ball(thick, at, skin, Vector3.ONE, 6)
			if n > 12 and n % 5 == 0:
				k.ball(thick * 0.5, at + Vector3(0, thick * 0.75, 0), belly, Vector3.ONE, 5)


## One arm out of the water, reaching up and over.
static func _tentacle(k: MeshKit, skin: Color) -> void:
	k.part(0)
	for n in 30:  # long and thin
		var f := n / 29.0
		var at := Vector3(sin(f * 2.6) * 0.95 * f, sin(f * 1.8) * 2.3, 0)
		k.ball(0.17 - f * 0.125, at, skin, Vector3(1, 1.15, 1), 9)
		if n > 3 and n % 3 == 0:
			k.ball(0.075 - f * 0.045, at + Vector3(cos(f * 2.6) * (0.14 - f * 0.09), -0.03, 0), Color("ffd8c4"), Vector3.ONE, 6)


static func _wrecker_body(k: MeshKit, coat: Color) -> void:
	_person(k, coat, Palette.SKIN, Palette.WOOD_DARK)
	k.box(Vector3(0.045, 0.06, 0.05), Vector3(0.075, 0.17, -0.03), coat.lightened(0.35), Vector3(0.3, 0, 0.3))
	k.ball(0.066, Vector3(-0.005, 0.365, 0), Color("f0dcb4"), Vector3(1.02, 0.7, 1.02), 7)
	k.box(Vector3(0.015, 0.024, 0.03), Vector3(0.062, 0.348, 0.024), Palette.INK)  # an eye patch
	k.ball(0.009, Vector3(0.066, 0.348, -0.024), Palette.INK, Vector3.ONE, 4)
	k.box(Vector3(0.05, 0.012, 0.05), Vector3(-0.08, 0.35, 0.02), Color("f0dcb4"), Vector3(0, 0.4, 0.6))


static func _wrecker(k: MeshKit) -> void:
	_wrecker_body(k, Color("7fa0a8"))
	k.part(3, 0.25).box(Vector3(0.035, 0.1, 0.035), Vector3(0.02, 0.21, 0.1), Color("7fa0a8"))
	k.cone(0.012, 0.012, 0.16, Vector3(0.1, 0.17, 0.1), Palette.WOOD, 5, Vector3(0, 0, PI / 2))
	k.cone(0.012, 0.012, 0.07, Vector3(0.19, 0.2, 0.1), Palette.STEEL, 5)
	k.cone(0.012, 0.0, 0.06, Vector3(0.165, 0.235, 0.1), Palette.STEEL, 5, Vector3(0, 0, 1.1))


static func _diver(k: MeshKit) -> void:
	for z: float in [0.045, -0.045]:
		k.part(1 if z > 0 else 2, 0.12).box(Vector3(0.08, 0.12, 0.065), Vector3(0.01, 0.06, z), Color("c89a5c"))
	k.part(0).ball(0.115, Vector3(0, 0.2, 0), Color("d8b070"), Vector3(1, 1.15, 1.05), 9)
	k.cone(0.09, 0.09, 0.035, Vector3(0, 0.305, 0), Color("e8a060"), 11)
	k.ball(0.1, Vector3(0, 0.39, 0), Color("f0b070"), Vector3.ONE, 10)
	k.cone(0.055, 0.055, 0.03, Vector3(0.088, 0.39, 0), Palette.GOLD, 10, Vector3(0, 0, -PI / 2))
	k.cone(0.042, 0.042, 0.034, Vector3(0.09, 0.39, 0), Color("8fe0e8"), 10, Vector3(0, 0, -PI / 2))
	k.cone(0.012, 0.012, 0.12, Vector3(-0.03, 0.53, 0), Palette.STEEL, 5)
	k.part(3, 0.25).box(Vector3(0.04, 0.1, 0.04), Vector3(0.02, 0.21, 0.12), Color("d8b070"))
	k.box(Vector3(0.18, 0.016, 0.03), Vector3(0.12, 0.17, 0.12), Palette.STEEL)


static func _hooker(k: MeshKit) -> void:
	_wrecker_body(k, Color("a88ac0"))
	k.part(3, 0.25).box(Vector3(0.035, 0.1, 0.035), Vector3(0.02, 0.21, 0.1), Color("a88ac0"))
	for i in 6:
		var a := i * TAU / 6
		k.ball(0.016, Vector3(0.09, 0.17 + cos(a) * 0.055, 0.1 + sin(a) * 0.055), Palette.STEEL, Vector3.ONE, 4)
	k.cone(0.016, 0.0, 0.1, Vector3(0.14, 0.24, 0.1), Palette.STEEL, 5, Vector3(0, 0, -0.9))


static func _crab(k: MeshKit, s: float, shell: Color) -> void:
	for i in 6:
		var side := 1.0 if i % 2 else -1.0
		var x := -0.07 + (i / 2) * 0.07
		k.part(1 if (i / 2 + i) % 2 else 2, 0.09 * s).cone(0.016 * s, 0.01 * s, 0.13 * s, Vector3(x, 0.055, 0.15 * side) * s, shell.darkened(0.15), 5, Vector3(0.75 * side, 0, 0))
	k.part(0).ball(0.135 * s, Vector3(0, 0.12, 0) * s, shell, Vector3(0.95, 0.62, 1.2), 11)
	k.ball(0.11 * s, Vector3(0.02, 0.09, 0) * s, Color("ffd8b0"), Vector3(1, 0.5, 1.15), 9)
	for z: float in [0.05, -0.05]:
		k.cone(0.01 * s, 0.01 * s, 0.07 * s, Vector3(0.09, 0.2, z) * s, shell, 5)
		k.ball(0.024 * s, Vector3(0.09, 0.24, z) * s, Color.WHITE, Vector3.ONE, 7)
		k.ball(0.011 * s, Vector3(0.11, 0.242, z) * s, Palette.INK, Vector3.ONE, 5)
	for side: float in [1.0, -1.0]:
		k.part(3 if side > 0 else 4, 0.12 * s).cone(0.025 * s, 0.03 * s, 0.12 * s, Vector3(0.12, 0.12, 0.15 * side) * s, shell, 6, Vector3(0, 0, -PI / 2))
		k.ball(0.06 * s, Vector3(0.21, 0.13, 0.15 * side) * s, shell.lightened(0.12), Vector3(1.3, 0.8, 0.9), 8)
		k.cone(0.025 * s, 0.0, 0.09 * s, Vector3(0.29, 0.155, 0.13 * side) * s, shell.lightened(0.12), 5, Vector3(0, 0, -1.3))
		k.cone(0.025 * s, 0.0, 0.09 * s, Vector3(0.29, 0.1, 0.17 * side) * s, shell.lightened(0.12), 5, Vector3(0, 0, -1.8))


static func _crab_rider(k: MeshKit) -> void:
	_crab(k, 1.5, Color("f09a70"))
	k.part(0).from(Vector3(-0.04, 0.17, 0))
	_wrecker_body(k, Color("7fa0a8"))
	k.part(0).box(Vector3(0.4, 0.018, 0.018), Vector3(0.12, 0.24, 0.11), Palette.WOOD)
	k.cone(0.022, 0.0, 0.08, Vector3(0.35, 0.24, 0.11), Palette.STEEL, 4, Vector3(0, 0, -PI / 2))
	k.from(Vector3.ZERO)


static func _horn_breaker(k: MeshKit) -> void:
	_wrecker_body(k, Color("d08a70"))
	k.box(Vector3(0.05, 0.05, 0.17), Vector3(0, 0.345, 0), Palette.PAPER)  # wool over his ears
	k.part(3, 0.25).box(Vector3(0.04, 0.11, 0.04), Vector3(0.02, 0.21, 0.1), Color("d08a70"))
	k.box(Vector3(0.28, 0.024, 0.024), Vector3(0.15, 0.17, 0.1), Palette.WOOD_DARK)
	k.box(Vector3(0.09, 0.15, 0.1), Vector3(0.29, 0.17, 0.1), Palette.STEEL)


static func _chain_captain(k: MeshKit) -> void:
	_brute(k, 1.55)
	k.part(0).cone(0.36, 0.3, 0.035, Vector3(0.06, 1.33, 0), Color("4a6a80"), 12)
	k.box(Vector3(0.12, 0.2, 0.52), Vector3(0.06, 1.42, 0), Color("4a6a80"))
	k.ball(0.06, Vector3(0.14, 1.42, 0), Palette.GOLD, Vector3.ONE, 7)
	for i in 9:  # chains round his chest
		k.ball(0.05, Vector3(0.36, 0.45 + i * 0.06, -0.24 + i * 0.06), Palette.STEEL, Vector3.ONE, 5)
	k.part(3, 0.8).cone(0.05, 0.05, 0.3, Vector3(0.78, 0.55, 0.42), Palette.STEEL, 6)
	k.cone(0.06, 0.0, 0.24, Vector3(0.9, 0.5, 0.42), Palette.STEEL, 5, Vector3(0, 0, 0.6))
	k.cone(0.06, 0.0, 0.24, Vector3(0.66, 0.5, 0.42), Palette.STEEL, 5, Vector3(0, 0, -0.6))


## Built from a hundred wrecks: three hulls, crooked masts, patched sails, and her own face at the front.
static func _queen_ship(k: MeshKit) -> void:
	k.part(0)
	for h: Array in [[0.0, 0.0, 1.0], [-0.35, 0.42, 0.72], [-0.3, -0.44, 0.76]]:
		var s: float = h[2]
		var wood: Color = Color("c89a68") if s == 1.0 else Color("dcb488")
		k.box(Vector3(1.7, 0.42, 0.62) * s, Vector3(h[0], 0.24, h[1]), wood)
		k.box(Vector3(1.8, 0.07, 0.7) * s, Vector3(h[0], 0.24 + 0.21 * s, h[1]), Color("a87c58"))
		k.cone(0.31 * s, 0.05, 0.6 * s, Vector3(h[0] + 1.1 * s, 0.26, h[1]), wood, 4, Vector3(PI / 4, 0, -PI / 2))
	k.box(Vector3(0.5, 0.4, 0.62), Vector3(-0.68, 0.68, 0), Color("d8ac78"))
	for z: float in [-0.18, 0.0, 0.18]:
		k.box(Vector3(0.02, 0.14, 0.11), Vector3(-0.94, 0.72, z), Palette.GOLD)
	for m: Array in [[0.35, 0.0, 1.9, 0.08, "e8c8b0"], [-0.25, 0.1, 2.3, -0.06, "c8a0b8"], [-0.45, -0.46, 1.4, 0.12, "a8c0c8"]]:
		k.cone(0.05, 0.03, m[2], Vector3(m[0], 0.4 + m[2] / 2, m[1]), Color("a87c58"), 6, Vector3(m[3], 0, m[3]))
		k.box(Vector3(0.05, m[2] * 0.45, m[2] * 0.5), Vector3(m[0] + 0.05, 0.55 + m[2] * 0.55, m[1]), Color(m[4]), Vector3(m[3], 0.1, 0))
		k.box(Vector3(0.055, m[2] * 0.14, m[2] * 0.16), Vector3(m[0] + 0.055, 0.6 + m[2] * 0.6, m[1] + 0.1), Color(m[4]).darkened(0.25), Vector3(0.4, 0.1, 0))
	k.ball(0.15, Vector3(-0.55, 1.12, 0), Palette.SKIN, Vector3.ONE, 9)  # the Queen herself
	k.cone(0.24, 0.1, 0.34, Vector3(-0.55, 0.95, 0), Palette.PLAYERS[4], 10)
	k.ball(0.2, Vector3(-0.6, 1.2, 0), Color("f08a5a"), Vector3(1, 0.85, 1.25), 9)
	for i in 5:
		k.cone(0.035, 0.0, 0.15, Vector3(-0.55, 1.4, -0.12 + i * 0.06), Palette.GOLD, 4)
	k.cone(0.06, 0.12, 0.4, Vector3(0.7, 0.58, 0.18), Palette.INK.lightened(0.2), 9, Vector3(0, 0, -1.2))
	k.cone(0.06, 0.12, 0.4, Vector3(0.7, 0.58, -0.18), Palette.INK.lightened(0.2), 9, Vector3(0, 0, -1.2))


static func _foghorn(k: MeshKit) -> void:
	k.cone(0.3, 0.26, 0.12, Vector3(0, 0.06, 0), Palette.STONE_DARK, 10)
	k.cone(0.2, 0.15, 0.62, Vector3(0, 0.42, 0), Palette.PAPER, 10)
	for y: float in [0.28, 0.52]:
		k.cone(0.195 - y * 0.07, 0.185 - y * 0.07, 0.1, Vector3(0, y, 0), Palette.PLAYERS[0], 10)
	k.cone(0.2, 0.2, 0.05, Vector3(0, 0.75, 0), Palette.WOOD_DARK, 10)
	k.ball(0.1, Vector3(-0.06, 0.88, 0), Palette.GOLD, Vector3.ONE, 8)
	k.cone(0.24, 0.05, 0.42, Vector3(0.2, 0.95, 0), Palette.GOLD, 12, Vector3(0, 0, PI / 2 + 0.2))
	k.cone(0.19, 0.19, 0.02, Vector3(0.405, 0.99, 0), Palette.WOOD_DARK, 12, Vector3(0, 0, PI / 2 + 0.2))


static func _old_mast(k: MeshKit) -> void:
	k.cone(0.06, 0.035, 1.8, Vector3(0, 0.85, 0), Palette.WOOD_DARK, 6, Vector3(0.12, 0, 0.16))
	k.box(Vector3(0.05, 0.05, 1.0), Vector3(-0.17, 1.25, 0.14), Palette.WOOD, Vector3(0.2, 0, 0))
	k.box(Vector3(0.025, 0.5, 0.62), Vector3(-0.14, 0.98, 0.1), Palette.PAPER.darkened(0.08), Vector3(0.2, 0, 0.1))
	k.box(Vector3(0.028, 0.2, 0.16), Vector3(-0.09, 0.68, 0.28), Palette.PAPER.darkened(0.08), Vector3(0.6, 0, 0.1))
	for i in 3:
		k.box(Vector3(0.5, 0.05, 0.11), Vector3(0.1, 0.03, -0.2 + i * 0.18), Palette.WOOD, Vector3(0, 0.3 * (i - 1), 0.05))


static func _wreck_plank(k: MeshKit) -> void:
	for i in 3:
		k.box(Vector3(0.44 - i * 0.07, 0.035, 0.09), Vector3(0.03 * i, 0.03 + i * 0.02, -0.11 + i * 0.11), Palette.WOOD.lightened(0.1 * i), Vector3(0, 0.35 * (i - 1), 0.08))
	k.ball(0.04, Vector3(0.12, 0.05, 0.14), Color("f0a08a"), Vector3(1, 0.6, 1), 6)


static func _kraken_cage(k: MeshKit) -> void:
	for i in 14:
		var a := i * TAU / 14
		k.cone(0.05, 0.05, 1.5, Vector3(cos(a) * 1.35, 0.5, sin(a) * 1.35), Palette.WOOD_DARK, 6)
		k.cone(0.06, 0.0, 0.16, Vector3(cos(a) * 1.35, 1.32, sin(a) * 1.35), Palette.WOOD_DARK, 6)
	for y: float in [0.3, 1.0]:
		for i in 14:
			var a := (i + 0.5) * TAU / 14
			k.box(Vector3(0.05, 0.07, 0.62), Vector3(cos(a) * 1.33, y, sin(a) * 1.33), Palette.STEEL, Vector3(0, -a, 0))



# ---------------------------------------------------------------- the mage college

## Robe and tall hat in their player's color, a white beard, and a staff with a flame.
static func _mage(k: MeshKit) -> void:
	k.part(1, 0.08).box(Vector3(0.055, 0.08, 0.05), Vector3(0.01, 0.04, 0.04), Palette.WOOD_DARK)
	k.part(2, 0.08).box(Vector3(0.055, 0.08, 0.05), Vector3(0.01, 0.04, -0.04), Palette.WOOD_DARK)
	k.part(0).cone(0.13, 0.05, 0.27, Vector3(0, 0.18, 0), MeshKit.TINT, 9)
	k.cone(0.133, 0.125, 0.025, Vector3(0, 0.06, 0), Palette.GOLD, 9)
	k.ball(0.06, Vector3(0.008, 0.335, 0), Palette.SKIN)
	k.ball(0.045, Vector3(0.045, 0.285, 0), Color.WHITE, Vector3(0.8, 1.5, 1), 7)
	_eyes(k, Vector3(0.06, 0.35, 0), 0.024, 0.009)
	k.cone(0.125, 0.115, 0.018, Vector3(0, 0.385, 0), MeshKit.TINT, 11)
	k.cone(0.076, 0.03, 0.15, Vector3(-0.005, 0.465, 0), MeshKit.TINT, 8)
	k.cone(0.031, 0.0, 0.12, Vector3(-0.035, 0.575, 0), MeshKit.TINT, 6, Vector3(0, 0, 0.5))
	k.cone(0.079, 0.074, 0.022, Vector3(0, 0.405, 0), Palette.GOLD, 8)
	k.part(3, 0.25).box(Vector3(0.04, 0.1, 0.04), Vector3(0.02, 0.21, 0.1), MeshKit.TINT)
	k.box(Vector3(0.02, 0.4, 0.02), Vector3(0.06, 0.22, 0.11), Palette.WOOD)
	k.ball(0.04, Vector3(0.06, 0.45, 0.11), Palette.EMBER, Vector3(1, 1.3, 1), 7)
	k.ball(0.022, Vector3(0.06, 0.46, 0.11), Palette.GOLD.lightened(0.3), Vector3(1, 1.4, 1), 6)


## A book that got loose: open covers for wings, a grumpy face on the page.
static func _spellbook(k: MeshKit) -> void:
	var cover := Color("a3476a")
	k.part(0).box(Vector3(0.05, 0.035, 0.2), Vector3(-0.02, 0.3, 0), cover.darkened(0.2))
	k.ball(0.02, Vector3(0.12, 0.27, 0.0), Color("f06a5a"), Vector3(2.2, 0.4, 0.8), 6)  # a ribbon for a tongue
	for side: float in [1.0, -1.0]:
		k.part(5 if side > 0 else 6, 0.3).box(Vector3(0.24, 0.018, 0.17), Vector3(0, 0.32, 0.1 * side), cover, Vector3(-0.35 * side, 0, 0))
		k.box(Vector3(0.21, 0.03, 0.15), Vector3(0, 0.342, 0.1 * side), Palette.PAPER, Vector3(-0.35 * side, 0, 0))
		k.ball(0.026, Vector3(0.06, 0.375, 0.075 * side), Palette.INK, Vector3(1, 0.6, 1), 6)
		k.box(Vector3(0.018, 0.012, 0.06), Vector3(0.1, 0.385, 0.075 * side), Palette.INK, Vector3(0, 0.5 * side, 0))
		k.box(Vector3(0.03, 0.03, 0.03), Vector3(-0.1, 0.35, 0.17 * side), Palette.GOLD)


## Nobody inside. Two glowing eyes do all the work.
static func _empty_armor(k: MeshKit) -> void:
	var iron := Color("9fb0c4")
	for z: float in [1.0, -1.0]:
		k.part(1 if z > 0 else 2, 0.13).cone(0.036, 0.03, 0.13, Vector3(0, 0.065, 0.05 * z), iron.darkened(0.15), 7)
	k.part(0).cone(0.075, 0.115, 0.19, Vector3(0, 0.24, 0), iron, 8)
	k.box(Vector3(0.02, 0.1, 0.05), Vector3(0.095, 0.26, 0), Palette.GOLD)
	for z: float in [0.115, -0.115]:
		k.ball(0.05, Vector3(0, 0.325, z), iron.lightened(0.15), Vector3(1, 0.8, 1), 7)
	k.cone(0.07, 0.062, 0.11, Vector3(0.005, 0.425, 0), iron.lightened(0.1), 8)
	k.box(Vector3(0.03, 0.03, 0.1), Vector3(0.055, 0.43, 0), Palette.INK)
	for z: float in [0.024, -0.024]:
		k.ball(0.014, Vector3(0.074, 0.432, z), Palette.CRYSTAL, Vector3.ONE, 5)
	k.cone(0.03, 0.0, 0.14, Vector3(-0.03, 0.53, 0), Color("a3476a"), 6, Vector3(0, 0, 0.5))
	k.part(3, 0.3).box(Vector3(0.04, 0.12, 0.04), Vector3(0.02, 0.25, 0.125), iron.darkened(0.1))
	k.box(Vector3(0.26, 0.03, 0.014), Vector3(0.16, 0.2, 0.125), Palette.STEEL.lightened(0.2))
	k.box(Vector3(0.018, 0.06, 0.06), Vector3(0.05, 0.2, 0.125), Palette.GOLD)
	k.part(4, 0.3).box(Vector3(0.022, 0.2, 0.15), Vector3(0.1, 0.23, -0.1), iron.darkened(0.2))
	k.ball(0.03, Vector3(0.115, 0.24, -0.1), Palette.GOLD, Vector3(0.5, 1, 1), 6)


## Rocks that a spell holds together. size 1 is a golem.
static func _golem(k: MeshKit, s: float, crowned := false) -> void:
	var rock := Color("a49ab4")
	var glow := Palette.CRYSTAL
	for z: float in [1.0, -1.0]:
		k.part(1 if z > 0 else 2, 0.2 * s).box(Vector3(0.14, 0.2, 0.13) * s, Vector3(0, 0.1, 0.1 * z) * s, rock.darkened(0.18), Vector3(0, 0.3 * z, 0))
	k.part(0).box(Vector3(0.32, 0.32, 0.4) * s, Vector3(0, 0.38, 0) * s, rock, Vector3(0.05, 0.2, 0.06))
	k.box(Vector3(0.26, 0.2, 0.48) * s, Vector3(-0.03, 0.53, 0) * s, rock.lightened(0.12), Vector3(0.0, -0.15, -0.05))
	k.box(Vector3(0.2, 0.18, 0.21) * s, Vector3(0.09, 0.7, 0) * s, rock.lightened(0.05), Vector3(0, 0.12, 0))
	for z: float in [0.05, -0.05]:
		k.box(Vector3(0.02, 0.04, 0.05) * s, Vector3(0.195, 0.71, z) * s, glow)
	k.box(Vector3(0.02, 0.2, 0.035) * s, Vector3(0.165, 0.42, 0.03) * s, glow, Vector3(0.6, 0, 0))
	k.box(Vector3(0.02, 0.12, 0.03) * s, Vector3(0.165, 0.36, -0.06) * s, glow, Vector3(-0.7, 0, 0))
	k.ball(0.08 * s, Vector3(-0.1, 0.64, 0.14) * s, Palette.LEAF_LIGHT, Vector3(1, 0.5, 1.2), 6)
	if crowned:
		for i in 5:
			k.cone(0.045 * s, 0.0, (0.2 + (i % 2) * 0.08) * s, Vector3(-0.02, 0.84, (i - 2) * 0.055) * s, glow, 5, Vector3((i - 2) * 0.22, 0, 0.12))
	for z: float in [1.0, -1.0]:
		k.part(3 if z > 0 else 4, 0.55 * s).box(Vector3(0.13, 0.2, 0.12) * s, Vector3(0.02, 0.45, 0.28 * z) * s, rock.darkened(0.08), Vector3(0.1 * z, 0, 0))
		k.box(Vector3(0.18, 0.18, 0.17) * s, Vector3(0.05, 0.27, 0.3 * z) * s, rock.lightened(0.08), Vector3(0, 0.3, 0.1))


static func _pebble(k: MeshKit) -> void:
	var rock := Color("b4aac2")
	for z: float in [1.0, -1.0]:
		k.part(1 if z > 0 else 2, 0.07).box(Vector3(0.05, 0.07, 0.05), Vector3(0, 0.035, 0.045 * z), rock.darkened(0.2))
	k.part(0).ball(0.12, Vector3(0, 0.17, 0), rock, Vector3(1, 0.95, 1.05), 6)
	for z: float in [0.04, -0.04]:
		k.box(Vector3(0.02, 0.035, 0.03), Vector3(0.108, 0.19, z), Palette.CRYSTAL)
	k.ball(0.04, Vector3(-0.03, 0.27, 0.02), Palette.LEAF_LIGHT, Vector3(1.2, 0.5, 1.2), 6)
	k.part(3, 0.17).ball(0.045, Vector3(0.04, 0.12, 0.12), rock.darkened(0.08), Vector3.ONE, 6)
	k.part(4, 0.17).ball(0.045, Vector3(0.04, 0.12, -0.12), rock.darkened(0.08), Vector3.ONE, 6)


## A long grey cloak, a finger to where its lips would be, and wool over its ears.
static func _husher(k: MeshKit, s: float, crowned := false) -> void:
	var cloak := Color("7c86a6")
	for z: float in [1.0, -1.0]:
		k.part(1 if z > 0 else 2, 0.1 * s).box(Vector3(0.05, 0.1, 0.05) * s, Vector3(0, 0.05, 0.045 * z) * s, Palette.INK)
	k.part(0).cone(0.16 * s, 0.07 * s, 0.38 * s, Vector3(0, 0.25, 0) * s, cloak, 9)
	k.cone(0.165 * s, 0.155 * s, 0.03 * s, Vector3(0, 0.08, 0) * s, cloak.lightened(0.25), 9)
	k.ball(0.09 * s, Vector3(0, 0.5, 0) * s, cloak.darkened(0.12), Vector3(1, 1.1, 1), 9)
	k.ball(0.068 * s, Vector3(0.035, 0.495, 0) * s, Palette.PAPER, Vector3(0.85, 1.1, 0.9), 8)
	for z: float in [0.028, -0.028]:
		k.box(Vector3(0.012, 0.01, 0.03) * s, Vector3(0.094, 0.52, z) * s, Palette.INK)  # eyes shut
	for z: float in [0.095, -0.095]:
		k.ball(0.042 * s, Vector3(0, 0.505, z) * s, Color("e8c4d8"), Vector3(1, 1, 0.6), 7)  # ear muffs
	k.box(Vector3(0.02, 0.02, 0.2) * s, Vector3(-0.01, 0.6, 0) * s, Color("e8c4d8"))
	k.part(3, 0.36 * s).box(Vector3(0.04, 0.05, 0.12) * s, Vector3(0.075, 0.38, 0.07) * s, cloak.lightened(0.1), Vector3(0.5, 0, 0))
	k.box(Vector3(0.022, 0.08, 0.022) * s, Vector3(0.108, 0.46, 0.0) * s, Palette.PAPER)  # shh
	if crowned:
		k.part(0)
		for i in 7:
			var a := i * TAU / 7
			k.cone(0.02 * s, 0.0, 0.1 * s, Vector3(cos(a) * 0.07, 0.66, sin(a) * 0.07) * s, Palette.CRYSTAL, 4)
		k.cone(0.082 * s, 0.075 * s, 0.03 * s, Vector3(0, 0.61, 0) * s, Palette.GOLD, 9)
		k.cone(0.26 * s, 0.1 * s, 0.34 * s, Vector3(-0.05, 0.22, 0) * s, cloak.darkened(0.25), 9)
		for i in 3:
			k.ball(0.03 * s, Vector3(0.13 - i * 0.012, 0.18 + i * 0.09, 0) * s, Palette.GOLD, Vector3(0.5, 1, 1), 6)


## A tower of a crystal on a round floor of steps. The less it has been mended, the more pieces lie about.
static func _great_crystal(k: MeshKit, level: int) -> void:
	k.cone(0.5, 0.47, 0.08, Vector3(0, 0.04, 0), Palette.STONE_DARK, 12)
	k.cone(0.4, 0.37, 0.08, Vector3(0, 0.12, 0), Palette.STONE, 12)
	k.cone(0.29, 0.29, 0.02, Vector3(0, 0.165, 0), Palette.GOLD, 12)
	for i in 4:
		var a := i * TAU / 4 + 0.785
		k.box(Vector3(0.07, 0.42, 0.07), Vector3(cos(a) * 0.4, 0.28, sin(a) * 0.4), Palette.MAGE_STONE, Vector3(0, -a, 0))
		k.cone(0.045, 0.0, 0.14, Vector3(cos(a) * 0.4, 0.56, sin(a) * 0.4), Palette.CRYSTAL if i < level else Palette.STONE_DARK, 4)
	var glass := Palette.CRYSTAL.darkened(0.34 - level * 0.085)
	if level > 1:
		k.cone(0.12, 0.2, 0.35, Vector3(0, 0.36, 0), glass, 6)
		k.cone(0.2, 0.17, 0.3 + level * 0.09, Vector3(0, 0.68 + level * 0.045, 0), glass.lightened(0.12), 6)
		var top := 0.83 + level * 0.09
		k.cone(0.17, 0.0, 0.2 + level * 0.08, Vector3(0, top + 0.1 + level * 0.04, 0), glass.lightened(0.25), 6)
	else:
		k.cone(0.12, 0.2, 0.35, Vector3(0, 0.36, 0), glass, 6, Vector3(0, 0, 0.1))
		k.cone(0.2, 0.05, 0.28, Vector3(-0.03, 0.66, 0), glass.lightened(0.12), 6, Vector3(0.1, 0, 0.14))
	for i in (4 - level) * 3:
		var a := i * 2.4
		k.cone(0.045, 0.0, 0.17, Vector3(cos(a) * (0.3 + i % 2 * 0.12), 0.14 if i % 2 == 0 else 0.08, sin(a) * (0.3 + i % 2 * 0.12)), glass.lightened(0.1), 5, Vector3(1.3, a, 0.4))
	for i in 4 - level:  # cracks
		k.box(Vector3(0.012, 0.18, 0.02), Vector3(0.175, 0.42 + i * 0.13, 0.05 * (1 - i)), Palette.INK, Vector3(0.7 - i * 0.6, 0, 0))


static func _book_pile(k: MeshKit) -> void:
	for b: Array in [[0.0, 0.03, 0.0, 0.2, "a3476a"], [0.02, 0.085, 0.01, -0.25, "4f7fb8"], [-0.01, 0.14, 0.0, 0.5, "c98a3c"], [0.22, 0.03, 0.14, 1.1, "5a9a78"]]:
		k.box(Vector3(0.24, 0.045, 0.18), Vector3(b[0], b[1], b[2]), Color(b[4]), Vector3(0, b[3], 0))
		k.box(Vector3(0.225, 0.03, 0.19), Vector3(b[0], b[1], b[2]), Palette.PAPER, Vector3(0, b[3], 0))


static func _crystal_bits(k: MeshKit, s: float) -> void:
	for i in 5:
		var a := i * 1.9
		k.cone((0.05 - i * 0.004) * s, 0.0, (0.34 - i * 0.045) * s, Vector3(cos(a) * 0.08 * (i % 3), 0.15 - i * 0.02, sin(a) * 0.08 * (i % 3)) * s, Palette.CRYSTAL.darkened(0.08 + (i % 3) * 0.1), 5, Vector3(sin(a) * 0.4, 0, -cos(a) * 0.4) * minf(1.0, i))


static func _arch(k: MeshKit) -> void:
	for z: float in [0.26, -0.26]:
		k.box(Vector3(0.14, 0.56 if z > 0 else 0.4, 0.13), Vector3(0, 0.28 if z > 0 else 0.2, z), Palette.MAGE_STONE)
		k.box(Vector3(0.18, 0.06, 0.17), Vector3(0, 0.03, z), Palette.STONE_DARK)
	k.box(Vector3(0.13, 0.12, 0.3), Vector3(0, 0.62, 0.16), Palette.MAGE_STONE.lightened(0.1), Vector3(0.35, 0, 0))


# ---------------------------------------------------------------- the sheep meadows

## The shepherd's own: a ribbon and a bell, and no fuse.
static func _woolly(k: MeshKit) -> void:
	for z: float in [0.05, -0.05]:
		k.part(1, 0.09).box(Vector3(0.03, 0.09, 0.03), Vector3(0.07 * signf(z), 0.045, z), Palette.WOOD_DARK)
		k.part(2, 0.09).box(Vector3(0.03, 0.09, 0.03), Vector3(-0.07 * signf(z), 0.045, z), Palette.WOOD_DARK)
	k.part(0).ball(0.125, Vector3(0, 0.175, 0), Palette.WOOL, Vector3(1.25, 1, 1.05), 10)
	for p: Vector3 in [Vector3(0.08, 0.24, 0.05), Vector3(-0.08, 0.24, -0.04), Vector3(-0.11, 0.18, 0.07), Vector3(0.05, 0.18, -0.1), Vector3(-0.02, 0.27, 0.03)]:
		k.ball(0.068, p, Palette.WOOL)
	k.ball(0.055, Vector3(0.18, 0.22, 0), Color("e8c3a4"), Vector3(1.2, 1, 0.85))
	k.ball(0.045, Vector3(0.15, 0.275, 0), Palette.WOOL, Vector3(1, 0.7, 1.1), 7)
	for z: float in [0.07, -0.07]:
		k.ball(0.024, Vector3(0.155, 0.235, z), Color("d9a98c"), Vector3(0.7, 0.6, 1.5), 5)
	_eyes(k, Vector3(0.226, 0.24, 0), 0.026, 0.012)
	k.cone(0.052, 0.052, 0.022, Vector3(0.125, 0.18, 0), Palette.PLAYERS[0], 8, Vector3(0, 0, PI / 2 - 0.6))
	k.ball(0.022, Vector3(0.16, 0.145, 0), Palette.GOLD, Vector3.ONE, 6)


## Something is not quite right about this one.
static func _false_sheep(k: MeshKit) -> void:
	_woolly(k)
	k.part(0).ball(0.03, Vector3(0.235, 0.205, 0), Color("6c6880"), Vector3(1.6, 0.7, 0.9), 6)  # a long grey snout
	k.ball(0.014, Vector3(0.28, 0.212, 0), Palette.INK, Vector3.ONE, 5)
	for z: float in [0.04, -0.04]:
		k.cone(0.02, 0.0, 0.06, Vector3(0.15, 0.32, z), Color("6c6880"), 4)
	k.part(4, 0.18).ball(0.036, Vector3(-0.2, 0.16, 0), Color("6c6880"), Vector3(2.0, 0.9, 0.9), 7)
	k.ball(0.022, Vector3(-0.28, 0.17, 0), Palette.PAPER, Vector3(1.4, 1, 1), 5)


static func _wolf(k: MeshKit, s := 1.0) -> void:
	var fur := Color("7d7894")
	_legs(k, 0.085 * s, 0.045 * s, 0.11 * s, 0.02 * s, fur.darkened(0.2))
	k.ball(0.085 * s, Vector3(0, 0.17, 0) * s, fur, Vector3(1.7, 0.9, 0.85), 9)
	k.ball(0.07 * s, Vector3(0.09, 0.2, 0) * s, fur.lightened(0.22), Vector3(1, 1.1, 1.05), 8)
	k.ball(0.062 * s, Vector3(0.165, 0.27, 0) * s, fur, Vector3(1.1, 0.95, 0.95), 8)
	k.cone(0.036 * s, 0.018 * s, 0.1 * s, Vector3(0.245, 0.252, 0) * s, fur.lightened(0.22), 6, Vector3(0, 0, -PI / 2))
	k.ball(0.016 * s, Vector3(0.3, 0.258, 0) * s, Palette.INK, Vector3.ONE, 5)
	for z: float in [0.035, -0.035]:
		k.cone(0.026 * s, 0.0, 0.075 * s, Vector3(0.14, 0.35, z) * s, fur.darkened(0.15), 4)
		k.ball(0.013 * s, Vector3(0.215, 0.295, z * 0.85) * s, Palette.GOLD, Vector3.ONE, 5)
		k.cone(0.007 * s, 0.0, 0.03 * s, Vector3(0.26, 0.225, z * 0.6) * s, Color.WHITE, 4, Vector3(PI, 0, 0))
	k.part(4, 0.2 * s).ball(0.035 * s, Vector3(-0.2, 0.2, 0) * s, fur, Vector3(2.2, 1, 1), 7)
	k.ball(0.026 * s, Vector3(-0.28, 0.21, 0) * s, Palette.PAPER, Vector3(1.4, 1, 1), 6)


## A wide hat, a red scarf over the nose, a loop of rope.
static func _rustler(k: MeshKit, s := 1.0) -> void:
	var coat := Color("8a6a4c")
	for z: float in [1.0, -1.0]:
		k.part(1 if z > 0 else 2, 0.11 * s).box(Vector3(0.055, 0.11, 0.05) * s, Vector3(0, 0.055, 0.042 * z) * s, Color("5a4a6c"))
	k.part(0).cone(0.115 * s, 0.06 * s, 0.22 * s, Vector3(0, 0.21, 0) * s, coat, 8)
	k.cone(0.095 * s, 0.09 * s, 0.026 * s, Vector3(0, 0.17, 0) * s, Palette.WOOD_DARK, 8)
	k.box(Vector3(0.015, 0.035, 0.04) * s, Vector3(0.092, 0.17, 0) * s, Palette.GOLD)
	k.ball(0.064 * s, Vector3(0.005, 0.355, 0) * s, Palette.SKIN, Vector3.ONE, 8)
	k.cone(0.068 * s, 0.066 * s, 0.055 * s, Vector3(0.008, 0.33, 0) * s, Palette.PLAYERS[0], 8)
	k.cone(0.03 * s, 0.0, 0.06 * s, Vector3(0.05, 0.28, 0) * s, Palette.PLAYERS[0], 4, Vector3(PI, 0, 0))
	_eyes(k, Vector3(0.062, 0.375, 0) * s, 0.024 * s, 0.01 * s)
	k.cone(0.135 * s, 0.13 * s, 0.018 * s, Vector3(0, 0.41, 0) * s, Palette.WOOD, 11)
	k.cone(0.075 * s, 0.055 * s, 0.075 * s, Vector3(-0.005, 0.45, 0) * s, Palette.WOOD, 8)
	k.cone(0.078 * s, 0.075 * s, 0.02 * s, Vector3(-0.005, 0.425, 0) * s, Palette.INK, 8)
	k.part(3, 0.26 * s).box(Vector3(0.036, 0.1, 0.036) * s, Vector3(0.02, 0.22, 0.105) * s, coat.darkened(0.1))
	if is_equal_approx(s, 1.0):
		for i in 9:
			var a := i * TAU / 9
			k.box(Vector3(0.03, 0.013, 0.013), Vector3(0.09 + cos(a) * 0.045, 0.17 + sin(a) * 0.045, 0.11), Palette.THATCH.lightened(0.25), Vector3(0, 0, a + PI / 2))


## The biggest rustler of all, with sheep shears as long as she is.
static func _shear_terror(k: MeshKit) -> void:
	var s := 2.9
	_rustler(k, s)
	k.part(0)
	for i in 9:  # a collar of stolen wool
		var a := i * TAU / 9
		k.ball(0.042 * s, Vector3(cos(a) * 0.075, 0.292, sin(a) * 0.085) * s, Palette.WOOL, Vector3.ONE, 7)
	for z: float in [0.075, -0.075]:
		k.cone(0.02 * s, 0.026 * s, 0.13 * s, Vector3(-0.02, 0.27, z) * s, Color("e8a04c"), 6, Vector3(signf(z) * -0.25, 0, 0))  # two braids
	k.part(3, 0.26 * s)
	for side: float in [1.0, -1.0]:
		k.cone(0.026 * s, 0.0, 0.26 * s, Vector3(0.25, 0.19 + 0.028 * side, 0.108) * s, Palette.STEEL.lightened(0.2), 4, Vector3(0, 0, -PI / 2 + 0.16 * side))
		k.ball(0.03 * s, Vector3(0.09, 0.19 + 0.038 * side, 0.108) * s, Palette.PLAYERS[0], Vector3(1.4, 0.9, 0.5), 7)
	k.ball(0.014 * s, Vector3(0.13, 0.19, 0.118) * s, Palette.GOLD, Vector3.ONE, 6)


## He walks on two legs, in stolen trousers, and his cheeks are full of wind.
static func _big_bad_wolf(k: MeshKit) -> void:
	var fur := Color("6e6888")
	var light := Color("b8b2c8")
	for z: float in [1.0, -1.0]:
		k.part(1 if z > 0 else 2, 0.42).cone(0.11, 0.14, 0.42, Vector3(0, 0.23, 0.17 * z), Color("5a7ab0"), 8)
		k.ball(0.12, Vector3(0.07, 0.05, 0.17 * z), fur.darkened(0.2), Vector3(1.5, 0.5, 1), 7)
	k.part(0).ball(0.38, Vector3(0, 0.75, 0), fur, Vector3(0.95, 1.1, 1), 12)
	k.cone(0.34, 0.33, 0.24, Vector3(0, 0.52, 0), Color("5a7ab0"), 11)
	k.ball(0.3, Vector3(0.13, 0.78, 0), light, Vector3(0.9, 1.05, 0.85), 11)
	for z: float in [0.17, -0.17]:
		k.box(Vector3(0.05, 0.5, 0.06), Vector3(0.36, 0.76, z), Palette.PLAYERS[0], Vector3(0, 0, 0.14))
		k.ball(0.035, Vector3(0.38, 0.6, z), Palette.GOLD, Vector3.ONE, 6)
	k.ball(0.27, Vector3(0.08, 1.33, 0), fur, Vector3(1.05, 0.95, 1), 11)
	for z: float in [0.17, -0.17]:
		k.ball(0.15, Vector3(0.22, 1.25, z), light, Vector3(1, 0.95, 1), 8)  # cheeks, full
	k.cone(0.15, 0.08, 0.34, Vector3(0.44, 1.3, 0), light, 8, Vector3(0, 0, -PI / 2))
	k.ball(0.065, Vector3(0.62, 1.34, 0), Palette.INK, Vector3.ONE, 7)
	k.ball(0.045, Vector3(0.6, 1.22, 0), Color("c25a5a"), Vector3(0.7, 1, 1), 6)
	for z: float in [0.1, -0.1]:
		k.ball(0.05, Vector3(0.29, 1.45, z), Palette.GOLD, Vector3(0.8, 1, 1), 7)
		k.ball(0.022, Vector3(0.335, 1.45, z), Palette.INK, Vector3.ONE, 5)
		k.box(Vector3(0.03, 0.035, 0.13), Vector3(0.31, 1.52, z), fur.darkened(0.35), Vector3(signf(z) * 0.45, 0, 0))
		k.cone(0.09, 0.0, 0.3, Vector3(0.0, 1.66, z * 1.6), fur.darkened(0.12), 5, Vector3(signf(z) * 0.2, 0, 0))
	for z: float in [1.0, -1.0]:
		k.part(3 if z > 0 else 4, 0.98).cone(0.08, 0.11, 0.42, Vector3(0.05, 0.8, 0.39 * z), fur, 7, Vector3(0.25 * z, 0, -0.2))
		k.ball(0.11, Vector3(0.1, 0.57, 0.45 * z), fur.darkened(0.1), Vector3.ONE, 7)
		for i in 3:
			k.cone(0.022, 0.0, 0.1, Vector3(0.19, 0.53, 0.45 * z + (i - 1) * 0.06), Color.WHITE, 4, Vector3(0, 0, -PI / 2 - 0.4))
	k.part(0).ball(0.13, Vector3(-0.46, 0.62, 0), fur, Vector3(1.9, 1, 1), 8)
	k.ball(0.1, Vector3(-0.7, 0.68, 0), Palette.PAPER, Vector3(1.4, 1, 1), 7)


## Red planks, a big thatched roof, wool stuffed under the eaves.
static func _barn(k: MeshKit) -> void:
	var red := Color("c2604a")
	k.box(Vector3(0.94, 0.06, 0.84), Vector3(0, 0.03, 0), Palette.STONE_DARK)
	k.box(Vector3(0.8, 0.46, 0.66), Vector3(0, 0.29, 0), red)
	for x: float in [-0.4, 0.0, 0.4]:
		k.box(Vector3(0.045, 0.47, 0.69), Vector3(x, 0.29, 0), Palette.PAPER)
	k.roof(Vector3(0.78, 0.5, 0.98), Vector3(0, 0.77, 0), Palette.THATCH, Vector3(0, PI / 2, 0))
	k.box(Vector3(1.0, 0.05, 0.06), Vector3(0, 1.01, 0), Palette.WOOD_DARK)
	k.box(Vector3(0.34, 0.36, 0.03), Vector3(0, 0.24, 0.345), Palette.WOOD_DARK)
	for side: float in [1.0, -1.0]:
		k.box(Vector3(0.03, 0.42, 0.02), Vector3(0, 0.24, 0.365), Palette.PAPER, Vector3(0, 0, 0.75 * side))
	for i in 7:
		k.ball(0.055, Vector3(-0.3 + i * 0.1, 0.52, 0.34), Palette.WOOL, Vector3.ONE, 6)
	k.cone(0.09, 0.09, 0.3, Vector3(-0.42, 0.21, 0.36), Palette.STONE, 8)  # a churn
	k.box(Vector3(0.02, 0.5, 0.02), Vector3(0.44, 0.3, 0.36), Palette.WOOD, Vector3(0, 0, -0.15))  # and the crook
	k.box(Vector3(0.1, 0.02, 0.02), Vector3(0.44, 0.55, 0.36), Palette.WOOD)


## A pen with sheep looking over the fence, and a hut that grows.
static func _fold(k: MeshKit, level: int) -> void:
	k.box(Vector3(0.94, 0.03, 0.94), Vector3(0, 0.015, 0), Palette.LEAF_LIGHT)
	for i in 5:
		for side: float in [1.0, -1.0]:
			k.box(Vector3(0.035, 0.19, 0.035), Vector3(-0.45 + i * 0.225, 0.1, 0.45 * side), Palette.WOOD)
			k.box(Vector3(0.035, 0.19, 0.035), Vector3(0.45 * side, 0.1, -0.45 + i * 0.225), Palette.WOOD)
	for y: float in [0.08, 0.15]:
		for side: float in [1.0, -1.0]:
			k.box(Vector3(0.92, 0.022, 0.018), Vector3(0, y, 0.45 * side), Palette.WOOD.lightened(0.15))
			k.box(Vector3(0.018, 0.022, 0.92), Vector3(0.45 * side, y, 0), Palette.WOOD.lightened(0.15))
	k.box(Vector3(0.34, 0.22, 0.3), Vector3(-0.22, 0.13, -0.22), Color("c2604a"))
	k.roof(Vector3(0.36, 0.2, 0.42), Vector3(-0.22, 0.34, -0.22), Palette.THATCH, Vector3(0, PI / 2, 0))
	k.box(Vector3(0.12, 0.15, 0.02), Vector3(-0.22, 0.1, -0.065), Palette.INK)
	if level > 1:
		k.box(Vector3(0.24, 0.42, 0.24), Vector3(0.24, 0.22, -0.24), Palette.PAPER)
		k.roof(Vector3(0.28, 0.2, 0.32), Vector3(0.24, 0.53, -0.24), Color("c2604a"), Vector3(0, PI / 2, 0))
	if level > 2:
		k.cone(0.02, 0.02, 0.62, Vector3(-0.22, 0.66, -0.22), Palette.WOOD_DARK, 5)
		k.ball(0.13, Vector3(-0.22, 1.0, -0.22), Palette.WOOL, Vector3(1.3, 0.9, 1), 9)
		k.ball(0.06, Vector3(-0.04, 1.02, -0.22), Palette.INK, Vector3(1.2, 1, 0.9), 7)
		k.ball(0.035, Vector3(-0.24, 1.15, -0.22), Palette.EMBER, Vector3.ONE, 6)
	for i in 1 + level:
		var at := Vector3([-0.05, 0.25, 0.22, -0.28][i], 0.0, [0.2, 0.26, 0.02, 0.27][i])
		k.ball(0.095, at + Vector3(0, 0.14, 0), Palette.WOOL, Vector3(1.25, 0.95, 1), 9)
		k.ball(0.045, at + Vector3(0.13, 0.18, 0), Palette.INK, Vector3(1.2, 1, 0.85), 7)
		k.cone(0.008, 0.008, 0.09, at + Vector3(-0.02, 0.27, 0), Palette.WOOD_DARK, 4, Vector3(0, 0, 0.35))
		k.ball(0.022, at + Vector3(-0.04, 0.32, 0), Palette.EMBER, Vector3.ONE, 5)


## Where the flock grazes this round.
static func _meadow_flag(k: MeshKit) -> void:
	k.cone(0.02, 0.016, 0.95, Vector3(0, 0.47, 0), Palette.WOOD_DARK, 6)
	k.ball(0.035, Vector3(0, 0.96, 0), Palette.GOLD, Vector3.ONE, 7)
	k.box(Vector3(0.36, 0.24, 0.014), Vector3(0.19, 0.8, 0), Palette.LEAF)
	k.ball(0.07, Vector3(0.18, 0.8, 0.012), Palette.WOOL, Vector3(1.25, 0.9, 0.3), 9)
	k.ball(0.03, Vector3(0.27, 0.83, 0.014), Palette.INK, Vector3(1.1, 1, 0.4), 6)
	for i in 9:
		var a := i * TAU / 9
		k.ball(0.032, Vector3(cos(a) * 0.3, 0.05, sin(a) * 0.3), [Palette.WOOL, Palette.GOLD, Palette.PLAYERS[4]][i % 3], Vector3(1, 0.7, 1), 6)
		k.cone(0.008, 0.008, 0.05, Vector3(cos(a) * 0.3, 0.025, sin(a) * 0.3), Palette.LEAF, 4)


static func _daisies(k: MeshKit) -> void:
	for i in 6:
		var at := Vector3(cos(i * 2.1) * 0.16, 0, sin(i * 2.1) * 0.13) * (0.4 + i * 0.14)
		k.cone(0.008, 0.006, 0.09, at + Vector3(0, 0.045, 0), Palette.LEAF, 4)
		k.ball(0.034, at + Vector3(0, 0.095, 0), Color.WHITE, Vector3(1, 0.35, 1), 7)
		k.ball(0.015, at + Vector3(0, 0.107, 0), Palette.GOLD, Vector3(1, 0.7, 1), 5)


static func _wool_pile(k: MeshKit) -> void:
	for i in 6:
		k.ball(0.09, Vector3(cos(i * 1.05) * 0.11 * (i % 5 + 1) / 3.0, 0.07 + (i % 3) * 0.05, sin(i * 1.05) * 0.1), Palette.WOOL, Vector3(1.1, 0.9, 1), 7)
