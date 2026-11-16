#!/usr/bin/env python3
"""Generates data/levels/snake.json (50 Neon Snake levels).

Run from the project folder:  python tools/gen_snake_levels.py [--table] [--fast]      (about a minute)
Deterministic (fixed seeds).

Rules a level changes:
  goal        stars (food) to eat to clear the level; the run then goes on until the player crashes or eats `three_eaten`.
  step_start  seconds per move at the start; the snake speeds up by speed_gain per star eaten, never faster than step_min.
  stones      fixed obstacles (none in levels 1-10). Layout is generated per level, keeps the arena connected and
              leaves the start area free; the count never decreases.
Stars: 2 = clear (eat `goal`), 3 = eat `three_eaten` (about 25% more). Scores use the game's own formula (10 + min(eaten, 20) per star).

PLAYER MODEL (tools/snake_sim.py) is an ASSUMPTION, not measured on people. It plays a perfect route but is late with turns
(reaction time), mis-swipes now and then, and gets careless about trapping itself as it grows. mu = 0.30 s average, 0.20 s good.
Win rates printed with --table come from that model only.
"""
import json, math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import snake_sim as S

G = 15
FAST = "--fast" in sys.argv
RUNS = 60 if FAST else 240

def lerp(a, b, t): return a + (b - a) * t

def tier(level):
    for lo, hi, name in [(1,5,"Tutorial"),(6,10,"Easy"),(11,20,"Normal"),(21,30,"Challenging"),(31,40,"Hard"),(41,49,"Expert"),(50,50,"Master")]:
        if lo <= level <= hi: return name

MIN_ANCHORS = [(1, 0.30), (10, 0.245), (20, 0.190), (30, 0.155), (40, 0.138), (50, 0.127)]

def anchor(l, pts):
    for (a, va), (b, vb) in zip(pts, pts[1:]):
        if a <= l <= b: return lerp(va, vb, (l - a) / float(b - a))

def knobs(l):
    d = (l - 1) / 49.0
    goal = int(round(3 + 31 * d ** 1.0))
    three = goal + max(2, int(round(goal * 0.25)))
    step_min = round(anchor(l, MIN_ANCHORS), 3)
    step_start = round(max(step_min + 0.015, lerp(0.32, 0.19, d ** 0.8)), 3)
    gain = round(lerp(0.0020, 0.0038, d), 4)
    nstones = 0 if l <= 10 else int(round(18 * ((l - 10) / 40.0)))
    return goal, three, step_start, gain, step_min, nstones

def stone_cells(n, seed):
    """n stone cells in short walls; start zone clear; arena stays connected, no dead-end pockets."""
    rng = random.Random(seed)
    for attempt in range(400):
        cells = set()
        while len(cells) < n:
            horizontal = rng.random() < 0.5
            ln = min(n - len(cells), rng.choice([1, 2, 2, 3]))
            x, y = rng.randrange(1, G - 1), rng.randrange(1, G - 1)
            wall = [(x + i, y) if horizontal else (x, y + i) for i in range(ln)]
            if any(not (1 <= cx < G - 1 and 1 <= cy < G - 1) for cx, cy in wall): continue
            if any(2 <= cx <= 11 and 5 <= cy <= 9 for cx, cy in wall): continue          # the snake starts here
            if any(abs(cx - sx) <= 1 and abs(cy - sy) <= 1 for cx, cy in wall for sx, sy in cells): continue
            cells.update(wall)
        free = [(x, y) for y in range(G) for x in range(G) if (x, y) not in cells]
        if any(sum(1 for _ in S.free_neighbors(c, cells)) < 2 for c in free): continue
        if S.flood(free[0], set(), cells) != len(free): continue
        return sorted(cells)
    raise RuntimeError("could not place stones")

def build():
    levels, report = [], []
    prev_stones = []
    for l in range(1, 51):
        goal, three, st, gain, smin, ns = knobs(l)
        stones = stone_cells(ns, 1000 + l) if ns else []
        p = {"goal": goal, "three_eaten": three, "step_start": st, "speed_gain": gain, "step_min": smin, "stones": [list(c) for c in stones]}
        sim = {"goal": goal, "three_eaten": three, "step_start": st, "speed_gain": gain, "step_min": smin, "stones": stones}
        avg = S.rates(sim, 0.30, RUNS, l)
        good = S.rates(sim, 0.20, RUNS, l + 500)
        coins = 15 + 2 * l + (50 if l % 10 == 0 else 0) + (150 if l == 50 else 0)
        extra = " (%d stone%s)" % (ns, "" if ns == 1 else "s") if ns else ""
        obj = "%s: eat %d stars%s" % (tier(l), goal, extra)
        levels.append({"level": l, "tier": tier(l), "objective": obj, "params": p,
                       "goal_score": S.points(goal),
                       "stars": {"two_score": S.points(goal), "three_score": S.points(three)},
                       "rewards": {"first_clear_coins": coins}, "unlock": {"requires_level": l - 1}})
        report.append((l, goal, three, st, gain, smin, ns, avg[0], avg[1], good[0], good[1]))
    return {"schema": 1, "game": "snake", "level_count": 50, "levels": levels}, report

if __name__ == "__main__":
    data, report = build()
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data", "levels", "snake.json")
    with open(out, "w", newline="\n") as f:
        json.dump(data, f, indent=1); f.write("\n")
    print("wrote", os.path.normpath(out), len(data["levels"]), "levels")
    if "--table" in sys.argv or True:
        print("lvl goal 3star  step  gain  min  stones | avg: win 3star | good: win 3star")
        for r in report: print("%2d   %2d   %2d   %.3f %.4f %.3f  %2d     %4.0f%% %4.0f%%     %4.0f%% %4.0f%%" % (r[0], r[1], r[2], r[3], r[4], r[5], r[6], r[7]*100, r[8]*100, r[9]*100, r[10]*100))
