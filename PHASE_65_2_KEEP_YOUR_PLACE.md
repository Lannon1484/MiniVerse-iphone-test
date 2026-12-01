# Phase 65.2: the Shop keeps your place

Playtest feedback: every button in the Shop jumped back to the top, which was frustrating when previewing several themes.

The Shop rebuilt its page from the top after almost every tap. After a preview, only its **Back** button returned to the right place. It was partly hidden on a phone, so it was easy to tap the **Shop** tab instead, which went to the top.

## What changed
- **The Shop and Store keep your place** after you preview, buy, equip, cancel a purchase, watch an ad or restore purchases. They also keep it when you visit another tab and come back.
- **Previews:** Back and the Shop tab both return to the item you were looking at. Back is now right under the Buy or Equip button, so you don't need to scroll to reach it.
- **Tabs and filters** in the Shop stay where you tapped them.
- **Messages** such as "Equipped!" and "You were not charged" used to be at the top of the page. Now they pop up near the top of the screen, wherever you've scrolled to. They go away after a few seconds and never block taps.
- **See Supporter Pack** goes straight to the pack.
- **Other pages:** frames, name styles, decorations, banners, backgrounds, badges, titles and the showcase keep your place too.

These still open at the top: a category opened from the main Shop page, the Store button, and **Back to Shop**. While the Shop is open, tapping the **Shop** tab goes to the top. During a preview, it goes back to your place instead.

## How it works (`scripts/main.gd`)
- `shop_place` is how far down the Shop was. `_shell()` updates it as the player leaves, but only if the page had finished opening (`shop_place_ready`). Otherwise, tapping quickly would lose the place.
- `shop(place, target)` opens the Shop. A `place` of -1 stays where the player was, and `target` is the name of an item to open it at.
- `_reopen_page(open, notice)` does the same job for the other pages. Use it whenever a button changes something on the page the player is already on.
- `_scroll_back()` hides the page for a few frames until it has its full height, so its top doesn't flash first.
- `_toast(text)` shows a message.

## Checks
`tests/phase_65_2_test.gd` has a line in `RUN_TESTS.bat`. In the Shop, Store and showcase, it presses the real buttons from partway down the page. On the other pages, it makes the same change that the button makes. It also checks that the page is never seen jumping, and that messages can be seen. `shop_screen_test.gd` now looks for messages on the whole screen.
