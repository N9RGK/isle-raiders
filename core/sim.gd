class_name CoreSim
extends RefCounted
## The whole game, without any graphics, sound or network.
## In:  apply(player, command) and step().
## Out: meta() (slow-changing facts), units and boats (fast-changing), take_events() (things to show once).
## Only the host runs this. See docs/ARCHITECTURE.md.

const PREP := "prep"
const FIGHT := "fight"
const LULL := "lull"
const WON := "won"
const LOST := "lost"

var rules: Dictionary
var unit_specs: Dictionary
var building_specs: Dictionary
var waves: Array
var gear_specs: Dictionary
var cards: Dictionary  # data/training.json: what players may pick for their squads between waves
var gear := {}  # what the forge has made so far, item -> level. The whole team shares it.
var training := {}  # upgrade cards picked so far, card -> how often. The whole team shares these too.
var kinds: Array  # unit kind names; a kind's place in this list is its number on the network

var island: CoreIsland
var nav: CoreNav
var rng: CoreRng
var dt: float
var tick := 0
var phase := PREP
var wave := 0
var lull_left := 0.0
var players := {}  # id -> {id, name, color, supplies}
var units: Array[CoreUnit] = []
var squads: Array[CoreSquad] = []
var buildings := {}  # tile -> CoreBuilding
var boats: Array[Dictionary] = []
var meta_version := 1
## The Star Heart, a rare find that pays for one legendary upgrade: "none", "shore" or "found".
## Whoever picks it up, every player gets one of their own (players[id].hearts), so nobody races for it.
var relic := "none"
var relic_tile := -1

var endless := false
var votes := {}  # player -> "stay" or "sail"
var sail_away := false  # the vote was for a new island: the host starts one
var houses_lost := 0  # in the whole game
var _lost_this_wave := 0
var paused := false
var paused_by := -1  # who pressed pause
var _wave_foes := 1  # how many this wave brings, and how many are beaten so far
var _wave_kills := 0
var _wave_loot := 0  # supplies already paid out for them
## Empty in quickplay. In the campaign, what kind of battle this is: {kind: "trip" or "attack", island, title, story, danger, last}.
var trip := {}
var place := {}  # {name, maker} when someone made this island in the map maker
var _homes := {}  # what stands in for houses here: {kind, count, middle}
var _visits := {}  # wave -> {burns, beach}: the mother dragon flies over. burns -1: she has come to fight
var _mother: CoreUnit = null
var _glows: Array[Dictionary] = []  # ground that is about to burn, or is burning: {x, y, x2, y2, r, wait, t, damage}
var eggs_lost := 0
var _foe_scale := 1.0
var _boss_power := 1.0
var _gift := 0
var _siege := false
var captive := ""  # "" when there is nobody to rescue, else caged, walking or safe
var cage := -1
var _guards: Array = []
var _cage_time := 0.0  # how long he has been waiting this wave
var _cage_open := 0.0
var _cage_raid := 0.0
var _ring: Array[float] = []  # how far from the middle a ship can sail, all the way round
var _left := {}  # name -> {supplies, gear, hearts} of players who dropped out, in case they come back
var _purses := 0
var timber := {}  # the lumber camp's giant trees, see core/timber.gd
var _lane: Array[float] = []  # the way round for the players' own ships, see core/ship.gd
var _gliding := {}  # player -> how long their ship has been on her way in
var _ship_wait := {}  # player -> seconds until their ship at sea shoots again
var _fort_wait := 0.0
var _kraken_rests := 0  # until this tick the team's krakens take no other boat
var _peek := 3.0  # seconds until the team's own kraken looks out of the water
var _coming := 0  # how many are on their way here together. Until the first wave we leave room for them all
var _luck_used := 0
var _events: Array[Dictionary] = []
var _next_id := 1
var _fell: Array = []  # when our last few fell to a blow that hit a crowd, see _may_fall
var _pending_boats: Array[Dictionary] = []
var _hits: Array[Dictionary] = []
var _buckets: Array = []
var _fires: Array[Dictionary] = []
var _sheep_field_until := 0
var lawn := {}  # the giant's lawn: {boulders: {"row:side": true} already rolled, ...}, see core/lawn.gd
var rising: Array[Dictionary] = []  # graves that shake, and who is below
var _only_row := -1  # while set, _nearest looks at this row only
var giant: CoreUnit = null
var _giant_visits := {}  # wave -> {leaves, stays}, or {} when he fights to the end
var _volleys := {}  # wave -> how many times boulders come over the hill
var hunt := {}  # the atoll: how far the kraken has been driven, see core/kraken.gd
var kraken: CoreUnit = null
var grabs := 0  # boats the team's own krakens will still take this round
var held := false
var works: Array = []  # the old keep: what can be rebuilt, see core/oldkeep.gd
var burrows := {}  # bunny squad -> [tile, tile]
var doors: Array = []  # magic doors that stand here: [[tile, tile]]
var _fox_waves: Array = []
var _brambles := {}  # wave -> how many creep ashore
var volleys := 0
var volley_wait := 0.0
var grail := {}  # King Arthur and the Black Baron, see core/grail.gd
var flock := {}  # sheep island: where they graze, see core/flock.gd
var sheep_wait := {}  # player -> seconds until their sheep farm sends the next one
var _quiet: Array[CoreUnit] = []  # hushers: no tower near them makes a sound


## data: {rules, units, buildings, waves}, parsed from the files in data/.
## setup, all optional, for the campaign (made by CoreCampaign): trip, island, size, buildings [{kind, tile}], villagers (a unit
## kind), bosses ({wave: kind}), boss_power, villager_tile, place (see CoreMap.setup), waves (which ones, counted from 1, or whole ones), homes ({kind, count, middle}: eggs instead of houses), visits (see _visits), look (what the island looks like, data/looks.json), scale (more or fewer raiders), fierce (each raider tougher and harder hitting, so a hard island needs no hordes), supplies (extra for everyone at the start), siege (true: anyone may build trebuchets here), extras ([kind]: buildings that stand near the houses from the start), captive ({guards: [{kind, count}]}: somebody to break out in the first wave). homes may also have shore (on the beach) and grows (the waves after which
## it becomes the next thing in line, such as ship_frame1 to ship_frame2).
func _init(data: Dictionary, seed_value: int, setup := {}) -> void:
	rules = data.rules
	unit_specs = data.units
	building_specs = data.buildings
	waves = data.waves.slice(0, int(rules.quick_waves))
	gear_specs = data.gear
	cards = data.training
	kinds = unit_specs.keys()
	dt = 1.0 / float(rules.tick_rate)
	trip = setup.get("trip", {})
	place = setup.get("place", {})
	_foe_scale = float(setup.get("scale", 1.0))
	_gift = int(setup.get("supplies", 0))
	_siege = setup.get("siege", false)
	_coming = clampi(int(setup.get("coming", 0)), 0, int(rules.max_players))
	if setup.has("waves"):
		waves = setup.waves.map(func(n: Variant) -> Array: return n if n is Array else data.waves[int(n) - 1])
	_homes = setup.get("homes", {"kind": "house", "count": 0})
	_visits = setup.get("visits", {})
	# Bosses come after the rest of their wave has landed. {"5": "rat_king"}: in the fifth wave.
	var bosses: Dictionary = setup.get("bosses", rules.quick_bosses if trip.is_empty() else {})
	_boss_power = float(setup.get("boss_power", rules.quick_boss_power if trip.is_empty() else 1.0))
	waves = waves.duplicate()
	for n: String in bosses:
		if int(n) <= waves.size():
			var last_boat: float = waves[int(n) - 1].map(func(g: Dictionary) -> float: return float(g.delay)).max()
			waves[int(n) - 1] = waves[int(n) - 1] + [{"kind": bosses[n], "count": 1, "delay": last_boat + 6.0}]
	_make_fierce(float(setup.get("fierce", 1.0)))
	_giant_visits = setup.get("giant", {})
	_volleys = setup.get("volleys", {})
	_fox_waves = setup.get("fox", [])
	_brambles = setup.get("brambles", {})
	if setup.has("lawn"):
		setup = setup.merged({"island": CoreLawn.make_island(int(rules.island_size), seed_value, setup.lawn.clutter)})
	if setup.has("kraken"):
		setup = setup.merged({"island": CoreKraken.make_island(int(setup.size), seed_value)})
	if setup.get("oldkeep", false):
		setup = setup.merged({"island": CoreOldKeep.make_island(int(rules.island_size), seed_value)})
	if int(setup.get("grail", {}).get("part", 1)) > 1:
		setup = setup.merged({"island": CoreGrail.make_island(int(setup.size), seed_value, int(setup.grail.part), CoreGrail.gates_for(_coming))})
	island = setup.island if setup.has("island") else CoreIsland.generate(int(setup.get("size", rules.island_size)), seed_value, true, setup.get("cliffs", false))
	if setup.has("look"):
		island.look = str(setup.look)
	nav = CoreNav.new(island)
	rng = CoreRng.new(seed_value + 7919)
	_buckets.resize(island.level.size())
	_rebuild_buckets()
	if setup.has("lawn"):
		CoreLawn.begin(self, setup.lawn)
	elif setup.get("oldkeep", false):
		CoreOldKeep.begin(self)
	elif int(setup.get("grail", {}).get("part", 1)) > 1:
		CoreGrail.begin(self, setup.grail)
	elif setup.has("buildings"):
		for b: Dictionary in setup.buildings:
			_add_building(str(b.kind), int(b.tile))
	else:
		_place_houses()
	if setup.has("kraken"):
		CoreKraken.begin(self, setup.kraken)
	for kind: String in setup.get("extras", []):
		_place_extra(kind)
	_place_doors(int(setup.get("doors", 0)))
	if setup.has("flock"):
		_rebuild_buckets()
		CoreFlock.begin(self, setup.flock)
	if setup.has("captive"):
		_guards = setup.captive.guards
		_place_cage("raider_fort" if setup.captive.get("fort", false) else "cage")
	if setup.has("timber"):
		CoreTimber.begin(self, setup.timber)
	if int(setup.get("grail", {}).get("part", 0)) == 1:
		_rebuild_buckets()
		CoreGrail.begin(self, setup.grail)
	if setup.has("villagers"):
		_add_squad(-1, str(setup.villagers), int(setup.get("villager_tile", -1)))
		squads[-1].villagers = true
	_rebuild_buckets()


## Every kind of raider coming to this island hits harder and, bosses aside (see boss_power), takes more to beat.
func _make_fierce(by: float) -> void:
	if is_equal_approx(by, 1.0):
		return
	unit_specs = unit_specs.duplicate()
	var coming := {}
	for groups: Array in waves:
		for g: Dictionary in groups:
			coming[g.kind] = true
			var next: String = g.kind  # what it turns into, or falls apart into
			while unit_specs[next].has("splits") or unit_specs[next].has("sneaks"):
				next = str(unit_specs[next].splits.kind) if unit_specs[next].has("splits") else str(unit_specs[next].sneaks)
				coming[next] = true
	for kind: String in coming:
		var spec: Dictionary = unit_specs[kind].duplicate()
		spec.damage = float(spec.damage) * by
		if not spec.has("boss"):
			spec.hp = float(spec.hp) * by
		unit_specs[kind] = spec


## Call when done with a game: units, squads and targets point at each other, which would leak.
func dispose() -> void:
	for u in units:
		u.target = null
		u.chase = null
		u.squad = null
	for s in squads:
		s.members.clear()
	for b: CoreBuilding in buildings.values():
		b.targets.clear()
	_hits.clear()
	_fires.clear()
	_mother = null
	giant = null
	kraken = null
	units.clear()


# ---------------------------------------------------------------- players and commands

## wish is the color they would like. If a friend has it, they get the first free one.
## perks: what a campaign player brings from home, see _fair_perks.
func add_player(id: int, player_name: String, wish := -1, perks := {}) -> void:
	if players.has(id):
		return
	var used: Array = players.values().map(func(p: Dictionary) -> int: return p.color)
	var color := wish if wish >= 0 and wish < int(rules.player_colors) and not used.has(wish) else 0
	while used.has(color):
		color += 1
	var short_name := player_name.substr(0, 16)
	# Someone who dropped out gets their things back. New purses run out, so leaving and rejoining earns nothing.
	var purse := int(rules.start_supplies) if _purses < int(rules.max_players) else 0
	var old: Dictionary = _left.get(short_name, {})
	if old.is_empty():
		_purses += 1
	var brings := _fair_perks(perks)
	players[id] = {"id": id, "perks": brings, "name": short_name, "color": color, "supplies": old.get("supplies", purse + int(brings.supplies) + _gift),
		"gear": gear, "training": training, "offer": old.get("offer", []), "hands": old.get("hands", []), "hearts": old.get("hearts", 1 if relic == "found" else 0),
		"score": old.get("score", 0), "builds": old.get("builds", 0 if works.is_empty() else 2), "house": old.get("house", -1)}  # house: where their flag flies, just for fun
	_left.erase(short_name)
	# Someone who dropped out finds every squad they had. Nobody else is given them, or there would be nothing to come back to.
	var given := 0
	for s in squads:
		if s.owner == -1 and s.was == short_name:
			s.owner = id
			given += 1
	players[id].reserve = old.get("reserve", brings.squads.duplicate(true))  # on the boat: they come ashore as soon as there is room
	# A ship of your own sails round until you say where to land. On your own island you are ashore already.
	var sails: bool = not brings.ship.is_empty() and trip.get("kind") != "home" and int(trip.get("owner", -1)) != id
	players[id].ship = old.get("ship", "sailing" if sails else "")
	players[id].ashore = old.get("ashore", not sails)  # whether their squads have come ashore. The ship may sail again without them
	players[id].hull = old.get("hull", 1.0)
	players[id].berth = old.get("berth", -1)
	players[id].horns = old.get("horns", 1)  # foghorns they may still build. One more each round (Dan, 2026-12-25)
	players[id].course = old.get("course", 0.0)
	if players[id].ship == "landed" and buildings.has(players[id].berth):
		buildings[players[id].berth].owner = id
	if players[id].ship in ["sailing", "landing"]:
		CoreShip.set_off(self, id, -1)
		if not _can_ever_land():
			_land_anywhere(id)
		return
	_come_ashore(id, given, -1)
	meta_version += 1


## The squads you start with. given: how many you lead already. near: where, or -1 for beside a house.
func _come_ashore(id: int, given: int, near: int) -> void:
	# With five or six players everyone leads one squad; take turns so both kinds turn up.
	var brings: Dictionary = players[id].perks
	var start := mini(maxi(rules.start_squads.size(), brings.squads.size()), squad_cap())
	var picks: Array = brings.picks
	for i in range(given, start):
		if not players[id].reserve.is_empty():
			var who: Dictionary = players[id].reserve.pop_front()
			_add_squad(id, who.kind, near, who)
			continue
		# in the campaign, a lone squad is the first one you picked
		_add_squad(id, picks[(i + (players.size() - 1 if start == 1 and trip.is_empty() else 0)) % picks.size()], near)


## My ship turns for a beach and glides in, see CoreShip.step.
func _cmd_land(player: int, tile: int) -> String:
	if players[player].ship != "sailing":
		return "you are ashore already"
	if not island.landings.any(func(l: Array) -> bool: return l[0] == tile):
		return "a ship needs a beach"
	var why := why_not_build(tile, CoreShip.kind_of(int(players[player].perks.ship.get("size", 1))))
	if why != "":
		return why
	if players.values().any(func(p: Dictionary) -> bool: return p.ship == "landing" and int(p.berth) == tile):
		return "another ship is landing there"
	players[player].ship = "landing"
	players[player].berth = tile
	_gliding[player] = 0.0
	meta_version += 1
	return ""


## She is pulled up on the beach, and stays there as a tower until she sets sail again. The first time, your squads come ashore beside her.
func _put_ashore(player: int, tile: int) -> String:
	if not island.landings.any(func(l: Array) -> bool: return l[0] == tile):
		return "a ship needs a beach"
	var kind := CoreShip.kind_of(int(players[player].perks.ship.get("size", 1)))
	var why := why_not_build(tile, kind)
	if why != "" and why != "enemies in the way":  # she is not turning back now
		return why
	players[player].ship = "landed"
	players[player].berth = tile
	for s in squads:
		if s.tile == tile:
			s.tile = _free_tile_near(tile)
	_add_building(kind, tile)
	buildings[tile].owner = player
	buildings[tile].hp = buildings[tile].max_hp * maxf(0.1, float(players[player].hull))
	if not players[player].ashore:
		players[player].ashore = true
		_come_ashore(player, squads_of(player).size(), tile)
	_events.append({"e": "ashore", "tile": tile, "by": player})
	meta_version += 1
	return ""


## A ship lands where her captain says and nowhere else, however long that takes (Dan, 2026-12-25). Only when there is no beach left at all...
func _can_ever_land() -> bool:
	return island.landings.any(func(l: Array) -> bool: return not buildings.has(l[0]) and (island.lawn.is_empty() or CoreLawn.why_not_build(island, l[0]) == ""))


## ...do the squads come ashore without her.
func _land_anywhere(player: int) -> void:
	var home := _some_house()
	var spots: Array = island.landings.map(func(l: Array) -> int: return l[0])
	spots.sort_custom(func(a: int, b: int) -> bool: return _far(a, home) < _far(b, home) or (_far(a, home) == _far(b, home) and a < b))
	for t: int in spots:
		if t != home and _put_ashore(player, t) == "":
			return
	if players[player].ashore:  # they are fighting already, and she sails on
		return
	players[player].ship = "landed"
	players[player].ashore = true
	_come_ashore(player, squads_of(player).size(), -1)
	meta_version += 1


func _far(a: int, b: int) -> int:
	return absi(a % island.size - b % island.size) + absi(a / island.size - b / island.size)


