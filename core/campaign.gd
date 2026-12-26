class_name CoreCampaign
extends RefCounted
## One player's campaign: their home island, what they earned, and what they keep forever. No battles happen here; this only
## says how a battle should start (trip_setup, attack_setup, perks) and what comes of it (finish).
## See docs/CAMPAIGN.md. Numbers are in data/campaign.json. Saving to disk is game/save.gd's job.

const FACT := 2654435761  # spreads the campaign's seed over its islands

var data: Dictionary  # everything from data/
var book: Dictionary  # data/campaign.json
var home := {}  # this campaign: ends when it is won and a keepsake is chosen
var forever := {"version": 1, "keepsakes": []}  # outlives every campaign: [{id, season}]
var maps: Array = []  # CoreMaps the family made: a trip sometimes lands on one. Not saved here


func _init(p_data: Dictionary) -> void:
	data = p_data
	book = data.campaign


func begun() -> bool:
	return not home.is_empty()


# ---------------------------------------------------------------- starting, and the home island

## A fresh island, with whatever your keepsakes give you.
func start(seed_value: int) -> void:
	home = {"version": int(book.save_version), "seed": seed_value, "trips": 0, "gold": int(book.start_gold), "hearts": 0, "hearts_won": 0, "dares": 0,
		"units": {}, "squads": [], "next_sid": 1, "buildings": [], "won": false, "offer": [], "slopes": [], "quest": _no_quests(), "met": [], "sailed": 0, "animals": [], "picks": 0, "farm_size": 0, "farm_was": 0, "kraken": {}, "pool": 0, "egg": false, "dragon": {}, "ship": {}, "crown": "", "knows": []}
	home.slopes = _fresh_slopes(home)
	for kind: String in book.start_units:
		home.units[kind] = 1
	for kind: String in book.start_squads:
		_add_squad(kind)
	fill_boat()
	home.buildings.append({"kind": "keep1", "tile": _middle_spot()})
	for k: Dictionary in forever.keepsakes:
		match str(k.id):
			"spear_banner": _learn("spear")
			"golden_pick": _gift("mine")
			"magic_seeds":
				home.quest.farm = book.quests.farm.islands.size()
				home.farm_size = mini(3, int(home.farm_size) + 1)
				_gift("farm")
			"kraken_whistle":
				home.quest.kraken = book.quests.kraken.islands.size()
				_kraken_joins()
			"mage_hat":
				home.quest.mage = book.quests.mage.islands.size()
				_learn("mage")
				_learn_from("mage")
			"kings_crown":
				home.quest.grail = book.quests.grail.islands.size()
				home.crown = "king"
			"shepherd_bell":
				home.quest.sheep = book.quests.sheep.islands.size()
				_gift("fold")
			"golden_trowel": home.quest.keep = book.quests.keep.islands.size()
			"lucky_heart": home.hearts += 1
			"treasure_chest": home.gold += int(book.chest_gold)
			"dragon_egg":
				home.quest.dragon = book.quests.dragon.islands.size()
				home.egg = true
			"fox_bell":
				home.quest.fox = book.quests.fox.islands.size()
				home.picks = 1
			"giant_flower":
				home.quest.giant = book.quests.giant.islands.size()
				_giant_joins()
			"siege_plans": home.quest.siege = book.quests.siege.islands.size()
			"ship_wheel":
				home.quest.boat = maxi(1, int(home.quest.boat))  # the first ship. Bigger ones you win yourself
				_launch_ship()
				fill_boat()


func _no_quests() -> Dictionary:
	var out := {}
	for q: String in book.quests:
		out[q] = 0
	return out


func quest_done(q: String) -> bool:
	return int(home.quest[q]) >= book.quests[q].islands.size()


# ---------------------------------------------------------------- learning to build, step by step

## A new island starts with little: rock and arrow towers, wooden walls and a forge. Every trip you win teaches you the next thing on the list
## (book.learn), and a quest may teach more (book.learn_from). Then you can build it at home and on every trip.
func knows(kind: String) -> bool:
	return not data.buildings.has(kind) or not data.buildings[kind].has("learn") or kind in home.knows


## Everything there is to learn: what a home from before all this knows already.
func all_there_is() -> Array:
	return data.buildings.keys().filter(func(k: String) -> bool: return data.buildings[k].has("learn"))


## What the next trip will teach, or "".
func next_to_learn() -> String:
	for kind: String in book.learn:
		if not kind in home.knows:
			return kind
	return ""


func _learn_from(quest: String) -> void:
	for kind: String in book.learn_from[quest]:
		if not kind in home.knows:
			home.knows.append(kind)


## In a few words, what opens this.
func how_to_learn(kind: String) -> String:
	return "Save the mage college on a trip" if str(data.buildings[kind].learn) == "mage" else "Win a trip" + ("" if kind == next_to_learn() else ", and then another")


## A squad of one, who takes a place on the boat like any other. {} while there is none.
func my_giant() -> Dictionary:
	for s: Dictionary in home.squads:
		if s.kind == "my_giant":
			return s
	return {}


## Quests that go on giving after they are won: each time you meet the fox again you unlock another animal.
func more_from(q: String) -> bool:
	match q:
		"fox": return quest_done("fox") and home.animals.size() + int(home.picks) < book.animals.size()
		"farm": return quest_done("farm") and int(home.farm_size) < 3
	return false


func has_den() -> bool:
	return home.buildings.any(func(b: Dictionary) -> bool: return b.kind == "fox_den")


## Spends one of the fox's gifts.
func unlock_animal(kind: String) -> String:
	if int(home.picks) < 1:
		return "find the fox again first"
	if not kind in book.animals or kind in home.animals:
		return "you have that one already"
	home.picks -= 1
	home.animals.append(kind)
	for s: Dictionary in home.squads:  # so there is something to try right away
		if str(s.get("animal", "")) == "" and s.kind != "my_giant":
			s.animal = kind
	return ""


## Dogs and cats fight alike: whoever has one has both.
func animal_choices() -> Array:
	var out: Array = home.animals.duplicate()
	if "dog" in out:
		out.insert(out.find("dog") + 1, "cat")
	return out


func set_animal(sid: int, kind: String) -> String:
	var s := squad(sid)
	if s.is_empty() or s.kind == "my_giant":
		return "no such squad"
	if kind != "" and not kind in animal_choices():
		return "you haven't unlocked that one"
	s.wild = kind != ""
	if kind != "":
		s.animal = kind
	return ""


## An animal at home already, and when the battle starts. A dragon or a giant stays what it is.
func is_wild(s: Dictionary) -> bool:
	return s.get("wild", false) and str(s.get("animal", "")) in animal_choices() and s.kind != "my_giant" and rider() != int(s.sid)


## What a squad can turn into in battle. Once you have an animal, every squad has one.
func _animal_of(s: Dictionary) -> Dictionary:
	var all := animal_choices()
	if all.is_empty() or not quest_done("fox") or s.kind == "my_giant":
		return {}
	return {"animal": s.animal if str(s.get("animal", "")) in all else all[0], "wild": is_wild(s)}


func _kraken_joins() -> void:
	if home.kraken.is_empty():
		home.kraken = {"name": book.kraken_names[_roll(61) % book.kraken_names.size()], "grown": 0}


func name_kraken(called: String) -> void:
	if not home.kraken.is_empty() and called.strip_edges() != "":
		home.kraken.name = called.strip_edges().left(14)


## The atoll is a long battle: whoever is there when the kraken reaches a new pool can start from that pool next time.
func reached_pool(pool: int) -> void:
	if not quest_done("kraken"):
		home.pool = clampi(maxi(int(home.pool), pool), 0, 3)
		if not "kraken" in home.met:
			home.met.append("kraken")


func _giant_joins() -> void:
	if my_giant().is_empty():
		home.squads.append({"sid": int(home.next_sid), "name": book.giant_names[_roll(47) % book.giant_names.size()], "kind": "my_giant", "level": 1, "deeds": 0, "rest": 0, "aboard": false, "crew": false, "ram": false})
		home.next_sid = int(home.next_sid) + 1


