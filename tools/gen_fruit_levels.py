#!/usr/bin/env python3
"""Generates data/levels/fruit.json (50 Fruit Catch levels).

Run from the project folder:  python tools/gen_fruit_levels.py [--fast]      (a few minutes)
Deterministic (fixed seeds).

What a level changes (all keys are in params)
  round_length        seconds the round lasts (30 at level 1, 50 at level 50)
  spawn_start / spawn_min / spawn_decay   time between objects: starts at spawn_start, shrinks by spawn_decay per second, never below spawn_min
  speed_start / speed_gain                fall speed in px/s and how much faster it gets every second
  bomb_start / bomb_max / bomb_ramp       chance that an object is a bomb: starts at bomb_start, grows by bomb_ramp per second, capped at bomb_max
  catch_half          half width of the basket's catch zone (arena widths): 0.13 at level 1, 0.072 at level 50
  gold_chance / gold_value    share of fruit that is golden (worth gold_value points instead of 10) from level 6
  sway_chance         share of objects that swing sideways while falling, from level 16
goal = score needed to clear the level (2 stars). three_score = 3 stars. A bomb ends the round (the score so far counts).

PLAYER MODEL (tools/fruit_sim.py) is an ASSUMPTION, not measured on people. Win rates printed below come from that model only.
"""
import json, math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from multiprocessing import Pool
import fruit_sim as S

FAST = "--fast" in sys.argv
RUNS = 60 if FAST else 300

def lerp(a, b, t): return a + (b - a) * t

def tier(level):
    for lo, hi, name in [(1,5,"Tutorial"),(6,10,"Easy"),(11,20,"Normal"),(21,30,"Challenging"),(31,40,"Hard"),(41,49,"Expert"),(50,50,"Master")]:
        if lo <= level <= hi: return name

def knobs(l):
    d0 = (l - 1) / 49.0
    d = d0 ** 0.85
    return {"round_length": int(round(lerp(30.0, 50.0, d0))),
            "spawn_start": round(lerp(0.90, 0.38, d), 3), "spawn_min": round(lerp(0.70, 0.16, d), 3), "spawn_decay": round(lerp(0.008, 0.012, d), 4),
            "speed_start": round(lerp(150.0, 390.0, d), 1), "speed_gain": round(lerp(3.0, 8.0, d), 2),
            "bomb_start": round(lerp(0.06, 0.26, d), 3), "bomb_max": round(lerp(0.12, 0.40, d), 3), "bomb_ramp": round(lerp(0.002, 0.005, d), 4),
            "catch_half": round(lerp(0.13, 0.072, d), 4),
            "gold_chance": 0.0 if l <= 5 else round(lerp(0.04, 0.15, (l - 6) / 44.0), 3), "gold_value": 30,
            "sway_chance": 0.0 if l <= 15 else round(lerp(0.10, 0.70, (l - 16) / 34.0), 3)}

WIN = [(1, 0.99), (10, 0.95), (20, 0.85), (30, 0.70), (40, 0.45), (50, 0.15)]
def target_win(l):
    for (a, wa), (b, wb) in zip(WIN, WIN[1:]):
        if a <= l <= b: return lerp(wa, wb, (l - a) / (b - a))
    return WIN[-1][1]
THREE = [(1, 0.85), (50, 0.30)]
def target_three(l): return lerp(THREE[0][1], THREE[1][1], (l - 1) / 49.0)

def work(l):
    p = knobs(l)
    avg = [r[0] for r in S.samples(p, S.AVG, RUNS, l)]
    good = [r[0] for r in S.samples(p, S.GOOD, RUNS, l + 500)]
    perfect = S.perfect_mean(p, 30, l + 900)
    return l, p, avg, good, perfect

def quantile(xs, q):
    xs = sorted(xs); return xs[min(len(xs) - 1, max(0, int(q * len(xs))))]

def r5(v): return int(round(v / 5.0)) * 5

def build():
    with Pool(2) as pool:
        raw = pool.map(work, range(1, 51))
    raw.sort(key=lambda r: r[0])
    goals, threes = [], []
    for l, p, avg, good, perfect in raw:
        g = quantile(avg, 1.0 - target_win(l))
        share = lerp(0.50, 0.85, (l - 1) / 49.0)
        g = min(g, share * perfect)
        g = max(g, 0.30 * perfect, 40)
        goals.append(g)
        threes.append(min(quantile(good, 1.0 - target_three(l)), 0.92 * perfect))
    def smooth(xs, w):
        return [sum(xs[max(0, i - w):i + w + 1]) / len(xs[max(0, i - w):i + w + 1]) for i in range(len(xs))]
    sg = smooth(goals, 2)
    final, hi = [], 0
    for v in sg:
        hi = max(r5(v), hi + 10 if final else 0); final.append(hi)       # the goal always grows by at least 10
    st, top = [], 0
    for v in smooth(threes, 2):
        top = max(top, r5(v)); st.append(top)                            # the 3-star score never falls
    levels, report = [], []
    for (l, p, avg, good, perfect), goal, t3 in zip(raw, final, st):
        three = max(r5(t3), goal + 30)
        three = min(three, max(r5(0.95 * perfect), goal + 30))
        coins = 15 + 2 * l + (50 if l % 10 == 0 else 0) + (150 if l == 50 else 0)
        extras = []
        if p["gold_chance"]: extras.append("golden fruit")
        if p["sway_chance"]: extras.append("swaying fruit")
        obj = "%s: score %d points%s" % (tier(l), goal, (" (" + ", ".join(extras) + ")") if extras else "")
        levels.append({"level": l, "tier": tier(l), "objective": obj, "params": p,
                       "goal_score": goal, "stars": {"two_score": goal, "three_score": three},
                       "rewards": {"first_clear_coins": coins}, "unlock": {"requires_level": l - 1}})
        ca = sum(1 for x in avg if x >= goal) / len(avg); ta = sum(1 for x in avg if x >= three) / len(avg)
        cg = sum(1 for x in good if x >= goal) / len(good); tg = sum(1 for x in good if x >= three) / len(good)
        report.append((l, p, goal, three, perfect, ca, ta, cg, tg))
    return {"schema": 1, "game": "fruit", "level_count": 50, "levels": levels}, report

if __name__ == "__main__":
    data, report = build()
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data", "levels", "fruit.json")
    with open(out, "w", newline="\n") as f:
        json.dump(data, f, indent=1); f.write("\n")
    print("wrote", os.path.normpath(out), len(data["levels"]), "levels")
    print("lvl goal 3star perfect round spawn      speed   bomb      catch | avg: win 3star | good: win 3star")
    for l, p, goal, three, perfect, ca, ta, cg, tg in report:
        print("%2d %5d %5d %6.0f %4d  %.2f-%.2f %3.0f+%.1f %.2f-%.2f %.3f |  %4.0f%% %4.0f%%   |  %4.0f%% %4.0f%%" % (l, goal, three, perfect, p["round_length"], p["spawn_start"], p["spawn_min"], p["speed_start"], p["speed_gain"], p["bomb_start"], p["bomb_max"], p["catch_half"], ca*100, ta*100, cg*100, tg*100))
