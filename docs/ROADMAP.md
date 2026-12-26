# Roadmap

**Done, 0.1:** one battle type (defend), six waves, random islands, guards and archers, raiders and rats, archer tower,
crystal spire, forge, exploding sheep, recruiting with squad caps, solo and online co-op for up to six.

**Done, 0.2:** tower upgrade tree with a legendary tier, house upgrades, forge gear, fog witches, tooltips, eight waves.

**Done, 0.3:** walls, archer walls, gatehouses, squads that start small and grow, a Star Heart for every player.

**Done, 0.3 and 0.4:** reinforcing and rescuing, shared tiles, late joining, keep going, sloped beaches, more gear levels, dragon
nest and rider (placeholder), stronghold, repairs.

**Done, 0.5:** own houses and score, selling, early wave bonus, magic gear, gear for towers, dragon's small fooms, more risk.

**Done, 0.5.2 to 0.5.4:** shared forge gear, supplies for kills, colors, pause, healing houses, problem reports, anyone may sell,
kick for 15 minutes.

**Done, 0.6:** the smallest campaign (home island that saves, hall, mine, farm, cottages, horns, village with spearmen, ten trips,
one keepsake forever), bigger islands, houses that pay everyone, squad levels and upgrade cards, sturdier walls and towers, shield
raiders, brutes and captains, self-FOOMing dragons, Join links for the site's lobby.

**Done, 0.7:** shared campaigns (building together, horns as ready and vote, popups, drop in and out, a new host takes over), corner gaps.

**Done, 0.7.1:** the island alliance (list in the corner, one tap to link, calls for help reach islands nearby), upgrade cards shared by the team,
joining works with an old home server, slopes where the walk was long, one island behind the menu (the washed-out picture; fix by n9wxu).

**Done, 0.8.0:** the map maker and the family's pool of islands, no build timer, votes everyone can see.

**Done, 0.9.0:** ten-wave battles with four bosses (Rat King, Witch Queen, Raider Captain, Raider King) and a shape for each island.

**Done, 0.10:** calls you answer, staying home, jumping in and sailing home without leaving the alliance; what is built on a home island stays; towers, walls and
slopes at home; gold and Star Hearts in plain sight; better rewards for helpers; pictures in the forge; bosses that last.

**Done, 0.11:** squads that last with named leaders, the roster, resting and the healer, your boat on the beach, corner gaps at cliffs, a page that
retries loading.

**Done, 0.11.1:** building upgrades as big picture cards.

**Done, 0.12.0:** the dragon quest: hunters with nets, egg thieves, the crags with their own look, the mother dragon, an egg, a nest at home and a squad that rides.

**Done, 0.12.1:** the hall at home is a timber lodge, a stone keep, then a castle, in its owner's color; long names fit on the horn cards.

**Done, 0.13.0:** siege: the engineer's quarry, battering rams, powder carriers, the Great Ram, the Catapult Ship; her workshop at home, catapult crews, three trebuchets.

**Done, 0.14.0:** fixes and small wishes: the upgrade window stays open in a fight, taps on a tower's panel are never lost, no catapult left behind at a corner, a dragon's Auto FOOM switch,
Kick inside a Party menu, a random kind of squad once spearmen are known, bosses hit 15% harder, 20 smaller round rewards with the strong ones rare, "Call raiders" at home, and tile
sets and every tower in the map maker.

**Done, 0.15.0:** your own ship: the shipwright's rescue, a sailing ship with three squads that lands where you tap and stays as a tower, the palm cove tile set.

**Fixed, 0.15.1:** "more time" before sailing could be tapped without end. It counts once per player now, and the leader has "Go now".

**Fixed, 0.15.2:** whole armies dropping dead at once. A blow that hits a crowd never fells a healthy soldier, and only three can fall to such blows in half a second. Troops who leave without dying no longer fall over on screen.

