# Phase 48 - shared in-game HUD and pause menu

Every game now has the same compact HUD above it, replacing the tall art banner, the title line, the RETURN TO LOBBY button and the old three-game HUD.

- **HUD bar**: a back button (‹), the game's picture, the game name with `LEVEL n • BEST b`, a pause button (II), and live stat pills underneath.
- **Stat pills per game** (rules in `scripts/hud_rules.gd`): SCORE + GOAL for snake, hopper, rhythm, dodge, fruit, bubble, runner and gems; SCORE + MOVES for merge and memory; SCORE for stack; SCORE + STRIKES for forge; SCORE + TIME for fast; SCORE + COMBO for whack; MOVES for sort, dots and slide. An unknown future game gets a SCORE pill, and a pill is skipped if the game has no such value, so new games work without HUD changes.
- **Read-only**: the HUD only reads the game's values (`ui/game_hud_bar.gd`). Scoring, saves and input are untouched, and the games' own on-board labels are unchanged.
- **Pause menu**: RESUME, HOW TO PLAY (reopens the tutorial), RESTART LEVEL, QUIT TO LOBBY. Pausing freezes the game exactly like the tutorial does, and pressing pause twice never stacks menus.
- The bar is about 130 px shorter than the old header, so the board sits higher on small phones.
- New test `hud_screen` (sandbox `phase_48_hud_sandbox`), added to RUN_TESTS.bat.

Not run in Godot here. Still to judge on a device: how the bar and board fit together on a small phone, the duplicate score some games draw inside the board, and whether time-based games resume smoothly after a long pause. Please run `hud_screen` and send the log.
