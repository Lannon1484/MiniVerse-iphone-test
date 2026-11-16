# Phase 22 — Data-driven level system (pilot: Memory Match)

## What is new
- `scripts/level_data.gd`: loads `data/levels/<game>.json`, validates it, and answers per-level questions.
  A game with a data file gets 50 levels; every other game keeps its original behaviour and 20-level cap.
- `data/levels/memory.json`: 50 Memory Match levels (tier, objective, rules, star thresholds, first-clear coins, unlock rule).
- `tools/gen_memory_levels.py`: regenerates that file. It simulates a perfect-recall player so move limits are never
  tighter than fair play can meet. Run `python tools/gen_memory_levels.py --table` to print the whole curve.
- Per-level stars (`level_stars` in the save). Best rating kept per level; a worse replay never lowers it.
- First-clear coin bonus, paid once per level. Levels you cleared before this update count as already cleared.
- `PLAY_LEVEL_PLAYGROUND.bat`: play any Memory Match level 1-50 without touching your save.

## Memory Match level design
| Levels | Tier | What changes |
|---|---|---|
| 1-10 | Tutorial / Easy | Identical to the old game (3 to 8 pairs, preview 5.0s down to 2.5s) |
| 11-20 | Normal | Move limit appears; preview and flip-back delay shrink |
| 21-30 | Challenging | Time limit appears from level 21 |
| 31-49 | Hard / Expert | Unmatched cards reshuffle after every 6th, then 5th, then 4th mistake (wipes your memory) |
| 50 | Master | Reshuffle every 3rd mistake, 1.5s preview, 0.35s flip-back |

Stars: fewer moves is better. 3 stars at or under `three_moves`, 2 at or under `two_moves`, otherwise 1.

## Other fixes in this phase
- "Erase Local Progress" now also clears per-level records, attempts and clears (these were left behind before).
- Memory Match: a delayed card flip-back can no longer act on a board that was restarted in the meantime.

## Known limits (honest)
- Only 8 symbol images exist, so Memory Match tops out at 8 pairs. Levels 11-50 vary by rules, not by size.
  Bigger boards need new artwork.
- Move limits and time limits come from a model player, not from human playtesting. Tune after you play.
- Not yet converted: the other 16 games (still 20 levels, per-game stars).
- Export: add `*.json` to Project > Export > "Filters to export non-resource files", or the level data will be missing on device.
