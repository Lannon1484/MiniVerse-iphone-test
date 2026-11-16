"""Sky Hopper player model (an ASSUMPTION, not measured on real players).

Same physics as scripts/sky_hopper.gd (gravity 1150, jump -525, steering 235 px/s, wrap-around), simulated at 30 steps/second.
The simulated player, at every bounce, picks the highest platform it can reach and steers toward it:
  - `aim` is a random aiming error (px, normal) drawn once per bounce;
  - `lag` is the delay (seconds) with which it sees a MOVING platform, so it aims where the platform was `lag` seconds ago;
  - steering is proportional (it slows down close to the target, like a thumb easing off).
aim 18 px / lag 0.22 s models an average player, aim 9 px / lag 0.10 s a good one. It does not collect stars on purpose
(it only picks up the ones it passes), and it never misjudges the jump height.
"""
import math, random

W, H = 360.0, 610.0
G, JUMP, SPEED = 1150.0, -525.0, 235.0
DT = 1.0 / 30.0
STAR_VALUE_DEFAULT = 25

def reach_px(gap, half):
    """Largest centre-to-centre horizontal distance a jump over `gap` px can cover when landing on the platform edge."""
    disc = JUMP * JUMP - 2.0 * G * gap
    t = (-JUMP + math.sqrt(max(0.0, disc))) / G
    return SPEED * t + half, t

def gen_next(p, plats, rng):
    last = plats[-1]
    gap = p["gap"] + rng.uniform(-p["gap_jitter"], p["gap_jitter"])
    y = last["y"] - gap
    idx = len(plats)
    drift = 0.0 if idx <= 2 else rng.uniform(-p["drift"], p["drift"])
    x = min(285.0, max(75.0, last["base"] + drift))
    kind = 0
    if idx > 2 and last["kind"] != 2:
        r = rng.random()
        if r < p["mover_chance"]: kind = 1
        elif r < p["mover_chance"] + p["crumble_chance"]: kind = 2
    star = rng.random() < p["star_chance"]
    return {"base": x, "x": x, "y": y, "kind": kind, "phase": rng.uniform(0, 6.28), "star": star, "gone": False, "broke_at": -1.0}

def play(p, aim, lag, rng, stop_score):
    plats = [{"base": 180.0, "x": 180.0, "y": 495.0, "kind": 0, "phase": 0.0, "star": False, "gone": False, "broke_at": -1.0}]
    for _ in range(29): plats.append(gen_next(p, plats, rng))
    stars = [i for i, q in enumerate(plats) if q["star"]]
    taken = set()
    x, y = 180.0, 440.0
    vy = JUMP
    highest = y
    camera = 0.0
    t = 0.0
    star_pts = 0
    half = p["half"]
    target = None
    err = 0.0
    frames = 0
    while frames < 6000:
        frames += 1
        t += DT
        while plats[-1]["y"] > camera - 250.0:
            for _ in range(12): plats.append(gen_next(p, plats, rng))
        for q in plats[-60:]:
            pass
        # movers
        for q in plats:
            if q["kind"] == 1 and abs(q["y"] - y) < 400:
                q["x"] = min(285.0, max(75.0, q["base"])) + p["mover_amp"] * math.sin(t * p["mover_w"] + q["phase"])
            if q["kind"] == 2 and q["broke_at"] >= 0 and t - q["broke_at"] > 0.18:
                q["gone"] = True
        # choose a target at the bounce (vy about to be set) or when none
        if target is None:
            best = None
            for q in plats:
                if q["gone"]: continue
                dy = y - q["y"]
                if 25.0 < dy < 112.0 + 7.0:
                    if best is None or q["y"] < best["y"]: best = q
            if best is None:
                for q in plats:
                    if not q["gone"] and 0 < y - q["y"] < 119: best = q; break
            target = best
            err = rng.gauss(0, aim)
        if target is not None:
            # where the player SEES the platform: it was at this place `lag` seconds ago
            if target["kind"] == 1:
                seen = min(285.0, max(75.0, target["base"])) + p["mover_amp"] * math.sin((t - lag) * p["mover_w"] + target["phase"])
            else:
                seen = target["x"]
            dx = (seen + err) - x
            if dx > (W - 16) / 2: dx -= (W - 16)
            if dx < -(W - 16) / 2: dx += (W - 16)
            steer = max(-1.0, min(1.0, dx / 22.0))
        else:
            steer = 0.0
        x += steer * SPEED * DT
        x = 8.0 + ((x - 8.0) % (W - 16.0))
        old = y
        vy += G * DT
        y += vy * DT
        if vy > 0:
            for q in plats:
                if q["gone"]: continue
                if old + 15.0 <= q["y"] <= y + 15.0 and abs(x - q["x"]) < half:
                    y = q["y"] - 15.0
                    vy = JUMP
                    target = None
                    if q["kind"] == 2: q["broke_at"] = t
                    break
        if y < highest: highest = y
        camera = min(camera, y - 260.0)
        for i, q in enumerate(plats):
            if q["star"] and i not in taken and abs(q["y"] - 49.0 - y) < 30 and abs(q["x"] - x) < 30:
                taken.add(i); star_pts += p["star_value"]
        score = int((440.0 - highest) / 6.0) + star_pts
        if score >= stop_score: return score
        if y - camera > H + 60: return score
    return score

def rates(p, aim, lag, runs, seed):
    rng = random.Random(seed)
    win = three = 0
    for _ in range(runs):
        s = play(p, aim, lag, rng, p["three_score"])
        if s >= p["goal"]: win += 1
        if s >= p["three_score"]: three += 1
    return win / float(runs), three / float(runs)
