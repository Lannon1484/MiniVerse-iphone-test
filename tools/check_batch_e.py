#!/usr/bin/env python3
"""Phase 53: a Python port of the four validate_level() functions (block_fit, orbit_shot, cannon_cove, meadow_golf rules)."""
import json, math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_levels_batch_e as g
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data", "levels")
def load(n): return json.load(open(os.path.join(ROOT, n + ".json")))
errs = []
def E(tag, msg): errs.append(tag + ": " + msg)

def check_common(game, d):
    assert d["game"] == game and len(d["levels"]) == 50
    for i, lv in enumerate(d["levels"], 1):
        assert lv["level"] == i and lv["unlock"]["requires_level"] == i - 1 and lv["rewards"]["first_clear_coins"] >= 0 and lv["objective"].strip()

def blocks():
    d = load("blocks"); check_common("blocks", d); area = 9; cnt = 3
    for lv in d["levels"]:
        n = lv["level"]; tag = "blocks %d" % n; p = lv["params"]; c, r = p["cols"], p["rows"]
        if not (3 <= c <= 7 and 3 <= r <= 7 and c * r >= area): E(tag, "board"); continue
        k = len(p["pieces"])
        if not (3 <= k <= 10 and k >= cnt): E(tag, "pieces")
        grid = [-1] * (c * r)
        for b in p["blocked"]: grid[b] = -2
        tot = 0
        for pc in p["pieces"]:
            cells = pc["cells"]; assert min(a[0] for a in cells) == 0 and min(a[1] for a in cells) == 0
            assert 2 <= len(cells) <= 6 and 0 <= pc["color"] < 6; tot += len(cells)
        if tot != grid.count(-1): E(tag, "cover count")
        used = set()
        for idx, ox, oy in p["solution"]:
            assert idx not in used; used.add(idx)
            for dx, dy in p["pieces"][idx]["cells"]:
                x, y = ox + dx, oy + dy
                if not (0 <= x < c and 0 <= y < r) or grid[y * c + x] != -1: E(tag, "piece does not fit"); break
                grid[y * c + x] = idx
        if -1 in grid: E(tag, "free square left")
        if p["par"] != k or lv["stars"]["three_moves"] != k or lv["stars"]["two_moves"] < k: E(tag, "par/stars")
        area, cnt = c * r, k

def orbit():
    d = load("orbit"); check_common("orbit", d); cnt = 3; mh = 999.0
    for lv in d["levels"]:
        n = lv["level"]; tag = "orbit %d" % n; p = lv["params"]; spin = p["ship_spin"]; tg = p["targets"]
        if not (0.6 <= abs(spin) <= 2.4 and 280 <= p["bolt_speed"] <= 560 and 25 <= p["round_s"] <= 75): E(tag, "params")
        k = len(tg)
        if not (3 <= k <= 18 and k >= cnt): E(tag, "count")
        if not (math.ceil(k * 1.2) <= p["shots"] <= k * 3): E(tag, "shots")
        h = 999.0
        for t in tg:
            if not (95 <= t["r"] <= 168 and 9 <= t["h"] <= 24 and 10 <= t["v"] <= 40 and 0.1 <= abs(t["w"]) <= 2.6): E(tag, "target range")
            if abs(t["w"] - spin) < 0.45: E(tag, "spin gap")
            h = min(h, t["h"])
        if h > mh + 1e-4: E(tag, "bigger targets")
        best = sum(t["v"] for t in tg); goal = lv["goal_score"]; two = lv["stars"]["two_score"]; three = lv["stars"]["three_score"]
        if not (0 < goal <= int(best * 0.85)) or two < goal or three <= two or three > best: E(tag, "goal/stars")
        cnt, mh = k, h

def cove():
    d = load("cove"); check_common("cove", d); cnt = 3; mh = 999.0
    for lv in d["levels"]:
        n = lv["level"]; tag = "cove %d" % n; p = lv["params"]; sh = p["ships"]; rs = p["round_s"]
        if not 25 <= rs <= 75: E(tag, "round")
        k = len(sh)
        if not (3 <= k <= 20 and k >= cnt): E(tag, "count")
        if not (math.ceil(k * 1.2) <= p["shots"] <= k * 3): E(tag, "shots")
        hw = 999.0
        for s in sh:
            if not (0 <= s["lane"] < 3 and s["dir"] in (1.0, -1.0) and 25 <= s["speed"] <= 150 and 18 <= s["hw"] <= 40 and s["t"] >= 0 and 10 <= s["v"] <= 40): E(tag, "ship range")
            if s["t"] + (360 + 2 * s["hw"]) / s["speed"] > rs + 6: E(tag, "crossing too late")
            hw = min(hw, s["hw"])
        if hw > mh + 1e-4: E(tag, "bigger ships")
        best = sum(s["v"] for s in sh); goal = lv["goal_score"]; two = lv["stars"]["two_score"]; three = lv["stars"]["three_score"]
        if not (0 < goal <= int(best * 0.85)) or two < goal or three <= two or three > best: E(tag, "goal/stars")
        cnt, mh = k, hw

def golf():
    d = load("golf"); check_common("golf", d); nw = 0
    for lv in d["levels"]:
        n = lv["level"]; tag = "golf %d" % n; p = lv["params"]; walls, sand = p["walls"], p["sand"]
        if len(walls) > 12 or len(sand) > 4: E(tag, "too many")
        for r in walls + sand:
            if not (r[2] >= 16 and r[3] >= 16 and r[0] >= 0 and r[1] >= 0 and r[0] + r[2] <= 360 and r[1] + r[3] <= 520): E(tag, "rect")
        sx, sy = p["start"]; hx, hy = p["hole"]
        if not (30 <= sx <= 330 and 30 <= sy <= 490 and 30 <= hx <= 330 and 30 <= hy <= 490): E(tag, "edge")
        for r in walls:
            if g.g_rect_dist(sx, sy, r) < 14 or g.g_rect_dist(hx, hy, r) < 27: E(tag, "touches wall")
        par = p["par"]
        if not (1 <= par <= 3 and len(p["solution"]) == par and p["max_strokes"] == par + 6): E(tag, "par")
        for a, pw in p["solution"]:
            if not 10 <= pw <= 100: E(tag, "power")
        got = g.g_replay(p["start"], p["hole"], walls, sand, p["solution"])
        if got != par: E(tag, "replay sinks at %d, wanted %d" % (got, par))
        if lv["stars"]["three_moves"] != par or lv["stars"]["two_moves"] < par: E(tag, "stars")
        if len(walls) < nw: E(tag, "walls fall")
        nw = len(walls)

for f in (blocks, orbit, cove, golf): f()
print("\n".join(errs) if errs else "all four level files pass the ported validators")
sys.exit(1 if errs else 0)
