# Phase 59.4: Symbols on web builds

## Fixed
- **Symbols shown as boxes on the web:** Godot's built-in font does not have 21 of the symbols the game uses, such as stars, hearts, play arrows and the Forge Master hammer. Desktop builds borrowed them from system fonts, but web builds cannot.
- The game now has its own small symbol font, `assets/fonts/miniverse_symbols.ttf` (about 6 KB). `scripts/symbol_font.gd` adds it to the built-in font when the main screen, the Level Playground or the theme preview opens. Letters and numbers still use the built-in font. On desktop, these 21 symbols now use the new font too, so they can look a little different from before.

## Adding a symbol
1. Draw it in `GLYPHS` in `tools/gen_symbol_font.py`, then run `python3 tools/gen_symbol_font.py` from the project folder. It needs only standard Python. Every shape is drawn in that script, so nothing is copied from another font.
2. Add it to `SYMBOLS` in `tests/phase_59_4_test.gd`.

## Tests
`tests/phase_59_4_test.gd`, with a line in `RUN_TESTS.bat`. It turns system fonts off, as on the web, then checks the symbols in labels, buttons and text drawn by the games. It also fails if any character in the game's code or data cannot be drawn.

## Still to do
- The other playtest findings (visuals, difficulty balance and replayability) are not changed.
- `PRIVACY_URL` and `TERMS_URL` are still empty.
- Not tested on phones, with real purchases or with real ads.
