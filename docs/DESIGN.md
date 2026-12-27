# Design

**The campaign plan is in `docs/CAMPAIGN.md` and replaces anything here that disagrees.**

**Touchstone:** Bad North for its simplicity and feel. **What we add:** co-op, building, fantastical enemies, many game
types, reasons to play again. From Islanders: *where* you put a thing matters.

## Decided (2026-12-23)

- **More, smaller steps for towers and walls, and squads that really grow** (Dan, 2026-12-26: the younger kids upgrade towers and walls but never open the forge, so they fell behind). Towers have seven steps, walls
  five; every step shows something new; the top step is about half again as strong as before, and nothing was drawn past it. The forge is a bonus with two steps of each thing. A squad level gives a quarter of its first
  strength and health (`level_power`), and new gear you can see at levels 3, 6 and 9 (`gear_levels`).
- **Quests live on super scary trips, fifty-fifty** (Dan, 2026-12-26). Normal is just normal. No short trips. The last battle is on hold until it gives something worth having.
- **The kraken is herded, not beaten** (Dan, 2026-12-25): no bar, no waiting for the end of a round. In the cage means caught.
- **A ship lands only where her captain says** (Dan, 2026-12-25). She sails on through the fight until then. A landed ship never blocks troops.
- **You get every upgrade you earn** (Dan, 2026-12-25). Hands you have not picked from wait in line; the game never picks for you.
- **The network never costs anyone a soldier** (Dan, 2026-12-25). No deaths before the first wave, no squads taken away when friends arrive, and your squads wait for you if you drop out.
- **Home and battle.** Battles are short. Home is where you build and grow.
- **Battle types:** defend, raid, invade, quest or retrieve. Home can be attacked too.
- **Each player has their own island.** (The shared cluster with bridges was dropped; see `CAMPAIGN.md`.)
- **Few, small squads.** Most squads each: 2 players 3, 3 to 4 players 2, 5 to 6 players 1; large islands add 1 each.
  Start with fewer. (Solo is 4 for now: not confirmed by the family.)
- **Soldiers fight as individuals.** A squad must never move like one block.
- **Placement bonuses are obvious, never a puzzle:** high ground, cliffs, a few natural neighbours. Good spots glow.
- **Boats grow:** rowboat, longship, carrack, galleon. Deck slots hold squads, towers or loot. Boat towers fire while
  sailing in and after landing. If a boat sinks you row home on a raft made of scraps; its parts may wash up later.
- **Siege engines:** ram, catapult, trebuchet, ballista, wobbly rocket racks. **Crystals** floating over towers fire beams.
- **Exploding sheep.** Obviously.
- **Relics:** odd, overpowered finds that last one session. Seasons come later, if ever.
- **A nearby lair each playthrough** (dragon nest, bandit camp, crow roost, rat warren) pokes at you until you clear it.
  Pressure, never a forced sally and never an instant loss.
- **Battle defenses are rebuilt each time;** the home island persists (see `CAMPAIGN.md`).
- **Enemies want different things** and so play differently: rats chew any building, raiders go for houses.

## Decided after the first playtest (2026-12-23)

- The kids enjoyed it. **Rats stay strong.** They are a plague that takes out anything not upgraded or defended. Answer
  them with features, not by weakening them.
- **Buildings upgrade.** Towers: rocks, then a choice of arrows or magic, then crossbows or a crystal, then a legendary
  fourth tier. Each tier has more spikes, then a low wall, then a tiny castle, and shrugs off more of the rats' damage.
- **The fourth tier needs a rare find** (the Star Heart): at most one a game, and not in every game.
- **Treasure is never a race.** When one squad picks up a Star Heart, every player gets their own and picks their own tower.
- **Never show a locked legendary.** The kids were let down by "needs a Star Heart". Secrets stay hidden until found.
- **Raiders pay as they fall:** each wave pays every player 6 supplies in small steps during the fight, so there is money for repairs right then. The payment after a wave went down to match.
- **Pause:** anyone may pause and anyone may resume. Building and orders work while paused.
- **Colors:** players pick their own, no two alike, and the computer remembers it.
- **An upgraded house heals:** after each wave every squad gets one soldier back, wherever it stands. Not fallen squads.
- **Overpowered is the reward.** The Star Tower "almost wins the thing single handedly" and that is the good fantasy. Never
  make enemies tougher to cancel out upgrades. The small castle walls round the towers are liked: keep them.
