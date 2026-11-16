# Phase 26 — Perfect Stack rebuilt as a balance game, 50 levels

## What changed in the game
The old Perfect Stack (a block that is trimmed when it overhangs) is gone. You now stack **blocks of different sizes and weights**
and the goal is to **keep the tower from toppling**.
- Blocks slide across the top; tap DROP BLOCK to place the current one. The **next block** is shown in the top-left corner.
- Blocks come in different widths and heights. From about level 13 some are **heavy** (dark stone with rivets, twice the weight).
- A block lands on the highest block under it. Nothing is trimmed any more.
- **Toppling rule** (checked for every block after every drop): take that block plus everything resting on it; if their combined
  centre of mass is further past the edge of what the block stands on than the level's **grip** allows, that block falls and takes its
  load with it. Weight matters: a heavy block placed off-centre drags the middle of the whole pile with it, so even the blocks far
  below can go. Putting the heavy block near the middle, or balancing it with a block on the other side, keeps the tower up.
- The first block always lands centred on the table.
- Score = number of blocks the tower holds when the round ends. The round ends when the tower topples, a block misses the tower
  completely, or you reach the level's tower cap. The status line tells you if the tower is STURDY, WOBBLY or in DANGER (and the tower
  visibly sways when it is close to going).
- The sliding block only travels a short lane (the table plus 70 px each side, widened by 35%), so one pass takes roughly 1.5-2 seconds on level 1 and less later.
- The camera scrolls up with the tower.

## How levels differ (`data/levels/stack.json`, made by `tools/gen_stack_levels.py`)
Each level sets: table width, narrowest and widest block, tallest block, share of heavy blocks, **grip** (px of forgiveness),
start speed / speed gain / speed cap, and the tower cap. Everything that makes a level harder only moves in the harder direction.
| Level | Goal (blocks) | 3 stars | Table | Block widths | Heavy | Grip | Start speed |
|---|---|---|---|---|---|---|---|
| 1 | 4 | 6 | 210 | 76-186 | none | 9.8 | 185 |
| 10 | 7 | 11 | 200 | 70-192 | none | 8.8 | 197 |
| 20 | 9 | 14 | 189 | 64-199 | 4% | 7.6 | 209 |
| 30 | 12 | 18 | 178 | 57-205 | 10% | 6.5 | 222 |
| 40 | 15 | 23 | 167 | 51-212 | 17% | 5.4 | 235 |
| 50 | 18 | 26 | 156 | 45-218 | 23% | 4.2 | 248 |
Tier names in the objective text: First Blocks (1-5), Mixed Sizes (6-10), Heavy Stones (11-20), Narrow Towers (21-30), Sky Spire (31-40),
Storm Tower (41-49), Master's Spire (50).

## How the levels were calibrated (assumptions, not measurements)
`tools/gen_stack_levels.py` contains a Python copy of the balance rules and plays simulated games:
- Both simulated players aim at whichever of 7 candidate positions leaves the tower most stable (the average player only 70% of the
  time, otherwise they centre the block), then miss the aim point by Normal(0, sqrt((sigma_t x speed)^2 + 3^2 + plan^2)) px with
  sigma_t = 80 ms (average) / 50 ms (skilled), plan error 8 px / 2 px. Neither uses the "next block" preview, which real players can.
- All difficulty knobs move together along one smooth schedule; goals climb 4 -> 18. Modelled average-player clear rate:
  level 1 99%, 10 93%, 20 84%, 30 59%, 40 36%, 50 17% (skilled: 100% -> 60%). Level 50 is harder than the 30% target I used for other games.
- I tried a first model with much more precise players and it made every level trivially easy, so the noise numbers above are a
  guess toward "typical phone player". They are the most likely thing to need adjusting once you have played.

## Decisions that change existing behaviour (please read)
1. **The game itself changed.** Progress, coins and stars already earned in Perfect Stack are kept, but level numbers mean something new:
   goals are now blocks held (level 1 = 4, level 50 = 18) and old stars were earned on the trimming version.
2. The score is blocks held, not tower height in pixels, so a tall thin block counts the same as a flat wide one.
3. The result also reports `toppled`, `min_margin` (smallest stability margin seen) and `completed_tower` for later challenges.

## Not verified
Nothing here has been run in Godot. The Python simulation and a Python mirror of the validator were run (0 errors); the new GDScript only passed
the static check, and I hand-checked the arithmetic of every rule test. Riskiest parts: how readable "weight" is on screen
(heavy blocks are dark stone; there is no centre-of-mass marker yet), the topple animation, and whether the rules feel fair when you
play (blocks can look stable and still fall, because the rule uses weight, not just shape).