func name_giant(called: String) -> void:
	if not my_giant().is_empty() and called.strip_edges() != "":
		my_giant().name = called.strip_edges().left(14)


func island() -> CoreIsland:
	return _island_of(home)


## slopes: [[tile, direction]] added to shorten the walk. Saved with the home, so what is built there never ends up on a slope.
func _island_of(h: Dictionary) -> CoreIsland:
	var isle := CoreIsland.generate(int(book.home_size), int(h.seed), false)
	for s: Array in h.slopes:
		isle.ramp[int(s[0])] = int(s[1])
	isle._find_landings()
	return isle


func _fresh_slopes(h: Dictionary) -> Array:
	var built := {}
	for b: Dictionary in h.buildings:
		built[int(b.tile)] = true
	return CoreIsland.generate(int(book.home_size), int(h.seed), false).add_shortcuts(CoreRng.new(int(h.seed) + 17), built)


## Slopes from a save or a friend: only ones that fit this island, or a fresh set for a home from before 0.7.1.
func _good_slopes(list: Variant, h: Dictionary) -> Array:
	if not list is Array:
		return _fresh_slopes(h)
	var isle := CoreIsland.generate(int(book.home_size), int(h.seed), false)
	var good: Array = []
	for s: Variant in list.slice(0, int(book.most_slopes)):
		if s is Array and s.size() == 2:
			var spot := [_number(s[0], -1), _number(s[1], -1)]
			if spot in isle._ramp_spots() and not h.buildings.any(func(b: Dictionary) -> bool: return b.tile == spot[0]):
				isle.ramp[spot[0]] = spot[1]
				good.append(spot)
	return good


## A battle that never starts: it shows the home island and knows where things may be built.
func home_sim() -> CoreSim:
	return CoreSim.new(data, int(home.seed), {"trip": {"kind": "home"}, "island": island(), "buildings": home.buildings})


## Puts my squads on the home island: whoever is coming along waits beside the boat, the rest stay near the hall. posts: sid -> tile, for
## those who were told to stand somewhere. Returns where the boat lies: [tile, direction out to sea].
func muster(sim: CoreSim, posts := {}) -> Array:
	sim.squads.clear()
	sim.units.clear()
	var hall := int(home.buildings[0].tile)
	var berth: Array = []
	for l: Array in sim.island.landings:
		if sim.can_stand(l[0]) and (berth.is_empty() or _apart(l[0], hall) < _apart(berth[0], hall)):
			berth = l
	for s: Dictionary in home.squads:
		var near: int = int(berth[0]) if s.aboard and not berth.is_empty() else hall
		if posts.has(int(s.sid)) and sim.can_stand(posts[int(s.sid)]):
			near = posts[int(s.sid)]
		sim._add_squad(0, s.kind, near, s.merged({"dragon": home.dragon}) if rider() == int(s.sid) else s.merged({"crew": is_crew(s), "ram": is_ram(s)}, true).merged({"wild": is_wild(s)}, true))
	return berth


## The best open ground near the middle, so the hall has room around it.
func _middle_spot() -> int:
	var isle := island()
	var best := -1
	var best_score := -9999
	for t in isle.level.size():
		if isle.level[t] == 0 or isle.ramp[t] >= 0:
			continue
		var score := 0
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				var x := t % isle.size + dx
				var y := t / isle.size + dy
				if isle.inside(x, y) and isle.level[y * isle.size + x] == isle.level[t] and isle.ramp[y * isle.size + x] < 0:
					score += 3
		score -= absi(t % isle.size - isle.size / 2) + absi(t / isle.size - isle.size / 2)
		if score > best_score:
			best_score = score
			best = t
	return best


## A keepsake's building: put near the hall, or one level better if it is there already.
func _gift(main: String) -> void:
	for b: Dictionary in home.buildings:
		if main_of(b.kind) == main:
			b.kind = main + str(mini(level_of(main) + 1, book.main[main].size()))
			return
	var sim := home_sim()
	var hall := int(home.buildings[0].tile)
	var best := -1
	for t in sim.island.level.size():
		if sim.why_not_build(t) == "" and (best < 0 or _apart(t, hall) < _apart(best, hall)) and _apart(t, hall) > 1:
			best = t
	if best >= 0:
		home.buildings.append({"kind": main + "1", "tile": best})
	sim.dispose()


func _apart(a: int, b: int) -> int:
	var n := int(book.home_size)
	return absi(a % n - b % n) + absi(a / n - b / n)


## A new kind of soldier to lead, and a squad of them to begin with.
func _learn(unit: String) -> Dictionary:
	home.units[unit] = int(home.units.get(unit, 0)) + 1
	var s := _add_squad(unit)
	if s.is_empty():
		home.gold += int(book.squad_gold)  # no beds left: their thanks in gold
	else:
		var aboard := boat_squads()
		if aboard.size() >= 2 and aboard[0].kind == aboard[1].kind:  # two alike on the boat: the new one is more use
			aboard[1].aboard = false
			s.aboard = true
	return s


# ---------------------------------------------------------------- squads that last

## home.squads: [{sid, name, kind, level, deeds, rest, aboard}]. rest: trips until they are well again. Those aboard come along.
func _add_squad(kind: String) -> Dictionary:
	if home.squads.filter(func(o: Dictionary) -> bool: return o.kind != "my_giant").size() >= int(book.most_squads):
		return {}
	var taken: Array = home.squads.map(func(s: Dictionary) -> String: return s.name)
	var free: Array = book.leaders.filter(func(n: String) -> bool: return not n in taken)
	var s := {"sid": int(home.next_sid), "name": free[CoreRng.new(int(home.seed) + int(home.next_sid) * 7919).below(free.size())], "kind": kind, "level": 1, "deeds": 0, "rest": 0, "aboard": false, "crew": false, "ram": false}
	home.next_sid = int(home.next_sid) + 1
	home.squads.append(s)
	return s


func squad(sid: int) -> Dictionary:
	for s: Dictionary in home.squads:
		if int(s.sid) == sid:
			return s
	return {}


## How many squads sail with you: two in a rowboat, three in a ship.
func boat_size() -> int:
	return int(book.ship_sizes[ship_size()])


func has_ship() -> bool:
	return int(home.quest.boat) > 0


## 0 a rowboat, 1 the ship, 2 the big ship, 3 the warship.
func ship_size() -> int:
	return clampi(int(home.quest.boat), 0, 3)


## Who sails under what name. {} in a rowboat.
func _launch_ship() -> void:
	home.ship = {"name": book.ship_names[_roll(37) % book.ship_names.size()]}


func name_ship(called: String) -> void:
	if has_ship() and called.strip_edges() != "":
		home.ship = {"name": called.strip_edges().left(16)}


func boat_squads() -> Array:
	return home.squads.filter(func(s: Dictionary) -> bool: return s.aboard)


## On the boat or off it. A full boat makes room: whoever has been aboard longest stays home.
func swap_squad(sid: int) -> String:
	var s := squad(sid)
	if s.is_empty():
		return "no such squad"
	if s.aboard:
		s.aboard = false
		return ""
	if int(s.rest) > 0:
		return "%s is hurt and needs a rest" % s.name
	if boat_squads().size() >= boat_size():
		boat_squads()[0].aboard = false
	s.aboard = true
	home.squads.erase(s)  # the newest aboard goes last, so the next swap takes the other one
	home.squads.append(s)
	return ""


## Nobody has to think about this: empty places are taken by the best squads that are well.
func fill_boat() -> void:
	while boat_squads().size() < boat_size():
		var ready: Array = home.squads.filter(func(s: Dictionary) -> bool: return not s.aboard and int(s.rest) == 0)
		if ready.is_empty():
			return
		var there: Array = boat_squads().map(func(s: Dictionary) -> String: return s.kind)
		ready.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			if (a.kind in there) != (b.kind in there):
				return not a.kind in there  # a mix is better than two alike
			return int(a.level) > int(b.level) or (int(a.level) == int(b.level) and int(a.sid) < int(b.sid)))
		ready[0].aboard = true


