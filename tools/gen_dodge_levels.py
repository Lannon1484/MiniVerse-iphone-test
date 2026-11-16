#!/usr/bin/env python3
"""Generates data/levels/dodge.json (50 Neon Dodge levels).

Run from the project folder:  python tools/gen_dodge_levels.py [--fast]      (a few minutes)
Deterministic (fixed seeds).

What a level changes (all keys are in params)
  round_length    seconds the round lasts if you are never hit: 20 at level 1, 50 at level 50. Surviving all of it = 3 stars.
  spawn_start / spawn_min / spawn_decay   time between hazards: starts at spawn_start, shrinks by spawn_decay per second, never below spawn_min
  speed_start / speed_gain                fall speed in px/s, and how much faster it gets every second
  aim_chance / aim_spread    share of hazards dropped near where the orb is now (+- spread of the arena width)
  drift_chance / drift_speed share of hazards that slide sideways (arena widths per second)
  wave_interval / wave_gap / wave_tight   from level 21 a full row of 7 hazards falls every wave_interval seconds with wave_gap
                  neighbouring slots missing (3, then 2); from level 41 a share wave_tight of the rows has only ONE slot missing
goal = whole seconds you must survive to clear the level (2 stars). three_score = round_length (never hit).

PLAYER MODEL (tools/dodge_sim.py) is an ASSUMPTION, not measured on people. Win rates printed below come from that model only.
"""
import json, math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from multiprocessing import Pool
import dodge_sim as S

FAST = "--fast" in sys.argv
RUNS = 60 if FAST else 300

def lerp(a, b, t): return a + (b - a) * t

def tier(level):
    for lo, hi, name in [(1,5,"Tutorial"),(6,10,"Easy"),(11,20,"Normal"),(21,30,"Challenging"),(31,40,"Hard"),(41,49,"Expert"),(50,50,"Master")]:
        if lo <= level <= hi: return name

def knobs(l):
    d0 = (l - 1) / 49.0
    d = d0 ** 0.85
    rounds = int(round(lerp(20.0, 50.0, d0)))
    spawn_start = round(lerp(0.95, 0.42, d), 3)
    spawn_min = round(lerp(0.80, 0.15, d), 3)
    spawn_decay = round(lerp(0.010, 0.014, d), 4)
    speed_start = round(lerp(160.0, 345.0, d), 1)
    speed_gain = round(lerp(3.0, 7.5, d), 2)
    aim = 0.0 if l <= 5 else round(lerp(0.05, 0.55, (l - 6) / 44.0), 3)
    spread = round(lerp(0.16, 0.05, d), 3)
    drift = 0.0 if l <= 11 else round(lerp(0.05, 0.45, (l - 12) / 38.0), 3)
    drift_speed = round(lerp(0.05, 0.25, d), 3)
    wave_iv = 0.0 if l <= 20 else round(lerp(6.5, 3.0, (l - 21) / 29.0), 2)
    wave_gap = 0 if l <= 20 else (3 if l <= 30 else 2)
    wave_tight = 0.0 if l <= 40 else round(lerp(0.10, 0.70, (l - 41) / 9.0), 2)
    return {"round_length": rounds, "spawn_start": spawn_start, "spawn_min": spawn_min, "spawn_decay": spawn_decay,
            "speed_start": speed_start, "speed_gain": speed_gain, "aim_chance": aim, "aim_spread": spread,
            "drift_chance": drift, "drift_speed": drift_speed, "wave_interval": wave_iv, "wave_gap": wave_gap, "wave_tight": wave_tight}

WIN = [(1, 0.99), (10, 0.95), (20, 0.85), (30, 0.70), (40, 0.45), (50, 0.15)]
def target_win(l):
    for (a, wa), (b, wb) in zip(WIN, WIN[1:]):
        if a <= l <= b: return lerp(wa, wb, (l - a) / (b - a))
    return WIN[-1][1]

def work(l):
    p = knobs(l)
    avg = S.samples(p, S.AVG, RUNS, l)
    good = S.samples(p, S.GOOD, RUNS, l + 500)
    return l, p, avg, good

def quantile(xs, q):
    xs = sorted(xs); return xs[min(len(xs) - 1, max(0, int(q * len(xs))))]

def build():
    with Pool(2) as pool:
        raw = pool.map(work, range(1, 51))
    raw.sort(key=lambda r: r[0])
    goals = []
    for l, p, avg, good in raw:
        seconds = [int(t) for t in avg]
        g = quantile(seconds, 1.0 - target_win(l))
        share = lerp(0.50, 0.90, (l - 1) / 49.0)
        g = min(g, int(math.floor(share * p["round_length"])))
        g = max(g, int(math.ceil(0.45 * p["round_length"])))   # never a trivially short goal
        goals.append(g)
    # smooth, then never let the goal fall
    sm = []
    for i in range(50):
        w = goals[max(0, i - 2):i + 3]
        sm.append(sum(w) / len(w))
    final, hi = [], 0
    for v in sm:
        hi = max(hi, int(round(v)))
        final.append(hi)
    levels, report = [], []
    for (l, p, avg, good), goal in zip(raw, final):
        goal = min(goal, p["round_length"] - 3)
        three = p["round_length"]
        coins = 15 + 2 * l + (50 if l % 10 == 0 else 0) + (150 if l == 50 else 0)
        extras = []
        if p["aim_chance"]: extras.append("aimed hazards")
        if p["drift_chance"]: extras.append("drifting hazards")
        if p["wave_interval"]: extras.append("hazard walls")
        obj = "%s: survive %d seconds%s" % (tier(l), goal, (" (" + ", ".join(extras) + ")") if extras else "")
        levels.append({"level": l, "tier": tier(l), "objective": obj, "params": p,
                       "goal_score": goal, "stars": {"two_score": goal, "three_score": three},
                       "rewards": {"first_clear_coins": coins}, "unlock": {"requires_level": l - 1}})
        ca, ta = S.rates(avg, goal, three); cg, tg = S.rates(good, goal, three)
        report.append((l, p, goal, three, ca, ta, cg, tg))
    return {"schema": 1, "game": "dodge", "level_count": 50, "levels": levels}, report

if __name__ == "__main__":
    data, report = build()
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data", "levels", "dodge.json")
    with open(out, "w", newline="\n") as f:
        json.dump(data, f, indent=1); f.write("\n")
    print("wrote", os.path.normpath(out), len(data["levels"]), "levels")
    print("lvl goal round  spawn   speed  aim drift wave gap | avg: win 3star | good: win 3star")
    for l, p, goal, three, ca, ta, cg, tg in report:
        print("%2d  %3d  %3d   %.2f-%.2f %3.0f+%.1f %.2f %.2f %4.1f %d %.2f |  %4.0f%% %4.0f%%   |  %4.0f%% %4.0f%%" % (l, goal, three, p["spawn_start"], p["spawn_min"], p["speed_start"], p["speed_gain"], p["aim_chance"], p["drift_chance"], p["wave_interval"], p["wave_gap"], p["wave_tight"], ca*100, ta*100, cg*100, tg*100))