## Perks arrive from other computers, so only known things within bounds count, and only in the campaign:
## squads (what is on the boat: [{sid, name, kind, level, deeds}]), picks (two unit kinds to hire from), supplies (extra to start with),
## soldiers (extra in each squad), sky and cloaks (gear from the dragon quest). A squad with a dragon {name, grown} rides it, and one with
## crew: true brings catapults. siege: the engineer is theirs, so everyone may build trebuchets. ship: {name}.
func _fair_perks(perks: Dictionary) -> Dictionary:
	var out := {"picks": rules.start_squads.duplicate(), "supplies": 0, "soldiers": 0, "squads": [], "sky": false, "cloaks": false, "boots": false, "paw": false, "lantern": false, "kraken": {}, "siege": false, "ship": {}, "fold": 0, "knows": gated()}
	if trip.is_empty():
		return out
	var picks: Array = perks.picks if perks.get("picks") is Array else []
	picks = picks.filter(func(k: Variant) -> bool: return k is String and unit_specs.get(k, {}).has("name") and not unit_specs[k].get("special", false))
	if picks.size() == 2:
		out.picks = picks
	out.supplies = clampi(_whole(perks.get("supplies")), 0, 20)
	out.soldiers = clampi(_whole(perks.get("soldiers")), 0, 4)
	if perks.get("squads") is Array:
		for s: Variant in perks.squads.slice(0, int(rules.most_on_boat)):
			if s is Dictionary and s.get("kind") is String and unit_specs.get(s.kind, {}).has("name") and (not unit_specs[s.kind].get("special", false) or (s.kind == "my_giant" and not out.squads.any(func(o: Dictionary) -> bool: return o.kind == "my_giant"))):
				out.squads.append({"sid": clampi(_whole(s.get("sid")), 1, 9999), "name": str(s.get("name", "")).left(14), "kind": s.kind,
					"level": clampi(_whole(s.get("level")), 1, rules.rank_deeds.size() + 1), "deeds": clampi(_whole(s.get("deeds")), 0, 99999)})
				if s.get("dragon") is Dictionary and not out.squads.any(func(o: Dictionary) -> bool: return o.has("dragon")):  # this one rides, all battle long
					out.squads[-1].dragon = {"name": str(s.dragon.get("name", "")).left(14), "grown": clampi(_whole(s.dragon.get("grown")), 0, rules.dragon_grows.size() - 1), "auto": s.dragon.get("auto") != false}
				elif s.get("crew") == true:  # this one brings catapults
					out.squads[-1].crew = true
				elif s.get("ram") == true:  # or battering rams
					out.squads[-1].ram = true
				if s.get("animal") is String and unit_specs.get(s.animal, {}).has("pack"):
					out.squads[-1].animal = s.animal
					out.squads[-1].wild = s.get("wild") == true  # comes along as an animal
	out.siege = perks.get("siege") == true
	out.banner = perks.get("banner") == true
	out.shield = perks.get("shield") == true
	out.fold = clampi(_whole(perks.get("fold")), 0, rules.fold_seconds.size())
	if perks.get("knows") is Array:
		out.knows = gated().filter(func(k: String) -> bool: return k in perks.knows)
	if perks.get("ship") is Dictionary and not perks.ship.is_empty():
		out.ship = {"name": str(perks.ship.get("name", "")).left(16), "size": clampi(_whole(perks.ship.get("size", 1)), 1, 3)}
	out.sky = perks.get("sky") == true
	if perks.get("kraken") is Dictionary and not perks.kraken.is_empty():
		out.kraken = {"name": str(perks.kraken.get("name", "")).left(14), "grown": clampi(_whole(perks.kraken.get("grown")), 0, 4)}
	out.boots = perks.get("boots") == true
	out.paw = perks.get("paw") == true
	if perks.get("animals") is Array:
		out.animals = unit_specs.keys().filter(func(k: String) -> bool: return unit_specs[k].has("pack") and k in perks.animals)
	out.lantern = perks.get("lantern") == true
	out.cloaks = perks.get("cloaks") == true
	return out


## Buildings that have to be learned in the campaign, one after the other.
func gated() -> Array:
	return building_specs.keys().filter(func(k: String) -> bool: return building_specs[k].has("learn"))


## What one player has learned, the whole team can build. A quick game has everything.
func knows(kind: String) -> bool:
	return not building_specs[kind].has("learn") or players.is_empty() or players.values().any(func(p: Dictionary) -> bool: return kind in p.perks.knows)


## Most squads on the island, all players together. A late joiner always gets the usual start (two
## squads, or one with five or more players), and nobody gives one up; this only stops further hiring.
func island_cap() -> int:
	return int(rules.island_squads) + (players.size() if island.size >= int(rules.large_island) else 0)


## Most squads one player may lead: fewer each as more people play, one extra on a large island.
func squad_cap() -> int:
	var caps: Array = rules.squad_caps
	var cap := int(caps[clampi(maxi(players.size(), _coming if phase == PREP else 0) - 1, 0, caps.size() - 1)])
	return cap + (int(rules.large_island_extra_squads) if island.size >= int(rules.large_island) else 0)


func squads_of(player: int) -> Array[CoreSquad]:
	return squads.filter(func(s: CoreSquad) -> bool: return s.owner == player)


func _cmd_recruit(player: int) -> String:
	if phase == WON or phase == LOST:
		return "game over"
	if not players[player].ashore:
		return "land your ship first"
	var own := squads_of(player)
	if own.size() >= squad_cap():
		return "that's all the squads you can lead"
	if phase != PREP and squads.size() >= island_cap():
		return "the island is full of squads"
	if not players[player].reserve.is_empty():  # your own squad, waiting on the boat, comes ashore for nothing
		var who: Dictionary = players[player].reserve.pop_front()
		_add_squad(player, who.kind, -1, who)
		_events.append({"e": "recruit", "tile": squads[-1].tile if squads[-1].tile >= 0 else _some_house()})
		meta_version += 1
		return ""
	if players[player].supplies < int(rules.recruit_cost):
		return "not enough supplies"
	players[player].supplies -= int(rules.recruit_cost)
	# Whichever kind you have fewer of.
	var pick := ""
	var fewest := 99
	for kind: String in players[player].perks.picks:
		var n := own.filter(func(s: CoreSquad) -> bool: return s.kind == kind).size()
		if n < fewest:
			fewest = n
			pick = kind
	_add_squad(player, pick)
	var tile := squads[-1].tile
	_events.append({"e": "recruit", "tile": tile})
	meta_version += 1
	return ""


## Supplies for calling the next wave before its time: the more seconds left, the more it pays.
func early_bonus() -> int:
	return ceili(lull_left / float(rules.lull_seconds) * float(rules.early_wave_bonus)) if phase == LULL else 0


func sell_value(b: CoreBuilding) -> int:
	return floori(b.spent * float(rules.sell_share) * b.hp / b.max_hp)


## Anyone may sell any building, but the supplies go to whoever built it, so selling a friend's tower earns nothing.
## If the builder has left, the seller gets them. Houses are not for sale.
func _cmd_sell(player: int, tile: int) -> String:
	if phase == WON or phase == LOST:
		return "game over"
	if not buildings.has(tile):
		return "nothing here to sell"
	var b: CoreBuilding = buildings[tile]
	if b.spec.family == "house":
		return "houses are not for sale"
	if b.spec.get("home", false):
		return "that belongs to the island"
	var paid := b.owner if players.has(b.owner) else player
	players[paid].supplies += sell_value(b)
	buildings.erase(tile)
	_events.append({"e": "sold", "tile": tile, "kind": b.kind, "by": player, "to": paid, "pay": sell_value(b)})
	_buildings_changed()
	return ""


## Flies your flag on a house, just for fun: it changes no score and no pay. Any number of players may share one.
func _cmd_claim(player: int, tile: int) -> String:
	if phase == WON or phase == LOST:
		return "game over"
	if not buildings.has(tile) or buildings[tile].spec.family != "house":
		return "that's not a house"
	if trip.get("kind", "") == "attack":
		return "everyone guards the hall"
	var me: Dictionary = players[player]
	if me.house == tile:
		return "it's already yours"
	me.house = tile
	_events.append({"e": "claimed", "tile": tile})
	meta_version += 1
	return ""


func _some_house() -> int:
	for t: int in buildings:
		if buildings[t].spec.family == "house":
			return t
	return island.landings[0][0]


## After a win: stay on this island or sail to a new one. More than half decides, so no one player drags the rest along.
## Once the group has stayed, or lost, anyone may call for a new island at any time.
func _cmd_vote(player: int, wish: String) -> String:
	if not trip.is_empty():
		return "not now"  # an expedition ends by sailing home
	if wish != "stay" and wish != "sail":
		return "stay or sail?"
	if phase != WON and (wish == "stay" or not (endless or phase == LOST)):
		return "not now"
	if votes.get(player, "") == wish:
		votes.erase(player)  # tapping again takes it back
	else:
		votes[player] = wish
	meta_version += 1
	_count_votes()
	return ""


func votes_for(wish: String) -> int:
	return votes.values().count(wish)


func _count_votes() -> void:
	var enough := players.size() / 2 + 1
	var everyone := votes.size() >= players.size() and not players.is_empty()
	if votes_for("sail") >= enough or (phase == WON and everyone and votes_for("stay") < enough):  # a tie sails on
		votes.clear()
		sail_away = true
	elif votes_for("stay") >= enough:
		votes.clear()
		endless = true
		phase = LULL
		lull_left = float(rules.lull_seconds)
	meta_version += 1


func reinforce_cost(s: CoreSquad) -> int:
	if unit_specs[s.kind].has("pack"):
		return maxi(1, roundi(5.0 / float(unit_specs[s.kind].pack)))
	return int(rules.dragon_return_cost if s.kind in ["dragon", "my_giant"] and s.members.is_empty() else 1 if s.kind == "my_giant" else (rules.catapult_cost if s.kind in ["catapult", "my_ram"] else rules.reinforce_cost))


## Fills a squad up again, one supply for each soldier. Works for a fallen squad too, which comes back beside a house.
## Anyone may pay, so friends can bring each other back.
func _cmd_reinforce(player: int, squad_id: int) -> String:
	if phase == WON or phase == LOST:
		return "game over"
	var s := squad_by_id(squad_id)
	if s == null:
		return "no such squad"
	var missing := squad_size(s) - s.members.size()
	if missing <= 0 and s.kind == "my_giant" and s.members[0].hp < s.members[0].max_hp - 1.0:  # a snack
		if not _beside(s.tile, func(k: String) -> bool: return building_specs[k].family == "house"):
			return "take him to a house for a snack"
		var bite := s.members[0].max_hp * float(rules.giant_snack)
		var bites := mini(ceili((s.members[0].max_hp - s.members[0].hp) / bite), int(players[player].supplies))
		if bites <= 0:
			return "not enough supplies"
		players[player].supplies -= bites
		s.members[0].hp = minf(s.members[0].max_hp, s.members[0].hp + bites * bite)
		_events.append({"e": "recruit", "tile": s.tile})
		meta_version += 1
		return ""
	if missing <= 0:
		return "that squad is full"
	var cost := reinforce_cost(s)
	var afford := mini(missing, int(players[player].supplies) / cost)
	if afford <= 0:
		return "not enough supplies"
	players[player].supplies -= afford * cost
	_bring_back(s, afford)
	return ""


## Up to this many soldiers join a squad again. A fallen one comes back beside a house.
func _bring_back(s: CoreSquad, afford: int) -> void:
	afford = mini(afford, squad_size(s) - s.members.size())
	if afford <= 0:
		return
	for m in s.members:
		m.fleeing = false
	if s.members.is_empty():
		var house := -1
		for t: int in buildings:
			if buildings[t].spec.family == "house":
				house = t
		var from: int = house if house >= 0 else island.landings[0][0]
		s.tile = -1 if s.kind == "dragon" else _free_tile_near(from)
		if s.kind == "dragon":
			s.goal_x = -1.0
			_add_member(s, island.center_x(from), island.center_y(from))
			afford = 0
	for i in afford:
		_add_member(s, island.center_x(s.tile), island.center_y(s.tile))
	_events.append({"e": "recruit", "tile": s.tile if s.tile >= 0 else island.tile_at(s.members[0].x, s.members[0].y)})
	meta_version += 1


func remove_player(id: int) -> void:
	if not players.has(id):
		return
	var gone := str(players[id].name)
	_left[gone] = players[id].duplicate(true)
	_gliding.erase(id)
	players.erase(id)
	for s in squads:
		if s.owner == id:
			s.owner = -1
			s.was = gone
	votes.erase(id)
	if not votes.is_empty():
		_count_votes()
	meta_version += 1


## Runs a player's command. Returns "" or a short reason it was refused.
## Commands come from other computers, so nothing in them is trusted.
func apply(player: int, cmd: Dictionary) -> String:
	if not players.has(player):
		return "no player"
	match str(cmd.get("c", "")):
		"move":
			return _cmd_move(player, _whole(cmd.get("squad")), _whole(cmd.get("tile")))
		"build":
			return _cmd_build(player, str(cmd.get("kind", "")), _whole(cmd.get("tile")))
		"sheep":
			return _cmd_sheep(player, _whole(cmd.get("tile")))
		"recruit":
			return _cmd_recruit(player)
		"sell":
			return _cmd_sell(player, _whole(cmd.get("tile")))
		"claim":
			return _cmd_claim(player, _whole(cmd.get("tile")))
		"repair":
			return _cmd_repair(player, _whole(cmd.get("tile")))
		"reinforce":
			return _cmd_reinforce(player, _whole(cmd.get("squad")))
		"vote":
			return _cmd_vote(player, str(cmd.get("for", "")))
		"upgrade":
			return _cmd_upgrade(player, _whole(cmd.get("tile")), str(cmd.get("kind", "")))
		"card":
			return _cmd_card(player, str(cmd.get("card", "")))
		"gear":
			return _cmd_gear(player, str(cmd.get("item", "")))
		"land":
			return _cmd_land(player, _whole(cmd.get("tile")))
		"cast_off":
			return CoreShip.cast_off(self, player)
		"auto":
			return _cmd_auto(player, _whole(cmd.get("squad")), cmd.get("on") == true)
		"shift":
			var s := squad_by_id(_whole(cmd.get("squad")))
			if phase == WON or phase == LOST:
				return "game over"
			if s == null or s.owner != player:
				return "not your squad"
			return CoreAnimals.order(self, s, str(cmd.get("into", "")))
		"rebuild":
			return CoreOldKeep.order(self, player, _whole(cmd.get("tile")))
		"stomp":
			var s := squad_by_id(_whole(cmd.get("squad")))
			if s == null or s.kind != "my_giant" or (s.owner != player and s.owner != -1):
				return "that one doesn't belong to you"
			return CoreGiant.order_stomp(self, s)
		"color":
			return _cmd_color(player, _whole(cmd.get("color")))
		"pause":
			if phase == WON or phase == LOST:
				return "game over"
			paused = not paused
			paused_by = player
			meta_version += 1
			return ""
		"next_wave":
			if paused:
				return "the game is paused"
			if phase != PREP and phase != LULL:
				return "not now"
			if early_bonus() > 0:  # brave enough to call them in: everyone gets paid
				var extra := early_bonus()
				for p: Dictionary in players.values():
					p.supplies += extra
				_events.append({"e": "early", "pay": extra})
			_start_wave()
			return ""
	return "unknown command"


func _cmd_color(player: int, color: int) -> String:
	if color < 0 or color >= int(rules.player_colors):
		return "no such color"
	for p: Dictionary in players.values():
		if p.color == color and p.id != player:
			return "%s already has that color" % p.name
	players[player].color = color
	meta_version += 1
	return ""


## Beating raiders pays at once, so there is something to spend while the fight is on. A whole wave pays every
## player kill_supplies, however many raiders it has, a supply at a time as they fall.
func _pay_for_kill(u: CoreUnit) -> void:
	_pay_for_kills(1, u.x, u.y)


## Everyone aboard is beaten at once: they pay like raiders on land, with something extra for the boat, and every squad learns from it.
func boat_beaten(boat: Dictionary) -> void:
	for p: Dictionary in players.values():
		p.score += int(rules.sunk_score)
	for s in squads:
		if not s.members.is_empty():
			_did_well(s, int(rules.level_for_boat))
	_pay_for_kills(int(boat.count), boat.x, boat.y, int(rules.sunk_supplies))


func _pay_for_kills(count: int, x: float, y: float, extra := 0) -> void:
	_wave_kills += count
	var most := int(rules.kill_supplies) + roundi(card_power("bounty"))
	var earned := mini(most, most * _wave_kills / maxi(1, _wave_foes))
	var pay := maxi(0, earned - _wave_loot) + extra
	if pay <= 0:
		return
	for p: Dictionary in players.values():
		p.supplies += pay
	_events.append({"e": "loot", "x": x, "y": y, "pay": pay})
	_wave_loot = maxi(_wave_loot, earned)
	meta_version += 1


func _whole(v: Variant) -> int:
	if v is int:
		return v
	if v is float and is_finite(v) and absf(v) < 1e9:
		return int(v)
	return -1


## A dragon may choose its own FOOMs, or wait to be told. Its small puffs go on either way: they don't use up the big one.
func _cmd_auto(player: int, squad_id: int, on: bool) -> String:
	var s := squad_by_id(squad_id)
	if s == null or not s.kind in ["dragon", "my_giant"] or (s.owner != player and s.owner != -1):
		return "that one doesn't belong to you"
	s.auto = on
	s.idle = 0.0
	meta_version += 1
	return ""


func _cmd_move(player: int, squad_id: int, tile: int) -> String:
	var squad := squad_by_id(squad_id)
	if squad == null or (squad.owner != player and squad.owner != -1):
		return "not your squad"
	if squad.kind == "dragon":
		return _cmd_foom(squad, tile)
	if not island.lawn.is_empty() and tile >= 0 and not tile / island.size in island.lawn.rows:
		return "stand in one of the rows"
	if not can_stand(tile):
		return "can't stand there"
	if squad.members.is_empty() or squad.members[0].fleeing:
		return "that squad has fallen"
	var lead := squad.members[0]
	var from := island.tile_at(lead.x, lead.y)
	if from != tile and not squad.kind in ["my_giant", "owl"] and nav.field_to("t%d" % tile, [tile], true)[from] < 0:
		return "they can't get there: open a gate or sell a wall"
	# Two players may stand together. Three squads in one place is a crowd.
	var here := squads.filter(func(o: CoreSquad) -> bool:
		return o != squad and o.tile == tile and not o.members.is_empty())
	for other: CoreSquad in here:
		if other.owner == squad.owner:
			other.tile = squad.tile  # your own two squads swap places
			squad.tile = tile
			meta_version += 1
			return ""
	if here.size() >= 2:
		return "two squads are there already"
	squad.tile = tile
	if squad.kind == "bunny":
		CoreAnimals.burrow(self, squad, from, tile)
	meta_version += 1
	return ""


func _cmd_foom(squad: CoreSquad, tile: int) -> String:
	if tile < 0 or tile >= island.level.size():
		return "pick a spot on the island"
	if squad.members.is_empty():
		return "your dragon has fallen"
	if squad.wait > 0.0 or squad.goal_x >= 0.0:
		return "your dragon is catching its breath"
	squad.goal_x = island.center_x(tile)
	squad.goal_y = island.center_y(tile)
	return ""


## Mending in the middle of a fight costs more, so looking after the village between waves pays off.
func repair_rate() -> float:
	return float(rules.repair_hp_per_supply) * (float(rules.repair_in_fight) if phase == FIGHT else 1.0)


func repair_cost(b: CoreBuilding) -> int:
	if b.spec.has("replant"):  # crops can be sown again
		return ceili((b.max_hp - b.hp) / _egg_worth(b) - 0.05) * int(b.spec.replant)
	return 0 if b.spec.has("eggs") else ceili((b.max_hp - b.hp) / repair_rate() - 0.05)  # nobody can mend a stolen egg


## Mends as much as you can afford, at any time.
func _cmd_repair(player: int, tile: int) -> String:
	if phase == WON or phase == LOST:
		return "game over"
	if not buildings.has(tile):
		return "nothing here to repair"
	var b: CoreBuilding = buildings[tile]
	var cost := repair_cost(b)
	if cost <= 0:
		return "good as new already"
	var pay := mini(cost, int(players[player].supplies))
	if pay <= 0:
		return "not enough supplies"
	players[player].supplies -= pay
	if b.spec.has("replant"):
		var sown := pay / int(b.spec.replant)
		if sown < 1:
			players[player].supplies += pay
			return "not enough supplies"
		players[player].supplies += pay - sown * int(b.spec.replant)
		b.hp = minf(b.max_hp, b.hp + sown * _egg_worth(b))
		nav.forget("house")
	else:
		b.hp = minf(b.max_hp, b.hp + pay * repair_rate()) if pay < cost else b.max_hp
	_events.append({"e": "repaired", "tile": tile})
	meta_version += 1
	return ""


