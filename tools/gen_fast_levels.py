#!/usr/bin/env python3
"""Generates data/levels/fast.json (50 Fast Fingers levels).

Run from the project folder:  python tools/gen_fast_levels.py [--table]
Deterministic.

Levels 1-10 reproduce the shipped game exactly (round time, target size, goals, 3-star rule).
Levels 11-20 keep the shipped mechanics (size, 20 s round) but get smoothed goals.
Levels 21-50 are new: vanishing targets (21+), decoys (31+), moving targets (41+).

Goals for 11-50 are calibrated with a simple tap model (ASSUMPTIONS, not measured on real players):

  time to hit a target  ~ LogNormal(mean, sigma)
  mean(avg player)      = 0.38 + 0.14*log2(1 + 250/size)   (Fitts-style, 250 px average travel)
  mean(skilled player)  = 0.30 + 0.11*log2(1 + 250/size)
  moving targets multiply the time by (1 + speed/300)
  a target that outlives its lifetime counts as a miss (combo reset)
  each simulated player also gets a personal speed factor (lognormal sigma 0.15 average, 0.08 skilled)
  decoy taps happen with probability 0.07 (avg) / 0.025 (skilled), higher when the lifetime is short

Scoring mirrors scripts/fast_fingers.gd: 10 + min(combo-1, 10)*2 per hit.
"""
import json, math, os, random, sys

RUNS = 3000

def lerp(a, b, t): return a + (b - a) * t
def span(l, lo, hi): return (l - lo) / float(hi - lo)

def tier(level):
    for lo, hi, name in [(1,5,"Tutorial"),(6,10,"Easy"),(11,20,"Normal"),(21,30,"Challenging"),(31,40,"Hard"),(41,49,"Expert"),(50,50,"Master")]:
        if lo <= level <= hi: return name

def gd_round(x): return int(math.floor(x + 0.5))   # GDScript round(): half away from zero (positive numbers)

def legacy_goal(l):
    first = [30, 50, 75, 105, 135]
    if l <= 5: return first[l - 1]
    return max(1, gd_round(135 * (1.0 + 0.10 * (l - 5))))

def params_for(l):
    if l <= 20:
        round_s = [27.0, 25.0, 24.0, 22.0, 21.0][l - 1] if l <= 5 else 20.0
        size = [124.0, 112.0, 101.0, 92.0, 84.0][l - 1] if l <= 5 else max(68.0, 84.0 - (l - 5) * 1.5)
        return {"round_seconds": round_s, "target_size": size, "lifetime": 0.0, "decoy_chance": 0.0,
                "decoy_penalty": 0, "move_speed": 0.0, "pattern_name": ""}
    t = span(l, 21, 50)
    size = round(lerp(66.0, 56.0, t), 1)
    life = round(lerp(2.0, 1.3, t), 2)
    decoy = 0.0 if l < 31 else round(lerp(0.08, 0.25, span(l, 31, 50)), 2)
    pen = 0 if l < 31 else int(round(lerp(20, 30, span(l, 31, 50))))
    move = 0.0 if l < 41 else round(lerp(20.0, 50.0, span(l, 41, 50)), 1)
    name = ("VANISHING TARGETS" if l <= 30 else "DECOY RUNES" if l <= 40 else "DRIFTING TARGETS" if l <= 49 else "MASTER'S GAUNTLET")
    return {"round_seconds": 20.0, "target_size": size, "lifetime": life, "decoy_chance": decoy,
            "decoy_penalty": pen, "move_speed": move, "pattern_name": name}

def max_score(round_s):
    hits = int(round_s / 0.45)
    return sum(10 + min(i, 10) * 2 for i in range(hits))

def play(p, rng, skilled):
    base = (0.30 if skilled else 0.38)
    k = (0.11 if skilled else 0.14)
    # Each simulated player has their own speed: population spread (lognormal) around the typical player.
    pop = math.exp(rng.gauss(0, 0.08 if skilled else 0.15))
    mean = (base + k * math.log2(1 + 250.0 / p["target_size"])) * (1 + p["move_speed"] / 300.0) * pop
    sigma = 0.22 if skilled else 0.28
    mu = math.log(mean) - sigma * sigma / 2
    err = 0.025 if skilled else 0.07
    if p["lifetime"] > 0: err *= min(2.5, max(1.0, 1.2 / p["lifetime"]))
    t = 0.0; combo = 0; score = 0
    T = p["round_seconds"]
    while t < T:
        if p["decoy_chance"] > 0 and rng.random() < p["decoy_chance"] and rng.random() < err:
            t += 0.30; score = max(0, score - p["decoy_penalty"]); combo = 0
            if t >= T: break
        x = rng.lognormvariate(mu, sigma)
        if p["lifetime"] > 0 and x > p["lifetime"]:
            t += p["lifetime"]; combo = 0
            continue
        t += x
        if t <= T:
            combo += 1
            score += 10 + min(combo - 1, 10) * 2
    return score

