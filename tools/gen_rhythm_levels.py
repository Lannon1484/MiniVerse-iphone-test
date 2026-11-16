#!/usr/bin/env python3
"""Generates data/levels/rhythm.json (50 Rhythm Rush levels).

Run from the project folder:  python tools/gen_rhythm_levels.py [--fast]      (under a minute)
Deterministic (fixed seeds).

Every level stores its whole note chart: [[beat, lane], ...] (beat 1.0 = one beat_interval after the previous full beat).
The game plays note k at 2.6 s + beat x beat_interval. Levels 1 and 2 keep the shipped patterns (left-right, then pairs).
Knobs that rise with the level: tempo (beat_interval 1.12 s down to about 0.45 s), narrower hit and perfect windows, a shorter note
travel time, more notes, 2 -> 3 -> 4 lanes, how far the next note may jump sideways, off-beat notes (half-beat) from level 11,
chords (two notes at the same moment) from level 21.
Clear = score >= goal. The goal is set (but never above 45% of the best score at level 1 rising to 80% at level 50) so that the SIMULATED average player clears it with a chance that falls from 99% (level 1) to 15% (level 50);
3 stars is a higher score that the simulated GOOD player reaches with a chance falling from 85% (level 1) to 30% (level 50).
The melody for a level is still the original five tunes (level 5 and up use the fifth).

PLAYER MODEL (tools/rhythm_sim.py) is an ASSUMPTION, not measured on people (timing error 85 ms average / 50 ms good).
"""
import json, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import rhythm_sim as S

FAST = "--fast" in sys.argv
RUNS = 150 if FAST else 600
AVG = (85.0, 25.0)
GOOD = (50.0, 10.0)

def lerp(a, b, t): return a + (b - a) * t

def tier(level):
    for lo, hi, name in [(1,5,"Tutorial"),(6,10,"Easy"),(11,20,"Normal"),(21,30,"Challenging"),(31,40,"Hard"),(41,49,"Expert"),(50,50,"Master")]:
        if lo <= level <= hi: return name

def knobs(l):
    d = (l - 1) / 49.0
    p = {
        "beat_interval": round(lerp(1.12, 0.40, d ** 0.9), 3),
        "hit_window": round(lerp(0.52, 0.125, d ** 0.8), 3),
        "perfect_window": round(lerp(0.22, 0.055, d ** 0.8), 3),
        "travel_time": round(lerp(2.4, 1.35, d), 2),
        "lanes": 2 if l <= 4 else 3 if l <= 12 else 4,
        "max_jump": 1 if l <= 8 else 2 if l <= 20 else 3,
        "offbeat_chance": 0.0 if l <= 10 else round(lerp(0.05, 0.30, (l - 11) / 39.0), 3),
        "chord_chance": 0.0 if l <= 20 else round(lerp(0.04, 0.16, (l - 21) / 29.0), 3),
        "note_total": int(round(lerp(10, 60, d ** 0.85))),
    }
    return p

WIN_ANCHORS = [(1, 0.99), (10, 0.95), (20, 0.85), (30, 0.70), (40, 0.45), (50, 0.15)]

def anchor(l, pts):
    for (a, va), (b, vb) in zip(pts, pts[1:]):
        if a <= l <= b: return lerp(va, vb, (l - a) / float(b - a))

def quantile_goal(chart, p, win_p, runs, seed, who=AVG):
    """Score that the simulated player `who` (default: average) reaches with probability win_p."""
    rng = random.Random(seed)
    scores = sorted(S.play(chart, p, who[0] / 1000.0, who[1] / 1000.0, rng) for _ in range(runs))
    idx = max(0, min(len(scores) - 1, int((1.0 - win_p) * len(scores))))
    return scores[idx]