func can_stand(tile: int) -> bool:
	return tile >= 0 and tile < island.level.size() and island.level[tile] > 0 and not buildings.has(tile) and not CoreLawn.is_mound(island, tile)


func _cmd_build(player: int, kind: String, tile: int) -> String:
	if phase == WON or phase == LOST:
		return "game over"
	var spec: Dictionary = building_specs.get(kind, {})
	if not spec.get("buildable", false) and not (spec.get("family", "") == "garden" and not island.lawn.is_empty()) and not (spec.get("family", "") == "horn" and not island.pools.is_empty()):
		return "unknown building"
	if not knows(kind):
		return "nobody here knows how to build that yet"
	if players[player].supplies < int(spec.cost):
		return "not enough supplies"
	if spec.get("family", "") == "horn" and int(players[player].horns) < 1:
		return "one foghorn each round"
	var why := why_not_build(tile, kind)
	if why != "":
		return why
	if spec.get("family", "") == "horn":
		players[player].horns -= 1
	players[player].supplies -= int(spec.cost)
	_add_building(kind, tile)
	buildings[tile].owner = player
	buildings[tile].spent = int(spec.cost)
	_events.append({"e": "built", "tile": tile, "kind": kind})
	# Squads that were standing here move over.
	for s in squads:
		if s.tile == tile:
			s.tile = _free_tile_near(tile)
	return ""


## Any player may improve any building, with their own supplies.
func _cmd_upgrade(player: int, tile: int, kind: String) -> String:
	if phase == WON or phase == LOST:
		return "game over"
	if not buildings.has(tile):
		return "nothing here to upgrade"
	var b: CoreBuilding = buildings[tile]
	if not kind in b.spec.upgrades:
		return "it can't become that"
	var spec: Dictionary = building_specs[kind]
	if spec.get("needs", "") == "siege" and not knows_siege():
		return "nobody here knows how to build that"
	if not knows(kind):
		return "nobody here knows how to build that yet"
	if spec.get("legendary", false) and players[player].hearts < 1:
		return "that needs a Star Heart"
	if players[player].supplies < int(spec.cost):
		return "not enough supplies"
	players[player].supplies -= int(spec.cost)
	if spec.get("legendary", false):
		players[player].hearts -= 1
	var better := (float(spec.hp) - float(b.spec.hp)) * (1.0 + card_power("thick"))
	b.max_hp += better
	b.hp += better  # damage stays; the new walls are whole
	b.spent += int(spec.cost)
	b.kind = kind
	b.spec = spec
	b.targets.clear()
	b.wait = 0.0
	_events.append({"e": "upgraded", "tile": tile, "kind": kind})
	_buildings_changed()
	return ""


## One player with the engineer is enough: then the whole team builds trebuchets.
func knows_siege() -> bool:
	return _siege or players.values().any(func(p: Dictionary) -> bool: return p.perks.siege)


## Gear is bought at a forge by any player, and helps everyone: all squads, all towers, all dragons. It stays if the forge falls.
func _cmd_gear(player: int, item: String) -> String:
	if phase == WON or phase == LOST:
		return "game over"
	if not gear_specs.has(item):
		return "the forge doesn't make that"
	if not buildings.values().any(func(b: CoreBuilding) -> bool: return b.spec.family == "forge"):
		return "you need a forge first"
	var level := gear_level(item)
	var costs: Array = gear_specs[item].costs
	if level >= costs.size():
		return "that's as good as it gets"
	if players[player].supplies < int(costs[level]):
		return "not enough supplies"
	players[player].supplies -= int(costs[level])
	gear[item] = level + 1
	_events.append({"e": "bought", "item": item, "by": player})
	for s in squads:
		for m in s.members:
			_fit_armor(m)
		if item == "muster" and not s.members.is_empty():  # the new recruits turn up at once
			while s.tile >= 0 and s.members.size() < squad_size(s):
				_add_member(s, island.center_x(s.tile), island.center_y(s.tile))
		if s.tile >= 0:
			_events.append({"e": "geared", "tile": s.tile})
	meta_version += 1
	return ""


## Between waves every player picks one of three cards. Every pick helps every squad on the team for the rest of the battle.
func _cmd_card(player: int, card: String) -> String:
	if phase == WON or phase == LOST:
		return "game over"
	if not card in players[player].offer:
		return "that's not one of your cards"
	players[player].offer = []
	_train(player, card)
	_next_hand(player)
	return ""


## Upgrades you have not picked yet wait in line, oldest first. None is lost, and none is picked for you (Dan, 2026-12-25).
func _next_hand(player: int) -> void:
	var p: Dictionary = players[player]
	while p.offer.is_empty() and not p.hands.is_empty():
		p.offer = p.hands.pop_front().filter(func(c: String) -> bool: return trained(c) < most_of(c))  # friends may have used some up meanwhile
	meta_version += 1


func _train(player: int, card: String) -> void:
	var walls_before := 1.0 + card_power("thick")
	training[card] = trained(card) + 1
	_now(player, card, (1.0 + card_power("thick")) / walls_before)
	for s in squads:
		for m in s.members:
			_fit_armor(m)
		if card == "more" and not s.members.is_empty():
			while s.tile >= 0 and s.members.size() < squad_size(s):
				_add_member(s, island.center_x(s.tile), island.center_y(s.tile))
		if s.tile >= 0:
			_events.append({"e": "geared", "tile": s.tile})
	_events.append({"e": "trained", "card": card, "by": player})
	meta_version += 1


## Three cards each that would do the team some good.
func _deal_cards() -> void:
	var dealt := {}  # card -> how many hands it is in, so friends pick from different things and never past the limit
	for id: int in players:
		var useful: Array = cards.keys().filter(func(c: String) -> bool: return trained(c) + int(dealt.get(c, 0)) < most_of(c) and _is_of_use(c))
		var hand: Array = []
		while hand.size() < 3 and not useful.is_empty():
			var card := _draw(useful)
			useful.erase(card)
			hand.append(card)
			dealt[card] = int(dealt.get(card, 0)) + 1
		players[id].hands.append(hand)
		_next_hand(id)


## Strong cards have a small number for "often", so they turn up now and then.
func _draw(from: Array) -> String:
	var all := 0
	for c: String in from:
		all += int(cards[c].often)
	var at := rng.below(all)
	for c: String in from:
		at -= int(cards[c].often)
		if at < 0:
			return c
	return from[-1]


## No card for something the team doesn't have.
func _is_of_use(card: String) -> bool:
	var c: Dictionary = cards[card]
	if c.has("kinds") and not squads.any(func(s: CoreSquad) -> bool: return s.kind in c.kinds):
		return false
	var all := buildings.values()
	match str(c.get("needs", "")):
		"arrows": return squads.any(func(s: CoreSquad) -> bool: return s.kind == "archer") or all.any(func(b: CoreBuilding) -> bool: return b.spec.get("attack", "") in ["arrow", "bolt"])
		"towers": return all.any(func(b: CoreBuilding) -> bool: return b.spec.has("attack"))
		"boulders": return squads.any(func(s: CoreSquad) -> bool: return s.kind == "catapult") or all.any(func(b: CoreBuilding) -> bool: return b.spec.has("min_range"))
		"damage": return all.any(func(b: CoreBuilding) -> bool: return repair_cost(b) > 0)
		"missing": return squads.any(func(s: CoreSquad) -> bool: return s.members.size() < squad_size(s))
	return true


## What a card does the moment it is picked. thicker: how much more buildings can take than before.
func _now(player: int, card: String, thicker: float) -> void:
	if thicker > 1.0:
		for b: CoreBuilding in buildings.values():
			b.max_hp *= thicker
			b.hp *= thicker
	var share := float(rules.card_share[clampi(players.size() - 1, 0, rules.card_share.size() - 1)])
	match str(cards[card].get("now", "")):
		"supplies":
			for p: Dictionary in players.values():
				p.supplies += ceili(float(cards[card].amount) * share)
		"mend":
			for b: CoreBuilding in buildings.values():
				if repair_cost(b) > 0:
					b.hp = b.max_hp
					_events.append({"e": "repaired", "tile": b.tile})
		"sheep":
			var home := _some_house()
			for i in int(cards[card].amount):
				var x := island.center_x(home) + cos(i * 2.1) * 0.7
				var y := island.center_y(home) + sin(i * 2.1) * 0.7
				if not can_stand(island.tile_at(x, y)):
					var near := _free_tile_near(home)
					x = island.center_x(near) + cos(i * 2.1) * 0.25
					y = island.center_y(near) + sin(i * 2.1) * 0.25
				_add_unit("sheep", x, y)
				_events.append({"e": "sheep", "x": x, "y": y})
		"refill":
			for s in squads:
				_bring_back(s, squad_size(s))


func trained(card: String) -> int:
	return int(training.get(card, 0))


## How often a card can be picked. More friends bring more picks, so the plain ones go on for longer.
func most_of(card: String) -> int:
	return int(cards[card].most) * (maxi(1, players.size()) if cards[card].get("shared", false) else 1)


## What a card adds. With more players there are more picks, and each counts for a bit less; together they still add up to more.
func card_power(card: String) -> float:
	var share := 1.0
	if cards[card].get("shared", false):
		share = float(rules.card_share[clampi(players.size() - 1, 0, rules.card_share.size() - 1)])
	return trained(card) * float(cards[card].power) * share


## Beating raiders makes a squad better, so one that is led well can carry a battle.
func _did_well(s: CoreSquad, deeds: int) -> void:
	if players.has(s.owner) and players[s.owner].perks.get("banner", false):  # under Arthur's banner they learn faster
		s.learned += deeds * float(rules.grail.banner)
		deeds += int(s.learned)
		s.learned -= int(s.learned)
	s.deeds += deeds
	var steps: Array = rules.squad_levels if s.sid == 0 else rules.rank_deeds  # a squad with a name keeps its level, so it takes longer
	while s.level <= steps.size() and s.deeds >= int(steps[s.level - 1]):
		s.level += 1
		meta_version += 1
		for m in s.members:
			_fit_armor(m)
		if not s.members.is_empty():
			_events.append({"e": "level", "x": s.members[0].x, "y": s.members[0].y, "n": s.level, "owner": s.owner})


func gear_level(item: String) -> int:
	return int(gear.get(item, 0))


## 1.0 with no gear, then a bit more for each level.
func _gear_factor(u: CoreUnit, item: String) -> float:
	if u.squad == null:
		return 1.0
	var f := 1.0 + gear_level(item) * float(gear_specs[item].get("per_level", 0.0))
	if item != "drums":
		f *= 1.0 + (u.squad.level - 1) * float(rules.level_power)
	var card: String = {"armor": "tough", "drums": "quick"}.get(item, "strong")
	if item == "drums" and players.has(u.squad.owner) and players[u.squad.owner].perks.get("paw", false):
		f *= 1.12
	return f * (1.0 + card_power(card))


func _fit_armor(u: CoreUnit) -> void:
	var better := float(u.spec.hp) * _gear_factor(u, "armor")
	if better > u.max_hp:
		u.hp += better - u.max_hp
		u.max_hp = better


func why_not_build(tile: int, kind := "") -> String:
	if tile < 0 or tile >= island.level.size() or island.level[tile] == 0:
		return "needs land"
	if island.ramp[tile] >= 0:
		return "keep the slope clear"
	if buildings.has(tile):
		return "already built on"
	if works.any(func(w: Dictionary) -> bool: return int(w.tile) == tile):
		return "that's part of the old keep"
	if doors.any(func(d: Array) -> bool: return tile in d):
		return "keep the magic door clear"
	if not island.lawn.is_empty() and kind != "":
		var why := CoreLawn.why_not_build(island, tile)
		if why != "":
			return why
	if not grail.is_empty() and CoreGrail.theirs(self, tile):
		return "that castle is the Baron's. Take it first"
	for u: CoreUnit in _buckets[tile]:
		if not u.home:
			return "enemies in the way"
	# Players may wall off anything they like: raiders break in, and a badly placed wall can be sold.
	# Only the houses the game places itself (kind "") must leave the whole island walkable.
	var walls := {}
	var gates := {}
	if building_specs.get(kind, {}).get("gate", false):
		gates[tile] = true
	if not building_specs.get(kind, {}).get("gate", false):
		walls[tile] = true
	for t: int in buildings:
		if not buildings[t].spec.get("gate", false):
			walls[t] = true
		else:
			gates[t] = true
	var start := -1
	var open := 0
	for t in island.level.size():
		if island.level[t] > 0 and not walls.has(t):
			open += 1
			start = t
	if kind == "" and island.reachable_from(start, walls, gates).size() < open:
		return "blocks the path"
	var beaches := 0
	for l: Array in island.landings:
		if l[0] != tile and not buildings.has(l[0]):
			beaches += 1
	return "" if beaches >= (1 if building_specs.get(kind, {}).get("family") == "ship" else 4) else "leave some beach open"


func _cmd_sheep(player: int, tile: int) -> String:
	if phase == WON or phase == LOST:
		return "game over"
	if not can_stand(tile):
		return "can't stand there"
	if players[player].supplies < int(rules.sheep_cost):
		return "not enough supplies"
	var flock := 0
	for u in units:
		flock += 1 if u.kind == "sheep" else 0
	if flock >= int(rules.max_sheep):
		return "enough sheep"
	players[player].supplies -= int(rules.sheep_cost)
	_add_unit("sheep", island.center_x(tile), island.center_y(tile))
	_events.append({"e": "sheep", "x": island.center_x(tile), "y": island.center_y(tile)})
	meta_version += 1
	return ""


func squad_by_id(id: int) -> CoreSquad:
	for s in squads:
		if s.id == id:
			return s
	return null


# ---------------------------------------------------------------- placing things

func _new_id() -> int:
	_next_id = _next_id % 65000 + 1
	return _next_id


func _add_unit(kind: String, x: float, y: float) -> CoreUnit:
	var u := CoreUnit.new()
	u.id = _new_id()
	u.kind = kind
	u.kind_index = kinds.find(kind)
	u.spec = unit_specs[kind]
	u.home = u.spec.team == "home"
	u.x = x
	u.y = y
	u.hp = u.spec.hp
	u.max_hp = u.hp
	u.lane_x = rng.unit() * 0.5 - 0.25
	u.lane_y = rng.unit() * 0.5 - 0.25
	u.wait = rng.unit() * 0.4
	units.append(u)
	return u


func _add_squad(owner: int, kind: String, near := -1, who := {}) -> void:
	var s := CoreSquad.new()
	s.who = who
	s.leader = who.get("name", "")
	s.sid = int(who.get("sid", 0))
	s.level = int(who.get("level", 1))
	s.deeds = int(who.get("deeds", 0))
	s.animal = str(who.get("animal", ""))
	if who.is_empty() and players.has(owner):  # someone who joins in the middle of a battle knows the trick too
		for one: Dictionary in players[owner].perks.get("squads", []):
			if s.animal == "" and one.get("animal", "") != "":
				s.animal = one.animal
	s.id = _new_id()
	s.owner = owner
	s.kind = "dragon" if who.has("dragon") else ("catapult" if who.get("crew") == true else "my_ram" if who.get("ram") == true else kind)
	if s.animal != "" and who.get("wild") == true and not s.kind in ["dragon", "my_giant"]:
		s.base = s.kind
		s.kind = s.animal
	var house: int = near if near >= 0 else (buildings.keys()[0] if not buildings.is_empty() else island.landings[0][0])
	s.tile = -1 if s.kind == "dragon" else _free_tile_near(house)
	squads.append(s)
	if s.kind == "dragon":
		s.grown = int(who.dragon.grown)
		s.auto = who.dragon.get("auto", true)
		_add_member(s, island.center_x(house), island.center_y(house))
		return
	for i in squad_size(s):
		_add_member(s, island.center_x(s.tile), island.center_y(s.tile))


func _add_member(s: CoreSquad, x: float, y: float) -> void:
	var used := {}
	for m in s.members:
		used[m.slot] = true
	var slot := 0
	while used.has(slot):
		slot += 1
	var u := _add_unit(s.kind, x + _slot_x(slot, s.kind), y + _slot_y(slot, s.kind))
	u.squad = s
	u.slot = slot
	_fit_armor(u)
	s.members.append(u)


## Soldiers in a full squad. Starts small and grows with what the team buys.
func squad_size(s: CoreSquad) -> int:
	if s.kind in ["dragon", "my_giant"]:
		return 1
	var perks: Dictionary = players[s.owner].perks if players.has(s.owner) else {"soldiers": 0}
	var more := gear_level("muster") * int(gear_specs.muster.soldiers) + trained("more") * int(cards.more.soldiers) + int(perks.soldiers)
	if unit_specs[s.kind].has("pack"):  # fewer big ones, more small ones
		return clampi(roundi((int(rules.squad_size) + more) * float(unit_specs[s.kind].pack) / 5.0), 1, 12)
	if s.kind in ["catapult", "my_ram"]:  # a few big machines: what brings three soldiers elsewhere brings one more of these
		return mini(int(rules.most_catapults), int(rules.catapults) + more / 3)
	return mini(int(rules.most_in_squad), int(rules.squad_size) + more)


## A squad fills from the middle, then the corners, then the sides, so small ones still look right.
const PLACES: Array[int] = [4, 0, 2, 6, 8, 1, 7, 3, 5]


func _slot_x(slot: int, kind := "") -> float:
	if kind in ["catapult", "my_ram"]:
		return [-0.23, 0.23, -0.23, 0.23][slot % 4]
	return (PLACES[slot % 9] % 3 - 1) * 0.27


func _slot_y(slot: int, kind := "") -> float:
	if kind in ["catapult", "my_ram"]:
		return [-0.2, 0.2, 0.27, -0.27][slot % 4]
	return (PLACES[slot % 9] / 3 - 1) * 0.27


## Nearest tile with no building and no squad, by walking distance.
func _free_tile_near(from: int) -> int:
	var taken := {}
	for s in squads:
		taken[s.tile] = true
	var seen := {from: true}
	var queue: Array[int] = [from]
	var head := 0
	while head < queue.size():
		var t := queue[head]
		head += 1
		if can_stand(t) and not taken.has(t) and island.ramp[t] < 0 and (island.lawn.is_empty() or t / island.size in island.lawn.rows):
			return t
		for dir in 4:
			if island.can_step(t, dir) and not seen.has(island.step_tile(t, dir)):
				seen[island.step_tile(t, dir)] = true
				queue.append(island.step_tile(t, dir))
	return from


func _add_building(kind: String, tile: int) -> void:
	var b := CoreBuilding.new()
	b.id = _new_id()
	b.kind = kind
	b.spec = building_specs[kind]
	b.tile = tile
	b.hp = float(b.spec.hp) * (1.0 + card_power("thick"))
	b.max_hp = b.hp
	buildings[tile] = b
	_buildings_changed()


func _buildings_changed() -> void:
	var blocked := {}
	var gates := {}
	var walls := {}
	for t: int in buildings:
		if buildings[t].spec.family in ["ship", "tree", "cage"]:  # room to walk past: she lies half in the water, a trunk is thin, and nothing that can't be broken may shut anyone in
			continue
		blocked[t] = true
		if buildings[t].kind == "giant_hill":  # it is as long as the lawn is wide
			for y: int in island.lawn.rows:
				blocked[y * island.size + int(island.lawn.mound)] = true
		if buildings[t].spec.get("gate", false):
			gates[t] = true
		if buildings[t].spec.family == "wall":
			walls[t] = true
		buildings[t].bonus = bonuses_for(buildings[t].kind, t)
	nav.set_blocked(blocked, gates, walls)
	meta_version += 1


