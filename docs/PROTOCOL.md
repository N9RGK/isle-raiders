# Network protocol, version 27

Rides on the Meetpoint relay (`docs/network-games.md` in n9wxu/julicher-games). App `isle-raiders`. Rooms hold 6.
The first byte of each payload is its type. For types 2 to 6 the second byte is the number of the battle (1 to 255, new with every FULL): anything that
carries another number is late news from an earlier battle and is thrown away. JSON is UTF-8. Numbers are little-endian.

| Type | From | Body |
|---|---|---|
| 1 HELLO | guest | `{name, color, device, perks}` right after joining; color is a wish, -1 for any; device is a random id kept by the browser, so a kicked player is known again; perks are checked by `CoreSim._fair_perks` |
| 2 FULL | host | `{island: {size, seed, level[], ramp[], look?}}` (`look`: a name in `data/looks.json`) to a newcomer, or to all for a new island |
| 3 META | host | `CoreSim.meta()`, whenever it changes |
| 4 SNAP | host | snapshot, 10 a second |
| 5 EVENTS | host | `{list: [{e, ...}]}` after the snapshot of the same tick. Only `died` means a unit died, and only when the snapshot before it no longer has that unit: one that is just missing from a snapshot leaves quietly |
| 6 CMD | guest | `{c: "move", squad, tile}`, `{c: "build", kind, tile}`, `{c: "sheep", tile}`, `{c: "recruit"}`, `{c: "cast_off"}` (your ship leaves the beach), `{c: "reinforce", squad}`, `{c: "stomp", squad}` (your giant), `{c: "rebuild", tile}` (a ruin of the old keep), `{c: "shift", squad, into}` (into animals and back; `into` is which animal, or their own kind; without it they swap between the last two), `{c: "vote", for: "stay" or "sail"}`, `{c: "repair", tile}`, `{c: "sell", tile}`, `{c: "claim", tile}`, `{c: "upgrade", tile, kind}`, `{c: "gear", item}`, `{c: "color", color}`, `{c: "land", tile}` (where my ship comes ashore), `{c: "auto", squad, on}` (may this dragon choose its own FOOMs), `{c: "pause"}` (stops or restarts, anyone may), `{c: "card", card}`, `{c: "next_wave"}` |
| 7 NOTICE | host | `{text}` why a command was refused |
| 8 BYE | host | `{text}` to someone kicked, or back too soon; the relay's own `kick` follows |

**Snapshot:** tick u32, unit count u16, then per unit (12 bytes): id u16, kind u8 (place in `data/units.json`), squad u8
(place in `meta.squads`, 255 for none), x u16, y u16 (1/2048 tile), health u8 (255 is full), flags u8 (1 moving,
2 fighting, 4 leads a named squad, 8 carries an egg, 16 a dragon on the ground, 32 in a net, 64 digging under the ground, 128 knocked over), facing u16 (65535 is a full turn). Then boat count u8, and per boat (10 bytes): id u16, kind u8, crew u8,
x i16, y i16 (1/256 tile), facing u16.

Events: `shot` (`k`: rock, arrow, bolt, fire or hex; aimed at a unit `to` or a building `tile`), `beam`
(`n` is which crystal), and `loot level trained bought downed early sold claimed foom sunk repaired block sheltered swing boom built upgraded geared knock fell boat landed sheep recruit boss called relic found died gone mother glow roar mother_lands calmed grave risen held digs rustled sheep_back lamb meadow grumpy unmasked huffs huffed hushed crumbled crystal_grows roll spring crash bell stomp giant giant_tired giant_calm giant_helps shift swap fox fox_caught hop burrow dust bump mended climbed crops_grow ship aim burning lucky ambush freed aboard hammer ship_grows alight ashore net unnet egg_taken egg_gone egg_back wave
cleared won lost sally ram_hit kings_stone gate_down tower_taken grail grail_loose grail_taken grail_given kneels rises lance winded charge`.

`meta.paused` stops the clock for everyone; orders still work. While paused the host only sends when something changed.

`meta.boss_next` names the boss of the coming wave, or is empty.

`meta.relic` is `none`, `shore` (waiting at `meta.relic_tile`), or `found`. Each player in `meta.players`
has `gear` (levels by item name, the same for everyone since 0.5.2), `hearts` (Star Hearts to spend), `training` (upgrade cards by id, the same for everyone since 0.7.1), `offer` (up to three cards to
pick from), `hands` (more offers waiting behind it, oldest first), `perks` (what they brought from their campaign: `squads`, one of which may have a `dragon` {name, grown} it rides, any `crew: true` that brings catapults or `ram: true` that brings battering rams, and `animal` with `wild: true` when it arrives as that animal, `animals` (all they can turn into), `picks`, `supplies`, `soldiers`, `sky`, `cloaks`, `siege`, `banner`, `shield`, `ship` {name}) and `reserve` (their own squads still on the boat, who come ashore with `recruit` for nothing). A squad also has `netted`, `auto` (a dragon choosing its own FOOMs), `dragon` (its name, or empty) and `size` (a young dragon is small); `meta.mother` is true while the mother dragon fights and `meta.eggs_lost` counts stolen eggs. A player's `ship` is empty, `sailing` (still choosing a beach) or `landed`. `meta.captive`: empty, `caged`, `walking` or `safe`; a building's `fire` is true while it burns. `meta.siege`: someone here knows the engineer, so everyone may build what `needs` "siege". A squad's `level` grows in battle; one with a `leader` and `sid` belongs to a player's campaign and takes `level`, `deeds` and `beaten` home; `villagers` marks locals
anyone may lead.

