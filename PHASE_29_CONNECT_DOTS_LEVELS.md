# Phase 29 - Connect Dots: 50 levels

## What changed
- Connect Dots now has 50 data-driven levels (`data/levels/dots.json`). Each level is a fixed puzzle with a stored full solution.
- **Bigger boards:** 5x5 (levels 1-10), 6x6 (11-20), 7x7 (21-40), 8x8 (41-50). Pairs go from 3 (levels 1-2) to 8 (levels 33-40 and 46-50). Pair colours grew from 4 to 8.
- **Clearing a level** is unchanged: join every pair (paths cannot cross).
- **Stars are new:** 2 stars = every pair joined, 3 stars = every pair joined AND every cell covered ("filled"). Before, a finished puzzle was always 3 stars. The HUD shows `FILLED n / total`.
- Before, all 50 puzzles were the same kind of easy zig-zag cut into four paths. Now each puzzle is a real full-cover puzzle: a path through the whole board is cut into pieces and the piece ends are the dots.
- The board and dot sizes scale with the board size.

## Files
- `tools/dots_solver.py` (puzzle maker, solution counter, independent solution check), `tools/gen_dots_levels.py` (about 10 minutes on 2 cores; run it in the background)
- `scripts/connect_dots.gd` (variable board size, `_load_puzzle`, filled count, `full` in the result), `scripts/level_data.gd` (`_validate_dots`, the `three_full` star rule)
- `tests/dots_levels_test.gd`, `RUN_TESTS.bat`, playground entry
- `level_data_test.gd` and `level_progression_test.gd` now use Sky Hopper as their "not converted yet" example.

## Behaviour changes to existing levels
- The old generated puzzles are gone; every level is a different puzzle. Saved progress is kept.
- Stars are now 2 or 3 depending on filling the board. A level cleared before keeps the stars it had.
- Score is still `900 - 30 x drags` (min 100).

## Difficulty - what I can and cannot say
- Difficulty comes from board size and number of pairs. Inside each block of levels (same board and pairs) puzzles are ordered by the solver's search size, a rough proxy only. The proxy is NOT comparable across blocks (a new, bigger board can have a smaller search than the end of the previous block).
- There is NO human player model for this game.
- Solutions: 5x5-6x6 puzzles (from level 6) have exactly one full solution, which my solver verified. 7x7 puzzles have 1-3 full solutions (levels 21-40). Most 8x8 puzzles (levels 41-49) have 6 or more full solutions: my search could not make them unique, so the 3-star fill is easier there than it looks, and level 50 is unique. Tutorial levels 1-5 also have several solutions on purpose.
- Colours: 8 pair colours (pink, cyan, gold, violet, green, orange, blue, silver). Blue/cyan and pink/orange may be hard to tell apart. There are no colour-blind marks yet.

## Not tested
- Nothing was run in Godot. The puzzle data and every stored solution were checked in Python; drawing with a finger or mouse on 7x7 / 8x8 boards (cell size, dot size) is untested.
