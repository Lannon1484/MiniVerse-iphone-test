#!/usr/bin/env python3
"""Phase 55: writes data/levels/{maze,herd,lane,bumper}.json (50 levels each, schema 1).
Run from the project folder:  python3 tools/gen_levels_batch_g.py [maze|herd|lane|bumper ...]   (seeded, repeatable)
The simulations below are line-for-line ports of scripts/games/{treasure_maze,herd_home,lane_defender,bumper_bounce}_rules.gd;
the real check is the Godot tests (LevelData.validate() replays every stored solution/plan inside Godot)."""
import math, os, random, sys
from collections import deque
from multiprocessing import Pool
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_levels_batch_a import tier, lerp, envelope, save

def r5(x): return int(5 * math.floor(x / 5.0))

# ------------------------------------------------------------------ Treasure Maze
N, E, S, W = 1, 2, 4, 8
DIRS = {"U": (0, -1), "D": (0, 1), "L": (-1, 0), "R": (1, 0)}
def bit_for(dx, dy):
    if dy < 0: return N
    if dx > 0: return E
    if dy > 0: return S
    return W

def tm_can_move(cols, rows, walls, x, y, dx, dy):
    nx, ny = x + dx, y + dy
    if nx < 0 or ny < 0 or nx >= cols or ny >= rows: return False
    return (walls[y * cols + x] & bit_for(dx, dy)) == 0

def tm_replay(p, path):
    cols, rows = p["cols"], p["rows"]
    x, y = p["start"]
    left = set(t[1] * cols + t[0] for t in p["treasures"])
    for i, ch in enumerate(path):
        dx, dy = DIRS[ch]
        if not tm_can_move(cols, rows, p["walls"], x, y, dx, dy): return 0
        x += dx; y += dy
        left.discard(y * cols + x)
        if not left and [x, y] == list(p["exit"]): return i + 1
    return 0

def tm_make_walls(cols, rows, rng, loops):
    walls = [15] * (cols * rows)
    seen = {0}; stack = [0]
    while stack:
        c = stack[-1]; x, y = c % cols, c // cols
        opts = []
        for ch, (dx, dy) in DIRS.items():
            nx, ny = x + dx, y + dy
            if 0 <= nx < cols and 0 <= ny < rows and ny * cols + nx not in seen: opts.append((dx, dy, ny * cols + nx))
        if not opts: stack.pop(); continue
        dx, dy, nc = rng.choice(opts)
        walls[c] &= ~bit_for(dx, dy); walls[nc] &= ~bit_for(-dx, -dy)
        seen.add(nc); stack.append(nc)
    for _ in range(loops):
        x, y = rng.randrange(cols), rng.randrange(rows)
        dx, dy = rng.choice(list(DIRS.values()))
        if 0 <= x + dx < cols and 0 <= y + dy < rows:
            walls[y * cols + x] &= ~bit_for(dx, dy); walls[(y + dy) * cols + x + dx] &= ~bit_for(-dx, -dy)
    return walls

def tm_bfs_dist(cols, rows, walls, start):
    dist = {start: 0}; q = deque([start])
    while q:
        c = q.popleft(); x, y = c % cols, c // cols
        for dx, dy in DIRS.values():
            if tm_can_move(cols, rows, walls, x, y, dx, dy):
                nc = (y + dy) * cols + x + dx
                if nc not in dist: dist[nc] = dist[c] + 1; q.append(nc)
    return dist

