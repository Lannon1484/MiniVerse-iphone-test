# Phase 28 - Neon Snake: 50 levels

## What changed
- Neon Snake now has 50 data-driven levels (`data/levels/snake.json`).
- **Goal:** eat N stars to clear a level (3 at level 1, 34 at level 50). Before, the shared goal was 3 *points* at level 1 (one star), so every level was cleared almost instantly.
- **After the goal** the run keeps going. Eat about 25% more stars (5 at level 1, 42 at level 50) to end the run with a perfect result.
- **Stars:** 2 stars = clear the goal, 3 stars = the perfect number. Scores still use the game's own formula (10 + min(stars eaten, 20) per star).
- **Speed:** each level has its own start speed, its own top speed and its own speed-up per star. Level 1 starts at 0.32 s per move, level 50 ends at 0.127 s.
- **Stones:** none in levels 1-10, then fixed stones (1 at level 12, 18 at level 50). Stones never sit in the start area, the arena always stays connected, and no stone layout leaves a dead-end cell. Stars never spawn on stones.
- The HUD shows `STARS n / goal`. Stones are drawn as grey rocks.

## Files
- `tools/snake_sim.py`, `tools/gen_snake_levels.py` (rebuild with `python3 tools/gen_snake_levels.py`, about 10 minutes; add `--fast` for a 2-minute rough pass)
- `scripts/neon_snake.gd`, `scripts/level_data.gd` (`_validate_snake`, `snake_points`)
- `tests/snake_levels_test.gd`, `RUN_TESTS.bat`, playground entry
- `level_data_test.gd` and `level_progression_test.gd` now use Connect Dots as their "not converted yet" example.

## Behaviour changes to existing levels
- Every level now has a real goal (previously trivial) and a different speed curve (tutorial levels are about as slow as before, later levels are much faster than the old floor of 0.115 s only at the very end).
- Stones and the 3-star perfect-run rule are new. A saved score from the old rules is not comparable with new scores.

## Simulated difficulty (from my player model, NOT real players)
| level | goal | avg player clears | avg 3 stars | good player clears | good 3 stars |
|---|---|---|---|---|---|
| 10 | 9 | 100% | 100% | 100% | 100% |
| 20 | 15 | 99% | 99% | 99% | 99% |
| 30 | 21 | 96% | 87% | 99% | 97% |
| 40 | 28 | 47% | 26% | 92% | 77% |
| 50 | 34 | 3% | 0% | 73% | 50% |

## Honest limits
- Nothing here was run in Godot. The level data was mirror-checked in Python and the simulation ran in Python.
- The player model is an assumption (reaction time 0.30 s average, 0.20 s good, a reflex turn that saves a crash if it fits in 1.5 cells of travel, occasional mis-swipes, growing carelessness about trapping itself). It was tuned by me until the curve looked smooth; it was not measured on people.
- Real players on a phone may find the late levels much harder or easier than the table says. The speed values at levels 40-50 are the first thing to adjust after you play them.
- Levels 1-30 are probably too easy for an average player (model says 96-100%). That is deliberate for the early tiers but tell me if levels 20-30 feel dull.
- The simulated player does not model swipe errors from the touch controls beyond a 1.2% mis-swipe per turn.

## Smooth movement (added after first playtest feedback)
- The snake logic still moves one cell per tick, but the board now draws every segment sliding from its old cell to its new one over the whole tick, with a connecting body between segments. An eaten star shrinks away as the head arrives.
- Side effect: what you see is up to one tick behind the game logic (about 0.13-0.32 s). Turns and crashes still happen on the same tick as before.
- Not run in Godot. Please check that it looks smooth at levels 1 and 50 and that the body does not look beaded when turning.
