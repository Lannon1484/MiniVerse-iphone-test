# Phase 38 - Fantasy Arcade art pass, part 1 (drawn in code)

All art in this phase is drawn by Python scripts (Pillow, 4-8x supersampled) and saved as normal PNG files, so the game loads it exactly like the old pictures. Nothing in the game needs an image generator. You can re-run the scripts after changing colours.

## What changed
1. **Menu and tab-bar icons** (`assets/ui/menu_*.png`, 64 px, same file names): the white pixel glyphs are replaced by chunky cream and gold icons with a dark plum outline: home (house), games (gamepad), earn (trophy), shop (pouch), profile (hero with crown), settings (gear), daily (calendar with star), events (banner), missions (scroll with ticks), play, back. Also new: `next_level.png` (gold arrow) and `achievement_badge.png` (medal with ribbons).
2. **All 17 game cards redrawn in one style** (`assets/lobby/wide_card_<game>.png`, 960 x 186): gold lettered title and genre on the left, a drawn scene on the right, the same gold frame on every card. Gem Blocks (faceted gems), Rune Runner (hooded runner), Forge Master (anvil), Memory Match (flip cards), Number Merge (tiles), Perfect Stack (slabs), Whack-a-Mole (mole and mallet), Fast Fingers (target and bolt), Color Sort (tubes), Neon Snake, Connect the Dots, Sky Hopper, Rhythm Rush, Neon Dodge, Tile Slide, Fruit Catch, Bubble Burst. The old cards had the genre and description text cut off at the bottom; the new ones fit.
2b. **Forge Master layout fix** (`scripts/forge_master.gd`): the STRIKE! button was the last thing on the screen and ended up under the tab bar. The button now sits directly under the timing bar, the duplicate title and level lines (the banner above already shows them) are gone, the scene is shorter (150 px) and the four status lines are two rows. Nothing about the forging rules changed.
3. **Gameplay backdrops for 16 games** (`assets/lobby/gameplay_backdrop_<game>.png`, 560 x 850): they were blurred copies of the card art. Each game now has its own dark scene: memory (rune circles, moon), fast fingers (target rings), whack (meadow with burrows), number merge (faint tiles with numbers), stack (sunset skyline), color sort (potion shelves), snake (neon grid), dots (constellations), hopper (sky islands), rhythm (stage lights, equalizer), dodge (space streaks), slide (ice crystals), fruit (orchard at dusk), bubble (underwater), runner (dusk road), gems (crystal cave). They are deliberately dark and low-contrast so boards stay readable. Forge Master keeps its existing backdrop. No border is baked in: the code already draws the gold frame on top.
4. **Gem Blocks board**: filled cells now show a faceted gem picture (`assets/ui/gem_0..4.png`) on a dark socket instead of a "◆" character; empty cells are inset squares. (`scripts/gem_blocks.gd`: `_socket`, `GEM_TEXTURES`.) Game rules and tests are unchanged.

## Files
- `tools/art_kit.py` (drawing helpers: gradients, outline + shadow, gems, title lettering), `tools/gen_art_icons.py`, `tools/gen_art_cards.py`, `tools/gen_art_backdrops.py [game ...]`
- Re-run from the project folder, e.g. `python3 tools/gen_art_backdrops.py gems`

## Not done yet (the rest of the art pass)
- Hub and menu redesign (home, games library, shop, profile, settings, results, rewards screens) and the other in-game boards/HUDs. I cannot see your running game, so I need screenshots of the screens that bother you most before I redesign them.
- The star and coin pictures were left as they were.
- The play screen of every game sits in a 820 px tall box inside a scroll area, so on a short phone you may still have to scroll for the last controls; Forge Master was the one where that hid the main button. Tell me if another game hides a control.

## Honest limits
- I looked at every picture on contact sheets here, but nothing was run in Godot. Colours, sizes and legibility on a real phone screen are untested.
- The icons are drawn at 64 px and shown at about 30 px; they should be crisp, but check the bottom tab bar.
- The new cards and backdrops are vector-style, so they are flatter than the painted illustrations of the other cards. The Rune Runner card is the weakest (the lanes are simple).
- Backdrops are shown behind every game: tell me any game where the background fights with the board.
