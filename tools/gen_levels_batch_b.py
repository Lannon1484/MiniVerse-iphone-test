#!/usr/bin/env python3
"""Phase 50: writes data/levels/{slicer,echo,flood,glide}.json (50 levels each, schema 1).
Run from the project folder:  python3 tools/gen_levels_batch_b.py
Seeded, so a re-run gives byte-identical files. The numeric rules mirror scripts/games/*_rules.gd;
the real check is LevelData.validate() in the Godot tests."""
import os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_levels_batch_a import tier, lerp, envelope, save

def r5(x): return int(round(x / 5.0)) * 5

# ------------------------------------------------------------------ Crystal Slicer
def waves(round_s, gap): return max(1, int((round_s - 1.0) // gap))

def make_slicer():
    levels, prev_goal = [], 0
    for n in range(1, 51):
        t = (n - 1) / 49.0
        per = 1 if n <= 5 else 2 if n <= 15 else 3 if n <= 30 else 4
        bomb = 0.0 if n < 8 else round(lerp(0.08, 0.30, (n - 8) / 42.0), 3)
        p = {"round_seconds": round(lerp(30, 22, t), 1), "spawn_gap": round(lerp(1.6, 0.7, t), 2),
             "launch_speed": int(round(lerp(700, 860, t))), "gravity": int(round(lerp(800, 1000, t))),
             "crystal_size": int(round(lerp(104, 66, t))), "per_wave": per, "bomb_chance": bomb,
             "gold_chance": round(lerp(0.04, 0.12, t), 3), "bomb_penalty": 20 if bomb > 0 else 0}
        apex = p["launch_speed"] ** 2 / (2.0 * p["gravity"]); flight = 2.0 * p["launch_speed"] / p["gravity"]
        assert 260 <= apex <= 480 and flight >= 1.3, (n, apex, flight)
        bound = waves(p["round_seconds"], p["spawn_gap"]) * per * 10
        frac = lerp(0.28, 0.46, t)
        goal = max(prev_goal, r5(bound * frac))
        three = r5(bound * min(frac + 0.20, 0.75))
        while three > int(bound * 0.75): three -= 5
        assert goal <= int(bound * 0.5) and three > goal, (n, goal, three, bound)
        prev_goal = goal
        extra = []
        if bomb > 0: extra.append("avoid the bombs")
        obj = "%s: %g seconds, %d crystal%s per wave, score %d+%s" % (tier(n), p["round_seconds"], per, "" if per == 1 else "s", goal, (", " + ", ".join(extra)) if extra else "")
        levels.append(envelope(n, obj, p, goal, {"two_score": goal, "three_score": three}))
    save("slicer", levels)

# ------------------------------------------------------------------ Echo Tiles
def make_echo():
    rng = random.Random(5005)
    levels = []
    for n in range(1, 51):
        t = (n - 1) / 49.0
        tiles = 4 if n <= 12 else 6 if n <= 28 else 9
        cols, rows = {4: (2, 2), 6: (3, 2), 9: (3, 3)}[tiles]
        rounds = min(16, 3 + int(round(13 * t)))
        lives = 4 if n <= 10 else 3 if n <= 30 else 2
        reverse = 1 if n >= 31 else 0
        seq = []
        for _ in range(rounds):
            while True:
                v = rng.randrange(tiles)
                if len(seq) >= 2 and seq[-1] == v and seq[-2] == v: continue
                break
            seq.append(v)
        while len(set(seq)) < 2: seq[-1] = (seq[-1] + 1) % tiles
        p = {"tiles": tiles, "cols": cols, "rows": rows, "rounds": rounds, "sequence": seq,
             "show_time": round(lerp(0.9, 0.3, t), 2), "gap": round(lerp(0.5, 0.15, t), 2), "lives": lives, "reverse": reverse}
        obj = "%s: %d tiles, repeat a %d-step pattern%s with %d lives" % (tier(n), tiles, rounds, " in reverse" if reverse else "", lives)
        levels.append(envelope(n, obj, p, None, {"three_moves": 0, "two_moves": max(1, lives - 1)}))
    save("echo", levels)

# ------------------------------------------------------------------ Paint Flood
DIRS = ((1, 0), (-1, 0), (0, 1), (0, -1))

def region(grid, cols, rows):
    old = grid[0]; seen = {0}; stack = [0]
    while stack:
        cur = stack.pop(); x, y = cur % cols, cur // cols
        for dx, dy in DIRS:
            nx, ny = x + dx, y + dy
            if 0 <= nx < cols and 0 <= ny < rows:
                i = ny * cols + nx
                if i not in seen and grid[i] == old: seen.add(i); stack.append(i)
    return seen

def flood_apply(grid, cols, rows, c):
    g = list(grid)
    for i in region(grid, cols, rows): g[i] = c
    return tuple(g)

def frontier_colors(grid, cols, rows):
    reg = region(grid, cols, rows); out = set()
    for cur in reg:
        x, y = cur % cols, cur // cols
        for dx, dy in DIRS:
            nx, ny = x + dx, y + dy
            if 0 <= nx < cols and 0 <= ny < rows:
                i = ny * cols + nx
                if i not in reg: out.add(grid[i])
    return sorted(out), len(reg)

def beam_solve(grid, cols, rows, width):
    start = tuple(grid); beam = [(start, [])]; seen = {start}
    for _ in range(80):
        nxt = []
        for g, path in beam:
            cols_f, _ = frontier_colors(g, cols, rows)
            for c in cols_f:
                ng = flood_apply(g, cols, rows, c)
                if len(set(ng)) == 1: return path + [c]
                if ng in seen: continue
                seen.add(ng); nxt.append((ng, path + [c]))
        if not nxt: return None
        def key(item):
            g, _ = item
            return (-len(region(g, cols, rows)), len(set(g)))
        nxt.sort(key=key); beam = nxt[:width]
    return None

def make_flood():
    rng = random.Random(7007)
    plan = lambda n: (5, 3) if n <= 5 else (6, 4) if n <= 10 else (7, 4) if n <= 20 else (8, 5) if n <= 30 else (9, 5) if n <= 40 else (9, 6) if n <= 49 else (10, 6)
    levels = []
    for n in range(1, 51):
        side, colors = plan(n)
        width = 40 if side <= 7 else 24
        best = None
        for _ in range(6):
            grid = [rng.randrange(colors) for _ in range(side * side)]
            if len(set(grid)) < colors or len(set(grid)) == 1: continue
            sol = beam_solve(grid, side, side, width)
            if sol and (best is None or len(sol) < len(best[1])): best = (grid, sol)
        grid, sol = best
        par = len(sol); limit = par + max(2, par // 4)
        three = par + max(1, par // 8); two = limit
        p = {"cols": side, "rows": side, "colors": colors, "grid": grid, "limit": limit, "par": par, "solution": sol}
        obj = "%s: flood the %dx%d board (%d colours) in %d moves or fewer" % (tier(n), side, side, colors, limit)
        levels.append(envelope(n, obj, p, None, {"three_moves": three, "two_moves": two}))
    save("flood", levels)

# ------------------------------------------------------------------ Ice Glide
DX = (0, 1, 0, -1); DY = (-1, 0, 1, 0)

def slide(cols, rows, rocks, frm, d, goal):
    x, y = frm % cols, frm // cols; cur = frm; reached = False
    while True:
        nx, ny = x + DX[d], y + DY[d]
        if nx < 0 or ny < 0 or nx >= cols or ny >= rows or (ny * cols + nx) in rocks: break
        x, y = nx, ny; cur = y * cols + x
        if cur == goal: reached = True; break
    return cur, reached, cur != frm

def bfs(cols, rows, rocks, start, goal):
    dist = {start: 0}; par = {start: None}; queue = [start]; qi = 0
    while qi < len(queue):
        cur = queue[qi]; qi += 1
        for d in range(4):
            end, reached, moved = slide(cols, rows, rocks, cur, d, goal)
            if not moved: continue
            if reached:
                path = [d]; c = cur
                while par[c] is not None: pc, pd = par[c]; path.append(pd); c = pc
                return len(path), path[::-1]
            if end not in dist:
                dist[end] = dist[cur] + 1; par[end] = (cur, d); queue.append(end)
    return -1, None

def make_glide():
    rng = random.Random(9009)
    levels = []
    ranges = {5: (2, 5), 6: (4, 8), 7: (6, 11), 8: (8, 14), 9: (10, 16), 10: (12, 18)}
    for n in range(1, 51):
        side = 5 if n <= 5 else 6 if n <= 10 else 7 if n <= 20 else 8 if n <= 30 else 9 if n <= 49 else 10
        lo, hi = ranges[side]
        tiers = {5: (1, 5), 6: (6, 10), 7: (11, 20), 8: (21, 30), 9: (31, 49), 10: (50, 50)}[side]
        prog = 0.0 if tiers[1] == tiers[0] else (n - tiers[0]) / (tiers[1] - tiers[0])
        target = int(round(lerp(lo, hi, prog)))
        density = lerp(0.18, 0.28, (n - 1) / 49.0)
        found = None
        for attempt in range(60000):
            cells = side * side
            rocks = set(rng.sample(range(cells), int(cells * density)))
            free = [i for i in range(cells) if i not in rocks]
            start, goal = rng.sample(free, 2)
            par, sol = bfs(side, side, rocks, start, goal)
            if par == target or (attempt > 20000 and abs(par - target) <= 1 and par >= lo):
                found = (rocks, start, goal, par, sol); break
        assert found, (n, target)
        rocks, start, goal, par, sol = found
        p = {"cols": side, "rows": side, "rocks": sorted(rocks), "start": start, "goal": goal, "par": par, "solution": sol}
        obj = "%s: slide to the fish on a %dx%d board, par %d slides" % (tier(n), side, side, par)
        levels.append(envelope(n, obj, p, None, {"three_moves": par + par // 4, "two_moves": par + par // 2 + 1}))
    save("glide", levels)

if __name__ == "__main__":
    make_slicer(); make_echo(); make_flood(); make_glide()
