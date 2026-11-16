#!/usr/bin/env python3
"""Generates data/levels/hopper.json (50 Sky Hopper levels).

Run from the project folder:  python tools/gen_hopper_levels.py [--fast]      (about a minute)
Deterministic (fixed seeds).

What a level changes
  gap, gap_jitter   vertical distance between platforms (px); the jump can reach about 119 px, so gaps stay below 112
  drift             how far (px, left or right) the next platform can be from the previous one
  half              half the width of a platform (px): 49 at level 1, about 29 at level 50
  mover_chance      share of platforms that slide left and right (from level 11)
  crumble_chance    share of platforms that break after one bounce (from level 21)
  star_chance       share of platforms with a star above them; a star adds star_value points
  goal              score to clear the level; score = height / 6 + stars. three_score = 3 stars (the run then ends by itself).
Every level is checked against the jump reach (drift + mover swing must be reachable), see LevelData._validate_hopper.

PLAYER MODEL (tools/hopper_sim.py) is an ASSUMPTION, not measured on people: aiming error and delay seeing moving platforms.
Win rates printed below come from that model only.
"""
import json, math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import hopper_sim as S

FAST = "--fast" in sys.argv
RUNS = 50 if FAST else 200
AVG = (18.0, 0.22)       # aim error px, delay s
GOOD = (9.0, 0.10)

def lerp(a, b, t): return a + (b - a) * t

def tier(level):
    for lo, hi, name in [(1,5,"Tutorial"),(6,10,"Easy"),(11,20,"Normal"),(21,30,"Challenging"),(31,40,"Hard"),(41,49,"Expert"),(50,50,"Master")]:
        if lo <= level <= hi: return name

def knobs(l):
    d = (l - 1) / 49.0
    gap = round(lerp(82.0, 102.0, d), 1)
    jitter = 0.0 if l <= 10 else round(lerp(0.0, 5.0, (l - 10) / 40.0), 1)
    drift = round(lerp(60.0, 112.0, d), 1)
    half = round(lerp(49.0, 27.5, d ** 0.9), 1)
    mover = 0.0 if l <= 10 else round(lerp(0.05, 0.28, (l - 11) / 39.0), 3)
    crumble = 0.0 if l <= 20 else round(lerp(0.04, 0.22, (l - 21) / 29.0), 3)
    mover_w = round(lerp(1.0, 2.2, d), 2)
    star = round(lerp(0.55, 0.35, d), 3)
    platforms = 8 + 55 * d
    goal = int(round(platforms * gap / 6.0 / 5.0)) * 5
    three = int(round(goal * 1.35 / 5.0)) * 5
    return {"gap": gap, "gap_jitter": jitter, "drift": drift, "half": half, "mover_chance": mover, "crumble_chance": crumble,
            "mover_amp": 50.0, "mover_w": mover_w, "star_chance": star, "star_value": 25, "goal": goal, "three_score": three}

def build():
    levels, report = [], []
    for l in range(1, 51):
        p = knobs(l)
        avg = S.rates(p, AVG[0], AVG[1], RUNS, l)
        good = S.rates(p, GOOD[0], GOOD[1], RUNS, l + 500)
        coins = 15 + 2 * l + (50 if l % 10 == 0 else 0) + (150 if l == 50 else 0)
        extras = []
        if p["mover_chance"]: extras.append("moving platforms")
        if p["crumble_chance"]: extras.append("crumbling platforms")
        obj = "%s: climb to %d points%s" % (tier(l), p["goal"], (" (" + ", ".join(extras) + ")") if extras else "")
        params = {k: v for k, v in p.items() if k not in ("goal", "three_score")}
        levels.append({"level": l, "tier": tier(l), "objective": obj, "params": params,
                       "goal_score": p["goal"], "stars": {"two_score": p["goal"], "three_score": p["three_score"]},
                       "rewards": {"first_clear_coins": coins}, "unlock": {"requires_level": l - 1}})
        report.append((l, p, avg, good))
    return {"schema": 1, "game": "hopper", "level_count": 50, "levels": levels}, report

if __name__ == "__main__":
    data, report = build()
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data", "levels", "hopper.json")
    with open(out, "w", newline="\n") as f:
        json.dump(data, f, indent=1); f.write("\n")
    print("wrote", os.path.normpath(out), len(data["levels"]), "levels")
    print("lvl goal 3star  gap  jit drift half  mov  crm | avg: win 3star | good: win 3star")
    for l, p, a, g in report:
        print("%2d  %4d %4d  %5.1f %3.1f %5.1f %4.1f %.2f %.2f |   %4.0f%% %4.0f%%   |  %4.0f%% %4.0f%%" % (l, p["goal"], p["three_score"], p["gap"], p["gap_jitter"], p["drift"], p["half"], p["mover_chance"], p["crumble_chance"], a[0]*100, a[1]*100, g[0]*100, g[1]*100))
