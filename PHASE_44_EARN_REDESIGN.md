# Phase 44 - Earn and rewards redesign

The Earn tab (and every page behind it) now matches the Fantasy Arcade look used in Home, Library, Shop, Profile and Settings.
All claim, reset, streak and reward rules are unchanged - only the screens are new.

## What changed
- **Earn hub**: a REWARDS banner, a "rewards ready" panel with CLAIM ALL when something is waiting, TODAY and THIS WEEK progress strips, the mission streak, and a grid of six illustrated tiles: Daily Login, Missions, Weekly, Achievements, Mastery, Events. Each tile has a caption with real progress and a red badge with the number of rewards ready.
- **Task cards** (missions, daily bonus, weekly challenges): title, status (`2 / 3`, `READY!`, `CLAIMED`), description, progress bar, coin and XP reward chips, and one button: CLAIM, PLAY <game>, or nothing once claimed.
- **Daily Login**: a 7-day calendar tile grid (claimed, next, upcoming), the streak card, a CLAIM TODAY'S REWARD button. Claiming now keeps you on the login page (before, it jumped to Missions).
- **Achievements**: filters ALL / UNLOCKED / LOCKED with counts, a progress strip, and SHOW MORE (10 at a time), ready for a much longer list.
- **Events**: Daily Dash with the featured game's art, PLAY and DAILY GAME HISTORY buttons, and COMING SOON cards for the Cup and Festival.
- Every sub-page starts with BACK TO EARN.
- Fixed: literal `\n` text that showed on the old missions page.
- Removed (unused now): the old "Rewards Hub" snapshot toggle and challenge overview.

## New files
- `scripts/earn_rules.gd` - pure rules: task state, button wording, login calendar state, achievement filter and paging.
- `tools/gen_art_earn.py` - draws `assets/lobby/earn_banner.png`, `earn_<login|missions|weekly|achievements|mastery|events>.png`, and `assets/ui/earn_check.png`, `earn_lock.png`, `earn_xp.png`.
- `tests/earn_screen_test.gd` - test `earn_screen` (sandbox `phase_44_earn_sandbox`), added to RUN_TESTS.bat.

## Honest notes
Nothing was run in Godot here. The art was checked by viewing the generated PNGs; the layout (tile sizes, badge position, button widths on a narrow phone) can only be judged on your device or in the editor. Please run `earn_screen` and send the log.
