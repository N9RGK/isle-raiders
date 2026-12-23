extends SceneTree
## Plays whole games without graphics and prints how they went. Run: tools/check.sh balance

func _init() -> void:
	for setup: Array in [[1, true], [1, false], [2, false], [4, false], [6, false]]:
		var wins := 0
		var reached := 0
		var most := 0
		var slowest := 0
		var spent := 0
		var ticks := 0
		var stuck := 0
		var games := 6
		for g in games:
			var sim := CoreSim.new(GameData.all(), 100 + g)
			var bots: Array[TestBot] = []
			for p: int in setup[0]:
				sim.add_player(p, "Bot")
				bots.append(TestBot.new(sim, p, setup[1]))
			while sim.phase != CoreSim.WON and sim.phase != CoreSim.LOST and sim.tick < 20 * 60 * 25:
				for b in bots:
					b.think()
				var t := Time.get_ticks_usec()
				sim.step()
				t = Time.get_ticks_usec() - t
				slowest = maxi(slowest, t)
				spent += t
				ticks += 1
				sim.take_events()
				most = maxi(most, sim.units.size())
			stuck += 1 if sim.phase == CoreSim.FIGHT else 0
			wins += 1 if sim.phase == CoreSim.WON else 0
			reached += sim.wave
			sim.dispose()
		print("%d player(s)%s: won %d of %d (%d stuck), average wave %.1f, minutes %.1f, most units %d, tick avg %.2f ms, worst %.1f ms" % [
			setup[0], " doing nothing" if setup[1] else "", wins, games, stuck, reached / float(games),
			ticks / 20.0 / 60.0 / games, most, spent / 1000.0 / ticks, slowest / 1000.0])
	quit()
