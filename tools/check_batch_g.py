#!/usr/bin/env python3
"""Phase 55: checks data/levels/{maze,herd,lane,bumper}.json with the Python ports in gen_levels_batch_g.py.
Run from the project folder:  python3 tools/check_batch_g.py
The Godot validators (scripts/games/*_rules.gd, run by LevelData.validate) are the real check; this catches mistakes earlier."""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_levels_batch_g as g

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
bad = []

def load(name):
    d = json.load(open(os.path.join(ROOT, "data", "levels", name + ".json")))
    assert d["schema"] == 1 and d["game"] == name and d["level_count"] == 50 and len(d["levels"]) == 50
    return d["levels"]

def fail(tag, msg): bad.append("%s: %s" % (tag, msg))

prev = (0, 0)
for lv in load("maze"):
    n = lv["level"]; p = lv["params"]; tag = "maze L%d" % n
    assert lv["unlock"]["requires_level"] == n - 1
    c = p["cols"]; w = p["walls"]
    for i in range(c * p["rows"]):
        x, y = i % c, i // c
        if x + 1 < c and bool(w[i] & g.E) != bool(w[i + 1] & g.W): fail(tag, "wall mismatch")
        if y + 1 < p["rows"] and bool(w[i] & g.S) != bool(w[i + c] & g.N): fail(tag, "wall mismatch")
    if g.tm_replay(p, p["solution"]) != p["par"] or len(p["solution"]) != p["par"]: fail(tag, "solution")
    if g.tm_solve(c, p["rows"], w, p["start"], p["exit"], p["treasures"]) is None or len(g.tm_solve(c, p["rows"], w, p["start"], p["exit"], p["treasures"])) != p["par"]: fail(tag, "par is not shortest")
    if lv["stars"]["three_moves"] != p["par"] or lv["stars"]["two_moves"] < p["par"]: fail(tag, "stars")
    cur = (c * p["rows"], len(p["treasures"]))
    if cur[0] < prev[0] or cur[1] < prev[1]: fail(tag, "got easier")
    prev = cur

prev = 0
for lv in load("herd"):
    n = lv["level"]; p = lv["params"]; tag = "herd L%d" % n
    if g.hh_replay(p, p["solution"]) != p["par"] or len(p["solution"]) != p["par"]: fail(tag, "solution")
    if len(p["sheep"]) != len(p["pens"]) or len(p["sheep"]) < prev: fail(tag, "sheep/pens")
    prev = len(p["sheep"])
    if set(p["sheep"]) == set(p["pens"]): fail(tag, "already solved")
    if lv["stars"]["three_moves"] != p["par"]: fail(tag, "stars")

prev = 0
for lv in load("lane"):
    n = lv["level"]; p = lv["params"]; tag = "lane L%d" % n
    res = g.ld_bot(p); total = sum(e["v"] for e in p["enemies"])
    if res["done"] != "cleared": fail(tag, "bot lost")
    if lv["goal_score"] > int(total * 0.85) or lv["goal_score"] > lv["stars"]["two_score"] or lv["stars"]["three_score"] > res["score"]: fail(tag, "goal/stars %d %d %d %d" % (lv["goal_score"], lv["stars"]["three_score"], res["score"], total))
    ts = [e["t"] for e in p["enemies"]]
    if ts != sorted(ts) or len(ts) < prev: fail(tag, "order/count")
    prev = len(ts)

prevb = 9
for lv in load("bumper"):
    n = lv["level"]; p = lv["params"]; tag = "bumper L%d" % n
    tot = g.bu_plan_total(p["bumpers"], p["plan"])
    if tot != p["best"]: fail(tag, "plan total %d vs %d" % (tot, p["best"]))
    if lv["goal_score"] > int(tot * 0.85) or lv["stars"]["three_score"] > tot or lv["stars"]["three_score"] <= lv["stars"]["two_score"]: fail(tag, "goal/stars")
    if p["balls"] > prevb: fail(tag, "balls rose")
    prevb = p["balls"]

if bad:
    print("\n".join(bad)); sys.exit(1)
print("CHECK_BATCH_G_OK  (maze, herd, lane, bumper: 200 levels)")
