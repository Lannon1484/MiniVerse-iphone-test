#!/usr/bin/env python3
"""Generates data/levels/bubble.json (50 Bubble Burst levels).

Run from the project folder:  python tools/gen_bubble_levels.py [--fast]      (about a minute)
Deterministic (fixed seeds).

What a level sets (all keys are in params)
  layout       the starting bubbles, top rows first (colour ids 0-4); the same every time you play the level
  colors       how many colours are in play (3, then 4 from level 9, 5 from level 25)
  shots        how many bubbles you may launch
  push_every   from level 21: every this many shots a new random row appears at the ceiling and pushes everything down one row (0 = never)
goal = score needed to clear the level (2 stars), growing from 260 to 560. three_score = 3 stars (1.55x the goal at level 1, 1.25x at level 50); the round ends when you reach it.
For every level the generator tries 60 random starting layouts and keeps the one where the model's good player clears the goal about as often as planned.
Scoring is unchanged: 15 per popped bubble (+5 for each above 3) and +10 for every bubble that falls.

PLAYER MODEL (tools/bubble_sim.py) is an ASSUMPTION, not measured on people. Win rates printed below come from that model only.
"""
import json, math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from multiprocessing import Pool
import bubble_sim as S

FAST = "--fast" in sys.argv
RUNS = 100 if FAST else 400

def lerp(a, b, t): return a + (b - a) * t

def tier(level):
    for lo, hi, name in [(1,5,"Tutorial"),(6,10,"Easy"),(11,20,"Normal"),(21,30,"Challenging"),(31,40,"Hard"),(41,49,"Expert"),(50,50,"Master")]:
        if lo <= level <= hi: return name

def knobs(l):
    d0 = (l - 1) / 49.0
    colors = 3 if l <= 8 else (4 if l <= 24 else 5)
    rows = int(round(lerp(2, 5, d0)))
    shots = int(round(lerp(24, 30, d0)))
    push = 0 if l <= 20 else int(round(lerp(9, 6, (l - 21) / 29.0)))
    return {"colors": colors, "shots": shots, "push_every": push, "layout": None, "rows": rows}

def goal_curve(l):
    return r5(lerp(260.0, 560.0, ((l - 1) / 49.0) ** 0.9))
def three_curve(l):
    return r5(goal_curve(l) * lerp(1.55, 1.25, (l - 1) / 49.0))
GOOD_WIN = [(1, 0.99), (10, 0.97), (20, 0.90), (30, 0.75), (40, 0.55), (50, 0.35)]
def good_target(l):
    for (a, wa), (b, wb) in zip(GOOD_WIN, GOOD_WIN[1:]):
        if a <= l <= b: return lerp(wa, wb, (l - a) / (b - a))
    return GOOD_WIN[-1][1]

WIN = [(1, 0.99), (10, 0.95), (20, 0.85), (30, 0.70), (40, 0.45), (50, 0.15)]
def target_win(l):
    for (a, wa), (b, wb) in zip(WIN, WIN[1:]):
        if a <= l <= b: return lerp(wa, wb, (l - a) / (b - a))
    return WIN[-1][1]
def target_three(l): return lerp(0.85, 0.30, (l - 1) / 49.0)

def work(l):
    p = knobs(l)
    goal, three = goal_curve(l), three_curve(l)
    rng = random.Random(7000 + l)
    best = None
    for _ in range(60):
        layout = [[rng.randrange(p["colors"]) for _ in range(S.COLS)] for _ in range(p["rows"])]
        q = dict(p, three_score=10 ** 9)
        g = S.samples(layout, q, "good", 50, l + 100)
        a = S.samples(layout, q, "avg", 50, l + 200)
        gw = sum(1 for x in g if x >= goal) / 50.0; aw = sum(1 for x in a if x >= goal) / 50.0
        key = abs(gw - good_target(l)) + 0.3 * max(0.0, aw - gw)
        if best is None or key < best[0]:
            best = (key, layout)
    layout = best[1]
    p = dict(p, layout=layout)
    del p["rows"]
    q = dict(p, three_score=10 ** 9)
    avg = S.samples(layout, q, "avg", RUNS, l)
    good = S.samples(layout, q, "good", RUNS, l + 500)
    return l, p, avg, good

def quantile(xs, q):
    xs = sorted(xs); return xs[min(len(xs) - 1, max(0, int(q * len(xs))))]
def r5(v): return int(round(v / 5.0)) * 5
def smooth(xs, w):
    return [sum(xs[max(0, i - w):i + w + 1]) / len(xs[max(0, i - w):i + w + 1]) for i in range(len(xs))]

def build():
    with Pool(2) as pool:
        raw = pool.map(work, range(1, 51))
    raw.sort(key=lambda r: r[0])
    final = [goal_curve(l) for l in range(1, 51)]
    st = [three_curve(l) for l in range(1, 51)]
    levels, report = [], []
    for (l, p, avg, good), goal, t3 in zip(raw, final, st):
        three = max(t3, goal + 30)
        assert goal >= 60
        coins = 15 + 2 * l + (50 if l % 10 == 0 else 0) + (150 if l == 50 else 0)
        extras = []
        if p["push_every"]: extras.append("new row every %d shots" % p["push_every"])
        obj = "%s: score %d points with %d shots, %d colours%s" % (tier(l), goal, p["shots"], p["colors"], (" (" + ", ".join(extras) + ")") if extras else "")
        levels.append({"level": l, "tier": tier(l), "objective": obj, "params": p,
                       "goal_score": goal, "stars": {"two_score": goal, "three_score": three},
                       "rewards": {"first_clear_coins": coins}, "unlock": {"requires_level": l - 1}})
        ca = sum(1 for x in avg if x >= goal) / len(avg); ta = sum(1 for x in avg if x >= three) / len(avg)
        cg = sum(1 for x in good if x >= goal) / len(good); tg = sum(1 for x in good if x >= three) / len(good)
        report.append((l, p, goal, three, ca, ta, cg, tg))
    return {"schema": 1, "game": "bubble", "level_count": 50, "levels": levels}, report

if __name__ == "__main__":
    data, report = build()
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data", "levels", "bubble.json")
    with open(out, "w", newline="\n") as f:
        json.dump(data, f, indent=1); f.write("\n")
    print("wrote", os.path.normpath(out), len(data["levels"]), "levels")
    print("lvl goal 3star rows col shots push | avg: win 3star | good: win 3star")
    for l, p, goal, three, ca, ta, cg, tg in report:
        print("%2d %5d %5d  %d   %d   %2d   %d  |  %4.0f%% %4.0f%%   |  %4.0f%% %4.0f%%" % (l, goal, three, len(p["layout"]), p["colors"], p["shots"], p["push_every"], ca*100, ta*100, cg*100, tg*100))