# ---------------------------------------------------------------- your own dragon

## home.egg: an egg from the dragon quest, waiting for a nest. home.dragon: {name, grown, sid}: who it is, how big, and which squad rides it.
func has_nest() -> bool:
	return home.buildings.any(func(b: Dictionary) -> bool: return b.kind == "dragon_nest")


## The squad that rides the dragon, or 0. It rides from the moment you pick it at the nest, for every trip, until you pick another.
func rider() -> int:
	return int(home.dragon.get("sid", 0)) if has_nest() and not home.dragon.is_empty() and not squad(int(home.dragon.sid)).is_empty() else 0


func name_dragon(called: String) -> void:
	if not home.dragon.is_empty() and called.strip_edges() != "":
		home.dragon.name = called.strip_edges().left(14)


## 0: nobody rides, everyone fights on foot.
func ride(sid: int) -> String:
	if not has_nest() or home.dragon.is_empty():
		return "you need a dragon first"
	if sid == 0:
		home.dragon.sid = 0
		return ""
	var s := squad(sid)
	if s.is_empty():
		return "no such squad"
	if s.kind == "my_giant":
		return "%s is much too heavy" % s.name
	if int(s.rest) > 0:
		return "%s is hurt and needs a rest" % s.name
	if not s.aboard:
		swap_squad(sid)
	home.dragon.sid = sid
	s.crew = false
	return ""


# ---------------------------------------------------------------- the siege workshop

func has_workshop() -> bool:
	return home.buildings.any(func(b: Dictionary) -> bool: return b.kind == "siege_workshop")


func knows_siege() -> bool:
	return int(home.quest.siege) >= book.quests.siege.islands.size()


## A squad that brings catapults, every trip, until you say otherwise.
func is_crew(s: Dictionary) -> bool:
	return s.get("crew", false) and has_workshop() and rider() != int(s.sid)


func set_crew(sid: int, on: bool) -> String:
	if not has_workshop():
		return "you need the siege workshop first"
	var s := squad(sid)
	if s.is_empty():
		return "no such squad"
	if s.kind == "my_giant":
		return "%s throws his own rocks" % s.name
	if on and rider() == sid:
		return "%s rides the dragon" % s.name
	s.crew = on
	if on:
		s.ram = false
	return ""


## A squad that brings Arthur's battering rams.
func is_ram(s: Dictionary) -> bool:
	return s.get("ram", false) and quest_done("grail") and rider() != int(s.sid) and s.kind != "my_giant"


func set_ram(sid: int, on: bool) -> String:
	var s := squad(sid)
	if not quest_done("grail"):
		return "help King Arthur first"
	if s.is_empty() or s.kind == "my_giant" or rider() == sid:
		return "no such squad"
	s.ram = on
	if on:
		s.crew = false
	return ""


## Arthur has retired. King or queen of the Britons: that's for you to say.
func set_crown(what: String) -> void:
	if quest_done("grail") and what in ["king", "queen"]:
		home.crown = what


func hire(kind: String) -> String:
	if not home.units.has(kind) or data.units[kind].get("special", false):
		return "you can't lead those yet"
	if home.squads.filter(func(o: Dictionary) -> bool: return o.kind != "my_giant").size() >= int(book.most_squads):
		return "no room for more squads"
	if home.gold < int(book.squad_gold):
		return "not enough gold"
	home.gold -= int(book.squad_gold)
	_add_squad(kind)
	fill_boat()
	return ""


func has_healer() -> bool:
	return home.buildings.any(func(b: Dictionary) -> bool: return b.kind == "healer")


## After a battle: levels are kept, and whoever was beaten goes home to rest. fought: [{sid, level, deeds, beaten}] from meta.squads.
func _come_home(fought: Array, for_fun := false) -> Array[Dictionary]:
	var said: Array[Dictionary] = []
	for s: Dictionary in home.squads:
		s.rest = maxi(0, int(s.rest) - (0 if for_fun else 1))
	for f: Variant in fought:
		var s := squad(_number(f.get("sid"), 0)) if f is Dictionary else {}
		if s.is_empty():
			continue
		var level := clampi(_number(f.get("level"), 1), 1, data.rules.rank_deeds.size() + 1)
		var people := str(data.units[s.kind].name)
		if level > int(s.level):
			s.level = level
			said.append({"icon": s.kind, "text": "%s's %s are level %d!" % [s.name, people, level]})
		if int(s.sid) == rider():
			home.dragon.auto = f.get("auto") != false  # it remembers how you like it
		if int(s.sid) == rider() and int(home.dragon.grown) < data.rules.dragon_grows.size() - 1:
			home.dragon.grown = int(home.dragon.grown) + 1
			said.append({"icon": "dragon", "text": "%s grew bigger!" % home.dragon.name})
		s.deeds = maxi(int(s.deeds), clampi(_number(f.get("deeds"), 0), 0, 99999))
		if f.get("beaten") == true and not for_fun:
			s.rest = int(book.rest_trips.healer if has_healer() else book.rest_trips.alone)
			s.aboard = false
			said.append({"icon": "healer", "text": "%s is hurt and rests for %d trip%s" % [s.name, s.rest, "" if s.rest == 1 else "s"]})
	if not home.kraken.is_empty() and not for_fun and int(home.kraken.grown) < 4:
		home.kraken.grown = int(home.kraken.grown) + 1
		said.append({"icon": "wild_kraken", "text": "%s grew bigger!" % home.kraken.name})
	fill_boat()
	return said


## Squads from a save, or from the days of picks, when they had no names.
func _good_squads(h: Dictionary) -> void:
	if not h.get("squads") is Array:
		for kind: Variant in (h.picks if h.get("picks") is Array else []) + ["guard"]:
			if home.units.has(kind):
				_add_squad(kind)
		for kind: String in home.units:
			if not home.squads.any(func(s: Dictionary) -> bool: return s.kind == kind):
				_add_squad(kind)
		fill_boat()
		return
	for s: Variant in h.squads.slice(0, int(book.most_squads)):
		if not s is Dictionary or not s.get("kind") is String or not (home.units.has(s.kind) or (s.kind == "my_giant" and quest_done("giant") and my_giant().is_empty())) or not squad(_number(s.get("sid"), 0)).is_empty() or _number(s.get("sid"), 0) < 1:
			continue
		var one := {"sid": _number(s.sid, 1), "name": str(s.get("name", "Tilda")).left(14), "kind": s.kind, "level": clampi(_number(s.get("level"), 1), 1, data.rules.rank_deeds.size() + 1),
			"deeds": clampi(_number(s.get("deeds"), 0), 0, 99999), "rest": clampi(_number(s.get("rest"), 0), 0, 5), "aboard": false, "crew": s.get("crew") == true, "ram": s.get("ram") == true and s.get("crew") != true}
		if s.get("animal") is String and s.animal in animal_choices():
			one.animal = s.animal
			one.wild = s.get("wild") == true
		one.aboard = s.get("aboard") == true and one.rest == 0 and boat_squads().size() < boat_size()
		home.squads.append(one)
		home.next_sid = maxi(int(home.next_sid), one.sid + 1)
	if home.squads.is_empty():
		_add_squad("guard")
	if quest_done("giant"):
		_giant_joins()
	fill_boat()


# ---------------------------------------------------------------- building at home

## "mine2" is the main building "mine"; a cottage or tower is not a main building and gives "".
func main_of(kind: String) -> String:
	var name := kind.left(-1)
	return name if book.main.has(name) else ""


func level_of(main: String) -> int:
	for b: Dictionary in home.buildings:
		if main_of(b.kind) == main:
			return int(str(b.kind).right(1))
	return 0


func at(tile: int) -> Dictionary:
	for b: Dictionary in home.buildings:
		if int(b.tile) == tile:
			return b
	return {}


