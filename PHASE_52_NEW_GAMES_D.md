# Phase 52 - batch D of the new games (games 30-33 of 50)

Crystal Swap, Mirror Maze, Rune Squares and Number Trail: four puzzle games, each with 50 data-driven levels, a tutorial, art, the shared HUD / pause / results, and Library, category (PUZZLE) and mission entries. All four are cleared by solving (`extra.completed`); stars come from moves versus par. The Library now lists 33 games (17 still to come).

| # | Game | What you do | Par | HUD |
|---|------|-------------|-----|-----|
| 30 | **Crystal Swap** | tap a crystal, then a neighbour, to swap them; sort the colours row by row (the target order is shown above the board) | **exact** fewest swaps (breadth-first search in `tools/gen_levels_batch_d.py`) | MOVES |
| 31 | **Mirror Maze** | tap mirrors to turn them ("/" or "\\") so the beam passes through every gem | **exact** fewest mirror turns - the level validator itself checks every smaller set of turns, so par is proven in Godot too | MOVES |
| 32 | **Rune Squares** | fill each blank so every rune 1..n appears once per row and column; ERASE, HINT (fills one cell, costs the third star), RESET | blanks to fill; every puzzle has **exactly one** solution (checked by the validator's solver) | MOVES |
| 33 | **Number Trail** | drag or tap from 1 through neighbouring cells, cover every cell, reach the numbers in order and end on the last; tap the previous cell to step back | cells - 1 (steps back count as steps) | MOVES |

Boards: Crystal Swap 3x3 -> 4x3 -> 4x4 with 3 then 4 colours; Mirror Maze 5x5 -> 8x8, 3 -> 12 mirrors, 1 -> 3 gems; Rune Squares 4x4 -> 5x5 -> 6x6 with more blanks; Number Trail 4x4 -> 8x8 with 3 -> 9 numbers (the stored path is a random Hamiltonian path made with the "backbite" move; the game accepts any legal path, not just the stored one).

## New in the tree
`scripts/games/{crystal_swap,mirror_maze,rune_squares,number_trail}.gd` + `*_rules.gd`; `data/levels/{swap,mirror,runes,trail}.json` from `tools/gen_levels_batch_d.py`; 12 PNGs in `assets/lobby/`; registry (kind puzzle), `CONVERTED_GAMES`, `main.gd`, `hud_rules.gd`, smoke/gameplay maps, `RUN_TESTS.bat` (tests `swap_game`, `mirror_game`, `runes_game`, `trail_game`, sandbox `phase_52_*`, smoke lines); `newgame_test.gd` has four new sections; `newgames_main_test.gd` covers all sixteen new games (33 listed, 17 to come, PUZZLE category).
**Fix from earlier batches:** `scripts/level_playground.gd` had a `GAME_NAMES` list that was never extended for batches B and C (the dropdown would have run past the end of it); it now holds names for all 33 games.

## Honest status
Not run in Godot. Static checks only, plus the generator's own exact solvers (Crystal Swap par by BFS, Mirror Maze par by subset search, Rune Squares uniqueness, Number Trail stored paths). The GDScript validator re-checks everything except Crystal Swap's minimality (a full BFS is too heavy for Godot; it checks that the stored solution is legal and sorts the board). Not play-tested: difficulty curves (especially Crystal Swap 4x4 and Mirror Maze's 8x8), drag feel on Number Trail (a very fast drag could skip a cell; you simply drag again), and the layout of the rune buttons on a phone.
