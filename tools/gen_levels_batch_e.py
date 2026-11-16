#!/usr/bin/env python3
"""Phase 53: writes data/levels/{blocks,orbit,cove,golf}.json (50 levels each, schema 1).
Run from the project folder:  python3 tools/gen_levels_batch_e.py [blocks|orbit|cove|golf ...]   (seeded, repeatable)
The simulations below are ports of scripts/games/*_rules.gd and the games' step functions; the real check is the
Godot tests (LevelData.validate() replays every stored solution inside Godot)."""
import math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_levels_batch_a import tier, lerp, envelope, save

def r5(x): return int(5 * math.floor(x / 5.0))

# ------------------------------------------------------------------ Block Fit
def bf_partition(cols, rows, blocked, k, rng):
    free = [i for i in range(cols * rows) if i not in blocked]
    for _ in range(4000):
        seeds = rng.sample(free, k)
        owner = {c: i for i, c in enumerate(seeds)}
        frontier = list(seeds)
        while len(owner) < len(free):
            rng.shuffle(frontier)
            grew = False
            for c in list(frontier):
                x, y = c % cols, c // cols
                nbrs = [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
                rng.shuffle(nbrs)
                for nx, ny in nbrs:
                    if 0 <= nx < cols and 0 <= ny < rows:
                        n = ny * cols + nx
                        if n in free and n not in owner:
                            owner[n] = owner[c]; frontier.append(n); grew = True; break
            if not grew: break
        if len(owner) < len(free): continue
        sizes = [list(owner.values()).count(i) for i in range(k)]
        if min(sizes) >= 2 and max(sizes) <= 6:
            return owner
    return None

def make_blocks():
    rng = random.Random(3101)
    stages = [(1, 5, 3, 3, 3, 3, 0, 0), (6, 10, 4, 3, 3, 4, 0, 0), (11, 20, 4, 4, 4, 5, 0, 0), (21, 30, 5, 4, 5, 6, 0, 1),
              (31, 40, 5, 5, 6, 8, 1, 2), (41, 50, 6, 6, 8, 10, 2, 4)]
    levels = []
    for lo, hi, cols, rows, p0, p1, b0, b1 in stages:
        for n in range(lo, hi + 1):
            f = (n - lo) / max(1, hi - lo)
            k = int(round(lerp(p0, p1, f))); nb = int(round(lerp(b0, b1, f)))
            while True:
                blocked = sorted(rng.sample(range(cols * rows), nb)) if nb else []
                owner = bf_partition(cols, rows, set(blocked), k, rng)
                if owner: break
            groups = [[c for c, o in owner.items() if o == i] for i in range(k)]
            rng.shuffle(groups)
            pieces, solution = [], []
            for i, g in enumerate(groups):
                mx = min(c % cols for c in g); my = min(c // cols for c in g)
                cells = sorted([[c % cols - mx, c // cols - my] for c in g], key=lambda a: (a[1], a[0]))
                pieces.append({"cells": cells, "color": i % 6})
                solution.append([i, mx, my])
            p = {"cols": cols, "rows": rows, "blocked": blocked, "pieces": pieces, "par": k, "solution": solution}
            obj = "%s: fit %d pieces onto the %dx%d board%s" % (tier(n), k, cols, rows, " (%d squares blocked)" % nb if nb else "")
            levels.append(envelope(n, obj, p, None, {"three_moves": k, "two_moves": k + max(2, k // 2)}))
    save("blocks", levels)

# ------------------------------------------------------------------ Orbit Shot (port of orbit_shot_rules.gd / orbit_shot.gd)
O_SHIP_R = 62.0; O_A0 = -1.5707963267948966; O_DT = 1.0 / 120.0; O_COOL = 0.22

def wrap_angle(a): return math.fmod(math.fmod(a + math.pi, math.tau) + math.tau, math.tau) - math.pi

def orbit_bot(spin, speed, shots, round_s, targets, margin=0.6):
    tg = [dict(t, alive=True) for t in targets]
    clock, cool, score, left = 0.0, 0.0, 0, shots
    bolts = []
    while True:
        if left > 0 and cool <= 0.0:
            for t in tg:
                if not t["alive"]: continue
                tau = (t["r"] - O_SHIP_R) / speed
                d = wrap_angle(t["a"] + t["w"] * (clock + tau) - (O_A0 + spin * clock))
                if abs(d) * t["r"] <= t["h"] * margin:
                    left -= 1; cool = O_COOL; bolts.append([O_A0 + spin * clock, O_SHIP_R]); break
        clock += O_DT
        cool = max(0.0, cool - O_DT)
        for i in range(len(bolts) - 1, -1, -1):
            a, before = bolts[i]; after = before + speed * O_DT; bolts[i][1] = after; hit = False
            for t in tg:
                if not t["alive"]: continue
                if before < t["r"] <= after:
                    d = wrap_angle(t["a"] + t["w"] * clock - a)
                    if abs(d) * t["r"] <= t["h"]:
                        t["alive"] = False; score += t["v"]; hit = True; break
            if hit or after > 230.0: bolts.pop(i)
        if not any(t["alive"] for t in tg) or clock >= round_s or (left <= 0 and not bolts):
            return score

def make_orbit():
    rng = random.Random(3202)
    levels = []
    for n in range(1, 51):
        t = (n - 1) / 49.0
        count = int(round(lerp(4, 14, t))); rings = [105.0, 125.0, 145.0, 162.0][:2 + (n > 8) + (n > 25)]
        spin = round(lerp(1.0, 1.9, t), 2) * rng.choice((-1, 1)); speed = round(lerp(420, 480, t))
        h = round(lerp(20.0, 11.0, t), 1); round_s = round(lerp(35, 55, t)); shots = int(math.ceil(count * lerp(2.2, 1.4, t)))
        while True:
            targets = []
            for i in range(count):
                w = 0.0
                while abs(w - spin) < 0.7 or abs(w) < 0.25:
                    w = round(rng.uniform(-2.0, 2.0), 2)
                gold = n >= 10 and rng.random() < 0.2
                targets.append({"r": rings[i % len(rings)], "a": round(rng.uniform(-3.1, 3.1), 2), "w": w, "h": h, "v": 25 if gold else 10})
            score = orbit_bot(spin, speed, shots, round_s, targets)
            best = sum(x["v"] for x in targets)
            if score >= 0.55 * best and score >= 30: break
        goal = max(10, r5(lerp(0.40, 0.70, t) * score)); two = goal; three = max(two + 5, r5(lerp(0.75, 0.92, t) * score))
        assert goal <= int(best * 0.85) and three <= best
        p = {"ship_spin": spin, "bolt_speed": speed, "shots": shots, "round_s": round_s, "targets": targets}
        obj = "%s: hit %d points' worth of %d targets with %d shots" % (tier(n), goal, count, shots)
        levels.append(envelope(n, obj, p, goal, {"two_score": two, "three_score": three}))
        print("orbit", n, "bot", score, "of", best, "goal", goal, "three", three)
    save("orbit", levels)

# ------------------------------------------------------------------ Cannon Cove (port of cannon_cove_rules.gd / cannon_cove.gd)
C_W = 360.0; C_PX = 30.0; C_PY = 430.0; C_G = 560.0; C_VMAX = 600.0; C_DT = 1.0 / 120.0; C_COOL = 0.35
C_LANES = [250.0, 300.0, 350.0]; C_HALF_H = 15.0

def c_ship_x(s, t):
    start = -s["hw"] if s["dir"] > 0 else C_W + s["hw"]
    return start + s["dir"] * s["speed"] * (t - s["t"])

def c_active(s, t):
    if t < s["t"]: return False
    x = c_ship_x(s, t)
    return -s["hw"] - 1.0 < x < C_W + s["hw"] + 1.0

def c_velocity_for(px, py, n):
    t = n * C_DT
    return ((px - C_PX) / t, (py - C_PY - C_G * C_DT * C_DT * n * (n + 1) * 0.5) / t)

def cove_bot(ships, shots, round_s):
    sh = [dict(s, alive=True, claimed=False) for s in ships]
    clock, cool, score, left = 0.0, 0.0, 0, shots
    balls = []
    while True:
        if left > 0 and cool <= 0.0:
            done = False
            for s in sh:
                if not s["alive"] or s["claimed"] or not c_active(s, clock): continue
                for n in range(70, 241, 6):
                    if not c_active(s, clock + n * C_DT): continue
                    px = c_ship_x(s, clock + n * C_DT)
                    if px < 40.0 or px > C_W - 10.0: continue
                    vx, vy = c_velocity_for(px, C_LANES[s["lane"]], n)
                    if math.hypot(vx, vy) <= C_VMAX * 0.97:
                        left -= 1; cool = C_COOL; s["claimed"] = True; balls.append([vx, vy, C_PX, C_PY]); done = True; break
                if done: break
        clock += C_DT
        cool = max(0.0, cool - C_DT)
        for i in range(len(balls) - 1, -1, -1):
            b = balls[i]
            b[1] += C_G * C_DT; b[2] += b[0] * C_DT; b[3] += b[1] * C_DT
            gone = False
            for s in sh:
                if not s["alive"] or not c_active(s, clock): continue
                if abs(b[2] - c_ship_x(s, clock)) <= s["hw"] and abs(b[3] - C_LANES[s["lane"]]) <= C_HALF_H:
                    s["alive"] = False; score += s["v"]; gone = True; break
            if gone or b[3] > 480.0 or b[2] > C_W + 40.0 or b[2] < -40.0: balls.pop(i)
        any_left = any(s["alive"] and (clock < s["t"] or c_active(s, clock)) for s in sh)
        if not any_left or clock >= round_s or (left <= 0 and not balls):
            return score

def make_cove():
    rng = random.Random(3303)
    levels = []
    for n in range(1, 51):
        t = (n - 1) / 49.0
        count = int(round(lerp(5, 16, t))); lanes = 2 if n <= 10 else 3
        base = round(lerp(40, 100, t)); hw = round(lerp(36, 22, t)); round_s = round(lerp(40, 60, t))
        shots = int(math.ceil(count * lerp(2.0, 1.4, t))); spacing = round_s * 0.7 / count
        dirs = [-1.0, 1.0, -1.0]
        ships = []
        for i in range(count):
            lane = i % lanes
            gold = n >= 8 and rng.random() < 0.2
            ships.append({"t": round(1.0 + i * spacing + rng.uniform(0, 0.6), 2), "lane": lane, "dir": dirs[lane],
                          "speed": round(base * rng.uniform(0.85, 1.15)), "hw": float(hw), "v": 25 if gold else 10})
        score = cove_bot(ships, shots, round_s); best = sum(s["v"] for s in ships)
        assert score >= 0.6 * best, (n, score, best)
        goal = max(10, r5(lerp(0.40, 0.70, t) * score)); two = goal; three = max(two + 5, r5(lerp(0.75, 0.92, t) * score))
        assert goal <= int(best * 0.85) and three <= best
        p = {"ships": ships, "shots": shots, "round_s": round_s}
        obj = "%s: sink %d points' worth of %d ships with %d shots" % (tier(n), goal, count, shots)
        levels.append(envelope(n, obj, p, goal, {"two_score": two, "three_score": three}))
        print("cove", n, "bot", score, "of", best, "goal", goal, "three", three)
    save("cove", levels)


# ------------------------------------------------------------------ Meadow Golf (port of meadow_golf_rules.gd)
G_W = 360.0; G_H = 520.0; G_BR = 8.0; G_HR = 13.0; G_DT = 1.0 / 120.0; G_DEC = 150.0; G_SAND = 520.0
G_STOP = 10.0; G_REST = 0.75; G_CAP = 140.0; G_MAXV = 420.0; G_STEPS = 2400

def g_launch(angle, power):
    p = min(max(power, 10.0), 100.0)
    speed = p / 100.0 * G_MAXV
    a = math.radians(angle)
    return math.cos(a) * speed, math.sin(a) * speed

def g_sim(x, y, vx, vy, walls, sand, hole):
    """Returns (x, y, sunk, steps). Same operations in the same order as MeadowGolfRules.step()."""
    hx0, hy0 = hole
    steps = 0
    while steps < G_STEPS:
        steps += 1
        speed = math.sqrt(vx * vx + vy * vy)
        dec = G_DEC
        for s in sand:
            if s[0] <= x <= s[0] + s[2] and s[1] <= y <= s[1] + s[3]:
                dec = G_SAND; break
        slower = speed - dec * G_DT
        if slower <= G_STOP:
            return x, y, False, steps
        k = slower / speed
        vx *= k; vy *= k
        x += vx * G_DT; y += vy * G_DT
        if x < G_BR:
            x = G_BR
            vn = vx * 1.0 + vy * 0.0
            if vn < 0.0: vx = vx - (1.0 + G_REST) * vn * 1.0; vy = vy - (1.0 + G_REST) * vn * 0.0
        elif x > G_W - G_BR:
            x = G_W - G_BR
            vn = vx * -1.0 + vy * 0.0
            if vn < 0.0: vx = vx - (1.0 + G_REST) * vn * -1.0; vy = vy - (1.0 + G_REST) * vn * 0.0
        if y < G_BR:
            y = G_BR
            vn = vx * 0.0 + vy * 1.0
            if vn < 0.0: vx = vx - (1.0 + G_REST) * vn * 0.0; vy = vy - (1.0 + G_REST) * vn * 1.0
        elif y > G_H - G_BR:
            y = G_H - G_BR
            vn = vx * 0.0 + vy * -1.0
            if vn < 0.0: vx = vx - (1.0 + G_REST) * vn * 0.0; vy = vy - (1.0 + G_REST) * vn * -1.0
        for w in walls:
            wx, wy, ww, wh = w
            cx = min(max(x, wx), wx + ww); cy = min(max(y, wy), wy + wh)
            dx = x - cx; dy = y - cy; d2 = dx * dx + dy * dy
            if d2 >= G_BR * G_BR: continue
            nx = 0.0; ny = 0.0
            if d2 > 0.000001:
                d = math.sqrt(d2); nx = dx / d; ny = dy / d
                x = cx + nx * G_BR; y = cy + ny * G_BR
            else:
                left = x - wx; right = wx + ww - x; top = y - wy; bottom = wy + wh - y
                m = min(min(left, right), min(top, bottom))
                if m == left: nx = -1.0; x = wx - G_BR
                elif m == right: nx = 1.0; x = wx + ww + G_BR
                elif m == top: ny = -1.0; y = wy - G_BR
                else: ny = 1.0; y = wy + wh + G_BR
            vn = vx * nx + vy * ny
            if vn < 0.0:
                vx = vx - (1.0 + G_REST) * vn * nx; vy = vy - (1.0 + G_REST) * vn * ny
        hx = x - hx0; hy = y - hy0
        now = math.sqrt(vx * vx + vy * vy)
        if hx * hx + hy * hy < G_HR * G_HR and now < G_CAP:
            return x, y, True, steps
    return x, y, False, steps

def g_replay(start, hole, walls, sand, shots):
    x, y = start
    for k, (a, p) in enumerate(shots, 1):
        vx, vy = g_launch(a, p)
        x, y, sunk, _ = g_sim(x, y, vx, vy, walls, sand, hole)
        if sunk: return k
    return 0

def g_rect_dist(x, y, r):
    cx = min(max(x, r[0]), r[0] + r[2]); cy = min(max(y, r[1]), r[1] + r[3])
    return math.hypot(x - cx, y - cy)

def g_seg_blocked(a, b, walls):
    for r in walls:
        e = [r[0] - G_BR, r[1] - G_BR, r[2] + 2 * G_BR, r[3] + 2 * G_BR]
        for i in range(41):
            x = a[0] + (b[0] - a[0]) * i / 40.0; y = a[1] + (b[1] - a[1]) * i / 40.0
            if e[0] <= x <= e[0] + e[2] and e[1] <= y <= e[1] + e[3]: return True
    return False

def g_one_shot_exists(start, hole, walls, sand):
    for ai in range(120):
        for pw in range(16, 101, 7):
            vx, vy = g_launch(ai * 3.0, float(pw))
            if g_sim(start[0], start[1], vx, vy, walls, sand, hole)[2]: return True
    return False

def g_level(n):
    rng = random.Random(3404 + n)
    t = (n - 1) / 49.0
    par = 1 if n <= 6 else 2 if n <= 22 else (3 if n % 2 == 0 else 2) if n <= 35 else 3
    nw = 0 if n <= 3 else (1 if n <= 6 else 1 + int(round(lerp(0, 8, t))))
    ns = 0 if n < 25 else 1 if n < 40 else 2
    for attempt in range(4000):
        walls = []
        for _ in range(nw):
            horiz = rng.random() < 0.5
            ln = rng.randint(60, 130); th = rng.randint(16, 22)
            w, h = (ln, th) if horiz else (th, ln)
            walls.append([float(rng.randint(16, int(G_W - 16 - w))), float(rng.randint(120, int(400 - h))), float(w), float(h)])
        sand = []
        for _ in range(ns):
            sand.append([float(rng.randint(20, 240)), float(rng.randint(120, 380)), float(rng.randint(70, 100)), float(rng.randint(45, 70))])
        start = [float(rng.randint(70, 290)), float(rng.randint(440, 485))]
        if any(g_rect_dist(start[0], start[1], r) < G_BR + 10 for r in walls): continue
        x, y = start; shots = []; ok = True
        for k in range(par):
            a = round(rng.uniform(235, 305) if par == 1 else rng.uniform(0, 360), 1) if True else 0
            a = float(int(a * 2) / 2.0); p = float(rng.randint(40, 100))
            vx, vy = g_launch(a, p)
            nx, ny, sunk, _ = g_sim(x, y, vx, vy, walls, sand, (-999.0, -999.0))
            if math.hypot(nx - x, ny - y) < 90 or not (36 <= nx <= G_W - 36 and 36 <= ny <= G_H - 36): ok = False; break
            shots.append([a, p]); x, y = nx, ny
        if not ok: continue
        hole = [round(x, 1), round(y, 1)]
        if any(g_rect_dist(hole[0], hole[1], r) < G_HR + G_BR + 12 for r in walls): continue
        if any(s[0] - 10 <= hole[0] <= s[0] + s[2] + 10 and s[1] - 10 <= hole[1] <= s[1] + s[3] + 10 for s in sand): continue
        if math.hypot(hole[0] - start[0], hole[1] - start[1]) < (200 if par > 1 else 150): continue
        if g_replay(start, hole, walls, sand, shots) != par: continue
        if par > 1 and not g_seg_blocked(start, hole, walls): continue
        bad = False
        for trial in range(8):
            pert = [[a + rng.uniform(-0.2, 0.2), min(100.0, max(10.0, p + rng.uniform(-1.0, 1.0)))] for a, p in shots]
            r = g_replay(start, hole, walls, sand, pert)
            if r < 1 or r > par: bad = True; break
        if bad: continue
        if par > 1 and g_one_shot_exists(start, hole, walls, sand): continue
        p = {"start": start, "hole": hole, "walls": walls, "sand": sand, "par": par, "max_strokes": par + 6, "solution": shots}
        obj = "%s: sink the ball in %d stroke%s" % (tier(n), par, "" if par == 1 else "s")
        return envelope(n, obj, p, None, {"three_moves": par, "two_moves": par + 2})
    raise SystemExit("golf level %d not found" % n)

def make_golf():
    import multiprocessing
    with multiprocessing.Pool(2) as pool:
        levels = pool.map(g_level, range(1, 51), chunksize=1)
    save("golf", levels)

if __name__ == "__main__":
    which = sys.argv[1:] or ["blocks", "orbit", "cove"]
    if "blocks" in which: make_blocks()
    if "orbit" in which: make_orbit()
    if "cove" in which: make_cove()
    if "golf" in which: make_golf()
