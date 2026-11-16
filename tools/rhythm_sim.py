"""Rhythm Rush chart maker and player model (the player model is an ASSUMPTION, not measured on real players).

Scoring is the game's own: a hit gives 100 (perfect: tap within perfect_window of the note) or 60 (within hit_window),
plus 3 x min(combo, 25); a miss resets the combo.

Simulated player: for every note the tap time is off by a random error (normal, sigma ms) around a small constant bias
(players tap a little late). The error grows when notes come fast (short gap since the previous note), when the lane
changes a lot, and for the second note of a chord (two notes at the same moment).
average: sigma 85 ms, bias 25 ms.   good: sigma 50 ms, bias 10 ms.
"""
import random

def chart_stats(chart, beat_interval):
    """chart: list of [beat, lane] sorted by beat. Returns the perfect-run score."""
    total, combo = 0, 0
    for _ in chart:
        combo += 1
        total += 100 + 3 * min(combo, 25)
    return total

def play(chart, p, sigma, bias, rng):
    score = combo = hits = 0
    prev_t, prev_lane = None, None
    for beat, lane in chart:
        t = beat * p["beat_interval"]
        gap = 1.0 if prev_t is None else t - prev_t
        jump = 0 if prev_lane is None else abs(lane - prev_lane)
        f = 1.0 + 0.8 * max(0.0, 0.7 - gap) + 0.10 * jump
        e = rng.gauss(bias, sigma * f)
        a = abs(e)
        if a <= p["hit_window"]:
            hits += 1
            combo += 1
            score += (100 if a < p["perfect_window"] else 60) + 3 * min(combo, 25)
        else:
            combo = 0
        prev_t, prev_lane = t, lane
    return score

def rates(chart, p, goal, three, sigma, bias, runs, seed):
    rng = random.Random(seed)
    win = tri = 0
    for _ in range(runs):
        s = play(chart, p, sigma / 1000.0, bias / 1000.0, rng)
        if s >= goal: win += 1
        if s >= three: tri += 1
    return win / float(runs), tri / float(runs)

def make_chart(p, level, rng):
    """Chart as [[beat, lane], ...] for the level's knobs. Same-lane notes are kept at least 1.8 x hit_window apart."""
    lanes = p["lanes"]
    min_same = 1.8 * p["hit_window"] / p["beat_interval"]        # in beats
    chart = []
    last_in_lane = {}
    lane = 0
    prev_lane = -1
    beat = 0.0
    n = 0
    while n < p["note_total"]:
        if level == 1:
            lane_choice = n % 2
        elif level == 2:
            lane_choice = (n // 2) % 2
        else:
            lane_choice = None
        # choose a lane within max_jump of the previous one
        options = list(range(lanes))
        if lane_choice is None:
            if prev_lane >= 0:
                options = [x for x in options if abs(x - prev_lane) <= p["max_jump"]]
            options = [x for x in options if beat - last_in_lane.get(x, -99.0) >= min_same - 1e-9]
            if not options:
                beat += 0.5
                continue
            lane = rng.choice(options)
        else:
            lane = lane_choice
        chart.append([round(beat, 3), lane]); last_in_lane[lane] = beat; prev_lane = lane; n += 1
        # chord: a second note at the same moment in another lane
        if lanes >= 3 and rng.random() < p["chord_chance"]:
            others = [x for x in range(lanes) if x != lane and beat - last_in_lane.get(x, -99.0) >= min_same - 1e-9]
            if others:
                l2 = rng.choice(others)
                chart.append([round(beat, 3), l2]); last_in_lane[l2] = beat
        # next slot: usually one beat later, sometimes a half beat (syncopation)
        beat += 0.5 if rng.random() < p["offbeat_chance"] else 1.0
    return chart
