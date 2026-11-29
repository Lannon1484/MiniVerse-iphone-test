# Phase 59.7: Visual fixes from the full playtest

Goals, levels, physics, timing, scoring and stars are unchanged. Some boards and buttons are bigger, so they are easier to tap.

## Wrong information
- **Results:** the 23 puzzle games no longer show a made-up goal, such as "GOAL 5" or "10000% of level goal". They show only the score. `ResultsRules.has_goal_meter()` checks the game registry, so new puzzles are covered too.
- **Neon Snake:** the status bar shows stars against the star goal (3 / 31) instead of points beside it. The results screen still uses points, which is correct: its goal is the number of points those stars are worth.
- **Neon Snake:** the star that was just eaten is no longer drawn when it is too small, which caused a drawing error.
- **Echo Tiles:** the reverse instructions now read properly.

## Overlaps and misplaced art
- **Sky Hopper, Fruit Catch, Rune Runner, Neon Dodge and Rhythm Rush:** objects stay inside the play area.
- **Cannon Cove:** the sea and sky reach both edges, so ships are always on the water. It also has a sun, clouds and waves.
- **Lantern Lift:** the gate counter has a dark label, so pillars cannot hide it.
- **Paint Flood:** the board leaves room for the counters.
- **Crystal Slicer:** score messages move apart.
- **Claw Grab:** values are on labels below the prizes, joined by lines, and never overlap.
- **Meadow Golf:** walls that touch look like one wall.

## Buttons
- **Perfect Stack and Rune Squares:** labels keep their colour. Tapping a button focuses it, and Godot's focused text is white by default. Use `FantasyObjects.set_text_color()` for buttons with dark text.
- **Shared blue buttons and Fruit Catch:** the highlight colour is darker, so the white labels are easier to read.
- **Rhythm Rush:** each lane button is the colour of its lane, with large dark text.
- **Flash Count:** number buttons are solid, even while waiting.
- **Bubble Burst:** launch buttons are taller.

## Size and visibility
- **Flash Count:** a plain background replaces the specks that looked like dots to count.
- **Color Blend:** much bigger swatches and mixing dots, on a panel.
- **Dice Quest:** the top, north and east numbers are bigger and have their own colours.
- **Block Fit, Rune Squares and Number Trail:** clear squares on a solid panel. Rune Squares is bigger, and Number Trail's numbers are brighter.
- **Sky Hopper:** a bigger play area with darker sides. It is still narrow, because its shape is part of the physics.
- **Gem Blocks, Whack-a-Mole, Tile Slide and Lane Defender:** bigger boards in space that was empty.
- **Mirror Maze:** thicker mirrors. **Gate Sorter:** a wider belt with rails. **Fast Fingers:** the background is cropped instead of stretched.

## Not changed
- Plain art in Meteor Mender, Gate Sorter, Lane Defender and Meadow Golf needs new artwork. So does the soft Fast Fingers background picture.
- Crystal Slicer's gaps between waves and Meteor Mender's empty moments are part of their timing.
- Memory Match's early levels still have empty space below the cards.

## Tests
`tests/phase_59_7_test.gd`, with a line in `RUN_TESTS.bat`. It checks every button state in all 50 games at levels 1 and 45, and every level of Paint Flood, Rune Squares, Color Blend and Claw Grab.
