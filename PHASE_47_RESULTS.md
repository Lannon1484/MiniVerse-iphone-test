# Phase 47 - results screen redesign

The screen after every round (all 17 games, and every future game) now matches the Fantasy Arcade look.

- **Hero card**: the game's art, a big VICTORY! / KEEP GOING! headline, a NEW PERSONAL BEST! chip, three stars that pop in one by one, SCORE / GOAL, a goal meter (not for puzzle games: memory, sort, dots), coin and XP reward chips with icons, the level record line and the tip.
- **Buttons first**: NEXT LEVEL (when cleared), PLAY SONG AGAIN (rhythm), RETRY LEVEL n and BACK TO MINIVERSE sit directly under the hero. Before, you had to scroll past every notice to reach them.
- **Everything you earned** follows as compact cards, each shown once: new player level, new achievement, new mastery rank, replay milestone, first-play bonus, Daily Dash, completed missions, challenge reward ready (with COLLECT REWARDS), and the replay-progress bar.
- Reduce motion (Settings) skips the star pop, the fade and the confetti. Art falls back to the game's tile if a wide card is missing, so new games never crash this screen.
- All reward, save and star logic is untouched; only the screen changed.
- `scripts/results_rules.gd` (headline, subtitle, goal meter, goal percent, stars, button list) and `_results_page(...)` in main.gd. `_results(...)` still exists and just calls it (the test probe overrides `_results`).
- Test `results_screen` (sandbox `phase_47_results_sandbox`), added to RUN_TESTS.bat.

Not run in Godot here. Star pop timing, confetti and how the screen fits a small phone can only be judged on a device. Please run `results_screen` and send the log.
