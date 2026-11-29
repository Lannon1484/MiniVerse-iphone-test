# Phase 59.8: Sky Hopper dead end

## Fixed
On levels 21-50, a player who fell below a used crumbling platform could not climb again. That platform never came back, and a jump (about 120 units) can never cross two gaps (at least 177).

When the player lands on the platform just below the gap, the missing platform now comes back with a short glow and the message "PLATFORM RESTORED!". It crumbles again after one more bounce. It only comes back when there is no other way up, so normal climbing is unchanged. Nothing else moves, and no points are given (`_restore_next()` in `sky_hopper.gd`).

## Effect on difficulty
Simulated players at level 50, 600 rounds for each type and version. They are estimates, not real players. A round counted as stuck, and stopped, after 12 seconds without climbing.

| Player | Won in 59.7 | Won in 59.8 | Stuck in 59.7 | Stuck in 59.8 |
|---|---|---|---|---|
| Skilled | 578 | 587 | 9 | 0 |
| Casual | 320 | 466 | 118 | 1 |

All 127 stuck rounds in 59.7 were the dead end. The one in 59.8 was not: the next platform was in reach. Goals, gaps, speeds, scoring and stars are unchanged. Level 50 is easier for casual players because they can now carry on.

## Tests
`tests/phase_59_8_test.gd`, with a line in `RUN_TESTS.bat`: when the platform comes back and when it must not, climbing past the gap with the real physics, and the gap sizes on every level with crumbling platforms.
