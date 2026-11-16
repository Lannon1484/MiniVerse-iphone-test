#!/usr/bin/env python3
"""Phase 57: writes data/levels/{pyramid,blend,bridges,dice}.json (50 levels each, schema 1).
Run from the project folder:  python3 tools/gen_levels_batch_i.py [pyramid|blend|bridges|dice ...]   (seeded, repeatable)
The functions below are line-for-line ports of scripts/games/{pair_pyramid,color_blend,number_bridges,dice_quest}_rules.gd;
the real check is the Godot tests (LevelData.validate() replays every stored solution inside Godot)."""
import math, os, random, sys
from collections import deque
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_levels_batch_a import tier, lerp, envelope, save

DIRS = {"U": (0, -1), "D": (0, 1), "L": (-1, 0), "R": (1, 0)}

# ------------------------------------------------------------------ Pair Pyramid
def pp_row(i):
    r = 0; base = 0
    while i >= base + r + 1: base += r + 1; r += 1
    return r
def pp_col(i): r = pp_row(i); return i - ((r * (r + 1)) >> 1)
def pp_index(r, c): return ((r * (r + 1)) >> 1) + c
def pp_free(rows, removed, i):
    if i < 0 or i >= len(removed) or removed[i]: return False
    r = pp_row(i); c = pp_col(i)
    if r + 1 >= rows: return True
    return removed[pp_index(r + 1, c)] and removed[pp_index(r + 1, c + 1)]
def pp_take(rows, cards, removed, i, j):
    if not pp_free(rows, removed, i): return False
    if j < 0:
        if cards[i] != 13: return False
        removed[i] = True; return True
    if j == i or not pp_free(rows, removed, j) or cards[i] + cards[j] != 13: return False
    removed[i] = True; removed[j] = True; return True
def pp_replay(p):
    rows = p["rows"]; cards = list(p["cards"]); removed = [False] * len(cards); steps = 0
    for st in p["solution"]:
        if not pp_take(rows, cards, removed, st[0], st[1] if len(st) > 1 else -1): return 0
        steps += 1
    return steps if all(removed) else 0

def pyramid_level(n):
    t = (n - 1) / 49.0; rng = random.Random(3100 + n)
    rows = int(round(lerp(3, 7, t))); N = (rows * (rows + 1)) >> 1
    removed = [False] * N; cards = [0] * N; sol = []
    while not all(removed):
        free = [i for i in range(N) if pp_free(rows, removed, i)]
        left = removed.count(False)
        kings = sum(1 for s in sol if len(s) == 1)
        if len(free) == 1 or left == 1 or (kings < 1 and rng.random() < 0.08):
            i = rng.choice(free); cards[i] = 13; removed[i] = True; sol.append([i])
        else:
            i, j = rng.sample(free, 2); a = rng.randint(1, 12)
            cards[i] = a; cards[j] = 13 - a; removed[i] = True; removed[j] = True; sol.append([min(i, j), max(i, j)] if rng.random() < 0.5 else [i, j])
    p = {"rows": rows, "cards": cards, "par": len(sol), "solution": sol}
    assert pp_replay(p) == len(sol)
    obj = "%s: clear the pyramid by removing pairs that add up to 13 (kings go alone)" % tier(n)
    return envelope(n, obj, p, None, {"three_moves": len(sol), "two_moves": len(sol) + 2})

# ------------------------------------------------------------------ Color Blend
def cb_blend(row, i):
    if i < 0 or i + 1 >= len(row): return False
    row[i] = row[i] | row[i + 1]; del row[i + 1]; return True
def cb_replay(p):
    row = list(p["row"]); steps = 0
    for i in p["solution"]:
        if not cb_blend(row, i): return 0
        steps += 1
    return steps if row == list(p["target"]) else 0

def blend_level(n):
    t = (n - 1) / 49.0; rng = random.Random(4200 + n)
    size = int(round(lerp(4, 10, t))); merges = int(round(lerp(2, 6, t)))
    for attempt in range(200):
        row = [rng.choice([1, 2, 4, 1, 2, 4, 3, 5, 6]) for _ in range(size)]
        cur = list(row); sol = []
        for _ in range(merges):
            i = rng.randrange(len(cur) - 1); cb_blend(cur, i); sol.append(i)
        if len(cur) >= 2 and cur != row and len(set(cur)) > 1 or n == 1 and len(cur) >= 2: break
    else: raise SystemExit("blend %d" % n)
    p = {"row": row, "target": cur, "par": merges, "solution": sol}
    assert cb_replay(p) == merges and len(row) - len(cur) == merges
    obj = "%s: blend neighbouring swatches until the row matches the target" % tier(n)
    return envelope(n, obj, p, None, {"three_moves": merges, "two_moves": merges + 2})

