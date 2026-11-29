# Phase 59.9: Bigger text on phones

The 720-wide layout is shown about 366 points wide in Safari on the test iPhone, about half size. Text at size 12-17 was only about 6-9 points there. Apple recommends at least 11.

## Changed
- **Text size:** `scripts/text_size.gd` sets the size of labels and buttons. `TextSize.px()` turns sizes up to 17 into 22 (about 11 points on that iPhone), keeps larger sizes in order, and leaves 30 and up alone. Labels and buttons that don't set a size use 22. **Use `TextSize.px()` for new labels and buttons.** To make everything bigger, raise `MIN`, then run the 59.9 test to see what no longer fits.
- **Tutorials:** the card is 620 wide (it was 290), and its instructions are size 30 (they were 17). Dice Quest's text now explains the red, blue and green sides.
- **Pause menu:** 480 wide (it was 290), with larger buttons.
- **Game instructions:** brighter, with space from the frame. The newer games, Neon Snake, Sky Hopper, Memory Match and Number Merge no longer repeat their title, because the bar above already shows it.
- **Counters in the newer games:** `_status()` uses the new sizes and fits the text to the play area's width. Wide gaps shrink before the letters do.
- **Smaller fixes:** Perfect Stack's NEXT label, Lantern Lift's TAP TO FLY and gate counter, space below Number Trail's board, and a shorter Rune Runner instruction.

## Play areas
Bigger text would have made some play areas smaller, which can change how hard a game is. `TEXT_ROOM` in `main.gd` gives six older games extra height from empty space. The height-sensitive play areas checked at level 45 are within 20 px of 59.8. Goals, speeds, physics and scoring are unchanged.

## Not changed
- Text inside pictures, such as the small captions on game banners.
- Numbers drawn on game pieces, which grow and shrink with the piece.

## Tests
`tests/phase_59_9_test.gd`, with a line in `RUN_TESTS.bat`: text sizes in the main menus and every game, every page of all 50 tutorials, the pause menu, controls hidden behind the bottom menu, and play-area heights.
