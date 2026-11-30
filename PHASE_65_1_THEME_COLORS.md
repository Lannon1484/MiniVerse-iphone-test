# Phase 65.1: themes with more than one color

Playtest feedback: Coral Kingdom looks good because it isn't all one color. In most of the other themes, the cards, buttons, borders and background were shades of one color, so the menu looked washed out.

## What changed
- **18 themes have new colors.** Their borders, Play buttons and selected tabs are now clearly different colors from their cards. In most of them, the background and ordinary buttons are too. **Coral Kingdom and Classic haven't changed.**
- **Most scenes use more colors.** Emerald Magic has a white and purple castle and mixed crystals, and Champion Gold has a blue and purple sky, white columns and red banners. Most of the others have new skies and hills. Arcade Master Neon and Cosmic Voyage keep their scenes, because they already mix colors.
- Names, prices, product ids, goals, corner shapes and movement are the same. Players keep their themes and get the new colors.

## Choosing colors for a theme
The colors are in `scripts/theme_looks.gd`. The color of selected tabs and main buttons is in `SHOP_THEMES` in `economy.gd`.
- `trim` (borders), `primary` (Play buttons) and the color in `economy.gd` must each be at least **60 degrees** around the color wheel from `panel` (cards). In 65.0, only Coral Kingdom did this for all three.
- None of those four colors can be nearly gray.
- The theme also can't look too much like another one. The test scores how different each pair is, and the lowest score allowed is 20. The closest pair in 65.0, Challenger Flame and Dragonfire Peak, scored 7.

## Checks
- `tests/phase_65_1_test.gd` has a line in `RUN_TESTS.bat`. It checks these rules, and that Coral Kingdom and Classic keep their main menu colors.
- `phase_64_test.gd` still checks that text is readable in every theme, and `phase_65_test.gd` still checks how every scene is drawn.
