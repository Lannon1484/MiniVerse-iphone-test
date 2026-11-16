# Phase 54 - batch F of the new games (games 38-41 of 50)

Bounce Bricks, Sling Sprites, Ricochet Rally and Star Guard: two aiming puzzles and two arcade score games, each with 50 data-driven levels, a tutorial (in `data/tutorials.json`), art, the shared HUD / pause / results, and Library, category and mission entries. The Library now lists 41 games and counts 9 still to come.

| # | Game | What you do | Clear | HUD |
|---|------|-------------|-------|-----|
| 38 | **Bounce Bricks** | slide your finger to move the paddle; the ball is served by itself. Where it lands on the paddle sets its angle. Grey and gold bricks take two or three hits | reach the goal score before the time or your balls run out | SCORE, GOAL, LIVES (balls) |
| 39 | **Sling Sprites** | drag back from anywhere and let go to fling the sprite (it flies in a parabola and pops every gem it touches). Stone walls stop it | pop every gem. Stars by shots against par (1 to 3) | MOVES (shots) |
| 40 | **Ricochet Rally** | drag back from anywhere and let go to fire a bolt that bounces off walls and the board edge. Dots show the path (more bounces on early levels) | collect every gem before each bolt runs out of bounces. Stars by shots against par (1 to 3) | MOVES (shots) |
| 41 | **Star Guard** | tap a raider to zap it (tough ones show dots and need that many taps); there is a short pause between taps. Green pods are friendly: tapping one costs 15 points | reach the goal score before the raiders get through and use up the base's lives | SCORE, GOAL, LIVES |

Growth over the 50 levels: Bounce Bricks 3 to 8 rows, 24 to 52 bricks, hits up to 3, ball speed 270 to 400, paddle 38 to 22 (half-width), 5 to 3 balls; Sling Sprites 2 to 10 gems, par 1 then 2 then 3, up to 6 walls; Ricochet Rally 2 to 9 gems, par 1 then 2 then 3, up to 7 walls, bolt bounces 5 to 8, aiming help 3 bounces down to none; Star Guard 8 to 40 falling objects, speed 40 to 130, tough raiders from level 10 and 30, friendly pods from level 15, 5 to 3 lives.

## How every level is proven
- **Sling Sprites and Ricochet Rally:** the flight is a fixed-step simulation in plain floats (`sling_sprites_rules.gd`, `ricochet_rally_rules.gd`) with a line-for-line Python port in `tools/gen_levels_batch_f.py`. Each level is built from real shots: the gems are placed on the shots' paths, walls are added only where no shot passes, and the stored shots are replayed. Every shot must pop or collect a gem no other shot reaches. The level is re-run with the aim nudged (Sprites: 5 speed units on each axis; Rally: 0.01 radian, about 0.6 degrees) and must still clear, so a pixel-perfect drag is never needed. For par 2 and 3 a coarse scan confirmed that no single shot clears everything. `LevelData.validate()` replays every stored shot inside Godot. A coarse scan cannot rule out a very narrow one-shot solution, so "par" means "the designed route".
- **Bounce Bricks and Star Guard:** a scripted bot (in the generator and again in the Godot test) plays each level. Bounce Bricks keeps the paddle under the ball, nudged to alternate sides; Star Guard taps the lowest raider whenever it can. Each level's goal is a fraction of what the bot scores (goal 40% to 70%, three stars 75% to 92%), so the stars are reachable by construction. A person is not a bot: the Star Guard bot clears every level without losing a life, so for that game the real limit is how fast and accurately you can tap (the tap pause is 0.28 s down to 0.24 s).

## New in the tree
`scripts/games/{bounce_bricks,sling_sprites,ricochet_rally,star_guard}.gd` + `*_rules.gd`; `data/levels/{bricks,sprites,rally,guard}.json` from `tools/gen_levels_batch_f.py`; `tools/check_batch_f.py` (checks all 200 levels with the Python ports); 12 PNGs in `assets/lobby/`; registry, level list, Library, HUD, playground, smoke / probe maps and `RUN_TESTS.bat` entries; four tutorials; tests `bricks_game`, `sprites_game`, `rally_game`, `guard_game` (sandbox `phase_54_*`); `newgames_main` now covers all twenty-four new games.

## Honest status
Not run in Godot. Static checks, the Python ports of the rules, and the generator's own simulations only. The GDScript is untested until you run `RUN_TESTS.bat`.
- The bot tests assume Godot and Python agree to the last decimals in `sqrt`. The rules use no trigonometry and no `Vector2` (Godot's 32-bit vectors would drift), so they should agree exactly. If a bot test fails by a small margin, send me the log line.
- Feel on a phone is unchecked: the paddle drag, the sling and rally drags, and tapping small raiders (the tap radius is 34 course units) are the parts most likely to need tuning. Ricochet Rally on levels 41 to 50 has no aiming help and may be too hard.
