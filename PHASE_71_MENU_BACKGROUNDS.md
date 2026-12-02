# Phase 71: menu backgrounds worth getting

In 70.0 there were nine menu backgrounds. Each one only tinted the theme's scene a different color. They were only in Settings, with no preview, and the cards over them were solid, so the tint was mostly hidden. Now there are **23**, and each adds its own scenery, including new versions of the original nine.

## What's new
- **Every background has its own scenery**, over the theme's scene and the background's color: stars, a spiral galaxy, a ringed planet, northern lights, runes, jellyfish and more. Midnight still shows the theme as it is.
- **Cards are see-through with a background on**, so it shows on every page. How see-through depends on the theme: dark themes such as Classic and Cosmic Voyage are 70% solid, and light ones such as Ocean Breeze stay over 90% solid. `FantasyTheme.see_through()` picks the most see-through value at which text is still easy to read. Buttons stay solid.
- **Premium backgrounds move.** So does Wormhole, the hardest one to earn. Lights fade slowly and never flash. Backgrounds stay still in games, on the results screen, like theme scenes, and when **Reduce Motion** is on.
- **Backgrounds are in the Shop**, with their own tab, as the eighth category. The main Shop page now has two buttons side by side, Banner Decor and Backgrounds, so **the Store button can still be seen without scrolling**. Premium backgrounds have their own section in the Store. They're all still in Settings > Look > Menu Background, which now has the same cards.
- **Preview.** Every background has a **Preview** button, except the one in use. The whole preview page uses it, so you see it behind real menus, with your banner. Previews never unlock, equip or save anything. Back keeps your place, and so do Buy and Equip, whether the preview was opened from the Shop, the Store or Settings.

## The backgrounds
| How to get it | Backgrounds |
|---|---|
| Free | Midnight, Nebula, Deep Ocean, Enchanted Forest, Sunset Arcade |
| Coins | **Starfield (250)**, Galaxy (300), **Candy Clouds (450)**, **Neon Grid (600)**, **Cherry Petals (800)**, **Ancient Runes (1,000)** |
| Earned | Frost (level 5), Golden Hour (level 10), **Constellations (claim 10 game achievements)**, **Planet Rings (clear 40 levels)**, **Northern Lights (clear 80 levels)**, **Wormhole (claim 100, moves)** |
| Real money | **Warp Speed ($1.99)**; Lava, which now moves, **Neon Rain, Firefly Night, Snow Globe, Jellyfish Drift ($0.99 each)** |

New backgrounds are in bold. The earlier ones keep their ids, colors, prices and goals, and Lava keeps its product id. Prices are test prices, and **no real money can be charged yet**. Players keep every background they have, with its new look.

Earned backgrounds are now saved and announced. Frost and Golden Hour could be earned before 71.0 (`EARLIER_EARNED_BACKGROUNDS`), so they're added to older saves without a message.

There are now 54 products. Buying every coin background costs 3,400 coins (it was 300).

## How it works
- **`scripts/backdrop_art.gd`** draws every background, at any size, with no picture files. `make(id, can_move)` makes one. Like an effect, a unit is a hundredth of the square root of the area, so it looks the same on a phone and in a small box. Nothing in it is brighter than about half strength, because text sits on it in places.
- In `main.gd`, `_shell()` adds it behind the menus as `MenuBackground`, after the background's color. `_background_id()` is the one being previewed, or the one in use. `_background_sample()` makes one for lists, over a plain dark base so it's easy to see. `background_preview_page()` is the preview.
- `settings_place` is how far down the Settings page was when a preview was opened from it, like `profile_place`.
- **To add a background:** add it to `MENU_BACKGROUNDS` in `economy.gd` and to `LIVING` in `backdrop_art.gd`. Then write its drawing function, and add a line for it in `_draw()`. Its "color" tints the scene, and must be dark enough for the tests. Keep the scenery faint. A premium background also needs a product, and must move. Never rename a product id once it has been sold. Run the tests, and update the counts of backgrounds and products.

## Checks
- `tests/phase_71_test.gd` has a line in `RUN_TESTS.bat`. It checks the list, that the background fills the screen behind the menus on every page, stays still in games, the Shop, Store and Settings, previews from each of them, buying, earning at exactly the right moment and older saves.
- **Readability:** for every theme and background, it imagines the worst case behind a card (the brightest part of the theme's scene, the background's color, then a bright part of its scenery) and checks that the lightest text on every kind of card still has a contrast of at least 4.5. At first one value for every theme failed (as low as 3.0), so each theme now gets its own.
- It also draws every moving background at 100 moments, in each of four shapes. Like the other drawing tests, it draws one broken shape on purpose. **Seven "triangulation failed" messages are now expected in all.**
- `phase_61_1_test.gd` also checks disabled buttons on the Shop's backgrounds page. `monetization_test.gd` has the new product count.
- How smoothly backgrounds move, and how see-through cards look, haven't been tested on a real phone.
