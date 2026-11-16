#!/usr/bin/env python3
"""Phase 56: writes data/levels/claw.json (50 levels, schema 1).
Run from the project folder:  python3 tools/gen_levels_batch_h.py   (seeded, repeatable)
The simulation below is a line-for-line port of scripts/games/claw_grab_rules.gd; the real check is the Godot tests
(LevelData.validate() replays every stored plan inside Godot)."""
import math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_levels_batch_a import tier, lerp, envelope, save

def r5(x): return int(5 * math.floor(x / 5.0))

CG_L0 = 20.0; CG_SPAN = 320.0; CG_DT = 1.0 / 120.0; CG_RES = 72; CG_CYCLE = 192; CG_MAXDELAY = 1300

CL = [0.0]
for _ in range(30000): CL.append(CL[-1] + CG_DT)      # the same running sum the game makes

def cg_tri(u):
    ph = math.fmod(u, 2.0 * CG_SPAN)
    if ph > CG_SPAN: ph = 2.0 * CG_SPAN - ph
    return CG_L0 + ph

def cg_claw_x(speed, clock): return cg_tri(speed * clock)
def cg_prize_x(pz, clock): return cg_tri(pz["x"] - CG_L0 + pz["speed"] * clock)

def cg_resolve(prizes, alive, gw, drop_x, clock):
    best = -1; best_d = 1000000.0
    for i, pz in enumerate(prizes):
        if not alive[i]: continue
        d = abs(cg_prize_x(pz, clock) - drop_x)
        if d <= gw and d < best_d: best_d = d; best = i
    return best

def cg_plan(prizes, cspeed, gw, drops):
    alive = [True] * len(prizes); k = 0; plan = []; score = 0
    for _ in range(drops):
        if not any(alive): break
        top = None
        for d in range(0, CG_MAXDELAY + 1):
            kd = k + d
            cx = cg_claw_x(cspeed, CL[kd])
            i = cg_resolve(prizes, alive, gw, cx, CL[kd + CG_RES])
            v = prizes[i]["v"] if i >= 0 else 0
            if top is None or v > top[0]: top = (v, d, i)
        v, d, i = top
        plan.append(d); kd = k + d
        if i >= 0: alive[i] = False; score += v
        k = kd + CG_CYCLE
    return plan, score

def cg_run(prizes, cspeed, gw, plan):
    """Plays the plan the way the game does (step by step) and returns the score."""
    alive = [True] * len(prizes); k = 0; score = 0
    for d in plan:
        k += d
        drop_x = cg_claw_x(cspeed, CL[k])
        i = cg_resolve(prizes, alive, gw, drop_x, CL[k + CG_RES])
        if i >= 0: alive[i] = False; score += prizes[i]["v"]
        k += CG_CYCLE
    return score

def claw_level(n):
    t = (n - 1) / 49.0; rng = random.Random(6600 + n)
    count = int(round(lerp(8, 13, t))); drops = int(round(lerp(6, 9, t)))
    cspeed = float(round(lerp(70, 150, t))); gw = float(round(lerp(26, 16, t)))
    moving = lerp(0.0, 0.9, t); vmax = lerp(30, 90, t)
    for attempt in range(200):
        prizes = []
        for i in range(count):
            speed = float(round(rng.uniform(20, vmax))) if rng.random() < moving else 0.0
            for _ in range(60):
                x = float(rng.randint(30, 330))
                if speed > 0 or all(abs(x - p["x"]) >= 40 for p in prizes if p["speed"] == 0): break
            prizes.append({"x": x, "speed": speed, "v": rng.choice([10, 10, 20, 20, 30, 50])})
        plan, best = cg_plan(prizes, cspeed, gw, drops)
        top = sum(sorted((p["v"] for p in prizes), reverse=True)[:drops])
        if len(plan) == drops and best >= 0.8 * top: break
    else:
        raise SystemExit("claw level %d not found" % n)
    assert cg_run(prizes, cspeed, gw, plan) == best
    goal = max(10, r5(lerp(0.40, 0.70, t) * best)); two = goal; three = max(two + 5, r5(lerp(0.75, 0.92, t) * best))
    assert goal <= int(best * 0.85) and three <= best, (n, goal, three, best)
    obj = "%s: win prizes worth %d with %d drops" % (tier(n), goal, drops)
    p = {"prizes": prizes, "claw_speed": cspeed, "gw": gw, "drops": drops, "plan": plan, "best": best}
    lv = envelope(n, obj, p, goal, {"two_score": two, "three_score": three})
    return lv

def make_claw():
    levels = [claw_level(n) for n in range(1, 51)]
    for lv in levels:
        p = lv["params"]; print("claw", lv["level"], "prizes", len(p["prizes"]), "drops", p["drops"], "best", p["best"], "goal", lv["goal_score"], "three", lv["stars"]["three_score"])
    save("claw", levels)

if __name__ == "__main__":
    make_claw()
