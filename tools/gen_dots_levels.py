#!/usr/bin/env python3
"""Generates data/levels/dots.json (50 Connect Dots levels).

Run from the project folder:  python tools/gen_dots_levels.py [--table]      (about 4 minutes on 4 cores; run it in the background)
Deterministic.

Every puzzle is a full-cover puzzle: a Hamiltonian path of the n x n board is cut into k pieces; the piece ends are the dots.
The solver (tools/dots_solver.py) counts full solutions; a local search nudges each puzzle toward exactly one. Allowed solution count: tutorial any,
5x5-6x6 exactly 1, 7x7 at most 3, 8x8 at most 4 (bigger boards are too slow to make unique here).
Clearing a level = joining every pair (as before). 3 stars = also covering every cell. 2 stars = joined but cells left over.

Board size / pairs by level:  1-2: 5x5, 3 pairs | 3-5: 5x5, 4 | 6-10: 5x5, 5 | 11-15: 6x6, 5 | 16-20: 6x6, 6
                              21-25: 7x7, 6 | 26-32: 7x7, 7 | 33-40: 7x7, 8 | 41-45: 8x8, 7 | 46-50: 8x8, 8
Inside each block puzzles are ordered by the solver's search size (nodes) from small to large, so difficulty rises with the level.
There is NO human player model: size of the search is only a rough proxy for how hard a puzzle is for a person.
"""
import json, math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import dots_solver as D

BLOCKS = [(1, 2, 5, 3), (3, 5, 5, 4), (6, 10, 5, 5), (11, 15, 6, 5), (16, 20, 6, 6), (21, 25, 7, 6), (26, 32, 7, 7), (33, 40, 7, 8), (41, 45, 8, 7), (46, 50, 8, 8)]

def tier(level):
    for lo, hi, name in [(1,5,"Tutorial"),(6,10,"Easy"),(11,20,"Normal"),(21,30,"Challenging"),(31,40,"Hard"),(41,49,"Expert"),(50,50,"Master")]:
        if lo <= level <= hi: return name

def make_block(args):
    """Search puzzles for one block. Stops after `budget` seconds once it has enough. Returns the pool (list of dicts)."""
    import time
    bi, (lo, hi, n, k), budget = args
    rng = random.Random(7000 + bi)
    need = hi - lo + 1
    cap = 1 if n <= 6 else (3 if n == 7 else 4)           # most full solutions a puzzle of this board size may have
    iters = {5: 60, 6: 80, 7: 60, 8: 30}[n]
    want = max(need * 3, 14) if n <= 6 else need * 8
    pool, seen = [], set()
    start = time.time()
    tries = 0
    while tries < want * 12:
        if len(pool) >= want or (len(pool) >= need and time.time() - start > budget):
            break
        tries += 1
        if bi < 2:                                          # tutorial: any puzzle, easiest first
            made = D.make_puzzle(n, k, rng)
            if made is None: continue
            ep, sol = made
            count, nodes, first, limit = D.solve(n, ep, 6, 100000)
            if limit or first is None: continue
        else:
            found = D.find_unique(n, k, rng, iters)
            if found is None: continue
            count, nodes, ep, sol = found
        key = json.dumps(ep)
        if key in seen: continue
        seen.add(key)
        pool.append({"ep": ep, "sol": sol, "nodes": nodes, "count": count})
    return bi, pool, tries

def build(budget=240):
    from multiprocessing import Pool
    jobs = [(bi, blk, budget) for bi, blk in enumerate(BLOCKS)]
    with Pool(min(len(jobs), max(1, os.cpu_count() or 1))) as pl:
        done = pl.map(make_block, jobs)
    pools = {bi: (pool, tries) for bi, pool, tries in done}
    levels, report = {}, []
    for bi, (lo, hi, n, k) in enumerate(BLOCKS):
        pool, tries = pools[bi]
        need = hi - lo + 1
        cap = 1 if n <= 6 else (3 if n == 7 else 4)
        good = [p for p in pool if p["count"] <= cap or bi < 2]
        # not enough puzzles within the allowed solution count: use the ones with the fewest solutions
        use = good if len(good) >= need else sorted(pool, key=lambda p: (p["count"], p["nodes"]))[:max(need, len(good))]
        assert len(use) >= need, ("block", bi, len(pool))
        use = sorted(use, key=lambda p: p["nodes"])
        picks = []
        for j in range(need):
            f = 0.10 + 0.80 * (j / max(1, need - 1)) if need > 1 else 0.5
            idx = min(len(use) - 1, int(f * (len(use) - 1)))
            while idx in picks and idx + 1 < len(use): idx += 1
            while idx in picks and idx > 0: idx -= 1
            picks.append(idx)
        for j, idx in enumerate(picks):
            l = lo + j
            p = use[idx]
            assert D.check_solution(n, p["ep"], p["sol"])
            coins = 15 + 2 * l + (50 if l % 10 == 0 else 0) + (150 if l == 50 else 0)
            obj = "%s: join %d pairs on a %dx%d board (fill the board for 3 stars)" % (tier(l), k, n, n)
            levels[l] = {"level": l, "tier": tier(l), "objective": obj,
                         "params": {"grid": n, "pairs": k, "endpoints": p["ep"], "solution": p["sol"], "solutions": p["count"], "nodes": p["nodes"]},
                         "stars": {"three_full": 1},
                         "rewards": {"first_clear_coins": coins}, "unlock": {"requires_level": l - 1}}
            report.append((l, n, k, p["count"], p["nodes"], len(pool), tries))
    return {"schema": 1, "game": "dots", "level_count": 50, "levels": [levels[l] for l in range(1, 51)]}, report

if __name__ == "__main__":
    data, report = build()
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data", "levels", "dots.json")
    with open(out, "w", newline="\n") as f:
        json.dump(data, f, indent=1); f.write("\n")
    print("wrote", os.path.normpath(out), len(data["levels"]), "levels")
    print("lvl grid pairs solutions(cap 6) nodes pool tries")
    for r in report: print("%2d   %d    %d    %d   %6d  %3d  %3d" % r)