**Done, 0.16.0:** the giant quest (the smashed village, the giant's lawn, a giant of your own), and quests as surprises on ordinary trips.

**Done, 0.17.0:** the fairy fox quest: tag, magic doors, brambles, her den at home, and squads that turn into animals.

**Done, 0.18.0:** the farm quest (today's farm goes behind it) and the old keep quest (the Crenellator, a fourth level for the hall, the mine and the farm).

**Done, 0.19.0:** the kraken quest: the ship graveyard atoll, foghorns, the Wreckers, and a kraken of your own that sinks raider boats.

**Done, 0.20.0:** the mage college (mages, mage and crystal towers), the sheep meadows (a sheep farm that sends exploding sheep by itself), and learning to build step by step on every new island.

**Done, 0.20.1 (bug fixes):** nobody dies before the first wave; friends arriving never cost anyone a squad; a dropped player gets their own squads back and returns to the battle by
themselves; late news from an earlier battle is ignored; ships sail until you pick a beach, with an outline of the ship as the cursor, and don't block troops; upgrades wait in line; the far end of
a home island can be built on; villages have random names and people, and other places may send a squad too; hills that drop into the sea; squads cut the corner past a hill on the beach.

**Done, 0.21.0:** ships that sail, shoot, glide in and set sail again; raider boats that can be sunk; the lumber camp, the shipyard and the raider camp; two bigger ships; short trips. The kraken is a squid, really swims,
is caught as soon as it is in the cage, takes boats in a proper scene, and shows itself in every battle; one foghorn each per round.

**Done, 0.21.1:** all quests on super scary trips, half of which are one; no short trips; the last battle is on hold; a new heart; a sunk boat pays everyone
(it used to pay nothing); a quest never pays less than a super scary trip.

**Done, 0.21.2 (bugs):** squads turn into animals on the home island and sail like that; an Animals button; owls and bunnies are bigger; never more than three soldiers fall in a second;
and the big one: when the host of a battle went home (or came back) while friends fought on, everybody's army was wiped out. `tests/online.gd` checks it now.

**Done, 0.21.3:** owls redrawn (Dan: "floating cats with boards smacking into them"): a round face, wings that bend, and they sit down and fold them when they stand still.

**Done, 0.21.4:** bunnies hop at raiders and stab them with knives (Dan); in battle a squad can become any animal you have unlocked; crows with wings that bend.

**Planned, waiting for Dan's go: more steps for towers, stronger squads** (Dan, 2026-12-26). The younger kids upgrade towers and walls but never the forge. So: towers 4 -> 7 steps and walls 3 -> 5 (today's looks
spread out, a visible addition on the same model in between, no new art past the top), a top step about half again as strong, cheaper steps; forge down to 2 levels of each; `level_power` 0.15 -> about 0.25 with
visible gear at squad levels 3, 6 and 9. Check it with `tests/balance.gd`. Same text in Dan's build plan.

**Planned, waiting for Dan's go: the Grail quest** (Dan, 2026-12-26). For King Arthur: the Grail is in a castle, you lay siege to it, and the prize is battering rams of your own. Suggested as three islands: the king's
camp (guard the ram being built), the castle gate (walk the ram to it), the Grail (take the towers and the keep, then hold the castle). Full text in the Grail quest tab of Dan's doc. Our rams need a use when defending: a charge. Decided: you win the Grail, hand it to Arthur, and he keeps it.

**Asked for by Dan, 2026-12-26, not built:** tile sets that differ more (grass colors, kinds of trees); the raider camp's fort on many kinds of islands; a real prize for the last battle; pages in the
background should not report a freeze.

*Average young player alone (bot):* village 10 of 16, lawn 6 of 10, tag 7 of 8, brambles 6 of 10, dark wood 7 of 8, farm 6 of 10, old keep 6 of 12, kraken 12 of 16. Groups won all of theirs. To watch when real children play: the old keep alone.

## How we work (Dan, 2026-12-24: "it's gotten very fragmented", "I have no way of controlling it")

1. **One update at a time.** Dan says "go", and only that update is built.
2. **New ideas go on the list below.** They never change the update being built.
3. **Only a bug jumps the line,** and it is fixed before the next update starts. "Bug" means broken.
4. **An update arrives finished:** tested, installed once, with a short note. No part-updates in between.
5. **Then stop and wait.** Do not start the next one unasked.

The family reads the same plan in the "Build plan" tab of the design doc. Keep both alike.

## The seven updates (design in `CAMPAIGN.md`; order set by Dan, 2026-12-24)

1. **The dragon series.** *Built in 0.12.0.* Three islands, the mother dragon, your own dragon at home.
2. **Siege.** *Built in 0.13.0.* One island, the engineer, catapult crews, trebuchets, the catapult ship.
3. **Your own boat.** *Built in 0.15.0.* The shipwright, the sailing ship, landing where you tap. A sunk ship is whole again at home.
**New order (Dan, 2026-12-24): these five first, in one pass, then the rest below.** Each has its own tab in the family's doc.
   giant (*built in 0.16.0*), fairy fox (*built in 0.17.0*), kraken (*built in 0.19.0*), farm and old keep (*built in 0.18.0*).
4. **Mages and sheep.** *Built in 0.20.0.* Mage college, sheep island; the same buildings at home and away, opened unlock by unlock from wooden stockades. *Decided (Dan,
   2026-12-24): players keep everything they can build now; the small unlocks start on their next new island. A reset may come later, only if Dan asks.*
5. **Bigger ships.** *Built in 0.21.0.* Animations for sailing and landing, moving your ship after she has landed, shooting while she sails. Lumber camp, shipyard and warship, raider camp, shooting boats before they land, choosing a trip's length.
6. **Cards and gear.** The three ways to get stronger, a much bigger pool with cards for towers and buildings, gear from separate buildings, "More friends" toned
   down, data handed out by the server.
7. **Better together.** Much later (Dan, 2026-12-24). Gifts for helpers, team gold, wooden ramps at home that upgrade to a **drawbridge** (own squads cross, raiders
   can't). *Written except the drawbridge, on branch `better-together`; not fully tested, and not part of any release.*

**Bugs to check:** "no other islands in sight" while friends are playing; one three-second freeze; why pages failed to load (they retry now).

**Polish, one update of its own, whenever Dan likes:** walls that bend into the cliff, taller corner towers, no brown pad under wall archers, upgrading a whole
stretch; training ground, birds, island name, more house levels, taking down the ramps an island came with; clearer picked squad, clearer fire arrows from
towers, alliance list top right; squad faces and names; map sizes; a page older than the server offers to reload.

**New ideas:** gear for squads and relics for buildings, to trade with friends (tab "Gear and relics" in the doc; relics stay at home and may work island-wide); more levels for the siege workshop; boulders that sink raider boats before they land (with "Bigger ships"); towers with dragons, one more nest level, spearmen who run to the nest and climb on (Dan: "an upgrade for later"); a second dragon quest, back on a dragon graveyard island, for an upgrade for your dragon (reuses the crags' look).

**Later, no order yet:** the other big upgrades and scary islands, each as a series; heroes; treasures, sets and seasons; themes; games.julicher.net.

**Designing new quests:** `QUEST_PROMPT.md` is a prompt to paste into any AI; it hands back a plan to build from. Keep its list of what exists up to date.

Alongside: the art upgrade, seasons, and **the site's networking library** (step 2 of `docs/porting.md` in julicher-games): games
would survive the host leaving. It needs players keyed by a lasting id, a full saved state of `CoreSim` (today `CoreCodec` packs only
what is seen), the library loaded from `tools/shell.html` through `JavaScriptBridge.get_interface`, and a copy of it served by
`tools/play.mjs`. Step 1 (Join links and room facts) is done.
