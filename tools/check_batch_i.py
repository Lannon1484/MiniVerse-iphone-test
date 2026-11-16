#!/usr/bin/env python3
"""Phase 57: checks data/levels/{pyramid,blend,bridges,dice}.json with the Python ports in gen_levels_batch_i.py.
Run from the project folder:  python3 tools/check_batch_i.py"""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_levels_batch_i as g
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
bad = []
def load(name):
    d = json.load(open(os.path.join(ROOT, "data", "levels", name + ".json")))
    assert d["schema"] == 1 and d["game"] == name and d["level_count"] == 50 and len(d["levels"]) == 50
    return d["levels"]
def fail(tag, msg): bad.append("%s: %s" % (tag, msg))
def stars(tag, lv, par):
    if lv["stars"]["three_moves"] != par or lv["stars"]["two_moves"] < par: fail(tag, "stars")
    if lv["unlock"]["requires_level"] != lv["level"] - 1: fail(tag, "unlock")
prev = 0
for lv in load("pyramid"):
    p = lv["params"]; tag = "pyramid L%d" % lv["level"]
    if g.pp_replay(p) != p["par"] or len(p["solution"]) != p["par"]: fail(tag, "solution")
    if len(p["cards"]) != p["rows"] * (p["rows"] + 1) // 2 or not all(1 <= c <= 13 for c in p["cards"]): fail(tag, "cards")
    if p["rows"] < prev: fail(tag, "shrank")
    prev = p["rows"]; stars(tag, lv, p["par"])
prev = 0
for lv in load("blend"):
    p = lv["params"]; tag = "blend L%d" % lv["level"]
    if g.cb_replay(p) != p["par"] or p["par"] != len(p["row"]) - len(p["target"]) or len(p["target"]) < 2: fail(tag, "solution")
    if len(p["row"]) < prev or not all(1 <= c <= 7 for c in p["row"] + p["target"]): fail(tag, "row")
    prev = len(p["row"]); stars(tag, lv, p["par"])
prev = 0
for lv in load("bridges"):
    p = lv["params"]; tag = "bridges L%d" % lv["level"]
    if g.nb_replay(p) != p["par"] or p["par"] * 2 != sum(i[2] for i in p["islands"]): fail(tag, "solution")
    if len(p["islands"]) < prev: fail(tag, "fewer islands")
    prev = len(p["islands"]); stars(tag, lv, p["par"])
prev = 0
for lv in load("dice"):
    p = lv["params"]; tag = "dice L%d" % lv["level"]
    if g.dq_replay(p) != p["par"] or len(p["solution"]) != p["par"] or p["par"] < 4: fail(tag, "solution")
    best = g.dq_bfs(p["cols"], p["rows"], set(p["walls"]), {t[0]: t[1] for t in p["tiles"]}, p["start"], p["exit"])
    if best is None or len(best) != p["par"]: fail(tag, "par is not the shortest route")
    if p["cols"] * p["rows"] < prev: fail(tag, "shrank")
    prev = p["cols"] * p["rows"]; stars(tag, lv, p["par"])
if bad: print("\n".join(bad)); sys.exit(1)
print("CHECK_BATCH_I_OK  (pyramid, blend, bridges, dice: 200 levels)")