def smooth_up(vals):
    """Isotonic regression (pool adjacent violators): the closest series that never falls. Averages out simulation noise and dips."""
    blocks = []                      # [sum, count]
    for v in vals:
        blocks.append([v, 1])
        while len(blocks) > 1 and blocks[-2][0] / blocks[-2][1] > blocks[-1][0] / blocks[-1][1]:
            s2, c2 = blocks.pop()
            blocks[-1][0] += s2
            blocks[-1][1] += c2
    out = []
    for sm, c in blocks:
        out += [sm / c] * c
    return out

def build():
    items = []
    for l in range(1, 51):
        p = knobs(l)
        rng = random.Random(9100 + l)
        chart = S.make_chart(p, l, rng)
        best = S.chart_stats(chart, p["beat_interval"])
        win_p = anchor(l, WIN_ANCHORS)
        g = quantile_goal(chart, p, win_p, 400, 4000 + l) / float(best)
        g = min(g, lerp(0.45, 0.80, (l - 1) / 49.0))       # never ask for more than this share of the best score
        t = quantile_goal(chart, p, lerp(0.85, 0.30, (l - 1) / 49.0), 400, 5000 + l, GOOD) / float(best)
        items.append((p, chart, best, g, t))
    # goals: the SHARE of the best score each level asks for is made to never fall (isotonic fit); 3-star scores are only lightly smoothed
    gs = smooth_up([x[3] for x in items])
    raw_t = [x[4] for x in items]
    ts = [sum(raw_t[max(0, i - 2):i + 3]) / len(raw_t[max(0, i - 2):i + 3]) for i in range(len(raw_t))]     # 5-level moving average (3-star scores may dip slightly)
    levels, report = [], []
    prev_goal = prev_three = 0
    for i, (p, chart, best, _, _) in enumerate(items):
        l = i + 1
        goal = int(round(best * gs[i] / 10.0)) * 10
        three = int(round(best * max(ts[i], gs[i] + 0.06) / 10.0)) * 10
        three = min(three, int(best * 0.97 / 10.0) * 10)
        goal = max(goal, prev_goal)
        three = max(three, goal + 10)
        prev_goal, prev_three = goal, three
        avg = S.rates(chart, p, goal, three, AVG[0], AVG[1], RUNS, l)
        good = S.rates(chart, p, goal, three, GOOD[0], GOOD[1], RUNS, l + 700)
        coins = 15 + 2 * l + (50 if l % 10 == 0 else 0) + (150 if l == 50 else 0)
        extras = []
        if p["offbeat_chance"]: extras.append("off-beat notes")
        if p["chord_chance"]: extras.append("chords")
        obj = "%s: score %d with %d notes on %d lanes%s" % (tier(l), goal, len(chart), p["lanes"], (" (" + ", ".join(extras) + ")") if extras else "")
        params = dict(p)
        params["chart"] = chart
        params["max_score"] = best
        levels.append({"level": l, "tier": tier(l), "objective": obj, "params": params,
                       "goal_score": goal, "stars": {"two_score": goal, "three_score": three},
                       "rewards": {"first_clear_coins": coins}, "unlock": {"requires_level": l - 1}})
        report.append((l, p, len(chart), best, goal, avg, good))
    return {"schema": 1, "game": "rhythm", "level_count": 50, "levels": levels}, report

if __name__ == "__main__":
    data, report = build()
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data", "levels", "rhythm.json")
    with open(out, "w", newline="\n") as f:
        json.dump(data, f, indent=1); f.write("\n")
    print("wrote", os.path.normpath(out), len(data["levels"]), "levels")
    print("lvl notes  max  goal  beat  hitw perf lanes off chord | avg: win 3star | good: win 3star")
    for l, p, n, best, goal, a, g in report:
        print("%2d  %3d %5d %5d  %.2f %.3f %.3f  %d  %.2f %.2f |   %4.0f%% %4.0f%%   |  %4.0f%% %4.0f%%" % (l, n, best, goal, p["beat_interval"], p["hit_window"], p["perfect_window"], p["lanes"], p["offbeat_chance"], p["chord_chance"], a[0]*100, a[1]*100, g[0]*100, g[1]*100))
