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

**Next** (design in `CAMPAIGN.md`)

0. **Ten waves with bosses,** and one main dial for how hard it is.
   Also: a page that is older than the server should say so and offer to reload. Pages of different versions cannot see each other's islands, and
   nothing tells the players (Helen's island was missing from the list, 2026-12-24; cause not confirmed).
1. **Map editor** (one of the kids loves these; agreed 2026-12-23): paint land, heights, ramps, houses and a villager squad; check
   that it can be played; "Play it now"; a name and a code to share; saved islands join a family pool the horn can pick from, with
   the maker's name shown on landing. `CoreIsland.to_dict` already holds everything. Reshaping the home island comes later, for gold.
2. **Squads that last,** managed at home beside the boat, and the three ways to get stronger (CAMPAIGN.md).
3. Rickety towers for helpers. Data handed out by the server, so new units and tuning need no new version.
4. Shoot at ships before they land.
5. The first big upgrades with their own islands and quests; then the rest of the list.
6. Boats: circling, landing, storming the raider camp, and the shipwright, lumber camp and shipyard quests that upgrade your ship.
7. Dragon chain, heroes, the other scary islands.

Alongside: the art upgrade, seasons, and **the site's networking library** (step 2 of `docs/porting.md` in julicher-games): games
would survive the host leaving. It needs players keyed by a lasting id, a full saved state of `CoreSim` (today `CoreCodec` packs only
what is seen), the library loaded from `tools/shell.html` through `JavaScriptBridge.get_interface`, and a copy of it served by
`tools/play.mjs`. Step 1 (Join links and room facts) is done.
