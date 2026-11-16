# Phase 27 - Color Sort: 50 levels

## What changed
- Color Sort now has 50 data-driven levels (`data/levels/sort.json`). Every level is a fixed, solver-checked layout.
- Levels 1-4 keep the shipped layouts. Levels 5-50 are new puzzles; before, every level from 5 on was the same puzzle with the colours shuffled.
- Difficulty rises by number of colours (4 at L1-9, 5 at L10-15, 6 at L16-22, 7 at L23-31, 8 at L32-50), by empty tubes (2, then 1 at L41-50) and by par (the best solution found, 7 to 25 pours).
- Stars are move-based: 3 stars = par + about 20% (at least +1), 2 stars = 1.6 x par. Before, a finished puzzle was always 3 stars.
- Level 50 is the Master puzzle: 8 colours, 1 empty tube.
- The tube grid is built per puzzle (up to 10 tubes, 5 per row). Colour palette grew from 4 to 8.

## Files
- `tools/sort_solver.py`, `tools/gen_sort_levels.py` (rebuild with `python3 tools/gen_sort_levels.py`)
- `scripts/sort_rules.gd` (pour rules, replay), `scripts/color_sort.gd`, `scripts/level_data.gd` (`_validate_sort`)
- `tests/sort_levels_test.gd`, `RUN_TESTS.bat`, playground entry

## Behaviour changes to existing levels
- Level 5 and up are different puzzles from the shipped ones; saved progress is kept, but those levels play differently.
- Stars at every level are now based on moves instead of always 3.
- Colour order and tube order are still shuffled at level 5+ (the puzzle itself is the same each time).

## Honest limits
- Nothing here was run in Godot. The layouts and the stored solutions were checked in Python only (all 50 replay to par).
- Par is the best solution my solver found. It is an upper bound on the true minimum, not proven optimal.
- There was NO human player model for this game (unlike Stack). Difficulty is measured by colours, empty tubes and par only.
- Not tested: whether 8 colours (silver, red, orange, pink) are easy to tell apart, and whether 10 tubes fit comfortably. There are no colour-blind marks yet.
- Par may drop by up to 2 between neighbouring levels while colours and empty tubes keep rising.