## The one kind of good spot, easy to guess: high ground. (Standing beside a forge used to count too, and made people build forges everywhere.)
func bonuses_for(kind: String, tile: int) -> Array[String]:
	var out: Array[String] = []
	var shoots: bool = building_specs[kind].has("attack")
	if shoots and island.level[tile] > 1:
		out.append("high")
	return out


func _beside(tile: int, wanted: Callable) -> bool:
	for t: int in buildings:
		if t != tile and absi(t % island.size - tile % island.size) <= 1:
			if absi(t / island.size - tile / island.size) <= 1 and wanted.call(buildings[t].kind):
				return true
	return false


func _place_houses() -> void:
	var beach := {}
	for l: Array in island.landings:
		beach[l[0]] = true
	var placed := 0
	if _homes.get("shore", false):  # on a beach with room to move behind it
		_rebuild_buckets()
		var good: Array = beach.keys().filter(func(t: int) -> bool: return why_not_build(t) == "")
		good.sort_custom(func(a: int, b: int) -> bool: return _room_at(a) > _room_at(b) or (_room_at(a) == _room_at(b) and a < b))
		_add_building(str(_homes.kind), good[rng.below(mini(4, good.size()))])
		return
	if _homes.get("middle", false):  # one great nest, high up in the middle of it all
		_rebuild_buckets()
		var best := -1
		var best_score := -999.0
		for t in island.level.size():
			if why_not_build(t) == "":
				var off := sqrt((island.center_x(t) - island.size / 2.0) ** 2 + (island.center_y(t) - island.size / 2.0) ** 2)
				if island.level[t] * 1.2 - off > best_score:
					best_score = island.level[t] * 1.2 - off
					best = t
		_add_building(str(_homes.kind), best)
		return
	var wanted := int(_homes.count) if int(_homes.count) > 0 else int(rules.large_island_houses if island.size >= int(rules.large_island) else rules.houses)
	for pass_index in 400:
		if placed >= wanted:
			return
		var t := rng.below(island.level.size())
		var spacing := 3 if pass_index < 200 else 2
		if island.level[t] == 0 or (beach.has(t) and pass_index < 300) or why_not_build_quiet(t) != "":
			continue
		if pass_index < 200 and island.level[t] == 1 and rng.unit() < float(rules.high_ground_houses):
			continue  # a slight taste for high ground
		var crowded := false
		for other: int in buildings:
			var gap := absi(other % island.size - t % island.size) + absi(other / island.size - t / island.size)
			crowded = crowded or gap < spacing
		if not crowded:
			_add_building(str(_homes.kind), t)
			placed += 1


func _room_at(t: int) -> int:
	return range(4).filter(func(d: int) -> bool: return island.can_step(t, d)).size()


## As far from the beach with the ship as can be.
func _place_cage(kind := "cage") -> void:
	_rebuild_buckets()
	var home := _some_house()
	var middle := island.size / 2.0
	var best_score := -999.0
	for t in island.level.size():
		if why_not_build(t) == "" and not island.landings.any(func(l: Array) -> bool: return l[0] == t):
			var out := sqrt((island.center_x(t) - middle) ** 2 + (island.center_y(t) - middle) ** 2)
			var score := _far(t, home) + island.level[t] - out * 0.6
			if score > best_score:
				best_score = score
				cage = t
	_add_building(kind, cage)
	captive = "caged"


## Pairs of magic doors, far apart. Friends can use them; raiders don't know how.
func _place_doors(pairs: int) -> void:
	if pairs == 0:
		return
	_rebuild_buckets()
	var free: Array = range(island.level.size()).filter(func(t: int) -> bool: return why_not_build(t) == "" and not island.landings.any(func(l: Array) -> bool: return l[0] == t))
	for n in pairs:
		var a: int = free[rng.below(free.size())]
		var best := a
		for i in 30:
			var t: int = free[rng.below(free.size())]
			if _far(t, a) > _far(best, a):
				best = t
		doors.append([a, best])
		free = free.filter(func(t: int) -> bool: return _far(t, a) > 2 and _far(t, best) > 2)
	CoreAnimals._dig(self)


## Something that already stands here when you arrive, near the houses and as high as can be.
func _place_extra(kind: String) -> void:
	_rebuild_buckets()
	var home := _some_house()
	var best := -1
	var best_score := -999.0
	for t in island.level.size():
		if why_not_build(t) == "":
			var off := sqrt((island.center_x(t) - island.center_x(home)) ** 2 + (island.center_y(t) - island.center_y(home)) ** 2)
			if off > 1.5 and island.level[t] * 1.5 - off > best_score:
				best_score = island.level[t] * 1.5 - off
				best = t
	if best >= 0:
		_add_building(kind, best)


func why_not_build_quiet(tile: int) -> String:
	if _buckets[tile] == null:
		_rebuild_buckets()
	return why_not_build(tile)


# ---------------------------------------------------------------- waves

func houses_standing() -> int:
	var n := 0
	for b: CoreBuilding in buildings.values():
		n += 1 if b.spec.family == "house" and (not b.spec.has("eggs") or b.hp > 0.5 or units.any(func(u: CoreUnit) -> bool: return b.tile in u.loot)) else 0
	return n


func _start_wave() -> void:
	phase = FIGHT
	wave += 1
	_lost_this_wave = 0
	_wave_foes = 0
	_wave_kills = 0
	_wave_loot = 0
	meta_version += 1
	_events.append({"e": "wave", "n": wave})
	for id: int in players:
		if players[id].ship == "sailing" and not players[id].ashore and not _can_ever_land():
			_land_anywhere(id)
	var scale := float(rules.foe_scale[clampi(players.size() - 1, 0, rules.foe_scale.size() - 1)])
	scale *= _foe_scale
	if players.size() == 1 and not trip.is_empty():
		scale *= float(rules.alone_on_a_trip)  # sailing alone is always allowed, so it must be possible
	var beyond := maxi(0, wave - waves.size())  # after the last planned wave, the later ones come round again, bigger
	scale *= 1.0 + beyond * float(rules.endless_growth)
	if captive == "caged" and wave == 1:  # they were hiding all along
		var ring := 0
		for g: Dictionary in _guards:
			for i in maxi(1, roundi(int(g.count) * scale)):
				ring += 1
				var foe := _add_unit(str(g.kind), island.center_x(cage) + cos(ring * 2.4) * 0.72, island.center_y(cage) + sin(ring * 2.4) * 0.72)
				foe.post = cage
				_wave_foes += 1
		_events.append({"e": "ambush", "tile": cage})
	if not flock.is_empty() and wave == 1:
		CoreFlock.gather(self)
	if not lawn.is_empty():
		CoreLawn.help(self)
	if _giant_visits.has(str(wave)):
		CoreGiant.call_in(self, _giant_visits[str(wave)], pow(scale, float(rules.boss_growth)) * _boss_power)
	if float(wave) in _fox_waves.map(func(n: Variant) -> float: return float(n)):
		CoreFox.let_out(self)
	CoreFox.plant(self, roundi(int(_brambles.get(str(wave), 0)) * maxf(1.0, scale)))
	volleys = int(_volleys.get(str(wave), 0))
	volley_wait = 3.0
	if _visits.has(str(wave)) and beyond == 0:
		_call_mother(_visits[str(wave)], pow(scale, float(rules.boss_growth)) * _boss_power)
	CoreKraken.hungry(self)
	if not hunt.is_empty():
		scale /= 1.0 + beyond * float(rules.endless_growth)  # it takes as long as it takes
	for group: Dictionary in CoreKraken.next_wave(self) if not hunt.is_empty() else waves[wave - 1 if beyond == 0 else waves.size() - 4 + (beyond - 1) % 4]:
		var spec: Dictionary = unit_specs[group.kind]
		var room := int(spec.get("boat_room", 12)) if lawn.is_empty() else 1
		var boss: bool = spec.has("boss")  # there is one of each, and more players make it tougher instead
		var left := int(group.count) if boss else maxi(1, roundi(group.count * scale))
		var tough := maxf(0.3, pow(scale, float(rules.boss_growth)) * _boss_power) if boss else 1.0
		_wave_foes += left
		var delay := float(group.delay)
		while left > 0:  # a boat holds a dozen, or a few big ones; more of them bring more boats
			var aboard := mini(left, room)
			left -= aboard
			_pending_boats.append({"kind": group.kind, "count": aboard, "delay": delay, "tough": tough, "from": str(group.get("from", ""))})
			delay += 1.5 if lawn.is_empty() else float(rules.grave_gap)


## The name of the boss in a wave, or "".
func _boss_of(n: int) -> String:
	if not hunt.is_empty():
		return str(unit_specs.wreck_queen.boss) if hunt.caged else ""
	if n < 1 or n > waves.size():
		return ""
	if int(_visits.get(str(n), {}).get("burns", 0)) < 0:
		return str(unit_specs.mother.boss)
	for group: Dictionary in waves[n - 1]:
		if unit_specs[group.kind].has("boss"):
			return str(unit_specs[group.kind].boss)
	return ""


func _launch_boat(kind: String, count: int, tough := 1.0) -> void:
	if unit_specs[kind].get("dives", false):  # along the bottom of the sea: only bubbles give them away
		var beach: Array = island.landings[rng.below(island.landings.size())]
		for i in count:
			var foe := _add_unit(kind, island.center_x(beach[0]) + rng.unit() * 0.7 - 0.35, island.center_y(beach[0]) + rng.unit() * 0.7 - 0.35)
			foe.hp *= tough
			foe.max_hp = foe.hp
			foe.stun = 1.2
		_events.append({"e": "bubbles", "x": island.center_x(beach[0]) + CoreIsland.DX[beach[1]] * 0.6, "y": island.center_y(beach[0]) + CoreIsland.DY[beach[1]] * 0.6})
		if unit_specs[kind].has("boss"):
			_events.append({"e": "boss", "kind": kind})
		return
	var spots: Array = island.landings.filter(func(l: Array) -> bool:
		if buildings.has(l[0]):
			return false
		for b in boats:
			if b.tile == l[0]:
				return false
		return true)
	if spots.is_empty():
		spots = island.landings
	var spot: Array = spots[rng.below(spots.size())]
	var dx := CoreIsland.DX[spot[1]]
	var dy := CoreIsland.DY[spot[1]]
	var shore_x := island.center_x(spot[0]) + dx * 1.32
	var shore_y := island.center_y(spot[0]) + dy * 1.32
	var bend := (rng.unit() - 0.5) * 6.0
	boats.append({"id": _new_id(), "kind": kind, "count": count, "tough": tough, "tile": spot[0], "t": 0.0, "landed": false,
		"hp": (float(rules.boat_hp[0]) + float(rules.boat_hp[1]) * count) * float(rules.boat_tough[clampi(players.size() - 1, 0, rules.boat_tough.size() - 1)]),
		"x0": shore_x + dx * 9.0 + dy * bend, "y0": shore_y + dy * 9.0 + dx * bend,
		"x1": shore_x, "y1": shore_y, "x": 0.0, "y": 0.0, "facing": atan2(-dy, -dx)})
	CoreKraken.choose(self, boats[-1])
	_events.append({"e": "boat", "x": shore_x, "y": shore_y})
	if unit_specs[kind].has("boss"):
		_events.append({"e": "boss", "kind": kind})


func _step_waves() -> void:
	if phase == LULL:
		var before := ceili(lull_left)
		lull_left -= dt
		if ceili(lull_left) != before:
			meta_version += 1
		if lull_left <= 0.0:
			_start_wave()
	if phase != FIGHT:
		return
	for p in _pending_boats.duplicate():
		p.delay -= dt
		if p.delay <= 0.0 and units.size() < int(rules.most_foes):
			_pending_boats.erase(p)
			if not lawn.is_empty():
				CoreLawn.shake(self, p.kind, p.tough)
				if unit_specs[p.kind].has("boss"):
					_events.append({"e": "boss", "kind": p.kind})
			elif str(p.get("from", "")) != "" and not grail.is_empty():
				CoreGrail.sally(self, p.kind, p.count, p.tough)
			elif unit_specs[p.kind].get("afloat", false):
				_call_ship(p.kind, p.tough)
			else:
				_launch_boat(p.kind, p.count, p.tough)
	for b in boats.duplicate():
		if b.has("held"):
			CoreKraken.pull_under(self, b)
			continue
		b.t += dt / float(rules.boat_seconds) / (1.25 if players.values().any(func(p: Dictionary) -> bool: return p.perks.get("lantern", false)) else 1.0)
		var s := clampf(b.t, 0.0, 1.0)
		var ease_out := 1.0 - (1.0 - s) * (1.0 - s)
		b.x = lerpf(b.x0, b.x1, ease_out)
		b.y = lerpf(b.y0, b.y1, ease_out)
		if b.get("grabbed", false) and b.t >= 0.62:
			CoreKraken.pull_under(self, b)
			continue
		if b.t >= 1.0 and not b.landed:
			b.landed = true
			for i: int in b.count:
				var foe := _add_unit(b.kind, island.center_x(b.tile) + rng.unit() * 0.7 - 0.35,
					island.center_y(b.tile) + rng.unit() * 0.7 - 0.35)
				foe.hp *= float(b.tough)
				foe.max_hp = foe.hp
			b.count = 0
			_events.append({"e": "landed", "x": b.x1, "y": b.y1})
		if b.t >= 1.6:
			boats.erase(b)
	if houses_standing() == 0 or (not flock.is_empty() and CoreFlock.count(self) < int(flock.few)):
		phase = LOST
		meta_version += 1
		_events.append({"e": "lost"})
		return
	if captive in ["caged", "walking"] or volleys > 0 or not rising.is_empty():
		return
	if _pending_boats.is_empty() and not boats.any(func(b: Dictionary) -> bool: return not b.landed) \
			and not units.any(func(u: CoreUnit) -> bool: return not u.home and (u != _mother or u.angry)):
		if not grail.is_empty() and CoreGrail.holds(self):
			return
		_end_wave()


func _end_wave() -> void:
	meta_version += 1
	CoreAnimals.end_treats(self)
	if not flock.is_empty():
		CoreFlock.end_wave(self)
	if not works.is_empty():
		CoreOldKeep.pay(self)
	if not hunt.is_empty() and not hunt.final:
		for p: Dictionary in players.values():  # it goes on until the kraken is caught and the Queen is beaten
			p.horns = int(p.horns) + 1
	elif (wave >= waves.size() or not hunt.is_empty()) and not endless:
		phase = WON
		_events.append({"e": "won"})
		return
	if not timber.is_empty():
		CoreTimber.end_wave(self)
	if wave in _homes.get("grows", []).map(func(n: Variant) -> int: return int(n)):
		_grow_homes()
	phase = LULL
	lull_left = float(rules.lull_seconds)
	if not grail.is_empty():
		CoreGrail.end_wave(self)
	var pay := int(rules.wave_supplies) + (int(rules.lawn_supplies) if not lawn.is_empty() else 0)
	for b: CoreBuilding in buildings.values():
		pay += int(b.spec.get("pay", 0))
	var saved := houses_standing()  # every house still up pays everyone, so all of them are worth guarding
	pay += saved * int(rules.saved_house_supplies)
	for p: Dictionary in players.values():
		p.supplies += pay
		p.score += int(rules.wave_score) + saved * int(rules.saved_house_score)
	for b: CoreBuilding in buildings.values():
		if not b.spec.has("eggs") and b.spec.family != "castle":
			b.hp = minf(b.max_hp, b.hp + b.max_hp * float(rules.repair_after_wave))
	# An upgraded house sends a fresh soldier to every squad that needs one, wherever it stands. Fallen squads stay fallen.
	if buildings.values().any(func(b: CoreBuilding) -> bool: return b.spec.family == "house" and int(b.spec.tier) > 1):
		for s in squads:
			if s.tile >= 0 and not s.members.is_empty():
				for i in mini(int(rules.soldiers_back_per_wave), squad_size(s) - s.members.size()):
					_add_member(s, island.center_x(s.tile), island.center_y(s.tile))
	for s in squads:
		if not s.members.is_empty():
			_did_well(s, int(rules.level_for_wave))
	_deal_cards()
	_events.append({"e": "cleared", "n": wave, "pay": pay, "saved": saved, "safe": _lost_this_wave == 0})
	if relic == "none" and wave >= int(rules.relic_from_wave) and rng.unit() < float(rules.relic_chance):
		_wash_up_relic()


## What is being built here gets on: ship_frame1 becomes ship_frame2.
func _grow_homes() -> void:
	for b: CoreBuilding in buildings.values():
		var next := b.kind.left(-1) + str(int(b.kind.right(1)) + 1)
		if b.spec.family == "house" and _homes.has("grows") and building_specs.has(next):
			var better := (float(building_specs[next].hp) - float(b.spec.hp)) * (1.0 + card_power("thick"))
			b.max_hp += better
			b.hp += better
			b.kind = next
			b.spec = building_specs[next]
			_events.append({"e": "ship_grows" if next.contains("ship") else "wood_grows" if next.begins_with("sawmill") or next.begins_with("ram_frame") else ("crystal_grows" if next.begins_with("great_crystal") else "crops_grow"), "tile": b.tile, "kind": next})
			_buildings_changed()


## At most one a game. It waits on a beach until someone's squad goes to get it.
func _wash_up_relic() -> void:
	var spots := island.landings.filter(func(l: Array) -> bool: return can_stand(l[0]))
	if spots.is_empty():
		return
	relic = "shore"
	relic_tile = spots[rng.below(spots.size())][0]
	_events.append({"e": "relic", "tile": relic_tile})


func _step_relic() -> void:
	if relic != "shore":
		return
	for u: CoreUnit in _buckets[relic_tile]:
		if u.squad != null and not u.dead:
			relic = "found"
			for p: Dictionary in players.values():
				p.hearts += 1
			meta_version += 1
			_events.append({"e": "found", "tile": relic_tile})
			return


# ---------------------------------------------------------------- one tick

