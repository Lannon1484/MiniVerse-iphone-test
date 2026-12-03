# Phase 73.2: the Shop's back button stays on screen

The back buttons on Shop pages were at the bottom, and some of those pages are long. Now, on every Shop page except the Shop's front page, the back button sits just under the header and doesn't scroll away.

## What changed
- `_shell()` adds a strip under the header, `pinned_bar`, outside the part that scrolls. It's hidden unless a page puts a button in it with `_pin_back()`.
- **BACK TO SHOP** on every category page (Themes, Avatars, Effects, Frames, Names, Banners, Decorations, Backgrounds) and on the store is pinned there, instead of at the bottom of the page.
- **BACK** on previews opened from the Shop is pinned there too. Previews opened from Profile or Settings keep BACK in the page, as before.
- The Shop's front page has no back button, and no other page uses the strip.

## Checks
- `tests/phase_73_2_test.gd` has a line in `RUN_TESTS.bat`. On every category page and the store, it scrolls to the bottom and checks that BACK TO SHOP is still on screen under the header, with no second one in the page. It also checks that BACK TO SHOP still goes back, previews from the Shop and Profile, and that other pages don't show the strip.
- Tests that pressed these back buttons now look for them in the strip: `shop_screen_test.gd`, `phase_65_test.gd`, `phase_65_2_test.gd` and `phase_66_test.gd` to `phase_71_test.gd`.
