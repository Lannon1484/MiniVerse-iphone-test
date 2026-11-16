"""Fruit Catch simulator and player model (the player model is an ASSUMPTION, not measured on real players).

Game rules copied from scripts/fruit_catch.gd: arena height 440 px, objects fall at speed_start + t * speed_gain px/s, an object
is caught when it is between y 0.86 and 0.97 and within catch_half of the basket. Fruit = 10 points (golden fruit gold_value),
a bomb ends the round (the score so far counts). Round ends after round_length seconds.

Spawn rule (mirrored in the game): every max(spawn_min, spawn_start - t * spawn_decay) s one object appears at a random x
(0.10-0.90). It is a bomb with chance min(bomb_max, bomb_start + t * bomb_ramp); a fruit is golden with chance gold_chance;
with chance sway_chance it swings sideways (amplitude 0.07, 2.2 rad/s).

Simulated player: sees an object `delay` s after it appears (position error xerr), plans a route to the fruit it can still reach
in time without passing a bomb (keeping `margin` extra distance), moves at most `finger` widths per second, and skips a planning
step with chance `lapse`.
  average: delay 0.35 s, finger 2.2 w/s, x error 0.022, margin 0.04, lapse 8%
  good:    delay 0.15 s, finger 4.5 w/s, x error 0.007, margin 0.02, lapse 1%
"""
import math, random

H = 440.0
BAND_A, BAND_B = 0.86, 0.97
LO, HI = 0.09, 0.91
DT = 1.0 / 30.0
SWAY_AMP, SWAY_W = 0.07, 2.2

AVG = dict(delay=0.35, finger=2.2, xerr=0.022, margin=0.04, lapse=0.08)
GOOD = dict(delay=0.15, finger=4.5, xerr=0.007, margin=0.02, lapse=0.01)

def make_object(p, t, rng):
    bomb = rng.random() < min(p["bomb_max"], p["bomb_start"] + t * p["bomb_ramp"])
    gold = (not bomb) and rng.random() < p["gold_chance"]
    sway = rng.random() < p["sway_chance"]
    x = rng.uniform(0.10, 0.90)
    return {"base": x, "x": x, "y": -0.05, "bomb": bomb, "gold": gold, "sway": sway, "phase": rng.uniform(0, 2 * math.pi), "age": 0.0, "ox": None}

def _times(o, speed, gain):
    if o["y"] >= BAND_B:
        return None
    def solve(delta):
        if delta <= 0: return 0.0
        a = 0.5 * gain / H; b = speed / H
        if a < 1e-9: return delta / b
        return (-b + math.sqrt(b * b + 4 * a * delta)) / (2 * a)
    return solve(BAND_A - o["y"]), solve(BAND_B - o["y"])

def _seg_pos(t0, p0, t1, p1, t):
    if t1 <= t0: return p1
    return p0 + (p1 - p0) * min(1.0, max(0.0, (t - t0) / (t1 - t0)))

def _segment_hits(seg, bombs, half0):
    t0, p0, t1, p1 = seg
    for ta, tb, bx, extra in bombs:
        half = half0 + extra
        a = max(ta, t0); b = min(tb, t1)
        if a > b: continue
        pa = _seg_pos(t0, p0, t1, p1, a); pb = _seg_pos(t0, p0, t1, p1, b)
        lo, hi = (pa, pb) if pa <= pb else (pb, pa)
        if hi > bx - half and lo < bx + half:
            return True
    return False

def _move(t0, p0, target, v):
    d = target - p0
    dur = abs(d) / v if v > 0 else 0.0
    return t0 + dur, target

