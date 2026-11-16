#!/usr/bin/env python3
"""Generates data/levels/stack.json (50 Perfect Stack levels) for the BALANCE redesign.

Run from the project folder:  python tools/gen_stack_levels.py [--table]      (takes a few minutes)
Deterministic.

Perfect Stack is now a balance game. Blocks of different widths, heights and weights slide across the top; tap DROP to
place the current one (the next one is shown). The tower falls when, for any block, the centre of mass of that block plus
everything resting on it is further past the edge of what it stands on than the level's grip allows.
Score = number of blocks the tower holds.

The rules live in scripts/stack_rules.gd; this file is the Python mirror used for calibration.

  A block lands on the highest block its span overlaps by more than 4 px (the 'parent'); the table is the first parent.
  Block i is stable when  a - grip <= COM(i + everything above it) <= b + grip,  [a, b] = overlap of i with its parent.
  Mass = width x height / 1000, doubled for a heavy block.

Calibration uses simulated players (ASSUMPTIONS, not measured on real players):
  both choose the aim point (7 candidates around the top block) that leaves the tower most stable; the average player does so
  only 70% of the time and otherwise centres the block; neither uses the 'next block' preview (real players can).
  tap position error = Normal(0, sqrt((sigma_t x speed)^2 + 3^2 + plan^2)) px,  sigma_t = 80 ms / 50 ms, plan error 8 px / 2 px
  each simulated player has their own sigma_t (lognormal spread 0.20)
"""
import json, math, os, random, sys

RUNS = 400
PLAY_W = 560.0
TABLE_H = 24.0
MIN_OVERLAP = 4.0
LANE_PAD = 70.0     # the lane is the table plus 70 px each side, widened by LANE_SCALE
LANE_SCALE = 1.35
SIM_CAP = 60

def lerp(a, b, t): return a + (b - a) * t
def span(l, lo, hi): return (l - lo) / float(hi - lo)

def tier(level):
    for lo, hi, name in [(1,5,"Tutorial"),(6,10,"Easy"),(11,20,"Normal"),(21,30,"Challenging"),(31,40,"Hard"),(41,49,"Expert"),(50,50,"Master")]:
        if lo <= level <= hi: return name

def shape(d, l):
    """All knobs as smooth functions of one difficulty value d (0 = gentlest, 1 = Master); d is solved per level in build()."""
    heavy = 0.0 if d < 0.5 else round(lerp(0.0, 0.45, (d - 0.5) / 0.5), 3)
    name = ("FIRST BLOCKS" if l <= 5 else "MIXED SIZES" if l <= 10 else "HEAVY STONES" if l <= 20 else "NARROW TOWERS" if l <= 30
            else "SKY SPIRE" if l <= 40 else "STORM TOWER" if l <= 49 else "MASTER'S SPIRE")
    return {"table_width": int(round(lerp(270.0, 120.0, d))), "min_w": int(round(lerp(110.0, 24.0, d))),
            "max_w": int(round(lerp(150.0, 240.0, d))), "max_h": int(round(lerp(30.0, 60.0, d))),
            "heavy_chance": heavy, "grip": round(lerp(16.0, 0.5, d), 1),
            "speed_start": round(lerp(115.0, 290.0, d), 1), "speed_gain": round(lerp(1.5, 4.0, d), 1),
            "speed_cap": round(lerp(150.0, 340.0, d), 1), "max_height": 60, "pattern_name": name}

def draw_block(p, rng):
    w = float(int(round(rng.uniform(p["min_w"], p["max_w"]))))
    h = float(int(round(rng.uniform(24, p["max_h"]))))
    heavy = rng.random() < p["heavy_chance"]
    return w, h, w * h / 1000.0 * (2.0 if heavy else 1.0)

# tower entries: [x, y, w, h, m, parent]
def new_tower(p):
    tw = float(p["table_width"])
    return [[(PLAY_W - tw) / 2.0, 0.0, tw, TABLE_H, 1e9, -1]]

