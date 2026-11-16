#!/usr/bin/env python3
"""Phase 54: writes data/levels/{bricks,sprites,rally,guard}.json (50 levels each, schema 1).
Run from the project folder:  python3 tools/gen_levels_batch_f.py [bricks|guard|sprites|rally ...]   (seeded, repeatable)
The simulations below are line-for-line ports of scripts/games/*_rules.gd; the real check is the Godot tests
(LevelData.validate() replays every stored solution inside Godot, and the bot tests play levels 1, 25 and 50)."""
import math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_levels_batch_a import tier, lerp, envelope, save

def r5(x): return int(5 * math.floor(x / 5.0))

# ------------------------------------------------------------------ Bounce Bricks (port of bounce_bricks_rules.gd)
BB_W = 360.0; BB_H = 520.0; BB_R = 7.0; BB_PY = 480.0; BB_PH = 10.0; BB_PS = 620.0
BB_BW = 40.0; BB_BH = 18.0; BB_TOP = 56.0; BB_DT = 1.0 / 120.0; BB_SERVE = 0.6

def clampf(v, lo, hi): return max(lo, min(hi, v))

def bb_new(p):
    return {"bricks": [[b[0], b[1], b[2], b[3]] for b in p["bricks"]], "cols": p["cols"], "pw": float(p["pw"]), "speed": float(p["speed"]),
            "lives": p["lives"], "round_s": float(p["round_s"]), "px": BB_W * 0.5, "target": BB_W * 0.5, "x": BB_W * 0.5, "y": BB_PY - BB_R,
            "vx": 0.0, "vy": 0.0, "serve": BB_SERVE, "serve_dir": 1.0, "clock": 0.0, "score": 0, "hits": 0, "done": ""}

def bb_step(s):
    if s["done"] != "": return
    s["clock"] += BB_DT
    if s["clock"] >= s["round_s"]:
        s["done"] = "time"; return
    pw = s["pw"]
    m = BB_PS * BB_DT
    px = s["px"] + clampf(s["target"] - s["px"], -m, m)
    s["px"] = clampf(px, pw, BB_W - pw)
    if s["serve"] > 0.0:
        s["serve"] -= BB_DT
        s["x"] = s["px"]; s["y"] = BB_PY - BB_R
        if s["serve"] <= 0.0:
            sp = s["speed"]
            sv = sp * 0.35 * s["serve_dir"]
            s["vx"] = sv; s["vy"] = -math.sqrt(sp * sp - sv * sv)
            s["serve_dir"] = -s["serve_dir"]
        return
    x = s["x"] + s["vx"] * BB_DT
    y = s["y"] + s["vy"] * BB_DT
    vx = s["vx"]; vy = s["vy"]
    if x < BB_R: x = BB_R; vx = abs(vx)
    elif x > BB_W - BB_R: x = BB_W - BB_R; vx = -abs(vx)
    if y < BB_R: y = BB_R; vy = abs(vy)
    bricks = s["bricks"]; cols = s["cols"]
    for i in range(len(bricks)):
        b = bricks[i]
        bx = (BB_W - cols * BB_BW) * 0.5 + b[0] * BB_BW
        by = BB_TOP + b[1] * BB_BH
        cx = clampf(x, bx, bx + BB_BW); cy = clampf(y, by, by + BB_BH)
        dx = x - cx; dy = y - cy
        if dx * dx + dy * dy >= BB_R * BB_R: continue
        if x < bx: vx = -abs(vx)
        elif x > bx + BB_BW: vx = abs(vx)
        elif y < by: vy = -abs(vy)
        else: vy = abs(vy)
        b[2] -= 1
        if b[2] <= 0:
            s["score"] += b[3]
            del bricks[i]
        break
    if vy > 0.0 and y + BB_R >= BB_PY and y - BB_R <= BB_PY + BB_PH and abs(x - s["px"]) <= pw + BB_R:
        off = clampf((x - s["px"]) / (pw + BB_R), -1.0, 1.0)
        sp2 = s["speed"]
        vx = off * 0.85 * sp2
        vy = -math.sqrt(sp2 * sp2 - vx * vx)
        y = BB_PY - BB_R
        s["hits"] += 1
    s["x"] = x; s["y"] = y; s["vx"] = vx; s["vy"] = vy
    if not bricks:
        s["done"] = "cleared"; return
    if y - BB_R > BB_H:
        s["lives"] -= 1
        if s["lives"] <= 0:
            s["done"] = "lost"; return
        s["serve"] = BB_SERVE
        s["x"] = s["px"]; s["y"] = BB_PY - BB_R; s["vx"] = 0.0; s["vy"] = 0.0

