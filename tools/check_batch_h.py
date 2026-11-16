#!/usr/bin/env python3
"""Phase 56: checks data/levels/claw.json with the Python port in gen_levels_batch_h.py.
Run from the project folder:  python3 tools/check_batch_h.py"""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_levels_batch_h as g
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
d = json.load(open(os.path.join(ROOT, "data", "levels", "claw.json")))
assert d["schema"] == 1 and d["game"] == "claw" and d["level_count"] == 50 and len(d["levels"]) == 50
bad = []; pg = 99.0; ps = 0.0
for lv in d["levels"]:
    n = lv["level"]; p = lv["params"]; tag = "claw L%d" % n
    assert lv["unlock"]["requires_level"] == n - 1
    tot = g.cg_run(p["prizes"], p["claw_speed"], p["gw"], p["plan"])
    if tot != p["best"]: bad.append("%s: plan scores %d, best %d" % (tag, tot, p["best"]))
    if len(p["plan"]) != p["drops"] or any(x < 0 or x > 1400 for x in p["plan"]): bad.append(tag + ": plan")
    if lv["goal_score"] > int(tot * 0.85) or lv["stars"]["three_score"] > tot or lv["stars"]["three_score"] <= lv["stars"]["two_score"]: bad.append(tag + ": goal/stars")
    if p["gw"] > pg or p["claw_speed"] < ps: bad.append(tag + ": got easier")
    pg = p["gw"]; ps = p["claw_speed"]
if bad: print("\n".join(bad)); sys.exit(1)
print("CHECK_BATCH_H_OK  (claw: 50 levels)")