def find_parent(tower, x, w):
    best = -1; best_top = -1.0; best_ov = 0.0
    for i, b in enumerate(tower):
        ov = min(x + w, b[0] + b[2]) - max(x, b[0])
        if ov <= MIN_OVERLAP: continue
        top = b[1] + b[3]
        if top > best_top + 0.01 or (abs(top - best_top) <= 0.01 and ov > best_ov):
            best, best_top, best_ov = i, top, ov
    return best

def moments(tower):
    n = len(tower); M = [0.0] * n; MX = [0.0] * n
    for i in range(n - 1, 0, -1):
        x, y, w, h, m, par = tower[i]
        M[i] += m; MX[i] += m * (x + w / 2.0)
        if par > 0:
            M[par] += M[i]; MX[par] += MX[i]
    return M, MX

def margin_with(tower, M, MX, x, w, m, grip):
    """Smallest stability margin of the tower if a block (x, w, m) were added now. -1e9 when it misses everything."""
    par = find_parent(tower, x, w)
    if par < 0: return -1e9
    cx = x + w / 2.0
    pb = tower[par]
    a = max(x, pb[0]); b = min(x + w, pb[0] + pb[2])
    best = min(cx - a, b - cx) + grip
    i = par
    while i > 0:
        bx = tower[i]; pp = tower[bx[5]]
        a = max(bx[0], pp[0]); b = min(bx[0] + bx[2], pp[0] + pp[2])
        com = (MX[i] + m * cx) / (M[i] + m)
        mg = min(com - a, b - com) + grip
        if mg < best: best = mg
        i = bx[5]
    # blocks that do not carry the new block keep their old margins; the tower only ever passes those (checked after placement)
    return best

def tower_margin(tower, grip):
    M, MX = moments(tower)
    best = 1e9
    for i in range(1, len(tower)):
        x, y, w, h, m, par = tower[i]
        pb = tower[par]
        a = max(x, pb[0]); b = min(x + w, pb[0] + pb[2])
        com = MX[i] / M[i]
        best = min(best, min(com - a, b - com) + grip)
    return best

def play(p, rng, skilled, pop, cap):
    sig_t = (0.050 if skilled else 0.080) * pop
    plan = 2.0 if skilled else 8.0
    tower = new_tower(p)
    v = p["speed_start"]; count = 0
    cur = draw_block(p, rng)
    grip = p["grip"]
    while True:
        w, h, m = cur
        if count == 0:
            x = tower[0][0] + tower[0][2] / 2.0 - w / 2.0                  # the first drop always lands centred (tutorial rule)
        else:
            M, MX = moments(tower)
            top = max(range(len(tower)), key=lambda i: (tower[i][1] + tower[i][3], i))
            tb = tower[top]
            half = (tb[2] + w) / 2.0; centre = tb[0] + tb[2] / 2.0
            cands = [centre + f * half - w / 2.0 for f in (-0.6, -0.4, -0.2, 0.0, 0.2, 0.4, 0.6)]
            best_x = max(cands, key=lambda cx: margin_with(tower, M, MX, cx, w, m, grip))
            if (not skilled) and rng.random() > 0.70: best_x = centre - w / 2.0
            sd = math.sqrt((sig_t * v) ** 2 + 9.0 + plan ** 2)
            x = best_x + rng.gauss(0, sd)
            lane_w = (tower[0][2] + 2 * LANE_PAD) * LANE_SCALE; lane_c = tower[0][0] + tower[0][2] / 2.0
            lane_l = lane_c - lane_w / 2.0; lane_r = lane_c + lane_w / 2.0
            x = min(max(lane_l, x), lane_r - w)
        par = find_parent(tower, x, w)
        if par < 0: break
        tower.append([x, tower[par][1] + tower[par][3], w, h, m, par])
        if count > 0 and tower_margin(tower, grip) < 0: break
        count += 1
        v = min(p["speed_cap"], v + p["speed_gain"])
        if count >= cap: break
        cur = draw_block(p, rng)
    return count

def dist(l, p, skilled, cap, runs=None):
    rng = random.Random(8800 + l * 19 + (1 if skilled else 0))
    out = []
    for _ in range(runs or RUNS):
        pop = math.exp(rng.gauss(0, 0.20))
        out.append(play(p, rng, skilled, pop, cap))
    return sorted(out)

