# Phase 34 - Fruit Catch: 50 levels

## What changed
- Fruit Catch now has 50 data-driven levels (`data/levels/fruit.json`).
- **Goal:** score points (175 at level 1, 960 at level 50; fruit is worth 10). **Stars:** 2 = reach the goal, 3 = reach a higher score (315 at level 1, up to 1310). Before, the goal was 50-170 for levels 1-5, then +10% per level, and 3 stars needed 160% of the goal. The round keeps going after the goal; a bomb ends the round and the score so far counts (cleared if it is at least the goal).
- **Harder as levels rise:**
  - the round gets longer (30 s at level 1, 50 s at level 50),
  - objects fall faster (150 px/s to 390 px/s at the start, speeding up faster) and appear more often (0.90 s apart down to 0.38 s, minimum gap 0.70 s down to 0.16 s),
  - more bombs (6-12% of objects at level 1, up to 26-40% at level 50),
  - the basket's catch zone shrinks (0.13 to 0.072 of the arena width) and the drawn basket shrinks with it,
  - **golden fruit** from level 6 (worth 30, up to 15% of fruit),
  - **swaying objects** from level 16 (they swing sideways while falling, up to 70%).
- The HUD shows `SCORE n / goal`. Tutorial text updated.

## Files
- `tools/fruit_sim.py`, `tools/gen_fruit_levels.py` (rebuild with `python3 tools/gen_fruit_levels.py`, about 1 minute)
- `scripts/fruit_catch.gd` (`_load_level`), `scripts/level_data.gd` (`_validate_fruit`), small text change in `scripts/main.gd`
- `tests/fruit_levels_test.gd`, `RUN_TESTS.bat`, playground entry
- `level_data_test.gd` and `level_progression_test.gd` now use Bubble Burst as their "not converted yet" example.

## Behaviour changes to existing levels
- Goals, round length, speed, bombs and basket width are per level now, so old and new results are not comparable.
- Without level data the game plays exactly as before (40 s, original spawn rule, 0.115 catch width).

## Simulated difficulty (my player model, NOT real players)
Average player: sees an object 0.35 s after it appears, finger 2.2 arena widths/s, 0.022 position error, 0.04 safety margin, skips 8% of planning steps. Good player: 0.15 s, 4.5 w/s, 0.007, 0.02, 1%. Both plan a route to the fruit they can still reach in time without passing a bomb; swaying objects are followed at their current position.
| level | goal / 3 stars | average clears | average 3 stars | good clears | good 3 stars |
|---|---|---|---|---|---|
| 1 | 175 / 315 | 100% | 61% | 100% | 56% |
| 10 | 270 / 430 | 98% | 82% | 100% | 86% |
| 20 | 410 / 590 | 97% | 77% | 100% | 83% |
| 30 | 620 / 805 | 83% | 52% | 100% | 87% |
| 40 | 860 / 1170 | 45% | 2% | 95% | 73% |
| 45 | 910 / 1310 | 19% | 2% | 72% | 52% |
| 50 | 960 / 1310 | 6% | 0% | 25% | 10% |

## Honest limits
- Nothing here was run in Godot. Data and rules were checked in Python only.
- The player model is an assumption, and the "good" player is probably better than a good human (it plans perfectly and has no hand-eye lag). Real players will probably struggle much earlier, especially with swaying bombs and the narrower basket.
- The 3-star score stops growing at 1310 from level 44 on (the model's 3-star rate kept falling, so it was capped there); levels 40-50 get harder through the objects, not the targets.
- Bombs that sway are hard to read; if that feels unfair tell me and I will lower sway_chance for bombs.
- The basket still jumps straight to your finger (no speed limit), as before.
