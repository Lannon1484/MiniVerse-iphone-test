# Phase 63.1: the phone keyboard

On phones, tapping the Library's search box didn't open the keyboard in the web version. The Player Name and Profile Motto boxes had the same problem.

## Why it happened
- Godot's keyboard setting for web games (`html/experimental_virtual_keyboard`) is off, so the game never asked for a keyboard.
- Turning it on may not be enough on iPhones. They only open the keyboard when the tap itself picks a text box on the web page. Godot handles taps on its next frame, which can be too late. **Leave the setting off** so it can't conflict with this fix.

## The fix
`scripts/phone_typing.gd` puts a real text box from the web page over each of the game's text boxes. It's invisible until it's tapped, and what is typed is copied to the game. Computers without a touch screen and phone apps still use the game's own text boxes.

- **Moves up for typing:** the text box moves to the top, so the keyboard shouldn't cover it. Search results update below it, and the Profile labels stay visible.
- **Closing the keyboard:** the keyboard's Search or Done key closes it, and so does touching the game. Nothing moves when it closes, so one tap can close it and open a search result or save a name.
- **Same size:** the game doesn't shrink if a phone reports a shorter page while the keyboard is open.
- **Swiping:** swiping up or down from a text box still scrolls the page.
- **No zooming:** text is at least 16 px while typing, because iPhones zoom in on smaller text.

**For a new text box:** call `PhoneTyping.attach()` after adding a `LineEdit`. The test fails if one is missed.

## Also changed
- All three text boxes are taller (88, from 58 and 52), so they're easier to tap.
- The search box has a **CLEAR** button instead of a tiny X.

## Checks
- `tests/phase_63_1_test.gd` has a line in `RUN_TESTS.bat`. It checks the game's side of all this.
- In a desktop browser set up as a touch phone, all three boxes accepted typing in the exported game. CLEAR, swiping, length limits, opening a result, saving and a shorter page were checked too.
- **A desktop browser doesn't have an iPhone keyboard.** Check that it opens on a real iPhone.
