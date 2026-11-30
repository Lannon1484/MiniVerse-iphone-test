# Phase 61.1: Readable disabled buttons and the World Explorer text

## Disabled buttons
- `_button()` in `scripts/main.gd` did not set a background for disabled buttons. Godot used its dark default, but the text colour was still chosen for the button's bright colour. Dark text on a dark background was hard to read.
- All disabled menu buttons that use `_button()` now have light text on a solid dark background. They are flat with a plain border, so they do not look tappable.
- They also stay the same size when they become disabled. The default background had different padding.
- The level picker keeps its own look for locked levels. Buttons that games make themselves are unchanged.

## World Explorer
- The text said "Try all ten mini-games.", but there are 50. It now says "Try 10 different mini-games."
- Only the text changed. It has always needed 10 different games, and the reward is the same.

## Tests
`tests/phase_61_1_test.gd`, with a line in `RUN_TESTS.bat`. It checks the Shop, Profile and background pages in three themes, 11 button colours, the button size, and that World Explorer's text matches the number of games it needs.