func step() -> void:
	if paused:
		return
	tick += 1
	_step_waves()
	_rebuild_buckets()
	_step_sharing()
	for u in units:
		if u.away and u.dead:  # gone a moment ago: changed into something else, or caught
			continue
		if u.home:
			if u == _mother:
				_step_calm(u)
			elif u == giant:
				u.moving = false
			elif u.stun > 0.0:
				u.stun -= dt * (2.0 if u.squad != null and players.has(u.squad.owner) and players[u.squad.owner].perks.get("boots", false) else 1.0)
				u.moving = false
				u.fighting = false
			elif u == kraken:
				continue  # see CoreKraken.step
			elif u.kind == "crenellator":
				CoreOldKeep.step_builder(self, u)
			elif u.kind == "fairy_fox":
				CoreFox.step(self, u)
			elif u.kind == "woolly":
				CoreFlock.step_sheep(self, u)
			elif u.kind == "owl":
				CoreAnimals.step_owl(self, u)
			elif u.kind == "my_giant":
				CoreGiant.step_mine(self, u)
			elif u.spec.get("flying", false):
				_step_dragon(u)
			elif u.kind == "arthur":
				CoreGrail.step_arthur(self, u)
			elif u.kind == "kings_ram":
				CoreGrail.step_ram(self, u)
			elif u.kind == "shipwright":
				_step_shipwright(u)
			elif u.squad == null:
				_step_sheep(u)
			elif u.kind == "my_ram":
				CoreGrail.step_mine(self, u)
			elif u.kind == "catapult":
				_step_catapult(u)
			else:
				_step_soldier(u)
		elif u == _mother:
			_step_mother(u)
		elif u.row >= 0:
			CoreLawn.step_zombie(self, u)
		elif u.stun > 0.0:
			u.stun -= dt
			u.moving = false
			u.fighting = false
		elif u == giant:
			CoreGiant.step(self, u)
		elif u.spec.has("steals_by_air"):
			_step_crow(u)
		elif u.kind == "bramble":
			CoreFox.step_bramble(self, u)
		elif u.spec.get("afloat", false):
			_step_ship(u)
		else:
			_step_foe(u)
	if captive == "caged" and phase == FIGHT:
		_step_cage()
	CoreShip.step(self)
	if not grail.is_empty():
		CoreGrail.step(self)
	if not timber.is_empty() and phase == FIGHT:
		CoreTimber.step(self)
	if kraken != null:
		CoreKraken.step(self)
	if phase == FIGHT:
		CoreGiant.throw_from_afar(self)
		CoreKraken.peek(self)
		CoreLawn.step_graves(self)
		CoreFlock.send_out(self)
	_push_apart()
	_step_burning()
	_step_buildings()
	_step_hits()
	_step_fires()
	_step_glows()
	_step_nets()
	_step_heal()
	_step_relic()
	_sweep_dead()
	for s in squads:
		s.beaten = s.beaten or s.members.is_empty()


## For tests: only the enemies move.
func _step_foe_only() -> void:
	tick += 1
	_rebuild_buckets()
	for u in units:
		_step_foe(u)
	_sweep_dead()


func take_events() -> Array[Dictionary]:
	var out := _events
	_events = []
	return out


func _rebuild_buckets() -> void:
	for t in _buckets.size():
		_buckets[t] = []
	for u in units:
		_buckets[island.tile_at(u.x, u.y)].append(u)


## Nearest enemy of a side within a radius. Hand-to-hand fighters only see tiles they can walk straight to.
func _nearest(x: float, y: float, radius: float, want_home: bool, melee_from: int = -1, skip: Array = []) -> CoreUnit:
	var best: CoreUnit = null
	var best_d := radius * radius
	for ty in range(maxi(0, floori(y - radius)), mini(island.size - 1, floori(y + radius)) + 1):
		for tx in range(maxi(0, floori(x - radius)), mini(island.size - 1, floori(x + radius)) + 1):
			var t := ty * island.size + tx
			var bucket: Array = _buckets[t]
			if bucket.is_empty() or (_only_row >= 0 and ty != _only_row) or (melee_from >= 0 and not nav.is_near(melee_from, t) and not (_mother != null and _mother.down and _mother in bucket)):
				continue
			for u: CoreUnit in bucket:
				if u.home == want_home and not u.dead and not u.under and not u.spec.has("sneaks") and not (u.down and u.kind == "arthur") and not (u.spec.get("flying", false) and not u.down and (melee_from >= 0 or not u.fighting)) and not (skip.size() > 0 and skip.has(u)):
					var d := (u.x - x) * (u.x - x) + (u.y - y) * (u.y - y)
					if d < best_d and not u.spec.get("safe", false):
						best_d = d
						best = u
	return best


func _try_move(u: CoreUnit, dx: float, dy: float) -> void:
	var here := island.tile_at(u.x, u.y)
	if u.kind == "my_giant" or u.row >= 0:  # over the walls, or down his row
		var to := island.tile_at(u.x + dx, u.y + dy)
		if to >= 0 and island.level[to] > 0 and (u.row >= 0 or here == to or nav.is_near(here, to)):
			u.x += dx
			u.y += dy
	elif nav.may_enter(here, island.tile_at(u.x + dx, u.y + dy), u.home):
		u.x += dx
		u.y += dy
	elif nav.may_enter(here, island.tile_at(u.x + dx, u.y), u.home):
		u.x += dx
	elif nav.may_enter(here, island.tile_at(u.x, u.y + dy), u.home):
		u.y += dy


func _walk_to(u: CoreUnit, x: float, y: float) -> void:
	var dx := x - u.x
	var dy := y - u.y
	var d := sqrt(dx * dx + dy * dy)
	if d < 0.03:
		return
	var pace := float(u.spec.speed) * _gear_factor(u, "drums")
	if u.spec.has("charge") and u.target != null and u.call_wait <= 0.0 and d > 0.5:  # horns down
		pace *= float(u.spec.charge.pace)
	var stride := minf(pace * dt, d)
	_try_move(u, dx / d * stride, dy / d * stride)
	u.moving = true
	u.facing = atan2(dy, dx)


func _follow(u: CoreUnit, field: PackedInt32Array) -> int:
	var here := island.tile_at(u.x, u.y)
	var next := field[here]
	if next >= 0 and not nav.is_near(here, next):  # into a burrow or a magic door, and out of the other one
		if (island.center_x(here) - u.x) ** 2 + (island.center_y(here) - u.y) ** 2 > 0.3 * 0.3:
			_walk_to(u, island.center_x(here), island.center_y(here))
			return next
		_events.append({"e": "hop", "tile": here, "to": next})
		u.x = island.center_x(next) + u.lane_x * 0.6
		u.y = island.center_y(next) + u.lane_y * 0.6
		u.moving = true
		return next
	if next >= 0 and nav.squeezes(here, next, u.home):
		# Cornerwise between two buildings: walk to the shared corner, then on. Both halves stay off the buildings' tiles.
		var side_x := signi(next % island.size - here % island.size)
		var side_y := signi(next / island.size - here / island.size)
		var dx := island.center_x(here) + side_x * 0.5 - u.x
		var dy := island.center_y(here) + side_y * 0.5 - u.y
		var d := sqrt(dx * dx + dy * dy)
		var stride := float(u.spec.speed) * _gear_factor(u, "drums") * dt
		if d <= stride + 0.06:
			u.x += dx + side_x * 0.04
			u.y += dy + side_y * 0.04
		else:
			u.x += dx / d * stride
			u.y += dy / d * stride
		u.moving = true
		u.facing = atan2(side_y, side_x)
	elif next >= 0:
		# Go through gates in single file.
		var spread := 0.25 if nav.gates.has(next) or nav.gates.has(island.tile_at(u.x, u.y)) else 1.0
		_walk_to(u, island.center_x(next) + u.lane_x * spread, island.center_y(next) + u.lane_y * spread)
	return next


## Two squads on one tile stand interleaved, not on top of each other.
func _step_sharing() -> void:
	for s in squads:
		s.nudge = 0.0
		if s.tile < 0:
			continue
		for other in squads:
			if other != s and other.tile == s.tile and not other.members.is_empty() and not s.members.is_empty():
				s.nudge = 0.07 if s.id > other.id else -0.07


## The last of a squad runs for the nearest house and helps hold it, which makes that house tougher for good.
func _step_fleeing(u: CoreUnit) -> bool:
	var houses: Array = []
	for t: int in buildings:
		if buildings[t].spec.family == "house":
			houses.append(t)
	if houses.is_empty():
		u.fleeing = false
		return false
	u.target = null
	var next := _follow(u, nav.field_to("shelter", houses, true))
	if next < 0:
		u.fleeing = false
		return false
	if buildings.has(next) and buildings[next].spec.family == "house":
		var gx := island.center_x(next) - u.x
		var gy := island.center_y(next) - u.y
		if gx * gx + gy * gy < 0.8 * 0.8:
			var b: CoreBuilding = buildings[next]
			b.max_hp += float(rules.shelter_bonus)
			b.hp += float(rules.shelter_bonus)
			u.squad.members.erase(u)
			u.squad = null
			u.dead = true
			u.kind = "sheltered"
			meta_version += 1
			_events.append({"e": "sheltered", "id": u.id, "tile": next})
	return true


func _distance(u: CoreUnit, v: CoreUnit) -> float:
	return maxf(0.0, sqrt((u.x - v.x) * (u.x - v.x) + (u.y - v.y) * (u.y - v.y)) - float(v.spec.get("wide", 0.0)) - float(u.spec.get("wide", 0.0)))


func _step_soldier(u: CoreUnit) -> void:
	u.wait -= dt
	u.call_wait -= dt
	u.moving = false
	u.fighting = false
	if u.squad.netted > 0.0:  # stuck until a friend walks over
		u.target = null
		return
	if u.fleeing and _step_fleeing(u):
		return
	var post := u.squad.tile
	var here := island.tile_at(u.x, u.y)
	var ranged: bool = u.spec.get("ranged", false)
	var reach := float(u.spec.range)
	if ranged:
		reach += (island.level[here] - 1) * float(rules.high_range_bonus)
		if not u.spec.has("magic"):
			reach += gear_level("bows") * float(gear_specs.bows.reach) + card_power("keen")
	if u.target != null and (u.target.dead or _distance(u, u.target) > (reach if ranged else maxf(1.6, float(u.spec.get("leash", 0.0))))):
		u.target = null
	if u.target == null or (tick + u.id) % 5 == 0:
		if not lawn.is_empty():  # everyone minds their own row
			_only_row = post / island.size
		var seen := _nearest(u.x, u.y, reach if ranged else float(u.spec.aggro), false, -1 if ranged else here)
		_only_row = -1
		if seen != null:
			u.target = seen
	if not ranged and (u.target == null or u.target == u.chase) and _step_chase(u, post):
		return
	if here != post and (ranged or u.target == null or _distance(u, u.target) > 0.5):
		if _follow(u, nav.field_to("t%d" % post, [post], true)) >= 0:
			return
	if u.target != null:
		var gap := _distance(u, u.target)
		if ranged:
			u.facing = atan2(u.target.y - u.y, u.target.x - u.x)
			if u.wait <= 0.0:
				_shoot(u)
			u.fighting = true
			return
		if gap <= reach:
			_swing(u)
			return
		# Leave the line only for someone close to it.
		var ox := u.target.x - island.center_x(post)
		var oy := u.target.y - island.center_y(post)
		if ox * ox + oy * oy < float(u.spec.get("leash", 1.35)) ** 2:
			_walk_to(u, u.target.x, u.target.y)
			return
	_walk_to(u, island.center_x(post) + _slot_x(u.slot) + u.squad.nudge, island.center_y(post) + _slot_y(u.slot) + u.squad.nudge)


## Guards and spearmen run down a witch that stands off and throws near their post, then come back by themselves.
func _step_chase(u: CoreUnit, post: int) -> bool:
	if not lawn.is_empty():
		return false
	if u.chase != null and u.chase.dead:
		u.chase = null
	if (tick + u.id) % 10 == 0:
		u.chase = null
		var best := float(rules.chase_reach) ** 2
		if _mother != null and _mother.down and not _mother.home and (_mother.x - island.center_x(post)) ** 2 + (_mother.y - island.center_y(post)) ** 2 < float(rules.charge_reach) ** 2:
			u.chase = _mother  # she has landed: everyone near enough charges
			best = 0.0
		for f in units:
			if not f.home and not f.dead and f.spec.get("ranged", false):
				var d := (f.x - island.center_x(post)) ** 2 + (f.y - island.center_y(post)) ** 2
				if d < best:
					best = d
					u.chase = f
	if u.chase == null:
		return false
	var t := island.tile_at(u.chase.x, u.chase.y)
	if _distance(u, u.chase) <= float(u.spec.range):
		u.target = u.chase
		_swing(u)
		return true
	if nav.is_near(island.tile_at(u.x, u.y), t):
		_walk_to(u, u.chase.x, u.chase.y)
		return true
	return _follow(u, nav.field_to("t%d" % t, [t], true)) >= 0


func _shoot(u: CoreUnit) -> void:
	if u.spec.has("yanks") and u.target.squad != null and u.target.kind != "my_giant":  # a hook on a chain
		var x := lerpf(u.target.x, u.x, float(u.spec.yanks))
		var y := lerpf(u.target.y, u.y, float(u.spec.yanks))
		var t := island.tile_at(x, y)
		if can_stand(t):
			u.target.x = x
			u.target.y = y
			u.target.stun = maxf(u.target.stun, 0.8)
	u.wait = float(u.spec.cooldown) * (0.85 + rng.unit() * 0.3) / _gear_factor(u, "drums")
	var flight := 0.18 + _distance(u, u.target) * (0.14 if u.home else 0.26)
	var magic: bool = u.spec.has("magic")
	var fiery := u.squad != null and trained("fire") > 0 and not magic
	_hits.append({"t": flight, "unit": u.target, "damage": float(u.spec.damage) * _gear_factor(u, "magic" if magic else "bows"), "by": u.squad,
		"splash": float(cards.fire.reach) if fiery else float(u.spec.get("splash", 0.0)), "foe": not u.home})
	_events.append({"e": "shot", "k": ("fire" if fiery or magic else "arrow") if u.home else str(u.spec.get("throws", "hex")), "x": u.x, "y": u.y, "h": 0.3, "to": u.target.id, "t": flight})


func _swing(u: CoreUnit) -> void:
	u.fighting = true
	u.facing = atan2(u.target.y - u.y, u.target.x - u.x)
	if u.wait <= 0.0:
		u.wait = float(u.spec.cooldown) * (0.85 + rng.unit() * 0.3) / _gear_factor(u, "drums")
		var damage := float(u.spec.damage) * _gear_factor(u, "blades")
		if u.spec.has("charge") and u.call_wait <= 0.0:  # everyone it runs into goes flying
			u.call_wait = float(u.spec.charge.every)
			for f in units:
				if not f.home and not f.dead and not f.under and f != u.target and _distance(f, u.target) < 0.7:
					_hurt(f, float(u.spec.charge.damage) * 0.6 * _gear_factor(u, "blades"), u.squad)
					f.stun = maxf(f.stun, 0.8)
			u.target.stun = maxf(u.target.stun, 0.0 if u.target.spec.has("boss") else 1.0)
			damage += float(u.spec.charge.damage) * _gear_factor(u, "blades") * (1.6 if u.target.kind in ["ram", "great_ram"] else 1.0)
			_events.append({"e": "bump", "x": u.target.x, "y": u.target.y})
		if u.spec.has("gang") and u.squad != null:  # stronger together on one enemy
			damage *= 1.0 + float(u.spec.gang) * mini(4, u.squad.members.filter(func(m: CoreUnit) -> bool: return m != u and m.target == u.target).size())
		if u.spec.has("knocks") and u.target.home:
			u.target.stun = maxf(u.target.stun, float(u.spec.knocks))
		_hurt(u.target, damage, u.squad)
		if u.target == null:  # the mother dragon has just had enough
			return
		if u.spec.has("sweep"):  # a club that catches everyone near the one it was meant for
			for f in units:
				if f.home != u.home and f != u.target and not f.under and not f.spec.get("flying", false) and _distance(f, u.target) <= float(u.spec.sweep):
					if f.home:
						_hurt_crowd(f, damage * 0.5)
					else:
						_hurt(f, damage * 0.6, u.squad)
		if u.squad != null and trained("swing") > 0:
			for f: CoreUnit in _buckets[island.tile_at(u.target.x, u.target.y)]:
				if not f.home and f != u.target and _distance(f, u.target) <= float(cards.swing.reach):
					_hurt(f, damage * float(cards.swing.share), u.squad)
		_events.append({"e": "swing", "id": u.id, "at": u.target.id}.merged({"boing": true} if u.kind == "bunny" else {}))


func _hurt(u: CoreUnit, damage: float, by: CoreSquad = null) -> void:
	if u.dead or u.under or (u == giant and u.home) or u.spec.get("safe", false) or (u == _mother and not u.angry):  # nothing touches her while she only flies over
		return
	if u.kind == "arthur" and u.down:
		return
	if u.squad != null and phase == PREP:  # nobody dies before the first wave, whatever happens
		return
	if u.squad != null:
		damage *= (1.0 - card_power("shield")) * (float(rules.net_shelter) if u.squad.netted > 0.0 else 1.0)
	if u.spec.has("lasts"):  # thick skin: however strong the team, a boss gets his moment
		damage = minf(damage, u.hurt_room)
		u.hurt_room -= damage
	u.hp -= damage
	if u.spec.has("swaps") and u.hp > 0.0:
		CoreFox.swap(self, u)
	if u.hp <= 0.0 and u == giant:
		if u.angry:
			CoreGiant.calm(self)
		else:
			u.hp = 1.0
		return
	if u.hp <= 0.0 and u.kind == "arthur":  # he kneels, and that is all
		u.hp = 1.0
		u.down = true
		u.course = 0.0
		for f in units:
			if f.target == u:
				f.target = null
		_events.append({"e": "kneels", "x": u.x, "y": u.y})
		return
	if u.hp <= 0.0 and u == _mother:
		_calm_mother()
		return
	if u.hp <= 0.0 and u.squad != null and u.kind != "dragon" and not _may_fall():
		u.hp = u.max_hp * float(rules.falls.left)
		return
	if u.hp <= 0.0:
		u.dead = true
		if by != null and not u.home:
			_did_well(by, int(u.spec.get("deeds", 1)))


## Our soldiers fall one after another, whatever hits them and however hard: a few in any second, the others are left just standing. So an army
## never drops dead all together (Dan, 2026-12-24 and again 2026-12-26): there is always time to see it and walk away.
func _may_fall() -> bool:
	_fell = _fell.filter(func(t: int) -> bool: return tick - t < roundi(float(rules.falls.seconds) / dt))
	if _fell.size() >= int(rules.falls.most):
		return false
	_fell.append(tick)
	return true


## Clubs, barrels, boulders and fire that catch many at once: no single blow takes a healthy soldier down.
func _hurt_crowd(u: CoreUnit, damage: float) -> void:
	if u.squad == null or u.dead or u.spec.get("flying", false):
		_hurt(u, damage)
		return
	_hurt(u, minf(damage, u.max_hp * float(rules.crowd_blow)))


## Some bosses call for more of a kind while they live: {kind, every (seconds), count, most (of that kind on the island)}.
func _step_calls(u: CoreUnit) -> void:
	var calls: Dictionary = u.spec.calls
	u.call_wait += dt
	if u.call_wait < float(calls.every):
		return
	u.call_wait = 0.0
	var there := 0
	for f in units:
		there += 1 if f.kind == calls.kind else 0
	for i in mini(int(calls.count), int(calls.most) - there):
		if units.size() < int(rules.most_foes):
			_add_unit(str(calls.kind), u.x, u.y)
	_events.append({"e": "called", "x": u.x, "y": u.y})


