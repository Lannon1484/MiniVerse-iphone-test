# Phase 73: games for sale

The 10 original games come with the app. The other 40 are for sale: one at a time for coins, or 4 at a time in a pack for real money.

## The rules (`scripts/economy.gd`)
- **Free:** `FREE_GAMES`, the first 10 in the game list: Fast Fingers, Number Merge, Perfect Stack, Memory Match, Whack-a-Mole, Color Sort, Neon Snake, Connect the Dots, Sky Hopper and Rhythm Rush.
- **One game for coins:** `GAME_PRICE`, 500 coins (about 3 active days of coins). Bought on the game's own page.
- **Packs for real money:** 10 packs of 4, $1.99 each, at the end of `PRODUCTS` (ids `games_reflex` to `games_wildcard`). Each of the 40 games is in exactly one pack. They are one-time products like the premium looks, so Restore Purchases brings them back.

| Pack | Games |
|---|---|
| Reflex | Neon Dodge, Fruit Catch, Rune Runner, Crystal Slicer |
| Timing | Forge Master, Pulse Pop, Stop the Clock, Lantern Lift |
| Logic | Lantern Lights, Pipe Flow, Paint Flood, Rune Squares |
| Puzzle | Tile Slide, Bubble Burst, Gem Blocks, Crystal Swap |
| Quick Eye | Echo Tiles, Flash Count, Gate Sorter, Meteor Mender |
| Path | Number Trail, Treasure Maze, Herd Home, Ice Glide |
| Aim | Orbit Shot, Cannon Cove, Sling Sprites, Ricochet Rally |
| Arcade | Bounce Bricks, Bumper Bounce, Claw Grab, Star Guard |
| Brain | Mirror Maze, Block Fit, Number Bridges, Pair Pyramid |
| Wildcard | Meadow Golf, Lane Defender, Color Blend, Dice Quest |

Never rename a pack id once it has been sold. A pack can still be bought when some of its games are owned; its card says how many. When all 4 are owned, it says OWNED.

## What players see
- **Games page:** a locked game has a padlock on its picture, "LOCKED • 500 COINS", and UNLOCK instead of PLAY. The top says how many of the 50 games are owned.
- **A locked game's page:** UNLOCK: 500 COINS, then the pack it comes in, with its 4 pictures and price. No CHOOSE LEVEL until it's bought.
- **Shop > Coin Store:** GAME PACKS, first, with all 10 packs.
- Anything that would start a locked game (Home's recent games, favorites, missions) opens its page instead.
- Daily missions, the daily featured game and Random only pick games the player owns.

## Keeping what players have
- **Games played before 73.0 stay unlocked** (`_keep_played_games()`): any game with rounds played, a best score, a level record or a cleared level. Nobody loses levels or stars.
- Saved as `owned_games`. The free games aren't listed in it.
- **Erase Everything** keeps games bought with real money, and erases games bought with coins, the same as looks.

## Before release
Like the premium looks, packs use the test store, so no money is charged yet. Create the 10 `games_*` products in each app store before release.

## Checks
- `tests/phase_73_test.gd` has a line in `RUN_TESTS.bat`. It checks the free 10, the packs, locked pages and cards, buying with coins (and with too few), buying a pack, the store, reopening, Restore Purchases, Erase Everything, an older save keeping its played games, and missions, the daily game and Random.
- Tests that start games that are now for sale set `every_game_owned` (never set by the game). `library_screen_test.gd` now opens Color Sort's page, and the product counts in `monetization_test.gd` and `phase_61_test.gd` include the packs.
