# Phase 59.5: NLan Mobile Studios splash

## New
- **Loading image:** `assets/branding/nlan_boot.png` replaces Godot's logo while the game loads (`boot_splash` in `project.godot`). It shows only the emblem, in the same place and on the same colour as the first frame of the splash.
- **Splash:** `scripts/NLandragonIntro.gd` shows a purple and pink sky with twinkling stars, then the emblem bounces with a burst of sparkles, the studio name appears, and a gleam crosses the emblem. The splash still lasts 4.4 seconds, including the fade out, and then opens the main screen. Skip and the keyboard work as before.
- **Reduce Motion:** the splash reads this setting from the save and only fades in and out when it is on. It never writes to the save.
- The scene and script keep their old file names, so nothing else has to change.

## Artwork
`assets/branding/nlan_emblem.png` is the supplied emblem, trimmed and resized to 880x880. Faint specks outside the ring were removed, and the solid areas are now fully solid. The artwork was not redrawn.

If the emblem's place or the background colour changes in the script, change the loading image or `boot_splash/bg_color` too.

## Not changed
- The app icon is still `Dragon_Emblem.png`.
- Settings > About and Credits still say NLandragon Studios.

## Tests
`tests/phase_59_5_test.gd`, with a line in `RUN_TESTS.bat`: the name, the match between the loading image and the splash, opening the game automatically and with Skip, Reduce Motion, and damaged saves.
