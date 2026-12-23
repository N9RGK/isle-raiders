# Isle Raiders: start here (any AI, any person)

A small co-op island defense game in Godot 4.7, GDScript. No one reads the code by hand: AIs write and review it,
so the rules below matter more than usual. Read this file, then the one doc your task needs.

| Task | Read |
|---|---|
| What the game is and why | `docs/DESIGN.md` |
| The campaign: home islands, horns, expeditions | `docs/CAMPAIGN.md` |
| Where code goes, how data flows | `docs/ARCHITECTURE.md` |
| Network messages | `docs/PROTOCOL.md` |
| Moving to Unity or another engine | `docs/PORTING.md` |
| What to do next | `docs/ROADMAP.md` |

## Rules

1. **`core/` is the game; everything else only shows it.** `core/` never uses nodes, vectors, scenes, files, time or
   engine randomness. A test enforces this.
2. **Numbers live in `data/*.json`,** not in code: costs, health, waves, squad caps.
3. **The host is in charge.** Guests send commands and draw what comes back. `CoreSim.apply` trusts nothing it is sent.
4. **Change a network message or snapshot layout?** Update `docs/PROTOCOL.md` and raise `version` in `data/net.json`.
5. **Everything is text.** No binary scenes or resources. Scenes are built in code.
6. **The browser is the target.** No threads, no C# (Godot 4 cannot export C# to the web), no `JavaScriptBridge.eval`
   (the site forbids eval), no files loaded from other sites. Under 50 MB unpacked.
7. **Kids play this.** No gore; every action works by touch; words are short and plain.
8. **Our own art, names and setting.** Bad North is a guide for feel only. Copy nothing from it.

## Before you finish

```sh
tools/check.sh              # must pass
tools/check.sh balance      # if you touched core/ or data/
tools/check.sh shots        # if you touched view/ or ui/, then LOOK at build/shots/*.png
tools/build_web.sh && node tools/play.mjs     # try it in two browser windows if you touched net/ or game/
ISLE_RELAY=ws://127.0.0.1:8090/v1/ws godot -s tests/online.gd   # with play.mjs running: host and guest, start to finish
```

Test the browser version at the computer's network address, not only `localhost`: browsers turn features off on plain
`http://` network addresses, and that has broken the game before (see `tools/shell.html`).

## Working at the same time as others

- One branch per task, small pull requests, and never two people on the same file set. The folders are the seams:
  `core`+`data`, `view`, `ui`, `net`+`game/session.gd`.
- A second AI reviews each pull request against the rules above, ideally a different model from the author.
- Decisions go in `docs/DESIGN.md` under "Decided", with the date. Do not reopen one without asking the family.
- Leave the next step in `docs/ROADMAP.md`. The next reader has none of your memory.

## Setup

Godot 4.7.1 (standard build, not .NET) as `godot` on the PATH, or set `GODOT=/path/to/it`. For browser builds, also its
export templates (Editor > Manage Export Templates). Node 18 or later for `tools/play.mjs`.

## Publishing

`tools/build_web.sh`, then a GitHub release `v<release>` with `build/isle-raiders-web.zip`, then `tools/site_entry.sh <copy of
julicher-games>` and a pull request there. Raise `release` in `data/net.json` every time, and `version` when messages change.