func _step_foe(u: CoreUnit) -> void:
	u.wait -= dt
	if u.spec.has("lasts"):  # at most this much of its health a second
		var a_second := u.max_hp / float(u.spec.lasts)
		u.hurt_room = minf(a_second, u.hurt_room + a_second * dt)
	if u.spec.has("leap") and CoreFox.leap(self, u):
		return
	if u.spec.has("huff") and CoreFlock.huff(self, u):
		return
	if u.spec.has("calls"):
		_step_calls(u)
	if u.spec.has("thorny") and units.any(func(f: CoreUnit) -> bool: return f.kind == "bramble"):  # cut his vines first
		u.hp = minf(u.max_hp, u.hp + u.max_hp * float(u.spec.thorny) * dt)
	u.moving = false
	u.fighting = false
	if u.spec.has("nets"):
		_throw_net(u)
	if u.spec.has("lance") and CoreGrail.lance(self, u):
		return
	if u.post >= 0:
		if captive == "caged" and _cage_time < float(rules.guards_wait):
			_step_guard(u)
			return
		u.post = -1  # nothing left to guard, or tired of waiting: now they come for the ship
	if not u.loot.is_empty() and not u.spec.get("basket", false):
		_run_with_egg(u)
		return
	if not flock.is_empty() and (u.spec.has("rustles") or u.spec.has("sneaks")) and u.target == null and CoreFlock.hunt(self, u):
		return
	var here := island.tile_at(u.x, u.y)
	if u.spec.get("ranged", false):
		if _foe_shoots(u):
			return
	elif u.target != null and (u.target.dead or _distance(u, u.target) > 1.5):
		u.target = null
	if not u.spec.get("ranged", false) and u.target == null and (tick + u.id) % 4 == 0 and float(u.spec.aggro) > 0.0:
		u.target = _nearest(u.x, u.y, float(u.spec.aggro), true, here)
	if u.target != null:
		if _distance(u, u.target) <= float(u.spec.range):
			_swing(u)
		elif nav.is_near(here, island.tile_at(u.target.x, u.target.y)):
			_walk_to(u, u.target.x, u.target.y)
		else:
			u.target = null
		return
	if u.spec.has("duels") and CoreGrail.duel(self, u):
		return
	var goals: Array = []
	var any: bool = u.spec.goal == "any"
	if u.spec.goal == "horn":  # foghorns first, and houses once there are none
		goals = buildings.keys().filter(func(t: int) -> bool: return buildings[t].spec.has("scares"))
		if not goals.is_empty():
			var to := _follow(u, nav.field_to("horn", goals, false))
			if to >= 0 and buildings.has(to) and (island.center_x(to) - u.x) ** 2 + (island.center_y(to) - u.y) ** 2 < 0.95 * 0.95:
				u.moving = false
				u.fighting = true
				if u.wait <= 0.0:
					u.wait = float(u.spec.cooldown)
					_bite(u, buildings[to])
			if to >= 0:
				return
			goals = []
	for t: int in buildings:
		if (any and not buildings[t].spec.family in ["tree", "cage", "castle"]) or (buildings[t].spec.family == "house" and (not buildings[t].spec.has("eggs") or buildings[t].hp > 0.5)):
			goals.append(t)
	if goals.is_empty():
		return
	var next := _follow(u, nav.field_to("any" if any else "house", goals, false))
	if next < 0:  # the houses are fully walled in by other buildings: break through those
		next = _follow(u, nav.field_to("any", buildings.keys().filter(func(t: int) -> bool: return not buildings[t].spec.family in ["tree", "cage", "castle"]), false))  # never what can't be broken
	if next < 0 and buildings.has(here):  # someone built where their boat was landing: break it from on top
		next = here
	if next >= 0 and buildings.has(next):
		var gx := island.center_x(next) - u.x
		var gy := island.center_y(next) - u.y
		if gx * gx + gy * gy < 0.95 * 0.95:
			u.moving = false
			u.fighting = true
			u.facing = atan2(gy, gx)
			if u.spec.has("climbs") and CoreOldKeep.climb(self, u, next):
				return
			if u.spec.has("unloads") and buildings[next].spec.family in ["wall", "house"]:
				CoreOldKeep.unload(self, u, next)
				return
			if u.spec.has("keg"):  # that is what the barrel is for
				u.dead = true
			elif u.wait <= 0.0:
				u.wait = float(u.spec.cooldown)
				_bite(u, buildings[next])


## Stands off and throws: at soldiers first, then at houses. Returns false when nothing is in reach.
func _foe_shoots(u: CoreUnit) -> bool:
	var reach := float(u.spec.range)
	if u.target != null and (u.target.dead or _distance(u, u.target) > reach or (u.target.spec.get("flying", false) and not u.target.fighting)):
		u.target = null
	if u.target == null and (tick + u.id) % 4 == 0:
		u.target = _nearest(u.x, u.y, reach, true)
	# Every so often they press on, so a lone witch can't trade shots for ever from just out of reach.
	if u.target != null and (tick / 60 + u.id) % 4 != 0:
		u.fighting = true
		u.facing = atan2(u.target.y - u.y, u.target.x - u.x)
		if u.wait <= 0.0:
			_shoot(u)
		return true
	for t: int in buildings:
		var gx := island.center_x(t) - u.x
		var gy := island.center_y(t) - u.y
		if buildings[t].spec.family == "house" and not buildings[t].spec.has("eggs") and gx * gx + gy * gy < reach * reach:
			u.fighting = true
			u.facing = atan2(gy, gx)
			if u.wait <= 0.0:
				u.wait = float(u.spec.cooldown) * (0.85 + rng.unit() * 0.3)
				var flight := 0.18 + sqrt(gx * gx + gy * gy) * 0.26
				_hits.append({"t": flight, "tile": t, "damage": float(u.spec.damage)})
				_events.append({"e": "shot", "k": str(u.spec.get("throws", "hex")), "x": u.x, "y": u.y, "h": 0.3, "tile": t, "t": flight})
			return true
	return false


## Walls and spikes: better buildings shrug off rats, and anything that bites them gets hurt.
func _bite(u: CoreUnit, b: CoreBuilding) -> void:
	if b.spec.has("eggs"):
		_take_egg(u, b)
		return
	if u.spec.has("lights"):
		if b.fire <= 0.0:
			_events.append({"e": "alight", "tile": b.tile})
			meta_version += 1
		b.fire = float(u.spec.lights.seconds)
		b.flames = float(u.spec.lights.damage)
	_hurt_building(b, float(u.spec.damage) * (float(b.spec.rat_damage) if u.kind == "rat" else 1.0) * (float(u.spec.get("gnaws", 1.0)) if b.spec.get("wood", false) else 1.0))
	var spikes := float(b.spec.spikes) + card_power("spikes")
	if spikes > 0.0 and not u.spec.get("ranged", false):
		_hurt(u, spikes)


func _hurt_building(b: CoreBuilding, damage: float) -> void:
	if b.spec.family == "castle":
		CoreGrail.hurt(self, b, damage)
		return
	if b.spec.has("eggs"):
		return  # eggs can only be carried off
	b.hp -= damage
	meta_version += 1
	_events.append({"e": "knock", "tile": b.tile})
	if b.hp <= 0.0 and b.spec.family == "house" and trained("lucky") > _luck_used:
		_luck_used += 1
		b.hp = b.max_hp * 0.5
		_events.append({"e": "lucky", "tile": b.tile})
	if b.hp <= 0.0 and buildings.has(b.tile):
		buildings.erase(b.tile)
		if b.spec.family == "ship" and players.has(b.owner):
			players[b.owner].ship = "sunk"
		if b.spec.family == "house":
			houses_lost += 1
			_lost_this_wave += 1
		if not works.is_empty():
			CoreOldKeep.fell(self, b.tile)
		_events.append({"e": "fell", "tile": b.tile, "kind": b.kind})
		_buildings_changed()


## Circles the island until told where to go, swoops, breathes fire, and climbs away again.
func _step_dragon(u: CoreUnit) -> void:
	var s := u.squad
	u.moving = true
	# Safe while it circles. Low, and in reach of witches, from the swoop until it has climbed away.
	u.fighting = s.goal_x >= 0.0 or (s.wait > 0.0 and s.wait > _foom_every(u) - float(u.spec.low_seconds))
	if s.wait > 0.0:
		var before := ceili(s.wait)
		s.wait -= dt
		if ceili(s.wait) != before:
			meta_version += 1
	if u.wait > 0.0:
		u.wait -= dt
	elif s.goal_x < 0.0:  # little fooms all by itself, at whatever it happens to fly past
		var prey := _nearest(u.x, u.y, float(u.spec.puff_reach), false)
		u.wait = 0.2
		if prey != null:
			u.wait = float(u.spec.puff_every) / _gear_factor(u, "drums")
			var small := float(u.spec.puff_radius)
			for f in units:
				if not f.home and (f.x - prey.x) ** 2 + (f.y - prey.y) ** 2 < small * small:
					_hurt(f, float(u.spec.puff_damage) * _dragon_power(u), s)
			_events.append({"e": "foom", "id": u.id, "x": prey.x, "y": prey.y, "r": small, "t": 0.0})
	var middle := island.size / 2.0
	var tx := s.goal_x
	var ty := s.goal_y
	var pace := float(u.spec.dive_speed)
	s.idle = s.idle + dt if s.auto and s.wait <= 0.0 and s.goal_x < 0.0 and phase == FIGHT else 0.0
	if s.idle >= float(u.spec.foom_alone_after):  # nobody said where, so it picks the biggest crowd by itself
		s.idle = 0.0
		_dive_at_crowd(s, float(u.spec.foom_radius))
	if s.goal_x < 0.0:
		var a := atan2(u.y - middle, u.x - middle) + 0.35
		tx = middle + cos(a) * (middle - 1.6)
		ty = middle + sin(a) * (middle - 1.6)
		pace = float(u.spec.speed)
	pace *= _gear_factor(u, "drums") * dt
	var dx := tx - u.x
	var dy := ty - u.y
	var d := sqrt(dx * dx + dy * dy)
	if d > 0.001:
		u.x = clampf(u.x + dx / d * minf(pace, d), 0.1, island.size - 0.1)
		u.y = clampf(u.y + dy / d * minf(pace, d), 0.1, island.size - 0.1)
		u.facing = atan2(dy, dx)
	if s.goal_x >= 0.0 and d <= pace + 0.05:
		s.wait = _foom_every(u)
		_foom(u, s.goal_x, s.goal_y)
		s.goal_x = -1.0
		s.goal_y = -1.0
		meta_version += 1


func _foom_every(u: CoreUnit) -> float:
	return float(u.spec.foom_every) / _gear_factor(u, "drums") / (1.0 + card_power("breath"))


func _dragon_power(u: CoreUnit) -> float:
	return _gear_factor(u, "magic") * float(rules.dragon_grows[u.squad.grown].power)


func _dive_at_crowd(s: CoreSquad, radius: float) -> void:
	var foes := units.filter(func(f: CoreUnit) -> bool: return not f.home)
	var most := 0
	for i in range(0, foes.size(), maxi(1, foes.size() / 24)):  # a couple of dozen guesses is plenty
		var at: CoreUnit = foes[i]
		var crowd := 0
		for f: CoreUnit in foes:
			crowd += 1 if (f.x - at.x) ** 2 + (f.y - at.y) ** 2 < radius * radius else 0
		if crowd > most:
			most = crowd
			s.goal_x = at.x
			s.goal_y = at.y


func _foom(u: CoreUnit, x: float, y: float) -> void:
	var r := float(u.spec.foom_radius)
	var power := _dragon_power(u)
	for f in units:
		if not f.home and (f.x - x) ** 2 + (f.y - y) ** 2 < r * r:
			_hurt(f, float(u.spec.foom_damage) * power, u.squad)
	for b in boats.duplicate():
		if not b.landed and (b.x - x) ** 2 + (b.y - y) ** 2 < (r + 0.6) ** 2:
			boats.erase(b)
			_events.append({"e": "sunk", "x": b.x, "y": b.y})
	_fires.append({"x": x, "y": y, "r": r, "t": float(u.spec.burn_seconds), "damage": float(u.spec.burn_damage) * power, "by": u.squad})
	_events.append({"e": "foom", "id": u.id, "x": x, "y": y, "r": r, "t": float(u.spec.burn_seconds)})


func _step_fires() -> void:
	for fire in _fires:
		fire.t -= dt
		if tick % 5 == 0:
			for f in units:
				if not f.home and (f.x - fire.x) ** 2 + (f.y - fire.y) ** 2 < fire.r * fire.r:
					_hurt(f, fire.damage * dt * 5.0, fire.by)
	_fires = _fires.filter(func(f: Dictionary) -> bool: return f.t > 0.0)


# ---------------------------------------------------------------- hunters: nets and stolen eggs

## A netted squad can neither move nor fight, but the net keeps off half of what hits it. A friend's squad (or another of your own) walking
## up cuts it loose, all by itself. Nobody stays stuck for ever.
func _throw_net(u: CoreUnit) -> void:
	u.call_wait += dt
	var nets: Dictionary = u.spec.nets
	if u.call_wait < float(nets.every):
		return
	u.call_wait = float(nets.every) - 0.5  # nobody near enough: look again soon
	var hit := 0
	for s in squads:
		if hit < int(nets.squads) and s.netted <= 0.0 and s.net_safe <= 0.0 and s.kind != "dragon" and not s.members.is_empty() and _distance(u, s.members[0]) < float(nets.reach):
			s.netted = float(nets.seconds)
			hit += 1
			meta_version += 1
			_events.append({"e": "net", "x": u.x, "y": u.y, "x2": s.members[0].x, "y2": s.members[0].y, "squad": s.id})
	if hit > 0:
		u.call_wait = 0.0


func _step_nets() -> void:
	for s in squads:
		s.net_safe = maxf(0.0, s.net_safe - dt)
		if s.netted <= 0.0:
			continue
		s.netted -= dt
		var free := s.netted <= 0.0 or s.members.is_empty()
		for other in squads:
			if free or other == s or other.netted > 0.0 or other.kind == "dragon":
				continue
			for m in other.members:
				if _distance(m, s.members[0]) < float(rules.net_help):
					free = true
					break
		if free:
			s.netted = 0.0
			s.net_safe = float(rules.net_safe)
			meta_version += 1
			if not s.members.is_empty():
				_events.append({"e": "unnet", "x": s.members[0].x, "y": s.members[0].y})


func _egg_worth(b: CoreBuilding) -> float:
	return b.max_hp / float(b.spec.eggs)


## One egg off the nest. Most run for a boat with it; whoever has a basket keeps on taking them.
func _take_egg(u: CoreUnit, b: CoreBuilding) -> void:
	if b.hp <= 0.5:
		return
	b.hp = maxf(0.0, b.hp - _egg_worth(b))
	if u.spec.get("gobbles", false):  # eaten on the spot
		eggs_lost += 1
	else:
		u.loot.append(b.tile)
	u.target = null
	meta_version += 1
	nav.forget("house")
	_events.append({"e": "egg_taken", "id": u.id, "tile": b.tile, "crop": b.spec.has("replant"), "eaten": u.spec.get("gobbles", false)})


func _run_with_egg(u: CoreUnit) -> void:
	var here := island.tile_at(u.x, u.y)
	var out: Array = island.landings.map(func(l: Array) -> int: return l[0]).filter(func(t: int) -> bool: return not buildings.has(t))
	if here in out:
		eggs_lost += u.loot.size()
		u.loot.clear()
		u.dead = true
		u.away = true
		meta_version += 1
		_events.append({"e": "egg_gone", "x": u.x, "y": u.y})
		_events.append({"e": "gone", "id": u.id})
		return
	if out.is_empty() or _follow(u, nav.field_to("boats", out, false)) < 0:
		var next := _follow(u, nav.field_to("any", buildings.keys(), false))  # walled in: break out
		if next >= 0 and buildings.has(next) and u.wait <= 0.0:
			u.wait = float(u.spec.cooldown)
			_hurt_building(buildings[next], float(u.spec.damage))


## Straight to a field, over walls and squads, and straight out to sea with what it finds. Only arrows and magic reach it.
func _step_crow(u: CoreUnit) -> void:
	u.wait -= dt
	u.moving = true
	u.fighting = true  # low enough to shoot at
	var goal := -1
	if u.loot.is_empty():
		var best := 999999
		for t: int in buildings:
			if buildings[t].spec.has("eggs") and buildings[t].hp > 0.5 and _far(t, island.tile_at(u.x, u.y)) < best:
				best = _far(t, island.tile_at(u.x, u.y))
				goal = t
		if goal < 0:
			return
		if (island.center_x(goal) - u.x) ** 2 + (island.center_y(goal) - u.y) ** 2 < 0.35 * 0.35:
			u.stun = 1.3  # a peck or two
			_take_egg(u, buildings[goal])
			return
	var x := island.center_x(goal) if goal >= 0 else (0.3 if u.x < island.size / 2.0 else island.size - 0.3)
	var y := island.center_y(goal) if goal >= 0 else u.y
	if goal < 0 and absf(x - u.x) < 0.3:
		eggs_lost += u.loot.size()
		u.loot.clear()
		u.dead = true
		u.away = true
		meta_version += 1
		_events.append({"e": "gone", "id": u.id})
		return
	var dx := x - u.x
	var dy := y - u.y
	var d := maxf(0.01, sqrt(dx * dx + dy * dy))
	u.x += dx / d * minf(d, float(u.spec.speed) * dt)
	u.y += dy / d * minf(d, float(u.spec.speed) * dt)
	u.facing = atan2(dy, dx)


## The eggs roll back to where they came from.
func _drop_eggs(u: CoreUnit) -> void:
	for t: int in u.loot:
		if buildings.has(t):
			buildings[t].hp = minf(buildings[t].max_hp, buildings[t].hp + _egg_worth(buildings[t]))
			_events.append({"e": "egg_back", "x": u.x, "y": u.y, "tile": t})
	u.loot.clear()
	nav.forget("house")
	meta_version += 1


# ---------------------------------------------------------------- the mother dragon

## She flies over in some waves and burns a strip or two. In the last one she has come to fight.
func _call_mother(visit: Dictionary, tough: float) -> void:
	if _mother != null and not _mother.home:
		units.erase(_mother)
	var u := _add_unit("mother", 0.2, island.size / 2.0)
	u.hp *= maxf(0.3, tough)
	u.max_hp = u.hp
	u.angry = int(visit.burns) < 0
	u.burns = 99 if u.angry else int(visit.burns)
	u.beach = visit.get("beach", false)
	u.wait = float(u.spec.first_wait)
	u.mode = "circle"
	_mother = u
	meta_version += 1
	_events.append({"e": "mother", "angry": u.angry})


