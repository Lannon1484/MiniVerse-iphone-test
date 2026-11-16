# Phase 46 - all remaining Profile pages

Every Profile sub-page now uses the Fantasy Arcade card layout (frames were done in Phase 45).

- **Name Styles / Banner Decorations / Badges**: 2-column cards with a live preview (your name in that colour, the symbol, the badge), status, and one button: EQUIPPED (grey), EQUIP, UNLOCK <price>, NEED <n> MORE, REACH LEVEL <n> or LOCKED.
- **Banners**: full-width cards with the banner preview; mastery and achievement banners show a progress bar while locked.
- **Titles**: compact rows with a chip (EQUIPPED / UNLOCKED / LOCKED) and an EQUIP button.
- **Showcase**: a summary card, a featured-badge grid, and a paged list of games (10 at a time, with the game's art) so it scales to 50 games. CLEAR buttons for both.
- **Identity**: a live preview card (framed avatar, styled name, motto, title) above the name and motto form.
- **Collection**: overview with a progress bar, one row per category with its own bar, collection-reward rows (CLAIMED / READY / LOCKED) and CLAIM ALL.
- **Milestones**: ranks (current rank marked), exclusive themes and personal milestones as rows.
- All earlier logic (`_choose_*`, `_equip_*`, unlock costs, saves) is unchanged. The cards are built by two shared helpers, `_pf_cosmetic_card` and `_pf_row`, so future cosmetic types reuse them.
- `scripts/profile_rules.gd` gained `button_for`, `rank_index`, `percent`, `reward_state`.
- Notices (banner / badge / title / showcase) are cleared after they are shown.
- New test `profile_pages` (sandbox `phase_46_profile_sandbox`) added to RUN_TESTS.bat.

Not run in Godot here. Please run `profile_pages` and send the log. Symbols use the same glyphs as the existing cosmetics (no emoji).
