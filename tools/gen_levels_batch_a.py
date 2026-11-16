#!/usr/bin/env python3
"""Phase 49: writes data/levels/{pulse,clock,lights,pipes}.json (50 levels each, schema 1).
Run from the project folder:  python3 tools/gen_levels_batch_a.py
Everything is seeded, so running it again gives byte-identical files.
The numeric rules here mirror scripts/games/*_rules.gd; the real check is LevelData.validate() in the Godot tests."""
import json, math, os, random, sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.join(ROOT, "data", "levels")
TIERS = [(1, 5, "Tutorial"), (6, 10, "Easy"), (11, 20, "Normal"), (21, 30, "Challenging"), (31, 40, "Hard"), (41, 49, "Expert"), (50, 50, "Master")]
COINS = [l["rewards"]["first_clear_coins"] for l in json.load(open(os.path.join(OUT, "fast.json")))["levels"]]

def tier(n):
    for a, b, name in TIERS:
        if a <= n <= b: return name

def lerp(a, b, t): return a + (b - a) * t

def envelope(n, objective, params, goal=None, stars=None):
    lv = {"level": n, "tier": tier(n), "objective": objective, "params": params}
    if goal is not None: lv["goal_score"] = goal
    lv["stars"] = stars
    lv["rewards"] = {"first_clear_coins": COINS[n - 1]}
    lv["unlock"] = {"requires_level": n - 1}
    return lv

def save(game, levels):
    assert len(levels) == 50
    with open(os.path.join(OUT, game + ".json"), "w") as f:
        json.dump({"schema": 1, "game": game, "level_count": 50, "levels": levels}, f, indent=1)
        f.write("\n")
    print("wrote", game + ".json")

# ------------------------------------------------------------------ Pulse Pop
def pp_max_score(round_s, gap, shrink, good, active):
    life = shrink * (1 + good)
    eff = max(gap, life / max(1, active))
    pops = max(1, math.floor(max(0.0, round_s - 0.3 - shrink) / eff) + 1)
    return sum(30 + min(i, 10) * 2 for i in range(pops))

def make_pulse():
    levels, prev_goal = [], 0
    for n in range(1, 51):
        t = (n - 1) / 49.0
        active = 1 if n <= 5 else 2 if n <= 14 else 3 if n <= 28 else 4
        decoy = 0.0 if n < 11 else round(lerp(0.05, 0.30, (n - 11) / 39.0), 2)
        p = {"round_seconds": round(lerp(30, 20, t), 1), "shrink_time": round(lerp(1.9, 0.95, t), 2), "max_active": active,
             "spawn_gap": round(lerp(1.5, 0.55, t), 2), "bubble_size": int(round(lerp(112, 72, t))),
             "good_window": round(lerp(0.30, 0.14, t), 3), "perfect_window": round(lerp(0.14, 0.055, t), 3),
             "decoy_chance": decoy, "decoy_penalty": 20 if decoy > 0 else 0,
             "drift_speed": 0 if n < 21 else int(round(lerp(10, 55, (n - 21) / 29.0)))}
        bound = pp_max_score(p["round_seconds"], p["spawn_gap"], p["shrink_time"], p["good_window"], p["max_active"])
        frac = lerp(0.20, 0.48, t)
        goal = max(prev_goal, int(round(bound * frac / 5.0)) * 5)
        three = int(round(bound * min(frac + 0.20, 0.78) / 5.0)) * 5
        assert goal <= bound * 0.55 and three <= bound * 0.8 and three > goal, (n, goal, three, bound)
        assert p["perfect_window"] * p["shrink_time"] >= 0.05 and p["good_window"] * p["shrink_time"] >= 0.12, n
        prev_goal = goal
        extras = []
        if decoy > 0: extras.append("avoid the grey X bubbles")
        if p["drift_speed"] > 0: extras.append("bubbles drift")
        obj = "%s: %g seconds, up to %d bubble%s at once, score %d+%s" % (tier(n), p["round_seconds"], active, "" if active == 1 else "s", goal, (", " + ", ".join(extras)) if extras else "")
        levels.append(envelope(n, obj, p, goal, {"two_score": goal, "three_score": three}))
    save("pulse", levels)

# ------------------------------------------------------------------ Stop the Clock
def sc_max_score(stops): return sum(100 + min(i, 5) * 10 for i in range(stops))

