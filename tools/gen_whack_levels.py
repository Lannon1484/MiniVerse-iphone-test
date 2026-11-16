#!/usr/bin/env python3
"""Generates data/levels/whack.json (50 Whack-a-Mole levels).

Run from the project folder:  python tools/gen_whack_levels.py [--table]
Deterministic.

Levels 1-10 reproduce the shipped game exactly (snake chance, mole visibility, goals, 3-star rule).
Levels 11-20 keep the shipped mechanics but get smoothed goals.
Levels 21-50 are new: faster moles, shorter gaps, bigger snake penalty, and from level 31 up to 2-3 moles
up at once.

Goals for 11-50 are calibrated with a reaction model (ASSUMPTIONS, not measured on real players):

  reaction to a new mole ~ LogNormal(mean 0.42 s avg / 0.33 s skilled), sigma 0.22 / 0.18, x personal speed factor
  a mole that is already visible when the player is free is reacted to 30% faster (they have seen it)
  tapping a snake by mistake: 5% (avg) / 2% (skilled), rising as the visible time shrinks below 0.6 s
  tapping an empty hole by mistake instead of the mole: 4% / 1.5% (costs 0.25 s and the combo)

Scoring mirrors scripts/whack_a_mole.gd: combo += 1, then 10 + min(combo, 10)*2 per mole; a snake costs
snake_penalty points and resets the combo; a mole that leaves unhit resets the combo.
"""
import json, math, os, random, sys

RUNS = 2500

def lerp(a, b, t): return a + (b - a) * t
def span(l, lo, hi): return (l - lo) / float(hi - lo)

def tier(level):
    for lo, hi, name in [(1,5,"Tutorial"),(6,10,"Easy"),(11,20,"Normal"),(21,30,"Challenging"),(31,40,"Hard"),(41,49,"Expert"),(50,50,"Master")]:
        if lo <= level <= hi: return name

def gd_round(x): return int(math.floor(x + 0.5))

def legacy_goal(l):
    first = [35, 50, 65, 85, 105]
    if l <= 5: return first[l - 1]
    return max(1, gd_round(105 * (1.0 + 0.10 * (l - 5))))

def params_for(l):
    if l <= 20:
        if l <= 5:
            snake = [0.0, 0.04, 0.07, 0.10, 0.13][l - 1]
            base = [2.0, 1.85, 1.7, 1.55, 1.4][l - 1]
            decay = 0.008
        else:
            snake = min(0.29, 0.13 + (l - 5) * 0.015)
            base = 1.4 - (l - 5) * 0.05
            decay = 0.009
        return {"round_seconds": 20.0, "snake_chance": round(snake, 4), "visible_base": round(base, 4),
                "visible_decay": decay, "visible_min": 0.70, "spawn_gap": 0.15, "max_active": 1,
                "snake_penalty": 25, "pattern_name": ""}
    if l <= 30:
        t = span(l, 21, 30)
        return {"round_seconds": 20.0, "snake_chance": round(lerp(0.30, 0.34, t), 3), "visible_base": round(lerp(0.70, 0.62, t), 3),
                "visible_decay": 0.009, "visible_min": round(lerp(0.68, 0.56, t), 3), "spawn_gap": round(lerp(0.14, 0.10, t), 3),
                "max_active": 1, "snake_penalty": int(round(lerp(26, 32, t))), "pattern_name": "QUICK BURROWS"}
    if l <= 40:
        t = span(l, 31, 40)
        return {"round_seconds": 20.0, "snake_chance": round(lerp(0.30, 0.33, t), 3), "visible_base": round(lerp(1.00, 0.84, t), 3),
                "visible_decay": 0.009, "visible_min": round(lerp(0.78, 0.64, t), 3), "spawn_gap": round(lerp(0.50, 0.38, t), 3),
                "max_active": 2, "snake_penalty": int(round(lerp(32, 36, t))), "pattern_name": "TWIN BURROWS"}
    if l <= 49:
        t = span(l, 41, 49)
        return {"round_seconds": 20.0, "snake_chance": round(lerp(0.33, 0.36, t), 3), "visible_base": round(lerp(0.84, 0.74, t), 3),
                "visible_decay": 0.009, "visible_min": round(lerp(0.62, 0.54, t), 3), "spawn_gap": round(lerp(0.36, 0.28, t), 3),
                "max_active": 2, "snake_penalty": int(round(lerp(36, 40, t))), "pattern_name": "MOLE SWARM"}
    return {"round_seconds": 20.0, "snake_chance": 0.36, "visible_base": 0.78, "visible_decay": 0.009, "visible_min": 0.50,
            "spawn_gap": 0.26, "max_active": 3, "snake_penalty": 40, "pattern_name": "MASTER'S WHACK"}

def max_score(round_s):
    hits = int(round_s / 0.45)
    return sum(10 + min(i + 1, 10) * 2 for i in range(hits))

def vis_for(p, hits):
    return max(p["visible_min"], p["visible_base"] - hits * p["visible_decay"])

