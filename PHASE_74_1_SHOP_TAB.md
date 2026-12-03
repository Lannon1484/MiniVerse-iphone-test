# Phase 74.1: the Shop tab opens the Shop's front page

Tapping Shop along the bottom now always opens the Shop's front page, at the top: from a category page, a Store page, a preview, another tab, or the front page itself.

Before, it went back to the last Shop page and the place on it (from 65.2). BACK on a preview still goes back to your place on the page you came from.

## What changed
- `_bottom_navigation()` in `main.gd`: the Shop tab calls `_open_shop_category("home", 0)`.

## Checks
- `tests/phase_74_1_test.gd` has a line in `RUN_TESTS.bat`. It taps the Shop tab from every Shop and Store page, a preview, another tab and the front page, and checks that the front page opens at the top.
- `phase_65_2_test.gd` and `phase_66_test.gd` to `phase_71_test.gd` expected the Shop tab to keep your place. They now expect the front page. BACK still keeps your place.