def make_clock():
    levels, prev_goal = [], 0
    for n in range(1, 51):
        t = (n - 1) / 49.0
        stops = 5 + int(7 * t)
        gain = 0 if n <= 10 else int(round(lerp(2, 10, (n - 11) / 39.0)))
        p = {"stops": stops, "speed": int(round(lerp(100, 200, t))), "speed_gain": gain, "arc_width": int(round(lerp(70, 34, t))),
             "perfect_half": int(round(lerp(14, 9, t))), "arcs": 1 if n <= 25 else 2, "strikes": 4 if n <= 10 else 3 if n <= 30 else 2,
             "reverse_chance": 0.0 if n < 16 else round(lerp(0.05, 0.35, (n - 16) / 34.0), 2),
             "arc_drift": 0 if n < 31 else int(round(lerp(5, 30, (n - 31) / 19.0)))}
        top = p["speed"] + gain * (stops - 1)
        assert top <= 320 and 2 * p["perfect_half"] / top >= 0.05 and p["arc_width"] / top >= 0.1 and p["perfect_half"] <= p["arc_width"] * 0.35, (n, top)
        bound = sc_max_score(stops)
        frac = lerp(0.30, 0.70, t)
        goal = max(prev_goal, int(round(bound * frac / 10.0)) * 10)
        three = int(round(bound * min(frac + 0.20, 0.92) / 10.0)) * 10
        assert goal <= bound * 0.8 and three <= bound * 0.95 and three > goal, (n, goal, three, bound)
        prev_goal = goal
        extras = []
        if p["arcs"] == 2: extras.append("two arcs")
        if p["reverse_chance"] > 0: extras.append("the hand can reverse")
        if p["arc_drift"] > 0: extras.append("arcs drift")
        obj = "%s: %d stops, %d strike%s allowed, score %d+%s" % (tier(n), stops, p["strikes"], "" if p["strikes"] == 1 else "s", goal, (", " + ", ".join(extras)) if extras else "")
        levels.append(envelope(n, obj, p, goal, {"two_score": goal, "three_score": three}))
    save("clock", levels)

# ------------------------------------------------------------------ Lantern Lights
def affected(size, mode, idx):
    x, y = idx % size, idx // size
    if mode == "x": offs = [(0, 0), (1, 1), (-1, 1), (1, -1), (-1, -1)]
    elif mode == "square": offs = [(dx, dy) for dy in (-1, 0, 1) for dx in (-1, 0, 1)]
    else: offs = [(0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)]
    out = []
    for dx, dy in offs:
        nx, ny = x + dx, y + dy
        if mode == "ring": nx, ny = nx % size, ny % size
        elif nx < 0 or ny < 0 or nx >= size or ny >= size: continue
        t = ny * size + nx
        if t not in out: out.append(t)
    return out

def press_all(start, size, mode, presses):
    b = list(start)
    for i in presses:
        for a in affected(size, mode, i): b[a] ^= 1
    return b

def min_solution(size, mode, start):
    """Fewest presses (each lantern at most once) that put every light out, by Gaussian elimination over GF(2)."""
    n = size * size
    rows = []
    for i in range(n):
        r = 0
        for j in range(n):
            if i in affected(size, mode, j): r |= 1 << j
        rows.append([r, start[i]])
    pivots, rank = [], 0
    for col in range(n):
        piv = next((r for r in range(rank, n) if (rows[r][0] >> col) & 1), None)
        if piv is None: continue
        rows[rank], rows[piv] = rows[piv], rows[rank]
        for r in range(n):
            if r != rank and (rows[r][0] >> col) & 1:
                rows[r][0] ^= rows[rank][0]; rows[r][1] ^= rows[rank][1]
        pivots.append(col); rank += 1
    if any(rows[r][0] == 0 and rows[r][1] for r in range(rank, n)): return None
    free = [c for c in range(n) if c not in pivots]
    def build(free_values):
        x = [0] * n
        for c, v in zip(free, free_values): x[c] = v
        for r, col in enumerate(pivots):
            v = rows[r][1]
            for c, fv in zip(free, free_values):
                if (rows[r][0] >> c) & 1: v ^= fv
            x[col] = v
        return x
    assert len(free) <= 14
    best = None
    for mask in range(1 << len(free)):
        x = build([(mask >> k) & 1 for k in range(len(free))])
        w = sum(x)
        if best is None or w < best[0]: best = (w, x)
    return [i for i, v in enumerate(best[1]) if v]

LIGHT_PLAN = [(1, 5, 3, "plus", 1, 3), (6, 10, 4, "plus", 3, 5), (11, 15, 4, "x", 3, 6), (16, 20, 4, "ring", 4, 7), (21, 25, 5, "plus", 4, 8),
              (26, 30, 5, "square", 4, 7), (31, 35, 5, "ring", 4, 7), (36, 40, 5, "x", 5, 9), (41, 45, 6, "plus", 7, 11), (46, 50, 6, "ring", 8, 12)]

