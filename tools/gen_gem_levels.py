#!/usr/bin/env python3
"""Generates data/levels/gems.json (50 Gem Blocks levels).

Run from the project folder:  python tools/gen_gem_levels.py [--fast]      (needs gcc, a few minutes)
Deterministic (fixed seeds).

What a level sets (all keys are in params)
  start           8 strings of 8 characters, the board you begin with ('#' = a filled gem, '.' = empty). The same every time. Every level only ADDS gems to the previous level's board, and no row or column starts full.
  single_chance   chance that a set of three shapes contains the 1-cell gem (1.0 = always, as in the original game; falls to about 0.05)
  big_bias        chance that each of the other shapes is a big one (3-in-a-line, 2x2, T) instead of a small one (rises from 0.5 to 0.8)
Scoring is unchanged: 5 per gem cell placed, +40 for every full row or column cleared.
goal = score for 2 stars (100 at level 1, 1500 at level 50). three_score = 3 stars (1.5x the goal at level 1, 1.25x at level 50).
The round no longer ends at the goal: it ends at the 3-star score or when none of the remaining shapes of the set fits.
The goal is a fixed curve; the generator tunes the board difficulty of each level (how many start gems, how rare the single, how big the shapes)
until the model's AVERAGE player clears about as often as planned. (A designed difficulty curve is the upper limit; the tuning only eases it.)

PLAYER MODEL (tools/gem_sim.c) is an ASSUMPTION, not measured on people. Win rates printed below come from that model only.
Note: the model's "good" player plans all three shapes of a set at once and almost never loses, so it is only a ceiling.
"""
import json, os, random, sys
from multiprocessing import Pool
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gem_sim as S

FAST = "--fast" in sys.argv
RUNS = 120 if FAST else 400
MAX_FILL = 24

def lerp(a, b, t): return a + (b - a) * t
def tier(level):
    for lo, hi, name in [(1,5,"Tutorial"),(6,10,"Easy"),(11,20,"Normal"),(21,30,"Challenging"),(31,40,"Hard"),(41,49,"Expert"),(50,50,"Master")]:
        if lo <= level <= hi: return name
def r5(v): return int(round(v / 5.0)) * 5

def fill_order():
    """One fixed order of start cells; level n uses the first n cells (so boards only grow). No row/column gets more than 5."""
    rng = random.Random(36036); cells = list(range(64)); rng.shuffle(cells)
    rc, cc, out = [0] * 8, [0] * 8, []
    for c in cells:
        y, x = divmod(c, 8)
        if len(out) < MAX_FILL and rc[y] < 5 and cc[x] < 5:
            out.append(c); rc[y] += 1; cc[x] += 1
    return out
ORDER = fill_order()
def layout_string(n):
    s = set(ORDER[:n]); return "".join("#" if i in s else "." for i in range(64))
def layout_rows(n):
    t = layout_string(n); return [t[i * 8:(i + 1) * 8] for i in range(8)]

def goal_curve(l): return r5(100 + 1400 * ((l - 1) / 49.0) ** 0.9)
def three_curve(l): return r5(goal_curve(l) * lerp(1.5, 1.25, (l - 1) / 49.0))
WIN = [(1, 0.99), (10, 0.95), (20, 0.85), (30, 0.70), (40, 0.45), (50, 0.15)]
def target_win(l):
    for (a, wa), (b, wb) in zip(WIN, WIN[1:]):
        if a <= l <= b: return lerp(wa, wb, (l - a) / (b - a))
    return WIN[-1][1]

def knobs(s):
    """difficulty s in 0..1 -> (start gems, single_chance, big_bias)"""
    return int(round(MAX_FILL * s)), round(1.0 - 0.95 * s, 2), round(0.5 + 0.3 * s, 2)

def win_rate(l, s, runs, seed):
    fill, single, big = knobs(s)
    xs = S.samples(layout_string(fill), single, big, "avg", runs, seed, three_curve(l))
    return sum(1 for x in xs if x >= goal_curve(l)) / float(len(xs))

