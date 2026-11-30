# Phase 65: avatars worth getting

In 64.0 there were five avatars. They were flat shapes with nearly the same face, and they never moved. They only appeared in Profile and partway down Home. Now there are **20**. All are newly drawn, including the original five.

## What's new
- **They react.** On the results screen, the avatar is happy when a level is cleared, and looks worried when it isn't.
- **They're easier to see.** The avatar is at the top of every page, where tapping it opens Profile. It's also bigger on Home (112, from 62) and Profile (124, from 84). In games, the one at the top stays still and can't be tapped, so nobody leaves by accident. On results, it can't be tapped either.
- **Premium avatars move.** So does Blazing Phoenix, the level 50 reward.
- **Preview.** Every avatar in the Shop has a **Preview** button, except the one in use. Premium avatars have one in the Store too. It shows the avatar large and in the player's own frame, with its happy and worried faces. Previews never unlock, equip or save anything.

## The avatars
| How to get it | Avatars |
|---|---|
| Free | Star Sprite |
| Coins | **Lily Frog (250)**, Forest Fox (350), Moon Cat (500), **Bamboo Panda (650)**, **Professor Owl (800)**, **Bubbly Axolotl (1,000)** |
| Earned | Happy Slime (clear 30 levels), **Arena Knight (level 10)**, **Mouse Wizard (level 25)**, **Crystal Golem (claim 75 game achievements)**, **Royal Lion (clear 150 levels)**, **Blazing Phoenix (level 50, moves)** |
| Real money | **Baby Dragon ($3.99)**; **Rainbow Unicorn, Space Hamster, Red Panda Ninja, Lantern Ghost, Captain Parrot ($2.99 each)**; Pocket Robot ($1.99, now moves) |

New avatars are in bold. Baby Dragon has the studio emblem's purple and gold. Prices are test prices, and **no real money can be charged yet**. Players keep every avatar they have, with its new look. Anyone who has already reached a goal gets its new avatar when they open the game.

## How it works
- **`scripts/avatar_art.gd`** draws every avatar on a 100 x 100 square, at any size, with no picture files. `make(id, size, can_move, mood)` makes one. The moods are `calm`, `happy` and `sad`.
- Moving avatars are drawn at about 30 frames a second, only while they can be seen. Nothing moves when **Reduce Motion** is on.
- `_framed_avatar()` in `main.gd` adds the player's frame. `_preview_action()` makes the Buy or Equip button on both kinds of preview page.
- **To add an avatar:** add it to `SHOP_AVATARS` in `economy.gd` and to `LOOKS` in `avatar_art.gd`. Then write its drawing function, named after its id, and add a line for it in `_draw()`. A premium avatar also needs a product, and must move. Never rename a product id once it has been sold. Run the tests.
- **Shapes must never cross over themselves.** Godot can't fill those shapes, so they flicker. The unicorn's first mane did this as it moved. Use `_strand()` for anything long and bendy.

The five old avatar pictures are gone, because nothing uses them.

## Checks
- `tests/phase_65_test.gd` has a line in `RUN_TESTS.bat`. It checks where avatars appear, their reactions, previews, buying, earning, Reduce Motion and older saves.
- It also draws every avatar in every mood, and every theme. Moving ones are drawn at 150 moments each, to catch shapes that cross over themselves. The test draws one broken shape on purpose, so **one "triangulation failed" message is expected**. With the unicorn's first mane put back, the test fails.
- How smoothly the avatars move hasn't been tested on a real phone.
