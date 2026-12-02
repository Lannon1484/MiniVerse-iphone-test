# Phase 70: victory effects worth getting

In 69.0 there were four victory effects. Each one was a single simple shape that fell for about 3 seconds after a win: squares, stars, circles or hearts. In the Shop they were small fixed pictures, and they had no preview. Now there are **20**, and each is its own animation, including new versions of the original four.

## What's new
- **Every effect is its own show.** Balloons float up, gems fall and bounce, coins burst out of a fountain, and party poppers shoot streamers. The premium ones are the biggest shows: fireworks, a dragon flying past, rockets blasting off, a unicorn on a rainbow, and a cosmic portal that fits MiniVerse's space theme.
- **They play after every win**, over the whole screen, for about 3.4 seconds. Then they fade out and remove themselves. They're over the page, not part of it, so they never move the buttons, and they never take taps. Characters such as the dragon and unicorn cross the top of the results card, away from the buttons.
- **Nothing flashes.** Bright things, such as fireworks and the supernova, grow and fade smoothly.
- **The Shop plays each one again and again**, in its card. Premium effects also have their own section in the Store, with a larger sample.
- **Preview.** Every effect has a **Preview** button, except the one in use. It plays the effect over a sample win, with the player's own avatar cheering. Previews never unlock, equip or save anything. Back keeps your place, and so do Buy and Equip. So does the Shop tab.
- **Reduce Motion** still means no effect after a win. In the Shop and previews, it shows one still moment instead.

## The effects
| How to get it | Effects |
|---|---|
| Free | Classic Confetti |
| Coins | **Balloon Party (250)**, **Autumn Leaves (350)**, Starlight Shower (450), **Snowfall (600)**, **Gem Rain (800)**, **Coin Fountain (1,000)** |
| Earned | **Party Poppers (level 15)**, **Shooting Stars (level 30)**, Ocean Bubbles (clear 60 levels), **Trophy Rain (claim 50 game achievements)**, **Rainbow Bridge (clear 120 levels)**, **Supernova (claim all 200)** |
| Real money | **Dragon Flight ($2.99)**; Heart Burst and **Fireworks, Butterfly Flight, Rocket Launch, Rainbow Unicorn, Cosmic Portal ($1.99 each)** |

New effects are in bold. The earlier ones keep their ids, prices and goals, and Heart Burst keeps its product id. Prices are test prices, and **no real money can be charged yet**. Players keep every effect they have, with its new look. Anyone who has already reached a new effect's goal gets it the next time the game saves, with a message saying where to find it.

There are now 49 products. Buying every coin effect costs 3,450 coins (it was 450).

## How it works
- **`scripts/effect_art.gd`** draws every effect, at any size, with no picture files. `make(id, sample, can_move)` makes one. After a win, it plays once and is drawn every frame, so it's as smooth as it can be. As a sample, it plays again and again, and is only drawn about 30 times a second, while it can be seen.
- **Sizes are in units.** A unit is a hundredth of the square root of the area, so an effect looks the same on a phone screen and in a small Shop card. `w` and `h` are the width and height in units, and `t` is how many seconds it has played.
- `_r(k, salt)` gives a number that looks random, but is always the same for the same piece, so an effect looks the same every time.
- In `main.gd`, `_results_page()` adds the effect after a win, as `VictoryEffect`. `_effect_sample()` makes one for lists, and `effect_preview_page()` is the preview.
- `reward_confetti.gd` and the `shop_effect_*.png` pictures aren't used any more.
- **To add an effect:** add it to `SHOP_EFFECTS` in `economy.gd` and to `KINDS` in `effect_art.gd`. Then write its drawing function, and add a line for it in `_draw()`. Check it on a phone-shaped screen and in a Shop card. Keep big characters away from the buttons, and make sure nothing flashes. A premium effect also needs a product. Never rename a product id once it has been sold. Run the tests, and update the counts of effects and products.

## Checks
- `tests/phase_70_test.gd` has a line in `RUN_TESTS.bat`. It checks the list, playing after a win (and not after a loss, or with Reduce Motion on), the fade at the end, the Shop and Store, previews, buying, earning at exactly the right moment and older saves.
- It also draws every effect from start to finish, in four shapes, including its first moments, when shapes are tiny and hardest to draw. That found two problems that are now fixed: Supernova's light rays and Shooting Stars' tails were too small to draw in their first moments. Like the other drawing tests, it draws one broken shape on purpose. **Six "triangulation failed" messages are now expected in all.**
- Older tests were updated for the effects being drawn instead of pictures, and for the product count. Coin Fountain's description doesn't say "coins", because a test doesn't allow coin items to mention coins.
- How smoothly the effects play hasn't been tested on a real phone.