`meta.trip` is `{}` in quickplay. In the campaign: `kind` (`trip`, `attack`, or `visit` for an island someone asked everyone to play), `island`, `title`, `story`, `danger`, `last`. Each player's
own game works out their reward from it when `phase` becomes `won` or `lost` (`CoreCampaign.finish`); nothing about homes is sent.

`meta.place` is `{name, maker}` on an island someone made in the map maker, else `{}`.

**Room info** (relay `info`, 512 bytes): `isPlaying`, `freeSeats` and `canWatch` for the site's lobby of all games; `party: true` and `who` (names)
when it is an alliance (shared campaign), `help: true` while a hall is being attacked, and `key`, by which a browser knows its own rooms. Old home servers drop these facts, so the room's name also ends in
"'s alliance". A page opened with `#CODE` joins that room.

A squad of kind `dragon` has one flying unit and tile -1. A `move` command to it means "FOOM there"; `wait` in its
`meta.squads` entry counts down until it may go again.

## Shared campaigns (`game/party.gd`)

One room for the whole evening; battles use the messages above inside it. All JSON.

| Type | From | Body |
|---|---|---|
| 20 HI | guest | `{name, color, device, vote, in, trips, spear, hall, map}` on arrival |
| 21 PARTY | host | `{members: [{id, name, color, vote, in, asked (had their extra time), trips, quest: {dragon, siege, boat}}], choices: [{id, title, about, icon}], phase: "home" or "battle", round, go_in, leader (who sounded the horn first, or -1), where}` on every change |
| 22 SAY | guest | the same as HI without `device`, whenever something changes. `vote` is a choice's id, `stay` ("not now"), or empty for no answer yet. `in` asks to be in the running battle, or to leave it. `hall` is `{seed, buildings, slopes, quest, units, dares, dare}` (`dare`: raiders called for fun) when asking friends to defend it, and `map` is a `CoreMap.to_dict()` when asking them to play an island I made |
| 23 MORE | guest | `{}` more time, please. Counts once per trip for each player who is going; it sets the clock back to `more_seconds` and never adds up |
| 24 GO | guest | `{}` stop waiting for answers, from anyone who is going; or cut a running countdown to 3 seconds, only from the `leader` |

**Sailing:** once everyone has answered, `go_in` counts down (seconds; below 0 means it isn't running). Then `phase` becomes `battle`, and only members
with `in: true` go: each sends HELLO to the battle, which is already running. The others stay at home. Anyone may set `in` later, or leave with `in: false`,
and stays in the alliance either way. The battle runs on the host's computer even when the host stays home. When nobody is left in it, it is over.
When the host goes, the relay names a new one (`owner`); that player already has the list and carries on. A battle that was running is over and counts for nobody.
A host who loses the relay finishes the battle alone.

**Making sure a guest is heard:** a host at home answers HELLO with PARTY, so a guest who took the room for a quick game switches over. A guest who
is missing from `meta.players` sends HELLO again. A HELLO from someone already in the battle gets FULL and META again.

## The family's islands (home server only, not the relay)

`GET /maps` gives `{maps: [CoreMap.to_dict()]}`. `POST /maps` with `{owner, map}` adds or replaces one, and `{owner, map, gone: true}` takes it out.
`owner` is the browser's own random id: only the maker's browser may change a map, and the id is never given out. Files are in `maps/`, which git
ignores because they hold children's names. On the public site none of this exists, and maps travel as `ISLEMAP1-` codes.

`meta.locked` lists buildings nobody on the team has learned yet, `meta.flock` is {meadow, few, count} on sheep island, and a building's `hushed` is true while a husher keeps it quiet. A rustler's flag 8 means it carries a sheep. Perks also carry `knows` (learned buildings) and `fold` (sheep farm level, 0 to 3).

`meta` also has `grail` ({} or {part, state, by (the squad that carries it), towers, gates}, see `core/grail.gd`), `works` (ruins: [{tile, kind, asked}]; a player's `builds` is how many they may still ask for), `burrows` and `doors` ([[tile, tile]]), `lawn` (rows whose boulder has been rolled, "row:side"), and for each squad `animal`, `shifted`, `base` (what it is otherwise, while shifted) and `hp` (a giant's). On the atoll `hunt` ({pool, fear 0 to 1, caged, boss}; `waves` is 0, since it takes as long as it takes) and the island itself has `pools` ({tiles: [[tile, pool]], gaps, cage}).

## Ships at sea (version 27)

`meta.players[].ship` is `""`, `sailing`, `landing` (for `ship_glides` seconds, toward `berth`), `landed` or `sunk`; `ashore` says whether their squads have come ashore yet. Where a sailing ship is follows from
`course` and the snapshot's tick (`core/ship.gd`: `spot(way_round(island), course + turned(rules, tick))`), so it is never sent. Events: `swing` with `boing: true` is a bunny, `shot` with `boat: true` flies at a boat id, `boat_hit`, `boat_sunk {count}`,
`cast_off`, `gunboat`, `timber {tile, dir, t}`, `wood_grows`, `fort_taken`. `kraken_grab {boat, t, color}` starts a grab that takes `t` seconds; `holds: true` only holds a ship still. `kraken_peek`, `swam {kind}`.
`meta.timber` is `[[tile, direction it falls], ...]`. `meta.players[].horns`: foghorns they may still build. `meta.hunt` is `{pool, caged}`.
