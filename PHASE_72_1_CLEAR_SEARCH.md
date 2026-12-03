# Phase 72.1: CLEAR in the game search works on phones

On an iPhone, tapping CLEAR in the Games search didn't clear the search. It went somewhere else instead, such as Home. Clearing the text by hand worked.

## Why
On phones, an invisible text box from the web page sits over the game's search box, so the keyboard opens (see `PHASE_63_1_KEYBOARD.md`). CLEAR sits inside the search box. A tap on it closed the keyboard, and closing the keyboard moves the page. The page moved while the finger was still down, so the game got the tap in the wrong place, and CLEAR was never pressed.

## What changed
- **The web page catches taps on CLEAR itself**, before the game sees them (`PAGE_CODE` in `scripts/phone_typing.gd`). It empties its own text box and tells the game, which empties the search and lists every game again. The rest of that touch is kept from the game, so it can't press anything else. The keyboard stays open, so a new search can be typed straight away.
- The game tells the page where CLEAR is, with the text box's place (`button_area()`). When CLEAR is hidden, scrolled out of sight or under the header, there's nothing to catch.
- On computers, CLEAR is pressed in the game, as before.

## Checks
- `tests/phase_72_1_test.gd` has a line in `RUN_TESTS.bat`. It checks where the page thinks CLEAR is, that a caught tap empties the search and stays on the Games page, that nothing is caught when CLEAR is hidden or scrolled away, that CLEAR still works when pressed in the game, and the page code.
- In the browser, at phone size, a pretend finger tap on CLEAR emptied the search and stayed on the Games page. A real iPhone hasn't been tried yet.