## Slopes you build yourself at the foot of a hill. Returns "" when one fits here, else why not.
func why_not_slope(sim: CoreSim, tile: int) -> String:
	if home.slopes.size() >= int(book.most_slopes):
		return "that's enough slopes"
	return "" if not _slope_for(sim, tile).is_empty() else "a slope goes at the foot of a hill, with nothing in the way"


func _slope_for(sim: CoreSim, tile: int) -> Array:
	var isle := sim.island
	for s: Array in isle._ramp_spots():
		if s[0] != tile or sim.buildings.has(tile) or sim.buildings.has(isle.step_tile(tile, s[1])) or sim.buildings.has(isle.step_tile(tile, (s[1] + 2) % 4)):
			continue
		var below := isle.step_tile(tile, (s[1] + 2) % 4)
		var before := isle.reachable_from(below).size()
		isle.ramp[tile] = s[1]
		var after := isle.reachable_from(below).size()
		isle.ramp[tile] = -1
		if after >= before:
			return s
	return []


## What can be placed: {kind: gold}. A main building leaves the list once you have it.
func shop() -> Dictionary:
	var out := {}
	if home.egg:
		out.dragon_nest = 0
	if quest_done("fox") and not has_den():
		out.fox_den = 0
	if knows_siege() and not has_workshop():
		out.siege_workshop = 0
	for main: String in book.main:
		if main != "keep" and level_of(main) == 0 and (main != "farm" or quest_done("farm")) and (main != "fold" or quest_done("sheep")):
			out[main + "1"] = int(book.main[main][0].gold)
	for kind: String in book.everyday:
		if knows(kind):
			out[kind] = int(book.everyday[kind])
	out.slope = int(book.slope_gold)
	return out


func build(sim: CoreSim, kind: String, tile: int) -> String:
	var price := int(shop().get(kind, -1))
	if price < 0:
		return "you can't build that"
	var why := sim.why_not_build(tile, kind) if kind != "slope" else why_not_slope(sim, tile)
	if why != "":
		return why
	if home.gold < price:
		return "not enough gold"
	home.gold -= price
	if kind == "slope":
		home.slopes.append(_slope_for(sim, tile))
		return ""
	home.buildings.append({"kind": kind, "tile": tile})
	if kind == "dragon_nest":  # it hatches at once
		home.egg = false
		if home.dragon.is_empty():
			home.dragon = {"name": book.dragon_names[_roll(29) % book.dragon_names.size()], "grown": 0, "sid": 0, "auto": true}
	return ""


## The next level of a main building: {kind, gold, hearts}, or {} when there is none.
func next_level(kind: String) -> Dictionary:
	var main := main_of(kind)
	if main == "" or level_of(main) >= book.main[main].size():
		return {}
	if main == "keep" and level_of(main) >= 2 and not quest_done("keep"):  # a secret, until the Crenellator comes
		return {}
	var step: Dictionary = book.main[main][level_of(main)]
	return {"kind": main + str(level_of(main) + 1), "gold": int(step.get("gold", 0)), "hearts": int(step.get("hearts", 0))}


## Everything the building here can become: [{kind, gold, hearts}]. A main building has one next level. Towers and walls grow the way they do in
## battle, for gold. Legendary ones stay a secret until there is a Star Heart to spend.
func upgrades_at(tile: int) -> Array:
	var b := at(tile)
	if b.is_empty():
		return []
	if main_of(b.kind) != "":
		var next := next_level(b.kind)
		return [next] if not next.is_empty() else []
	var out: Array = []
	for kind: String in data.buildings[b.kind].upgrades:
		var spec: Dictionary = data.buildings[kind]
		var legendary: bool = spec.get("legendary", false)
		if spec.get("needs", "") == "siege" and not knows_siege():
			continue  # a secret until you have met the engineer
		if not knows(kind):
			continue  # see locked_at
		if not legendary or int(home.hearts) > 0:
			out.append({"kind": kind, "gold": int(spec.cost) * int(book.gold_per_supply), "hearts": 1 if legendary else 0})
	return out


## What the building here could become once you have learned how: [kind].
func locked_at(tile: int) -> Array:
	var b := at(tile)
	if b.is_empty() or main_of(b.kind) != "":
		return []
	return data.buildings[b.kind].upgrades.filter(func(k: String) -> bool: return not knows(k))


## A tower or wall. Main buildings go through upgrade().
func improve(tile: int, kind: String) -> String:
	for up: Dictionary in upgrades_at(tile):
		if up.kind == kind and main_of(kind) == "":
			if home.gold < up.gold:
				return "not enough gold"
			if home.hearts < up.hearts:
				return "needs a Star Heart"
			home.gold -= up.gold
			home.hearts -= up.hearts
			at(tile).kind = kind
			return ""
	return "it can't become that"


## What may stand on a home island besides the main buildings: anything built in battle but houses.
func _may_stay(kind: String) -> bool:
	return book.everyday.has(kind) or (data.buildings.has(kind) and data.buildings[kind].get("family") in ["tower", "wall", "forge"])


## After a battle at home, whatever was built there stays, with the name and color of who built it: [{kind, tile, by, color}].
## Nothing of yours is ever lost.
func _keep_built(built: Array) -> int:
	var isle := island()
	var n := 0
	for b: Variant in built:
		if not b is Dictionary or not b.get("kind") is String or not _may_stay(b.kind):
			continue
		var tile := _number(b.get("tile"), -1)
		if tile < 0 or tile >= isle.level.size() or isle.level[tile] == 0 or isle.ramp[tile] >= 0:
			continue
		var old := at(tile)
		if old.is_empty():
			home.buildings.append({"kind": b.kind, "tile": tile, "by": str(b.get("by", "")).left(16), "color": clampi(_number(b.get("color"), -1), -1, 20), "free": true})
			n += 1
		elif main_of(old.kind) == "" and int(data.buildings[b.kind].tier) > int(data.buildings[old.kind].tier):
			old.kind = b.kind
			n += 1
	return n


func why_not_upgrade(tile: int) -> String:
	var b := at(tile)
	var next := next_level(b.kind) if not b.is_empty() else {}
	if next.is_empty():
		return "nothing better to make of it"
	if main_of(b.kind) != "keep" and level_of(main_of(b.kind)) >= level_of("keep"):
		return "your hall must be better first"
	if main_of(b.kind) == "farm" and level_of("farm") < 3 and level_of("farm") >= int(home.farm_size):
		return "save the hungry valley again to learn how"
	if home.gold < next.gold:
		return "not enough gold"
	if home.hearts < next.hearts:
		return "needs a Star Heart"
	return ""


## Everything but the hall. The hall is upgraded by winning a fight: see attack_setup.
func upgrade(tile: int) -> String:
	var why := why_not_upgrade(tile)
	if why != "":
		return why
	var b := at(tile)
	if main_of(b.kind) == "keep":
		return "raiders will come: sound the horn first"
	_pay_for_level(b)
	return ""


func _pay_for_level(b: Dictionary) -> void:
	var next := next_level(b.kind)
	home.gold -= next.gold
	home.hearts -= next.hearts
	b.kind = next.kind


## What taking a building down gives back: most of the gold, and every Star Heart.
func worth(kind: String) -> Dictionary:
	var gold := 0
	var hearts := 0
	var main := main_of(kind)
	if main == "":
		gold = int(book.everyday.get(kind, 0))
		var step := kind
		while not book.everyday.has(step):  # what it was, and what each step up cost
			gold += int(data.buildings[step].get("cost", 0)) * int(book.gold_per_supply)
			var from: Array = data.buildings.keys().filter(func(k: String) -> bool: return step in data.buildings[k].upgrades)
			if from.is_empty():
				break
			step = from[0]
			gold += int(book.everyday.get(step, 0))
	else:
		for i in int(kind.right(1)):
			gold += int(book.main[main][i].get("gold", 0))
			hearts += int(book.main[main][i].get("hearts", 0))
	return {"gold": floori(gold * float(book.give_back)), "hearts": hearts}


