# Phase 75: Music

MiniVerse now has background music: light electronic loops, one for the menus and one for each game type.

| Track | Plays in | Feel |
|---|---|---|
| `menu` | Every menu page (Home, Library, Shop, Profile, Settings...) | Bright and relaxed, 100 BPM, F major |
| `arcade` | Arcade games | Bouncy chiptune, 124 BPM, C major |
| `puzzle` | Puzzle games | Calm bells, 88 BPM, D major |
| `reflex` | Reflex games | Fast and driving, 138 BPM, A minor |
| `strategy` | Strategy games | Steady mallets, 108 BPM, E dorian |

- A game's type is its Library category (`GAME_CATEGORIES` in `main.gd`), so a new game gets music as soon as it has a category. A game without one plays the arcade track.
- **Rhythm Rush plays no background music**, since its notes and songs are the music. Its results page stays quiet too, so the full song can play.
- The results page keeps the game's music. Leaving a game goes back to the menu music.
- Tracks crossfade (0.9 s in, 0.6 s out). Moving between menu pages doesn't restart the menu music.
- The music sits a little under the sound effects (-17.4 dB against -11 dB since 75.1; it was -13 dB in 75.0), and follows the VOLUME setting.

## Settings
- **MUSIC** in Settings > General, under SOUND EFFECTS, turns the music on or off. It's saved (`music_enabled`) and on by default.

## How it's made
- `tools/gen_music.py` writes `assets/music/<track>.wav` (32 kHz stereo). `python tools/gen_music.py puzzle` makes only that track.
- All the music is original: the chords, melodies and patterns are written as data in `TRACKS`, and every sound (drums, bass, pads, arpeggios, bells, the lead) is synthesized from scratch, with no samples.
- Each file has a loop point and loops with no gap: the echo and reverb that ring past the end are folded back onto the start.
- Each track has a 4-bar intro, an 8-bar main part, a 4-bar break and the main part again (24 bars, 42-66 seconds).

## Code
- `scripts/music.gd`: the music player, a node kept across pages (like the sound-effects player). `play(track)` changes the track at the end of the frame, so a page and the game on it don't both start one. `track_for_game(id, categories)` picks a game's track.
- `main.gd`: `_shell()` asks for the menu music, and `_mount_game()` and `_results_page()` ask for the game's music right after it.
- On the web, browsers keep sound off until the first tap, and a fade that runs before then doesn't take effect. Since 75.1 the first track starts at full level as the game loads, so it simply begins with the first tap (75.0 restarted it on the first tap instead).
- Headless runs (the tests) keep the music silent, because they can quit before the audio engine lets go of a playing track, which reports a leak. `phase_75_test.gd` turns it on.

## Checks
- `tests/phase_75_test.gd` has a line in `RUN_TESTS.bat`. It checks the 5 tracks (stereo loops, 30-90 seconds), that every game has its type's track and Rhythm Rush none, the menu music across pages, each game type, the crossfade, the results page, Rhythm Rush and its results, and the MUSIC setting (off, staying off in games, saved, and back on).
