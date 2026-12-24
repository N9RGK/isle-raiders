# Architecture

```
taps -> MatchScreen -> GameSession.command() -> CoreSim.apply()          (host; guests send it over the relay)
CoreSim.step() 20 times a second -> meta / snapshot / events -> GameSession signals -> WorldView, Hud, Sfx
```

| Folder | Holds | May use |
|---|---|---|
| `data/` | Every number. JSON | |
| `core/` | Rules: island, paths, fighting, waves, snapshot packing | only itself |
| `net/` | `Meetpoint`: rooms and bytes. Knows nothing of the game | engine |
| `game/` | `GameSession` (alone, host or guest), `MatchScreen` (wiring, selection), `Main` | everything |
| `view/` | 3D. Told what happened, never decides | `core/` for reading the island |
| `ui/`, `audio/` | Menu, HUD, sounds | `view/` for portraits |
| `tests/`, `tools/` | Checks, bots, builds, home server | |

**Three streams come out of the core.** `meta()`: slow facts, sent whole when `meta_version` changes (raise it whenever
you change something in `meta()`). Snapshot: units and boats, ten times a second. Events: things to show once, such as an
arrow or a blast. The view must stay correct if an event is lost.

**The host goes through the same packing as guests,** so a guest-only display bug is nearly impossible.

**Replacing the art:** every model comes from `Models.get_mesh(name)`. Return a different mesh there and nothing else
changes. Unit meshes face +X, stand about 0.4 tall, and mark moving parts in UV2 (see `view/units.gdshader`). Colors are
all in `view/palette.gd`.

**Adding an enemy:** a line in `data/units.json` and a wave that uses it; a mesh in `view/models.gd`; new behaviour, if
any, in `CoreSim._step_foe`. Add new units at the end of the file: a unit's position is its number on the network.

**Adding a boss from known parts** needs only data: `boss` (its name), `size` (how much bigger than its mesh), `sweep` (its blow catches everyone this near),
`calls` (`{kind, every, count, most}`), `lasts` (thick skin: takes at least this many seconds to beat, however strong the team), `ranged`, `arrow_block`, `big` (height of its health bar), and `boat_room` 1. Then name it in some battle's `bosses`.

**Adding a look for an island:** an entry in `data/looks.json` (colors, what grows, big things on land and in the sea, spikes, cracks, drift) and meshes of those
names in `view/models.gd`; `CoreIsland.look` says which one. **Adding a quest:** `quests` in `data/campaign.json`, played through `CoreCampaign.quest_setup`.

**Adding a building or upgrade:** an entry in `data/buildings.json`, listed in the `upgrades` of the one before it, and a
mesh of the same name in `view/models.gd`. The panel, tooltips and rules pick it up. **Adding gear:** `data/gear.json`, plus
one line in `core/sim.gd` where it takes effect.

**Known limits**
- The host's browser tab must stay in front: browsers pause hidden tabs, which pauses the game for everyone.
- If the host leaves, the match ends. The relay supports handing over; the game does not yet.
- A dropped guest can rejoin, and takes over the squads left behind, but loses their supplies.

## The campaign

`core/campaign.gd` (`CoreCampaign`) is one player's campaign: home island, gold, Star Hearts, units, keepsakes. It makes the `setup` a
`CoreSim` starts from and turns a finished battle into rewards. `game/home_screen.gd` and `ui/home_hud.gd` show it, drawing the island
from a `CoreSim` that never starts. `game/party.gd` (`Party`) keeps friends together
across battles: the list, the votes, finding each other, and taking over from a host who left. `game/save.gd` stores it in two files (home, and what is kept forever), each with a `.bak`, and
makes the island code. In a browser it also writes `localStorage`, which is saved at once and trusted first. Raise `save_version` in `data/campaign.json` and teach `from_dict` the old shape before changing a save.

## The map maker

`core/map.gd` (`CoreMap`): painting, undo, what is wrong with a map (`problems`), making it playable (`fix`), and `setup()` for `CoreSim`. Nothing read from a
code, a friend or the server is trusted (`from_dict`). `game/editor_screen.gd` and `ui/editor_hud.gd` show it; `CameraRig.paint` gives one finger to the brush.
`game/map_shelf.gd` (`MapShelf`) keeps my maps in the browser and trades shared ones with `/maps` on the home server. `pool()` is what trips and quick
games may land on. Numbers are in `data/maps.json`.

## Problem reports

`tools/shell.html` watches the page: graphics lost, script errors, freezes over 2.5 seconds, sudden brightness (with a
small picture), and pages that hung. `tools/play.mjs` saves each as a file in `problems/` (not in git). Read those first
when someone says the game froze. The public site gets no reports. **Probably solved in 0.7.1** (one extra island and sun behind the menu for every wrong code, found by n9wxu): on 2026-12-23 Dan saw the screen go very
bright and hang now and then. Long bot games did not reproduce it, native or in Chrome with software graphics.
