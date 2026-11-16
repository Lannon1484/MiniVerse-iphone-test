#!/usr/bin/env python3
"""Generates data/levels/forge.json (50 Forge Master levels).

Run from the project folder:  python tools/gen_forge_levels.py [--table]
Deterministic.

Levels 1-10 reproduce the shipped game exactly. Levels 11-20 keep the shipped mechanics (speed, zone,
strikes, patterns) but get smoothed goals. Levels 21-50 are new. Goals for 11-50 are calibrated with a timing-error model:

  tap error (meter units) ~ Normal(0, sigma)   sigma = sqrt((speed*sigma_t)^2 + (0.4*drift)^2)
  average player sigma_t = 0.055 s, skilled player sigma_t = 0.035 s   (ASSUMPTIONS, not measured)

Scoring mirrors scripts/forge_master.gd _strike() exactly (windows, ember/chain/seal bonuses).
"""
import json, math, os, random, sys

AVG_T, SKILLED_T = 0.055, 0.035
RUNS = 4000
ITEMS = ["IRON SWORD", "KNIGHT'S SHIELD", "WAR AXE", "ARCANE STAFF"]
LEGACY_PATTERNS = [[50.0], [44.0, 56.0, 50.0], [38.0, 62.0, 50.0, 62.0], [35.0, 50.0, 65.0, 50.0]]

def lerp(a, b, t): return a + (b - a) * t
def span(l, lo, hi): return (l - lo) / float(hi - lo)

def tier(level):
    for lo, hi, name in [(1,5,"Tutorial"),(6,10,"Easy"),(11,20,"Normal"),(21,30,"Challenging"),(31,40,"Hard"),(41,49,"Expert"),(50,50,"Master")]:
        if lo <= level <= hi: return name

def legacy_strikes(l): return 5 if l <= 5 else 6 if l <= 10 else 7 if l <= 15 else 8
def legacy_goal(l):
    first = [275, 300, 325, 350, 375]
    if l <= 5: return first[l - 1]
    return min(legacy_strikes(l) * 100, 375 + (l - 5) * 20)

NEW_BLOCKS = [  # (first, last, strikes, targets, drift_amp, drift_period, name)
    (21, 25, 8,  [32,68,50,68,32,50], 0, 0, "TWIN STRIKE"),
    (26, 30, 8,  [28,72,40,60,50,72,28,50], 0, 0, "ZIGZAG HAMMER"),
    (31, 35, 9,  [30,70,45,55,30,70,50,40,60], 3.0, 4.0, "DRIFTING EMBER"),
    (36, 40, 9,  [26,74,50,34,66,50,26,74,42], 4.0, 3.6, "RUNIC CASCADE"),
    (41, 45, 10, [24,76,50,32,68,40,60,24,76,50], 5.0, 3.4, "ROYAL FORGING"),
    (46, 49, 10, [22,78,36,64,50,28,72,44,56,50], 6.0, 3.0, "DRAGONFIRE RHYTHM"),
    (50, 50, 10, [20,80,50,30,70,40,60,25,75,50], 7.0, 2.6, "MASTER'S TRIAL"),
]

