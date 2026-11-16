# Phase 16 — Fantasy Arcade Rewards & Achievements

Visual-only changes to Rewards Hub, Daily Login Calendar, and Achievements.

- Introduced `_fantasy_reward_card` using the centralized FantasyTheme panel palette.
- Claim-ready cards have cyan accents; claimed or locked cards have muted purple borders.
- Reward headings use gold; eligible rewards use cyan.
- Existing claim callbacks, eligibility checks, counters, currency, save paths and reward calculations are unchanged.

Test: Earn > Rewards Hub, Daily Login, Achievements, claim eligible reward, restart and verify persistence.
Godot runtime not available in this build environment; user-side validation required.
