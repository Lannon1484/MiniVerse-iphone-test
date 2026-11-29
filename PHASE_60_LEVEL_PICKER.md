# Phase 60: Level picker

## New
- **Choose Level**, on each game's page, shows all 50 levels with their stars. Cleared levels and the current one can be played. Later levels are locked. The page opens at the current level (`level_picker_page()` in `main.gd`).
- **Levels**, beside Retry on the results screen, opens the same page.
- **After level 50**, Next Level becomes Choose a Level instead of opening level 50 again.
- "Level Records & Replay" is now "Level Records", because levels are replayed from the picker.

## Changed
- **Next Level** goes on from the level just played. After replaying level 3 it opens level 4, even if the player has reached level 20.
- **Play always opens the current level.** It could open an old level if the player left a replay for a menu other than Home. Game pages could also show the wrong level. Opening any menu now ends the replay. Only the game and its results screen keep it (`_shell(true)`).

## Progress and rewards
- Replaying a cleared level never changes which level the player has reached. `_play_level()` refuses locked levels.
- The first-clear bonus is still paid once per level, and a worse result never lowers saved stars.
- Replays give the normal coins and XP, and count towards missions and mastery. This was already true of Retry after a win, but it is now possible on any cleared level. Keep it in mind when balancing rewards.
- Levels cleared before stars were saved for each level show no stars until they are replayed.

## Tests
`tests/phase_60_test.gd`, with a line in `RUN_TESTS.bat`. It uses the real buttons, and checks the picker in all 50 games.
