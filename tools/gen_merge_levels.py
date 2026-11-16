#!/usr/bin/env python3
"""Generates data/levels/merge.json (50 Number Merge levels) for the sliding (2048-style) redesign.

Run from the project folder:  python tools/gen_merge_levels.py [--table]      (takes a few minutes)
Deterministic.

Number Merge is now a sliding game: swipe, every tile slides as far as it can, equal neighbours merge once per move,
a new tile appears after every move that changed the board. Score = sum of merged values. A level is cleared when the
score reaches the target; it fails when the board locks up (no empty cell and no equal neighbours).

Per-level knobs: target score, share of new tiles that are 4s, starting tiles, and how many undos you get.
Levels 1-20 use a smooth geometric target curve, 20 up to 700 (nearly always clearable; they teach the game).
Levels 21-50 pick the target so that the modelled average player's clear rate falls smoothly from 95% to 30%.

Calibration uses a simulation of the real rules (tools/slide_sim.py) with two player models
(ASSUMPTIONS, not measured on real players):
  average player = the best-looking move by a corner heuristic, but a random move about 25% of the time (spread between players)
  skilled player = the same heuristic, a random move about 4% of the time
Undos are used only when the board is locked (the player takes back the move and picks another).
"""
import json, math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import slide_sim as S

RUNS = 400

def lerp(a, b, t): return a + (b - a) * t
def span(l, lo, hi): return (l - lo) / float(hi - lo)

def tier(level):
    for lo, hi, name in [(1,5,"Tutorial"),(6,10,"Easy"),(11,20,"Normal"),(21,30,"Challenging"),(31,40,"Hard"),(41,49,"Expert"),(50,50,"Master")]:
        if lo <= level <= hi: return name

def geometric_target(l):
    t = 20.0 * (35.0 ** ((l - 1) / 19.0))    # 20 at level 1 ... 700 at level 20 (where a 95% clear rate lives)
    return int(round(t / 5.0) * 5) if t >= 30 else int(round(t / 4.0) * 4)

def params_for(l):
    undos = 5 if l <= 5 else 3 if l <= 10 else 2 if l <= 20 else 1     # an undo always costs the third star
    p4 = 0.10 if l <= 20 else 0.12 if l <= 30 else 0.14 if l <= 40 else 0.16 if l <= 49 else 0.18
    name = ("FIRST SLIDES" if l <= 5 else "CORNER HABIT" if l <= 10 else "GOLDEN CHAINS" if l <= 20 else
            "RISING TIDE" if l <= 30 else "HEAVY TILES" if l <= 40 else "ARCANE SQUEEZE" if l <= 49 else "MASTER'S MERGE")
    return {"spawn_four": p4, "start_tiles": 3 if l <= 5 else 2, "undos": undos, "pattern_name": name}

def sample(l, p, target, eps_mean, eps_sd, tag, runs=RUNS):
    rng = random.Random(6100 + tag)          # same games for every level, so the curve is consistent
    out = []
    for _ in range(runs):
        eps = min(0.9, max(0.0, rng.gauss(eps_mean, eps_sd)))
        m, why = S.play(rng, target, p["spawn_four"], 0, p["start_tiles"], p["undos"], eps, 0)
        out.append(m if m else 10 ** 6)
    return sorted(out)

def q(xs, f): return xs[min(len(xs) - 1, max(0, int(f * len(xs)) - 1))]
def clear_rate(xs): return sum(1 for x in xs if x < 10 ** 6) / float(len(xs))

def calibrated_target(l, p, floor_t, pass_target):
    """Largest multiple of 5 (>= floor_t) whose average-player clear rate is still >= pass_target."""
    lo, hi = floor_t, 6000
    if clear_rate(sample(l, p, lo, 0.25, 0.10, 1, 250)) < pass_target:
        return lo
    while hi - lo > 5:
        mid = int(round((lo + hi) / 2.0 / 5.0) * 5)
        if mid <= lo: break
        if clear_rate(sample(l, p, mid, 0.25, 0.10, 1, 250)) >= pass_target: lo = mid
        else: hi = mid
    return lo

def build():
    levels, report = [], []
    prev_t = 0
    for l in range(1, 51):
        p = params_for(l)
        if l <= 20:
            t = max(geometric_target(l), prev_t + 4)
        else:
            pass_target = 0.30 if l == 50 else lerp(0.95, 0.40, span(l, 21, 49))
            t = max(calibrated_target(l, p, prev_t + 5, pass_target), prev_t + 5)
        prev_t = t
        avg = sample(l, p, t, 0.25, 0.10, 1)
        skl = sample(l, p, t, 0.04, 0.03, 2)
        wa = [x for x in avg if x < 10 ** 6] or [10]
        ws = [x for x in skl if x < 10 ** 6] or [10]
        two = q(wa, 0.60); three = q(ws, 0.40)
        three = max(3, three); two = max(three + 1, two)
        coins = 15 + 2 * l + (50 if l % 10 == 0 else 0) + (150 if l == 50 else 0)
        obj = "%s: reach %d points by sliding and merging" % (p["pattern_name"].title(), t)
        levels.append({"level": l, "tier": tier(l), "objective": obj, "params": p, "goal_score": t,
                       "stars": {"two_moves": int(two), "three_moves": int(three), "three_needs_no_undo": 1 if p["undos"] > 0 else 0},
                       "rewards": {"first_clear_coins": coins}, "unlock": {"requires_level": l - 1}})
        report.append((l, p, t, int(two), int(three), clear_rate(avg), clear_rate(skl), sum(1 for x in avg if x <= two) / float(len(avg)), sum(1 for x in skl if x <= three) / float(len(skl)), q(wa, 0.5)))
    for a, b in zip(levels, levels[1:]):
        assert b["goal_score"] > a["goal_score"], ("goal", b["level"])
        assert b["params"]["spawn_four"] >= a["params"]["spawn_four"] - 1e-9, ("p4", b["level"])
        assert b["params"]["undos"] <= a["params"]["undos"], ("undos", b["level"])
    return {"schema": 1, "game": "merge", "level_count": 50, "levels": levels}, report

if __name__ == "__main__":
    data, report = build()
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data", "levels", "merge.json")
    with open(out, "w", newline="\n") as f:
        json.dump(data, f, indent=1); f.write("\n")
    print("wrote", os.path.normpath(out), len(data["levels"]), "levels")
    if "--table" in sys.argv:
        print("lvl target 2star 3star p4   und tiles | clear(avg/skl) 2star(avg) 3star(skl) | median moves(avg)")
        for l, p, t, two, three, ca, cs, p2, p3, med in report:
            print("%2d  %5d %5d %5d %.2f  %d   %d   | %3.0f%% / %3.0f%%   %3.0f%%   %3.0f%%  | %s" % (
                l, t, two, three, p["spawn_four"], p["undos"], p["start_tiles"], ca*100, cs*100, p2*100, p3*100, med))