def params_for(l):
    if l <= 20:
        item = min(3, (l - 1) // 5)
        return {"strikes": legacy_strikes(l), "speed": 75.0 + (l - 1) * 5.0,
                "zone_width": round(max(10.0, 24.0 - (l - 1) * 0.7), 2), "perfect_half": 5.0,
                "item": item, "targets": LEGACY_PATTERNS[item], "pattern_name": "",
                "drift_amplitude": 0.0, "drift_period_seconds": 0.0}
    for lo, hi, strikes, targets, amp, per, name in NEW_BLOCKS:
        if lo <= l <= hi:
            t = span(l, 21, 50)
            return {"strikes": strikes, "speed": 170.0 + (l - 20) * 1.0,
                    "zone_width": round(lerp(12.0, 9.0, t), 1), "perfect_half": round(lerp(5.0, 3.0, t), 2),
                    "item": ((l - 21) // 3) % 4, "targets": targets, "pattern_name": name,
                    "drift_amplitude": amp, "drift_period_seconds": per}

def max_score(l, strikes):
    m = strikes * 100
    if l >= 6: m += (strikes // 3) * 25
    if l >= 11: m += (strikes // 3) * 50
    if l >= 16: m += 75
    return m

def play(l, p, sigma_t, rng):
    sigma = math.sqrt((p["speed"] * sigma_t) ** 2 + (0.4 * p["drift_amplitude"]) ** 2)
    score = streak = 0
    n = p["strikes"]
    half = p["zone_width"] * 0.5
    for k in range(n):
        d = abs(rng.gauss(0, sigma))
        pts = 100 if d <= p["perfect_half"] else 75 if d <= half else 40 if d <= half + 10 else 10
        bonus = 0
        if l >= 6 and (k + 1) % 3 == 0 and pts >= 75: bonus += 25 if pts == 100 else 10
        streak = streak + 1 if pts == 100 else 0
        if l >= 11 and streak == 3: bonus += 50; streak = 0
        if l >= 16 and k + 1 == n and pts == 100: bonus += 75
        score += pts + bonus
    return score

def dist(l, p, sigma_t):
    rng = random.Random(7000 + l * 17 + int(sigma_t * 1000))
    return sorted(play(l, p, sigma_t, rng) for _ in range(RUNS))

def quantile(xs, q): return xs[min(len(xs) - 1, max(0, int(q * len(xs))))]
def rate(xs, thr): return sum(1 for x in xs if x >= thr) / float(len(xs))
def r5(x): return int(round(x / 5.0) * 5)

def build():
    levels, report = [], []
    for l in range(1, 51):
        p = params_for(l)
        avg, skl = dist(l, p, AVG_T), dist(l, p, SKILLED_T)
        mx = max_score(l, p["strikes"])
        if l <= 10:
            goal = legacy_goal(l)            # levels 1-10 keep the shipped goals exactly
        else:
            # One smooth curve for the whole upper range (the shipped 11-20 goals made a sawtooth).
            pass_target = 0.30 if l == 50 else lerp(0.85, 0.45, span(l, 11, 49))
            goal = min(r5(quantile(avg, 1.0 - pass_target)), int(mx * 0.85))
        three = max(goal + 25, r5(quantile(skl, 0.60)))
        three = min(three, int(mx * 0.95) // 5 * 5)
        coins = 15 + 2 * l + (50 if l % 10 == 0 else 0) + (150 if l == 50 else 0)
        name = p["pattern_name"] or ["STEADY CENTER", "GUARD RHYTHM", "WIDE SWINGS", "RUNE SEQUENCE"][p["item"]]
        obj = "Forge the %s (%s): %d strikes, score %d+ quality points" % (ITEMS[p["item"]].title(), name.title(), p["strikes"], goal)
        levels.append({"level": l, "tier": tier(l), "objective": obj, "params": p, "goal_score": goal,
                       "stars": {"two_score": goal, "three_score": three},
                       "rewards": {"first_clear_coins": coins}, "unlock": {"requires_level": l - 1}})
        report.append((l, p, goal, three, mx, rate(avg, goal), rate(skl, goal), rate(avg, three), rate(skl, three)))
    for a, b in zip(levels, levels[1:]):
        assert b["params"]["speed"] >= a["params"]["speed"], ("speed", b["level"])
        assert b["params"]["perfect_half"] <= a["params"]["perfect_half"] + 1e-9, ("perfect", b["level"])
        assert b["params"]["strikes"] >= a["params"]["strikes"], ("strikes", b["level"])
    return {"schema": 1, "game": "forge", "level_count": 50, "levels": levels}, report

if __name__ == "__main__":
    data, report = build()
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data", "levels", "forge.json")
    with open(out, "w", newline="\n") as f:
        json.dump(data, f, indent=1); f.write("\n")
    print("wrote", os.path.normpath(out), len(data["levels"]), "levels")
    if "--table" in sys.argv:
        print("lvl strikes speed zone perf goal  3star max | pass(avg/skilled)  3star(avg/skilled)")
        for l, p, g, t, mx, pa, ps, ta, ts in report:
            print("%2d  %2d   %5.1f %4.1f %3.1f %4d %5d %5d | %3.0f%% / %3.0f%%      %3.0f%% / %3.0f%%" % (
                l, p["strikes"], p["speed"], p["zone_width"], p["perfect_half"], g, t, mx, pa*100, ps*100, ta*100, ts*100))
