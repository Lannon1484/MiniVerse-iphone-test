# Phase 64: themes worth getting

In 63.1, a theme only changed one accent color. Home looked the same in Classic, Ocean, Rose and Legend. Now each theme changes the whole menu, and there are **20 instead of 9**.

## What a theme changes
- The scene behind the menus, and the big picture on Home
- Cards, borders, headings, buttons and the menu bar
- How round the corners are, and the shape on the dividers
- The frame, top bar and pause menu in games. **Game pieces and difficulty never change.**

Page banners, the Games, Earn and Shop pictures, and a few bright buttons, such as Play a Random Game, stay the same. Classic keeps its original look, except for slightly darker ordinary buttons and softer background lights.

## The themes
| How to get it | Themes |
|---|---|
| Free | Classic Portal |
| Coins | Sunset Glow (300), Ocean Breeze (500), **Autumn Grove (600)**, Emerald Magic (700), **Frostfall (900)**, **Candy Carnival (1,200)** |
| Earned | Challenger Flame (level 10), Champion Gold (level 20), Arcade Master Neon (level 35), Arcade Legend (level 50, moves), **Moonlit Meadow (clear 100 levels)**, **Crystal Cavern (claim 100 game achievements)** |
| Real money | **Dragonfire Peak ($3.99)**; **Cosmic Voyage, Neon City, Firefly Forest, Coral Kingdom, Sakura Dreams ($2.99 each)**; Rose Sparkle ($1.99, now moves) |

New themes are in bold. Every premium theme has a **moving scene**. Prices are test prices, and **no real money can be charged yet**. Players keep every theme they have, and those themes get their new looks for free.

## Preview
Every theme in the Shop has a **Preview** button, except the one in use. Premium themes have one in the Store too. It shows a whole page in that theme, with its Buy or Equip button. Previews are never saved, and opening any other page ends them. Back returns to the same place in the Shop.

## How it works
- **`scripts/theme_looks.gd`** has each theme's colors, corners and scene settings.
- **`scripts/theme_scene.gd`** draws the scenes, and **`scripts/theme_marks.gd`** draws the small shapes. They need no picture files.
- **`ui/fantasy_theme.gd`** has the colors that the menus use. `_shell()` in `main.gd` updates them whenever a page opens.
- Moving parts are drawn at about 30 frames a second, only while they can be seen. Scenes stay still in games, on the results screen and when **Reduce Motion** is on.
- **To add a theme:** add it to `SHOP_THEMES` in `economy.gd` and to `theme_looks.gd`. Then add its scene to `theme_scene.gd`, as a function named after its id and a line in `_draw()`. A premium theme also needs a product, and must move. Never rename a product id once it has been sold. Run the tests.

## Also fixed
- **Menu Backgrounds couldn't be seen**, including the $0.99 Lava Background. The menu picture covered them completely. Now each one tints the theme's scene. Midnight adds no tint. A Menu Background that a player had already chosen will now show.
- Text in the menu bar was chosen to suit the wrong color, so it could be hard to read.
- Each time Home opened without any recent games, one hidden item stayed in memory.
- Ordinary Classic buttons are slightly darker, so their text has enough contrast.
- The nine old theme preview pictures are gone, because nothing uses them.

## Checks
- `tests/phase_64_test.gd` has a line in `RUN_TESTS.bat`. It checks text and 3,800 buttons in all 20 themes. It also checks previews, buying, earning, motion, backgrounds and older saves.
- Text placed directly on each new theme's scene was checked on the drawn scenes, without moving parts, background lights or a Menu Background. Every point sampled had a contrast of at least 4.5.
- Preparing a frame of the most detailed scene's moving parts took 0.4 ms on a PC. **Check how smooth it is on a real phone.**