## circle: round the island, waiting. dive: a strip of ground glows and she flies to one end of it. burn: along the strip, setting it alight.
## land: she rests on the ground, and anyone can reach her. leave: off over the sea. The more she is hurt, the wilder she gets.
func _step_mother(u: CoreUnit) -> void:
	u.wait -= dt
	u.moving = true
	u.fighting = u.angry
	var spec := u.spec
	if spec.has("lasts"):
		var a_second := u.max_hp / float(spec.lasts)
		u.hurt_room = minf(a_second, u.hurt_room + a_second * dt)
	var rage := 0 if u.hp > u.max_hp * 0.6 else (1 if u.hp > u.max_hp * 0.3 else 2)
	if u.angry and _pending_boats.is_empty():  # hunters keep coming for as long as she fights, so it always ends one way or the other
		u.course += dt
		if u.course >= float(spec.raids.every) and units.size() < int(rules.most_foes):
			u.course = 0.0
			_launch_boat(str(spec.raids.kind), int(spec.raids.count))
	var middle := island.size / 2.0
	match u.mode:
		"circle":
			var a := atan2(u.y - middle, u.x - middle) + 0.3
			_fly_to(u, middle + cos(a) * (middle - 2.2), middle + sin(a) * (middle - 2.2), float(spec.speed) * (1.0 + 0.2 * rage))
			if u.wait <= 0.0:
				if u.burns <= 0:
					u.mode = "leave"
					_events.append({"e": "roar", "x": u.x, "y": u.y})
				elif u.angry and u.done >= int(spec.burns_before_rest):
					_go_and_rest(u)
				else:
					_pick_strip(u, 1 if rage == 0 or not u.angry else 2)
		"dive":
			if _fly_to(u, u.strip.x, u.strip.y, float(spec.dive_speed)) and u.wait <= 0.0:
				u.mode = "burn"
				_events.append({"e": "roar", "x": u.x, "y": u.y})
		"burn":
			u.fighting = true
			if _fly_to(u, u.strip.x2, u.strip.y2, float(spec.burn_speed)):
				u.done += 1
				u.burns -= 1
				u.mode = "circle"
				u.wait = float(spec.circle_seconds) * [1.0, 0.75, 0.5][rage]
		"to_rest":
			if _fly_to(u, u.strip.x, u.strip.y, float(spec.speed) * 1.4):
				u.mode = "land"
				u.down = true
				u.wait = float(spec.rest_seconds)
				u.call_wait = 1.0
				u.done = 0
				meta_version += 1
				_events.append({"e": "mother_lands", "x": u.x, "y": u.y})
		"land":
			u.moving = false
			u.call_wait -= dt
			if u.call_wait <= 0.0:
				var prey := _nearest(u.x, u.y, float(spec.range) + float(spec.wide), true)
				if prey != null:
					u.call_wait = float(spec.cooldown)
					u.facing = atan2(prey.y - u.y, prey.x - u.x)
					for f in units:
						if f.home and _distance(u, f) <= float(spec.range) and not f.spec.get("flying", false):
							_hurt_crowd(f, float(spec.damage))
					_events.append({"e": "swing", "id": u.id, "at": prey.id})
			if u.wait <= 0.0:
				u.down = false
				u.mode = "circle"
				u.wait = 1.5
				_events.append({"e": "roar", "x": u.x, "y": u.y})
		"leave":
			if _fly_to(u, 0.2, 0.2, float(spec.speed) * 1.5):
				u.dead = true
				u.away = true
				_events.append({"e": "gone", "id": u.id})


func _fly_to(u: CoreUnit, x: float, y: float, pace: float) -> bool:
	var dx := x - u.x
	var dy := y - u.y
	var d := sqrt(dx * dx + dy * dy)
	if d <= pace * dt + 0.02:
		return true
	u.x = clampf(u.x + dx / d * pace * dt, 0.1, island.size - 0.1)
	u.y = clampf(u.y + dy / d * pace * dt, 0.1, island.size - 0.1)
	u.facing = atan2(dy, dx)
	return false


## Ground to burn: through the biggest crowd of soldiers, or along a beach on her first visits. It glows first, so there is time to run.
func _pick_strip(u: CoreUnit, strips: int) -> void:
	var spec := u.spec
	var wait := float(spec.warning)
	for n in strips:
		var at_x := island.size / 2.0
		var at_y := island.size / 2.0
		var turn := rng.unit() * PI
		if u.beach:
			var l: Array = island.landings[rng.below(island.landings.size())]
			at_x = island.center_x(l[0])
			at_y = island.center_y(l[0])
			turn = atan2(CoreIsland.DX[l[1]], CoreIsland.DY[l[1]])  # along the water, not across it
		else:
			var most := -1
			for s in squads:
				if s.members.is_empty() or s.kind == "dragon":
					continue
				var crowd := rng.below(4)
				for o in units:
					crowd += 1 if o.home and _distance(o, s.members[0]) < 2.0 else 0
				if crowd > most:
					most = crowd
					at_x = s.members[0].x
					at_y = s.members[0].y
		var half := float(spec.strip) / 2.0
		var strip := {"x": clampf(at_x - cos(turn) * half, 0.2, island.size - 0.2), "y": clampf(at_y - sin(turn) * half, 0.2, island.size - 0.2),
			"x2": clampf(at_x + cos(turn) * half, 0.2, island.size - 0.2), "y2": clampf(at_y + sin(turn) * half, 0.2, island.size - 0.2)}
		if n == 0:
			u.strip = strip
		_glows.append({"x": strip.x, "y": strip.y, "x2": strip.x2, "y2": strip.y2, "r": float(spec.strip_wide), "wait": wait + n * 0.6, "t": float(spec.burn_seconds),
			"damage": float(spec.burn_damage), "hit": float(spec.burn_hit), "building": float(spec.burn_building)})
		_events.append({"e": "glow", "x": strip.x, "y": strip.y, "x2": strip.x2, "y2": strip.y2, "r": float(spec.strip_wide), "wait": wait + n * 0.6, "t": float(spec.burn_seconds)})
	u.mode = "dive"
	u.wait = wait


## Tired, she comes down on open ground near a squad.
func _go_and_rest(u: CoreUnit) -> void:
	var best := -1
	var best_score := 1e9
	for t in island.level.size():
		if not can_stand(t) or island.ramp[t] >= 0:
			continue
		var near := 9.0
		for s in squads:
			if s.tile >= 0 and not s.members.is_empty():
				near = minf(near, sqrt((island.center_x(t) - island.center_x(s.tile)) ** 2 + (island.center_y(t) - island.center_y(s.tile)) ** 2))
		var score := absf(near - 2.0) + rng.unit() * 0.5
		if score < best_score:
			best_score = score
			best = t
	u.strip = {"x": island.center_x(best), "y": island.center_y(best)} if best >= 0 else {"x": u.x, "y": u.y}
	u.mode = "to_rest"


func _distance_to_strip(g: Dictionary, x: float, y: float) -> float:
	var wx: float = g.x2 - g.x
	var wy: float = g.y2 - g.y
	var long := wx * wx + wy * wy
	var along := clampf(((x - g.x) * wx + (y - g.y) * wy) / long, 0.0, 1.0) if long > 0.0 else 0.0
	return sqrt((g.x + wx * along - x) ** 2 + (g.y + wy * along - y) ** 2)


## Fire hurts everybody, hunters too.
func _step_glows() -> void:
	for g in _glows:
		if g.wait > 0.0:
			g.wait -= dt
			if g.wait <= 0.0:
				for u in units:
					if not u.spec.get("flying", false) and not u.spec.get("afloat", false) and _distance_to_strip(g, u.x, u.y) < g.r:
						_hurt_crowd(u, float(g.hit) * (1.0 if g.get("rock", false) else _fireproof(u)))
				for b: CoreBuilding in buildings.values():
					if _distance_to_strip(g, island.center_x(b.tile), island.center_y(b.tile)) < g.r + 0.2:
						_hurt_building(b, g.building)
			continue
		g.t -= dt
		if tick % 5 == 0:
			for u in units:
				if not u.spec.get("flying", false) and _distance_to_strip(g, u.x, u.y) < g.r:
					_hurt_crowd(u, float(g.damage) * dt * 5.0 * _fireproof(u))
	_glows = _glows.filter(func(g: Dictionary) -> bool: return g.wait > 0.0 or g.t > 0.0)


func _fireproof(u: CoreUnit) -> float:
	return float(rules.cloak_fire) if u.squad != null and players.has(u.squad.owner) and players[u.squad.owner].perks.cloaks else 1.0


## Nobody kills her. She comes down by her nest, sees that the eggs are safe, and stops fighting.
func _calm_mother() -> void:
	var u := _mother
	u.hp = u.max_hp
	u.home = true
	u.angry = false
	u.down = false
	u.fighting = false
	_glows.clear()
	for f in units:
		if f.target == u:
			f.target = null
		if f.chase == u:
			f.chase = null
	_pay_for_kill(u)
	for s in squads:
		if not s.members.is_empty():
			_did_well(s, int(u.spec.deeds))
	meta_version += 1
	_events.append({"e": "calmed", "x": u.x, "y": u.y})


func _step_calm(u: CoreUnit) -> void:
	var nest := _some_house()
	u.moving = not u.down
	u.fighting = false
	if not u.down and _fly_to(u, clampf(island.center_x(nest) + 1.3, 0.2, island.size - 0.2), clampf(island.center_y(nest) + 1.3, 0.2, island.size - 0.2), float(u.spec.speed)):
		u.down = true
		u.facing = atan2(-1.0, -1.0)


# ---------------------------------------------------------------- the shipwright: a cage, a walk, and a ship

## Stays by the cage and goes for whoever comes near it.
func _step_guard(u: CoreUnit) -> void:
	var here := island.tile_at(u.x, u.y)
	if u.target != null and (u.target.dead or _distance(u, u.target) > 2.8):
		u.target = null
	if u.target == null and (tick + u.id) % 4 == 0:
		u.target = _nearest(u.x, u.y, 2.4, true, here)
	var away := (u.x - island.center_x(u.post)) ** 2 + (u.y - island.center_y(u.post)) ** 2
	if u.target != null and away < 3.0 * 3.0:
		if _distance(u, u.target) <= float(u.spec.range):
			_swing(u)
			return
		if nav.is_near(here, island.tile_at(u.target.x, u.target.y)):
			_walk_to(u, u.target.x, u.target.y)
			return
	u.target = null
	if away > 1.2 * 1.2:
		_follow(u, nav.field_to("cage", [u.post], false))


## With the guards gone, anyone who stands by the cage opens it. Boats keep coming until then, so a fight always ends one way or the other.
func _step_cage() -> void:
	_cage_time += dt
	if _pending_boats.is_empty():
		_cage_raid += dt
		if _cage_raid >= float(rules.cage_raids.every) and units.size() < int(rules.most_foes):
			_cage_raid = 0.0
			_launch_boat(str(rules.cage_raids.kind), int(rules.cage_raids.count))
	var x := island.center_x(cage)
	var y := island.center_y(cage)
	var friend := units.any(func(u: CoreUnit) -> bool: return u.squad != null and u.kind != "dragon" and (u.x - x) ** 2 + (u.y - y) ** 2 < 1.6 * 1.6)
	var fort: bool = buildings[cage].kind == "raider_fort"
	if fort:  # it shoots back until it is taken
		_fort_wait -= dt
		if _fort_wait <= 0.0:
			_fort_wait = 0.3
			var u := _nearest(x, y, float(rules.fort.range), true)
			if u != null:
				_fort_wait = float(rules.fort.every)
				var flight := 0.3 + sqrt((u.x - x) ** 2 + (u.y - y) ** 2) * 0.1
				_hits.append({"t": flight, "unit": u, "damage": float(rules.fort.damage), "splash": float(rules.fort.splash), "foe": true})
				_events.append({"e": "shot", "k": "bolt", "x": x, "y": y, "h": 1.5, "to": u.id, "t": flight})
	if not friend or _nearest(x, y, 1.9, false) != null:
		_cage_open = 0.0
		return
	_cage_open += dt
	if _cage_open < float(rules.cage_opens):
		return
	buildings.erase(cage)
	_buildings_changed()
	if fort:  # theirs a moment ago, ours now
		captive = ""
		_add_building("captured_fort", cage)
		_events.append({"e": "fort_taken", "tile": cage})
		meta_version += 1
		return
	captive = "walking"
	_add_unit("shipwright", x, y)
	_events.append({"e": "freed", "x": x, "y": y})


## He walks to the beach by himself, sits down when raiders are close, and gets to work once he is there. Nobody can hurt him.
func _step_shipwright(u: CoreUnit) -> void:
	u.moving = false
	u.fighting = false
	var home := _some_house()
	if not buildings.has(home):
		return
	var near := (island.center_x(home) - u.x) ** 2 + (island.center_y(home) - u.y) ** 2 < 1.05 ** 2
	if near and captive == "walking":
		captive = "safe"
		meta_version += 1
		_events.append({"e": "aboard", "tile": home})
	if _nearest(u.x, u.y, 1.3, false) != null:
		u.fighting = true  # head down
		return
	if near:
		u.facing = atan2(island.center_y(home) - u.y, island.center_x(home) - u.x)
		u.wait -= dt
		if u.wait <= 0.0:
			u.wait = 1.1
			_events.append({"e": "hammer", "id": u.id, "tile": home})
	elif _follow(u, nav.field_to("shelter", [home], true)) < 0:
		# Someone built all round the ship. He goes as near as he can on foot, then squeezes in between.
		var yard: Array = range(island.level.size()).filter(func(t: int) -> bool: return can_stand(t) and absi(t % island.size - home % island.size) <= 2 and absi(t / island.size - home / island.size) <= 2)
		var here := island.tile_at(u.x, u.y)
		if here in yard or yard.is_empty() or _follow(u, nav.field_to("yard", yard, true)) < 0:
			var dx := island.center_x(home) - u.x
			var dy := island.center_y(home) - u.y
			var stride := float(u.spec.speed) * 0.6 * dt / sqrt(dx * dx + dy * dy)
			u.x += dx * stride
			u.y += dy * stride
			u.moving = true
			u.facing = atan2(dy, dx)


## A building that was set alight. A squad beside it puts the fire out three times as fast.
func _step_burning() -> void:
	if tick % 10 != 0:
		return
	for b: CoreBuilding in buildings.values():
		if b.fire <= 0.0:
			continue
		var helped := units.any(func(u: CoreUnit) -> bool: return u.squad != null and u.kind != "dragon" and (u.x - island.center_x(b.tile)) ** 2 + (u.y - island.center_y(b.tile)) ** 2 < 1.5 * 1.5)
		b.fire -= dt * 10.0 * (3.0 if helped else 1.0)
		_hurt_building(b, b.flames * dt * 10.0)
		if b.fire <= 0.0:
			meta_version += 1


# ---------------------------------------------------------------- siege: boulders, barrels and the catapult ship

## Where a boulder does the most good: the thickest crowd in reach, and big things first. Never what stands too close.
func _crowd(x: float, y: float, reach: float, nearest: float, splash: float, skip: Array) -> CoreUnit:
	var there := units.filter(func(f: CoreUnit) -> bool:
		if f.home or f.dead or f.under or f.spec.has("sneaks") or (f.spec.get("flying", false) and not f.down) or f in skip:
			return false
		var d := (f.x - x) ** 2 + (f.y - y) ** 2
		return d <= reach * reach and d >= nearest * nearest)
	var best: CoreUnit = null
	var most := 0.0
	for i in range(0, there.size(), maxi(1, there.size() / 20)):
		var at: CoreUnit = there[i]
		var worth := 0.0
		for f: CoreUnit in there:
			if (f.x - at.x) ** 2 + (f.y - at.y) ** 2 < splash * splash:
				worth += float(f.spec.get("worth", 1.0)) + float(f.spec.get("deeds", 1)) * 0.2
		for s: CoreUnit in skip:  # three comets, three places
			if (s.x - at.x) ** 2 + (s.y - at.y) ** 2 < splash * splash:
				worth *= 0.3
		if worth > most:
			most = worth
			best = at
	return best


## Rolls to its post, then throws over everybody's heads. Whoever gets close is hit with a big wrench instead.
func _step_catapult(u: CoreUnit) -> void:
	u.wait -= dt
	u.moving = false
	u.fighting = false
	if u.squad.netted > 0.0:
		u.target = null
		return
	var lob: Dictionary = u.spec.lob
	var post := u.squad.tile
	var here := island.tile_at(u.x, u.y)
	if here != post and _follow(u, nav.field_to("t%d" % post, [post], true)) >= 0:
		return
	var close := _nearest(u.x, u.y, float(u.spec.range) + 0.3, false, here)
	if close != null:
		u.target = close
		_swing(u)
		return
	u.target = null
	if u.wait <= 0.0:
		u.wait = 0.25
		var reach := float(lob.range) + (island.level[here] - 1) * float(rules.high_range_bonus) + gear_level("bows") * float(gear_specs.bows.reach)
		var at := _crowd(u.x, u.y, reach, float(lob.min), float(lob.splash), [])
		if at != null:
			u.wait = float(lob.every) * (0.9 + rng.unit() * 0.2) / _gear_factor(u, "drums")
			u.facing = atan2(at.y - u.y, at.x - u.x)
			var flight := 0.55 + _distance(u, at) * 0.13
			_hits.append({"t": flight, "unit": at, "damage": float(lob.damage) * _gear_factor(u, "bows") * (1.0 + card_power("boulders")), "splash": float(lob.splash) * (1.0 + card_power("boulders") * 0.6), "by": u.squad})
			_events.append({"e": "shot", "k": "boulder", "x": u.x, "y": u.y, "h": 0.45, "to": at.id, "t": flight, "id": u.id})
			return
		if _throw_at_castle(u.x, u.y, 0.45, reach, float(lob.damage) * _gear_factor(u, "bows"), u.id):
			u.wait = float(lob.every)
			return
	_walk_to(u, island.center_x(post) + _slot_x(u.slot, u.kind) + u.squad.nudge, island.center_y(post) + _slot_y(u.slot, u.kind) + u.squad.nudge)


func _throw_at_castle(x: float, y: float, h: float, reach: float, damage: float, id := -1) -> bool:
	var t := CoreGrail.target_for(self, x, y, reach + 0.6)
	if t < 0:
		return false
	var flight := 0.55 + sqrt((island.center_x(t) - x) ** 2 + (island.center_y(t) - y) ** 2) * 0.13
	_hits.append({"t": flight, "tile": t, "damage": damage * float(rules.grail.stones)})
	_events.append({"e": "shot", "k": "boulder", "x": x, "y": y, "h": h, "tile": t, "t": flight}.merged({"id": id} if id >= 0 else {}))
	return true


## A barrel of powder goes off wherever its carrier falls: among his friends, if you are quick.
func _blow_up(u: CoreUnit) -> void:
	var keg: Dictionary = u.spec.keg
	_events.append({"e": "dust" if keg.has("nap") else "boom", "x": u.x, "y": u.y})
	for f in units:
		if f != u and not f.dead and not f.spec.get("flying", false) and _distance(u, f) < float(keg.radius):
			_hurt_crowd(f, float(keg.damage))
			if f.home and keg.has("nap"):
				f.stun = maxf(f.stun, float(keg.nap))
	for b: CoreBuilding in buildings.values():
		if (island.center_x(b.tile) - u.x) ** 2 + (island.center_y(b.tile) - u.y) ** 2 < float(keg.radius) ** 2:
			_hurt_building(b, float(keg.building))


## The way round the island for a ship: just off the shore, without sharp turns.
func _chart() -> void:
	var middle := island.size / 2.0
	var shore: Array[float] = []
	for i in 48:
		var a := TAU * i / 48.0
		var far := 0.0
		for n in island.size * 4:
			var d := n * 0.25
			var t := island.tile_at(middle + cos(a) * d, middle + sin(a) * d)
			if t >= 0 and island.level[t] > 0:
				far = d
		shore.append(far)
	_ring.clear()
	for i in 48:
		var far := 0.0
		for n in range(-3, 4):
			far = maxf(far, shore[posmod(i + n, 48)])
		_ring.append(far + 1.0)


## [x, y] of a point on that way round.
func _at_sea(course: float) -> Array[float]:
	var middle := island.size / 2.0
	var at := fposmod(course, TAU) / TAU * 48.0
	var far := lerpf(_ring[int(at) % 48], _ring[(int(at) + 1) % 48], at - floorf(at))
	return [clampf(middle + cos(course) * far, 0.15, island.size - 0.15), clampf(middle + sin(course) * far, 0.15, island.size - 0.15)]


