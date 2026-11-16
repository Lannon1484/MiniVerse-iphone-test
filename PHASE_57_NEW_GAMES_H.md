# Phase 57 - batch H, the last four games (games 47-50 of 50)

Pair Pyramid, Color Blend, Number Bridges and Dice Quest: four logic puzzles, each with 50 data-driven levels, a tutorial (in `data/tutorials.json`), art, the shared HUD / pause / results, and Library, category and mission entries. **The Library now lists all 50 games and counts none still to come.**

| # | Game | What you do | Clear | HUD |
|---|------|-------------|-------|-----|
| 47 | **Pair Pyramid** | cards 1-13 sit in a pyramid; a card is free when nothing covers it. Tap two free cards that add up to 13 (a 13 goes alone) | clear every card. Stars by removals against par; UNDO puts cards back but costs a move | MOVES |
| 48 | **Color Blend** | a row of paint swatches (red, yellow and blue and their mixes). Tap a swatch and a neighbour to blend them into one that holds both paints | finish with exactly the target row. Stars by blends against par; UNDO costs a move | MOVES |
| 49 | **Number Bridges** | islands show how many bridges touch them. Tap two islands in a straight line to bridge them (again for two, again to remove). No crossings | every island has exactly its number and all are connected. Stars by bridge taps against par | MOVES |
| 50 | **Dice Quest** | tap beside the die to roll it a square. Numbered squares only let it in with that number on top after the roll | roll onto the flag. Stars by rolls against par; UNDO is free | MOVES |

Growth over the 50 levels: Pair Pyramid 3 to 7 rows (6 to 28 cards, par about 4 to 15); Color Blend rows of 4 to 10 swatches, 2 to 6 blends; Number Bridges 3 to 13 islands on 5x5 to 8x8, par 2 to 18; Dice Quest 4x4 to 8x8, up to 12 walls, more numbered squares, par 4 to about 15.

## How every level is proven
Each level is built from a real solution and the solution is stored as `solution`; `LevelData.validate()` replays it inside Godot and requires it to finish in exactly par.
- **Pair Pyramid:** the deck is made backwards: free cards are removed in a random legal order and given ranks that add up to 13. Other pairings usually exist, and some of them strand a card, which is the puzzle.
- **Color Blend:** a random row is blended down to the target; the blend positions are the solution.
- **Number Bridges:** islands and bridges are grown together without crossings, and the numbers are the bridge totals. Any valid layout wins, not only the stored one (every valid layout uses the same total, so par holds for all of them).
- **Dice Quest:** a random self-avoiding walk sets the numbered squares (the top face the die had there); a breadth-first search over (square, die) then gives the exact shortest route, which is par.
`tools/gen_levels_batch_i.py` holds Python ports of the rules and `tools/check_batch_i.py` re-checks all 200 levels with them.

## New in the tree
`scripts/games/{pair_pyramid,color_blend,number_bridges,dice_quest}.gd` + `*_rules.gd`; `data/levels/{pyramid,blend,bridges,dice}.json`; the two tools above; 12 PNGs in `assets/lobby/`; registry, level list, Library, HUD, playground, smoke / probe and `RUN_TESTS.bat` entries; four tutorials; tests `pyramid_game`, `blend_game`, `bridges_game`, `dice_game` (sandbox `phase_57_*`); `newgames_main` now covers all thirty-three new games, 50 listed and none to come.

## Honest status
Not run in Godot. Static checks and the Python ports only. Honest limits:
- Pair Pyramid and Color Blend have the same number of moves in every full solution, so stars come from wasted moves (undos) rather than from a shorter route; they are puzzles about choosing well, not about being efficient.
- These are small, tidy puzzles from random generators; I have not judged how hard the late levels feel. Dice Quest's par is capped by the search, so late boards are tight rather than long.
- Tapping cards, swatches and islands on a phone is unchecked.
