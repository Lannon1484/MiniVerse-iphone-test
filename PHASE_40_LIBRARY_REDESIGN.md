# Phase 40 - Game Library redesign (built for 50 games)

## What changed
- New header banner (`assets/lobby/library_banner.png`) and a one-line collection summary (games released of 50, discovered, levels cleared).
- **Search box** (title, genre, category, description; every word must match). Typing rebuilds only the list, so the keyboard stays open.
- **One scrolling row of category chips** with counts: ALL, NEW, FAVORITES, then every category in use. New categories appear automatically.
- **Sort button** cycles NEWEST, A-Z, MY PROGRESS, MOST PLAYED.
- **2-column grid** of game tiles: picture, NEW badge, name, genre, LEVEL n / max with a progress bar, heart and PLAY buttons.
  Tapping the picture opens that game's page (full illustrated card + YOUR PROGRESS).
- **SHOW MORE** reveals 12 tiles at a time, so 50 games stay fast.
- "N MORE GAMES ARE COMING" teaser card (`tile_soon.png`) at the end of the ALL list while fewer than 50 games exist.
- "YOUR COLLECTION" is now a compact 2x2 button grid (records, collection, mastery, achievements). Favorites live in the FAVORITES chip.
- NEW now means the 5 newest games (the end of the GAMES list) instead of a hard-coded list.

## For adding games 18-50
Add the game to `GAMES` and `GAME_CATEGORIES` in `scripts/main.gd`, and draw `tile_<id>.png` + `wide_card_<id>.png`. The library needs no other change.

## Files
`scripts/library_rules.gd` (new, pure rules), `scripts/main.gd` (library UI), `scripts/difficulty.gd` (`completed_map`),
`tools/gen_art_library.py`, `tests/library_screen_test.gd` (RUN_TESTS: `library_screen`).

## Bug fixed after the first test run
The NO MATCHES card was added twice (`_card()` parents it itself); it is now moved into the list.

## Not verified
Nothing was run in Godot. The category chip row is a horizontal scroller inside the vertical page scroller; check that
swiping it sideways and scrolling the page both feel right on a phone.