## The same for one that stands here. What came free from a battle is worth next to nothing, or friends could build gold.
func worth_at(tile: int) -> Dictionary:
	var b := at(tile)
	if main_of(b.kind) != "":
		return worth(b.kind)
	return {"gold": 1 if b.get("free", false) else worth(b.kind).gold, "hearts": 1 if data.buildings[b.kind].get("legendary", false) else 0}


func take_down(tile: int) -> String:
	var b := at(tile)
	if b.is_empty() or main_of(b.kind) == "keep":
		return "the hall stays" if not b.is_empty() else "nothing there"
	var back := worth_at(tile)
	home.gold += back.gold
	home.hearts += back.hearts
	home.buildings.erase(b)
	if b.kind == "dragon_nest":  # the dragon waits, and so does its nest
		home.egg = true
	return ""


func move(sim: CoreSim, from: int, to: int) -> String:
	var b := at(from)
	if b.is_empty():
		return "nothing there"
	var why := sim.why_not_build(to, b.kind)
	if why != "":
		return why
	if home.gold < int(book.move_gold):
		return "not enough gold"
	home.gold -= int(book.move_gold)
	b.tile = to
	return ""


# ---------------------------------------------------------------- battles: how they start

## What you bring to any campaign battle, yours or a friend's.
func perks() -> Dictionary:
	var aboard := boat_squads().map(func(s: Dictionary) -> Dictionary: return {"sid": s.sid, "name": s.name, "kind": s.kind, "level": s.level, "deeds": s.deeds}.merged({"dragon": {"name": home.dragon.name, "grown": home.dragon.grown, "auto": home.dragon.get("auto", true)}} if rider() == int(s.sid) else ({"crew": true} if is_crew(s) else {"ram": true} if is_ram(s) else {})).merged(_animal_of(s)))
	var kinds: Array = []
	for s: Dictionary in aboard + [{"kind": "guard"}, {"kind": "archer"}]:
		if not s.kind in kinds and kinds.size() < 2 and not data.units[s.kind].get("special", false):
			kinds.append(s.kind)
	var out := {"squads": aboard, "picks": kinds, "supplies": 0, "soldiers": 0, "sky": int(home.quest.dragon) >= 1, "cloaks": int(home.quest.dragon) >= 2, "boots": int(home.quest.giant) >= 1, "paw": int(home.quest.fox) >= 1, "animals": animal_choices() if quest_done("fox") else [], "lantern": int(home.quest.fox) >= 2, "siege": knows_siege(), "banner": int(home.quest.grail) >= 1, "shield": int(home.quest.grail) >= 2, "ship": home.ship.merged({"size": ship_size()}) if has_ship() else {}, "fold": level_of("fold"), "knows": home.knows.duplicate()}
	if not home.kraken.is_empty():
		out.kraken = home.kraken.duplicate()
	if level_of("mine") > 0:
		out.supplies = int(book.main.mine[level_of("mine") - 1].supplies)
	if level_of("farm") > 0:
		out.soldiers = int(book.main.farm[level_of("farm") - 1].soldiers)
	return out


## The last battle is on hold until its prize is worth it (Dan, 2026-12-26): last_battle in campaign.json. Without it the trips go on and on.
func last_trip_next() -> bool:
	return book.last_battle and int(home.trips) >= int(book.trips) - 1


## The horn's choices.
func choices() -> Array:
	return ["last"] if last_trip_next() else ["normal", "scary"]


## Where the next horn leads. The first island is always the village; after that the campaign's own mix.
func next_island(choice: String, someone_new := false) -> String:
	if choice == "last":
		return "last"
	if someone_new or (int(home.trips) < 3 and not home.units.has("spear")):
		return "village"
	var names: Array = book.islands.keys().filter(func(n: String) -> bool: return n != "raider_camp")
	if choice == "scary" and _roll(97) % 100 < int(book.camp_chance):
		return "raider_camp"
	return names[_roll(3 if choice == "scary" else 1) % names.size()]


func _roll(salt: int) -> int:
	return CoreRng.new((int(home.seed) * 31 + int(home.trips) * FACT + salt * 977) & 0x7FFFFFFF).next_u32()


## Later trips bring bigger and stranger raiders: the campaign moves on, whatever you have built.
func _waves_for(choice: String) -> Array:
	var stages: Array = book.trip_waves[choice]
	return stages[mini(int(home.trips) / 3, stages.size() - 1)]


## Bosses grow along with the waves.
func _boss_power(choice: String) -> float:
	var stages: Array = book.boss_power[choice]
	return float(stages[mini(int(home.trips) / 3, stages.size() - 1)])


## Everything CoreSim needs for an expedition. Raiders depend on the choice and the number of players, how far the campaign has come, never on upgrades.
## someone_new: a friend is coming along who has not learned spearmen yet, so it is the village again.
## needs: quest -> the island a friend who comes along is up to, for surprises. Left out, only I count.
func trip_setup(choice: String, someone_new := false, needs := {}) -> Dictionary:
	if book.quests.has(choice.get_slice(":", 0)):
		return quest_setup(choice.get_slice(":", 0), int(choice.get_slice(":", 1)))
	var found := surprise(choice, someone_new, needs if not needs.is_empty() else my_needs())
	if found != "":
		return quest_setup(found.get_slice(":", 0), int(found.get_slice(":", 1)))
	var where := next_island(choice, someone_new)
	var isle: Dictionary = book.last if where == "last" else book.islands[where]
	var out := {"seed": _roll(7) % 900000 + 1, "waves": _waves_for(choice), "scale": book.trip_scale[choice], "bosses": isle.get("bosses", {}), "boss_power": _boss_power(choice),
		"trip": {"kind": "trip", "island": where, "title": isle.title, "story": isle.story, "danger": choice, "last": where == "last"}, "cliffs": where != "last" and _roll(71) % 1000 < float(book.sea_cliffs) * 1000.0}
	if isle.has("supplies"):
		out.supplies = int(isle.supplies)
	for more: String in ["look", "homes", "captive"]:
		if isle.has(more):
			out[more] = isle[more]
	if isle.has("villagers"):  # every village has a name of its own. The first is always home to spearmen, after that it could be anyone
		var folk := str(isle.villagers)
		if not someone_new and home.units.has(folk):
			var kinds: Array = book.village_folk.filter(func(k: String) -> bool: return home.units.has(k))
			folk = str(kinds[_roll(73) % kinds.size()])
		out.villagers = folk
		out.trip.unit = folk
		out.trip.title = str(book.village_names[_roll(79) % book.village_names.size()])
		out.trip.story = str(isle.story) % str(data.units[folk].name).to_lower()
	elif where != "last" and _roll(83) % 1000 < float(book.joins_chance) * 1000.0:  # any other place may have someone who wants to come along. A surprise
		out.trip.joins = true
	if not maps.is_empty() and not where in ["village", "last", "raider_camp"] and _roll(13) % 1000 < float(data.maps.trip_chance) * 1000.0:
		_land_on(maps[_roll(17) % maps.size()], out)
	return out


## Quests I have not met yet, and could: quest -> 1. Once met, the next island is a choice at the horn.
func my_needs() -> Dictionary:
	return needs_of(home.quest, home.met, int(home.trips), book.quests.keys().filter(more_from))


## more: won quests that still have something to give.
func needs_of(far: Dictionary, met: Array, trips: int, more: Array) -> Dictionary:
	var out := {}
	for q: String in book.quests:
		if int(far.get(q, 0)) == 0 and not q in met and trips >= int(book.quests[q].from_trip):
			out[q] = 1
		elif q in more and book.quests[q].has("again"):
			out[q] = int(book.quests[q].again)
	return out