- **The forge does not upgrade.** It is a shop, and **everything bought there helps the whole team** (changed 2026-12-23: gear used to be personal).
- **Ranged enemies.** Fog witches throw hexes at soldiers and houses. Guards' shields stop half; archers outrange them.
- Everything explains itself: hover with a mouse, or tap.
- Ringing a house with towers is allowed. Raiders then attack the ring.
- Aim to publish on games.julicher.net soon. Stay under 50 MB.

## Walls and squads (0.3)

- Walls join up with their neighbours. Tap one to add an archer (one per piece) or turn it into a gatehouse.
- Your squads always pass through gatehouses, even in a fight. Raiders never do; walled out, they break the nearest piece.
- Wall off whatever you like, even without a gate: raiders will break in, and you can sell a wall. At least four beaches stay open.
- Squads start at five and grow to nine by buying "Bigger squads" at a forge. (In the campaign the farm does this.)

## Squads, dragons, endings (0.3 and 0.4)

- **No free respawns.** Reinforce for supplies; a friend may pay to bring your fallen squad back.
- The last soldier of a squad runs to the nearest house and makes it stronger for good.
- Two players may share a tile. Never three squads.
- **Late joiners are welcome** and start like anyone else: two squads up to four players, one after that. Nobody gives a squad up.
  Leaving and rejoining gives back exactly what you had. `_test_late_joiners` tries every mix.
- Four house levels, and anything can be repaired at any time.
- A bonus each wave when no house falls, fireworks at the end, and "Keep going" for endless waves.
- **The hall must impress** (0.12.1, Dan: "more of a cool keep as it upgrades. I got complaints that it is bland"): lodge, stone keep, castle. Roofs, banners, flags and
  lookouts wear the owner's color, its gate always faces front, and a finished upgrade gets fireworks. Looks only: strength and prices are as before.
- **Round rewards** (0.14, Dan: "more diverse and less powerful. the powerful ones like larger groups should be less common"): `often` in `data/training.json` is how likely a card
  is, `needs` and `kinds` keep out what the team can't use, `now` does something at once. Rare ones have a golden edge.
- **Calling raiders** (0.14) pays 20 gold, 15 for helpers, no Star Heart. Nothing is lost: no resting squads. What is built stays, as in any defense of a home island.
- **Made islands** can have towers. Trips and quick games skip one whose towers cost more than `fair_cost` (`data/maps.json`); friends can always play it together.
- **New islands learn to build step by step, old ones keep everything** (Dan, 0.20). What one friend knows, the team can build. Never take a building away from an island that has it.
- **An army never drops dead all at once** (Dan, 0.15.2, 0.21.2). `falls` in `data/rules.json`: at most three of ours fall in any second, whatever hits them; the others are left just standing. `crowd_blow`: one blow that catches many takes at most half of a soldier's health.
- **No button may hold others up for as long as someone keeps tapping** (Dan, 0.15.1, "big trolling issue"). Anything that makes friends wait has a limit per player, and the others have a way on.
- **Your own ship** (0.15): one squad more, a tower, and choosing where to start. Nobody can lose it (whole again at home).
- **Siege** (0.13, 2026-12-24): one island instead of a chain, since the plan asked for one. Catapults are a squad you turn into a crew at home, like the dragon, not something bought in
  battle. Trebuchets are shared by the team, so nobody is left out when one friend has them.
- **Dragons are earned** (0.12, Dan 2026-12-24): nobody has one of any kind before beating the dragon quest. After that it is chosen **at home**, at the nest: one squad
  rides it for the whole trip. No nests and no dragon training in battle, and only the player who picked a rider has one. Towers with dragons come later.

## Risk, homes and score (0.5)

- **It needs risk.** You grow stronger, but the late waves can still beat you, dragons are only in reach of witches when they
  swoop, mending in a fight costs double, and calling a wave early pays extra.
- **Houses belong to everyone** (2026-12-23). "My house" made people guard only their own, and a penalty for a friend's lost house made
  them resentful. So no penalties: every house still standing after a wave pays every player and scores for every player. A flag on a
  house is only for fun. Do not bring back rewards or penalties tied to one player's house.
- **Mostly automatic** (2026-12-23). Small kids play too, and the older ones must enjoy having them along. Every cool thing works by itself
  and can be steered by those who want to: dragons pick their own FOOM after a moment, a forgotten upgrade card is taken for you,
  guards chase down witches and return to their post.
