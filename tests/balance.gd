extends SceneTree
## Plays whole games without graphics and prints how they went. Run: tools/check.sh balance
## What we want (the family, 2026-12-23): squads led well can win without buildings; a few full towers do very well; a casual
## player wins more often than not; doing nothing loses; scary is clearly harder than normal, with room above it.
## Options after "--": quickplay or campaign for half of it; a style ("squads") or trip ("last") for just those.

const GAMES := 8


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if not "campaign" in args:
		for style: String in ["idle", "squads", "towers", "casual", ""]:
			if _skip(args, style):
				continue
			for people: int in ([1] if style == "idle" else [1, 2, 4, 6]):
				_play("quickplay", style, people, "")
	if not "quickplay" in args:
		for built: bool in [false, true]:
			for choice: String in ["normal", "scary", "last", "attack", "giant:1", "giant:2", "fox:1", "fox:2", "fox:3", "farm:1", "mage:1", "sheep:1", "keep:1", "dragon:1", "dragon:2", "dragon:3", "siege:1", "boat:1", "boat:2", "boat:3", "grail:1", "grail:2", "grail:3", "camp", "kraken:1"]:
				if _skip(args, choice):
					continue
				for people: int in [1, 2, 4]:
					_play("good home" if built else "new home", "casual", people, choice)
	quit()


func _skip(args: PackedStringArray, what: String) -> bool:
	var wanted := Array(args).filter(func(a: String) -> bool: return not a in ["quickplay", "campaign", "talk"])
	return not wanted.is_empty() and not what in wanted and not (what.contains(":") and what.get_slice(":", 0) in wanted)


func _play(where: String, style: String, people: int, choice: String) -> void:
	var wins := 0
	var reached := 0
	var stuck := 0
	var minutes := 0.0
	var slowest := 0
	var foes := 0
	for g in GAMES:
		var setup := {}
		var perks := {}
		if choice != "":
			var c := CoreCampaign.new(GameData.all())
			c.start(200 + g)
			if where == "good home":
				_build_up(c, g)
			c.home.quest.grail = int(choice.right(1)) - 1 if choice.begins_with("grail:") else 0
			c.home.quest.dragon = int(choice.right(1)) - 1 if choice.begins_with("dragon:") else 0
			if choice.begins_with("boat:") and int(choice.right(1)) > 1:  # with the ship you have by then
				c.home.quest.boat = int(choice.right(1)) - 1
				c._launch_ship()
				c.fill_boat()
			if choice == "camp":
				c.home.trips = maxi(4, int(c.home.trips))
				c.home.units.spear = 1
				c.book = c.book.duplicate()
				c.book.quest_chance = 0.0
				c.book.camp_chance = 100
			setup = c.trip_setup("scary") if choice == "camp" else c.attack_setup() if choice == "attack" else c.trip_setup(choice)
			perks = c.perks()
		setup.coming = people
		var sim := CoreSim.new(GameData.all(), int(setup.get("seed", 100 + g)), setup)
		var bots: Array[TestBot] = []
		for p in people:
			sim.add_player(p, "Bot", -1, perks)
			var b := TestBot.new(sim, p, style == "idle")
			b.style = "" if style == "idle" else style
			b.rng = CoreRng.new(g * 31 + p * 7 + 5)
			bots.append(b)
		while sim.phase != CoreSim.WON and sim.phase != CoreSim.LOST and sim.tick < 20 * 60 * 25:
			for b in bots:
				b.think()
			var t := Time.get_ticks_usec()
			sim.step()
			slowest = maxi(slowest, Time.get_ticks_usec() - t)
			sim.take_events()
			foes = maxi(foes, sim.units.size())
		if choice.contains(":") and "talk" in OS.get_cmdline_user_args():
			print("   ", choice, " ", sim.grail.get("state", ""), " of ", sim.waves.size(), " x", people, " ", sim.phase, " wave ", sim.wave, " eggs lost ", sim.eggs_lost, " left ", sim.units.filter(func(u: CoreUnit) -> bool: return not u.home).map(func(u: CoreUnit) -> String: return "%s %d %s" % [u.kind, int(u.hp), u.mode]))
		stuck += 1 if sim.phase == CoreSim.FIGHT else 0
		wins += 1 if sim.phase == CoreSim.WON else 0
		reached += sim.wave
		minutes += sim.tick / 1200.0 / GAMES
		sim.dispose()
	print("%-9s %-6s %-6s x%d: won %d of %d, wave %.1f, %.1f min%s, %d units, worst %.0f ms" % [where, choice, style if style != "" else "eager", people, wins, GAMES,
		reached / float(GAMES), minutes, " (%d STUCK)" % stuck if stuck > 0 else "", foes, slowest / 1000.0])


## Halfway through a campaign.
func _build_up(c: CoreCampaign, g: int) -> void:
	for main: String in ["mine", "mine", "farm", "farm"]:
		c._gift(main)
	c._learn("spear")
	c.home.squads[1].kind = "spear" if g % 2 else "archer"
	for s: Dictionary in c.home.squads:
		s.level = 5
		s.deeds = 120
	c.home.trips = 4
	for i in 2:  # towers at home matter when the hall is attacked
		var home := c.home_sim()
		var spot := home._free_tile_near(int(c.home.buildings[0].tile))
		home.dispose()
		c.home.buildings.append({"kind": "tower", "tile": spot})
	c.home.buildings[0].kind = "keep2"
