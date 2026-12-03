# Phase 73.1: owned games first

On the Games page, the games the player owns come first, then the games for sale. Before, the newest games came first, and they are all for sale, so a new player saw a page of locked games.

## What changed
- `LibraryRules.browse()` puts the games in `ctx["locked"]` after the others, whatever the sort (NEWEST, A-Z, MY PROGRESS, MOST PLAYED) and filter. Within each group, the sort works as before.
- `main.gd` passes the locked games in `_library_context()` (`_locked_games()`). A game that is bought moves up to the owned games.
- The other lists that use `browse()` (the Profile's games and the Settings game picker) also show owned games first.

## Checks
- `tests/phase_73_1_test.gd` has a line in `RUN_TESTS.bat`. It checks a new player's order, every sort and filter, that the sort still applies within the owned games, the Games page itself, and a game that was just bought.