# ------------------------------------------------------------------ Number Bridges
def nb_key(a, b): return min(a, b) * 64 + max(a, b)
def nb_link_ok(isl, a, b):
    if a == b: return False
    ax, ay = isl[a][0], isl[a][1]; bx, by = isl[b][0], isl[b][1]
    if ax != bx and ay != by: return False
    for k in range(len(isl)):
        if k == a or k == b: continue
        kx, ky = isl[k][0], isl[k][1]
        if ax == bx and kx == ax and min(ay, by) < ky < max(ay, by): return False
        if ay == by and ky == ay and min(ax, bx) < kx < max(ax, bx): return False
    return True
def nb_crosses(isl, br, a, b):
    ax, ay = isl[a][0], isl[a][1]; bx, by = isl[b][0], isl[b][1]; horiz = ay == by
    for key, cnt in br.items():
        if cnt <= 0: continue
        c = key >> 6; d = key & 63
        cx, cy = isl[c][0], isl[c][1]; dx, dy = isl[d][0], isl[d][1]
        if (cy == dy) == horiz: continue
        if horiz:
            if min(ax, bx) < cx < max(ax, bx) and min(cy, dy) < ay < max(cy, dy): return True
        else:
            if min(cx, dx) < ax < max(cx, dx) and min(ay, by) < cy < max(ay, by): return True
    return False
def nb_cycle(isl, br, a, b):
    if not nb_link_ok(isl, a, b): return -1
    key = nb_key(a, b); now = br.get(key, 0)
    if now == 0 and nb_crosses(isl, br, a, b): return -1
    nxt = (now + 1) % 3
    if nxt == 0: del br[key]
    else: br[key] = nxt
    return nxt
def nb_degree(br, i): return sum(c for k, c in br.items() if (k >> 6) == i or (k & 63) == i)
def nb_connected(isl, br):
    seen = {0}; stack = [0]
    while stack:
        cur = stack.pop()
        for k in br:
            a = k >> 6; b = k & 63
            nx = b if a == cur else (a if b == cur else -1)
            if nx >= 0 and nx not in seen: seen.add(nx); stack.append(nx)
    return len(seen) == len(isl)
def nb_solved(isl, br): return all(nb_degree(br, i) == isl[i][2] for i in range(len(isl))) and nb_connected(isl, br)
def nb_replay(p):
    isl = p["islands"]; br = {}; units = 0
    for a, b, c in p["solution"]:
        for _ in range(c):
            if nb_cycle(isl, br, a, b) < 0: return 0
            units += 1
    return units if nb_solved(isl, br) else 0

