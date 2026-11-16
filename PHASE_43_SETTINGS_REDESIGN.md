# Phase 43 - Settings redesign

## The settings, and why these
**General** - Sound effects (existing), **Volume** (new: - / + in 10% steps on the Master audio bus, so it covers every game),
**Haptics** (new: a short vibration on button taps and on wins; phones/tablets only), **Reduce motion** (new: no confetti,
no gameplay sparkles, the avatar banner stays still), How to play (tutorial picker).
**Look** - Menu background, background glow, compact menus, animated banner, header tagline (all existing), shortcuts to Shop / Profile.
**Data** - Reset one game (now with a confirmation), reset all levels, erase everything.
**About** - Version, studio, Privacy Policy and Terms of Service buttons, credits.

All new settings are saved (`master_volume`, `haptics_enabled`, `reduce_motion`) and survive "Erase everything".

## Judgement calls
- Not added, because nothing in the game would back them yet: music volume (there is no music), notifications, language,
  restore purchases, cloud save. Add them in the phase that builds the feature.
- Not added on purpose: a 30 FPS battery mode, since some games may count frames; audit first.
- Privacy Policy / Terms: set `PRIVACY_URL` and `TERMS_URL` at the top of main.gd before release. While empty the button
  shows "The link will be added before release." Stores require these.
- Android: Input.vibrate_handheld needs the VIBRATE permission ticked in the export preset.

## Fixes
- The game pickers (tutorials, reset one) were one button per game; they are now a paged 2-column picture grid (works at 50 games).
- "Erase local progress" left favorites, collection and mastery claims, cosmetics, weekly/daily progress and your name behind.
  It now clears all of them (settings are kept).
- Confirmation texts no longer say "ten games".

## Files
`scripts/settings_rules.gd`, `scripts/main.gd`, `tools/gen_art_settings.py` (banner), `tests/settings_screen_test.gd` (RUN_TESTS: `settings_screen`).

## Bug fixed after the first test run
`SettingsRules.tab_for("look")` fell through to "general", so the Look tab showed the General page. Fixed, and the rules test now covers all four tabs.

## Not verified
Nothing was run in Godot (static check + image mocks). Haptics and real volume can only be judged on a device.
