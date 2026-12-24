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

**Done, 0.12:** helping pays best: gifts to pick at home, team gold.

**Next** (design in `CAMPAIGN.md`; order set by Dan 2026-12-24: new things to play before polish)

1. **Unlock by unlock,** the same at home and away, together with **more islands**: mage college, sheep island, siege engineer.
2. **Bigger boats:** circling and landing, the three shipwright quests.
3. Shoot at ships before they land. Choosing a trip's length.
4. The three ways to get stronger, with many more cards. Data handed out by the server, so new units and tuning need no new version.
5. The big upgrades with their quests, then the dragon chain, heroes and scary islands, each as a whole series.
6. The wishes list in `CAMPAIGN.md`. A page older than the server should offer to reload.

Alongside: the art upgrade, seasons, and **the site's networking library** (step 2 of `docs/porting.md` in julicher-games): games
would survive the host leaving. It needs players keyed by a lasting id, a full saved state of `CoreSim` (today `CoreCodec` packs only
what is seen), the library loaded from `tools/shell.html` through `JavaScriptBridge.get_interface`, and a copy of it served by
`tools/play.mjs`. Step 1 (Join links and room facts) is done.
