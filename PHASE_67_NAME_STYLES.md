# Phase 67: name styles worth getting

In 66.0 there were seven name styles. Each one was a single pale color, and all but Classic had a small symbol. None of them moved, and Profile's "Current nameplate" didn't show the color. Names only appeared partway down Home and in Profile. Now there are **21**, and each is a full nameplate, including new versions of the original seven.

## What's new
- **Every style is its own nameplate.** It has its own shape, emblem and decorations, with outlined letters that change color.
- **Premium nameplates move.** So does Celestial, the level 50 reward. Lights fade slowly and never flash. Nothing moves when **Reduce Motion** is on.
- **They're seen more.** The nameplate is now on the results screen after every game, as well as on Home and in Profile. Next Level can still be seen there without scrolling.
- **Names always fit.** The plate is as long as the name needs. If there isn't enough room, the name gets smaller. Shop and Profile cards are full width, so long names are easy to read.
- **Name styles are in the Shop**, with their own tab. Premium ones also have their own section in the Store, and the Supporter Pack shows Golden. They're all still in Profile > Customize > Name Styles too.
- **Preview.** Every style has a **Preview** button, except the one in use. It shows the player's own name, large and beside their avatar. Previews never unlock, equip or save anything. Back keeps your place, and so do Buy and Equip. The Shop tab does too, or the Profile tab if the preview was opened from Profile. Golden's button opens the Supporter Pack instead.
- **The main Shop page** now has six smaller tiles, so **the Store button can be seen without scrolling**. The Banners tile opens Banners in Profile.

## The name styles
| How to get it | Name styles |
|---|---|
| Free | Classic, Sky Blue, Rose |
| Coins | Mint (250), **Bubblegum (350)**, **Woodland Sign (450)**, **Pixel Quest (600)**, **Comic Hero (800)**, **Frozen (1,000)** |
| Earned | Royal (level 5), Legend (level 10), **Explorer's Map (clear 30 levels)**, **Star Medal (claim 25 game achievements)**, **Victory Banner (clear 100 levels)**, **Celestial (level 50, moves)** |
| Real money | Golden (in the Supporter Pack, now moves); **Dragon's Roar ($1.99)**; **Inferno, Rainbow Wave, Neon Sign, Enchanted Garden ($0.99 each)** |

New ones are in bold. The earlier ones keep their ids, prices and goals. Prices are test prices, and **no real money can be charged yet**. Players keep every style they have, with its new look. Anyone who has already reached a goal gets its style when they open the game. Earned styles are now saved and announced, so a player who already had Royal or Legend may see a message about it once.

There are now 33 products. Buying every coin name style costs 3,450 coins (it was 250).

## How it works
- **`scripts/name_art.gd`** draws every nameplate, at any size, with no picture files. `make(id, name, tall, can_move, in_middle)` makes one. It's 64 units tall, and as long as the name needs. In `main.gd`, use `_nameplate()`.
- **`scripts/name_ink.gdshader`** colors the letters and makes them wave. Only its values change as they move, so the letters aren't drawn again.
- **`scripts/drawn_look.gd`** has the clock and drawing tools that frames and nameplates share. They used to be in `frame_art.gd`. The frames look exactly the same as before: I compared pictures of all 20, and every pixel matched.
- **Letters use memory.** Godot keeps a copy of them for each weight, slant and size, so there are only three weights and one slant. `_arrange()` works out the size for a long name. Never find it by trying one size after another.
- `_open_preview()` starts a preview page that can be opened from the Shop or Profile. A preview from Profile goes back to whichever page it was opened from.
- **To add a name style:** add it to `NAME_STYLES` in `economy.gd` and to `LOOKS` in `name_art.gd`. Then write its drawing function, and add a line for it in `_draw()`. A premium style also needs a product, and must move. Never rename a product id once it has been sold. Shapes must never cross over themselves, whatever the length of the name. Run the tests, and update the product count in `monetization_test.gd`.

## Checks
- `tests/phase_67_test.gd` has a line in `RUN_TESTS.bat`. It checks the list, where nameplates appear, how names of five lengths fit at three sizes, the Shop and Store, previews from each page, buying, earning, Reduce Motion and older saves.
- It checks that every color the letters can be has a contrast of at least 4.5 with its plate. Comic Hero and Bubblegum failed at first, so their plates are now darker. It doesn't check the white shine on Golden and Dragon's Roar. Their plates are dark, so the shine only makes the letters stand out more.
- It also draws every moving nameplate at 100 moments for each of five names. Like the avatar and frame tests, it draws one broken shape on purpose. **Three "triangulation failed" messages are now expected in all.**
- Opening Profile's Name Styles page used to leave an unused Preview button in memory each time, in an early version of this update. The test now checks for that.
- `phase_61_test.gd` now checks names on nameplates instead of plain text. `phase_61_1_test.gd` also checks that text can be read on the Shop's Names page. Other older tests were updated for the six tiles, the new Preview buttons and the product count.
- How smoothly the nameplates move hasn't been tested on a real phone.