## Half of all super scary trips turn out to be a quest, as long as there is one left to find (Dan, 2026-12-26). "" when it is just a trip.
## Quests don't use up a trip, so home.sailed makes every sailing a new throw of the coin.
func surprise(choice: String, someone_new: bool, needs: Dictionary) -> String:
	if someone_new or not choice in ["normal", "scary"] or next_island(choice) == "village" and int(home.trips) == 0:
		return ""
	var there: Array = needs.keys().filter(func(q: String) -> bool: return book.quests.has(q) and str(book.quests[q].trip) == choice)
	if there.is_empty():
		return ""
	var first: Array = there.filter(func(q: String) -> bool: return book.quests[q].get("first", false) and int(home.quest[q]) == 0)  # everyone needs a farm, so it comes early
	var coin := int(home.sailed) * 101
	if _roll(53 + coin) % 1000 >= roundi(float(book.quest_chance) * 1000.0):
		return ""
	if not first.is_empty():
		there = first
	var q: String = there[_roll(59 + coin) % there.size()]
	return "%s:%d" % [q, int(needs[q])]


## One island of a quest: a series with its own story, told in order. stage counts from 1.
func quest_setup(quest: String, stage: int) -> Dictionary:
	var isle: Dictionary = book.quests[quest].islands[clampi(stage, 1, book.quests[quest].islands.size()) - 1]
	var out := {"seed": _roll(31 + stage) % 900000 + 1, "waves": isle.waves, "scale": isle.scale, "fierce": isle.get("fierce", 1.0), "bosses": isle.bosses, "boss_power": isle.boss_power, "visits": isle.get("visits", {}), "look": isle.look,
		"trip": {"kind": "quest", "quest": quest, "stage": stage, "island": isle.island, "title": isle.title, "story": isle.story, "danger": "normal", "last": false}}
	for more: String in ["homes", "supplies", "siege", "extras", "captive", "lawn", "giant", "volleys", "fox", "doors", "brambles", "oldkeep", "size", "kraken", "villagers", "flock", "timber", "grail"]:
		if isle.has(more):
			out[more] = isle[more]
	if quest == "kraken":
		out.kraken = {"pool": int(home.pool) if not quest_done("kraken") else 0}
	return out


## Same kind of trip, same rewards, on ground that someone in the family made.
func _land_on(map: CoreMap, out: Dictionary) -> void:
	out.merge(map.setup(), true)
	out.trip.title = map.title
	out.trip.story = "%s made this island! %s" % [map.maker, out.trip.story]


## Someone asked everyone to play their own island. It pays a little and never uses up a trip.
func visit_setup(map: CoreMap) -> Dictionary:
	var out := {"seed": _roll(19) % 900000 + 1, "waves": _waves_for("normal"), "scale": book.trip_scale.normal, "bosses": book.islands.village.bosses, "boss_power": _boss_power("normal"),
		"trip": {"kind": "visit", "island": "map", "title": "", "story": "Can you defend it?", "danger": "normal", "last": false}}
	_land_on(map, out)
	return out


## Upgrading the hall brings raiders to the home island. Nothing is paid until the fight is won.
## dare: you called them yourself, for fun and a little gold. Nothing is built, and nothing can be lost.
func attack_setup(dare := false) -> Dictionary:
	var hall := mini(level_of("keep"), book.attack_waves.size()) - 1
	var out := {"seed": _roll(11) % 900000 + 1, "waves": book.attack_waves[hall], "bosses": book.attack_bosses[hall], "boss_power": book.boss_power.normal[level_of("keep") - 1], "island": island(), "buildings": home.buildings.duplicate(true),
		"trip": {"kind": "attack", "island": "home", "title": "Defend the hall", "story": "Raiders want this hall. Don't let it fall!", "owner": 0, "danger": "normal", "last": false}}
	if dare:
		out.seed = _roll(43 + int(home.get("dares", 0))) % 900000 + 1
		out.trip.merge({"dare": true, "title": "Raiders attack!", "story": "You called, and here they come!"}, true)
	return out


# ---------------------------------------------------------------- battles: what comes of them

## trip: meta.trip of the battle. facts: {won, mine (my own hall, for an attack), alone, hearts (Star Hearts still in my pocket)}.
## Changes the campaign and returns what happened, each with a picture: [{icon, text}].
func finish(trip: Dictionary, facts: Dictionary) -> Array[Dictionary]:
	var said: Array[Dictionary] = []
	var won: bool = facts.get("won", false)
	var before := int(home.gold)
	var found := clampi(int(facts.get("hearts", 0)), 0, 2)
	if str(trip.get("kind")) == "attack":
		var dare: bool = trip.get("dare") == true
		if dare:
			home.gold += int(book.gold.dare if facts.get("mine", false) else book.gold.visit) if won else 0
			if facts.get("mine", false):
				home.dares = int(home.get("dares", 0)) + 1
			said.append({"icon": home.buildings[0].kind, "text": ("You beat them back!" if won else "They got through this time. Nothing is lost") if facts.get("mine", false) else "Thank you for helping!"})
		elif not facts.get("mine", false):
			home.gold += int(book.gold.helped) if won else int(book.gold.lost)
			found += int(book.hearts.helped) if won else 0
			said.append({"icon": "keep1", "text": "Thank you for helping!"})
		elif won:
			_pay_for_level(at(int(home.buildings[0].tile)))
			home["raised"] = true  # the home screen celebrates once
			before = int(home.gold)
			home.gold += int(book.gold.held) + (int(book.gold.alone) if facts.get("alone", false) else 0)
			said.append({"icon": home.buildings[0].kind, "text": "Your hall is now a %s!" % str(data.buildings[home.buildings[0].kind].name).to_lower()})
		else:
			said.append({"icon": home.buildings[0].kind, "text": "The hall stays as it was. Try again any time"})
		if facts.get("mine", false) and facts.get("built") is Array:
			var kept := _keep_built(facts.built)
			if kept > 0:
				said.append({"icon": "tower", "text": "%d new building%s on your island" % [kept, "" if kept == 1 else "s"]})
	elif str(trip.get("kind")) == "quest" and book.quests.has(trip.get("quest")):
		found += _finish_quest(str(trip.quest), int(trip.get("stage", 1)), won, said)
	elif str(trip.get("kind")) == "visit":
		if won:
			home.gold += int(book.gold.visit)
	else:
		var danger := str(trip.get("danger", "normal"))
		if not book.trip_waves.has(danger):
			danger = "normal"
		home.sailed = int(home.sailed) + 1
		var isle: Dictionary = book.islands.get(str(trip.get("island")), {})
		var last: bool = trip.get("last", false)
		if won:
			home.gold += int(book.gold[danger]) + int(isle.get("gold", 0))
			found += int(book.hearts[danger]) + int(isle.get("hearts", 0))
			var unit := str(isle.get("unit", ""))
			var folk := str(trip.get("unit", ""))
			if folk in book.village_folk and home.units.has(folk) and home.units.has(unit):  # those who fought beside you
				unit = folk
			elif trip.get("joins") == true and unit == "":
				unit = str(book.start_units[_roll(89) % book.start_units.size()])
				folk = ""
			else:
				folk = ""
			if unit != "":
				var known: bool = home.units.has(unit)
				if known and folk == "":  # nothing new to learn: any kind you can lead may join, so the next squad is a surprise
					var kinds: Array = home.units.keys().filter(func(k: String) -> bool: return not data.units[k].get("special", false))
					unit = kinds[_roll(41) % kinds.size()]
				var fresh := _learn(unit)
				var people := str(data.units[unit].name).to_lower()
				said.append({"icon": unit, "text": ("A new squad! %s and the %s join you" % [fresh.name, people] if not fresh.is_empty() else "The %s have no room to stay, so they leave you gold" % people) if known
					else "You learned to lead %s!%s" % [people, " %s joins you" % fresh.name if not fresh.is_empty() else ""]})
			var step := next_to_learn()
			if step != "":
				home.knows.append(step)
				said.append({"icon": step, "text": "You learned to build the %s!" % str(data.buildings[step].name).to_lower()})
		else:
			home.gold += int(book.gold.lost)
		if last and last_trip_next():
			if won:
				home.trips = int(book.trips)
				home.won = true
				home.offer = _make_offer()
		else:  # win or lose, a trip is a trip. Only the last battle can be tried again.
			home.trips = mini(int(home.trips) + 1, int(book.trips) - 1 if book.last_battle else 9999)
		var cottages: int = home.buildings.filter(func(b: Dictionary) -> bool: return b.kind == "cottage").size()
		home.gold += cottages * int(book.cottage_gold)
	said.append_array(_come_home(facts.squads if facts.get("squads") is Array else [], trip.get("dare") == true))
	home.hearts += found
	home.hearts_won += found
	if home.gold > before:
		said.append({"icon": "chest", "text": "%d gold" % (int(home.gold) - before)})
	if found > 0:
		said.append({"icon": "star_heart", "text": "%d Star Heart%s" % [found, "" if found == 1 else "s"]})
	return said


