# Phase 62: Achievements for new levels, stars and variety

Before this, losing could unlock rewards, replaying one easy level could unlock others, and only 10 games had their own main achievements. Now a goal counts different levels cleared, levels with 3 stars, or different games. Only the beginner goals count rounds played or repeated wins.

**Goals and rewards are in `scripts/economy.gd`.** `_goal_stat()` and `_game_stat()` in `scripts/main.gd` measure them.

## Main achievements (21, was 18)
| Group | Goals |
|---|---|
| Beginner | Play 1, 5 and 20 rounds. Win 1, 5 and 20 rounds. Try 10 games. |
| Progress | Clear 10, 50, 150, 500 and 1,000 different levels. |
| Skill | Get 3 stars on 10, 50 and 250 different levels. |
| Variety | Win in 10, 25 and all 50 games. |
| Going further | Clear level 10, 25 and 50 in any game. |

The 10 achievements for single games and High Scorer can't be earned any more. Players who earned them still see them under "Earlier achievements".

## Game achievements (4 per game, 200 in total)
| Goal | Coins |
|---|---|
| Clear your first level | 3 |
| Clear level 10 | 5 |
| Clear level 15 | 8 |
| Get 3 stars on 10 different levels | 6 |

**Why level 15:** the plan was level 25, but casual bots never won it in Whack-a-Mole. They also lost all 20 of their Whack-a-Mole rounds at level 20. The 14 games most likely to be too hard were tested at level 15 (20 rounds each), and the lowest win rate was 45%, in Neon Dodge. The puzzles have no casual bots. Bots are only a guide, so check this with real players.

## Mastery, looks, titles and badges
- **Mastery** counts different levels cleared in a game: 3, 10, 25 and 50. Its ranks have the same names on every page: Bronze, Silver, Gold and Diamond.
- **Looks** that needed total wins now need the same number of different levels cleared (15 to 150).
- **Titles** count levels, stars, games or achievements. Four are new: Summit Seeker, Grand Tourist, Perfectionist and Level Legend. Master of MiniVerse now needs Gold mastery in all 50 games, not 50 wins in each.
- **Badges** for 25 wins and 100 rounds now need 25 and 100 different levels.
- Earned titles and badges are saved, so a level reset can't take them away.
- Every achievement, title, badge, rank and milestone has its own name.
- A lost round gives no stars.

## Rewards
The totals are the same as in 61.1: 233 coins and 1,845 XP for the main achievements, and 77 coins per game for its achievements and mastery. No achievement reward needs a purchase.

## Screens
- **Earn > Achievements** has both lists, in two tabs. Goals show their progress, and games with a reward to claim come first.
- The Mastery tile in Earn opens Mastery.
- Game achievements and mastery rewards that are ready are added to the number on the Earn tab and to their tiles.
- The results screen announces new game achievements, mastery ranks and titles.
- The list of achievement looks now includes the one at 50 (Royal Gold frame).
- Reset All Levels says what happens to stars, titles and achievements.

## Old saves
`_upgrade_achievement_rules()` runs when a save from before 62.0 is loaded.
1. It keeps a copy of the old save in `miniverse_save.pre_62.json`.
2. It pays old game achievement and mastery rewards that were waiting to be claimed.
3. It keeps every look, title, badge, mastery rank, star and achievement earned under the old rules. These rules are in `OLD_RULES`, which must never change.
4. It counts levels cleared before levels were recorded one by one.
5. It awards any new main achievements already reached. The Home screen explains the change.

- **Unfinished progress is counted again with the new rules**, so some progress bars can go down. Nothing already unlocked is lost.
- Opening the save again doesn't pay anything twice. The save has `"achievement_rules": 2`.
- Damaged level records, titles and badges are ignored.

## Speed
Each game's totals are only counted again when its records change. With all 2,500 levels cleared, saving, checking and drawing the achievements went from 131 ms to 26 ms on a PC.

## Tests
`tests/phase_62_test.gd` has 62 checks and a line in `RUN_TESTS.bat`. Older tests that checked the old goals now check the new ones.
