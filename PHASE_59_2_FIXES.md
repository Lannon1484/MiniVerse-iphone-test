# Phase 59.2: Bug fixes from the first full run in Godot 4.7.2

## Gameplay and progress
- **Weekly challenges:** the week is worked out from the local calendar date only. It used to mix the local weekday with the UTC date, which wiped progress and claims every day outside UTC. Saves whose key is one day off (Sunday or Tuesday) are moved to the right Monday and keep their progress.
- **Pause and tutorial:** delays in Memory Match, Color Sort and Perfect Stack now stop while the game is frozen (`scripts/game_wait.gd`). Use `GameWait.seconds(self, n)` in games instead of `get_tree().create_timer(n)`.
- **Memory Match:** cards are hidden while paused or behind the tutorial, so pausing is not extra time to memorize them.
- **Results bonus ad:** the coins are paid and saved even if the player leaves the results screen before the ad answers.

## Display
- Forge Master: dark background behind the text.
- Level Records and Daily Game History: real line breaks instead of `\n`.
- Settings > About: shows the version (`config/version` in `project.godot`, now 0.59.2). Update it with each release.
- Block Fit: tray pieces are as large as the space allows (up to 44 px per square instead of 20).
- Header: square settings button with space beside the coin total.
- The "Master of MiniVerse" title now says 50 games.

## Tests
`tests/phase_59_2_test.gd`, with a line in `RUN_TESTS.bat`.

## Still to do
- `PRIVACY_URL` and `TERMS_URL` are still empty.
- Not tested on phones, with real purchases or with real ads.
