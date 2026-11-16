# Phase 45 - Avatar Frames page

The first Profile sub-page in the new Fantasy Arcade layout (the other sub-pages follow the same pattern).

- A preview card: your avatar in the worn frame, its name, "x / 5 unlocked" and your coin balance.
- A 2-column grid of frame cards. Each shows your own avatar wearing that frame, the name, the description and one button: EQUIPPED (greyed), EQUIP, UNLOCK <price>, or NEED <n> MORE when you cannot afford it. Locked frames are dimmed and show the price.
- Buying and equipping rules are unchanged (`_frame_select`). Frames stay cosmetic only.
- `scripts/profile_rules.gd` gained `cosmetic_state`, `coins_missing`, `action_text`, `owned_count`, reusable for banners, name styles and badges.
- `_framed_avatar` takes an optional frame id so any frame can be previewed.
- New test `frames_screen` (sandbox `phase_45_frames_sandbox`), added to RUN_TESTS.bat.

Not run in Godot here; please run `frames_screen` and send the log. The frames are still colored borders (no new frame art yet).
