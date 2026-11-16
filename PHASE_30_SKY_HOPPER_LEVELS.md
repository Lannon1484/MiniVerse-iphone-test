# Phase 30 - Sky Hopper: 50 levels

## What changed
- Sky Hopper now has 50 data-driven levels (`data/levels/hopper.json`).
- **Goal:** reach a score (from 110 at level 1 to 1070 at level 50). Score = height / 6 + stars collected (25 points each). Before, the shared goal was 3 points, so any run passed, and one star (75 points) could be wiped out by height later in the same run.
- **Stars:** 2 stars = reach the goal, 3 stars = reach the higher "summit" score (about 35% more). The run ends by itself at the summit score. Falling never leaves the game (as before): press FINISH RUN to claim the score.
- **Harder platforms as levels rise:**
  - platforms get narrower (98 px at level 1, about 55 px at level 50),
  - gaps grow (82 to about 102 px, the jump reaches about 119) and gaps get uneven,
  - the next platform can be further to the side (60 to 112 px),
  - **moving platforms** (blue) from level 11, up to 28% of platforms and faster,
  - **crumbling platforms** (orange) from level 21, up to 22%: they break 0.18 s after you bounce on them (never two in a row).
- The HUD shows `SCORE n / goal`.

## Files
- `tools/hopper_sim.py`, `tools/gen_hopper_levels.py` (rebuild with `python3 tools/gen_hopper_levels.py`, a few minutes; `--fast` for a rough pass)
- `scripts/sky_hopper.gd`, `scripts/level_data.gd` (`_validate_hopper`, `hopper_reach`)
- `tests/hopper_levels_test.gd`, `RUN_TESTS.bat`, playground entry
- `level_data_test.gd` and `level_progression_test.gd` now use Rhythm Rush as their "not converted yet" example.

## Behaviour changes to existing levels
- Every level has a real goal. Score is now height + stars with no max() trick, so old and new scores are not comparable.
- Platform generation is shared by all levels and the fallback; without level data it still uses the original spacing and star rules (stars a little more random than before).

## Simulated difficulty (my player model, NOT real players)
| level | goal | average player clears | avg 3 stars | good player clears | good 3 stars |
|---|---|---|---|---|---|
| 5 | 175 | 98% | 98% | 100% | 100% |
| 15 | 345 | 92% | 88% | 100% | 100% |
| 25 | 535 | 70% | 63% | 100% | 100% |
| 35 | 740 | 29% | 20% | 100% | 100% |
| 45 | 955 | 5% | 1% | 88% | 86% |
| 50 | 1070 | 0% | 0% | 72% | 64% |

## Honest limits
- Nothing here was run in Godot. Data was checked in Python (including the jump-reach rule the validator also applies); the physics simulation is a Python copy of the game's numbers at 30 steps per second.
- The player model is an assumption: aiming error 18 px and 0.22 s delay seeing moving platforms for "average", 9 px and 0.10 s for "good". It steers smoothly, never misjudges jump height and does not chase stars. Real players on touch controls may be much better or worse.
- Levels 40-50 are probably far too hard for an average player (model says 0-18%) while a good one clears them; tell me where it stops being fun.
- Moving platforms: the reach rule assumes the worst case of both platforms at opposite ends of their swing and uses the wrap-around of the arena; the game itself was not run.
