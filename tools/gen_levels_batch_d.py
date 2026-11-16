#!/usr/bin/env python3
"""Phase 52: writes data/levels/{swap,mirror,runes,trail}.json (50 levels each, schema 1).
Run from the project folder:  python3 tools/gen_levels_batch_d.py   (seeded, repeatable; takes about half a minute)
The rules mirror scripts/games/*_rules.gd; the real check is LevelData.validate() in the Godot tests."""
import itertools, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_levels_batch_a import tier, lerp, envelope, save

def stars(par, extra=None):
    d = {"three_moves": par, "two_moves": par + max(2, par // 2)}
    if extra: d.update(extra)
    return d

# ------------------------------------------------------------------ Crystal Swap
def swap_adj(cols, rows):
    out = []
    for i in range(cols * rows):
        x, y = i % cols, i // cols
        if x + 1 < cols: out.append((i, i + 1))
        if y + 1 < rows: out.append((i, i + cols))
    return out

def swap_bfs(cols, rows, counts, cap=700000):
    target = tuple(c for c, k in enumerate(counts) for _ in range(k))
    adj = swap_adj(cols, rows)
    dist = {target: 0}; layers = [[target]]
    while len(dist) < cap and layers[-1]:
        nxt = []
        for s in layers[-1]:
            for a, b in adj:
                if s[a] != s[b]:
                    l = list(s); l[a], l[b] = l[b], l[a]; u = tuple(l)
                    if u not in dist: dist[u] = len(layers); nxt.append(u)
        layers.append(nxt)
    return target, dist, layers, adj

def swap_solution(state, target, dist, adj):
    sol, cur = [], state
    while dist[cur] > 0:
        for a, b in adj:
            if cur[a] != cur[b]:
                l = list(cur); l[a], l[b] = l[b], l[a]; u = tuple(l)
                if dist.get(u, 99) == dist[cur] - 1:
                    sol.append([a, b]); cur = u; break
    assert cur == target
    return sol

def make_swap():
    rng = random.Random(2101)
    cfgs = [((3, 3, [3, 3, 3]), 1, 10, 2, 8), ((4, 3, [4, 4, 4]), 11, 25, 4, 11), ((4, 4, [6, 5, 5]), 26, 40, 7, 12), ((4, 4, [4, 4, 4, 4]), 41, 50, 6, 9)]
    levels = []
    for (cols, rows, counts), lo, hi, p0, p1 in cfgs:
        target, dist, layers, adj = swap_bfs(cols, rows, counts)
        for n in range(lo, hi + 1):
            par = int(round(lerp(p0, p1, (n - lo) / max(1, hi - lo))))
            assert par < len(layers) and layers[par], (cols, rows, par)
            state = rng.choice(layers[par])
            sol = swap_solution(state, target, dist, adj)
            p = {"cols": cols, "rows": rows, "colors": len(counts), "grid": list(state), "par": par, "solution": sol}
            obj = "%s: sort the %dx%d crystals by colour in %d swaps" % (tier(n), cols, rows, par)
            levels.append(envelope(n, obj, p, None, stars(par)))
    save("swap", levels)

# ------------------------------------------------------------------ Mirror Maze
DX = (0, 1, 0, -1); DY = (-1, 0, 1, 0)
REFLECT = ({0: 1, 1: 0, 2: 3, 3: 2}, {0: 3, 3: 0, 1: 2, 2: 1})   # orient 0 = "/", 1 = "\\"

def mm_trace(cols, rows, mirrors, source, d):
    cell, visited = source, []
    for _ in range(cols * rows * 4 + 8):
        if cell in mirrors: d = REFLECT[mirrors[cell]][d]
        visited.append(cell)
        x, y = cell % cols + DX[d], cell // cols + DY[d]
        if x < 0 or y < 0 or x >= cols or y >= rows: break
        cell = y * cols + x
    return visited

def mm_min_flips(cols, rows, cells, start, source, d, targets):
    m = len(cells)
    for size in range(m + 1):
        for sub in itertools.combinations(range(m), size):
            cfg = dict(zip(cells, start))
            for i in sub: cfg[cells[i]] ^= 1
            if set(targets) <= set(mm_trace(cols, rows, cfg, source, d)):
                return size, [cells[i] for i in sub]
    return -1, None

def make_mirror():
    rng = random.Random(2202)
    levels = []
    for n in range(1, 51):
        t = (n - 1) / 49.0
        side = 5 if n <= 10 else 6 if n <= 25 else 7 if n <= 40 else 8
        m = int(round(lerp(3, 12, t))); tcount = 1 if n <= 14 else 2 if n <= 38 else 3
        want = int(round(lerp(2, 7, t)))
        for attempt in range(20000):
            cells_all = list(range(side * side))
            srow = rng.randrange(side); source = srow * side; d = 1
            cand = [c for c in cells_all if c != source]
            cells = sorted(rng.sample(cand, m))
            solved = {c: rng.randrange(2) for c in cells}
            vis = mm_trace(side, side, solved, source, d)
            pool = [c for c in dict.fromkeys(vis) if c != source and c not in solved]
            if len(pool) < tcount + 2: continue
            targets = sorted(rng.sample(pool, tcount))
            flips = rng.randint(max(1, want - 1), min(m, want + 1))
            fl = set(rng.sample(range(m), flips))
            start = [solved[c] ^ (1 if i in fl else 0) for i, c in enumerate(cells)]
            par, sol = mm_min_flips(side, side, cells, start, source, d, targets)
            if par >= 1 and abs(par - want) <= (0 if attempt < 4000 else 1):
                break
        else:
            raise SystemExit("mirror level %d not found" % n)
        p = {"cols": side, "rows": side, "source": source, "dir": d, "mirror_cells": cells, "mirror_start": start, "targets": targets, "par": par, "solution": sol}
        obj = "%s: turn %d mirrors so the beam lights %d gem%s (%dx%d)" % (tier(n), m, tcount, "" if tcount == 1 else "s", side, side)
        levels.append(envelope(n, obj, p, None, stars(par)))
    save("mirror", levels)

# ------------------------------------------------------------------ Rune Squares
def count_solutions(grid, n, limit=2):
    g = list(grid)
    rows = [0] * n; cols = [0] * n
    for i, v in enumerate(g):
        if v: rows[i // n] |= 1 << v; cols[i % n] |= 1 << v
    found = [0]
    def rec():
        best, opts = -1, None
        for i in range(n * n):
            if g[i] == 0:
                used = rows[i // n] | cols[i % n]
                o = [v for v in range(1, n + 1) if not used >> v & 1]
                if best < 0 or len(o) < len(opts):
                    best, opts = i, o
                    if not o: return
        if best < 0:
            found[0] += 1; return
        for v in opts:
            g[best] = v; rows[best // n] |= 1 << v; cols[best % n] |= 1 << v
            rec()
            g[best] = 0; rows[best // n] &= ~(1 << v); cols[best % n] &= ~(1 << v)
            if found[0] >= limit: return
    rec()
    return found[0]

def latin(n, rng):
    base = [[(r + c) % n + 1 for c in range(n)] for r in range(n)]
    rp = list(range(n)); cp = list(range(n)); sp = list(range(1, n + 1))
    rng.shuffle(rp); rng.shuffle(cp); rng.shuffle(sp)
    return [sp[base[rp[r]][cp[c]] - 1] for r in range(n) for c in range(n)]

def make_runes():
    rng = random.Random(2303)
    levels = []
    plan = lambda n: (4, 10, 1, 5, 9) if n <= 10 else (5, 30, 11, 9, 15) if n <= 30 else (6, 50, 31, 14, 22)
    for n in range(1, 51):
        size, hi, lo, e0, e1 = plan(n)
        empties = int(round(lerp(e0, e1, (n - lo) / max(1, hi - lo))))
        for attempt in range(500):
            sol = latin(size, rng); grid = list(sol)
            order = list(range(size * size)); rng.shuffle(order)
            removed = 0
            for i in order:
                if removed >= empties: break
                keep = grid[i]; grid[i] = 0
                if count_solutions(grid, size) == 1: removed += 1
                else: grid[i] = keep
            if removed == empties: break
        else:
            raise SystemExit("runes level %d" % n)
        p = {"size": size, "grid": grid, "solution": sol, "par": empties}
        obj = "%s: fill the %dx%d square so every rune appears once per row and column (%d blanks)" % (tier(n), size, size, empties)
        levels.append(envelope(n, obj, p, None, stars(empties, {"three_needs_no_undo": 1})))
    save("runes", levels)

# ------------------------------------------------------------------ Number Trail
def hamilton(cols, rows, rng):
    path = []
    for y in range(rows):
        xs = range(cols) if y % 2 == 0 else range(cols - 1, -1, -1)
        path += [y * cols + x for x in xs]
    n = len(path)
    for _ in range(40 * n):
        if rng.random() < 0.5: path.reverse()
        end = path[-1]; x, y = end % cols, end // cols
        nbrs = [(y + dy) * cols + x + dx for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)) if 0 <= x + dx < cols and 0 <= y + dy < rows]
        j = path.index(rng.choice(nbrs))
        if j < n - 2: path[j + 1:] = reversed(path[j + 1:])
    return path

def make_trail():
    rng = random.Random(2404)
    levels = []
    for n in range(1, 51):
        t = (n - 1) / 49.0
        side = 4 if n <= 8 else 5 if n <= 20 else 6 if n <= 32 else 7 if n <= 44 else 8
        k = int(round(lerp(3, 9, t)))
        path = hamilton(side, side, rng)
        total = side * side
        idx = [0, total - 1]
        inner = sorted(rng.sample(range(2, total - 2), k - 2))
        idx = [0] + inner + [total - 1]
        p = {"cols": side, "rows": side, "numbers": [path[i] for i in idx], "path": path, "par": total - 1}
        obj = "%s: draw one path through all %d cells, visiting 1 to %d in order" % (tier(n), total, k)
        levels.append(envelope(n, obj, p, None, stars(total - 1)))
    save("trail", levels)

if __name__ == "__main__":
    make_swap(); make_mirror(); make_runes(); make_trail()
