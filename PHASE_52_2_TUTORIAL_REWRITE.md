# Phase 52.2 - Tutorial rewrite

## What changed
- **Paged card.** HOW TO PLAY is now a short card with the game's artwork, a page title, a few words, page dots and BACK / NEXT / SKIP buttons. The last page says LET'S PLAY!. The Esc / back key skips.
- **Data, not code.** All tutorial text lives in `data/tutorials.json` (1 to 4 pages per game, each with a title and up to 240 characters). The old `TUTORIALS` table in `main.gd` is gone.
- **Three small files.**
  - `scripts/tutorial_rules.gd` - loads the data, paging rules, validation.
  - `scripts/tutorial_panel.gd` - the card. It keeps no game state and only emits `finished(completed)`.
  - `main.gd` - `_show_tutorial` builds the card and freezes the game; `_dismiss_tutorial` marks it seen, closes it and unfreezes the game.
- **Log noise fixed.** The old card pulsed its picture with a tween owned by the app, so the tween kept running after the card closed and Godot printed `Infinite loop detected ... set_loops()`. The card no longer loops anything; its one short fade belongs to the label and ends with it. With Reduce Motion there is no fade.
- **Dead code removed.** Eight unused `_tutorial_*_practice` functions and `scripts/tutorial_dots_drag.gd` were deleted.

## Adding a tutorial for a new game
Add an entry to `data/tutorials.json` with the game id and its pages. The `tutorial_screen` test fails if a listed game has no tutorial, a page is empty or too long, or the file mentions a game that does not exist.

## Tests
- New: `tutorial_screen` (data for every game, paging, closing once, Reduce Motion, freeze and unfreeze, seen flag, no stacked cards, a card builds for all 33 games).
- Updated: `hud_screen` (closes the card with `skip()`), `newgames_main` (uses the new rules and finishes the card through its pages).
- These were checked statically only; I cannot run Godot. Please run RUN_TESTS.bat.
