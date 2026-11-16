"""Connect Dots (Flow-style) puzzle tools: random full-cover puzzles and a solver that counts solutions.

A puzzle is n x n with k colours; each colour has two endpoints. A full solution joins every pair with a path and covers every cell.
"""
import random, sys

DIRS = [(1, 0), (-1, 0), (0, 1), (0, -1)]

def random_ham_path(n, rng):
    """Random Hamiltonian path on the n x n grid by 'backbite' moves."""
    path = [(x, y) for y in range(n) for x in (range(n) if y % 2 == 0 else range(n - 1, -1, -1))]
    pos = {c: i for i, c in enumerate(path)}
    for _ in range(n * n * 30):
        if rng.random() < 0.5:
            path.reverse()
        end = path[-1]
        nbrs = [(end[0] + dx, end[1] + dy) for dx, dy in DIRS]
        nbrs = [c for c in nbrs if 0 <= c[0] < n and 0 <= c[1] < n and c != path[-2]]
        if not nbrs: continue
        c = rng.choice(nbrs)
        i = path.index(c)
        path[i + 1:] = reversed(path[i + 1:])
    return path

def make_puzzle(n, k, rng, min_len=3):
    """Cut a Hamiltonian path into k pieces (each >= min_len cells). Returns (endpoints, solution_paths)."""
    path = random_ham_path(n, rng)
    total = n * n
    for _ in range(200):
        cuts = sorted(rng.sample(range(min_len, total - min_len + 1), k - 1))
        lens = [b - a for a, b in zip([0] + cuts, cuts + [total])]
        if all(l >= min_len for l in lens): break
    else:
        return None
    pieces, at = [], 0
    for l in lens:
        pieces.append(path[at:at + l]); at += l
    order = list(range(k)); rng.shuffle(order)
    pieces = [pieces[i] for i in order]
    endpoints = [[p[0][0], p[0][1], p[-1][0], p[-1][1]] for p in pieces]
    return endpoints, [[list(c) for c in p] for p in pieces]

def puzzle_from(path, lens, rng_order):
    pieces, at = [], 0
    for l in lens:
        pieces.append(path[at:at + l]); at += l
    pieces = [pieces[i] for i in rng_order]
    endpoints = [[p[0][0], p[0][1], p[-1][0], p[-1][1]] for p in pieces]
    return endpoints, [[list(c) for c in p] for p in pieces]

def find_unique(n, k, rng, iters=60, min_len=3, node_limit=120000):
    """Local search: nudge cut points / the path to reduce the number of full solutions (stops at 1). Returns (count, nodes, endpoints, solution) of the best puzzle found, or None."""
    total = n * n
    path = random_ham_path(n, rng)
    for _ in range(200):
        cuts = sorted(rng.sample(range(min_len, total - min_len + 1), k - 1))
        lens = [b - a for a, b in zip([0] + cuts, cuts + [total])]
        if all(l >= min_len for l in lens): break
    else:
        return None
    order = list(range(k)); rng.shuffle(order)
    def score(path, lens):
        ep, sol = puzzle_from(path, lens, order)
        count, nodes, first, limit = solve(n, ep, 6, node_limit)
        if limit or first is None: return None
        return count, nodes, ep, sol
    cur = score(path, lens)
    if cur is None: return None
    for _ in range(iters):
        if cur[0] == 1:
            return cur[0], cur[1], cur[2], cur[3]
        new_path, new_lens = path, list(lens)
        if rng.random() < 0.6:
            i = rng.randrange(k - 1)
            d = rng.choice([-1, 1])
            new_lens[i] += d; new_lens[i + 1] -= d
            if new_lens[i] < min_len or new_lens[i + 1] < min_len: continue
        else:
            new_path = list(path)
            for _ in range(rng.randint(1, 4)):
                if rng.random() < 0.5: new_path.reverse()
                end = new_path[-1]
                nb = [(end[0] + dx, end[1] + dy) for dx, dy in DIRS]
                nb = [c for c in nb if 0 <= c[0] < n and 0 <= c[1] < n and c != new_path[-2]]
                if not nb: continue
                c = rng.choice(nb); j = new_path.index(c)
                new_path[j + 1:] = reversed(new_path[j + 1:])
        cand = score(new_path, new_lens)
        if cand is None: continue
        if cand[0] <= cur[0]:
            path, lens, cur = new_path, new_lens, cand
    return cur[0], cur[1], cur[2], cur[3]       # (solution count, search nodes, endpoints, solution); count is capped at 6

