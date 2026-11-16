#!/usr/bin/env python3
"""Phase 51: writes data/levels/{mender,lift,sorter,flash}.json (50 levels each, schema 1).
Run from the project folder:  python3 tools/gen_levels_batch_c.py   (seeded, repeatable)
The numeric rules mirror scripts/games/*_rules.gd; the real check is LevelData.validate() in the Godot tests."""
import math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_levels_batch_a import tier, lerp, envelope, save

def r5(x): return int(round(x / 5.0)) * 5

# ------------------------------------------------------------------ Meteor Mender
def make_mender():
    levels, prev_goal = [], 0
    for n in range(1, 51):
        t = (n - 1) / 49.0
        shields = 5 if n <= 10 else 4 if n <= 25 else 3 if n <= 40 else 2
        big = 0.0 if n < 10 else round(lerp(0.10, 0.35, (n - 10) / 40.0), 3)
        p = {"round_seconds": round(lerp(30, 22, t), 1), "spawn_gap": round(lerp(1.5, 0.55, t), 2),
             "fall_speed": int(round(lerp(110, 330, t))), "meteor_size": int(round(lerp(100, 64, t))),
             "shields": shields, "big_chance": big}
        bound = max(1, int((p["round_seconds"] - 1.5) // p["spawn_gap"])) * 10
        frac = lerp(0.30, 0.60, t)
        goal = max(prev_goal, r5(bound * frac))
        three = r5(bound * min(frac + 0.20, 0.85))
        assert goal <= int(bound * 0.65) and three > goal and three <= int(bound * 0.9), (n, goal, three, bound)
        prev_goal = goal
        obj = "%s: mend meteors for %g seconds, %d shields, score %d+%s" % (tier(n), p["round_seconds"], shields, goal, ", big meteors take two taps" if big > 0 else "")
        levels.append(envelope(n, obj, p, goal, {"two_score": goal, "three_score": three}))
    save("mender", levels)

# ------------------------------------------------------------------ Lantern Lift
def make_lift():
    rng = random.Random(1101)
    levels, prev_goal = [], 0
    for n in range(1, 51):
        t = (n - 1) / 49.0
        gates = int(round(lerp(8, 36, t)))
        shift = lerp(0.12, 0.34, t)
        centers, c = [], 0.5
        for _ in range(gates):
            c = min(0.7, max(0.3, c + rng.uniform(-shift, shift)))
            centers.append(round(c, 3))
        p = {"gates": gates, "gate_gap": int(round(lerp(250, 150, t))), "spacing": int(round(lerp(400, 300, t))),
             "scroll_speed": int(round(lerp(150, 250, t))), "lift_speed": int(round(lerp(400, 420, t))),
             "gravity": int(round(lerp(1000, 1200, t))), "centers": centers}
        assert p["spacing"] / p["scroll_speed"] >= 1.1
        apex = p["lift_speed"] ** 2 / (2.0 * p["gravity"]); assert 60 <= apex <= 140
        frac = lerp(0.50, 0.80, t)
        need = max(prev_goal // 10, math.ceil(gates * frac))
        three_gates = min(gates, math.ceil(gates * min(frac + 0.20, 1.0)))
        goal, three = need * 10, three_gates * 10
        assert goal <= int(gates * 10 * 0.85) and three > goal, (n, goal, three)
        prev_goal = goal
        obj = "%s: fly through %d of %d cloud gates" % (tier(n), need, gates)
        levels.append(envelope(n, obj, p, goal, {"two_score": goal, "three_score": three}))
    save("lift", levels)

# ------------------------------------------------------------------ Gate Sorter
def gs_points(streak): return 10 + min(streak, 10) * 2
def gs_max(items): return sum(gs_points(i) for i in range(items))

def make_sorter():
    rng = random.Random(1202)
    levels, prev_goal = [], 0
    for n in range(1, 51):
        t = (n - 1) / 49.0
        items = int(round(lerp(12, 50, t)))
        colors = 2 if n <= 10 else 3 if n <= 30 else 4
        strikes = 5 if n <= 10 else 4 if n <= 25 else 3 if n <= 40 else 2
        seq = []
        while len(seq) < items:
            v = rng.randrange(colors)
            if len(seq) >= 3 and seq[-1] == seq[-2] == seq[-3] == v: continue
            seq.append(v)
        for c in range(colors):
            if c not in seq: seq[c] = c
            # keep the run rule after the forced edit
        for i in range(3, items):
            if seq[i] == seq[i - 1] == seq[i - 2] == seq[i - 3]: seq[i] = (seq[i] + 1) % colors
        p = {"items": items, "colors": colors, "sequence": seq, "item_time": round(lerp(3.2, 1.1, t), 2),
             "spawn_gap": round(lerp(2.0, 0.55, t), 2), "strikes": strikes}
        bound = gs_max(items)
        frac = lerp(0.35, 0.70, t)
        goal = max(prev_goal, r5(bound * frac))
        three = r5(bound * min(frac + 0.20, 0.90))
        assert goal <= int(bound * 0.75) and three > goal and three <= int(bound * 0.92), (n, goal, three, bound)
        prev_goal = goal
        obj = "%s: sort %d items into %d bins, %d strikes, score %d+" % (tier(n), items, colors, strikes, goal)
        levels.append(envelope(n, obj, p, goal, {"two_score": goal, "three_score": three}))
    save("sorter", levels)

# ------------------------------------------------------------------ Flash Count
def fc_points(streak): return 20 + min(streak, 5) * 5
def fc_max(rounds): return sum(fc_points(i) for i in range(rounds))

def make_flash():
    rng = random.Random(1303)
    levels, prev_goal = [], 0
    for n in range(1, 51):
        t = (n - 1) / 49.0
        rounds = int(round(lerp(8, 18, t)))
        max_dots = int(round(lerp(3, 10, t)))
        lives = 4 if n <= 10 else 3 if n <= 30 else 2
        counts = []
        while len(counts) < rounds:
            v = rng.randint(1, max_dots)
            if len(counts) >= 2 and counts[-1] == counts[-2] == v: continue
            counts.append(v)
        p = {"rounds": rounds, "counts": counts, "max_dots": max_dots, "show_time": round(lerp(1.4, 0.7, t), 2), "lives": lives, "choices": 4}
        assert p["show_time"] >= 0.05 * max_dots + 0.1
        bound = fc_max(rounds)
        frac = lerp(0.40, 0.70, t)
        goal = max(prev_goal, r5(bound * frac))
        three = r5(bound * min(frac + 0.20, 0.90))
        assert goal <= int(bound * 0.75) and three > goal and three <= int(bound * 0.92), (n, goal, three, bound)
        prev_goal = goal
        obj = "%s: count up to %d flashing dots over %d rounds, %d lives, score %d+" % (tier(n), max_dots, rounds, lives, goal)
        levels.append(envelope(n, obj, p, goal, {"two_score": goal, "three_score": three}))
    save("flash", levels)

if __name__ == "__main__":
    make_mender(); make_lift(); make_sorter(); make_flash()
