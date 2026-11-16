# Phase 31 - Rhythm Rush: 50 levels

## What changed
- Rhythm Rush now has 50 data-driven levels (`data/levels/rhythm.json`).
- **Fixed charts:** every level stores its own note chart (beat + lane). Before, lanes were random on every play; now a level is the same pattern each time, so you can practise it.
- **Goal:** reach a score (520 at level 1, 6610 at level 50). Scoring is unchanged (100 for perfect / 60 for great, plus 3 per combo up to 25). 2 stars = goal, 3 stars = a higher score (about 97% of a perfect run at level 1, about 69% at level 50).
- **Harder as levels rise:**
  - beat interval 1.12 s to 0.40 s (faster tempo),
  - hit window 0.52 s to 0.125 s, perfect window 0.22 s to 0.055 s,
  - notes fall for 2.4 s to 1.35 s (less warning),
  - lanes: 2 (levels 1-4), 3 (5-12), 4 (13+),
  - bigger lane jumps, off-beat notes from level 10, chords (two notes at once) from level 21,
  - 10 notes at level 1, 69 at level 50.
- The HUD shows `SCORE n / goal`.

## Files
- `tools/rhythm_sim.py`, `tools/gen_rhythm_levels.py` (rebuild with `python3 tools/gen_rhythm_levels.py`)
- `scripts/rhythm_rush.gd` (`_restart_from_data`), `scripts/level_data.gd` (`_validate_rhythm`, `rhythm_max_score`)
- `tests/rhythm_levels_test.gd`, `RUN_TESTS.bat`, playground entry
- `level_data_test.gd` and `level_progression_test.gd` now use Neon Dodge as their "not converted yet" example.

## Behaviour changes to existing levels
- Old levels had random lanes and goals of roughly 350-1650; now charts, goals, windows and star thresholds are fixed per level, so old and new results are not comparable.
- Without level data the game still uses the original generator.

## Simulated difficulty (my player model, NOT real players)
Average player: timing error about 85 ms spread, 25 ms late; good player: 50 ms, 10 ms. Error grows for fast repeats and big lane jumps.
| level | goal | average clears | average 3 stars | good clears | good 3 stars |
|---|---|---|---|---|---|
| 10 | 1520 | ~100% | low | 100% | 82% |
| 30 | 4020 | ~100% | ~0% | 100% | ~50% |
| 40 | 5470 | 36% | 0% | 100% | 39% |
| 45 | ~6000 | 2% | 0% | ~100% | 32% |
| 50 | 6610 | 0% | 0% | 62% | 14% |

## Honest limits
- Nothing here was run in Godot. Data and rules were checked in Python only.
- The player model is an assumption. Real timing, device audio/touch latency and rhythm skill will differ a lot. Levels 40-50 are probably too hard for an average player in the model; tell me where it stops being fun.
- 3-star scores are smoothed, so level 40's 3-star score is a bit higher than level 50's (level 50 has a lower share of its maximum).
- Melodies are unchanged: levels 5+ all use the 5th tune, because the completion-song lookup is still level-based.
- Touch input still divides the board into 4 lanes, as before.
