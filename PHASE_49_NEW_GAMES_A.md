# Phase 49 - batch A of the new games (games 18-21 of 50)

Pulse Pop, Stop the Clock, Lantern Lights and Pipe Flow, each with 50 data-driven levels (Tutorial to Master), a tutorial, a wide card, a tile, a gameplay backdrop, the shared HUD / pause / results screens, and Library, category and mission entries.

## The games
| # | Game | Type | How a level is cleared | Stars |
|---|------|------|------------------------|-------|
| 18 | **Pulse Pop** | timing arcade | reach `goal_score` before the round ends | goal = 2, `three_score` = 3 |
| 19 | **Stop the Clock** | timing | reach `goal_score` before the strikes run out | goal = 2, `three_score` = 3 |
| 20 | **Lantern Lights** | logic puzzle | put every lantern out | by moves versus par; a hint caps it at 2 |
| 21 | **Pipe Flow** | logic puzzle | water reaches every tile | by turns versus par; a hint caps it at 2 |

(Numbers follow the approved roster order; the on-screen order is the order games were added.)

- **Pulse Pop**: a ring shrinks around each bubble. Tap as the ring meets the edge: gold = perfect (30), white = good (15), plus a combo bonus. Too soon breaks the combo; an untapped bubble fizzles and counts as a miss. Later levels add more bubbles at once, smaller bubbles, tighter windows, grey X decoys and drifting bubbles. Taps on empty space cost nothing.
- **Stop the Clock**: the hand sweeps the dial; tap to stop it in the glowing arc (gold centre = perfect 100, arc = good 60, streak bonus). Outside the arc is a strike. Later levels narrow the arc, speed the hand up after every stop, add a second arc, reverse the hand and drift the arcs.
- **Lantern Lights**: a "lights out" board. Four flip patterns: plus, diagonal, square and wrap-around. Every level is built by pressing lanterns from a dark board, so it is always solvable; `par` is the smallest number of presses (found by solving the puzzle exactly over GF(2) in `tools/gen_levels_batch_a.py`). HINT points at a lantern from the solution; RESET restores the start.
- **Pipe Flow**: tap a tile to turn it. Every level is a random spanning tree of pipes that was then scrambled, so a solution always exists; `par` is the turns the intended solution needs (another valid layout may need fewer). From level 21 some tiles are pinned and cannot turn.

## The new-game framework (used by every game from here on)
- `scripts/game_registry.gd`: the list of framework games (id, game script, kind score or puzzle). `launch()` in main.gd, `_finished` (puzzle vs score), the level playground and the validator all ask it, so a new game needs no new code in main.gd beyond its list entries.
- `scripts/games/mini_base.gd` and `mini_field.gd`: shared scaffolding (signals, level lookup, a hint line, one drawing surface with a tap callback). The HUD reads `score`, `goal`, `moves`, `time_left` from the game.
- `scripts/games/<game>_rules.gd`: pure, testable rules plus `required_params()` and `validate_level()`, called by `LevelData.validate` through the registry.
- `tools/gen_levels_batch_a.py` writes the four level files (seeded, repeatable); `tools/gen_art_newgames.py` draws the card, tile and backdrop for each game (add an entry per game).
- `tests/newgame_test.gd --game=<id>` is the per-game test; a new game adds one section to it.

## Where the games plug in (so the next batch is quick)
`main.gd`: `GAMES`, `TUTORIALS`, `GAME_CATEGORIES`, `MISSION_GAMES`. `hud_rules.gd`: `GOAL_GAMES` / `MOVE_GAMES`. `level_data.gd`: `CONVERTED_GAMES`. `game_registry.gd`: the entry and the rules preload. Tests: smoke, gameplay probe and the playground lists, `RUN_TESTS.bat`.

## Honest status
Nothing here has been run in Godot. I checked the code statically (bracket balance, indentation, call names, no Godot-3 syntax), re-ran the level generator's own checks (every stored solution solves its level, every score band and timing window is inside the validator's limits) and looked at the generated pictures. The balance of goals and star thresholds is set from the maximum possible score and has not been play-tested: the goals for Pulse Pop and Stop the Clock may need easing or tightening once you have played them. Please run the tests and send the logs; layout and feel (tap sizes on a phone, the boards' size, the HINT and RESET buttons) still need a look on a device.