- **Squads can carry a battle** (2026-12-23: "it feels like you have to pack the entire island"). Squads level up from beating raiders and
  surviving waves; after every wave each player picks one of three cards. A few fully upgraded towers do very well. The measure is
  `tools/check.sh balance`: squads led well win without buildings, three full towers win, a casual player wins more often than not, doing
  nothing usually loses, and scary and last battles are clearly harder than normal ones. The eager bot always winning is fine.
- **Upgrade cards belong to the team** (2026-12-24: "a stronger sense of teamwork"). Everyone still picks one of three after each wave, and every
  pick helps every squad on the island. Friends are dealt different cards. With more players each card counts for a bit less (`card_share`),
  but together they add up to more. Late joiners have all of it.
- **Nobody may ever look at an empty sea** (2026-12-24, James on 0.7.0: an old home server left out what kind of room it was, so he sat in an empty
  quick game with buttons that did nothing). The two games now tell each other directly; a guest the host never heard says hello again; and
  whoever still has no island after 12 seconds is sent home with a reason.
- **Short ways up** (2026-12-24: "things are taking the long way around"). Bigger islands had as few slopes as small ones. Now a slope is added
  wherever the top of a cliff is more than 7 steps' walk away (`CoreIsland.add_shortcuts`). Home islands keep theirs in the save (`slopes`),
  never under a building.
- **Every campaign battle pays everyone in it,** however they got there, and Leave after a battle goes to your island, not the menu.
- **Ten waves with bosses** (2026-12-24: "four is still too short"). Quick games and trips have ten waves; defending a hall has six, then eight. Every
  battle ends with a boss, most have a mini boss before it, and each island has its own shape (`bosses` in `data/campaign.json`). Harder within
  a battle and from trip to trip. One boss, not more, for more players: he gets tougher instead (`boss_growth`). The next boss is announced a
  wave ahead. Checked with bots: a casual player wins normal trips nearly always and the last battle about 3 times in 4.
- **No forge bonus** (2026-12-24): standing beside a forge no longer helps. It made people build forges everywhere.
- **Bosses have thick skin** (`lasts`): a strong team deals thousands of damage a second, so health alone never saved them. Now each takes at least 13 to
  28 seconds to beat. Fire arrows also work for arrow and crossbow towers.
- **Upgrades are read without reading** (2026-12-24: the kids skipped them, "just a wall of text"). Every building upgrade is a big card: the building, a green
  arrow up, a bow, flame, staff or shield for what it does, and the price. The words are in the tooltip. Same card in battle and at home (`UiKit.upgrade_card`).
- **The page tries again by itself** when loading fails or stalls (James needed four reloads on 2026-12-24), and says so in `problems/`.
- **A decided battle goes quiet** (`GameSession.go_quiet`): the alliance can sail again while someone still looks at their reward, and the old battle
  must not be mistaken for the new one.
- **Only walls shut a corner** (2026-12-24: "it should be fairly hard to wall things off unless you use walls"). Two buildings that touch at a corner, or a
  building against a cliff, leave a gap for raiders and squads alike. A diagonal wall still holds raiders; your own squads slip past it.
- **Room above normal:** quickplay and normal trips are comfortable so that scary trips, the last battle and quests can be harder.
- **Bigger islands:** 17 tiles, home 21, with a second hill, four houses, and a slight taste for houses on high ground.
- **Pictures first:** anything a player picks shows a big picture (`UiKit.picture_card`).
- Score: 100 a wave, and 25 for every house standing.
- Anyone can sell any building for half its cost (changed 2026-12-23). The supplies go to its builder. Houses can't be sold.
- **Kick:** the host can take a player out for 15 minutes (`kick_minutes`). Their squads stay for anyone to lead.
- Gear is shared. Bows help all archers, arrow and crossbow towers; magic helps all mage, crystal and dragon towers and FOOMs.
- **Going on is a vote.** After a win, more than half must want to stay; a tie sails on. Once staying, or after a loss, a vote for
  a new island can be called at any time.
- When a dragon falls, say so. It has a health bar.
- Dragons make small fooms by themselves; the big one is yours to aim.
- Walls join the little walls round castle towers and halls. Gatehouses turn so there is a way through.

## Open

See the list at the end of `CAMPAIGN.md`.

## The setting so far

Warm fog, chalk islands, a teal sea. The fog-folk row in: hooded, masked, one pale light at the bow. All current art is
a placeholder; a big upgrade is planned.