func _call_ship(kind: String, tough: float) -> void:
	_chart()
	var course := rng.unit() * TAU
	var at := _at_sea(course)
	var u := _add_unit(kind, at[0], at[1])
	u.course = course
	u.hp *= maxf(0.3, tough)
	u.max_hp = u.hp
	u.wait = float(u.spec.first_wait)
	meta_version += 1
	if u.spec.has("boss"):
		_events.append({"e": "ship", "x": u.x, "y": u.y})
		_events.append({"e": "boss", "kind": kind})
	else:
		_events.append({"e": "gunboat", "x": u.x, "y": u.y})


## Sails round and round. Every few seconds it marks a few spots on the island, and boulders come down there. It also sends boats.
## The more it is hurt, the faster it throws. It never lands: arrows, magic, dragons and boulders are what reach it.
func _step_ship(u: CoreUnit) -> void:
	var spec := u.spec
	if not held and spec.has("boss") and players.values().any(func(p: Dictionary) -> bool: return not p.perks.kraken.is_empty()) and u.wait < 2.0:
		held = true  # too big to pull under, but a tame kraken holds her still for a moment
		u.stun = 5.0
		_events.append({"e": "kraken_grab", "x": u.x, "y": u.y, "queen": false, "holds": true, "t": 5.0})
	u.wait -= dt
	u.moving = true
	var a_second := u.max_hp / float(spec.lasts)
	u.hurt_room = minf(a_second, u.hurt_room + a_second * dt)
	var rage := 0 if u.hp > u.max_hp * 0.66 else (1 if u.hp > u.max_hp * 0.33 else 2)
	u.course += float(spec.speed) / (island.size / 2.0) * dt
	var at := _at_sea(u.course)
	var ahead := _at_sea(u.course + 0.12)
	u.x = at[0]
	u.y = at[1]
	u.facing = atan2(ahead[1] - at[1], ahead[0] - at[0])
	if u.wait <= 0.0:
		u.wait = float(spec.fire_every) * [1.0, 0.85, 0.7][rage]
		_take_aim(u, 1 + rage + (1 if players.size() >= 3 else 0) if spec.has("boss") else 1)
	if not spec.has("raids"):
		return
	u.call_wait += dt
	if u.call_wait >= float(spec.raids.every) and units.size() < int(rules.most_foes):
		u.call_wait = 0.0
		_launch_boat(str(spec.raids.kind), int(spec.raids.count) + rage * 2)


## The marks show first, so there is time to step aside. Towers make good targets, and so do crowds.
func _take_aim(u: CoreUnit, stones: int) -> void:
	var spec := u.spec
	var spots: Array = []
	for t: int in buildings:
		if buildings[t].spec.family != "wall":
			spots.append([island.center_x(t), island.center_y(t)])
	for s in squads:
		if not s.members.is_empty() and s.kind != "dragon":
			spots.append([s.members[0].x, s.members[0].y])
	for i in stones:
		if spots.is_empty():
			return
		var at: Array = spots.pop_at(rng.below(spots.size()))
		var wait := float(spec.warning) + i * 0.45
		_glows.append({"x": at[0], "y": at[1], "x2": at[0], "y2": at[1], "r": float(spec.blast), "wait": wait, "t": 0.0, "damage": 0.0, "hit": float(spec.hit), "building": float(spec.building), "rock": true})
		_events.append({"e": "aim", "id": u.id, "x": at[0], "y": at[1], "r": float(spec.blast), "wait": wait})


func _step_sheep(u: CoreUnit) -> void:
	u.moving = false
	var near := _nearest(u.x, u.y, 0.5, false)
	if near != null:
		u.dead = true  # goes off in _sweep_dead, the same as when something bites it
		return
	var goals := {}
	for f in units:
		if not f.home and not f.spec.get("afloat", false):
			goals[island.tile_at(f.x, f.y)] = true
	var here := island.tile_at(u.x, u.y)
	if goals.has(here):
		near = _nearest(u.x, u.y, 1.5, false)
		if near != null:
			_walk_to(u, near.x, near.y)
	elif not goals.is_empty():
		# The enemy moves, so this field is worked out fresh, a few times a second.
		if tick >= _sheep_field_until:
			_sheep_field_until = tick + 6
			nav.forget("sheep")
		_follow(u, nav.field_to("sheep", goals.keys(), true))
	elif (tick / 40 + u.id) % 3 == 0:  # nothing to do: graze about
		_walk_to(u, island.center_x(here) + sin(u.id * 1.7 + tick / 40) * 0.35,
			island.center_y(here) + cos(u.id * 2.3 + tick / 40) * 0.35)


func _explode(u: CoreUnit) -> void:
	_events.append({"e": "boom", "x": u.x, "y": u.y})
	var r := float(u.spec.blast_radius)
	for f in units:
		if not f.home and not f.dead and not f.under:
			var d := _distance(u, f)
			if d < r:
				_hurt(f, float(u.spec.blast_damage) * (1.0 - 0.6 * d / r))


func _push_apart() -> void:
	for i in units.size():
		var u := units[i]
		if (i + tick) % 2 == 0 or u.under or u == kraken or u.spec.get("flying", false) or u.spec.get("afloat", false):
			continue
		if (u.kind in ["catapult", "my_ram", "kings_ram"] and u.moving) or (u == giant and u.beach):  # a rolling machine is not shoved: at a corner that held one back for ever. Others step aside
			continue
		var here := island.tile_at(u.x, u.y)
		var px := 0.0
		var py := 0.0
		var r := float(u.spec.radius)
		for ty in range(maxi(0, floori(u.y - 0.25)), mini(island.size - 1, floori(u.y + 0.25)) + 1):
			for tx in range(maxi(0, floori(u.x - 0.25)), mini(island.size - 1, floori(u.x + 0.25)) + 1):
				for v: CoreUnit in _buckets[ty * island.size + tx]:
					if v == u or v == kraken or v.spec.get("flying", false) or v.spec.get("afloat", false):
						continue
					var dx := u.x - v.x
					var dy := u.y - v.y
					var gap := r + float(v.spec.radius)
					var d2 := dx * dx + dy * dy
					if d2 < gap * gap:
						if d2 < 0.00001:
							dx = 0.01 if u.id > v.id else -0.01
							d2 = 0.0001
						var d := sqrt(d2)
						px += dx / d * (gap - d)
						py += dy / d * (gap - d)
		if px != 0.0 or py != 0.0:
			_try_move(u, clampf(px * 0.6, -0.08, 0.08), clampf(py * 0.6, -0.08, 0.08))


func _step_buildings() -> void:
	_quiet = units.filter(func(u: CoreUnit) -> bool: return u.spec.has("hushes") and not u.dead)
	for b: CoreBuilding in buildings.values():
		if not b.spec.has("attack"):
			continue
		if _hushed(b):
			continue
		b.wait -= dt
		if b.wait > 0.0:
			continue
		var x := island.center_x(b.tile)
		var y := island.center_y(b.tile)
		var reach := range_of(b.kind, b.tile)
		if b.spec.has("sinks") and phase == FIGHT:  # boats first: whoever drowns does not land
			var boat := CoreShip.boat_near(self, x, y, reach)
			if not boat.is_empty():
				b.targets.clear()
				b.wait = float(b.spec.cooldown) / (1.0 + card_power("crews"))
				for i in int(b.spec.shots):
					CoreShip.at_boat(self, boat, x, y, b.spec, (0.5 if b.spec.has("min_range") else 0.0) + i * 0.1)
				continue
		var tower_gear := _tower_gear(b.kind)
		var beam: bool = b.spec.attack == "beam"
		if not beam:
			b.targets.clear()  # beams stay on one enemy until it falls; the rest pick afresh
		b.targets = b.targets.filter(func(u: CoreUnit) -> bool:
			return not u.dead and not u.under and (u.x - x) ** 2 + (u.y - y) ** 2 <= reach * reach)
		var lobs: bool = b.spec.has("min_range")
		while b.targets.size() < int(b.spec.shots):
			_only_row = b.tile / island.size if b.spec.family == "garden" else -1
			var more := _crowd(x, y, reach, float(b.spec.min_range), float(b.spec.splash), b.targets) if lobs else _nearest(x, y, reach, false, -1, b.targets)
			_only_row = -1
			if more == null:
				break
			b.targets.append(more)
		if b.targets.is_empty():
			b.wait = 0.2
			if lobs and _throw_at_castle(x, y, float(b.spec.muzzle), reach, float(b.spec.damage)):
				b.wait = float(b.spec.cooldown)
			continue
		b.wait = float(b.spec.cooldown) / (1.0 + card_power("crews"))
		var damage := float(b.spec.damage) * (1.0 + card_power("boulders") if lobs else 1.0)
		var wide := float(b.spec.get("splash", 0.0)) * (1.0 + card_power("boulders") * 0.6 if lobs else 1.0)
		var fiery: bool = trained("fire") > 0 and b.spec.attack in ["arrow", "bolt"]  # the card is for towers too
		if tower_gear != "":
			damage *= 1.0 + gear_level(tower_gear) * float(gear_specs[tower_gear].per_level)
		for i in b.targets.size():
			var u := b.targets[i]
			if beam:
				_hurt(u, damage)
				_events.append({"e": "beam", "tile": b.tile, "n": i, "to": u.id, "t": b.wait + 0.05})
			else:
				if u.spec.get("flying", false) and tower_gear == "bows" and players.values().any(func(p: Dictionary) -> bool: return p.perks.sky):
					damage *= float(rules.sky_power)
				var flight := (0.75 + i * 0.12 if lobs else 0.2) + sqrt((u.x - x) ** 2 + (u.y - y) ** 2) * (0.07 if b.spec.attack == "bolt" else 0.13)
				_hits.append({"t": flight, "unit": u, "damage": damage, "splash": float(cards.fire.reach) if fiery else wide, "burn": b.spec.get("burn", {})})
				_events.append({"e": "shot", "k": "fire" if fiery else b.spec.attack, "x": x, "y": y, "h": float(b.spec.muzzle), "to": u.id, "t": flight})


## Shh! A tower with a husher near it holds its breath.
func _hushed(b: CoreBuilding) -> bool:
	var was := b.hushed
	b.hushed = _quiet.any(func(u: CoreUnit) -> bool: return (u.x - island.center_x(b.tile)) ** 2 + (u.y - island.center_y(b.tile)) ** 2 < float(u.spec.hushes) ** 2)
	if b.hushed != was:
		meta_version += 1
		if b.hushed:
			_events.append({"e": "hushed", "tile": b.tile})
	return b.hushed


## Which gear helps a tower: bows for arrows and bolts, magic for fire and beams.
func _tower_gear(kind: String) -> String:
	return {"arrow": "bows", "bolt": "bows", "boulder": "bows", "comet": "bows", "fire": "magic", "beam": "magic"}.get(building_specs[kind].get("attack", ""), "")


func range_of(kind: String, tile: int) -> float:
	var extra := 0.0
	if _tower_gear(kind) == "bows":
		extra = gear_level("bows") * float(gear_specs.bows.reach)
	if building_specs[kind].get("attack", "") in ["arrow", "bolt"]:
		extra += card_power("keen")
	if building_specs[kind].get("attack", "") in ["arrow", "bolt"] and players.values().any(func(p: Dictionary) -> bool: return p.perks.sky):
		extra += float(rules.sky_reach)
	return float(building_specs[kind].range) + (island.level[tile] - 1) * float(rules.high_range_bonus) + extra


func _step_hits() -> void:
	for h in _hits:
		h.t -= dt
		if h.t > 0.0:
			continue
		if h.has("boat"):
			CoreShip.hit_boat(self, h.boat, h.damage)
			continue
		if h.has("tile"):
			if buildings.has(h.tile):
				_hurt_building(buildings[h.tile], h.damage)
			continue
		var u: CoreUnit = h.unit
		if h.get("splash", 0.0) > 0.0:
			for f in units:
				if f.home == h.get("foe", false) and _distance(f, u) <= h.splash and not (h.get("foe", false) and f.spec.get("flying", false)):
					if f.home:
						_hurt_crowd(f, h.damage)
					else:
						_hurt(f, h.damage, h.get("by"))
			if not h.get("burn", {}).is_empty() and not u.spec.get("afloat", false):  # the sea doesn't burn
				_fires.append({"x": u.x, "y": u.y, "r": h.splash, "t": float(h.burn.seconds), "damage": float(h.burn.damage), "by": null})
				_events.append({"e": "burning", "x": u.x, "y": u.y, "r": h.splash, "t": float(h.burn.seconds)})
		elif rng.unit() < float(u.spec.get("arrow_block", 0.0)) + (float(rules.grail.shield) if u.squad != null and players.has(u.squad.owner) and players[u.squad.owner].perks.get("shield", false) else 0.0):
			if not u.dead:
				_events.append({"e": "block", "to": u.id})  # caught on a shield
		else:
			_hurt(u, h.damage, h.get("by"))
	_hits = _hits.filter(func(h: Dictionary) -> bool: return h.t > 0.0)


## Soldiers standing beside a house get reinforcements, faster when no fight is on.
func _step_heal() -> void:
	for s in squads:
		if s.members.is_empty():
			continue
		var full := s.members.size() >= squad_size(s)
		if s.kind == "bunny" and not full and _nearest(s.members[0].x, s.members[0].y, 3.0, false) == null:  # left in peace, there are soon more
			s.song += dt
			if s.song >= float(rules.bunny_seconds):
				s.song = 0.0
				_add_member(s, island.center_x(s.tile), island.center_y(s.tile))
				meta_version += 1
				continue
		if phase == LULL or phase == PREP:
			for m in s.members:
				m.hp = minf(m.max_hp, m.hp + 6.0 * dt)
		var songs := trained("song")
		if songs > 0 and not full and s.tile >= 0:
			s.song += dt * songs
			if s.song >= float(cards.song.seconds):
				s.song = 0.0
				_add_member(s, island.center_x(s.tile), island.center_y(s.tile))
				meta_version += 1
				continue
		if full or s.tile < 0 or not _beside(s.tile, func(k: String) -> bool: return building_specs[k].family == "house"):
			s.heal = 0.0
			continue
		s.heal += dt * (1.0 if phase == LULL else 0.25)
		if s.heal >= float(rules.heal_every) * (4.0 if s.kind in ["catapult", "my_ram"] else 1.0):
			s.heal = 0.0
			_add_member(s, island.center_x(s.tile), island.center_y(s.tile))
			meta_version += 1


func _sweep_dead() -> void:
	# Exploding sheep can set off other sheep, so go round until nothing new dies.
	var burst := true
	while burst:
		burst = false
		for u in units:
			if u.dead and u.kind == "sheep" and u.fighting == false:
				u.fighting = true  # marks it as already gone off
				_explode(u)
				burst = true
			elif u.dead and u.spec.has("keg") and u.done == 0 and not u.away:
				u.done = 1
				_blow_up(u)
				burst = true
	var gone := false
	for u in units.duplicate():
		if u.dead:
			gone = true
			if u.spec.has("splits") and not u.away:  # it falls to pieces, and the pieces get up
				for i in int(u.spec.splits.count):
					var bit := _add_unit(str(u.spec.splits.kind), u.x + cos(i * 2.1) * 0.25, u.y + sin(i * 2.1) * 0.25)
					bit.stun = 0.9
				_events.append({"e": "crumbled", "x": u.x, "y": u.y})
			if -1 in u.loot:
				CoreFlock.drop(self, u)
			u.target = null
			u.chase = null
			if not u.home and phase == FIGHT and not u.away:
				_pay_for_kill(u)
			if not u.loot.is_empty():
				_drop_eggs(u)
			if u.squad != null:
				u.squad.members.erase(u)
				meta_version += 1
				if u.squad.members.size() == 1 and phase == FIGHT and not u.squad.kind in ["catapult", "my_ram"] and lawn.is_empty():
					u.squad.members[0].fleeing = true
			if u.kind == "dragon":
				_events.append({"e": "downed", "id": u.id, "x": u.x, "y": u.y, "owner": u.squad.owner if u.squad != null else -1})
			if u == _mother:
				_mother = null
			if u.kind != "sheltered" and not u.away:
				_events.append({"e": "died", "id": u.id})
	if gone:
		units = units.filter(func(u: CoreUnit) -> bool: return not u.dead)


# ---------------------------------------------------------------- what the view and the network see

func meta() -> Dictionary:
	return {
		"phase": phase, "trip": trip, "place": place, "paused": paused, "paused_by": paused_by, "wave": wave, "waves": 0 if endless or not hunt.is_empty() else waves.size(), "boss_next": _boss_of(wave + 1), "next_in": ceili(lull_left),
		"grail": {} if grail.is_empty() else {"part": grail.part, "state": grail.state, "by": grail.by, "towers": CoreGrail._towers(self).size(), "gates": CoreGrail.gates_left(self).size()}, "hunt": {} if hunt.is_empty() else {"pool": hunt.pool, "caged": hunt.caged}, "works": works.filter(func(w: Dictionary) -> bool: return w.state != "done").map(func(w: Dictionary) -> Dictionary: return {"tile": w.tile, "kind": w.kind, "asked": w.state == "asked"}), "burrows": burrows.values(), "doors": doors, "lawn": lawn.get("boulders", {}).keys(), "mother": _mother != null and _mother.angry, "siege": knows_siege(), "locked": gated().filter(func(k: String) -> bool: return not knows(k)), "flock": {} if flock.is_empty() else {"meadow": flock.meadow, "few": flock.few, "count": CoreFlock.count(self)}, "captive": captive, "timber": timber.get("spots", {}).keys().map(func(t: int) -> Array: return [t, timber.spots[t]]), "cage": cage, "eggs_lost": eggs_lost, "squad_cap": squad_cap(), "houses_lost": houses_lost, "relic": relic, "relic_tile": relic_tile,
		"early": early_bonus(), "endless": endless, "stay": votes_for("stay"), "sail": votes_for("sail"), "enough": players.size() / 2 + 1,
		"players": players.values().map(func(p: Dictionary) -> Dictionary:
			var out := p.duplicate(true)
			out.vote = votes.get(p.id, "")
			return out),
		"squads": squads.map(func(s: CoreSquad) -> Dictionary: return {
			"id": s.id, "owner": s.owner, "kind": s.kind, "tile": s.tile, "count": s.members.size(), "each": reinforce_cost(s), "wait": ceili(maxf(0.0, s.wait)),
			"max": squad_size(s), "level": s.level, "villagers": s.villagers, "leader": s.leader, "netted": s.netted > 0.0, "dragon": str(s.who.get("dragon", {}).get("name", "")), "auto": s.auto, "size": float(rules.dragon_grows[s.grown].size) if s.kind == "dragon" else 1.0, "animal": s.animal, "shifted": s.base != "", "base": s.base, "hp": snappedf(s.members[0].hp / s.members[0].max_hp, 0.1) if s.kind == "my_giant" and not s.members.is_empty() else 1.0, "sid": s.sid, "deeds": s.deeds, "beaten": s.beaten}),
		"buildings": buildings.values().map(func(b: CoreBuilding) -> Dictionary: return {
			"id": b.id, "kind": b.kind, "tile": b.tile, "hp": snappedf(maxf(0.0, b.hp / b.max_hp), 0.01), "repair": repair_cost(b), "owner": b.owner, "sell": sell_value(b), "fire": b.fire > 0.0, "hushed": b.hushed,
			"bonus": b.bonus.duplicate()}),
	}
