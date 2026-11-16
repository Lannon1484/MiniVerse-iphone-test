#!/usr/bin/env python3
"""Phase 54: checks data/levels/{bricks,sprites,rally,guard}.json with the Python ports in gen_levels_batch_f.py.
Run from the project folder:  python3 tools/check_batch_f.py
The Godot validators (scripts/games/*_rules.gd, run by LevelData.validate) are the real check; this catches mistakes earlier."""
import json, math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_levels_batch_f as g

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
bad = []

def load(name):
    d = json.load(open(os.path.join(ROOT, "data", "levels", name + ".json")))
    assert d["schema"] == 1 and d["game"] == name and d["level_count"] == 50 and len(d["levels"]) == 50
    return d["levels"]

def fail(tag, msg): bad.append("%s: %s" % (tag, msg))

# Bounce Bricks
prev = {"speed": 0.0, "pw": 999.0, "lives": 9}
for lv in load("bricks"):
    n = lv["level"]; p = lv["params"]; tag = "bricks L%d" % n
    assert lv["unlock"]["requires_level"] == n - 1
    if not 6 <= len(p["bricks"]) <= 56: fail(tag, "brick count")
    seen = set()
    for b in p["bricks"]:
        if not (0 <= b[0] < p["cols"] and 0 <= b[1] < 10 and 1 <= b[2] <= 3 and 10 <= b[3] <= 60): fail(tag, "brick %s" % b)
        if (b[0], b[1]) in seen: fail(tag, "duplicate square")
        seen.add((b[0], b[1]))
    if p["speed"] < prev["speed"] or p["pw"] > prev["pw"] or p["lives"] > prev["lives"]: fail(tag, "difficulty fell")
    prev = {"speed": p["speed"], "pw": p["pw"], "lives": p["lives"]}
    best = sum(b[3] for b in p["bricks"]); goal = lv["goal_score"]; st = lv["stars"]
    if not (goal > 0 and goal <= int(best * 0.85) and goal <= st["two_score"] < st["three_score"] <= best): fail(tag, "goal/stars")
    res = g.bb_bot(p)
    if res["score"] < st["three_score"]: fail(tag, "bot %d below three-star %d" % (res["score"], st["three_score"]))

# Star Guard
prev = {"raiders": 6, "lives": 9}
for lv in load("guard"):
    n = lv["level"]; p = lv["params"]; tag = "guard L%d" % n
    en = p["enemies"]; raiders = sum(1 for e in en if e["f"] == 0); friends = len(en) - raiders
    last = -1.0
    for e in en:
        if e["t"] < last or not (24 <= e["x"] <= 336 and 30 <= e["speed"] <= 170 and 1 <= e["hp"] <= 3): fail(tag, "object %s" % e)
        last = e["t"]
        if e["f"] == 0 and not 10 <= e["v"] <= 60: fail(tag, "value")
    if raiders < 6 or friends * 3 > raiders or raiders < prev["raiders"] or p["lives"] > prev["lives"]: fail(tag, "counts")
    prev = {"raiders": raiders, "lives": p["lives"]}
    best = sum(e["v"] for e in en); goal = lv["goal_score"]; st = lv["stars"]
    if not (goal > 0 and goal <= int(best * 0.85) and goal <= st["two_score"] < st["three_score"] <= best): fail(tag, "goal/stars")
    res = g.sg_bot(p)
    if res["score"] < st["three_score"]: fail(tag, "bot %d below three-star %d" % (res["score"], st["three_score"]))

# Sling Sprites
cnt = 0
for lv in load("sprites"):
    n = lv["level"]; p = lv["params"]; tag = "sprites L%d" % n
    if g.ss_replay(p["gems"], p["walls"], p["solution"]) != p["par"]: fail(tag, "solution does not pop every gem at par")
    if len(p["solution"]) != p["par"] or p["max_shots"] != p["par"] + 3: fail(tag, "par/max_shots")
    if lv["stars"] != {"three_moves": p["par"], "two_moves": p["par"] + 2}: fail(tag, "stars")
    if len(p["gems"]) < cnt: fail(tag, "gems fell")
    cnt = len(p["gems"])
    for gm in p["gems"]:
        if not (70 <= gm[0] <= 340 and 24 <= gm[1] <= 420): fail(tag, "gem outside")

# Ricochet Rally
cnt = 0; assist = 3
for lv in load("rally"):
    n = lv["level"]; p = lv["params"]; tag = "rally L%d" % n
    if g.rr_replay(p["start"], p["walls"], p["gems"], p["bounces"], p["solution"]) != p["par"]: fail(tag, "solution does not collect every gem at par")
    if len(p["solution"]) != p["par"] or p["max_shots"] != p["par"] + 2: fail(tag, "par/max_shots")
    if lv["stars"] != {"three_moves": p["par"], "two_moves": p["par"] + 1}: fail(tag, "stars")
    if len(p["gems"]) < cnt or p["assist"] > assist: fail(tag, "gems fell or assist grew")
    cnt = len(p["gems"]); assist = p["assist"]
    for s in p["solution"]:
        if s[1] >= 0: fail(tag, "shot does not point up")

if bad:
    print("\n".join(bad)); sys.exit(1)
print("CHECK_BATCH_F_OK  (bricks, guard, sprites, rally: 200 levels)")
