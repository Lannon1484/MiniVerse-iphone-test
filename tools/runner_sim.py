"""Rune Runner simulator and player model (the player model is an ASSUMPTION, not measured on real players).

Rules copied from scripts/rune_runner.gd: 3 lanes, objects fall from y = -0.07 and are resolved when they cross y = 0.84:
a rune in the player's lane gives 12 points (golden rune gold_value), a hazard in the player's lane ends the run. Objects in
other lanes pass by. Score = rune points + whole seconds survived (level version). The round ends after round_length seconds.

Spawn rule (mirrored in the game): every max(spawn_min, spawn_start - t * spawn_decay) s something appears. During the first
3 s it is a single rune. Otherwise with chance wall_chance it is a WALL: hazards in two lanes, the third lane (the free lane,
at most 1 lane away from the previous wall's free lane) holds a rune with chance 0.7. Otherwise it is a single object in a
random lane: a hazard with chance hazard_chance, else a rune (golden with chance gold_chance).

Simulated player: sees an object `delay` s after it appears, plans the best lane for every object it can see in the next
`horizon` s (so that it collects runes and never stands in a hazard lane, given that one lane change takes `step` s), and
changes at most one lane per `step` s. Each planned lane change fails (missed tap) with chance `miss`; a planning step is
skipped with chance `lapse`.
  average: delay 0.35 s, step 0.20 s, horizon 1.6 s, miss 4%, lapse 8%
  good:    delay 0.15 s, step 0.11 s, horizon 3.0 s, miss 0.5%, lapse 1%
"""
import random

DT = 1.0 / 30.0
Y0, HITY = -0.07, 0.84
AVG = dict(delay=0.35, step=0.20, horizon=1.6, miss=0.04, lapse=0.08)
GOOD = dict(delay=0.15, step=0.11, horizon=3.0, miss=0.005, lapse=0.01)

class Spawner:
    def __init__(self, p, rng):
        self.p = p; self.rng = rng; self.last_free = 1

    def spawn(self, t):
        p, rng = self.p, self.rng
        out = []
        if t < 3.0:
            return [("rune", rng.randrange(3), 12)]
        if rng.random() < p["wall_chance"]:
            cands = [l for l in range(3) if abs(l - self.last_free) <= 1]
            free = rng.choice(cands)
            for l in range(3):
                if l != free: out.append(("hazard", l, 0))
            if rng.random() < 0.7:
                out.append(("rune", free, p["gold_value"] if rng.random() < p["gold_chance"] else 12))
            self.last_free = free
            return out
        lane = rng.randrange(3)
        if rng.random() < p["hazard_chance"]:
            return [("hazard", lane, 0)]
        return [("rune", lane, p["gold_value"] if rng.random() < p["gold_chance"] else 12)]

def best_lane(lane, events, step):
    """events: list of (t, kind, lane, value) sorted by t. Returns the lane to be in at the first event, or lane if none."""
    if not events: return lane
    NEG = -1e9
    # dp over events: dp[l] = (value, first_lane)
    prev_t = 0.0
    dp = {lane: (0.0, None)}
    i = 0
    while i < len(events):
        t = events[i][0]
        group = []
        while i < len(events) and abs(events[i][0] - t) < 0.02:
            group.append(events[i]); i += 1
        nd = {}
        for l in range(3):
            gain = 0.0; dead = False
            for _, kind, el, val in group:
                if el == l:
                    if kind == "hazard": dead = True
                    else: gain += val
            if dead: continue
            best = None
            for pl, (v, first) in dp.items():
                if l == pl or abs(l - pl) * step <= t - prev_t - 0.02:
                    cand = v + gain - 0.01 * abs(l - pl)
                    f = first if first is not None else l
                    if best is None or cand > best[0]:
                        best = (cand, f)
            if best is not None: nd[l] = best
        if not nd:
            # unavoidable: ignore this group and keep the old plan
            continue
        dp = nd; prev_t = t
    best = max(dp.items(), key=lambda kv: kv[1][0])
    return best[1][1] if best[1][1] is not None else lane

def play(p, model, rng):
    sp = Spawner(p, rng)
    objs = []                         # dicts: lane, y, kind, value, age
    t = 0.0; lane = 1; score = 0; spawn = 1.0; last_move = -9.0
    while t < p["round_length"]:
        t += DT
        spawn -= DT
        if spawn <= 0.0:
            for kind, l, val in sp.spawn(t):
                objs.append({"lane": l, "y": Y0, "kind": kind, "val": val, "age": 0.0, "hit": False})
            spawn = max(p["spawn_min"], p["spawn_start"] - t * p["spawn_decay"])
        speed = p["speed_start"] + t * p["speed_gain"]
        i = len(objs) - 1
        while i >= 0:
            o = objs[i]
            o["age"] += DT
            o["y"] += speed * DT
            if o["y"] >= HITY and not o["hit"]:
                o["hit"] = True
                if o["lane"] == lane:
                    if o["kind"] == "hazard":
                        return score + int(t), t
                    score += o["val"]
                    objs.pop(i); i -= 1
                    continue
            if o["y"] > 1.12:
                objs.pop(i)
            i -= 1
        if int(t / DT) % 3 == 0 and rng.random() >= model["lapse"] and t - last_move >= model["step"]:
            ev = []
            for o in objs:
                if o["hit"] or o["age"] < model["delay"]: continue
                ta = (HITY - o["y"]) / speed
                if ta > model["horizon"]: continue
                ev.append((ta, o["kind"], o["lane"], o["val"]))
            ev.sort()
            target = best_lane(lane, ev, model["step"])
            if target != lane:
                last_move = t
                if rng.random() >= model["miss"]:
                    lane += 1 if target > lane else -1
    return score + int(p["round_length"]), p["round_length"]

def samples(p, model, runs, seed):
    rng = random.Random(seed)
    return [play(p, model, rng) for _ in range(runs)]

def perfect_mean(p, runs, seed):
    """a flawless player: every rune, no hazard (rune points + seconds)."""
    rng = random.Random(seed); tot = 0.0
    for _ in range(runs):
        sp = Spawner(p, rng); t = 0.0; spawn = 1.0; s = 0
        while t < p["round_length"]:
            t += DT; spawn -= DT
            if spawn <= 0.0:
                for kind, l, val in sp.spawn(t):
                    if kind == "rune": s += val
                spawn = max(p["spawn_min"], p["spawn_start"] - t * p["spawn_decay"])
        tot += s + p["round_length"]
    return tot / runs
