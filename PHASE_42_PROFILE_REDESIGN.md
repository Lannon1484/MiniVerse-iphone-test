# Phase 42 - Profile redesign (Hero Hall)

## What changed
- New "HERO HALL" banner (`profile_banner.png`) replaces the old ribbon, heading and header art.
- Player card gains a level XP bar.
- **Four tabs** in one row (Overview / Customize / Progress / Games). Sub-pages keep their parent tab highlighted.
- **Overview**: a 3x2 stat grid (rounds, wins, win rate, stars, achievements, favorite), then level progression and the collection card.
  The old hard-coded "/ 30" stars is now games x 3.
- **Customize**: nine illustrated tiles in a 3-column grid (`prof_<key>.png`) with live captions (frames unlocked, badges earned...). This replaces nine card+button pairs.
- **Games**: a compact mastery row per game (picture, rank, progress bar to the next rank, stats), most-played first, 10 at a time with SHOW MORE. Tapping a row opens the game page. Scales to 50 games.
- Showcase now has a back button (it had none). Back buttons are driven by `ProfileRules.back_target`.
- Rules: `scripts/profile_rules.gd`. Art: `tools/gen_art_profile.py`. Test: `tests/profile_screen_test.gd` (`profile_screen`).

## Not changed (next)
The sub-pages themselves (name styles, identity editor, decorations, banners, frames, badges, titles, collection, milestones, progression overview) still use their old card layouts.

## Not verified
Nothing was run in Godot (static check + image mocks only).
