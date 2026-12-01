# Phase 69: banner decorations worth getting

In 68.0 there were 11 banner decorations. Apart from None, each one was a pair of text symbols in a dark box, in the banner's top right corner. Even Diamonds, which costs $0.99, was only "◆ ◆". None of them moved or had a preview, and they weren't in the Shop. Now there are **21**: None and 20 drawn decorations, including new versions of the original ten.

## What's new
- **Every decoration is drawn** around the edges and corners of the banner, such as icicles, cobwebs or a dragon. They stay near the edges, so the banner's picture can still be seen, and they fit every banner. The dark box is gone.
- **They're part of the player's banner** on Home, in Profile and on the results screen. They go over the banner's picture, and behind the avatar and nameplate.
- **Premium decorations move.** So does Achievement Crown, the reward for claiming all 200 game achievements. Lights fade slowly and never flash.
- **Decorations are in the Shop**, with their own tab, called Decor. There are now seven tabs, four to a row. The main Shop page has a wide Banner Decorations button, so **the Store button can still be seen without scrolling**. Premium decorations also have their own section in the Store. They're all still in Profile > Customize > Decorations too.
- **They're shown on the player's own banner** in the Shop, the Store and Profile. The banner stays still there, so the decoration stands out and there's less to draw.
- **Preview.** Every decoration has a **Preview** button, except the one in use. It shows the decoration on the player's banner, with their avatar and nameplate, then on two other banners. Previews never unlock, equip or save anything. Back keeps your place, and so do Buy and Equip. The Shop tab does too, or the Profile tab if the preview was opened from Profile.
- **Animated Banner** in Settings also stops the decoration on the player's own banner. Decorations in the Shop and in previews still move. **Reduce Motion** stops all of them.

## The decorations
| How to get it | Decorations |
|---|---|
| Free | None, Sparkles, Hearts |
| Coins | **Flower Garland (250)**, Royal Crown (350), **Seashells (450)**, **Sweet Treats (600)**, **Friendly Spider (800)**, **Icicles (1,000)** |
| Earned | Champion Stars (level 5), Victory Laurel (level 10), Master Flame (clear 40 levels), Master Gem (clear 150), Achievement Star (claim 25 game achievements), Achievement Crown (claim all 200, now moves) |
| Real money | **Dragon Guard ($1.99)**; Diamonds, which now moves, **Playful Kitten, Fairy Lights, Butterflies and Cherry Blossom ($0.99 each)** |

New decorations are in bold. The earlier ones keep their ids, prices and goals, and Diamonds keeps its product id. Prices are test prices, and **no real money can be charged yet**. Players keep every decoration they have, with its new look.

Earned decorations are now saved and announced. All six could be earned before 69.0 (`EARLIER_EARNED_DECORATIONS`), so they're added to older saves without a message.

There are now 43 products. Buying every coin decoration costs 3,450 coins (it was 350).

## How it works
- **`scripts/decor_art.gd`** draws every decoration, at any size, with no picture files. `make(id, can_move)` makes one, which then fills the banner it's put on. Like a banner, it's 100 units tall and `w` units long. It uses the clock and drawing tools in `drawn_look.gd`.
- `_corner(number)` gives a corner, starting at the top left and going clockwise. In each one, x and y go towards the middle of the banner. `_loop_spot()` gives a place on the loops that hang along the top.
- Decorations are drawn with dark outlines, so they stand out on both light and dark banners. They can't go outside the banner.
- Moving ones are drawn again about 30 times a second, only while they can be seen. The banner under one isn't drawn again unless it moves too.
- In `main.gd`, `_player_banner()` has a place for a decoration's id. `_decoration_sample()` makes one for lists. `decoration_preview_page()` is the preview.
- The text symbols, `_banner_decoration_symbol()` and `_decorated_banner_title()` are gone.
- **To add a decoration:** add it to `BANNER_DECORATIONS` in `economy.gd` and to `LIVING` in `decor_art.gd`. Then write its drawing function, and add a line for it in `_draw()`. Keep it near the edges, and check it on a light banner and a dark one. A premium decoration also needs a product, and must move. Never rename a product id once it has been sold. Shapes must never cross over themselves, whatever the banner's length. Run the tests, and update the counts of decorations and products.

## Checks
- `tests/phase_69_test.gd` has a line in `RUN_TESTS.bat`. It checks the list, where decorations appear and what's in front of them, the Shop and Store, previews from each page, buying, earning at exactly the right moment, Settings and older saves.
- It also draws every moving decoration at 100 moments, in each of four shapes. Like the other drawing tests, it draws one broken shape on purpose. **Five "triangulation failed" messages are now expected in all.**
- `phase_61_1_test.gd` also checks disabled buttons on the Shop's decorations page. Other older tests were updated for the drawn decorations, the banners shown under them in the Store, and the new counts.
- How smoothly decorations move hasn't been tested on a real phone, especially with a moving banner, frame, avatar and nameplate all at once.
