# Phase 66: avatar frames worth getting

In 65.2 there were five frames. They were the same plain border in five colors. The border was always 5 pixels thick, so it almost disappeared around a large avatar. None of them moved or had a preview, and the Shop's Frames tile opened Profile instead. Now there are **20**, each with its own drawing, including new versions of the original five.

## What's new
- **Every frame has its own decorations**, such as gears, icicles, jewels or a dragon.
- **They're drawn to scale.** A frame looks the same around the small avatar at the top of the page and around a large one. Avatars are still the same size. Their frames are a little bigger, except the one at the top, which is 2 pixels smaller.
- **Premium frames move.** So does Eternal Star, the reward for claiming all 200 game achievements. Lights fade slowly and never flash.
- **Frames are in the Shop**, with their own tab. Premium frames also have their own section in the Store. They're all still in Profile > Customize > Avatar Frames too.
- **Preview.** Every frame has a **Preview** button, except the one in use. It shows the frame around the player's own avatar and three others. Previews never unlock, equip or save anything. Back keeps your place, and so do Buy and Equip. The Shop tab does too, or the Profile tab if the preview was opened from Profile.

## The frames
| How to get it | Frames |
|---|---|
| Free | Classic |
| Coins | Bronze Explorer (250), **Garden Vine (350)**, Ocean Glow (450), **Candy Cane (600)**, **Clockwork (800)**, **Frosty Peaks (1,000)** |
| Earned | **Arena Shield (level 15)**, **Moonlit Night (level 30)**, **Victory Laurel (clear 60 levels)**, **Gemstone Vault (clear 120 levels)**, Royal Gold (claim 50 game achievements), **Eternal Star (claim all 200, moves)** |
| Real money | **Dragon Guardian ($2.99)**; **Butterfly Garden, Thunderstorm, Arcade Lights, Koi Pond, Starry Orbit** and Legendary Rose, which now moves ($1.99 each) |

New frames are in bold. The earlier frames keep their ids, prices and goals. Legendary Rose also keeps its product id. Prices are test prices, and **no real money can be charged yet**. Players keep every frame they have, with its new look. Anyone who has already reached a goal gets its new frame when they open the game.

There are now 28 products. Buying every coin frame costs 3,450 coins (it was 700).

## How it works
- **`scripts/frame_art.gd`** draws every frame on a 100 x 100 square, at any size, with no picture files. `make(id, can_move)` makes one. It's drawn on top of the avatar, and is `SCALE` (1.32) times its size.
- `_spot(t)` gives a place on the band around the avatar. `_strip()` draws something long that follows the band, such as the dragon's body or a fish. It's built from triangles, so it can bend any way. Other shapes must never cross over themselves.
- Moving frames are drawn at about 30 frames a second, only while they can be seen. They stay still in games and when **Reduce Motion** is on.
- In `main.gd`, `_framed_avatar()` puts a frame around an avatar. `_frame_sample()` is for lists. It keeps the avatar still, so the frame stands out and there's less to draw. `frame_preview_page()` is the preview.
- `profile_place` is how far down Profile's Frames page was when a preview was opened from it.
- **To add a frame:** add it to `AVATAR_FRAMES` in `economy.gd` and to `LIVING` in `frame_art.gd`. Then write its drawing function, named after its id, and add a line for it in `_draw()`. A premium frame also needs a product, and must move. Never rename a product id once it has been sold. Run the tests, and update the counts of frames and products in the older ones.

## Checks
- `tests/phase_66_test.gd` has a line in `RUN_TESTS.bat`. It checks the list of frames, where they appear, their size, the Shop and Store, previews from each page, buying, earning, Reduce Motion and older saves.
- It also draws every moving frame at 200 moments, at two sizes. Like `phase_65_test.gd`, it draws one broken shape on purpose. **Each test shows one "triangulation failed" message, so two are expected in all.**
- `phase_61_1_test.gd` now also checks that text can be read on the Shop's Frames page.
- How smoothly the frames move hasn't been tested on a real phone.
