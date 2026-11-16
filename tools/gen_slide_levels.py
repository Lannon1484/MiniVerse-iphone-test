#!/usr/bin/env python3
"""Generates data/levels/slide.json (50 Tile Slide levels) using tools/slide_solver.c (optimal IDA*).

Run from the project folder:  python tools/gen_slide_levels.py        (needs gcc; about 10-20 minutes, deterministic)

Every puzzle is solved to the OPTIMAL number of moves ("par"); the solution is stored (cell index tapped at each move) and the
game test replays it. Board sizes: levels 1-20 3x3, 21-30 3x4 (3 columns, 4 rows), 31-50 4x4.
Stars: 3 stars within three_moves = ceil(1.5 * par) + 2, 2 stars within two_moves = ceil(2.5 * par) + 4, otherwise 1 star (solved).
Those multiples are a guess about how well people play (not measured).
"""
import json, math, os, random, subprocess, sys
from multiprocessing import Pool

HERE = os.path.dirname(os.path.abspath(__file__))
BIN = os.path.join("/tmp", "slide_solver_gen")

def lerp(a, b, t): return a + (b - a) * t

def tier(level):
    for lo, hi, name in [(1,5,"Tutorial"),(6,10,"Easy"),(11,20,"Normal"),(21,30,"Challenging"),(31,40,"Hard"),(41,49,"Expert"),(50,50,"Master")]:
        if lo <= level <= hi: return name

def size_of(l):
    if l <= 20: return 3, 3
    if l <= 30: return 3, 4
    return 4, 4

ANCHORS = {
    (3, 3): [(1, 3), (5, 10), (10, 16), (15, 21), (20, 26)],
    (3, 4): [(21, 18), (30, 32)],
    (4, 4): [(31, 20), (40, 36), (49, 48), (50, 52)],
}
def target(l):
    pts = ANCHORS[size_of(l)]
    for (a, va), (b, vb) in zip(pts, pts[1:]):
        if a <= l <= b: return int(round(lerp(va, vb, (l - a) / float(b - a))))
    return pts[0][1] if l < pts[0][0] else pts[-1][1]

def neighbors(i, w, h):
    x, y = i % w, i // w
    out = []
    if y > 0: out.append(i - w)
    if x > 0: out.append(i - 1)
    if x < w - 1: out.append(i + 1)
    if y < h - 1: out.append(i + w)
    return out

def scramble(w, h, steps, rng):
    n = w * h
    b = list(range(1, n)) + [0]
    e = n - 1; prev = -1
    for _ in range(steps):
        ch = [c for c in neighbors(e, w, h) if c != prev]
        c = rng.choice(ch)
        b[e], b[c] = b[c], 0
        prev, e = e, c
    return b

def manhattan(b, w):
    return sum(abs(i % w - (t - 1) % w) + abs(i // w - (t - 1) // w) for i, t in enumerate(b) if t)

def solve(b, w, h, cap):
    out = subprocess.run([BIN, str(w), str(h), str(cap)] + [str(t) for t in b], capture_output=True, text=True).stdout.split()
    if not out or out[0] != "OK": return None
    return [int(x) for x in out[2:]]

def replay(b, w, h, sol):
    b = list(b); e = b.index(0)
    for c in sol:
        assert c in neighbors(e, w, h)
        b[e], b[c] = b[c], 0
        e = c
    return b == list(range(1, w * h)) + [0]

def make_level(args):
    l, used = args
    w, h = size_of(l)
    rng = random.Random(1000 + l)
    T = target(l)
    cap = 40_000_000 if w * h <= 9 else (200_000_000 if w * h <= 12 else 400_000_000)
    best = None
    for attempt in range(400):
        steps = rng.randint(max(4, T), T * 6 + 20)
        b = scramble(w, h, steps, rng)
        if b == list(range(1, w * h)) + [0]: continue
        if manhattan(b, w) < T - 14 or manhattan(b, w) > T: continue
        key = json.dumps(b)
        if key in used: continue
        sol = solve(b, w, h, cap)
        if sol is None: continue
        if best is None or abs(len(sol) - T) < abs(len(best[1]) - T):
            best = (b, sol)
        if len(sol) == T: break
        if abs(len(sol) - T) <= 1 and attempt > 60: break
    assert best is not None and replay(best[0], w, h, best[1]), "no puzzle for level %d" % l
    return l, w, h, best[0], best[1]

def build():
    subprocess.check_call(["gcc", "-O2", "-o", BIN, os.path.join(HERE, "slide_solver.c")])
    with Pool(2) as pool:
        raw = pool.map(make_level, [(l, []) for l in range(1, 51)], chunksize=1)
    raw.sort()
    levels, report = [], []
    seen = set()
    for l, w, h, b, sol in raw:
        assert json.dumps(b) not in seen
        seen.add(json.dumps(b))
        par = len(sol)
        three = int(math.ceil(1.5 * par)) + 2
        two = int(math.ceil(2.5 * par)) + 4
        coins = 15 + 2 * l + (50 if l % 10 == 0 else 0) + (150 if l == 50 else 0)
        obj = "%s: solve the %dx%d slide puzzle (best possible: %d moves)" % (tier(l), w, h, par)
        levels.append({"level": l, "tier": tier(l), "objective": obj,
                       "params": {"cols": w, "rows": h, "tiles": b, "par": par, "solution": sol},
                       "stars": {"three_moves": three, "two_moves": two},
                       "rewards": {"first_clear_coins": coins}, "unlock": {"requires_level": l - 1}})
        report.append((l, w, h, par, three, two))
    return {"schema": 1, "game": "slide", "level_count": 50, "levels": levels}, report

if __name__ == "__main__":
    data, report = build()
    out = os.path.join(HERE, "..", "data", "levels", "slide.json")
    with open(out, "w", newline="\n") as f:
        json.dump(data, f, indent=1); f.write("\n")
    print("wrote", os.path.normpath(out), len(data["levels"]), "levels")
    for l, w, h, par, three, two in report:
        print("%2d  %dx%d  target %2d  par %2d  3 stars <= %3d  2 stars <= %3d" % (l, w, h, target(l), par, three, two))
