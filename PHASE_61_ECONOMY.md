# Phase 61: Smaller rewards and three kinds of cosmetics

**Every reward amount, price and unlock is now in `scripts/economy.gd`.** Change the numbers there, then run `RUN_TESTS.bat`.

## Rewards
| Reward | 60.0 | 61.0 |
|---|---|---|
| Winning a new level, by score | 5-75 coins | 2-8 coins |
| First-clear bonus (average) | 74 | about 4 (5% of the amount in the level file, rounded up) |
| Replaying a cleared level, won or lost | 5-75, full XP | **1 coin, 20% XP** |
| Not finishing a new level | 5-75, full XP | 1 coin, half XP |
| Replay milestones, per game | 330 | 25 |
| Daily login, 7 days | 435 | 61 |
| Three daily missions | 190 | 25 |
| Daily bonus mission | 70-85 | 8-10 |
| Mission streak, most per day | 175 | 10 |
| Daily featured game | 60 | 8 |
| Weekly challenges, with the bonus | 845-870 | 87-90 |
| Level up | 20 + 5 x level | 5 + level |
| Discovering a game | 35 | 5 |
| Game achievements + mastery, per game | 830 | 77 |
| Free-coin ad | 50, 8 a day | 10, 5 a day |

- A very active day (10 new levels, every daily goal and a share of the weekly ones) was about 1,800 coins and is now about 170. This is an estimate from the reward amounts and recorded playtest scores, without ads, one-time rewards and level-ups. It has not been tested with real players.
- XP for winning new levels and for daily and weekly goals is unchanged, so level rewards stay within reach.
- Replays still count towards missions, wins, achievements and stars. The coins from those are limited.
- The results screen explains why a replay pays less.

## Cosmetics
| Type | Items |
|---|---|
| **Real money (8)** | Rose Sparkle theme, Pocket Robot avatar, Heart Burst effect and Legendary Rose frame ($1.99 each). Diamonds decoration and Lava background ($0.99 each). Golden name style and Supporter banner (new), only in the Supporter Pack ($4.99, with 1,500 coins). |
| **Earned (24)** | The 20 existing level, win and achievement items, plus Happy Slime (30 wins), Ocean Bubbles (60 wins), Champion banner (120 wins) and Royal Gold frame (50 game achievements). The profile badges are earned too. |
| **Coins (12)** | Sunset, Ocean and Emerald themes, Fox and Cat avatars, Starlight effect, Bronze and Ocean frames, Mint name style, Royal Crown, Galaxy and Prism. They cost 250-700 each and 4,650 in total. These 12 cost 2,320 in 60.0. |

- **Players keep everything they own**, and their coins, even when an item's type changes. `_item_owned()` checks this first.
- `_choose_cosmetic()` is the only place where coins are spent. It never sells a real-money or earned item for coins.
- Real-money looks are one-time products that can be restored. The game never charges for a look the player already has.
- Erase Everything keeps them, but erases coins from packs. The confirmation screen says so.
- Every collection reward can be reached without paying. There are no random boxes, timers or limited-time offers.
- People who already bought the Supporter Pack get its new looks, but not its coins again.

## Store
- It lists every product with its price, and shows what all the coin looks the player doesn't own would cost.
- The middle coin pack used to give fewer coins per dollar than the smallest, although it claimed 40% more. Packs are now 500, 1,700 and 3,600 coins, so bigger packs are better value and the descriptions are true.
- A purchase that is approved later is saved straight away. It never closes a game or moves the player to another page.

## Also fixed
- Equipped achievement banners and decorations were reset whenever the game reopened.
- Name style previews showed one letter per line.
- Claiming several achievements at once could skip the "new cosmetic" message.

## Before release
Purchases still use the test store, so **no money can be earned yet**.
- Connect real billing and check receipts. Create every product in `PRODUCTS` in the app stores. Never rename an id after it has been sold. `mock_price` is only for the test store.
- Add the privacy policy and terms links, and check the age, consent and refund rules for each store and country. The game may appeal to children, whose purchases and ads have extra rules.
- Test the balance with real players.

## Tests
`tests/phase_61_test.gd`, with a line in `RUN_TESTS.bat`. Older tests that checked exact amounts now check the new ones.
