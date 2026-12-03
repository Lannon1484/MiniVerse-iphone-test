# Phase 74.2: Avatars in Profile > Customize

Avatars could only be changed in the Shop. Now Profile > Customize has an **Avatars** tile too, next to Frames.

## What changed
- `ProfileRules.CUSTOMIZE_SECTIONS` has `"avatars"`, so Customize shows 10 tiles. The tile is `assets/lobby/prof_avatars.png`, drawn by `tools/gen_art_profile.py` (`python3 tools/gen_art_profile.py avatars` draws only it). Its caption says how many avatars are unlocked.
- `_profile_avatars_page()` shows the equipped avatar, then every avatar as a card, the same way the Banners and Frames pages do: a PREVIEW button, and EQUIP, BUY FOR coins, BUY for real money (test store) or how to earn it.
- Buying or equipping an avatar there stays on the Profile page (`_cosmetic_notice` and `_show_cosmetic_page` know avatars are in both places).
- `avatar_preview_page()` now uses `_open_preview()`, so a preview opened from Profile stays in Profile, and Back returns to the Avatars page. From the Shop, it works as before.

## Checks
- `tests/phase_74_2_test.gd` has a line in `RUN_TESTS.bat`. It checks the tile and its caption, the page, buying with coins, equipping, buying a premium avatar, previewing from Profile and from the Shop, and that each stays where it started.
- `profile_screen_test.gd` now expects 10 tiles.
