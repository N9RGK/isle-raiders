# Moving to Unity (or anything else)

What moves as is: `data/*.json`, `docs/PROTOCOL.md`, `docs/DESIGN.md`, the relay, the golden files.
What gets translated: `core/` (about 1,000 lines, plain classes, arrays and dictionaries, no engine calls).
What gets rewritten: `view/`, `ui/`, `audio/`, `game/`, `net/meetpoint.gd`.

1. Translate `core/` to C# file by file, in this order: rng, island, nav, unit, squad, building, sim, codec.
2. Make each reproduce its golden file in `tests/golden/`: `rng.json` (three seeds), `islands.json` (three islands, whole
   numbers only, so they match exactly), `codec.json` (one packed snapshot).
3. Translate `tests/run.gd` and `tests/balance.gd`. Win rates should be close, not identical: fights use floating point.
4. A Unity host and a Godot guest can then play together, which is the best test of all.

Watch for: GDScript's `%` keeps the sign, like C#; `roundi` rounds halves away from zero, C#'s `Math.Round` does not by
default; Godot whole numbers are 64-bit, so mask to 32 bits where `rng.gd` does.

The site needs a browser build without threads and under 50 MB. Unity can do that too, but check the size early.