## Quest islands never use up a trip, and a lost one can be tried again. Whoever helps win one is as far along as the rest. Returns Star Hearts.
func _finish_quest(quest: String, stage: int, won: bool, said: Array[Dictionary]) -> int:
	var all: Array = book.quests[quest].islands
	stage = clampi(stage, 1, all.size())
	home.sailed = int(home.sailed) + 1
	if not quest in home.met:
		home.met.append(quest)
	var isle: Dictionary = all[stage - 1]
	if not won:
		home.gold += int(book.gold.lost)
		said.append({"icon": str(book.quests[quest].icon), "text": "The quest waits for you. Try again any time"})
		return 0
	home.gold += maxi(int(isle.gold), int(book.gold.scary))  # never less than the trip you chose
	if quest_done(quest) and more_from(quest):
		match quest:
			"farm":
				home.farm_size = int(home.farm_size) + 1
				said.append({"icon": "farm%d" % int(home.farm_size), "text": "The farmers show you how to build a %s!" % str(data.buildings["farm%d" % int(home.farm_size)].name).to_lower()})
			"fox":
				home.picks += 1
				said.append({"icon": "fairy_fox", "text": "The fox is back! You can unlock another animal"})
	if int(home.quest[quest]) < stage:
		home.quest[quest] = stage
		match str(isle.gives):
			"sky": said.append({"icon": "pic_bow", "text": "Sky bows! Arrow towers reach farther and hit dragons harder"})
			"boots": said.append({"icon": "pic_boots", "text": "Heavy boots! Your squads get back on their feet twice as fast"})
			"giant":
				_giant_joins()
				fill_boat()
				home["giant_new"] = true
				said.append({"icon": "my_giant", "text": "A giant wants to come home with you! He is a unit of his very own"})
			"mage":
				_learn_from("mage")
				var fresh := _learn("mage")
				home["mage_new"] = true
				said.append({"icon": "mage", "text": "Mages!%s Their fire burns a whole crowd" % (" %s joins you with a squad." % fresh.name if not fresh.is_empty() else " You can lead them now.")})
				said.append({"icon": "mage_tower", "text": "Now you can build mage towers and crystal towers"})
			"banner": said.append({"icon": "kings_banner", "text": "Arthur's banner! Your squads learn faster from every battle"})
			"shield": said.append({"icon": "kings_shield", "text": "The king's shield! Arrows bounce off your squads more often"})
			"rams":
				home.crown = "king" if str(home.crown) == "" else home.crown
				home["crown_new"] = true
				said.append({"icon": "grail", "text": "Arthur has his Grail back. He retires, and names you ruler of the Britons!"})
				said.append({"icon": "my_ram", "text": "Battering rams! Any squad of yours can bring them now"})
			"sheep":
				if level_of("fold") == 0:
					_gift("fold")
				home["sheep_new"] = true
				said.append({"icon": "fold1", "text": "A sheep farm of your own! In every battle it sends out exploding sheep, all by itself"})
			"paw": said.append({"icon": "pic_boots", "text": "Lucky paw! Your squads run a little faster"})
			"lantern": said.append({"icon": "pic_fire", "text": "A fox lantern! It dazzles raiders, so their boats take longer to land"})
			"fox":
				home.picks += 1
				home["fox_new"] = true
				said.append({"icon": "fairy_fox", "text": "The fox gives you her magic! Your squads can turn into animals"})
			"farm":
				var size := maxi(1, int(home.farm_was))
				home.farm_size = maxi(int(home.farm_size), size)
				if level_of("farm") == 0:
					_gift("farm")
				for b: Dictionary in home.buildings:
					if main_of(b.kind) == "farm":
						b.kind = "farm%d" % maxi(size, level_of("farm"))
				home.farm_was = 0
				said.append({"icon": "farm%d" % size, "text": "A farm family comes home with you! Their farm is on your island, and your squads are bigger"})
			"kraken":
				_kraken_joins()
				home.pool = 0
				home["kraken_new"] = true
				said.append({"icon": "wild_kraken", "text": "The kraken likes you! It comes along to every battle and pulls raider boats under"})
			"keep":
				home["keep_new"] = true
				said.append({"icon": "crenellator", "text": "A License to Crenellate! The Crenellator can make a castle of your keep"})
			"cloaks": said.append({"icon": "pic_fire", "text": "Dragon-scale cloaks! Your squads can stand in fire"})
			"egg":
				home.egg = true
				said.append({"icon": "egg", "text": "A dragon egg of your very own! Build its nest at home"})
			"ship2", "ship3":
				if home.ship.is_empty():
					_launch_ship()
				home["ship_new"] = true
				fill_boat()
				said.append({"icon": CoreShip.kind_of(stage), "text": "A bigger ship! She has a tower on deck and room for %s squads" % ["", "", "", "three", "four", "five"][boat_size()] if stage == 2 else "The warship is yours! She throws rocks while she sails, and carries %s squads" % ["", "", "", "three", "four", "five"][boat_size()]})
			"ship":
				_launch_ship()
				home["ship_new"] = true
				said.append({"icon": "landed_ship", "text": "The shipwright gives you the ship! It carries three squads"})
			"siege": said.append({"icon": "trebuchet", "text": "The engineer comes home with you! Build her workshop, and build trebuchets in every battle"})
	return maxi(int(isle.hearts), int(book.hearts.scary))


# ---------------------------------------------------------------- the end, and what you keep

func _earned(needs: String) -> bool:
	var parts := needs.split(":")
	match parts[0]:
		"unit": return home.units.has(parts[1])
		"main": return level_of(parts[1]) > 0
		"hearts": return int(home.hearts_won) > 0
		"quest": return int(home.quest[parts[1]]) >= (int(parts[2]) if parts.size() > 2 else book.quests[parts[1]].islands.size())
	return true


## Two or three of the things you earned. Keepsakes you don't have yet come first; a second one still helps.
func _make_offer() -> Array:
	var fresh: Array = []
	var again: Array = []
	for id: String in book.keepsakes:
		if _earned(str(book.keepsakes[id].needs)):
			(again if forever.keepsakes.any(func(k: Dictionary) -> bool: return k.id == id) else fresh).append(id)
	var rng := CoreRng.new(_roll(23))
	for pile: Array in [fresh, again]:
		for i in range(pile.size() - 1, 0, -1):
			var j := rng.below(i + 1)
			var swap: Variant = pile[i]
			pile[i] = pile[j]
			pile[j] = swap
	var all: Array = fresh + again
	for id: String in ["kings_crown", "shepherd_bell", "mage_hat", "kraken_whistle", "golden_trowel", "fox_bell", "giant_flower", "ship_wheel", "siege_plans", "dragon_egg"]:  # the hardest ones to earn are always on offer
		if id in all:
			all.erase(id)
			all.push_front(id)
	return all.slice(0, 3)


## Keep one thing forever and begin again on a new island.
func keep_forever(id: String, seed_value: int) -> String:
	if not home.get("won", false) or not id in home.offer:
		return "that's not on offer"
	forever.keepsakes.append({"id": id, "season": int(book.season)})
	start(seed_value)
	return ""


