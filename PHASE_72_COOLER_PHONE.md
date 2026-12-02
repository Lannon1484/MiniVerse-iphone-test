# Phase 72: a cooler phone

After 71.0, the game made an iPhone hot. The menus were the problem, not the games.

## What was wrong
- **The whole screen was drawn 60 times a second, all the time**, even on pages where nothing moved and with Reduce Motion on. Godot draws every frame unless it's told to only draw when something changes.
- **The gold glow around your card on Home** was a looping tween. It changed the card on every frame, so Home could never rest.
- **Moving looks each kept their own 30-a-second timer.** Avatars, banners, decorations, name styles, backgrounds and theme scenes took turns, so with a few of them on screen, something changed on almost every frame.
- **An iPhone shows the game at 3× sharpness**, so it draws 9 pixels for every 1.

## What changed
- **The screen is only drawn again when something on it has changed** (`OS.low_processor_usage_mode`, turned on by `RedrawClock.calm_screen()` at the start of `main.gd`). It's left off in the test runner, which draws nothing.
- **One clock for everything that moves** (`scripts/redraw_clock.gd`). `RedrawClock.due()` says "now" about 30 times a second, and gives everyone the same answer during a frame, so moving looks are redrawn together. `drawn_look.gd`, `avatar_art.gd` and `theme_scene.gd` use it. Movement still depends only on the time, so it looks the same.
- **The glow on Home** (`scripts/border_glow.gd`) now changes 15 times a second, only while the card can be seen. It still glows slowly between a little darker and a little lighter gold, every 4.4 seconds. Animated Banner and Reduce Motion still turn it off.
- **At most 2× sharpness on the web.** `html/head_include` in `export_presets.cfg` caps `devicePixelRatio` at 2, which draws less than half as many pixels on an iPhone. Text should still look sharp.
- **Sparkles in games** are now cleared once the last one fades. Before, the last dots could be left on screen.

## Measured
In the game on this computer, at phone shape:

| Page | Before (screens drawn a second, draw calls a second) | After |
|---|---|---|
| Settings, Games, Earn, Profile, results | 60, up to 38,000 | **0, 0** while nothing moves |
| Home, no premium looks | 60, 35,000 | 15, 8,800 |
| Home, premium avatar, banner, decoration, name style and moving background | 60, 118,000 | 30, 60,000 |
| Anything with Reduce Motion on | 60, up to 120,000 | **0, 0** |

On top of that, the 2× cap means each screen on an iPhone has less than half as many pixels. All 50 games draw nothing while they wait for you, as before.

## Checks
- `tests/phase_72_test.gd` has a line in `RUN_TESTS.bat`. It checks that the clock says "now" about 30 times a second with the same answer for everyone, that every moving look on Home is redrawn only on the clock's frames and at most 30 times a second, the glow (still there, no tween, 15 times a second, stops when the card can't be seen, still turned off by Animated Banner), that nothing redraws itself with Reduce Motion on, and that sparkles are cleared.
- How hot the phone gets hasn't been measured on a real phone.