def dist(l, p, skilled):
    rng = random.Random(9100 + l * 13 + (1 if skilled else 0))
    return sorted(play(p, rng, skilled) for _ in range(RUNS))

def quantile(xs, q): return xs[min(len(xs) - 1, max(0, int(q * len(xs))))]
def rate(xs, thr): return sum(1 for x in xs if x >= thr) / float(len(xs))
def r5(x): return int(round(x / 5.0) * 5)

def build():
    levels, report = [], []
    prev_goal = 0
    for l in range(1, 51):
        p = params_for(l)
        avg, skl = dist(l, p, False), dist(l, p, True)
        mx = max_score(p["round_seconds"])
        if l <= 10:
            goal = legacy_goal(l)
            three = int(math.ceil(goal * 1.6))
        else:
            pass_target = 0.30 if l == 50 else lerp(0.85, 0.45, span(l, 11, 49))
            goal = min(r5(quantile(avg, 1.0 - pass_target)), int(mx * 0.85))
            # Shipped goals for 1-10 are very gentle, so ramp up from them at most +12% per level
            # (the shipped curve used +10%), and never let a goal fall as levels get harder.
            goal = min(goal, r5(prev_goal * 1.12) if prev_goal * 1.12 - prev_goal >= 3 else prev_goal + 5)
            goal = max(goal, prev_goal)
            # Same rule as the shipped game (160% of the goal), but never beyond what a skilled player reaches 60% of the time.
            three = min(int(math.ceil(goal * 1.6)), r5(quantile(skl, 0.60)))
            three = min(max(three, goal + 25), int(mx * 0.88) // 5 * 5)
        prev_goal = goal
        coins = 15 + 2 * l + (50 if l % 10 == 0 else 0) + (150 if l == 50 else 0)
        name = p["pattern_name"] or ("SMALLER TARGETS" if l > 5 else "WARM-UP")
        bits = ["%d seconds" % p["round_seconds"]]
        if p["lifetime"] > 0: bits.append("targets vanish after %.1fs" % p["lifetime"])
        if p["decoy_chance"] > 0: bits.append("avoid the decoys")
        if p["move_speed"] > 0: bits.append("targets drift")
        obj = "%s: %s, score %d+" % (name.title(), ", ".join(bits), goal)
        levels.append({"level": l, "tier": tier(l), "objective": obj, "params": p, "goal_score": goal,
                       "stars": {"two_score": goal, "three_score": three},
                       "rewards": {"first_clear_coins": coins}, "unlock": {"requires_level": l - 1}})
        report.append((l, p, goal, three, mx, rate(avg, goal), rate(skl, goal), rate(avg, three), rate(skl, three)))
    for a, b in zip(levels, levels[1:]):
        assert b["params"]["target_size"] <= a["params"]["target_size"] + 1e-9, ("size", b["level"])
        assert b["params"]["decoy_chance"] >= a["params"]["decoy_chance"] - 1e-9, ("decoy", b["level"])
        assert b["params"]["move_speed"] >= a["params"]["move_speed"] - 1e-9, ("move", b["level"])
        if a["params"]["lifetime"] > 0:
            assert 0 < b["params"]["lifetime"] <= a["params"]["lifetime"] + 1e-9, ("life", b["level"])
    return {"schema": 1, "game": "fast", "level_count": 50, "levels": levels}, report

if __name__ == "__main__":
    data, report = build()
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data", "levels", "fast.json")
    with open(out, "w", newline="\n") as f:
        json.dump(data, f, indent=1); f.write("\n")
    print("wrote", os.path.normpath(out), len(data["levels"]), "levels")
    if "--table" in sys.argv:
        print("lvl  sec size  life decoy move  goal 3star  max | pass(avg/skl)  3star(avg/skl)")
        for l, p, g, t, mx, pa, ps, ta, ts in report:
            print("%2d  %4.0f %5.1f %4.2f %4.2f %5.1f %5d %5d %5d | %3.0f%% / %3.0f%%    %3.0f%% / %3.0f%%" % (
                l, p["round_seconds"], p["target_size"], p["lifetime"], p["decoy_chance"], p["move_speed"], g, t, mx, pa*100, ps*100, ta*100, ts*100))
