#!/usr/bin/env python3
"""Generates data/levels/sort.json (50 Color Sort levels).

Run from the project folder:  python tools/gen_sort_levels.py [--table]      (a few seconds)
Deterministic.

Levels 1-4 are the four hand-made layouts the game shipped with (4 colours, 2 empty tubes).
Levels 5-50 are new puzzles found by search: random layouts that the solver (tools/sort_solver.py) can solve, no tube already finished.
  - colours: 4 (levels 5-9), 5 (10-15), 6 (16-22), 7 (23-31), 8 (32-50)
  - empty tubes: 2, except levels 41-50 which have only 1 (much harder to plan)
  - the puzzle chosen for each level is the one whose solver-found solution length ("par") follows a smooth rising curve
Stars use the number of pours: 3 stars at par + 20% (at least +1), 2 stars at 160% of par. Par is the best solution my solver found,
not a proven optimum, so a very good player may beat it.
There is NO player model here: difficulty is measured by colour count, empty tubes and solution length, not by playing it.
"""
import json, math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sort_solver as S

SHIPPED = [
    [0, 1, 0, 1, 1, 0, 1, 0, 2, 2, 2, 2, 3, 3, 3, 3],
    [0, 1, 0, 1, 1, 2, 1, 2, 2, 0, 2, 0, 3, 3, 3, 3],
    [0, 1, 2, 0, 1, 2, 0, 1, 2, 0, 1, 2, 3, 3, 3, 3],
    [0, 1, 2, 3, 1, 2, 3, 0, 2, 3, 0, 1, 3, 0, 1, 2],
]
CANDIDATES = 1500

def lerp(a, b, t): return a + (b - a) * t
def span(l, lo, hi): return (l - lo) / float(hi - lo)

def tier(level):
    for lo, hi, name in [(1,5,"Tutorial"),(6,10,"Easy"),(11,20,"Normal"),(21,30,"Challenging"),(31,40,"Hard"),(41,49,"Expert"),(50,50,"Master")]:
        if lo <= level <= hi: return name

def config(l):
    colors = 4 if l <= 9 else 5 if l <= 15 else 6 if l <= 22 else 7 if l <= 31 else 8
    empty = 1 if l >= 41 else 2
    return colors, empty

def best_solution(t):
    best = None
    for w in (1.0, 1.4, 2.0):
        sol = S.solve(t, 200000, w)
        if sol is not None and (best is None or len(sol) < len(best)): best = sol
    return best

def candidates(colors, empty, rng):
    out = []
    seen = set()
    for _ in range(CANDIDATES):
        units = [c for c in range(colors) for _ in range(S.CAP)]
        rng.shuffle(units)
        t = tuple([tuple(units[i * S.CAP:(i + 1) * S.CAP]) for i in range(colors)] + [tuple()] * empty)
        if any(len(set(x)) == 1 for x in t if x): continue               # no tube may start finished
        key = S.canon(t)
        if key in seen: continue
        seen.add(key)
        sol = S.solve(t, 120000, 1.4)
        if sol is not None: out.append((len(sol), t))
    out.sort(key=lambda x: x[0])
    return out

def build():
    rng = random.Random(2718)
    pools = {}
    levels, report = [], []
    prev_par = 0
    for l in range(1, 51):
        colors, empty = config(l)
        if l <= 4:
            p = SHIPPED[l - 1]
            t = tuple([tuple(p[i * 4:(i + 1) * 4]) for i in range(4)] + [tuple(), tuple()])
            sol = best_solution(t)
        else:
            if (colors, empty) not in pools: pools[(colors, empty)] = candidates(colors, empty, rng)
            pool = pools[(colors, empty)]
            # Targets stay inside what each configuration can offer (4 colours top out near 15 pours, 5 near 18, ...).
            anchors = [(5, 13), (9, 14), (10, 15), (15, 17), (16, 18), (22, 20), (23, 21), (31, 23), (32, 23), (40, 25), (41, 24), (50, 25)]
            target = anchors[-1][1]
            for (l0, v0), (l1, v1) in zip(anchors, anchors[1:]):
                if l0 <= l <= l1:
                    target = round(lerp(v0, v1, (l - l0) / float(l1 - l0))); break
            want = max(prev_par - 2, target - 1)
            used = set(json.dumps(x["params"]["layout"]) for x in levels)
            sol = None; t = None
            for c in sorted([c for c in pool if want - 1 <= c[0] <= target + 3], key=lambda c: (abs(c[0] - target), c[0]))[:40]:
                if json.dumps([list(x) for x in c[1]]) in used: continue
                cand = best_solution(c[1])
                if cand is not None and len(cand) >= want:
                    t, sol = c[1], cand
                    break
            if sol is None:                      # nothing reaches the wanted par for this configuration: take the hardest one
                for c in pool[::-1][:20]:
                    if json.dumps([list(x) for x in c[1]]) not in used:
                        t, sol = c[1], best_solution(c[1]); break
        par = len(sol)
        prev_par = par
        three = par + max(1, int(round(par * 0.20)))
        two = int(math.ceil(par * 1.6))
        coins = 15 + 2 * l + (50 if l % 10 == 0 else 0) + (150 if l == 50 else 0)
        obj = "%s: sort %d colours with %d empty tube%s (par %d pours)" % (tier(l), colors, empty, "" if empty == 1 else "s", len(sol))
        levels.append({"level": l, "tier": tier(l), "objective": obj,
                       "params": {"colors": colors, "empty": empty, "layout": [list(x) for x in t], "par": len(sol),
                                  "solution": [[a, b] for a, b in sol]},
                       "stars": {"three_moves": three, "two_moves": two, "three_needs_no_undo": 0},
                       "rewards": {"first_clear_coins": coins}, "unlock": {"requires_level": l - 1}})
        report.append((l, colors, empty, len(sol), three, two))
    # par may wobble by at most 2 pours from one level to the next (no sawtooth), shipped levels 1-4 included
    for a, b in zip(levels, levels[1:]):
        assert b["params"]["par"] >= a["params"]["par"] - 2, ("par", b["level"], a["params"]["par"], b["params"]["par"])
    return {"schema": 1, "game": "sort", "level_count": 50, "levels": levels}, report

if __name__ == "__main__":
    data, report = build()
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data", "levels", "sort.json")
    with open(out, "w", newline="\n") as f:
        json.dump(data, f, indent=1); f.write("\n")
    print("wrote", os.path.normpath(out), len(data["levels"]), "levels")
    if "--table" in sys.argv:
        print("lvl colours empty  par  3star 2star")
        for r in report: print("%2d   %d      %d    %3d   %3d   %3d" % r)
