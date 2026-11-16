#!/usr/bin/env python3
"""Generates data/levels/memory.json (50 Memory Match levels).

Run from the project folder:  python tools/gen_memory_levels.py
Deterministic: the same script always writes the same file.

Calibration model: a "perfect recall, zero preview" player (the strictest fair
player: remembers every card revealed since the last shuffle, ignores the
preview). Move limits are set above that player's 99th percentile, so a limit
is never tighter than perfect play can reliably meet.
"""
import json, math, random, os, sys

SYMBOLS_AVAILABLE = 8          # star, heart, moon, diamond, flower, sun, rocket, cloud
RUNS = 6000

def simulate(pairs, shuffle_k, rng):
    deck = [i // 2 for i in range(pairs * 2)]
    rng.shuffle(deck)
    matched = [False] * len(deck)
    known = set()
    moves = mistakes = 0
    left = pairs
    while left:
        moves += 1
        # a known pair on the board is played immediately
        by_sym = {}
        pair_found = None
        for p in known:
            if matched[p]:
                continue
            s = deck[p]
            if s in by_sym:
                pair_found = (by_sym[s], p); break
            by_sym[s] = p
        if pair_found:
            matched[pair_found[0]] = matched[pair_found[1]] = True
            known -= set(pair_found); left -= 1
            continue
        unknown = [i for i in range(len(deck)) if not matched[i] and i not in known]
        a = rng.choice(unknown)
        match_known = next((p for p in known if not matched[p] and deck[p] == deck[a]), None)
        if match_known is not None:
            matched[a] = matched[match_known] = True
            known.discard(match_known); left -= 1
            continue
        unknown.remove(a)
        b = rng.choice(unknown)
        known.add(a)
        if deck[b] == deck[a]:
            matched[a] = matched[b] = True
            known.discard(a); left -= 1
            continue
        known.add(b)
        mistakes += 1
        if shuffle_k and mistakes % shuffle_k == 0:
            free = [i for i in range(len(deck)) if not matched[i]]
            vals = [deck[i] for i in free]
            rng.shuffle(vals)
            for i, v in zip(free, vals):
                deck[i] = v
            known.clear()
    return moves

_cache = {}
def stats(pairs, shuffle_k):
    key = (pairs, shuffle_k)
    if key not in _cache:
        rng = random.Random(1000 + pairs * 10 + shuffle_k)
        runs = sorted(simulate(pairs, shuffle_k, rng) for _ in range(RUNS))
        pick = lambda q: runs[min(len(runs) - 1, int(q * len(runs)))]
        _cache[key] = {"mean": sum(runs) / len(runs), "p90": pick(0.90), "p99": pick(0.99)}
    return _cache[key]

def tier(level):
    if level <= 5: return "Tutorial"
    if level <= 10: return "Easy"
    if level <= 20: return "Normal"
    if level <= 30: return "Challenging"
    if level <= 40: return "Hard"
    if level <= 49: return "Expert"
    return "Master"

def lerp(a, b, t): return a + (b - a) * t
def span(level, lo, hi): return (level - lo) / float(hi - lo)

def params_for(level):
    # Levels 1-10 reproduce the shipped behaviour exactly.
    pairs = min(8, 2 + level)
    preview = max(2.5, 5.0 - 0.35 * (level - 1))
    flip = 0.75
    shuffle_k = 0
    margin = 0
    time_factor = 0.0
    if level >= 11:
        t = span(level, 11, 50)
        preview = round(lerp(2.5, 1.5, t) * 4) / 4.0          # 2.5s -> 1.5s, 0.25s steps
        flip = round(lerp(0.75, 0.35, t) * 20) / 20.0         # 0.75s -> 0.35s
    # Cards reshuffle (wiping the player's memory) after every k-th mistake.
    # Introduced gently and tightened in clean 5-level blocks.
    if level >= 31:
        shuffle_k = 6 if level <= 36 else 5 if level <= 42 else 4 if level <= 49 else 3
    # Safety margin above the perfect-recall player's 99th percentile.
    margin = 0 if level < 11 else int(round(lerp(10, 3, span(level, 11, 50))))
    time_factor = 0.0 if level < 21 else lerp(3.6, 2.6, span(level, 21, 50))
    return pairs, preview, flip, shuffle_k, margin, time_factor

def build():
    levels = []
    for lv in range(1, 51):
        pairs, preview, flip, k, margin, tf = params_for(lv)
        assert pairs <= SYMBOLS_AVAILABLE
        st = stats(pairs, k)
        move_limit = 0 if lv < 11 else int(math.ceil(st["p99"])) + margin
        if lv <= 10:
            f3, f2 = lerp(1.35, 1.2, span(lv, 1, 10)), lerp(1.6, 1.3, span(lv, 1, 10))
        else:
            f3, f2 = lerp(1.15, 1.0, span(lv, 11, 50)), lerp(1.3, 1.05, span(lv, 11, 50))
        three = max(pairs, int(math.ceil(st["mean"] * f3)))
        two = max(three + 1, int(math.ceil(st["p90"] * f2)))
        if move_limit:
            two = min(two, move_limit)
            three = min(three, two - 1) if two > pairs else three
        time_limit = 0 if tf == 0 else int(math.ceil(move_limit * tf / 5.0) * 5)
        coins = 15 + 2 * lv + (50 if lv % 10 == 0 else 0) + (150 if lv == 50 else 0)
        parts = ["Find all %d pairs" % pairs]
        if move_limit: parts.append("in %d moves" % move_limit)
        if time_limit: parts.append("within %ds" % time_limit)
        obj = " ".join(parts)
        if k: obj += " (cards reshuffle every %d mistakes)" % k
        levels.append({
            "level": lv, "tier": tier(lv), "objective": obj,
            "params": {"pairs": pairs, "preview_seconds": preview, "flip_back_seconds": flip,
                       "move_limit": move_limit, "time_limit_seconds": time_limit,
                       "shuffle_every_mistakes": k},
            "stars": {"three_moves": three, "two_moves": two},
            "rewards": {"first_clear_coins": coins},
            "unlock": {"requires_level": lv - 1}})
    # Self-checks: the ramp must only ever get harder (or stay equal) in each knob.
    for a, b in zip(levels, levels[1:]):
        pa, pb = a["params"], b["params"]
        assert pb["preview_seconds"] <= pa["preview_seconds"] + 1e-9, ("preview", b["level"])
        assert pb["flip_back_seconds"] <= pa["flip_back_seconds"] + 1e-9, ("flip", b["level"])
        assert pb["shuffle_every_mistakes"] == 0 or pa["shuffle_every_mistakes"] == 0 or pb["shuffle_every_mistakes"] <= pa["shuffle_every_mistakes"], ("shuffle", b["level"])
        assert pb["pairs"] >= pa["pairs"], ("pairs", b["level"])
    return {"schema": 1, "game": "memory", "level_count": 50, "levels": levels}

if __name__ == "__main__":
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data", "levels", "memory.json")
    data = build()
    with open(out, "w", newline="\n") as f:
        json.dump(data, f, indent=1)
        f.write("\n")
    print("wrote", os.path.normpath(out), len(data["levels"]), "levels")
    if "--table" in sys.argv:
        for l in data["levels"]:
            p = l["params"]
            print("%2d %-11s pairs=%d prev=%.2f flip=%.2f lim=%2d time=%3d k=%d 3*<=%2d 2*<=%2d coins=%d" % (
                l["level"], l["tier"], p["pairs"], p["preview_seconds"], p["flip_back_seconds"], p["move_limit"],
                p["time_limit_seconds"], p["shuffle_every_mistakes"], l["stars"]["three_moves"], l["stars"]["two_moves"], l["rewards"]["first_clear_coins"]))
