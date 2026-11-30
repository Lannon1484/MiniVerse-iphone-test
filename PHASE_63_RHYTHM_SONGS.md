# Phase 63: 15 new Rhythm Rush songs

Rhythm Rush had five songs, and levels 5-50 all used the same one. It now has **20**. Levels 1-5 keep their songs, and each new one plays for three levels. All the new songs are original.

| Levels | Song | Instrument | Style |
|---|---|---|---|
| 6-8 | Meadow Breeze | Marimba | Major |
| 9-11 | Puddle Jump | Retro game | Major pentatonic |
| 12-14 | Moonlit River | Harp | Minor, slow |
| 15-17 | Honeybee Waltz | Flute | Major waltz |
| 18-20 | Robot Parade | Retro game | Mixolydian |
| 21-23 | Lantern Trail | Marimba | Dorian |
| 24-26 | Snowflake Spin | Music box | Lydian |
| 27-29 | Harbor Jig | Flute | Minor, in three |
| 30-32 | Neon Skyline | Retro game | Minor pentatonic |
| 33-35 | Forest Whispers | Harp | Major pentatonic, slow |
| 36-38 | Midnight Fair | Music box | Harmonic minor waltz |
| 39-41 | Dragon Drums | Marimba | Minor pentatonic, fast |
| 42-44 | Comet Chase | Retro game | Mixolydian, fast |
| 45-47 | Crystal Palace | Harp | Lydian |
| 48-50 | Our MiniVerse | Flute | Major, the finale |

## How it works
- **`data/rhythm_songs.json`** lists every song. The game and the sound tool both use its melodies, so the notes players tap and the full song always match.
- **`scripts/rhythm_songs.gd`** finds the song for a level, and the sounds for its notes.
- **`tools/gen_rhythm_songs.py`** makes the sounds (`python tools/gen_rhythm_songs.py`, no extra packages). It stops if a bar has the wrong number of beats, a bar starts on a note outside its chord, or the song doesn't end on its home note. It never changes the five original songs' sounds.
- Each new instrument has three recorded notes. The game plays them slightly faster or slower to make the other notes.
- Full songs load only when they are needed. The new sounds add about 2.2 MB to the download.
- **To add a song:** add it to the JSON file, run the tool, open the project in Godot and run the tests. Keep the songs in level order.

**Songs don't affect difficulty.** `data/levels/rhythm.json` is unchanged, so every level has the same notes, timing, goal and stars.

## Also changed
- **Two notes at once:** they used the next two notes of the melody, which could clash and made the tune skip ahead. Now one plays the melody and the other plays a note that goes with it. The melody moves on once for each beat.
- **Play Song Again** added another copy of the song with every tap. Now only one plays.
- The results screen announces the next song the first time its previous level is cleared.
- There is less space around the divider above the notes, so long song names fit.

## Checks
- All 24 checks in `tests/phase_63_test.gd` pass. It has a line in `RUN_TESTS.bat`. It checks all 50 levels' notes, timing and goals, every song and sound, all 133 pairs of notes played together, text width, sound off, and the announcements.
- Every instrument note was measured as in tune. In all 15 full songs, the melody was the loudest note in its range at all 32 notes. No song clips, and they are about as loud as the original five.
- **Measurements can't tell whether the songs are fun to play or nice to listen to.** Listen to them, and play them on a real phone.
