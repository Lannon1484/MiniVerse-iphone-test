# Phase 55 - batch G of the new games (games 42-45 of 50)

Treasure Maze, Herd Home, Lane Defender and Bumper Bounce: two logic puzzles and two arcade score games, each with 50 data-driven levels, a tutorial (in `data/tutorials.json`), art, the shared HUD / pause / results, and Library, category and mission entries. The Library now lists 45 games and counts 5 still to come.

| # | Game | What you do | Clear | HUD |
|---|------|-------------|-------|-----|
| 42 | **Treasure Maze** | tap beside the explorer to take a step; walls block you. UNDO takes a step back, RESTART MAZE starts over | pick up every treasure, then reach the flag. Stars by steps against par (1 to 3) | MOVES (steps) |
| 43 | **Herd Home** | tap beside the shepherd to step; walking into a sheep pushes it one square (never pulled, not into walls or other sheep). UNDO and RESTART FIELD | every sheep on a pen. Stars by steps against par (1 to 3) | MOVES (steps) |
| 44 | **Lane Defender** | tap a round slot in a lane to build a turret (costs energy, which refills). Turrets shoot along their lane; a raider that touches a turret destroys it | reach the goal score before raiders get through and use up the base's lives | SCORE, GOAL, LIVES |
| 45 | **Bumper Bounce** | drag back from anywhere and let go to launch a ball into round bumpers; every bump scores | reach the goal score with the balls you have | SCORE, GOAL, BALLS |

Growth over the 50 levels: Treasure Maze 5x5 to 9x9 mazes (loops appear later), 1 to 5 treasures, par roughly 13 to 58; Herd Home 5x5 to 7x7, 1 to 4 sheep, up to 8 wall blocks; Lane Defender 3 to 5 lanes, 10 to 50 raiders, speed 20 to 40, 5 to 3 lives, tougher raiders from levels 6, 18 and 30; Bumper Bounce 5 to 12 bumpers (smaller later), 5 to 3 balls.

## How every level is proven
- **Treasure Maze and Herd Home:** the generator finds the shortest route (a search over position and treasures taken, or over shepherd and sheep) and stores it as `solution` (`U D L R`). The maze is a spanning tree with some extra walls removed; Herd Home levels are made by pulling sheep backwards from solved positions, so each is solvable, and then solved with a breadth-first search for the exact par. `LevelData.validate()` replays every stored route inside Godot and requires it to finish in exactly par steps (the Godot rules also check that every wall is the same from both sides).
- **Lane Defender and Bumper Bounce:** fixed-step simulations in plain floats (`lane_defender_rules.gd`, `bumper_bounce_rules.gd`), with line-for-line Python ports in `tools/gen_levels_batch_g.py`. Lane Defender: a bot builds in the lane whose nearest raider is closest to the base; each goal is 40% to 70% of what the bot scores and three stars are 75% to 92%. Bumper Bounce: the generator tries 305 launches (61 angles x 5 powers) and stores the best ones as `plan` (velocities, no trigonometry inside a flight); the goal comes from the *average* launch, not the best, so a reasonable aim should get there. Godot replays each plan and it must score the stored `best`.

## New in the tree
`scripts/games/{treasure_maze,herd_home,lane_defender,bumper_bounce}.gd` + `*_rules.gd`; `data/levels/{maze,herd,lane,bumper}.json` from `tools/gen_levels_batch_g.py`; `tools/check_batch_g.py` (checks all 200 levels with the Python ports); 12 PNGs in `assets/lobby/`; registry, level list, Library, HUD (BALLS for Bumper Bounce), playground, smoke / probe maps and `RUN_TESTS.bat` entries; four tutorials; tests `maze_game`, `herd_game`, `lane_game`, `bumper_game` (sandbox `phase_55_*`); `newgames_main` now covers all twenty-eight new games.

## Honest status
Not run in Godot. Static checks, the Python ports of the rules, and the generator's own simulations only. Phase 54 (batch F) has not been run either, as far as I know. The GDScript is untested until you run `RUN_TESTS.bat`.
- The Lane Defender bot clears every level, so on later levels the real limit is how fast you can place turrets; goals are only 40% to 70% of the bot score, but I have not played them. Raiders are stopped only by turrets, so very early levels may feel slow.
- Bumper Bounce is chaotic by nature: two launches a hair apart can end differently. The plan replay is exact in Godot only if its floats match Python's (same operation order, `sqrt` only), so if a plan test is off by a few points, send me the log line.
- Herd Home levels are small (the search limit keeps par at about 25 steps at the top), so late levels are tight rather than long.
- Feel on a phone is unchecked: tapping beside the explorer or shepherd, tapping slots in Lane Defender, and the bumper launch drag.
