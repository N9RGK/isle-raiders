# Design

**The campaign plan is in `docs/CAMPAIGN.md` and replaces anything here that disagrees.**

**Touchstone:** Bad North for its simplicity and feel. **What we add:** co-op, building, fantastical enemies, many game
types, reasons to play again. From Islanders: *where* you put a thing matters.

## Decided (2026-12-23)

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
- **Dragon, placeholder:** a mage tower can become a dragon nest, where a squad retrains as a dragon rider. Pick it, tap a spot,
  FOOM. Later this must be earned through the dragon chain (`CAMPAIGN.md`).

## Risk, homes and score (0.5)

- **It needs risk.** You grow stronger, but the late waves can still beat you, dragons are only in reach of witches when they
  swoop, mending in a fight costs double, and calling a wave early pays extra.
- **Your own house.** The kids kept saying "my house". Each player flags one, and friends may share the same one. Save it for
  half again the score. If it falls, **everyone else** loses half of theirs, and its owner loses only the bonus (changed
  2026-12-23, so friends guard each other). Halving happens once, however many fall. With nobody else to pay (playing
  alone, or everyone in one house) the owners pay. A house nobody flagged costs no one.
- Score: 100 a wave, 50 more if every house stands.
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