def bridges_level(n):
    t = (n - 1) / 49.0; rng = random.Random(5300 + n)
    size = int(round(lerp(5, 8, t))); want = int(round(lerp(3, 13, t)))
    for attempt in range(300):
        pos = [(rng.randrange(size), rng.randrange(size))]; edges = {}; occ = set()
        cells = {pos[0]}
        for _ in range(600):
            if len(pos) >= want: break
            a = rng.randrange(len(pos)); dx, dy = rng.choice(list(DIRS.values())); d = rng.randint(2, 4)
            path = [(pos[a][0] + dx * k, pos[a][1] + dy * k) for k in range(1, d + 1)]
            if any(not (0 <= x < size and 0 <= y < size) or (x, y) in cells or (x, y) in occ for x, y in path): continue
            pos.append(path[-1]); cells.add(path[-1]); b = len(pos) - 1
            edges[(a, b)] = rng.choice([1, 1, 2]); occ.update(path[:-1])
        if len(pos) < want: continue
        for _ in range(40):
            a, b = rng.sample(range(len(pos)), 2)
            if (min(a, b), max(a, b)) in edges: continue
            (ax, ay), (bx, by) = pos[a], pos[b]
            if ax != bx and ay != by: continue
            if ax == bx: between = [(ax, y) for y in range(min(ay, by) + 1, max(ay, by))]
            else: between = [(x, ay) for x in range(min(ax, bx) + 1, max(ax, bx))]
            if not between or any(c in cells or c in occ for c in between): continue
            if rng.random() < 0.7: edges[(min(a, b), max(a, b))] = rng.choice([1, 2]); occ.update(between)
        nums = [0] * len(pos)
        for (a, b), c in edges.items(): nums[a] += c; nums[b] += c
        if max(nums) > 8: continue
        isl = [[pos[i][0], pos[i][1], nums[i]] for i in range(len(pos))]
        sol = [[a, b, c] for (a, b), c in sorted(edges.items())]
        p = {"cols": size, "rows": size, "islands": isl, "par": sum(nums) // 2, "solution": sol}
        if nb_replay(p) == p["par"]: break
    else: raise SystemExit("bridges %d" % n)
    obj = "%s: join all %d islands with bridges that match their numbers" % (tier(n), len(isl))
    return envelope(n, obj, p, None, {"three_moves": p["par"], "two_moves": p["par"] + max(2, p["par"] // 3)})

# ------------------------------------------------------------------ Dice Quest
def dq_rolled(die, dx, dy):
    t, nn, e = die
    if dx > 0: return (7 - e, nn, t)
    if dx < 0: return (e, nn, 7 - t)
    if dy < 0: return (7 - nn, t, e)
    return (nn, 7 - t, e)
def dq_try(cols, rows, walls, tiles, x, y, die, ch):
    dx, dy = DIRS[ch]; nx, ny = x + dx, y + dy
    if nx < 0 or ny < 0 or nx >= cols or ny >= rows: return None
    cell = ny * cols + nx
    if cell in walls: return None
    nd = dq_rolled(die, dx, dy); need = tiles.get(cell, 0)
    if need != 0 and nd[0] != need: return None
    return (nx, ny, nd)
def dq_replay(p):
    cols, rows = p["cols"], p["rows"]; walls = set(p["walls"]); tiles = {t[0]: t[1] for t in p["tiles"]}
    x, y = p["start"]; die = (1, 2, 3)
    for i, ch in enumerate(p["solution"]):
        r = dq_try(cols, rows, walls, tiles, x, y, die, ch)
        if r is None: return 0
        x, y, die = r
        if [x, y] == list(p["exit"]): return i + 1
    return 0
def dq_bfs(cols, rows, walls, tiles, start, exit_c):
    s0 = (start[0], start[1], (1, 2, 3)); par = {s0: None}; q = deque([s0])
    while q:
        cur = q.popleft(); x, y, die = cur
        if (x, y) == tuple(exit_c):
            out = []
            while par[cur] is not None: cur, ch = par[cur]; out.append(ch)
            return "".join(reversed(out))
        for ch in DIRS:
            r = dq_try(cols, rows, walls, tiles, x, y, die, ch)
            if r is None: continue
            nxt = (r[0], r[1], r[2])
            if nxt not in par: par[nxt] = (cur, ch); q.append(nxt)
    return None

def dice_level(n):
    t = (n - 1) / 49.0; rng = random.Random(6400 + n)
    size = int(round(lerp(4, 8, t))); wl = int(round(lerp(6, 22, t))); pnum = lerp(0.45, 0.9, t); nwalls = int(round(lerp(1, 12, t)))
    for attempt in range(600):
        cells = [(x, y) for x in range(size) for y in range(size)]
        cur = rng.choice(cells); start = cur; walk = [cur]; die = (1, 2, 3); tops = {}
        for _ in range(wl):
            opts = []
            for ch, (dx, dy) in DIRS.items():
                nx, ny = cur[0] + dx, cur[1] + dy
                if 0 <= nx < size and 0 <= ny < size and (nx, ny) not in walk: opts.append((ch, nx, ny))
            if not opts: break
            ch, nx, ny = rng.choice(opts); die = dq_rolled(die, DIRS[ch][0], DIRS[ch][1]); cur = (nx, ny); walk.append(cur); tops[cur] = die[0]
        if len(walk) < max(5, int(wl * 0.6)): continue
        exit_c = walk[-1]
        tiles = {y * size + x: tops[(x, y)] for (x, y) in walk[1:-1] if rng.random() < pnum}
        free = [c for c in cells if c not in walk]; rng.shuffle(free)
        walls = {y * size + x for (x, y) in free[:nwalls]}
        sol = dq_bfs(size, size, walls, tiles, list(start), list(exit_c))
        if sol is None or len(sol) < 4 or len(sol) < 0.6 * wl: continue
        p = {"cols": size, "rows": size, "walls": sorted(walls), "tiles": [[c, v] for c, v in sorted(tiles.items())], "start": list(start), "exit": list(exit_c), "par": len(sol), "solution": sol}
        assert dq_replay(p) == len(sol)
        break
    else: raise SystemExit("dice %d" % n)
    obj = "%s: roll the die to the exit; numbered squares need that number on top" % tier(n)
    return envelope(n, obj, p, None, {"three_moves": len(sol), "two_moves": len(sol) + max(3, len(sol) // 3)})

# ------------------------------------------------------------------ main
def _lv(args): return args[0](args[1])
def make(game, fn):
    levels = [fn(n) for n in range(1, 51)]
    for lv in levels:
        p = lv["params"]; print(game, lv["level"], "par", p["par"])
    save(game, levels)

if __name__ == "__main__":
    which = sys.argv[1:] or ["pyramid", "blend", "bridges", "dice"]
    if "pyramid" in which: make("pyramid", pyramid_level)
    if "blend" in which: make("blend", blend_level)
    if "bridges" in which: make("bridges", bridges_level)
    if "dice" in which: make("dice", dice_level)