def quantile(xs, q): return xs[min(len(xs) - 1, max(0, int(q * len(xs))))]
def rate(xs, thr): return sum(1 for x in xs if x >= thr) / float(len(xs))

def goal_for(l):
    return int(round(4.0 + 14.0 * (l - 1) / 49.0))

def target_for(l):
    if l <= 10: return 0.97 - 0.12 * span(l, 1, 10)
    return 0.30 if l == 50 else lerp(0.85, 0.45, span(l, 11, 49))

def solve_d(l, goal, target, d_lo):
    """Bisect the difficulty value so the modelled average player clears `goal` blocks with probability `target`."""
    lo, hi = d_lo, 1.0
    if rate(dist(l, shape(lo, l), False, goal, 160), goal) <= target: return lo
    if rate(dist(l, shape(hi, l), False, goal, 160), goal) >= target: return hi if l >= 25 else lo
    for _ in range(9):
        mid = (lo + hi) / 2.0
        if rate(dist(l, shape(mid, l), False, goal, 160), goal) > target: lo = mid
        else: hi = mid
    return (lo + hi) / 2.0

def d_for(l):
    """Difficulty schedule: every knob moves smoothly with the level (see shape())."""
    return lerp(0.40, 0.76, (l - 1) / 49.0)

def build():
    levels, report = [], []
    prev_goal, prev_three = 0, 0
    for l in range(1, 51):
        d = d_for(l)
        p = shape(d, l)
        avg, skl = dist(l, p, False, 60), dist(l, p, True, 60)
        goal = max(3, prev_goal, goal_for(l))
        three = min(int(math.ceil(goal * 1.5)), quantile(skl, 0.60))
        three = max(three, goal + 2)
        three = max(prev_three, min(three, prev_three + 3)) if l > 1 else three
        three = max(three, goal + 2)
        p["max_height"] = three + 4
        prev_goal, prev_three = goal, three
        coins = 15 + 2 * l + (50 if l % 10 == 0 else 0) + (150 if l == 50 else 0)
        obj = "%s: keep a %d-block tower standing" % (p["pattern_name"].title(), goal)
        if p["heavy_chance"] > 0: obj += " (heavy blocks)"
        levels.append({"level": l, "tier": tier(l), "objective": obj, "params": p, "goal_score": goal,
                       "stars": {"two_score": goal, "three_score": three},
                       "rewards": {"first_clear_coins": coins}, "unlock": {"requires_level": l - 1}})
        report.append((l, p, goal, three, rate(avg, goal), rate(skl, goal), rate(avg, three), rate(skl, three), quantile(avg, 0.5), d))
        print("level", l, "done", file=sys.stderr, flush=True)
    for a, b in zip(levels, levels[1:]):
        assert b["goal_score"] >= a["goal_score"], ("goal", b["level"])
    return {"schema": 1, "game": "stack", "level_count": 50, "levels": levels}, report

if __name__ == "__main__":
    data, report = build()
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data", "levels", "stack.json")
    with open(out, "w", newline="\n") as f:
        json.dump(data, f, indent=1); f.write("\n")
    print("wrote", os.path.normpath(out), len(data["levels"]), "levels")
    if "--table" in sys.argv:
        print("lvl   d  tbl  w-range maxh heavy grip  v0 gain cap | goal 3star cap | pass(avg/skl)  3star(avg/skl) median")
        for l, p, g, t, pa, ps, ta, ts, med, d in report:
            print("%2d %.2f %3d %3d-%3d %3d  %.2f %4.1f %4.0f %4.1f %4.0f | %3d %3d %3d | %3.0f%% / %3.0f%%   %3.0f%% / %3.0f%%  %d" % (
                l, d, p["table_width"], p["min_w"], p["max_w"], p["max_h"], p["heavy_chance"], p["grip"], p["speed_start"], p["speed_gain"], p["speed_cap"], g, t, p["max_height"], pa*100, ps*100, ta*100, ts*100, med))
