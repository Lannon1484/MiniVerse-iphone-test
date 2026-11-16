# MiniVerse — Local Test Guide (Phase 21 build)

## Setup (Windows 11)
1. Unzip this folder anywhere.
2. Put `Godot_v4.7.2-stable_win64.exe` and `Godot_v4.7.2-stable_win64_console.exe` either inside this folder or in the folder above it.
3. Double-click **RUN_GAME.bat** to play, or **OPEN_EDITOR.bat** to open the project in the editor.
   The first launch imports artwork and audio and can take a minute.

## Automated checks
Double-click **RUN_TESTS.bat**. It runs 5 save/progression/reward tests, launches all 17 games at levels 1, 5 and 20,
and runs the gameplay probes. Every test uses a throw-away user-data folder, so your real save is never touched.
Results: `test_results\summary.txt`. If something fails, send me the failing `.log` file from `test_results\`.

## What changed in this build
- Safer saving: writes a temp file, verifies it, keeps the previous save as `miniverse_save.json.bak`, then swaps it in.
- If the main save is unreadable the game recovers from the backup instead of starting from zero.
- The first time a pre-v2 save is loaded, an untouched copy is kept as `miniverse_save.pre_v2.json`.
- "Erase Local Progress" also deletes those backup copies.
- Save files now carry `save_version`.
- New test `tests/save_safety_test.gd`; launcher scripts; `tools/static_check.py`; project icon; project feature tag set to 4.7.
- No gameplay, artwork, scoring, or reward rules were changed.

## Manual checklist (about 15 minutes)
Window is portrait 540x960. Check each item and note anything odd.
- [ ] Studio intro plays, then the lobby shows. No red errors in the editor Output panel.
- [ ] Library lists all 17 games with artwork. Open each and play a few seconds.
- [ ] Touch/mouse input works in every game. Pause or return to the lobby works.
- [ ] Win a round: results screen shows stars, coins, XP. Replay does not double the first-clear reward.
- [ ] Lose a round: Retry works and no completion reward is given.
- [ ] Close and reopen the game: coins, XP, stars and equipped cosmetics are still there.
- [ ] Daily login claim, daily missions, weekly challenges, achievements claim once only.
- [ ] Shop purchase deducts coins once; equip persists after restart.
- [ ] Settings > Erase Local Progress resets everything.
- [ ] Save recovery: close the game, open `%APPDATA%\Godot\app_userdata\MiniVerse\miniverse_save.json` in Notepad, type garbage at the top, save, relaunch. Progress should come back from the backup.

## Known limits (unchanged from the audit)
- Levels still cap at 20 per game and stars are saved per game, not per level.
- The 50-game / 50-level expansion, ads, IAP, leaderboards and the new art assets are later phases.
- I could not run Godot in my environment, so none of the above has been executed by me yet.


---
# Phase 22 additions

## New automated tests (run by RUN_TESTS.bat)
- `level_data`: validates all 50 Memory Match levels, then plays the real game: level 50 reshuffle, perfect-play win,
  move-limit failure, time-limit failure.
- `level_progression`: per-level stars, first-clear bonus paid once, level cap of 50 for Memory Match and 20 for the rest.
- `smoke_memory_L11 / L25 / L35 / L45 / L50`: Memory Match launches at those levels.

## Manual playtest (about 10 minutes)
Double-click **PLAY_LEVEL_PLAYGROUND.bat**, pick a level, press START. Nothing is saved.
- [ ] Level 1 and 10 feel exactly like the old Memory Match.
- [ ] Level 13: the Moves counter shows "x / limit". Is the limit fair?
- [ ] Level 25: a Time counter appears and counts down after the preview.
- [ ] Level 35: make 6 mistakes. The cards should reshuffle with a "THE CARDS SHUFFLED!" message.
- [ ] Level 50: hard but possible?
- [ ] Failing (limits or time) shows the normal results screen with Retry.
Tell me which levels felt too hard or too easy and I will retune the numbers.
In the real game: clear a level twice. The second clear should NOT show "FIRST CLEAR".

---
# Phase 23 additions (Forge Master)
- New automated tests: `forge_levels` (data validation, perfect-play score equals the data's maximum on levels 1, 12, 21, 35, 50,
  target drift, missed strike) and `smoke_forge_L11 / L25 / L35 / L45 / L50`.
- Manual: **PLAY_LEVEL_PLAYGROUND.bat**, choose Forge Master, try levels 1, 10, 20, 21, 31, 41, 50.
- [ ] Levels 1-10 feel identical to before.
- [ ] Level 21: gold zone is wide and the target jumps between left and right.
- [ ] Level 31+: the gold zone slowly sways. Is it fair, or too distracting?
- [ ] Level 50: hard but possible?
- [ ] The goal shown on the results screen matches the level's objective.

---
# Phase 24 additions (Fast Fingers and Whack-a-Mole)
- New automated tests: `reaction_levels` (data validation for both games, levels 1-10 keep shipped goals and rules, real games
  on levels 1/25/35/45 for Fast Fingers and 1/25/35/50 for Whack-a-Mole: expiry, decoys, drift, multiple moles, snake penalty)
  and `smoke_fast_L11 / L25 / L35 / L45 / L50`, `smoke_whack_L11 / L25 / L35 / L45 / L50`.
- Updated tests: `level_data` and `level_progression` now use Color Sort as the "not converted yet" example; the Whack-a-Mole
  gameplay probe uses the new per-slot state.
- Manual: **PLAY_LEVEL_PLAYGROUND.bat**, pick Fast Fingers or Whack-a-Mole.
- [ ] Levels 1-10 of both games feel identical to before.
- [ ] Fast 11-20: is the new goal ramp fair? (these goals are higher than before)
- [ ] Fast 21: targets vanish after about 2 seconds and the combo resets. Is it readable?
- [ ] Fast 31: red X decoys appear. Is the X clear enough? Does a tap on it feel fair?
- [ ] Fast 41: targets drift. Still hittable on a phone-size window?
- [ ] Whack 21-30: moles feel quicker but fair.
- [ ] Whack 31: two moles at once. Does it feel exciting or chaotic?
- [ ] Whack 50: three moles. Hard but possible?
- [ ] The goal on the results screen matches the level objective.
Tell me which levels felt too hard or too easy and I will retune the numbers.

---
# Phase 25 additions (Number Merge, rebuilt as a sliding game)
- New automated test `merge_levels`: data validation, goals rise on all 50 levels, star rules (fewer moves is better, an undo
  costs the third star), the slide rules (merge once per tile, direction, nothing-moved), one real move, undo, winning,
  a locked board (waits for an undo, otherwise ends), spawn mix. Plus `smoke_merge_L11 / L25 / L35 / L45 / L50`.
- The gameplay probe for Number Merge now performs a real swipe.
- Manual: **PLAY_LEVEL_PLAYGROUND.bat**, choose Number Merge.
- [ ] Swipe with the mouse (drag inside the board), try the arrow keys / WASD, and the LEFT / UP / DOWN / RIGHT buttons.
- [ ] Level 1: three tiles at the start, target 20, finishes in about 6 moves.
- [ ] Do equal tiles merge only once per swipe? (2,2,2,2 slides to 4,4.)
- [ ] UNDO: takes back your last move only; the button shows how many you have left.
- [ ] Get stuck on purpose (a full board): with undos left the game waits for you; with none it ends.
- [ ] Level 20 (target 700) and level 50 (target 1935): long enough? fun?
- [ ] The tile art and numbers look right above 1024 (smaller font).
Tell me how the swipe feels. That is the part I could not test without Godot.


# Phase 26 additions (Perfect Stack, balance redesign, 50 levels)
- New automated test `stack_levels`: data validation, goals never fall, balance rules (landing on the highest block, overhang with and
  without grip, a heavy block that makes a block fall, a load that makes a LOWER block fall, a miss), the real game (first block centred,
  topple ends the round, miss, tower cap, restart, level 50 rules) and the camera scroll. Plus `smoke_stack_L11 / L25 / L35 / L45 / L50`.
- Manual: **PLAY_LEVEL_PLAYGROUND.bat**, choose Perfect Stack.
- [ ] Level 1: wide blocks, forgiving. Does it feel fair when a block is a bit off-centre?
- [ ] Can you SEE why the tower fell? Does the sway (WOBBLY / DANGER text and the shaking blocks) warn you in time?
- [ ] Heavy blocks (dark stone, from about level 13): is it clear they weigh more?
- [ ] The NEXT box (top-left): readable? Does knowing the next block help you plan?
- [ ] Past about 12 blocks: does the camera follow smoothly and keep the moving block visible?
- [ ] Level 30 / 40 / 50: hard but fair? Is level 50 too hard?
Tell me if the tower ever falls when it looked fine (or stands when it looked wrong). That is the part I could not test without Godot.


# Phase 27 additions (Color Sort, 50 levels)
- New automated test `sort_levels`: data validation, pour rules, every level's layout (4 of each colour, fits 10 tubes, not pre-solved),
  every level's stored solution replayed to par, star thresholds, the real game (level 1 pours, undo, solve, finished event; levels 10 and 50 load
  the right number of tubes, colours and par). Plus `smoke_sort_L11 / L25 / L35 / L45 / L50`.
- Manual: **PLAY_LEVEL_PLAYGROUND.bat**, choose Color Sort.
- [ ] Level 1-4: the same puzzles as before. Level 5+: different every level (before, they were all the same).
- [ ] Levels 16+ (6+ colours): can you tell every colour apart? Say which pairs look alike (red/orange/pink, silver/blue).
- [ ] Level 41-50: 8 colours, 10 tubes, only 1 empty tube. Do the tubes fit on screen and are they easy to tap?
- [ ] The move counter shows "3 STARS: x OR FEWER". Is par reachable by you, or only by a computer?
- [ ] Is the difficulty rising smoothly? Does any level feel much harder or easier than its neighbours?
Tell me about colours that look alike and how the 10-tube screen feels. That is the part I could not test without Godot.


# Phase 28 additions (Neon Snake, 50 levels)
- New automated test `snake_levels`: data validation (goal, speed, stones never get easier; stones outside the start area; arena connected), points formula, stars,
  the real game (goal reached does not end the run, perfect count ends it with the 3-star score, crash before / after the goal, stones at level 50 block the
  snake and never get a star on them, speed limits, legacy fallback). Plus `smoke_snake_L11 / L25 / L35 / L45 / L50`.
- Manual: **PLAY_LEVEL_PLAYGROUND.bat**, choose Neon Snake.
- [ ] Level 1: slow and forgiving. Do 3 stars feel like a quick win?
- [ ] After the goal the "LEVEL CLEARED" text appears and you can keep playing. Is it clear that more stars mean a 3rd star?
- [ ] Level 12-20: first stones. Can you see them clearly? Do they feel fair?
- [ ] Level 30 / 40 / 50: how fast does it feel? Is level 40 hard but fair? Is level 50 impossible for you?
- [ ] Stars never appear inside a stone, and no stone traps the snake at the start.
Tell me the level where it stops being fun. That is the part I could not test without Godot (my player model is only a guess).


# Phase 29 additions (Connect Dots, 50 levels)
- New automated test `dots_levels`: data validation (board never shrinks, dots on distinct cells, stored solution covers every cell), star rule (full board = 3, otherwise 2),
  the real game (level 1 solved by drawing its stored solution, a crafted puzzle joined without filling = 2 stars, crossing another path is refused, levels 25 and 50 solved
  from their stored solutions, fallback to the original puzzle when a level has no data). Plus `smoke_dots_L11 / L25 / L35 / L45 / L50`.
- Manual: **PLAY_LEVEL_PLAYGROUND.bat**, choose Connect Dots.
- [ ] Level 1-5 (5x5): easy? Can you see why a level gives 2 stars and what gets you 3?
- [ ] Level 11 (6x6), 25 (7x7), 45 (8x8): are the dots big enough to hit with a finger? Do the lines look right?
- [ ] Colours: any two that look alike (blue/cyan, pink/orange, silver/gold)?
- [ ] Is "fill every cell" a fun goal, or frustrating? Should 2 stars be enough to move on (it is now)?
- [ ] Levels 41-49: do they feel harder than 33-40, or just bigger?
Tell me which levels feel too easy or too hard. That is the part I could not test without Godot (there is no player model for this game).


# Phase 30 additions (Sky Hopper, 50 levels)
- New automated test `hopper_levels`: data validation (every knob only gets harder, every jump within reach), landing inside / just outside the platform width,
  the goal keeps the run going, the summit score ends it as cleared, a fall before the goal reports not cleared, a star's value, moving platforms slide,
  crumbling platforms break and stop bouncing (and never two in a row), fallback without data. Plus `smoke_hopper_L11 / L25 / L35 / L45 / L50`.
- Manual: **PLAY_LEVEL_PLAYGROUND.bat**, choose Sky Hopper.
- [ ] Level 1-5: easy and wide? Is "SCORE n / goal" clear?
- [ ] Level 12-20: blue moving platforms. Can you tell they move before you jump? Fair?
- [ ] Level 22-30: orange crumbling platforms. Is it clear they break? Do they feel fair?
- [ ] Level 40 / 50: narrow platforms. Hard but fair, or impossible?
- [ ] Touch steering still feels the same as before?
Tell me the level where it stops being fun. That is the part I could not test without Godot (my player model is a guess).

# Phase 31 additions (Rhythm Rush, 50 levels)
- New automated test `rhythm_levels`: data validation (tempo and windows only get harder, legal charts, goals never fall and are reachable), chart-driven notes, a tap outside the window scores nothing, a perfect tap, a missed note, a perfect run equals max_score, a round with no taps scores 0, level 50 chords, fallback without data. Plus `smoke_rhythm_L11 / L25 / L35 / L45 / L50`.
- Manual: **PLAY_LEVEL_PLAYGROUND.bat**, choose Rhythm Rush.
- [ ] Level 1-4: 2 lanes, slow and forgiving? Is "SCORE n / goal" clear?
- [ ] Level 10-20: off-beat notes. Fun or confusing?
- [ ] Level 25-35: chords. Can you tap two lanes at once on your device?
- [ ] Level 45 / 50: possible for a good player? Is the falling time enough to read the notes?
Tell me the level where it stops being fun. That is what I could not test without Godot.

# Phase 32 additions (Neon Dodge, 50 levels)
- New automated test `dodge_levels`: data validation (hazards only get faster / denser / smarter, goals never fall, goal below the round length), goal keeps the run going, surviving the round finishes as cleared (full), a hit before the goal is not cleared, a hit after it still is, aimed and drifting hazards, wall structure and the quiet 0.8 s after it, fallback without data. Plus `smoke_dodge_L11 / L25 / L35 / L45 / L50`.
- Manual: **PLAY_LEVEL_PLAYGROUND.bat**, choose Neon Dodge.
- [ ] Level 1-5: calm and clear? Does the HUD (goal, round length) make sense?
- [ ] Level 6-12: do aimed hazards feel fair, or like the game is cheating?
- [ ] Level 21-30: walls. Can you see the gap early enough and reach it?
- [ ] Level 41-50: 1-slot gaps. Possible on a phone?
Tell me the level where it stops being fun. That is what I could not test without Godot.

# Phase 33 additions (Tile Slide, 50 levels)
- New automated test `slide_levels`: data validation (legal boards, every stored solution replayed and solves in par moves, boards only grow), the real game builds 3x3 / 3x4 / 4x4 boards, loads the fixed puzzle, ignores far taps, replaying the stored solution finishes with 500 points and 3 stars (levels 1, 25, 50), restart keeps the same puzzle, extra moves cost 8 points each, fallback without data. Plus `smoke_slide_L11 / L25 / L35 / L45 / L50`.
- Manual: **PLAY_LEVEL_PLAYGROUND.bat**, choose Tile Slide.
- [ ] Level 1-5: easy and clear? Does the status line (best / 3-star moves) make sense?
- [ ] Level 21-30: 3x4 board fits the screen and tiles are easy to tap?
- [ ] Level 31-50: 4x4 board; is 3 stars realistic? Is it too hard?
Tell me the level where it stops being fun. That is what I could not test without Godot.

# Phase 34 additions (Fruit Catch, 50 levels)
- New automated test `fruit_levels`: data validation (rounds only get longer, objects faster / denser, bombs more likely, basket narrower, goals never fall), plain and golden fruit scoring, catch width inside / outside, goal keeps the round going, a bomb before / after the goal, the round clock, spawn shares of bombs / golden / swaying objects at level 50, swaying movement, fallback without data. Plus `smoke_fruit_L11 / L25 / L35 / L45 / L50`.
- Manual: **PLAY_LEVEL_PLAYGROUND.bat**, choose Fruit Catch.
- [ ] Level 1-5: calm, clear? Does "SCORE n / goal" make sense?
- [ ] Level 6-15: can you tell golden fruit apart? Is it worth chasing?
- [ ] Level 16-30: swaying objects. Fair, especially swaying bombs?
- [ ] Level 40-50: the basket is narrow and fast things fall. Hard but fair, or impossible?
Tell me the level where it stops being fun. That is what I could not test without Godot.

# Phase 35 additions (Bubble Burst, 50 levels)
- New automated test `bubble_levels`: data validation (legal start boards, colours / shots / rows never fall, new rows only get more frequent, goals never fall), fixed start board loaded, a match of 3 = 45 points, a match of 4 plus falling bubbles, a miss sticks below the lane, a full lane refuses the shot, running out of shots below the goal, the goal keeps the round going and the 3-star score ends it, a new row after `push_every` shots at level 25, fallback without data. The result signal now has 3 arguments. Plus `smoke_bubble_L11 / L25 / L35 / L45 / L50`.
- Manual: **PLAY_LEVEL_PLAYGROUND.bat**, choose Bubble Burst.
- [ ] Level 1-5: clear and calm? Does "SCORE n / goal" make sense and does the round NOT end at the goal?
- [ ] Level 9-20: 4 colours; does it feel fair?
- [ ] Level 21-35: new rows. Is "NEW ROW IN n" clear? Does the pressure feel fair?
- [ ] Level 40-50: possible?
Tell me the level where it stops being fun. That is what I could not test without Godot.

# Phase 36 additions (Rune Runner, 50 levels)
- New automated test `runner_levels`: data validation (run length, speed, spawn rate, crystal / wall / golden shares never get easier, goals never fall), a rune scores 12, a golden rune scores its value, a rune or crystal in another lane does nothing, a point per second survived, a crystal ends the run (cleared only at or above the goal), the run ends after its length, only runes in the first 3 seconds, walls at level 50 (two crystals, reachable free lane), fallback without data. The result signal now has 3 arguments. Plus `smoke_runner_L11 / L25 / L35 / L45 / L50`.
- Manual: **PLAY_LEVEL_PLAYGROUND.bat**, choose Rune Runner.
- [ ] Level 1-5: calm, only single objects? Does "SCORE n / goal" make sense?
- [ ] Level 5-10: do golden runes stand out?
- [ ] Level 10-30: walls. Is the free lane always reachable?
- [ ] Level 40-50: possible?
Tell me the level where it stops being fun. That is what I could not test without Godot.

# Phase 37 additions (Gem Blocks, 50 levels - all games now have 50)
- New automated test `gems_levels`: data validation (start boards only gain gems and never start with a full line, single chance never rises, big shapes never fall, goals never fall), the start board and goal load, HUD shows goal and 3-star score, single gem = 5 points, a full row = +40, a row and a column together = +80, a shape that does not fit is refused, reaching the goal does NOT end the round, the 3-star score ends it as cleared, no room left (after / below the goal), the shape mix follows `single_chance` and `big_bias`, level 50 start board and a first set that always has a legal move, fallback without data. The result signal now has 3 arguments. Plus `smoke_gems_L11 / L25 / L35 / L45 / L50`.
- Updated tests: `level_data` and `level_progression` now check a made-up game id for "no level data keeps the 20-level cap", because every real game has data now.
- Manual: **PLAY_LEVEL_PLAYGROUND.bat**, choose Gem Blocks.
- [ ] Level 1-5: gentle? Does "SCORE n / goal  3 STARS AT n" make sense and does the round go on after the goal?
- [ ] Level 10-20: do the start gems and the missing single gem start to matter?
- [ ] Level 30-40: can you still get a first set that fits? Does the game feel fair rather than random?
- [ ] Level 45-50: possible?
Tell me the level where it stops being fun. That is what I could not test without Godot.

# Phase 38 additions (art pass part 1: icons, three cards, backdrops, gem cells)
- No new automated test (art only). Run RUN_TESTS.bat as usual to make sure nothing broke.
- Manual look:
- [ ] Bottom tab bar: are the five icons (home, games, earn, shop, profile) crisp and clear?
- [ ] Games library: do Gem Blocks, Rune Runner and Forge Master cards match the others?
- [ ] Play each of the 17 games: does the new background help or fight with the board/HUD? Tell me which games.
- [ ] Gem Blocks: do the gems and the empty squares look right? Can you tell filled from empty at a glance?
Screenshots of anything ugly help me most.

## Phase 39 additions

`home_screen` (tests/home_screen_test.gd) builds the new Home and checks its structure.
Manual checklist: hero art shows fully; PLAY A RANDOM GAME works; Games/Earn/Shop tiles open the right screens;
Daily Challenge card shows game art, bonus text and launches the game; player card intact (banner/decor buttons);
RECENTLY PLAYED shows up to 3 tiles that launch the game; Favorites/Profile buttons work;
header wordmark and gear icon look right; the new backdrop looks fine on Library, Shop, Profile, Settings.

## Phase 40 additions

`library_screen` (tests/library_screen_test.gd) checks the browsing rules with a pretend 50-game catalogue
(filters, search, sorting, paging) and then the real Library screen (chips, sort, show more, search, favorites, game page).
Manual checklist: banner and summary; search narrows the list while the keyboard stays open; chip row scrolls sideways;
SORT cycles; tiles show level progress; tapping a picture opens the game page; heart toggles and keeps your place;
PLAY launches; SHOW MORE adds tiles; the coming-soon card sits at the end of ALL; collection buttons open their pages.

## Phase 41 additions

`shop_screen` (tests/shop_screen_test.gd) checks the shop rules, then the screen: landing tiles and owned counts, themes list
(equipped / buy / locked), a failed purchase message, buying a theme, the OWNED and AVAILABLE filters, avatars, effects and the back button.
Manual checklist: banner and wallet; four tiles open the right pages; tabs and filter chips; equipped card has a gold border;
locked item is greyed with its level; buying updates coins and the card; the message box appears and clears when you change category;
FRAMES & BADGES opens Profile > Customize.

## Phase 42 additions

`profile_screen` (tests/profile_screen_test.gd) checks the tab/back rules, then the screen: banner, tabs, overview stat tiles,
the nine Customize tiles (every sub-page opens), Progress, and the paged Games list.
Manual checklist: banner and XP bar; tabs highlight correctly (also on sub-pages); stat tiles; tiles open their pages and the
back button returns; Showcase now has a back button; Games rows open the game page; SHOW MORE keeps your scroll position.

## Phase 43 additions

`settings_screen` (tests/settings_screen_test.gd) checks the settings rules, then the screen: tabs, sound / haptics / reduce-motion
toggles, volume (and that the Master audio bus follows it), saving and reloading, the Look tab and backgrounds page, the paged tutorial
picker, reset one game (with confirm and cancel), erase everything, and the About page.
Manual checklist (on a phone): volume - / + changes loudness in games; haptics buzz on taps and a win (and stop when off);
reduce motion removes confetti and sparkles; legal buttons say "coming before release" until URLs are set;
after ERASE EVERYTHING the game really is fresh but your volume/haptics choices stay.

## Phase 44 additions
- `earn_screen` - the Earn tab: rules (task states, login calendar, achievement filters and paging), the six-tile hub with captions and ready badges, the login calendar and claim, missions (CLAIM and PLAY buttons), claim-all, weekly challenges, achievements (filters, SHOW MORE), events, and BACK TO EARN. Expected last line: `QA_ALL_PASS earn_screen`.

## Phase 45 additions
- `frames_screen` - the Avatar Frames page: rules, preview, five frame cards, disabled EQUIPPED button, not-enough-coins message, buying (130 -> 10 coins), free re-equip, back button. Expected last line: `QA_ALL_PASS frames_screen`.

## Phase 46 additions
- `profile_pages` - name styles, identity, decorations, banners, badges, titles, showcase (paging, featuring), collection (claim all), milestones, and every Customize page opening with a back button. Expected last line: `QA_ALL_PASS profile_pages`.

## Phase 47 additions
- `results_screen` - results rules; a win (hero, three stars, record chip, meter, rewards, buttons right after the hero, notices after), a miss on a puzzle game, the challenge alert and COLLECT REWARDS, reduce motion, and the home button. Expected last line: `QA_ALL_PASS results_screen`.

## Phase 48 additions
- `hud_screen` - HUD rules; the HUD bar on Fast Fingers (score and time follow the game), pause and resume, no stacked menus, HOW TO PLAY, RESTART LEVEL, plus the stats of Sky Hopper (goal), Forge Master (strikes) and Color Sort (moves only), the back button and QUIT TO LOBBY. Expected last line: `QA_ALL_PASS hud_screen`.

## Phase 49 additions (batch A: Pulse Pop, Stop the Clock, Lantern Lights, Pipe Flow)
- `pulse_game`, `clock_game`, `lights_game`, `pipes_game` - all use `newgame_test.gd --game=<id>`. Each checks the 50-level data through `LevelData.validate`, the game's rules (timing grades, points, angles, flip patterns, pipe flow), then plays the real game through its public functions (a perfect pop, a decoy, a strike, the stored solution, pinned tiles, hints, reset) and that every level range starts cleanly. Expected last lines: `QA_ALL_PASS newgame_pulse`, `..._clock`, `..._lights`, `..._pipes`.
- `newgames_main` - the four games inside the real app: listed (21 games), art and tutorial present, launch, HUD stats, pause/resume, restart, and results: below-goal is not a clear, goal = 2 stars, three-star score = 3 stars, puzzles clear by solving, first-clear coins, level unlocks, and the Library lists them under the right categories. Expected last line: `QA_ALL_PASS newgames_main`.
- `smoke_*` and `probe_*` now also run for `pulse`, `clock`, `lights` and `pipes` (levels 1, 5, 11, 20, 25, 35, 45, 50 and the level-3 probe).

## Phase 50 additions (batch B: Crystal Slicer, Echo Tiles, Paint Flood, Ice Glide)
- `slicer_game`, `echo_game`, `flood_game`, `glide_game` - `newgame_test.gd --game=<id>`: 50-level validation, the rules (swipe hit-test, bonus, echo order and reverse, flood region, slide and shortest route), every stored solution, then the real game through its public functions (slices, bombs, misses, lives, reverse order, RESET, win and lose results, stars). Expected last lines: `QA_ALL_PASS newgame_slicer`, `..._echo`, `..._flood`, `..._glide`.
- `newgames_main` now covers all eight new games: 25 listed, art, tutorial, HUD stats (Crystal Slicer SCORE/GOAL/TIME, Echo Tiles ROUND/LIVES, Paint Flood and Ice Glide MOVES), pause/resume, results for Crystal Slicer and Echo Tiles, and the PUZZLE category. Expected last line: `QA_ALL_PASS newgames_main`.
- `smoke_*` and `probe_*` also run for the four new ids.

## Phase 51 additions (batch C: Meteor Mender, Lantern Lift, Gate Sorter, Flash Count)
- `mender_game`, `lift_game`, `sorter_game`, `flash_game` - `newgame_test.gd --game=<id>`: 50-level validation, the rules, then the real game through its public functions (taps, big meteors, shields, gate flight and crashes, belt sorting, strikes, streaks, dot flashes, answers, lives, win and lose results, stars). Expected last lines: `QA_ALL_PASS newgame_mender`, `..._lift`, `..._sorter`, `..._flash`.
- `newgames_main` now covers all twelve new games (29 listed, 21 to come, HUD stats incl. LIVES, results for the four reflex games). Expected last line: `QA_ALL_PASS newgames_main`.
- `smoke_*` and `probe_*` also run for the four new ids.

## Phase 52 additions (batch D: Crystal Swap, Mirror Maze, Rune Squares, Number Trail)
- `swap_game`, `mirror_game`, `runes_game`, `trail_game` - `newgame_test.gd --game=<id>`: 50-level validation (Mirror Maze re-proves par, Rune Squares re-proves a unique solution), the rules, every stored solution or path, then the real game through its public functions (select and swap, turning mirrors, placing runes with ERASE / HINT / RESET, drawing and stepping back on the trail, results and stars). Expected last lines: `QA_ALL_PASS newgame_swap`, `..._mirror`, `..._runes`, `..._trail`. The mirror level validation does a subset search per level, so `mirror_game` may take a few seconds longer than the others.
- `newgames_main` now covers all sixteen new games (33 listed, 17 to come, MOVES on the four puzzles, puzzle results for all of them). Expected last line: `QA_ALL_PASS newgames_main`.
- `smoke_*` and `probe_*` also run for the four new ids.

## Phase 52.2 additions (tutorial rewrite)
- `tutorial_screen` - tutorial data for all 33 games, paging rules, the card (BACK / NEXT / SKIP, closes once, Reduce Motion), opening and closing it in the app (freeze, seen flag, no stacked cards) and a card for every game. Expected last line: `QA_ALL_PASS tutorial_screen`.
- `hud_screen` and `newgames_main` were updated for the new card. The `Infinite loop detected ... set_loops()` error should no longer appear in their logs.

## Phase 53 additions (batch E: Block Fit, Orbit Shot, Cannon Cove, Meadow Golf)
- `blocks_game`, `orbit_game`, `cove_game`, `golf_game` - `newgame_test.gd --game=<id>`: 50-level validation (every stored Block Fit placement and Meadow Golf stroke is replayed), the rules, the game's own controls, a full clear at par (puzzles) or a scripted bot that clears levels 1, 25 and 50 (Orbit Shot, Cannon Cove), stars, and starting on levels 1, 8, 16, 27, 38 and 50. Expected last line of each: `QA_ALL_PASS newgame_<id>`.
- `newgames_main` now covers all twenty new games (37 listed, 13 to come, SHOTS on Orbit Shot and Cannon Cove, MOVES on Block Fit and Meadow Golf). Expected last line: `QA_ALL_PASS newgames_main`.
- `smoke_*` and `probe_*` also run for the four new ids.

## Phase 54 additions (batch F: Bounce Bricks, Sling Sprites, Ricochet Rally, Star Guard)
- `bricks_game`, `sprites_game`, `rally_game`, `guard_game` - `newgame_test.gd --game=<id>`: 50-level validation (every stored Sling Sprites and Ricochet Rally shot list is replayed), the rules, the game's own controls, a full clear at par (puzzles) or a scripted bot that clears levels 1, 25 and 50 (Bounce Bricks, Star Guard), stars, and starting on levels 1, 8, 16, 27, 38 and 50. Expected last line of each: `QA_ALL_PASS newgame_<id>`.
- `newgames_main` now covers all twenty-four new games (41 listed, 9 to come, LIVES on Bounce Bricks and Star Guard, MOVES on Sling Sprites and Ricochet Rally). Expected last line: `QA_ALL_PASS newgames_main`.
- `smoke_*` and `probe_*` also run for the four new ids.

## Phase 55 additions (batch G: Treasure Maze, Herd Home, Lane Defender, Bumper Bounce)
- `maze_game`, `herd_game`, `lane_game`, `bumper_game` - `newgame_test.gd --game=<id>`: 50-level validation (every stored maze and herd route and every bumper plan is replayed), the rules, the game's own controls (steps, walls, undo, turrets, launches), a full clear at par (puzzles), a scripted bot (Lane Defender) or the stored launch plan (Bumper Bounce) on levels 1, 25 and 50, stars, and starting on levels 1, 8, 16, 27, 38 and 50. Expected last line of each: `QA_ALL_PASS newgame_<id>`.
- `newgames_main` now covers all twenty-eight new games (45 listed, 5 to come, MOVES on Treasure Maze and Herd Home, LIVES on Lane Defender, BALLS on Bumper Bounce). Expected last line: `QA_ALL_PASS newgames_main`.
- `smoke_*` and `probe_*` also run for the four new ids.

## Phase 56 additions (Claw Grab)
- `claw_game` - `newgame_test.gd --game=claw`: 50-level validation (every stored drop plan is replayed), the rules (bouncing positions, busy claw, grab, miss, end of round), and the game played with the stored plan on levels 1, 25 and 50, stars, and starting on levels 1, 8, 16, 27, 38 and 50. Expected last line: `QA_ALL_PASS newgame_claw`.
- `newgames_main` now covers 29 new games (46 listed, 4 to come, DROPS on Claw Grab). Expected last line: `QA_ALL_PASS newgames_main`.
- `smoke_*` and `probe_*` also run for `claw`.

## Phase 57 additions (batch H: Pair Pyramid, Color Blend, Number Bridges, Dice Quest)
- `pyramid_game`, `blend_game`, `bridges_game`, `dice_game` - `newgame_test.gd --game=<id>`: 50-level validation (every stored solution is replayed), the rules, the game's own controls (taps, undo), a full clear at par on levels 1, 25 and 50, stars, and starting on levels 1, 8, 16, 27, 38 and 50. Expected last line of each: `QA_ALL_PASS newgame_<id>`.
- `newgames_main` now covers all thirty-three new games (50 listed, none to come, MOVES on all four). Expected last line: `QA_ALL_PASS newgames_main`.
- `smoke_*` and `probe_*` also run for the four new ids.

## Phase 58 additions (achievement milestones)
- `profile_pages` now also checks that the game-achievement milestones are 10, 25, 75 and all 200 (50 games x 4 tiers), rising, and that every achievement cosmetic uses one of them. The crown banner and decoration now say "Claim all 200 game achievements"; the old 52 came from 13 games x 4. Expected last line unchanged: `QA_ALL_PASS profile_pages`.
- Note: cosmetics unlocked by claim count are checked live, so a save with 52 to 199 claims no longer owns the crown, and one with 20 to 24 no longer owns the star.

## Phase 59 additions (monetization, mock providers only)
- New test `monetization` (RUN_TESTS.bat). It checks the pure rules (one-time products bought once, repeated transaction ids ignored, restore never re-pays coins, ad cooldown and daily cap, bonus clamping, bad save data cleaned), the mock store and ad modes, then the in-game Coin Store, the results-screen bonus ad, Restore Purchases in Settings, and a save/load round trip.
- Everything is a mock: nothing charges real money and no real ads are shown. Real store and ad SDKs are NOT integrated yet.
- By hand: Shop > COIN STORE (TEST MODE notice, four products, free-coins ad, restore); Settings > About > PURCHASES > RESTORE; a won round shows "WATCH AN AD: +N BONUS COINS" once.

# Note on a stuck RUN_TESTS.bat
If a test hits a script error half-way, Godot used to wait forever and the window sat still. Every `*_levels_test.gd` now has a 3-minute watchdog: it prints `QA_FAIL watchdog` and the run goes on, so you get a FAIL plus a log (look for `SCRIPT ERROR` in `test_logs\<name>.log`) instead of a frozen window.
