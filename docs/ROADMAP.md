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

## How we work (Dan, 2026-12-24: "it's gotten very fragmented", "I have no way of controlling it")

1. **One update at a time.** Dan says "go", and only that update is built.
2. **New ideas go on the list below.** They never change the update being built.
3. **Only a bug jumps the line,** and it is fixed before the next update starts. "Bug" means broken.
4. **An update arrives finished:** tested, installed once, with a short note. No part-updates in between.
5. **Then stop and wait.** Do not start the next one unasked.

The family reads the same plan in the "Build plan" tab of the design doc. Keep both alike.

## The seven updates (design in `CAMPAIGN.md`; order set by Dan, 2026-12-24)

1. **The dragon series.** First, so dragons can be used in everything after it (Dan, 2026-12-24). **No dragons of any kind until a player has beaten this quest:** the
   nest leaves the mage tower's upgrades until then. Three islands at once (10, 10 and 12 rounds), hunters and egg thieves, the crags, **the mother dragon as the final boss**, the
   nest at home with one more level, spearmen who climb on. Nests already at home go away until their
   owner beats the quest (Dan, 2026-12-24): they turn back into the mage tower they grew from, gold returned *(suggested)*. "Make sure the Dragon Quest is pretty cool to make it a
   good earn." *Proposed islands and bosses are in `CAMPAIGN.md`, "Dragon chain". Do not build before Dan says yes.*
2. **Siege.** Siege engineer's island with the catapult ship as boss, siege workshop, catapult crews, trebuchet towers.
3. **Your own boat.** Rescue the shipwright, a sailing ship with more squads, circling and landing, the boat as first tower, the rowboat if it sinks.
4. **Mages and sheep.** Mage college, sheep island; the same buildings at home and away, opened unlock by unlock from wooden stockades. *Decide first: do
   players keep what they can build now? Suggested: yes.*
5. **Bigger ships.** Lumber camp, shipyard and warship, raider camp, shooting boats before they land, choosing a trip's length.
6. **Cards and gear.** The three ways to get stronger, a much bigger pool with cards for towers and buildings, gear from separate buildings, "More friends" toned
   down, data handed out by the server.
7. **Better together.** Much later (Dan, 2026-12-24). Gifts for helpers, team gold, wooden ramps at home that upgrade to a **drawbridge** (own squads cross, raiders
   can't). *Written except the drawbridge, on branch `better-together`; not fully tested, and not part of any release.*

**Bugs to check:** "no other islands in sight" while friends are playing; one three-second freeze; why pages failed to load (they retry now).

**Polish, one update of its own, whenever Dan likes:** walls that bend into the cliff, taller corner towers, no brown pad under wall archers, upgrading a whole
stretch; training ground, birds, island name, more house levels, taking down the ramps an island came with; clearer picked squad, clearer fire arrows from
towers, alliance list top right; squad faces and names; map sizes; a page older than the server offers to reload.

**New ideas:** a second dragon quest, back on a dragon graveyard island, for an upgrade for your dragon (reuses the crags' look).

**Later, no order yet:** the other big upgrades and scary islands, each as a series; heroes; treasures, sets and seasons; themes; games.julicher.net.

Alongside: the art upgrade, seasons, and **the site's networking library** (step 2 of `docs/porting.md` in julicher-games): games
would survive the host leaving. It needs players keyed by a lasting id, a full saved state of `CoreSim` (today `CoreCodec` packs only
what is seen), the library loaded from `tools/shell.html` through `JavaScriptBridge.get_interface`, and a copy of it served by
`tools/play.mjs`. Step 1 (Join links and room facts) is done.
