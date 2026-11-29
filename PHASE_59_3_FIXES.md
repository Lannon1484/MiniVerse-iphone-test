# Phase 59.3: Progress fixes from the full playtest

## Fixed
- **Winning after Retry or Restart (all games):** a win on the player's current level now unlocks the next one, even if it was started with Retry or Pause > Restart. It used to be ignored, so Next Level opened the same level again. Replaying a cleared level still doesn't advance progress (`Difficulty.complete()`). Players who were affected need to win their current level once more.
- **Lantern Lift levels 44, 49 and 50:** these could not be cleared. The starting height was set before the play area had its real size, so the lantern started at 280 px instead of the middle (about 372 of 743 px). It is now centred whenever the play area changes size before the first tap. Gates, goals, speeds and stars are unchanged.

## Tests
`tests/phase_59_3_test.gd`, with a line in `RUN_TESTS.bat`:
- Retry, Restart and Next Level, through the real buttons, in Fast Fingers, Lantern Lift and Lantern Lights. This includes losing twice before winning, replaying a cleared level, and the level 50 limit.
- All 50 Lantern Lift levels: the test finds winning taps at least 0.2 s apart, then plays them through the game's own `tap()` and `step()`.
- The display still uses the `keep` stretch aspect. Lantern Lift's gate positions scale with the play area's height but its speeds don't, so check its levels again if the layout changes.

## Still to do
- The other playtest findings (visuals, difficulty balance and replayability) are not changed.
- Lantern Lift's last levels can be cleared but are still very hard.
- `PRIVACY_URL` and `TERMS_URL` are still empty.
- Not tested on phones, with real purchases or with real ads.
