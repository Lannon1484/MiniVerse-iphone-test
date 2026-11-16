# Phase 37 - Gem Blocks: 50 levels

All 17 existing games now have 50 levels.

## What changed
- Gem Blocks now has 50 data-driven levels (`data/levels/gems.json`). Each level has a **fixed start board** (a few gems already placed, the same every time). Each level only adds gems to the previous level's board, and no row or column ever starts full.
- **Goal:** score points, 100 at level 1 up to 1500 at level 50. Scoring is unchanged (5 per gem cell placed, +40 for each full row or column cleared). **Stars:** 2 = reach the goal, 3 = reach the higher score (1.5x the goal at level 1, 1.25x at level 50). The round no longer stops at the goal: it ends at the 3-star score or when none of the remaining shapes fits. Before, the round ended the moment you reached the goal and every win was 3 stars.
- **Harder as levels rise:**
  - start gems: 1 at level 1 up to 24 at level 50,
  - the 1-cell gem is offered less often: in every set at level 1, only about 7% of sets at level 50 (the original game always offered one),
  - the other shapes lean big (3-in-a-line, 2x2 square, T): 51% big at level 1, 79% at level 50.
- If a crowded level would start with a set that has no legal move, the game re-rolls the set (up to 20 times) so you never begin stuck.
- The HUD shows `SCORE n / goal` and the 3-star score. When you pass the goal it says so and invites you to go on for 3 stars.
- The generator fixes the goal curve and the style of difficulty, then tunes how many start gems / how rare the single gem is until the model's average player clears about as often as planned.

## Bug fixed on the way
- Gem Blocks' `finished` signal had only 2 arguments while the main screen's handler needs 3 (id, score, extra). It now sends `extra` (`goal`, `completed`, `three`). With this, every converted game uses the 3-argument signal.

## Files
- `tools/gem_sim.c` (fast simulator; compiled automatically by `tools/gem_sim.py` when you run the generator; needs gcc), `tools/gen_gem_levels.py` (rebuild with `python3 tools/gen_gem_levels.py`, about 15 seconds)
- `scripts/gem_blocks.gd` (data loading, `_pick_shape`, round continues after the goal), `scripts/level_data.gd` (`_validate_gems`)
- `tests/gems_levels_test.gd`, `RUN_TESTS.bat`, playground entry
- No game is left unconverted, so `level_data_test.gd` and `level_progression_test.gd` now use a made-up game id (`no_such_game`) to check that a game WITHOUT level data keeps the old 20-level cap and has no data.

## Behaviour changes to existing levels
- Start board, shape mix, goals and stars come from data and the round continues after the goal, so old and new results are not comparable.
- Without level data the game plays the old rules (empty board, the single gem in every set, goal 100-300 then +10% of 300 per level, ends at the goal).

## Simulated difficulty (my player model, NOT real players)
Average player: places one shape at a time, sometimes picks the shape at random, uses a noisy board-shape rating, and places randomly 12% of the time. Good player: plans all three shapes of a set at once (order and places) with the same rating, without noise.
| level | goal / 3 stars | start gems | single in set | average clears | average 3 stars | good clears | good 3 stars |
|---|---|---|---|---|---|---|---|
| 1 | 100 / 150 | 1 | 97% | 100% | 100% | 100% | 100% |
| 10 | 405 / 590 | 5 | 79% | 98% | 94% | 100% | 100% |
| 20 | 695 / 975 | 10 | 60% | 92% | 86% | 100% | 100% |
| 30 | 975 / 1320 | 15 | 41% | 78% | 67% | 100% | 100% |
| 40 | 1240 / 1615 | 20 | 23% | 42% | 34% | 100% | 100% |
| 50 | 1500 / 1875 | 24 | 7% | 21% | 15% | 93% | 93% |

## Honest limits
- Nothing here was run in Godot. Rules and data were checked in Python and in the C simulator only.
- The "good" player plans a whole set perfectly, which is stronger than almost any human, so it clears nearly everything. The numbers that matter are the average player's, and that player is an assumption.
- Block puzzles depend a lot on which shapes you are dealt, so real results will vary much more than the table.
- At low levels the 1-cell gem is almost always there, so those levels can be cleared slowly but safely. A level 1 goal of 100 takes about 7 shapes.
- The start gems are scattered at random (fixed order), not designed by hand; some levels may start with awkward holes.
- The 3-star scores (1.5x down to 1.25x the goal) are fixed ratios, not tuned.
