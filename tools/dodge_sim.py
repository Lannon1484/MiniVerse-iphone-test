"""Neon Dodge simulator and player model (the player model is an ASSUMPTION, not measured on real players).

Game rules copied from scripts/neon_dodge.gd: arena height 460 px, hazards fall at speed_start + t * speed_gain px/s,
the orb sits at y = 0.86 and is hit when a hazard is within 0.048 (y) and 0.072 (x) of it. The run ends on a hit or at
round_length seconds. Score = whole seconds survived.

Spawn rules (mirrored in the game):
  single hazard every max(spawn_min, spawn_start - t * spawn_decay) s; with aim_chance it appears within +-aim_spread of the
  orb's current x, with drift_chance it slides sideways at drift_speed (width per second).
  wave: every wave_interval s a row of 7 hazards across the arena with wave_gap neighbouring slots missing (only 1 missing
  with chance wave_tight); no single
  hazards for 0.8 s before and after a wave.

Simulated player: sees a hazard `delay` seconds after it appears, with a small x perception error, plans a path that keeps
a safety margin to every hazard it knows about, and moves the finger at most `finger` widths per second. Sometimes
skips a planning step (attention lapse).
  average: delay 0.35 s, finger 2.2 w/s, x error 0.022, margin 0.05, lapse 8%
  good:    delay 0.15 s, finger 4.5 w/s, x error 0.007, margin 0.02, lapse 1%
"""
import math, random

H = 460.0
HIT_Y = 0.86
BAND = 0.048
W = 0.072
LO, HI = 0.06, 0.94
SLOT_X = [0.132 + k * (0.868 - 0.132) / 6.0 for k in range(7)]
DT = 1.0 / 30.0

AVG = dict(delay=0.35, finger=2.2, xerr=0.022, margin=0.05, lapse=0.08)
GOOD = dict(delay=0.15, finger=4.5, xerr=0.007, margin=0.02, lapse=0.01)

def spawn_wave(hz, gap, rng, tight=0.0):
    if tight > 0.0 and rng.random() < tight:
        gap = 1
    center = rng.randrange(0, 7 - gap + 1)
    for k in range(7):
        if center <= k < center + gap:
            continue
        hz.append({"x": SLOT_X[k], "y": -0.05, "vx": 0.0, "age": 0.0, "ox": None})

def spawn_single(hz, p, px, rng):
    if rng.random() < p["aim_chance"]:
        x = min(0.91, max(0.09, px + rng.uniform(-p["aim_spread"], p["aim_spread"])))
    else:
        x = rng.uniform(0.09, 0.91)
    vx = 0.0
    if rng.random() < p["drift_chance"]:
        vx = p["drift_speed"] * (1.0 if rng.random() < 0.5 else -1.0)
    hz.append({"x": x, "y": -0.05, "vx": vx, "age": 0.0, "ox": None})

def _times(h, speed, gain):
    """seconds until the hazard enters / leaves the hit band (None if it has passed)."""
    ya, yb = HIT_Y - BAND, HIT_Y + BAND
    if h["y"] >= yb:
        return None
    def solve(delta):
        if delta <= 0: return 0.0
        a = 0.5 * gain / H; b = speed / H
        if a < 1e-9: return delta / b
        return (-b + math.sqrt(b * b + 4 * a * delta)) / (2 * a)
    return solve(ya - h["y"]), solve(yb - h["y"])

def _pos(px, c, v, tau):
    d = c - px
    step = min(abs(d), v * tau)
    return px + (step if d >= 0 else -step)

def _blocks(hz, speed, gain, margin, delay):
    out = []
    for h in hz:
        if h["age"] < delay:
            continue
        tt = _times(h, speed, gain)
        if tt is None or tt[0] > 3.0:
            continue
        ox = h["ox"]
        xa = ox + h["vx"] * tt[0]; xb = ox + h["vx"] * tt[1]
        out.append((tt[0], tt[1], min(xa, xb) - W - margin, max(xa, xb) + W + margin))
    return out