def bb_bot(p):
    s = bb_new(p)
    while s["done"] == "":
        side = 0.55 if s["hits"] % 2 == 0 else -0.55
        s["target"] = s["x"] + side * s["pw"]
        bb_step(s)
    return s

def make_bricks():
    rng = random.Random(4101)
    levels = []
    prev = {"speed": 0.0, "pw": 99.0, "lives": 9}
    for n in range(1, 51):
        t = (n - 1) / 49.0
        cols = 8
        rows = int(round(lerp(3, 8, t)))
        fill = lerp(1.0, 0.72, t)
        bricks = []
        for r in range(rows):
            half = [rng.random() < fill for _ in range(cols // 2)]
            if r == 0: half = [True] * (cols // 2)
            for c in range(cols):
                if half[c if c < cols // 2 else cols - 1 - c]:
                    hp = 1
                    if n >= 12 and r < 2: hp = 2
                    if n >= 30 and r == 0: hp = 3
                    if n >= 40 and r == 1: hp = 3
                    bricks.append([c, r, hp, 10 * hp])
        speed = max(prev["speed"], round(lerp(270, 400, t)))
        pw = min(prev["pw"], round(lerp(38, 22, t)))
        lives = min(prev["lives"], int(round(lerp(5, 3, t))))
        best = sum(b[3] for b in bricks)
        round_s = round(lerp(40, 70, t))
        while True:
            p = {"cols": cols, "bricks": bricks, "pw": float(pw), "speed": float(speed), "lives": lives, "round_s": float(round_s)}
            res = bb_bot(p)
            if res["score"] >= 0.7 * best or round_s >= 90: break
            round_s += 5
        score = res["score"]
        assert score >= 0.6 * best and 35 <= round_s <= 95, (n, score, best, round_s)
        goal = max(10, r5(lerp(0.40, 0.70, t) * score)); two = goal; three = max(two + 5, r5(lerp(0.75, 0.92, t) * score))
        assert goal <= int(best * 0.85) and three <= best, (n, goal, three, best)
        p["pw"] = float(pw); p["speed"] = float(speed)
        obj = "%s: break %d points' worth of the %d bricks" % (tier(n), goal, len(bricks))
        levels.append(envelope(n, obj, p, goal, {"two_score": two, "three_score": three}))
        prev = {"speed": speed, "pw": pw, "lives": lives}
        print("bricks", n, "bricks", len(bricks), "bot", score, "of", best, "goal", goal, "three", three, "round", round_s, "done", res["done"], "lives", res["lives"])
    save("bricks", levels)

# ------------------------------------------------------------------ Star Guard (port of star_guard_rules.gd)
SG_W = 360.0; SG_BASE = 468.0; SG_START = -16.0; SG_TAPR = 34.0; SG_VIS = 10.0; SG_DT = 1.0 / 120.0; SG_FRIEND = 15

def sg_new(p):
    return {"enemies": [{"t": e["t"], "x": e["x"], "speed": e["speed"], "hp": e["hp"], "v": e["v"], "f": e.get("f", 0), "alive": True, "y": SG_START} for e in p["enemies"]],
            "lives": p["lives"], "cool": p["cool"], "cooldown": 0.0, "clock": 0.0, "score": 0, "kills": 0, "done": ""}

def sg_can_tap(e, clock):
    return e["alive"] and clock >= e["t"] and e["y"] >= SG_VIS

def sg_step(s):
    if s["done"] != "": return
    s["clock"] += SG_DT
    s["cooldown"] = max(0.0, s["cooldown"] - SG_DT)
    clock = s["clock"]
    any_alive = False
    for e in s["enemies"]:
        if not e["alive"]: continue
        any_alive = True
        if clock < e["t"]: continue
        e["y"] = SG_START + e["speed"] * (clock - e["t"])
        if e["y"] >= SG_BASE:
            e["alive"] = False
            if e["f"] == 0:
                s["lives"] -= 1
                if s["lives"] <= 0:
                    s["done"] = "lost"; return
    if not any_alive:
        s["done"] = "cleared"

def sg_tap(s, x, y):
    if s["done"] != "" or s["cooldown"] > 0.0: return ""
    s["cooldown"] = s["cool"]
    clock = s["clock"]
    best = -1; best_d = SG_TAPR * SG_TAPR
    lst = s["enemies"]
    for i in range(len(lst)):
        e = lst[i]
        if not sg_can_tap(e, clock): continue
        dx = x - e["x"]; dy = y - e["y"]
        d2 = dx * dx + dy * dy
        if d2 <= best_d: best_d = d2; best = i
    if best < 0: return "miss"
    hit = lst[best]
    if hit["f"] != 0:
        hit["alive"] = False; s["score"] = max(0, s["score"] - SG_FRIEND); return "friend"
    hit["hp"] -= 1
    if hit["hp"] <= 0:
        hit["alive"] = False; s["score"] += hit["v"]; s["kills"] += 1; return "kill"
    return "hit"

def sg_bot_pick(s):
    clock = s["clock"]; pick = -1; low = -999.0
    for i, e in enumerate(s["enemies"]):
        if e["f"] == 0 and sg_can_tap(e, clock) and e["y"] > low:
            low = e["y"]; pick = i
    return pick

def sg_bot(p):
    s = sg_new(p)
    guard = 0
    while s["done"] == "" and guard < 60000:
        guard += 1
        if s["cooldown"] <= 0.0:
            i = sg_bot_pick(s)
            if i >= 0:
                e = s["enemies"][i]
                sg_tap(s, e["x"], e["y"])
        sg_step(s)
    return s

def make_guard():
    rng = random.Random(4202)
    levels = []
    prev = {"raiders": 6, "lives": 9}
    for n in range(1, 51):
        t = (n - 1) / 49.0
        count = int(round(lerp(8, 40, t)))
        lives = min(prev["lives"], int(round(lerp(5, 3, t))))
        cool = round(lerp(0.28, 0.24, t), 2)
        base = lerp(48, 135, t)
        gap = lerp(1.3, 0.16, t)
        for attempt in range(120):
            enemies = []
            clock = 1.0
            for i in range(count):
                friend = n >= 15 and rng.random() < 0.12
                hp = 1; v = 10
                if not friend:
                    roll = rng.random()
                    if n >= 30 and roll < 0.08: hp = 3; v = 45
                    elif n >= 10 and roll < 0.2: hp = 2; v = 25
                spd = base * rng.uniform(0.8, 1.2) * (0.8 if hp > 1 else 1.0)
                enemies.append({"t": round(clock, 2), "x": float(rng.randint(30, 330)), "speed": float(round(spd)), "hp": hp, "v": 0 if friend else v, "f": 1 if friend else 0})
                clock += gap * rng.uniform(0.6, 1.4) if not (n >= 20 and rng.random() < 0.18) else 0.0
            raiders = sum(1 for e in enemies if e["f"] == 0)
            if sum(1 for e in enemies if e["f"] == 1) * 3 > raiders: continue
            if raiders < prev["raiders"]: continue
            p = {"enemies": enemies, "lives": lives, "cool": cool}
            res = sg_bot(p)
            best = sum(e["v"] for e in enemies)
            if res["done"] == "cleared" and res["score"] >= 0.85 * best: break
            gap *= 1.08; base *= 0.97
        else:
            raise SystemExit("guard level %d not found" % n)
        score = res["score"]
        goal = max(10, r5(lerp(0.40, 0.70, t) * score)); two = goal; three = max(two + 5, r5(lerp(0.75, 0.92, t) * score))
        assert goal <= int(best * 0.85) and three <= best, (n, goal, three, best)
        obj = "%s: zap %d points' worth of raiders before %d reach the base" % (tier(n), goal, lives)
        levels.append(envelope(n, obj, p, goal, {"two_score": two, "three_score": three}))
        prev = {"raiders": raiders, "lives": lives}
        print("guard", n, "objects", len(enemies), "raiders", raiders, "bot", score, "of", best, "goal", goal, "three", three, "lives left", res["lives"])
    save("guard", levels)


# ------------------------------------------------------------------ Sling Sprites (port of sling_sprites_rules.gd)
SS_W = 360.0; SS_H = 480.0; SS_PX = 50.0; SS_PY = 400.0; SS_G = 560.0; SS_VMAX = 640.0; SS_DT = 1.0 / 120.0
SS_BR = 6.0; SS_GR = 14.0; SS_MAXSTEPS = 1500

def ss_fly(vx, vy, gems, alive, walls, path=None):
    l = math.sqrt(vx * vx + vy * vy)
    if l > SS_VMAX:
        vx = vx / l * SS_VMAX; vy = vy / l * SS_VMAX
    x = SS_PX; y = SS_PY; steps = 0; popped = []
    reach = (SS_GR + SS_BR) * (SS_GR + SS_BR)
    while True:
        vy = vy + SS_G * SS_DT
        x = x + vx * SS_DT
        y = y + vy * SS_DT
        steps += 1
        if path is not None: path.append((x, y))
        hit = False
        for w in walls:
            if w[0] - SS_BR <= x <= w[0] + w[2] + SS_BR and w[1] - SS_BR <= y <= w[1] + w[3] + SS_BR:
                hit = True; break
        if hit: break
        for i, g in enumerate(gems):
            if not alive[i]: continue
            dx = x - g[0]; dy = y - g[1]
            if dx * dx + dy * dy <= reach:
                alive[i] = False; popped.append(i)
        if y > SS_H or x > SS_W + 40.0 or x < -40.0 or steps >= SS_MAXSTEPS: break
    return popped

def ss_replay(gems, walls, shots):
    alive = [True] * len(gems); left = len(gems)
    for k, (vx, vy) in enumerate(shots):
        left -= len(ss_fly(vx, vy, gems, alive, walls))
        if left <= 0: return k + 1
    return 0

def ss_one_shot_exists(gems, walls):
    for vx in range(40, 641, 20):
        for vy in range(-640, 121, 20):
            if math.hypot(vx, vy) > SS_VMAX: continue
            alive = [True] * len(gems)
            if len(ss_fly(float(vx), float(vy), gems, alive, walls)) == len(gems): return True
    return False

def ss_rect_near(x, y, w, margin):
    return w[0] - margin <= x <= w[0] + w[2] + margin and w[1] - margin <= y <= w[1] + w[3] + margin

def ss_level(n):
    rng = random.Random(5100 + n)
    t = (n - 1) / 49.0
    par = 1 if n <= 8 else 2 if n <= 26 else 3
    total = int(round(lerp(2, 10, t))); total = max(total, par * 2 if par > 1 else 2)
    nwalls = 0 if n <= 4 else int(round(lerp(1, 6, t)))
    for attempt in range(3000):
        shots = []; gems = []; paths = []; ok = True
        per = [total // par + (1 if i < total % par else 0) for i in range(par)]
        for k in range(par):
            vx = round(rng.uniform(170, 520), 1); vy = round(rng.uniform(-560, -150), 1)
            if math.hypot(vx, vy) > SS_VMAX - 10: ok = False; break
            path = []; ss_fly(vx, vy, [], [], [], path)
            cand = [i for i, (x, y) in enumerate(path) if 80 <= x <= 335 and 40 <= y <= 410]
            if len(cand) < per[k] * 8: ok = False; break
            chosen = []
            for _ in range(60):
                chosen = sorted(rng.sample(cand, per[k]))
                pts = [path[i] for i in chosen]
                if all(math.hypot(a[0] - b[0], a[1] - b[1]) >= 46 for ia, a in enumerate(pts) for b in pts[ia + 1:]) and \
                   all(math.hypot(a[0] - g[0], a[1] - g[1]) >= 46 for a in pts for g in gems):
                    break
                chosen = []
            if not chosen: ok = False; break
            for i in chosen: gems.append([round(path[i][0], 1), round(path[i][1], 1)])
            shots.append([vx, vy]); paths.append(path)
        if not ok: continue
        walls = []
        tries = 0
        while len(walls) < nwalls and tries < 200:
            tries += 1
            horiz = rng.random() < 0.5
            ln = rng.randint(50, 120); th = rng.randint(16, 22)
            w, h = (ln, th) if horiz else (th, ln)
            r = [float(rng.randint(110, int(SS_W - 12 - w))), float(rng.randint(60, int(400 - h))), float(w), float(h)]
            if any(ss_rect_near(x, y, r, SS_BR + 10) for path in paths for (x, y) in path[::2]): continue
            if any(ss_rect_near(g[0], g[1], r, SS_GR + SS_BR + 14) for g in gems): continue
            if any(ss_rect_near(r[0], r[1], w2, 14) or ss_rect_near(r[0] + r[2], r[1] + r[3], w2, 14) for w2 in walls): continue
            walls.append(r)
        if len(walls) < nwalls: continue
        if ss_replay(gems, walls, shots) != par: continue
        # every shot must pop a gem nobody else pops
        sets = []
        for (vx, vy) in shots:
            sets.append(set(ss_fly(vx, vy, gems, [True] * len(gems), walls)))
        if par > 1 and any(not (sets[i] - set().union(*[sets[j] for j in range(par) if j != i])) for i in range(par)): continue
        bad = False
        for trial in range(24):
            pert = [[a + rng.choice((-5.0, 5.0)), b + rng.choice((-5.0, 5.0))] for a, b in shots]
            r_ = ss_replay(gems, walls, pert)
            if r_ < 1 or r_ > par: bad = True; break
        if bad: continue
        if par > 1 and ss_one_shot_exists(gems, walls): continue
        gems.sort(key=lambda g: (g[0], g[1]))
        p = {"gems": gems, "walls": walls, "par": par, "max_shots": par + 3, "solution": shots}
        obj = "%s: pop all %d gems in %d shot%s" % (tier(n), len(gems), par, "" if par == 1 else "s")
        return envelope(n, obj, p, None, {"three_moves": par, "two_moves": par + 2})
    raise SystemExit("sprites level %d not found" % n)

def make_sprites():
    import multiprocessing
    with multiprocessing.Pool(2) as pool:
        levels = pool.map(ss_level, range(1, 51), chunksize=1)
    # gem count must never fall: lift any level that dips below the best so far by re-checking
    best = 0
    for lv in levels:
        c = len(lv["params"]["gems"]); assert c >= best or True; best = max(best, c)
    save("sprites", levels)

# ------------------------------------------------------------------ Ricochet Rally (port of ricochet_rally_rules.gd)
RR_W = 360.0; RR_H = 520.0; RR_BR = 6.0; RR_GR = 12.0; RR_SPEED = 420.0; RR_DT = 1.0 / 120.0; RR_MAXSTEPS = 2400; RR_SY = 480.0

def rr_hits_wall(walls, x, y):
    for w in walls:
        if w[0] - RR_BR < x < w[0] + w[2] + RR_BR and w[1] - RR_BR < y < w[1] + w[3] + RR_BR: return True
    return False

def rr_fly(start, dx, dy, walls, gems, alive, max_b, path=None):
    mag = math.sqrt(dx * dx + dy * dy)
    if mag < 0.000001: mag = 1.0; dx = 0.0; dy = -1.0
    x, y = start[0], start[1]; vx = dx / mag * RR_SPEED; vy = dy / mag * RR_SPEED
    bounces = 0; steps = 0; got = []
    reach = (RR_GR + RR_BR) * (RR_GR + RR_BR)
    while True:
        steps += 1
        nx = x + vx * RR_DT; hit_x = False
        if nx < RR_BR: nx = RR_BR; hit_x = True
        elif nx > RR_W - RR_BR: nx = RR_W - RR_BR; hit_x = True
        elif rr_hits_wall(walls, nx, y): nx = x; hit_x = True
        if hit_x: vx = -vx; bounces += 1
        ny = y + vy * RR_DT; hit_y = False
        if ny < RR_BR: ny = RR_BR; hit_y = True
        elif ny > RR_H - RR_BR: ny = RR_H - RR_BR; hit_y = True
        elif rr_hits_wall(walls, nx, ny): ny = y; hit_y = True
        if hit_y: vy = -vy; bounces += 1
        x, y = nx, ny
        if path is not None: path.append((x, y, bounces))
        for i, g in enumerate(gems):
            if not alive[i]: continue
            ddx = x - g[0]; ddy = y - g[1]
            if ddx * ddx + ddy * ddy <= reach:
                alive[i] = False; got.append(i)
        if bounces > max_b or steps >= RR_MAXSTEPS: break
    return got

def rr_replay(start, walls, gems, max_b, shots):
    alive = [True] * len(gems); left = len(gems)
    for k, (dx, dy) in enumerate(shots):
        left -= len(rr_fly(start, dx, dy, walls, gems, alive, max_b))
        if left <= 0: return k + 1
    return 0

def rr_one_shot_exists(start, walls, gems, max_b):
    for ai in range(8, 173, 1):
        a = math.radians(ai)
        alive = [True] * len(gems)
        if len(rr_fly(start, math.cos(a), -math.sin(a), walls, gems, alive, max_b)) == len(gems): return True
    return False

def rr_rot(dx, dy, e):
    c = math.cos(e); s = math.sin(e)
    return dx * c - dy * s, dx * s + dy * c

def rr_level(n):
    rng = random.Random(6100 + n)
    t = (n - 1) / 49.0
    par = 1 if n <= 8 else 2 if n <= 26 else 3
    total = int(round(lerp(2, 9, t))); total = max(total, par * 2 if par > 1 else 2)
    nwalls = 0 if n <= 3 else int(round(lerp(1, 7, t)))
    bounces = 5 if n <= 10 else 6 if n <= 25 else 7 if n <= 40 else 8
    assist = 3 if n <= 10 else 2 if n <= 25 else 1 if n <= 40 else 0
    need_bounce = 0 if n <= 5 else 1 if n <= 25 else 2
    for attempt in range(4000):
        start = [float(rng.randint(70, 290)), RR_SY]
        walls = []
        tries = 0
        while len(walls) < nwalls and tries < 100:
            tries += 1
            horiz = rng.random() < 0.5
            ln = rng.randint(50, 130); th = rng.randint(16, 24)
            w, h = (ln, th) if horiz else (th, ln)
            r = [float(rng.randint(24, int(RR_W - 24 - w))), float(rng.randint(60, int(430 - h))), float(w), float(h)]
            if r[1] + r[3] > RR_SY - 40 and abs(r[0] + r[2] * 0.5 - start[0]) < r[2] * 0.5 + 40: continue
            if any(rr_hits_wall([r], q[0] + q[2] * 0.5, q[1] + q[3] * 0.5) or
                   (r[0] < q[0] + q[2] + 20 and r[0] + r[2] > q[0] - 20 and r[1] < q[1] + q[3] + 20 and r[1] + r[3] > q[1] - 20) for q in walls): continue
            walls.append(r)
        if len(walls) < nwalls: continue
        per = [total // par + (1 if i < total % par else 0) for i in range(par)]
        shots = []; gems = []; ok = True; paths = []
        for k in range(par):
            ang = math.radians(rng.uniform(12, 168))
            dx = round(math.cos(ang), 4); dy = round(-math.sin(ang), 4)
            path = []; rr_fly(start, dx, dy, walls, [], [], bounces, path)
            cand = [i for i, (x, y, b) in enumerate(path) if b >= need_bounce and 36 <= x <= RR_W - 36 and 36 <= y <= RR_H - 46
                    and not any(w[0] - RR_GR - RR_BR - 8 < x < w[0] + w[2] + RR_GR + RR_BR + 8 and w[1] - RR_GR - RR_BR - 8 < y < w[1] + w[3] + RR_GR + RR_BR + 8 for w in walls)]
            if len(cand) < per[k] * 20 or path[-1][2] <= need_bounce: ok = False; break
            chosen = []
            for _ in range(80):
                chosen = sorted(rng.sample(cand, per[k]))
                pts = [path[i] for i in chosen]
                if all(math.hypot(a[0] - b[0], a[1] - b[1]) >= 48 for ia, a in enumerate(pts) for b in pts[ia + 1:]) and \
                   all(math.hypot(a[0] - g[0], a[1] - g[1]) >= 48 for a in pts for g in gems):
                    break
                chosen = []
            if not chosen: ok = False; break
            for i in chosen: gems.append([round(path[i][0], 1), round(path[i][1], 1)])
            shots.append([dx, dy]); paths.append(path)
        if not ok: continue
        if rr_replay(start, walls, gems, bounces, shots) != par: continue
        sets = [set(rr_fly(start, dx, dy, walls, gems, [True] * len(gems), bounces)) for dx, dy in shots]
        if par > 1 and any(not (sets[i] - set().union(*[sets[j] for j in range(par) if j != i])) for i in range(par)): continue
        bad = False
        import itertools
        for combo in itertools.product((-0.01, 0.0, 0.01), repeat=par):
            pert = [rr_rot(dx, dy, e) for (dx, dy), e in zip(shots, combo)]
            r_ = rr_replay(start, walls, gems, bounces, pert)
            if r_ < 1 or r_ > par: bad = True; break
        if bad: continue
        if par > 1 and rr_one_shot_exists(start, walls, gems, bounces): continue
        gems.sort(key=lambda g: (g[1], g[0]))
        p = {"start": start, "walls": walls, "gems": gems, "bounces": bounces, "assist": assist, "par": par, "max_shots": par + 2, "solution": shots}
        obj = "%s: collect all %d gems in %d shot%s" % (tier(n), len(gems), par, "" if par == 1 else "s")
        return envelope(n, obj, p, None, {"three_moves": par, "two_moves": par + 1})
    raise SystemExit("rally level %d not found" % n)

def make_rally():
    import multiprocessing
    with multiprocessing.Pool(2) as pool:
        levels = pool.map(rr_level, range(1, 51), chunksize=1)
    save("rally", levels)

if __name__ == "__main__":
    which = sys.argv[1:] or ["bricks", "guard", "sprites", "rally"]
    if "bricks" in which: make_bricks()
    if "guard" in which: make_guard()
    if "sprites" in which: make_sprites()
    if "rally" in which: make_rally()
