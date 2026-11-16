# Phase 56 - Claw Grab (game 46 of 50)

| # | Game | What you do | Clear | HUD |
|---|------|-------------|-------|-----|
| 46 | **Claw Grab** | the claw slides back and forth along the rail. Tap anywhere (or press DROP!) to drop it where it is; it grabs the nearest prize under it. From the mid levels the prizes slide too | win prizes worth the goal before your drops run out (6 to 9 drops) | SCORE, GOAL, DROPS |

The Library now lists 46 games and counts 4 still to come. 50 data-driven levels, a tutorial, art, shared HUD / pause / results, Library, category (REFLEX) and mission entries.

Growth over the 50 levels: 8 to 13 prizes (values 10 to 50), claw speed 70 to 150, grab half-width 26 to 16, up to 90% of prizes sliding at speeds up to 90.

## How every level is proven
`claw_grab_rules.gd` is a fixed-step simulation in plain floats with closed-form positions (a bouncing triangle wave, `fmod` only), and `tools/gen_levels_batch_h.py` has a line-for-line Python port. For each level the generator picks, drop by drop, the delay (in 1/120 s steps) that grabs the most valuable prize, and stores those delays as `plan`. `LevelData.validate()` replays the plan inside Godot and it must score the stored `best`. Goals are 40% to 70% of `best` and three stars 75% to 92%, so they are reachable by a perfectly timed player. `tools/check_batch_h.py` re-checks all 50 levels with the Python port.

## New in the tree
`scripts/games/claw_grab.gd` + `claw_grab_rules.gd`; `data/levels/claw.json`; `tools/gen_levels_batch_h.py`, `tools/check_batch_h.py`; 3 PNGs in `assets/lobby/`; registry, level list, Library, HUD (DROPS), playground, smoke / probe and `RUN_TESTS.bat` entries; a tutorial; test `claw_game` (sandbox `phase_56_claw`); `newgames_main` now covers 29 new games.

## Honest status
Not run in Godot. Static checks and the Python port only. The plan replay assumes Godot's running sum of 1/120 and `fmod` match Python's exactly (they should: same operations in the same order); a mismatch would show as a plan score off from `best`. Difficulty on later levels rests on how precisely a person can time a tap against a fast claw and sliding prizes; I haven't played it. Phone feel is unchecked.
