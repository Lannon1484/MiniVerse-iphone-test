# Phase 32 - Neon Dodge: 50 levels

## What changed
- Neon Dodge now has 50 data-driven levels (`data/levels/dodge.json`).
- **Goal:** survive a number of seconds (10 s at level 1, 34 s from level 40 on). Score is still whole seconds survived. **Stars:** 2 = reach the goal, 3 = survive the whole round (the round gets longer: 20 s at level 1, 50 s at level 50). The run keeps going after the goal; a hit before the end still counts as cleared if you passed the goal.
- **Harder as levels rise:**
  - hazards fall faster (160 px/s to 345 px/s at the start, and speed up faster every second) and appear more often (0.95 s apart to 0.42 s, minimum gap 0.80 s to 0.15 s),
  - **aimed hazards** from level 6: some drop close to where your orb is (up to 55% of them),
  - **drifting hazards** from level 12: some slide sideways while falling (up to 45%),
  - **hazard walls** from level 21: a full row of 7 hazards with a gap of 3 slots (levels 21-30) or 2 slots (31-50) to slip through, every 6.5 s down to every 3 s; from level 41 a growing share of walls (10% to 70%) has only a 1-slot gap.
  - No single hazard appears for 0.8 s before and after a wall, so there is always time to reach the gap.
- The HUD shows `SURVIVED n s | GOAL g | ROUND r`.
- Tutorial text now says "reach the goal time; surviving the whole round earns 3 stars".

## Files
- `tools/dodge_sim.py`, `tools/gen_dodge_levels.py` (rebuild with `python3 tools/gen_dodge_levels.py`, about 30 s)
- `scripts/neon_dodge.gd` (`_load_level`, `_spawn_wave`), `scripts/level_data.gd` (`_validate_dodge`), small text change in `scripts/main.gd`
- `tests/dodge_levels_test.gd`, `RUN_TESTS.bat`, playground entry
- `level_data_test.gd` and `level_progression_test.gd` now use Tile Slide as their "not converted yet" example.

## Behaviour changes to existing levels
- Old goals were 12-30 s (level 1-5 hand-set, then +10% per level to a cap of 30 s) and 3 stars meant surviving 35 s. Now goals and round length are per level, so old and new results are not comparable.
- Without level data the game still plays exactly as before (35 s round, original spawn rule).

## Simulated difficulty (my player model, NOT real players)
Average player: sees a hazard 0.35 s after it appears, finger 2.2 arena widths/s, 0.022 position error, keeps a 0.05 margin, 8% of planning steps skipped. Good player: 0.15 s, 4.5 w/s, 0.007, 0.02, 1%. Both plan a path to the safest nearby spot.
| level | goal / round | average clears | average 3 stars | good clears | good 3 stars |
|---|---|---|---|---|---|
| 1 | 10 / 20 | 98% | 97% | 100% | 100% |
| 10 | 14 / 26 | 97% | 95% | 100% | 100% |
| 20 | 20 / 32 | 93% | 89% | 100% | 100% |
| 30 | 27 / 38 | 89% | 80% | 99% | 99% |
| 40 | 34 / 44 | 59% | 36% | 99% | 99% |
| 45 | 34 / 47 | 15% | 4% | 99% | 98% |
| 50 | 34 / 50 | 4% | 0% | 89% | 69% |

## Honest limits
- Nothing here was run in Godot. Data and rules were checked in Python only.
- The player model is an assumption and my "good" player is probably far better than a good human (it plans perfectly). Real players will fail far more at levels 25-50 than the model, and the average player collapses from about level 41 when 1-slot walls appear.
- Levels 25-35 may be too easy for the average model (goal is limited to 50-90% of the round); levels 40-50 share one goal (34 s) and get harder only through the hazards.
- The orb still jumps straight to your finger (no speed limit), as before.
