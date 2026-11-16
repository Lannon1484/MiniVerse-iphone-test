# Phase 8 — Fantasy Arcade Gameplay Frame

- Adds `ui/fantasy_game_frame.gd`, a decorative, input-transparent gold frame around every gameplay scene.
- Adds a third LEVEL counter to the read-only HUD for Number Merge, Perfect Stack, and Forge Master.
- Preserves existing gameplay controls, scoring, rewards, progression and save data.
- Original game counters are still visible during the transition; do not remove them until mobile layout testing is complete.

## Test
Run project.godot with F5. Launch Number Merge, Perfect Stack and Forge Master. Confirm SCORE/HEIGHT, MOVES/BLOCKS/STRIKES, and LEVEL counters; verify touches and return to lobby. Then open several other games to check that the gold frame does not block interactions. Test on iPhone Safari before replacing existing counters.
