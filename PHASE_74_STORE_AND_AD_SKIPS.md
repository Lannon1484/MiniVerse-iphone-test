# Phase 74: Store tiles and the Ad Skip Pass

## The Store
The Shop's front page had one gold STORE button, which opened one long page. Now the Store has 4 picture tiles under the 6 category tiles, in the same style, and each opens its own page:

| Tile | Page (`shop_category`) | What's on it |
|---|---|---|
| GAME PACKS | `store_games` | The 10 game packs |
| PREMIUM | `store` | Every premium look, and the Supporter Pack |
| COINS | `store_coins` | Coin packs, free coins (watch an ad, or skip it with the pass) |
| AD SKIPS | `store_pass` | The Ad Skip Pass |

- Each Store page has tabs to the other three, Restore Purchases, and BACK TO SHOP pinned under the header.
- `store` is still the Premium page, so everything that opened the store for a look (previews, the Supporter Pack's items) still works.
- The tiles are drawn by `tools/gen_art_shop.py` (`STORE_TILES`). `python3 tools/gen_art_shop.py store` draws only them.

## The Ad Skip Pass
- **$4.99 a month** (`ad_skip_pass`, kind `subscription`, in `PRODUCTS`). It uses the test store, so nothing is charged yet.
- **5 ad skips a day** (`AD_SKIPS_PER_DAY`). Unused skips don't carry over.
- **A skip pays an ad's coins straight away, without the ad.** SKIP THE AD appears under WATCH AN AD on the Coins page (free coins) and after a round (bonus coins). It shows how many skips are left.
- A skip counts as one of the day's 5 bonus ads (`AD_DAILY_CAP`), so the pass saves time but pays no extra coins. Skips don't wait between ads.
- Its page shows whether it's active, today's skips and when it renews.

### How a subscription is recorded
- Each purchase or renewal is a ledger entry. It's active for `PASS_DAYS` (30) days from its time (`MonetizationRules.subscription_active`). It can't be bought while it's active, and can be again once it ends.
- Restore Purchases brings back a pass the store reports, if the save doesn't have it running.
- Today's skips are saved in `ad_state` (`skip_day`, `skips`).

## Before release
- A real store decides when a subscription renews or ends, and the game should ask it rather than count 30 days. Create `ad_skip_pass` as an auto-renewing subscription in each app store.
- App stores require clear subscription terms (price, period, how to cancel) next to the subscribe button, plus links to the privacy policy and terms.

## Checks
- `tests/phase_74_test.gd` has a line in `RUN_TESTS.bat`. It checks the pass's rules (price, a month, 5 skips a day, the daily ad limit), the 4 tiles, each page and its tabs, subscribing, skipping on the Coins page and after a round, reopening, Restore Purchases, and the pass ending.
- Older tests now open the right Store page, count 10 tiles on the Shop's front page, and look for the Store tiles instead of the gold button: `monetization_test`, `shop_screen_test`, `phase_61`, `phase_65_2`, `phase_67`, `phase_68`, `phase_69`, `phase_71` and `phase_73`.