def _ok(px, c, v, blocks):
    for ta, tb, lo, hi in blocks:
        p1 = _pos(px, c, v, ta); p2 = _pos(px, c, v, tb)
        a, b = (p1, p2) if p1 <= p2 else (p2, p1)
        if b > lo and a < hi:
            return False
    return True

def _plan(px, target, v, blocks, blocks_tight):
    """Keep the current target if it is safe, else pick the nearest safe spot. If no spot is safe from every known hazard,
    deal with the hazards that arrive first and ignore the later ones (people dodge one thing at a time)."""
    if _ok(px, target, v, blocks):
        return target
    ordered = sorted(blocks, key=lambda b: b[0])
    for k in range(len(ordered), 0, -1):
        sub = ordered[:k]
        cands = {px, LO, HI}
        for ta, tb, lo, hi in sub:
            cands.add(min(HI, max(LO, lo - 0.004))); cands.add(min(HI, max(LO, hi + 0.004)))
        for c in sorted(cands, key=lambda c: abs(c - px)):
            if _ok(px, c, v, sub):
                return c
    return target

def survive(p, model, rng):
    """returns seconds survived (float, capped at round_length)."""
    hz = []
    t = 0.0
    px = 0.5; target = 0.5
    spawn_clock = 0.4
    wave_clock = p["wave_interval"] if p["wave_interval"] > 0 else 1e9
    decision = 0
    while t < p["round_length"]:
        t += DT
        spawn_clock -= DT; wave_clock -= DT
        if p["wave_interval"] > 0 and wave_clock <= 0.0:
            spawn_wave(hz, int(p["wave_gap"]), rng, p.get("wave_tight", 0.0))
            wave_clock = p["wave_interval"]
            spawn_clock = max(spawn_clock, 0.8)
        elif spawn_clock <= 0.0 and not (p["wave_interval"] > 0 and wave_clock < 0.8):
            spawn_single(hz, p, px, rng)
            spawn_clock = max(p["spawn_min"], p["spawn_start"] - t * p["spawn_decay"])
        speed = p["speed_start"] + t * p["speed_gain"]
        i = len(hz) - 1
        while i >= 0:
            h = hz[i]
            h["y"] += speed * DT / H
            h["x"] += h["vx"] * DT
            h["age"] += DT
            if h["ox"] is None and h["age"] >= model["delay"]:
                h["ox"] = h["x"] + rng.gauss(0.0, model["xerr"])
            if h["y"] > 1.12 or h["x"] < -0.2 or h["x"] > 1.2:
                hz.pop(i)
            elif abs(h["y"] - HIT_Y) < BAND and abs(h["x"] - px) < W:
                return t
            i -= 1
        # the planner uses perceived x of each hazard: ox is the x at the moment it was first seen, corrected for drift since
        decision += 1
        if decision % 5 == 0 and rng.random() >= model["lapse"]:
            for h in hz:
                if h["ox"] is not None and h.get("seen") is None:
                    h["seen"] = h["age"]
            view = []
            for h in hz:
                if h["ox"] is None: continue
                g = dict(h); g["ox"] = h["ox"] + h["vx"] * (h["age"] - model["delay"])
                view.append(g)
            blocks = _blocks(view, speed, p["speed_gain"], model["margin"], model["delay"])
            tight = _blocks(view, speed, p["speed_gain"], 0.0, model["delay"])
            target = _plan(px, target, model["finger"], blocks, tight)
        d = target - px
        step = model["finger"] * DT
        px = target if abs(d) <= step else px + (step if d > 0 else -step)
        px = min(HI, max(LO, px))
    return p["round_length"]

def samples(p, model, runs, seed):
    rng = random.Random(seed)
    return [survive(p, model, rng) for _ in range(runs)]

def rates(times, goal, full):
    n = len(times)
    clear = sum(1 for t in times if int(t) >= goal) / n
    three = sum(1 for t in times if t >= full - 1e-6) / n
    return clear, three
