# Phase 53 - batch E of the new games (games 34-37 of 50)

Block Fit, Orbit Shot, Cannon Cove and Meadow Golf: two puzzle games and two aiming score games, each with 50 data-driven levels, a tutorial (in `data/tutorials.json`), art, the shared HUD / pause / results, and Library, category and mission entries. The Library now lists 37 games and counts 13 still to come.

| # | Game | What you do | Clear | HUD |
|---|------|-------------|-------|-----|
| 34 | **Block Fit** | tap a piece in the tray, then the board, to drop it; tap a placed piece to lift it back. Pieces are never turned; dark squares are blocked | fill every square. Par = one move per piece | MOVES |
| 35 | **Orbit Shot** | a ship circles a planet; tap to fire a bolt straight out from where it is. Targets circle on their own rings, so you lead them. Gold targets are worth 25 | reach the goal score before the shots or the time run out | SCORE, GOAL, SHOTS |
| 36 | **Cannon Cove** | drag from the shore cannon to aim (dotted arc), let go to fire. Ships sail across the bay on three lanes; lead them. Gold ships are worth 25 | reach the goal score before the shots or the time run out | SCORE, GOAL, SHOTS |
| 37 | **Meadow Golf** | drag back from anywhere and let go to putt (the ball goes the other way, a longer drag is harder). Walls bounce, sand slows | sink the ball. Stars by strokes against par (1 to 3) | MOVES (strokes) |

Growth over the 50 levels: Block Fit 3x3 with 3 pieces up to 6x6 with 10 pieces and 4 blocked squares; Orbit Shot 4 to 14 targets, 2 to 4 rings, faster ship, smaller targets, fewer spare shots; Cannon Cove 5 to 16 ships, 2 then 3 lanes, faster and smaller ships; Meadow Golf par 1 on an open course up to par 3 with 9 walls and 2 sand patches.

## How every level is proven
- **Block Fit:** the board is cut into pieces by the generator, so the stored placement always fills it exactly. `LevelData.validate()` replays every placement. Par is one move per piece; it is a design par, not a search result.
- **Meadow Golf:** the physics is a fixed-step simulation in plain floats (`meadow_golf_rules.gd`) with a line-for-line Python port in `tools/gen_levels_batch_e.py`. Each level was built from real shots, re-run with small random wobbles in angle and power (it must still sink), and for par 2 and 3 a coarse scan confirmed that no single shot sinks it. `validate()` replays the stored shots inside Godot. A scan at 3 degrees / 7 power steps cannot rule out a very narrow one-stroke shot, so "par" means "the designed route".
- **Orbit Shot and Cannon Cove:** a scripted bot (in the generator and again in the Godot test) fires only when its shot is predicted to hit. Each level's goal is a fraction of what the bot scores (goal 40% to 70%, three stars 75% to 92%), so the stars are reachable by construction. A person is not a bot: the goal fractions rise with the level, but how hard they feel is not tested.

## New in the tree
`scripts/games/{block_fit,orbit_shot,cannon_cove,meadow_golf}.gd` + `*_rules.gd`; `data/levels/{blocks,orbit,cove,golf}.json` from `tools/gen_levels_batch_e.py`; `tools/check_batch_e.py` (a Python port of the four level validators); 12 PNGs in `assets/lobby/`; registry, level list, Library, HUD, playground, smoke / probe maps and `RUN_TESTS.bat` entries; four tutorials; tests `blocks_game`, `orbit_game`, `cove_game`, `golf_game` (sandbox `phase_53_*`); `newgames_main` now covers all twenty new games.

## Honest status
Not run in Godot. Static checks, the Python ports of the validators, and the generator's own simulations only. The GDScript is untested until you run `RUN_TESTS.bat`.
- The golf and bot tests assume Godot and Python agree to the last decimals in `sin`, `cos` and `sqrt`. Every golf level survives small wobbles, so a one-bit difference should not matter, but if a golf level fails its replay, send me the log line.
- Layout and feel on a phone are unchecked: the golf drag, the cannon drag and the piece tray are the parts most likely to need tuning.
