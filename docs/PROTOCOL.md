# Network protocol, version 8

Rides on the Meetpoint relay (`docs/network-games.md` in n9wxu/julicher-games). App `isle-raiders`. Rooms hold 6.
The first byte of each payload is its type. JSON is UTF-8. Numbers are little-endian.

| Type | From | Body |
|---|---|---|
| 1 HELLO | guest | `{name, color, device}` right after joining; color is a wish, -1 for any; device is a random id kept by the browser, so a kicked player is known again |
| 2 FULL | host | `{island: {size, seed, level[], ramp[]}}` to a newcomer, or to all for a new island |
| 3 META | host | `CoreSim.meta()`, whenever it changes |
| 4 SNAP | host | snapshot, 10 a second |
| 5 EVENTS | host | `{list: [{e, ...}]}` after the snapshot of the same tick |
| 6 CMD | guest | `{c: "move", squad, tile}`, `{c: "build", kind, tile}`, `{c: "sheep", tile}`, `{c: "recruit"}`, `{c: "reinforce", squad}`, `{c: "vote", for: "stay" or "sail"}`, `{c: "repair", tile}`, `{c: "train", squad}`, `{c: "sell", tile}`, `{c: "claim", tile}`, `{c: "dismount", squad}`, `{c: "upgrade", tile, kind}`, `{c: "gear", item}`, `{c: "color", color}`, `{c: "pause"}` (stops or restarts, anyone may), `{c: "next_wave"}` |
| 7 NOTICE | host | `{text}` why a command was refused |
| 8 BYE | host | `{text}` to someone kicked, or back too soon; the relay's own `kick` follows |

**Snapshot:** tick u32, unit count u16, then per unit (12 bytes): id u16, kind u8 (place in `data/units.json`), squad u8
(place in `meta.squads`, 255 for none), x u16, y u16 (1/2048 tile), health u8 (255 is full), flags u8 (1 moving,
2 fighting), facing u16 (65535 is a full turn). Then boat count u8, and per boat (10 bytes): id u16, kind u8, crew u8,
x i16, y i16 (1/256 tile), facing u16.

Events: `shot` (`k`: rock, arrow, bolt, fire or hex; aimed at a unit `to` or a building `tile`), `beam`
(`n` is which crystal), and `loot bought downed early sold claimed foom sunk hatched repaired block sheltered swing boom built upgraded geared knock fell boat landed sheep recruit relic found died wave
cleared won lost`.

`meta.paused` stops the clock for everyone; orders still work. While paused the host only sends when something changed.

`meta.relic` is `none`, `shore` (waiting at `meta.relic_tile`), or `found`. Each player in `meta.players`
has `gear` (levels by item name, the same for everyone since 0.5.2), `hearts` (Star Hearts to spend), `house_lost` (their own house fell) and `let_down` (a friend's did, so
their score is halved). `fell` carries `owners`, the ids of those who lived there.

A squad of kind `dragon` has one flying unit and tile -1. A `move` command to it means "FOOM there"; `wait` in its
`meta.squads` entry counts down until it may go again.