def make_lights():
    levels = []
    for n in range(1, 51):
        a, b, size, mode, lo, hi = next(p for p in LIGHT_PLAN if p[0] <= n <= p[1])
        want = int(round(lerp(lo, hi, (n - a) / max(1, b - a))))
        rng = random.Random(4900 + n)
        found = None
        for attempt in range(4000):
            k = rng.randint(max(1, want - 1), want + 3)
            presses = rng.sample(range(size * size), min(k, size * size))
            start = press_all([0] * (size * size), size, mode, presses)
            if sum(start) == 0: continue
            sol = min_solution(size, mode, start)
            if sol is None: continue
            if want <= len(sol) <= want + (1 if attempt < 2000 else 3):
                found = (start, sol); break
        assert found, (n, want)
        start, sol = found
        assert sum(press_all(start, size, mode, sol)) == 0
        par = len(sol)
        p = {"size": size, "mode": mode, "start": start, "solution": sol, "par": par}
        names = {"plus": "plus pattern", "x": "diagonal pattern", "square": "square pattern", "ring": "wrap-around"}
        obj = "%s: put out every lantern on the %dx%d board (%s), par %d" % (tier(n), size, size, names[mode], par)
        levels.append(envelope(n, obj, p, None, {"three_moves": par + max(1, par // 2), "two_moves": par * 2 + 4, "three_needs_no_undo": 1}))
    save("lights", levels)

# ------------------------------------------------------------------ Pipe Flow
BITS = [(1, 0, -1), (2, 1, 0), (4, 0, 1), (8, -1, 0)]
def opp(bit): return {1: 4, 2: 8, 4: 1, 8: 2}[bit]
def rot(m, k=1):
    for _ in range(k % 4): m = ((m << 1) | (m >> 3)) & 15
    return m
def lit_count(tiles, cols, rows, src):
    wet = {src}; q = [src]
    while q:
        c = q.pop(0); cx, cy = c % cols, c // cols
        for bit, dx, dy in BITS:
            if not tiles[c] & bit: continue
            nx, ny = cx + dx, cy + dy
            if not (0 <= nx < cols and 0 <= ny < rows): continue
            nb = ny * cols + nx
            if nb not in wet and tiles[nb] & opp(bit): wet.add(nb); q.append(nb)
    return len(wet)

def spanning_tree(cols, rows, src, dfs_p, rng):
    masks = [0] * (cols * rows); seen = {src}; frontier = []
    def push(c):
        cx, cy = c % cols, c // cols
        for bit, dx, dy in BITS:
            nx, ny = cx + dx, cy + dy
            if 0 <= nx < cols and 0 <= ny < rows and (ny * cols + nx) not in seen: frontier.append((c, ny * cols + nx, bit))
    push(src)
    while frontier:
        i = len(frontier) - 1 if rng.random() < dfs_p else rng.randrange(len(frontier))
        a, b, bit = frontier.pop(i)
        if b in seen: continue
        seen.add(b); masks[a] |= bit; masks[b] |= opp(bit); push(b)
    return masks

PIPE_SIZES = [(1, 5, 3, 3), (6, 10, 3, 4), (11, 15, 4, 4), (16, 20, 4, 5), (21, 30, 5, 5), (31, 40, 5, 6), (41, 45, 6, 6), (46, 50, 6, 7)]

def make_pipes():
    levels = []
    for n in range(1, 51):
        cols, rows = next((c, r) for a, b, c, r in PIPE_SIZES if a <= n <= b)
        cells = cols * rows
        dfs_p = lerp(0.85, 0.25, (n - 1) / 49.0)
        scramble_p = lerp(0.5, 0.95, (n - 1) / 49.0)
        locked_n = 0 if n < 21 else 1 if n < 31 else 2 if n < 41 else 3 if n < 46 else 4
        rng = random.Random(4950 + n)
        found = None
        for attempt in range(2000):
            src = rng.randrange(cells)
            solved = spanning_tree(cols, rows, src, dfs_p, rng)
            candidates = [i for i in range(cells) if solved[i] != 15 and i != src]
            locked = sorted(rng.sample(candidates, locked_n)) if len(candidates) >= locked_n else []
            scr = [0 if (i in locked or rng.random() > scramble_p) else rng.randrange(1, 4) for i in range(cells)]
            tiles = [rot(solved[i], scr[i]) for i in range(cells)]
            clicks = []
            for i in range(cells):
                k = next(k for k in range(4) if rot(tiles[i], k) == solved[i]); clicks.append(k)
            par = sum(clicks)
            if lit_count(tiles, cols, rows, src) == cells: continue
            if par < max(2, cells // 3): continue
            assert lit_count([rot(tiles[i], clicks[i]) for i in range(cells)], cols, rows, src) == cells
            found = (src, tiles, clicks, locked, par); break
        assert found, n
        src, tiles, clicks, locked, par = found
        p = {"cols": cols, "rows": rows, "tiles": tiles, "source": src, "solution": clicks, "par": par, "locked": locked}
        obj = "%s: connect the %dx%d pipes so water reaches every tile%s, par %d turns" % (tier(n), cols, rows, (" (%d pinned)" % len(locked)) if locked else "", par)
        levels.append(envelope(n, obj, p, None, {"three_moves": par + max(2, par // 3), "two_moves": par * 2 + 4, "three_needs_no_undo": 1}))
    save("pipes", levels)

if __name__ == "__main__":
    for fn in (make_pulse, make_clock, make_lights, make_pipes): fn()
