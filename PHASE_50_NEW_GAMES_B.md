# Phase 50 - batch B of the new games (games 22-25 of 50)

Crystal Slicer, Echo Tiles, Paint Flood and Ice Glide, built on the Phase 49 framework. Each has 50 data-driven levels (Tutorial to Master), a tutorial, a wide card, a tile, a gameplay backdrop, the shared HUD / pause / results screens, and Library, category and mission entries. Library now lists 25 games (25 still to come).

## The games
| # | Game | Type | How a level is cleared | Stars |
|---|------|------|------------------------|-------|
| 22 | **Crystal Slicer** | swipe arcade (REFLEX) | reach `goal_score` before the round ends | goal = 2, `three_score` = 3 |
| 23 | **Echo Tiles** | memory (PUZZLE) | repeat every round's pattern before the lives run out | by mistakes: 0 = 3 stars, up to `two_moves` = 2 |
| 24 | **Paint Flood** | logic puzzle | paint the whole board one colour within the move limit | by moves: par (+1 or so) = 3, limit = 2 |
| 25 | **Ice Glide** | sliding puzzle | slide onto the fish | by slides versus par |

- **Crystal Slicer**: crystals fly up in arcs; swipe through them. Crystal 10, gold 30, slicing 2+ in one swipe pays 5 per crystal when the swipe ends. Bombs (from level 8, only in the second or later slot of a wave) cost 20 points. Later levels: shorter rounds, faster waves, smaller crystals, up to four per wave.
- **Echo Tiles**: the pattern lights up, then you repeat it; each round adds one tile. A wrong tile costs a life and replays the same round. 4 tiles (2x2) at first, then 6 (3x2) and 9 (3x3); from level 31 you repeat the pattern in **reverse**. Lives step down 4 -> 3 -> 2; show and gap times get shorter.
- **Paint Flood**: the painted region starts in the top-left corner; tap a palette colour (or any cell) to repaint it and swallow touching cells of that colour. Boards grow 5x5 -> 10x10 with 3 -> 6 colours. RESET restores the start.
- **Ice Glide**: the penguin slides until a rock or the edge stops it; the fish stops it too and wins. Tap beside the penguin or use the arrow buttons. `par` is the exact shortest route (breadth-first search), so 3 stars is always possible.

## What is new in the tree
- `scripts/games/{crystal_slicer,echo_tiles,paint_flood,ice_glide}.gd` and `*_rules.gd` (rules + `validate_level`).
- `data/levels/{slicer,echo,flood,glide}.json`, written by `tools/gen_levels_batch_b.py` (seeded; Paint Flood's solution is the best found by a beam search, Ice Glide's par is exact).
- Art: `tools/gen_art_newgames.py` extended; 12 new PNGs in `assets/lobby/`.
- Wiring: registry entries, `CONVERTED_GAMES`, `main.gd` lists, `hud_rules.gd` (Crystal Slicer: SCORE/GOAL/TIME; Echo Tiles: ROUND and LIVES; Paint Flood: MOVES x / limit; Ice Glide: MOVES), playground, smoke/gameplay maps, `RUN_TESTS.bat`.
- Tests: `newgame_test.gd` has four new sections; `newgames_main_test.gd` now covers all eight new games (25 listed, HUD stats, results for Crystal Slicer and Echo Tiles, PUZZLE category).

## Honest status
Nothing here has been run in Godot. Static checks only (indentation, call names, Godot-3 syntax, variant inference), a Python port of every validator over all 200 generated levels (all pass; every stored solution solves its level), and the art was viewed. Not play-tested: Crystal Slicer's goals (28% -> 46% of "slice everything") and thresholds; Echo Tiles' show/gap speeds and the reverse levels' difficulty; Paint Flood's par is "best found", not proven minimal (stars allow slack for this). Swipe feel on a phone (the 8 px slice padding, crystal sizes), board sizes, and the palette button layout need a look on a device.