def play(p, rng, skilled):
    mu_r = 0.33 if skilled else 0.42
    sig = 0.18 if skilled else 0.22
    pop = math.exp(rng.gauss(0, 0.08 if skilled else 0.15))
    e_snake0 = 0.02 if skilled else 0.05
    e_hole0 = 0.015 if skilled else 0.04
    T = p["round_seconds"]
    m = p["max_active"]
    events = []                      # (time, kind) kind: 'hit' | 'reset' | 'snake'
    clear_times = []                 # clear time of every spawned target
    hit_times = []
    t_spawn = 0.4
    pf = 0.0                         # player free from this time
    while t_spawn < T:
        ts = t_spawn
        hits_so_far = sum(1 for h in hit_times if h <= ts)
        v = vis_for(p, hits_so_far)
        snake = rng.random() < p["snake_chance"]
        expire = ts + v
        rush = max(1.0, 0.6 / v)
        start = max(pf, ts)
        r = rng.lognormvariate(math.log(mu_r * pop) - sig * sig / 2, sig)
        if start > ts: r *= 0.7
        act = start + r
        if snake:
            if act < expire and rng.random() < min(0.35, e_snake0 * rush):
                events.append((act, "snake")); pf = act; clear = act
            else:
                clear = expire                 # snake leaves on its own, no cost
        else:
            if rng.random() < min(0.30, e_hole0 * rush):
                events.append((act, "reset")); act += 0.25; pf = act
            if act <= expire:
                events.append((act, "hit")); hit_times.append(act); pf = act; clear = act
            else:
                events.append((expire, "reset")); pf = max(pf, min(expire, start + r)); clear = expire
        clear_times.append(clear)
        # next spawn: legacy single-mole rule (gap after the clear) or multi-mole spacing
        if m == 1:
            t_spawn = clear + p["spawn_gap"]
        else:
            cand = ts + p["spawn_gap"]
            active = sorted(c for c in clear_times if c > cand)
            while len(active) >= m:
                cand = active[len(active) - m] + p["spawn_gap"]
                active = sorted(c for c in clear_times if c > cand)
            t_spawn = cand
    score = combo = 0
    for tm, kind in sorted(events):
        if tm > T: break
        if kind == "hit":
            combo += 1; score += 10 + min(combo, 10) * 2
        elif kind == "snake":
            combo = 0; score = max(0, score - p["snake_penalty"])
        else:
            combo = 0
    return score

def dist(l, p, skilled):
    rng = random.Random(4400 + l * 11 + (1 if skilled else 0))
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
            if l <= 20:   # ramp up from the gentle shipped goals at most +12% per level
                goal = min(goal, r5(prev_goal * 1.12) if prev_goal * 1.12 - prev_goal >= 3 else prev_goal + 5)
            goal = max(goal, prev_goal)
            three = min(int(math.ceil(goal * 1.6)), r5(quantile(skl, 0.60)))
            three = min(max(three, goal + 25), int(mx * 0.88) // 5 * 5)
        prev_goal = goal
        coins = 15 + 2 * l + (50 if l % 10 == 0 else 0) + (150 if l == 50 else 0)
        name = p["pattern_name"] or ("FASTER MOLES" if l > 5 else "WARM-UP")
        bits = ["%d seconds" % p["round_seconds"]]
        if p["max_active"] > 1: bits.append("up to %d moles at once" % p["max_active"])
        if p["snake_chance"] > 0: bits.append("snakes cost %d" % p["snake_penalty"] if l > 20 else "avoid the snakes")
        obj = "%s: %s, score %d+" % (name.title(), ", ".join(bits), goal)
        levels.append({"level": l, "tier": tier(l), "objective": obj, "params": p, "goal_score": goal,
                       "stars": {"two_score": goal, "three_score": three},
                       "rewards": {"first_clear_coins": coins}, "unlock": {"requires_level": l - 1}})
        report.append((l, p, goal, three, mx, rate(avg, goal), rate(skl, goal), rate(avg, three), rate(skl, three)))
    for a, b in zip(levels, levels[1:]):
        pa, pb = a["params"], b["params"]
        if pa["max_active"] == pb["max_active"]:
            eb, ea = max(pb["visible_min"], pb["visible_base"]), max(pa["visible_min"], pa["visible_base"])
            assert eb <= ea + 1e-9, ("visible", b["level"])
            assert pb["visible_min"] <= pa["visible_min"] + 1e-9, ("visible_min", b["level"])
        assert pb["max_active"] >= pa["max_active"], ("max_active", b["level"])
        assert pb["snake_chance"] >= pa["snake_chance"] - 1e-9 or b["level"] == 31, ("snake", b["level"])
    return {"schema": 1, "game": "whack", "level_count": 50, "levels": levels}, report

if __name__ == "__main__":
    data, report = build()
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data", "levels", "whack.json")
    with open(out, "w", newline="\n") as f:
        json.dump(data, f, indent=1); f.write("\n")
    print("wrote", os.path.normpath(out), len(data["levels"]), "levels")
    if "--table" in sys.argv:
        print("lvl act snake  vis  vmin gap  pen  goal 3star  max | pass(avg/skl)  3star(avg/skl)")
        for l, p, g, t, mx, pa, ps, ta, ts in report:
            print("%2d   %d  %.3f %.2f %.2f %.2f %3d %5d %5d %5d | %3.0f%% / %3.0f%%    %3.0f%% / %3.0f%%" % (
                l, p["max_active"], p["snake_chance"], p["visible_base"], p["visible_min"], p["spawn_gap"], p["snake_penalty"], g, t, mx, pa*100, ps*100, ta*100, ts*100))
