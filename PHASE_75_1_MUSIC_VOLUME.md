# Phase 75.1: quieter music that starts with the game

The music in 75.0 was too loud, and it came in late and abruptly. It now plays at 60% of that loudness, and the menu music starts as the game loads.

## What changed
- `Music.VOLUME_DB` in `scripts/music.gd` goes from -13 dB to -17.4 dB (20 x log10(0.6) = -4.4 dB). The sound effects stay at -11 dB, and the VOLUME setting still applies on top.
- The first track, the menu music as the game loads, starts at full level instead of fading in. Later tracks still crossfade.
- In 75.0 the first tap restarted the track: browsers keep sound off until the first tap, and a fade that runs before then doesn't take effect on the web. The restart came in a few seconds late and then faded up, which felt jarring. Now the music is already at full level, so it simply starts with the first tap (on an iPhone, nothing can play before that).
- The tracks themselves are unchanged.

## Checks
- `tests/phase_75_1_test.gd` has a line in `RUN_TESTS.bat`. It checks that the music level is 60% of 75.0's, that it sits under the sound effects, that the menu music starts at full level as the game loads, and that a game's music still fades in.
