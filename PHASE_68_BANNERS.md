# Phase 68: banners worth getting

In 67.0 there were 13 banners. Each one was a plain box of color with its name on it. None had a picture, moved or had a preview, and the Shop's Banners tile opened Profile instead. Now there are **24**, and each is a full scene, including new versions of the original 13.

## What's new
- **Every banner is its own picture**, such as a pirate ship, a steam train or a castle in the sky.
- **Your avatar, frame, nameplate and banner decoration are on the banner**, so everything you've chosen is shown together.
- **Premium banners move.** So does Sky Kingdom, the reward for clearing 150 levels. Lights fade slowly and never flash.
- **They're seen more.** The banner is at the top of the Home card and the Profile card, and is now on the results screen after every game. There, the avatar still reacts on the banner, and the stars are below it. Next Level can still be seen without scrolling.
- **Banners are in the Shop**, with their own tab. The tabs are now in two rows of three, so they all fit. Premium banners also have their own section in the Store, and the Supporter Pack shows its banner. They're all still in Profile > Customize > Banners too.
- **Preview.** Every banner has a **Preview** button, except the one in use. It shows the banner with the player's avatar and nameplate on it, then the whole picture. Previews never unlock, equip or save anything. Back keeps your place, and so do Buy and Equip. The Shop tab does too, or the Profile tab if the preview was opened from Profile. The Supporter banner's button opens the Supporter Pack instead.
- **Animated Banner** in Settings now also stops the player's own banner from moving. Banners in the Shop and in previews still move. **Reduce Motion** stops all of them.
- **Home's Edit banner and Decor buttons** are larger. The Home card is a darker version of the banner's color, so its text is easier to read.
- **Banner decorations** work as before. They're now in the top right corner of the banner, and the banner's name is no longer shown on Home.

## The banners
| How to get it | Banners |
|---|---|
| Free | Starlight, Aurora, Royal Purple, Ember |
| Coins | Prism (250), **Balloon Skies (350)**, **Sunflower Farm (450)**, **Pirate Cove (600)**, **Mountain Railway (800)**, **Moonlit Manor (1,000)** |
| Earned | Explorer (level 5), Legend (level 10), Bronze Master (clear 15 levels), Diamond Master (clear 80), Grand Champion (clear 120), **Sky Kingdom (clear 150, moves)**, Achievement Hunter (claim 10 game achievements), Achievement Legend (claim 75) |
| Real money | Supporter (in the Supporter Pack, now moves); **Dragon's Hoard ($2.99)**; **Whale Song, Rocket Voyage, Carnival Night, Neon Racer ($1.99 each)** |

New banners are in bold. The earlier ones keep their ids, prices and goals. Prices are test prices, and **no real money can be charged yet**. Players keep every banner they have, with its new look. Anyone who has already cleared 150 levels gets Sky Kingdom when they open the game.

Earned banners are now saved and announced. The seven that could be earned before 68.0 (`EARLIER_EARNED_BANNERS`) are added to older saves without a message, because players already had them.

There are now 38 products. Buying every coin banner costs 3,450 coins (it was 250).

## How it works
- **`scripts/banner_art.gd`** draws every banner, at any size, with no picture files. `make(id, tall, can_move)` makes one. It's 100 units tall, and its length in units (`w`) depends on its shape. It uses the clock and drawing tools in `drawn_look.gd`.
- **Where things go:** the avatar covers the first 90 units, and the nameplate covers the bottom of the rest. The main picture goes to the right of the avatar, from about 5 to 66 units down. Decorations cover the top right corner.
- **Moving banners have three layers:** "back", "live" and "front". Only the live layer is drawn again as it moves, about 30 times a second, and only while it can be seen. In a drawing function, `_on()` says which layer is being drawn. A still banner draws them all at once.
- `_spread()` and `_down()` scatter things such as stars. They look random, but are always the same and never line up.
- In `main.gd`, `_player_banner()` makes a banner with the avatar, nameplate and decoration on it. `_banner_sample()` makes one with nothing on it, for lists. `banner_preview_page()` is the preview.
- **To add a banner:** add it to `PROFILE_BANNERS` in `economy.gd` and to `LOOKS` in `banner_art.gd`. Then write its drawing function, and add a line for it in `_scene()`. Its "color" is for the cards behind it, and must be dark enough for the test. A premium banner also needs a product, and must move. Never rename a product id once it has been sold. Shapes must never cross over themselves, whatever the banner's length. Run the tests, and update the counts of banners and products.

## Checks
- `tests/phase_68_test.gd` has a line in `RUN_TESTS.bat`. It checks the list, where banners appear and what's on them, the Shop and Store, previews from each page, buying, earning at exactly the right moment, Settings and older saves.
- It checks that the text and buttons on the Home card have a contrast of at least 4.5 with every banner. Badges were as low as 4.1 at first, so the card is now darker.
- It also draws every moving banner at 100 moments, in each of four shapes. Like the avatar, frame and nameplate tests, it draws one broken shape on purpose. **Four "triangulation failed" messages are now expected in all.**
- `phase_61_1_test.gd` also checks disabled buttons on the Shop's Banners page. Other older tests were updated for the Banners tile, the two rows of Shop tabs and the product count.
- How smoothly the banners move hasn't been tested on a real phone.