def tm_solve(cols, rows, walls, start, exit_c, tre):
    tidx = {t[1] * cols + t[0]: i for i, t in enumerate(tre)}
    full = (1 << len(tre)) - 1
    s0 = (start[1] * cols + start[0], 0); ex = exit_c[1] * cols + exit_c[0]
    par = {s0: None}; q = deque([s0])
    while q:
        cur = q.popleft(); c, m = cur; x, y = c % cols, c // cols
        if m == full and c == ex:
            out = []
            while par[cur] is not None:
                cur, ch = par[cur]; out.append(ch)
            return "".join(reversed(out))
        for ch, (dx, dy) in DIRS.items():
            if tm_can_move(cols, rows, walls, x, y, dx, dy):
                nc = (y + dy) * cols + x + dx
                nm = m | (1 << tidx[nc]) if nc in tidx else m
                if (nc, nm) not in par: par[(nc, nm)] = (cur, ch); q.append((nc, nm))
    return None

def maze_level(n):
    t = (n - 1) / 49.0; rng = random.Random(7700 + n)
    size = int(round(lerp(5, 9, t))); cnt = int(round(lerp(1, 5, t)))
    for attempt in range(400):
        walls = tm_make_walls(size, size, rng, int(lerp(0, 0.10, t) * size * size))
        cells = list(range(size * size)); rng.shuffle(cells)
        st = cells[0]; d = tm_bfs_dist(size, size, walls, st)
        far = sorted(d, key=lambda c: -d[c])[:max(2, len(d) // 6)]
        ex = rng.choice(far)
        free = [c for c in cells if c != st and c != ex]
        tre = free[:cnt]
        p = {"cols": size, "rows": size, "walls": walls, "start": [st % size, st // size], "exit": [ex % size, ex // size],
             "treasures": [[c % size, c // size] for c in tre]}
        sol = tm_solve(size, size, walls, p["start"], p["exit"], p["treasures"])
        if sol is None or len(sol) < 4: continue
        if n > 1 and len(sol) < lerp(6, 40, t) * 0.55: continue
        break
    else:
        raise SystemExit("maze level %d not found" % n)
    p["par"] = len(sol); p["solution"] = sol
    assert tm_replay(p, sol) == len(sol)
    two = p["par"] + max(2, int(round(p["par"] * 0.3)))
    obj = "%s: take all %d treasure%s, then reach the exit" % (tier(n), cnt, "" if cnt == 1 else "s")
    return envelope(n, obj, p, None, {"three_moves": p["par"], "two_moves": two})

def make_maze():
    levels = [maze_level(n) for n in range(1, 51)]
    for lv in levels: print("maze", lv["level"], lv["params"]["cols"], "par", lv["params"]["par"], "treasures", len(lv["params"]["treasures"]))
    save("maze", levels)

# ------------------------------------------------------------------ Herd Home
def hh_step(cols, rows, walls, sheep, player, dx, dy):
    nx, ny = player[0] + dx, player[1] + dy
    if nx < 0 or ny < 0 or nx >= cols or ny >= rows: return 0
    cell = ny * cols + nx
    if cell in walls: return 0
    if cell in sheep:
        at = sheep.index(cell); bx, by = nx + dx, ny + dy
        if bx < 0 or by < 0 or bx >= cols or by >= rows: return 0
        beyond = by * cols + bx
        if beyond in walls or beyond in sheep: return 0
        sheep[at] = beyond; player[0] = nx; player[1] = ny
        return 2
    player[0] = nx; player[1] = ny
    return 1

def hh_replay(p, path):
    cols, rows = p["cols"], p["rows"]
    sheep = list(p["sheep"]); pens = list(p["pens"]); walls = list(p["walls"]); player = list(p["start"])
    for i, ch in enumerate(path):
        dx, dy = DIRS[ch]
        if hh_step(cols, rows, walls, sheep, player, dx, dy) == 0: return 0
        if all(s in pens for s in sheep): return i + 1
    return 0

def hh_bfs(cols, rows, walls, sheep, pens, start, limit=250000):
    wset = set(walls); goal = tuple(sorted(pens))
    s0 = (start[0], start[1], tuple(sorted(sheep)))
    par = {s0: None}; q = deque([s0])
    while q:
        cur = q.popleft(); px, py, sh = cur
        if sh == goal:
            out = []
            while par[cur] is not None:
                cur, ch = par[cur]; out.append(ch)
            return "".join(reversed(out))
        if len(par) > limit: return None
        for ch, (dx, dy) in DIRS.items():
            nx, ny = px + dx, py + dy
            if nx < 0 or ny < 0 or nx >= cols or ny >= rows: continue
            cell = ny * cols + nx
            if cell in wset: continue
            nsh = sh
            if cell in sh:
                bx, by = nx + dx, ny + dy
                if bx < 0 or by < 0 or bx >= cols or by >= rows: continue
                beyond = by * cols + bx
                if beyond in wset or beyond in sh: continue
                nsh = tuple(sorted(beyond if s == cell else s for s in sh))
            nxt = (nx, ny, nsh)
            if nxt not in par: par[nxt] = (cur, ch); q.append(nxt)
    return None

def herd_level(n):
    t = (n - 1) / 49.0; rng = random.Random(5500 + n)
    size = int(round(lerp(5, 7, t))); count = int(round(lerp(1, 4, t))); target = lerp(6, 40, t)
    best = None
    for attempt in range(500):
        nw = int(lerp(0, 8, t) * rng.uniform(0.6, 1.2))
        cells = list(range(size * size)); rng.shuffle(cells)
        walls = sorted(cells[:nw]); pens = sorted(cells[nw:nw + count]); pc = cells[nw + count]
        sheep = list(pens); px, py = pc % size, pc // size
        for _ in range(int(target * rng.uniform(1.5, 3.5)) + 20):
            dx, dy = rng.choice(list(DIRS.values()))
            nx, ny = px + dx, py + dy
            if nx < 0 or ny < 0 or nx >= size or ny >= size: continue
            cell = ny * size + nx
            if cell in walls or cell in sheep: continue
            bx, by = px - dx, py - dy
            behind = by * size + bx
            if 0 <= bx < size and 0 <= by < size and behind in sheep and rng.random() < 0.75:
                sheep[sheep.index(behind)] = py * size + px
            px, py = nx, ny
        if all(s in pens for s in sheep): continue
        if len(set(sheep)) != count: continue
        sol = hh_bfs(size, size, walls, sheep, pens, [px, py])
        if sol is None or len(sol) < 2: continue
        score = abs(len(sol) - target)
        if best is None or score < best[0]:
            best = (score, walls, sorted(sheep), pens, [px, py], sol)
        if 0.8 * target <= len(sol) <= 1.3 * target + 1: break
    if best is None: raise SystemExit("herd level %d not found" % n)
    _, walls, sheep, pens, start, sol = best
    p = {"cols": size, "rows": size, "walls": walls, "sheep": sheep, "pens": pens, "start": start, "par": len(sol), "solution": sol}
    assert hh_replay(p, sol) == len(sol)
    two = p["par"] + max(3, int(round(p["par"] * 0.4)))
    obj = "%s: push all %d sheep into the pens" % (tier(n), count)
    return envelope(n, obj, p, None, {"three_moves": p["par"], "two_moves": two})

def make_herd():
    with Pool(2) as pool: levels = pool.map(herd_level, range(1, 51))
    for lv in levels: print("herd", lv["level"], lv["params"]["cols"], "sheep", len(lv["params"]["sheep"]), "par", lv["params"]["par"])
    save("herd", levels)

# ------------------------------------------------------------------ Lane Defender (port of lane_defender_rules.gd)
LD_W = 360.0; LD_TOP = 70.0; LD_LH = 62.0; LD_SLOTS = [60.0, 112.0, 164.0]; LD_BASE = 14.0; LD_SPAWN = 376.0
LD_DT = 1.0 / 120.0; LD_FIRE = 0.9; LD_FIRST = 0.3; LD_EMAX = 150.0; LD_CONTACT = 12.0

def ld_new(p):
    return {"enemies": [{"t": float(e["t"]), "lane": e["lane"], "speed": float(e["speed"]), "hp": e["hp"], "v": e["v"], "alive": True, "x": LD_SPAWN} for e in p["enemies"]],
            "turrets": [], "lanes": p["lanes"], "energy": float(p["energy"]), "rate": float(p["rate"]), "cost": float(p["cost"]),
            "lives": p["lives"], "clock": 0.0, "score": 0, "done": ""}

def ld_has(s, lane, slot):
    return any(t["lane"] == lane and t["slot"] == slot for t in s["turrets"])

def ld_place(s, lane, slot):
    if s["done"] != "" or lane < 0 or lane >= s["lanes"] or slot < 0 or slot >= len(LD_SLOTS): return False
    if s["energy"] < s["cost"] or ld_has(s, lane, slot): return False
    s["energy"] = s["energy"] - s["cost"]
    s["turrets"].append({"lane": lane, "slot": slot, "cd": LD_FIRST})
    return True

def ld_step(s):
    if s["done"] != "": return
    s["clock"] = s["clock"] + LD_DT
    s["energy"] = min(LD_EMAX, s["energy"] + s["rate"] * LD_DT)
    clock = s["clock"]; any_alive = False
    for e in s["enemies"]:
        if not e["alive"]: continue
        any_alive = True
        if clock < e["t"]: continue
        e["x"] = LD_SPAWN - e["speed"] * (clock - e["t"])
        if e["x"] <= LD_BASE:
            e["alive"] = False; s["lives"] -= 1
            if s["lives"] <= 0: s["done"] = "lost"; return
            continue
        for i in range(len(s["turrets"]) - 1, -1, -1):
            t = s["turrets"][i]
            if t["lane"] == e["lane"] and abs(e["x"] - LD_SLOTS[t["slot"]]) <= LD_CONTACT: del s["turrets"][i]
    for t in s["turrets"]:
        t["cd"] = t["cd"] - LD_DT
        if t["cd"] > 0.0: continue
        tx = LD_SLOTS[t["slot"]]; target = None
        for e in s["enemies"]:
            if e["alive"] and clock >= e["t"] and e["lane"] == t["lane"] and e["x"] > tx and e["x"] <= LD_W:
                if target is None or e["x"] < target["x"]: target = e
        if target is not None:
            target["hp"] -= 1; t["cd"] = LD_FIRE
            if target["hp"] <= 0: target["alive"] = False; s["score"] += target["v"]
    if not any_alive: s["done"] = "cleared"

def ld_bot_choice(s):
    if s["energy"] < s["cost"]: return None
    clock = s["clock"]; best_lane = -1; best_x = 99999.0
    for lane in range(s["lanes"]):
        free = -1
        for slot in range(len(LD_SLOTS)):
            if not ld_has(s, lane, slot): free = slot; break
        if free < 0: continue
        near = 99999.0
        for e in s["enemies"]:
            if e["alive"] and clock >= e["t"] and e["lane"] == lane and e["x"] <= LD_W and e["x"] < near: near = e["x"]
        if near < best_x: best_x = near; best_lane = lane
    if best_lane < 0 or best_x > 90000.0: return None
    for slot in range(len(LD_SLOTS)):
        if not ld_has(s, best_lane, slot): return [best_lane, slot]
    return None

def ld_bot(p):
    s = ld_new(p)
    while s["done"] == "":
        c = ld_bot_choice(s)
        if c is not None: ld_place(s, c[0], c[1])
        ld_step(s)
    return s

def lane_level(n):
    t = (n - 1) / 49.0; rng = random.Random(8800 + n)
    lanes = int(round(lerp(3, 5, t))); lives = int(round(lerp(5, 3, t)))
    count = int(round(lerp(10, 50, t))); gap = lerp(2.4, 0.9, t); base = lerp(20, 40, t)
    for attempt in range(80):
        times = []; clock = 2.0
        for i in range(count):
            times.append(round(clock, 2)); clock += gap * rng.uniform(0.5, 1.5)
        enemies = []
        for tm in times:
            hp = 1
            roll = rng.random()
            if n >= 30 and roll < 0.10: hp = 4
            elif n >= 18 and roll < 0.25: hp = 3
            elif n >= 6 and roll < 0.45: hp = 2
            spd = base * rng.uniform(0.8, 1.2) * (0.85 if hp > 1 else 1.0)
            enemies.append({"t": tm, "lane": rng.randrange(lanes), "speed": float(round(spd, 1)), "hp": hp, "v": 10 * hp})
        p = {"lanes": lanes, "enemies": enemies, "energy": 100.0, "rate": float(round(lerp(24, 18, t), 1)), "cost": 50.0, "lives": lives}
        res = ld_bot(p); total = sum(e["v"] for e in enemies)
        if res["done"] == "cleared" and res["score"] >= 0.7 * total: break
        gap *= 1.1; base *= 0.95
    else:
        raise SystemExit("lane level %d not found" % n)
    score = res["score"]
    goal = max(10, r5(lerp(0.40, 0.70, t) * score)); two = goal; three = max(two + 5, r5(lerp(0.75, 0.92, t) * score))
    assert goal <= int(total * 0.85) and three <= total, (n, goal, three, total)
    obj = "%s: destroy %d points' worth of raiders before %d reach your base" % (tier(n), goal, lives)
    lv = envelope(n, obj, p, goal, {"two_score": two, "three_score": three})
    lv["bot"] = (score, total, res["lives"], res["done"])
    return lv

def make_lane():
    with Pool(2) as pool: levels = pool.map(lane_level, range(1, 51))
    prev = 0
    for lv in levels:
        b = lv.pop("bot"); print("lane", lv["level"], "raiders", len(lv["params"]["enemies"]), "bot", b[0], "of", b[1], "goal", lv["goal_score"], "three", lv["stars"]["three_score"], "lives", b[2])
        assert len(lv["params"]["enemies"]) >= prev; prev = len(lv["params"]["enemies"])
    save("lane", levels)

# ------------------------------------------------------------------ Bumper Bounce (port of bumper_bounce_rules.gd)
BU_W = 360.0; BU_H = 520.0; BU_R = 7.0; BU_G = 420.0; BU_DT = 1.0 / 120.0; BU_LX = 180.0; BU_LY = 500.0
BU_VMAX = 820.0; BU_REST = 0.9; BU_BREST = 1.0; BU_KICK = 60.0; BU_MAXSTEPS = 3000

def bu_new(vx, vy):
    l = math.sqrt(vx * vx + vy * vy)
    if l > BU_VMAX: vx = vx / l * BU_VMAX; vy = vy / l * BU_VMAX
    return {"x": BU_LX, "y": BU_LY, "vx": vx, "vy": vy, "alive": True, "steps": 0}

def bu_step(b, bumpers):
    if not b["alive"]: return 0
    vx = b["vx"]; vy = b["vy"] + BU_G * BU_DT
    x = b["x"] + vx * BU_DT; y = b["y"] + vy * BU_DT
    b["steps"] += 1
    if x < BU_R: x = BU_R; vx = abs(vx) * BU_REST
    elif x > BU_W - BU_R: x = BU_W - BU_R; vx = -abs(vx) * BU_REST
    if y < BU_R: y = BU_R; vy = abs(vy) * BU_REST
    pts = 0
    for bm in bumpers:
        dx = x - bm[0]; dy = y - bm[1]; reach = bm[2] + BU_R
        d2 = dx * dx + dy * dy
        if d2 >= reach * reach or d2 < 0.000001: continue
        d = math.sqrt(d2); nx = dx / d; ny = dy / d
        x = bm[0] + nx * reach; y = bm[1] + ny * reach
        vn = vx * nx + vy * ny
        if vn < 0.0:
            vx = vx - (1.0 + BU_BREST) * vn * nx + nx * BU_KICK
            vy = vy - (1.0 + BU_BREST) * vn * ny + ny * BU_KICK
            pts += int(bm[3])
    b["x"] = x; b["y"] = y; b["vx"] = vx; b["vy"] = vy
    if y > BU_H + BU_R or b["steps"] >= BU_MAXSTEPS: b["alive"] = False
    return pts

def bu_fly(vx, vy, bumpers):
    b = bu_new(vx, vy); total = 0
    while b["alive"]: total += bu_step(b, bumpers)
    return total

def bu_plan_total(bumpers, plan):
    return sum(bu_fly(l[0], l[1], bumpers) for l in plan)

def bumper_level(n):
    t = (n - 1) / 49.0; rng = random.Random(9900 + n)
    count = int(round(lerp(5, 12, t))); balls = int(round(lerp(5, 3, t)))
    for attempt in range(200):
        bumpers = []
        tries = 0
        while len(bumpers) < count and tries < 400:
            tries += 1
            r = float(round(rng.uniform(lerp(26, 18, t), lerp(34, 24, t))))
            x = float(round(rng.uniform(r + 12, BU_W - r - 12))); y = float(round(rng.uniform(100, 400)))
            if all(math.hypot(x - o[0], y - o[1]) >= r + o[2] + 2 * BU_R + 10 for o in bumpers):
                bumpers.append([x, y, r, int(rng.choice([10, 10, 15, 20, 25]))])
        if len(bumpers) < count: continue
        scores = []
        for ang in [45 + 1.5 * i for i in range(61)]:
            for pw in (45, 60, 75, 90, 100):
                sp = pw / 100.0 * BU_VMAX; a = math.radians(ang)
                vx = math.trunc(math.cos(a) * sp * 100) / 100.0; vy = math.trunc(-math.sin(a) * sp * 100) / 100.0
                scores.append((bu_fly(vx, vy, bumpers), vx, vy))
        scores.sort(key=lambda s: -s[0])
        mean = sum(s[0] for s in scores) / len(scores)
        if scores[0][0] >= 40 and mean >= 5: break
    else:
        raise SystemExit("bumper level %d not found" % n)
    plan = []; used = set()
    for sc, vx, vy in scores:
        key = (round(vx / 20), round(vy / 20))
        if key in used: continue
        used.add(key); plan.append([vx, vy])
        if len(plan) == balls: break
    total = bu_plan_total(bumpers, plan)
    goal = max(10, r5(balls * mean * lerp(0.9, 1.4, t))); three = max(goal + 10, r5(balls * mean * lerp(1.5, 2.2, t)))
    goal = min(goal, r5(total * 0.8)); three = min(three, total)
    two = goal
    if three <= two: three = two + 5
    assert three <= total and goal <= int(total * 0.85), (n, goal, three, total)
    obj = "%s: score %d points with %d balls" % (tier(n), goal, balls)
    p = {"bumpers": bumpers, "balls": balls, "plan": plan, "best": total}
    lv = envelope(n, obj, p, goal, {"two_score": two, "three_score": three})
    lv["bot"] = (round(mean, 1), scores[0][0], total)
    return lv

def make_bumper():
    with Pool(2) as pool: levels = pool.map(bumper_level, range(1, 51))
    for lv in levels:
        b = lv.pop("bot"); print("bumper", lv["level"], "bumpers", len(lv["params"]["bumpers"]), "balls", lv["params"]["balls"], "mean", b[0], "top", b[1], "plan", b[2], "goal", lv["goal_score"], "three", lv["stars"]["three_score"])
    save("bumper", levels)

if __name__ == "__main__":
    which = sys.argv[1:] or ["maze", "herd", "lane", "bumper"]
    if "maze" in which: make_maze()
    if "herd" in which: make_herd()
    if "lane" in which: make_lane()
    if "bumper" in which: make_bumper()
