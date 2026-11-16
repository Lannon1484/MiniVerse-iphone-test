# Phase 33 - Tile Slide: 50 levels

## What changed
- Tile Slide now has 50 fixed puzzles (`data/levels/slide.json`). Before, every play was a random 3x3 shuffle (20-44 random moves).
- **Boards grow:** levels 1-20 are 3x3, 21-30 are 3x4 (3 columns, 4 rows), 31-50 are 4x4.
- **Every puzzle has a known best solution ("par")**, found with an optimal solver (IDA*, `tools/slide_solver.c`): 2 moves at level 1, 26 at level 20, 18 to 32 on the 3x4 boards, 19 to 52 on the 4x4 boards. The solution is stored and replayed by the test.
- **Stars:** 3 stars = at most `ceil(1.5 x par) + 2` moves, 2 stars = at most `ceil(2.5 x par) + 4`, otherwise 1 star (still solved). The status line shows `MOVES n | BEST p | 3 STARS: t OR FEWER`.
- **Score:** 500 for a perfect solution, minus 8 per move above par (minimum 25). Before: 500 minus 8 per move.
- The button now says RESTART PUZZLE (same puzzle again) instead of NEW PUZZLE.

## Files
- `tools/slide_solver.c`, `tools/gen_slide_levels.py` (needs gcc; rebuild with `python3 tools/gen_slide_levels.py`, about 3 minutes)
- `scripts/tile_slide.gd` (`_load_level`, `_build_grid`, variable board size), `scripts/level_data.gd` (`_validate_slide`)
- `tests/slide_levels_test.gd`, `RUN_TESTS.bat`, playground entry
- `level_data_test.gd` and `level_progression_test.gd` now use Fruit Catch as their "not converted yet" example.

## Behaviour changes to existing levels
- Puzzles are now fixed per level, so restarting gives the same puzzle. Scores are measured against par, so old and new scores are not comparable.
- Without level data the game still plays the old random 3x3 shuffle.

## Honest limits
- Nothing here was run in Godot. Board data and stored solutions were checked in Python (every solution replayed and verified), and the validator replays them again in the game.
- The star thresholds (1.5x and 2.5x par) are a guess about how people play, not measured. People are usually far from optimal on sliding puzzles, so 3 stars on the big boards will be very hard; tell me if it feels too strict.
- Levels 45-50 (par 43-52 on 4x4) may be too hard for casual players; I could not test that.
- 4x4 tiles use a slightly smaller button (80x88) than 3x3; check touch comfort on a real phone.
