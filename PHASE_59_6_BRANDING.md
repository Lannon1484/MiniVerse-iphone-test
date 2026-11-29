# Phase 59.6: NLan Mobile Studios everywhere

## Changed
- **App icon:** `assets/branding/nlan_icon.png` is a 1024x1024 close-up of the dragon from the supplied emblem. It has no see-through areas, because iPhones can show those as black, and its corners are square, because phones round them. The artwork was not redrawn: the sky was continued into the corners where the ring would have shown. Web builds make their browser and home-screen icons from this file.
- **Studio name:** Settings > About and Credits now say NLan Mobile Studios.
- **File names:** `NLandragonIntro.tscn` and `NLandragonIntro.gd` are now `NLanIntro.tscn` and `NLanIntro.gd`. Older notes, including `PHASE_59_5_SPLASH.md`, use the old names.

## Not changed
- Notes from earlier phases, which describe the game as it was at the time.
- `assets/branding/Dragon_Emblem.png` is kept as original artwork, but the game no longer uses it. Exports still include it (about 650 KB) because they include every resource, so delete it if you don't need it.

## Tests
`tests/phase_59_6_test.gd`, with a line in `RUN_TESTS.bat`: the icon's file, size and solid background, the studio name in Settings, and a search of the game's files for the old name or icon.