def plan(px, objs, speed, gain, model, catch_half):
    """returns the position to head for now."""
    delay = model["delay"]; v = model["finger"]; margin = model["margin"]
    bombs = []; fruits = []
    for o in objs:
        if o["age"] < delay or o["ox"] is None: continue
        tt = _times(o, speed, gain)
        if tt is None or tt[0] > 2.5: continue
        x = o["ox"]
        if o["bomb"]: bombs.append((tt[0], tt[1], x, SWAY_AMP * 0.6 if o["sway"] else 0.0))
        else: fruits.append((tt[0], tt[1], x, 30 if o["gold"] else 10))
    fruits.sort()
    half = catch_half + margin
    slack = 0.45 * catch_half
    t_cur, p_cur = 0.0, px
    first = None
    for ta, tb, fx, val in fruits:
        goal_p = fx if abs(fx - p_cur) <= slack else (fx - slack if p_cur < fx else fx + slack)
        goal_p = min(HI, max(LO, goal_p))
        t_arr, _ = _move(t_cur, p_cur, goal_p, v)
        if t_arr > tb - 0.02: continue
        seg1 = (t_cur, p_cur, t_arr, goal_p)
        t_hold = max(t_arr, ta)
        seg2 = (t_arr, goal_p, t_hold, goal_p)
        if _segment_hits(seg1, bombs, half) or _segment_hits(seg2, bombs, half): continue
        if first is None: first = goal_p
        t_cur, p_cur = t_hold, goal_p
    if first is not None:
        return first
    # nothing to chase: stay put if safe, else step aside
    if not _segment_hits((0.0, px, 0.0, px), bombs, half) and not any(ta <= 2.5 and abs(px - bx) < half + ex for ta, tb, bx, ex in bombs):
        return px
    cands = {LO, HI, px}
    for ta, tb, bx, ex in bombs:
        cands.add(min(HI, max(LO, bx - half - ex - 0.01))); cands.add(min(HI, max(LO, bx + half + ex + 0.01)))
    for c in sorted(cands, key=lambda c: abs(c - px)):
        t1, _ = _move(0.0, px, c, v)
        if not _segment_hits((0.0, px, t1, c), bombs, half) and not any(abs(c - bx) < half + ex and ta <= 2.5 for ta, tb, bx, ex in bombs if t1 <= tb and ta <= t1 + 5):
            return c
    return px

def play(p, model, rng, perfect=False):
    """returns (score, fruit caught, bombs hit)"""
    objs = []
    t = 0.0; px = 0.5; target = 0.5
    spawn = 0.5; score = 0; fruit = 0
    ch = p["catch_half"]
    decision = 0
    while t < p["round_length"]:
        t += DT
        spawn -= DT
        if spawn <= 0.0:
            objs.append(make_object(p, t, rng))
            spawn = max(p["spawn_min"], p["spawn_start"] - t * p["spawn_decay"])
        speed = p["speed_start"] + t * p["speed_gain"]
        i = len(objs) - 1
        while i >= 0:
            o = objs[i]
            o["age"] += DT
            o["y"] += speed * DT / H
            if o["sway"]:
                o["x"] = o["base"] + SWAY_AMP * math.sin(o["phase"] + t * SWAY_W)
            if o["ox"] is None and o["age"] >= model["delay"]:
                o["ox"] = rng.gauss(0.0, model["xerr"])      # the player's constant position error for this object
            if BAND_A <= o["y"] <= BAND_B and abs(o["x"] - px) < ch:
                if o["bomb"]:
                    return score, fruit, 1
                score += 30 if o["gold"] else 10
                fruit += 1
                objs.pop(i)
            elif o["y"] > 1.08:
                objs.pop(i)
            i -= 1
        decision += 1
        if decision % 7 == 0 and rng.random() >= model["lapse"]:
            view = []
            for o in objs:
                if o["ox"] is None: continue
                g = dict(o)
                g["ox"] = o["x"] + o["ox"]          # where the object is now, plus the player's error (swaying ones are not led)
                view.append(g)
            target = plan(px, view, speed, p["speed_gain"], model, ch)
        d = target - px
        step = model["finger"] * DT
        px = target if abs(d) <= step else px + (step if d > 0 else -step)
        px = min(HI, max(LO, px))
    return score, fruit, 0

def perfect_mean(p, runs, seed):
    """what a flawless player gets on average: every fruit caught, no bomb hit (instant finger, no error)."""
    rng = random.Random(seed)
    tot = 0.0
    for _ in range(runs):
        t = 0.0; spawn = 0.5; s = 0
        while t < p["round_length"]:
            t += DT; spawn -= DT
            if spawn <= 0.0:
                o = make_object(p, t, rng)
                if not o["bomb"]: s += 30 if o["gold"] else 10
                spawn = max(p["spawn_min"], p["spawn_start"] - t * p["spawn_decay"])
        tot += s
    return tot / runs

def samples(p, model, runs, seed):
    rng = random.Random(seed)
    return [play(p, model, rng)[0:3] for _ in range(runs)]