## Stay on this island and keep sailing. The next last battle brings a new choice.
func keep_going() -> void:
	home.won = false
	home.offer = []
	home.trips = int(book.trips) - 1


# ---------------------------------------------------------------- saving

func to_dict() -> Dictionary:
	return {"home": home, "forever": forever}


## Takes a saved campaign, from disk or a backup code. Returns false and changes nothing if it is not a good one.
## Anything this version doesn't know is dropped, never the whole save.
func from_dict(d: Dictionary) -> bool:
	if not d.get("home") is Dictionary or not d.get("forever") is Dictionary or not d.forever.get("keepsakes") is Array:
		return false
	var h: Dictionary = d.home
	var keeps: Array = []
	for k: Variant in d.forever.keepsakes:
		if k is Dictionary and k.get("id") is String:
			keeps.append({"id": k.id, "season": _number(k.get("season"), 1)})  # unknown ones stay: a newer version may know them
	if h.is_empty():
		home = {}
		forever = {"version": 1, "keepsakes": keeps}
		return true
	if not h.get("buildings") is Array or not h.get("units") is Dictionary or _number(h.get("seed"), 0) <= 0:
		return false
	var fresh := {"version": int(book.save_version), "seed": _number(h.seed, 1), "trips": clampi(_number(h.get("trips"), 0), 0, int(book.trips) if book.last_battle else 9999),
		"gold": maxi(0, _number(h.get("gold"), 0)), "hearts": maxi(0, _number(h.get("hearts"), 0)), "hearts_won": maxi(0, _number(h.get("hearts_won"), 0)), "dares": clampi(_number(h.get("dares"), 0), 0, 99999),
		"units": {}, "squads": [], "next_sid": 1, "buildings": [], "won": h.get("won") == true, "offer": [], "quest": _no_quests(), "met": [], "sailed": 0, "animals": [], "picks": 0, "farm_size": 0, "farm_was": 0, "kraken": {}, "pool": 0, "egg": h.get("egg") == true, "dragon": {}, "ship": {}, "crown": "", "knows": all_there_is()}
	if h.get("knows") is Array:  # without it the home is from before 0.20, and keeps everything it could build
		fresh.knows = all_there_is().filter(func(k: String) -> bool: return k in h.knows)
	if h.get("quest") is Dictionary:
		for q: String in fresh.quest:
			fresh.quest[q] = clampi(_number(h.quest.get(q), 0), 0, book.quests[q].islands.size())
	for a: Variant in h.animals if h.get("animals") is Array else []:
		if a in book.animals and not a in fresh.animals and int(fresh.quest.fox) >= book.quests.fox.islands.size():
			fresh.animals.append(a)
	fresh.picks = clampi(_number(h.get("picks"), 0), 0, book.animals.size() - fresh.animals.size()) if int(fresh.quest.fox) >= book.quests.fox.islands.size() else 0
	var seeds: int = keeps.filter(func(k: Dictionary) -> bool: return k.id == "magic_seeds").size()
	if seeds > 0:
		fresh.quest.farm = book.quests.farm.islands.size()
	fresh.farm_size = clampi(_number(h.get("farm_size"), 0), mini(seeds, 3), 3) if int(fresh.quest.farm) > 0 else 0
	fresh.farm_was = clampi(_number(h.get("farm_was"), 0), 0, 3) if int(fresh.quest.farm) == 0 else 0
	if int(fresh.quest.kraken) > 0:
		var k: Dictionary = h.kraken if h.get("kraken") is Dictionary else {}
		fresh.kraken = {"name": str(k.get("name", "Inky")).left(14), "grown": clampi(_number(k.get("grown"), 0), 0, 4)}
	fresh.pool = clampi(_number(h.get("pool"), 0), 0, 3)
	fresh.sailed = clampi(_number(h.get("sailed"), 0), 0, 99999)
	if h.get("met") is Array:
		fresh.met = h.met.filter(func(q: Variant) -> bool: return book.quests.has(q))
	if int(fresh.quest.boat) > 0:
		fresh.ship = {"name": str(h.ship.get("name", "")).left(16) if h.get("ship") is Dictionary and str(h.ship.get("name", "")) != "" else str(book.ship_names[0])}
	if int(fresh.quest.grail) >= book.quests.grail.islands.size():
		fresh.crown = str(h.crown) if h.get("crown") is String and h.crown in ["king", "queen"] else "king"
	fresh.egg = fresh.egg and int(fresh.quest.dragon) >= book.quests.dragon.islands.size()
	if h.get("dragon") is Dictionary and not h.dragon.is_empty():
		fresh.dragon = {"name": str(h.dragon.get("name", "Ember")).left(14), "grown": clampi(_number(h.dragon.get("grown"), 0), 0, data.rules.dragon_grows.size() - 1), "sid": _number(h.dragon.get("sid"), 0), "auto": h.dragon.get("auto") != false}
	for kind: String in book.start_units:
		fresh.units[kind] = 1
	for kind: Variant in h.units:
		if kind is String and data.units.get(kind, {}).has("name"):
			fresh.units[kind] = maxi(1, _number(h.units[kind], 1))
	var used := {}
	var mains := {}
	for b: Variant in h.buildings:
		if not b is Dictionary or not data.buildings.has(b.get("kind")):
			continue
		var tile := _number(b.get("tile"), -1)
		var main := main_of(b.kind)
		if main == "farm" and int(fresh.quest.farm) == 0:  # from before the farm quest: it comes back, as big as it was, once the quest is won
			fresh.farm_was = clampi(int(str(b.kind).right(1)), 1, 3)
			fresh.farm_gone = 1
			continue
		if main == "farm":
			fresh.farm_size = clampi(int(str(b.kind).right(1)), int(fresh.farm_size), 3)
		if b.kind == "dragon_nest" and int(fresh.quest.dragon) < book.quests.dragon.islands.size():  # from before the dragon quest: the mage tower it grew from
			b = {"kind": "mage_tower", "tile": b.get("tile"), "free": b.get("free", false), "by": b.get("by", ""), "color": b.get("color", -1)}
			fresh.gold += 0 if b.free == true else int(book.nest_back)
			fresh.nests_gone = int(fresh.get("nests_gone", 0)) + 1
		elif b.kind == "dragon_nest" and mains.has("nest"):
			continue
		if b.kind == "dragon_nest":
			mains.nest = true
		if b.kind == "fox_den":
			if mains.has("den") or int(fresh.quest.fox) < book.quests.fox.islands.size():
				continue
			mains.den = true
		if b.kind == "siege_workshop":
			if mains.has("workshop") or int(fresh.quest.siege) < book.quests.siege.islands.size():
				continue
			mains.workshop = true
		if tile < 0 or tile >= int(book.home_size) * int(book.home_size) or used.has(tile) or (main != "" and mains.has(main)):
			continue
		if main == "" and not _may_stay(b.kind) and not b.kind in ["dragon_nest", "siege_workshop", "fox_den"]:
			continue
		used[tile] = true
		mains[main] = true
		if main == "keep":
			fresh.buildings.push_front({"kind": b.kind, "tile": tile})  # the hall is always first
		else:
			var one := {"kind": b.kind, "tile": tile}
			if b.get("free") == true:
				one.merge({"free": true, "by": str(b.get("by", "")).left(16), "color": clampi(_number(b.get("color"), -1), -1, 20)})
			fresh.buildings.append(one)
	if not mains.has("keep"):
		return false
	fresh.slopes = _good_slopes(h.get("slopes"), fresh)
	home = fresh
	_good_squads(h)
	forever = {"version": 1, "keepsakes": keeps}
	if h.get("offer") is Array:
		home.offer = h.offer.filter(func(id: Variant) -> bool: return book.keepsakes.has(id))
	if home.won and home.offer.is_empty():
		home.offer = _make_offer()
	return true


func _number(v: Variant, otherwise: int) -> int:
	return int(v) if (v is int or v is float) and is_finite(float(v)) and absf(float(v)) < 1e9 else otherwise
