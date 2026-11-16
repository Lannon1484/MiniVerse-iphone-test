# Phase 10 — Fantasy Arcade game objects

This pass introduces one shared GDScript surface library at `scripts/fantasy_arcade_objects.gd`.

- Number Merge: 2/4/8/16+ tiles use saturated Fantasy Arcade colors, gold edging, high-contrast white numbers and a selected-tile highlight. New Board and How to Play use the same reusable surface language.
- Perfect Stack: its block colors now use the official Fantasy Arcade palette. Its existing draw routines, physics, placement and scoring are unchanged.
- Forge Master and the other 14 games: preserved unchanged for subsequent art passes.
- Phase 9 backgrounds, game cards, HUDs, progression and save scripts retained.

Manual QA: run Number Merge, tap and merge matching adjacent tiles, select/deselect, restart; run Perfect Stack and verify block visibility and drops; run Forge Master and verify no regressions. Godot execution was not available in the build environment.
