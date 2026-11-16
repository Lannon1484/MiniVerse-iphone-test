# Phase 51 - batch C of the new games (games 26-29 of 50)

Meteor Mender, Lantern Lift, Gate Sorter and Flash Count: four reflex / timing games, each with 50 data-driven levels, a tutorial, art, shared HUD / pause / results, and Library, category and mission entries. All four are score games (cleared by reaching `goal_score`; goal = 2 stars, `three_score` = 3). The Library now lists 29 games (21 still to come).

| # | Game | What you do | HUD |
|---|------|-------------|-----|
| 26 | **Meteor Mender** | tap falling meteors before they land; big ones take two taps (25 points); each landing costs a shield | SCORE, GOAL, LIVES (shields) |
| 27 | **Lantern Lift** | tap to lift the lantern; float through the gap in every cloud gate; the first tap starts the flight; touching a cloud, the top or the ground ends it | SCORE, GOAL |
| 28 | **Gate Sorter** | tap the bin matching the front item's colour before it reaches the belt's end; wrong bin or late = strike; streak bonus | SCORE, GOAL, LIVES (strikes) |
| 29 | **Flash Count** | dots flash briefly; tap the number you counted; wrong = lose a life; streak bonus | SCORE, GOAL, LIVES |

Level shape (all monotone, checked by the validators): Meteor Mender faster/smaller meteors, fewer shields (5 -> 2), big meteors from level 10; Lantern Lift 8 -> 36 gates, narrower gaps (250 -> 150), faster scroll, gate heights stored per level (neighbouring gates never more than 0.35 of the field apart, at least 1.1 s apart); Gate Sorter 12 -> 50 items, 2 -> 4 bins, shorter item time, fewer strikes; Flash Count 8 -> 18 rounds, up to 10 dots, flash time 1.4 s -> 0.7 s (never less than 0.05 s per dot + 0.1 s), 4 -> 2 lives.

## New in the tree
`scripts/games/{meteor_mender,lantern_lift,gate_sorter,flash_count}.gd` + `*_rules.gd`; `data/levels/{mender,lift,sorter,flash}.json` from `tools/gen_levels_batch_c.py`; 12 PNGs in `assets/lobby/`; registry, `CONVERTED_GAMES`, `main.gd`, `hud_rules.gd`, playground, smoke/gameplay maps, `RUN_TESTS.bat` (tests `mender_game`, `lift_game`, `sorter_game`, `flash_game`, smoke lines; sandbox names `phase_51_*`); `newgame_test.gd` has four new sections; `newgames_main_test.gd` covers all twelve new games.

## Honest status
Not run in Godot. Static checks, the generator's own assertions (every goal and star score within the validator's limits, monotone ramps, Gate Sorter run rule, Lantern Lift reachability limits) and the art was viewed. Not play-tested: all goals (set as a share of the maximum score), the physics feel of Lantern Lift (gravity 1000-1200, lift 400-420 px/s), fall speeds in Meteor Mender, belt pace in Gate Sorter, and whether 0.7 s is fair for 10 dots in Flash Count. Layout of the bins / number buttons on a phone is unchecked.
