# Phase 72.3: swiping scrolls instead of opening games

On a phone, the Games page was very hard to scroll. Most of each game card is buttons: the picture opens the game's page, then there are the heart and PLAY. A swipe that started on any of them opened the game.

## Why
The menus scroll with the finger (`_input` in `main.gd`). Godot turns a touch into a pretend mouse, and a button fires when the mouse is let go over it. The page moved with the finger, so when the finger lifted, it was still over the button it started on, and the button fired. The same happened on every menu, such as Home's GAMES, SPOILS and SHOP buttons.

## What changed
- **Once a finger moves more than `TAP_SLOP` (16 game pixels, about 8 points on an iPhone), the touch is a scroll.** The pretend mouse is moved far away from the button once, and the pretend mouse's moves are ignored until the finger lifts. So the button sees the finger leave, and doesn't fire.
- Taps still work, even if the finger wobbles a little. A computer's mouse is unaffected.
- In games, nothing changes: menus scroll this way, but games handle touches themselves.

## Checks
- `tests/phase_72_3_test.gd` has a line in `RUN_TESTS.bat`. It sends pretend finger touches through Godot's input, like a phone. A swipe up or down from a game's picture or PLAY scrolls and opens nothing, a swipe over Home's buttons opens nothing, and taps, small wobbles and mouse clicks still work. On 72.2, it fails 4 of its checks.
