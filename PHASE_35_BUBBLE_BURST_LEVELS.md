# Phase 35 - Bubble Burst: 50 levels

## What changed
- Bubble Burst now has 50 data-driven levels (`data/levels/bubble.json`). Each level has a **fixed start board** (the same every time you play it); only the colour of the bubble you get to shoot is random, as before.
- **Goal:** score points, 260 at level 1 up to 560 at level 50. Scoring is unchanged (15 per popped bubble, +5 for each above 3, +10 for every bubble that falls). **Stars:** 2 = reach the goal, 3 = reach the higher score (1.55x the goal at level 1, 1.25x at level 50). The round no longer stops at the goal: it ends at the 3-star score, when the shots run out, or when the bottom row is reached. Before, the round ended the moment you reached the goal and every win was 3 stars.
- **Harder as levels rise:**
  - colours: 3 (levels 1-8), 4 (9-24), 5 (25-50),
  - start rows: 2 at level 1 up to 5 at level 50,
  - shots: 24 up to 30,
  - **new rows** from level 21: every 9 shots (6 at level 50) a new random row drops in from the ceiling and pushes everything down one row. The status line shows `NEW ROW IN n`.
- For every level the generator tried 60 random start boards and kept the one where the model's good player cleared the goal about as often as planned.

## Bug fixed on the way
- Bubble Burst's `finished` signal had only 2 arguments while the main screen's handler needs 3 (id, score, extra): Godot would refuse to call it, so a finished bubble round may never have been recorded. It now sends an `extra` dictionary (`goal`, `completed`, `shots_left`) like the other games. Rune Runner and Gem Blocks have the same 2-argument signal; I will fix them in their phases.

## Files
- `tools/bubble_sim.py`, `tools/gen_bubble_levels.py` (rebuild with `python3 tools/gen_bubble_levels.py`, about 3 minutes)
- `scripts/bubble_burst.gd` (data loading, `_push_row`), `scripts/level_data.gd` (`_validate_bubble`)
- `tests/bubble_levels_test.gd`, `RUN_TESTS.bat`, playground entry
- `level_data_test.gd` and `level_progression_test.gd` now use Rune Runner as their "not converted yet" example.

## Behaviour changes to existing levels
- Start boards are fixed per level, goals/shots/colours come from data, and the round continues after the goal, so old and new results are not comparable.
- Without level data the game plays the old rules (random 3-row board, goal 90-210, ends at the goal).

## Simulated difficulty (my player model, NOT real players)
Good player: tries every lane and plays the best one (points now, then the lowest stack). Average player: 35% of shots to a random lane, otherwise plays for the biggest group only. Both know the colour they are about to shoot but not the one after.
| level | goal / 3 stars | average clears | average 3 stars | good clears | good 3 stars |
|---|---|---|---|---|---|
| 1 | 260 / 405 | 100% | 90% | 100% | 69% |
| 10 | 325 / 485 | 95% | 67% | 98% | 66% |
| 20 | 390 / 560 | 83% | 27% | 88% | 25% |
| 30 | 445 / 610 | 45% | 28% | 75% | 43% |
| 40 | 505 / 660 | 27% | 11% | 61% | 35% |
| 50 | 560 / 700 | 4% | 0% | 28% | 12% |

## Honest limits
- Nothing here was run in Godot. Rules and data were checked in Python only.
- The player model is an assumption. Bubble Burst is very random (the next colour is random), so even on one fixed board results vary a lot; the model numbers have wide error (fluctuating between neighbouring levels, e.g. level 47 vs 49).
- Real players may plan better than my "average" or worse than my "good" player; levels 40-50 may be too hard.
- The start boards are random colours, so a few levels may begin with a group of 3+ already touching (it only pops when you land a matching bubble on it).
