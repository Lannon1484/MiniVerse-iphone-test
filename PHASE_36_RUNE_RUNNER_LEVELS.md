# Phase 36 - Rune Runner: 50 levels

## What changed
- Rune Runner now has 50 data-driven levels (`data/levels/runner.json`).
- **Goal:** score points, 130 at level 1 up to 620 at level 50. Score = rune points + 1 point per whole second survived. **Stars:** 2 = reach the goal, 3 = reach the higher score (215 at level 1, 880 at level 50). A crystal hit after the goal still counts as cleared. Before, the score was only the seconds survived and every win was 3 stars.
- **Harder as levels rise:**
  - run length 30 s up to 50 s,
  - objects spawn faster (first gap 1.05 s down to 0.50 s, minimum gap 0.85 s down to 0.34 s) and fall faster,
  - crystal share among single objects 38% up to 62%,
  - **crystal walls** from level 10: two crystals side by side with one free lane (the free lane is never more than one lane from the previous free lane, so it is always reachable). Share 5% up to 40% of spawns,
  - **golden runes** from level 5 (worth 30 instead of 12): 5% up to 15%.
- The first 3 seconds only bring single runes.
- The HUD shows `SCORE n / goal` and the time left.

## Bug fixed on the way
- Rune Runner's `finished` signal had only 2 arguments while the main screen's handler needs 3 (id, score, extra). It now sends `extra` (`goal`, `completed`, `runes`). Gem Blocks still has the 2-argument signal; I fix it in its phase.

## Files
- `tools/runner_sim.py`, `tools/gen_runner_levels.py` (rebuild with `python3 tools/gen_runner_levels.py`)
- `scripts/rune_runner.gd` (data loading, `_spawn_wall`, `_rune_value`), `scripts/level_data.gd` (`_validate_runner`)
- `tests/runner_levels_test.gd`, `RUN_TESTS.bat`, playground entry
- `level_data_test.gd` and `level_progression_test.gd` now use Gem Blocks as their "not converted yet" example.
- The tutorial text no longer says "40-second run".

## Behaviour changes to existing levels
- Run length, speed, spawn rate, goals and stars come from data; scoring now includes rune points. Old and new results are not comparable.
- Without level data the game plays the old rules (40 s, score = seconds survived).

## Simulated difficulty (my player model, NOT real players)
Average player: reaction delay 0.35 s, lane change 0.20 s, looks 1.6 s ahead, 4% misread objects, 8% lapses. Good player: delay 0.15 s, 0.11 s per lane, looks 3 s ahead, 0.5% misreads.
| level | goal / 3 stars | average clears | average 3 stars | good clears | good 3 stars |
|---|---|---|---|---|---|
| 1 | 130 / 215 | 99% | 76% | 100% | 72% |
| 10 | 220 / 290 | 99% | 79% | 100% | 80% |
| 20 | 320 / 395 | 92% | 60% | 95% | 73% |
| 30 | 420 / 500 | 73% | 38% | 96% | 64% |
| 40 | 520 / 670 | 25% | 6% | 97% | 72% |
| 45 | 570 / 775 | 12% | 2% | 84% | 58% |
| 50 | 620 / 880 | 3% | 0% | 66% | 32% |

## Honest limits
- Nothing here was run in Godot. Rules and data were checked in Python only.
- The player model is an assumption. My "good" player reacts faster than most humans, so real players will likely clear late levels less often than the table says.
- The "average" player almost never clears levels 40-50; if real players are better, fine, if not, those levels are too hard.
- Goals and 3-star scores were derived from the model; the 3-star values for levels 41-50 in particular are guesses.