def solve(l):
    """bisection: the largest difficulty at which the average player still wins about target_win(l)"""
    t = target_win(l)
    if win_rate(l, 0.0, 300, l) <= t: return 0.0
    lo, hi = 0.0, 1.0
    if win_rate(l, 1.0, 300, l + 1) >= t: return 1.0
    for i in range(7):
        mid = (lo + hi) / 2
        if win_rate(l, mid, 300, 10 * l + i) >= t: lo = mid
        else: hi = mid
    return (lo + hi) / 2

def evaluate(args):
    l, s = args
    fill, single, big = knobs(s)
    lay = layout_string(fill); goal, three = goal_curve(l), three_curve(l)
    avg = S.samples(lay, single, big, "avg", RUNS, 5000 + l, three)
    good = S.samples(lay, single, big, "good", 30 if not FAST else 12, 9000 + l, three)
    return l, avg, good

def build():
    S.ensure_built()
    with Pool(2) as pool:
        solved = pool.map(solve, range(1, 51))
    # designed difficulty curve; the solver may only EASE it where the average player would win less often than planned
    raw = [min(((l - 1) / 49.0) ** 0.9, v) for l, v in zip(range(1, 51), solved)]
    def smooth(xs, w): return [sum(xs[max(0, i - w):i + w + 1]) / len(xs[max(0, i - w):i + w + 1]) for i in range(len(xs))]
    ss, top = [], 0.0
    for v in smooth(raw, 2):
        top = max(top, v); ss.append(top)             # difficulty never falls
    with Pool(2) as pool:
        ev = pool.map(evaluate, [(l, s) for l, s in zip(range(1, 51), ss)])
    levels, report, prev_goal = [], [], 0
    for (l, avg, good), s in zip(ev, ss):
        fill, single, big = knobs(s)
        goal = max(goal_curve(l), prev_goal + 10 if prev_goal else 0); prev_goal = goal
        three = max(three_curve(l), goal + 30)
        coins = 15 + 2 * l + (50 if l % 10 == 0 else 0) + (150 if l == 50 else 0)
        extras = []
        if fill: extras.append("%d start gems" % fill)
        if single < 1.0: extras.append("single gem not always offered")
        obj = "%s: score %d points%s" % (tier(l), goal, (" (" + ", ".join(extras) + ")") if extras else "")
        params = {"start": layout_rows(fill), "single_chance": single, "big_bias": big}
        levels.append({"level": l, "tier": tier(l), "objective": obj, "params": params, "goal_score": goal,
                       "stars": {"two_score": goal, "three_score": three}, "rewards": {"first_clear_coins": coins},
                       "unlock": {"requires_level": l - 1}})
        ca = sum(1 for x in avg if x >= goal) / float(len(avg)); ta = sum(1 for x in avg if x >= three) / float(len(avg))
        cg = sum(1 for x in good if x >= goal) / float(len(good)); tg = sum(1 for x in good if x >= three) / float(len(good))
        report.append((l, goal, three, fill, single, big, ca, ta, cg, tg))
    return {"schema": 1, "game": "gems", "level_count": 50, "levels": levels}, report

if __name__ == "__main__":
    data, report = build()
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data", "levels", "gems.json")
    with open(out, "w", newline="\n") as f:
        json.dump(data, f, indent=1); f.write("\n")
    print("wrote", os.path.normpath(out), len(data["levels"]), "levels")
    print("lvl  goal 3star fill single big | avg: win 3star | good: win 3star")
    for l, goal, three, fill, single, big, ca, ta, cg, tg in report:
        print("%2d %5d %5d %4d  %.2f  %.2f |  %4.0f%% %4.0f%%   |  %4.0f%% %4.0f%%" % (l, goal, three, fill, single, big, ca*100, ta*100, cg*100, tg*100))