def solve(n, endpoints, max_solutions=2, node_limit=300000):
    """Counts full-cover solutions (stops at max_solutions). Returns (count, nodes, first_solution_paths or None, hit_limit)."""
    k = len(endpoints)
    grid = [[-1] * n for _ in range(n)]
    heads, goals, paths = [], [], []
    for i, e in enumerate(endpoints):
        a, b = (e[0], e[1]), (e[2], e[3])
        grid[a[1]][a[0]] = i; grid[b[1]][b[0]] = i
        heads.append(a); goals.append(b); paths.append([a])
    done = [False] * k
    stats = {"nodes": 0, "count": 0, "first": None, "limit": False}

    def nb(c):
        for dx, dy in DIRS:
            x, y = c[0] + dx, c[1] + dy
            if 0 <= x < n and 0 <= y < n: yield (x, y)

    def moves(i):
        out = []
        for c in nb(heads[i]):
            if grid[c[1]][c[0]] == -1 or c == goals[i]:
                out.append(c)
        return out

    def dead_cells():
        for y in range(n):
            for x in range(n):
                if grid[y][x] != -1: continue
                free = 0
                for c in nb((x, y)):
                    v = grid[c[1]][c[0]]
                    if v == -1 or (not done[v] and (c == heads[v] or c == goals[v])): free += 1
                if free < 2: return True
        return False

    def rec():
        if stats["count"] >= max_solutions or stats["limit"]: return
        stats["nodes"] += 1
        if stats["nodes"] > node_limit:
            stats["limit"] = True; return
        if all(done):
            if all(grid[y][x] != -1 for y in range(n) for x in range(n)):
                stats["count"] += 1
                if stats["first"] is None: stats["first"] = [list(map(list, p)) for p in paths]
            return
        best, best_moves = None, None
        for i in range(k):
            if done[i]: continue
            m = moves(i)
            if not m: return
            if best is None or len(m) < len(best_moves): best, best_moves = i, m
        i = best
        for c in best_moves:
            old = heads[i]
            if c == goals[i]:
                paths[i].append(c); done[i] = True
                if not dead_cells(): rec()
                done[i] = False; paths[i].pop()
            else:
                grid[c[1]][c[0]] = i; heads[i] = c; paths[i].append(c)
                if not dead_cells(): rec()
                paths[i].pop(); heads[i] = old; grid[c[1]][c[0]] = -1
            if stats["count"] >= max_solutions or stats["limit"]: return
    rec()
    return stats["count"], stats["nodes"], stats["first"], stats["limit"]

def check_solution(n, endpoints, paths):
    """Independent check: each path joins its pair through adjacent cells, no overlaps, every cell covered."""
    seen = set()
    for i, (e, p) in enumerate(zip(endpoints, paths)):
        ends = {(e[0], e[1]), (e[2], e[3])}
        if {tuple(p[0]), tuple(p[-1])} != ends or len(p) < 2: return False
        for a, b in zip(p, p[1:]):
            if abs(a[0] - b[0]) + abs(a[1] - b[1]) != 1: return False
        for c in p:
            if tuple(c) in seen or not (0 <= c[0] < n and 0 <= c[1] < n): return False
            seen.add(tuple(c))
    return len(seen) == n * n

if __name__ == "__main__":
    import time
    rng = random.Random(1)
    for n, k in [(5, 4), (6, 6), (7, 7), (8, 8)]:
        t = time.time(); stats = []
        for _ in range(15):
            ep, sol = make_puzzle(n, k, rng)
            assert check_solution(n, ep, sol)
            c, nodes, first, lim = solve(n, ep)
            stats.append((c, nodes, lim))
        print(n, k, "%.1fs" % (time.time() - t), stats[:8])
