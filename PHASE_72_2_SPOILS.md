# Phase 72.2: Earn is now Spoils

The Earn tab along the bottom and the Earn button on Home are now called **Spoils**. The page they open still says **Rewards** at the top, and everything on it is the same.

## What changed
- **The tab along the bottom** says Spoils, or "Spoils 3" when rewards are waiting. "Spoils 9", the longest it gets, still fits.
- **The button on Home** is a picture (`assets/lobby/concept_shortcut_earn.png`), redrawn with the same art script as before (`tools/gen_art_home.py`), so only its word changed. It keeps the stars it had. Its file name and the code inside the game still say "earn", so saves and older code are unaffected.
- **BACK TO SPOILS** on the pages inside it, instead of BACK TO EARN.
- **Messages** say where to go: "Claim it in Spoils > Achievements.", "Claim your reward in Spoils > Mastery." and "Collect them in Spoils."
- Words that mean "to earn" stay, such as WAYS TO EARN and LOOKS TO EARN.

## Redrawing the picture
`tools/gen_art_home.py` needs Pillow and the Poppins Bold font (`FONT_BOLD` in `tools/art_kit.py`). Redrawn this way, the old EARN picture matched the original everywhere except a few edge pixels of the letters, from a newer font or Pillow.

## Checks
- `tests/phase_72_2_test.gd` has a line in `RUN_TESTS.bat`. It checks the tab's name and that it fits, the Home button, BACK TO SPOILS, the messages, and that nothing still sends players to Earn.
- `earn_screen_test.gd` and `phase_62_test.gd` were updated for the new names.
