"""Neon Snake player model (an ASSUMPTION, not measured on real players).

A simulated player always knows a safe shortest route to the star. What goes wrong is TIMING:
  - every turn needs a key press; the first press comes `reaction` seconds after the star appears (lognormal around mu),
    each further press comes about 0.17 s after the one before;
  - a press is only in time if it arrives before the snake reaches the corner; if late, the snake overshoots by the
    number of cells it moved meanwhile (it may crash unless a reflex turn saves it), then the player has already reacted, so the corrective turn is immediate;
  - each press has a small chance of a mis-swipe (one wrong sideways move).
Long snakes make the player careless about boxing themselves in (chance grows with length). mu = 0.30 s models an average player, 0.20 s a good player. Obstacles are only ever in the way of the route; the model does not
get 'confused' by them beyond the longer routes they cause.
"""
import math, random
from collections import deque

G = 15
DIRS = [(1, 0), (-1, 0), (0, 1), (0, -1)]
START = [(6, 7), (5, 7), (4, 7)]
START_DIR = (1, 0)

def points(n):
    return sum(10 + min(k, 20) for k in range(1, n + 1))

def step_time(p, eaten):
    return max(p["step_min"], p["step_start"] - eaten * p["speed_gain"])

def free_neighbors(c, stones):
    for d in DIRS:
        n = (c[0] + d[0], c[1] + d[1])
        if 0 <= n[0] < G and 0 <= n[1] < G and n not in stones:
            yield n

def plan(snake, stones, food, direction):
    """Shortest route head->food, time-aware about the tail leaving, fewer turns preferred. Returns list of dirs or None."""
    head = snake[0]
    L = len(snake)
    idx = {c: i for i, c in enumerate(snake)}
    best = {}
    q = deque()
    q.append((head, direction, 0, None))
    parent = {(head, direction): None}
    seen_cell = {head: 0}
    while q:
        cell, d, t, _ = q.popleft()
        if cell == food:
            path = []
            key = (cell, d)
            while parent[key] is not None:
                pk = parent[key]
                path.append(key[1])
                key = pk
            path.reverse()
            return path
        order = [d] + [x for x in DIRS if x != d and x != (-d[0], -d[1])]
        for nd in order:
            n = (cell[0] + nd[0], cell[1] + nd[1])
            if not (0 <= n[0] < G and 0 <= n[1] < G) or n in stones:
                continue
            tt = t + 1
            if n in idx and idx[n] < L - tt:
                continue
            key = (n, nd)
            if key in parent:
                continue
            parent[key] = (cell, d)
            q.append((n, nd, tt, None))
    return None

def flood(start, blocked, stones):
    seen = {start}
    q = [start]
    while q:
        c = q.pop()
        for n in free_neighbors(c, stones):
            if n not in seen and n not in blocked:
                seen.add(n)
                q.append(n)
    return len(seen)

def route_safe(snake, path, stones, food):
    body = [snake[0]]
    pos = snake[0]
    for d in path:
        pos = (pos[0] + d[0], pos[1] + d[1])
        body.append(pos)
    new_snake = list(reversed(body)) + [] # head first = last pos
    new_snake = body[::-1] + snake[1:]
    new_snake = new_snake[:len(snake) + 1]
    blocked = set(new_snake[1:])
    return flood(new_snake[0], blocked, stones) >= len(new_snake) + 2

def spawn(snake, stones, rng):
    occ = set(snake)
    open_cells = [(x, y) for y in range(G) for x in range(G) if (x, y) not in occ and (x, y) not in stones]
    return rng.choice(open_cells)

def survival_move(snake, stones, direction):
    best, best_area = None, -1
    for d in DIRS:
        if d == (-direction[0], -direction[1]):
            continue
        n = (snake[0][0] + d[0], snake[0][1] + d[1])
        if not (0 <= n[0] < G and 0 <= n[1] < G) or n in stones or n in snake[:-1]:
            continue
        ns = [n] + snake[:-1]
        area = flood(n, set(ns[1:]), stones) + (0.5 if d == direction else 0)
        if area > best_area:
            best, best_area = d, area
    return best

def lognorm(rng, mu, sigma=0.22):
    return mu * math.exp(rng.gauss(0, sigma) - sigma * sigma / 2)

def play(p, mu, rng, stop_at=None):
    """Returns eaten count when the run ends (crash, or reached stop_at)."""
    stones = set(map(tuple, p["stones"]))
    snake = list(START)
    direction = START_DIR
    eaten = 0
    food = spawn(snake, stones, rng)
    stop_at = stop_at or p["three_eaten"]
    q_mis = 0.012
    ticks = 0
    replan_r = mu * 0.6
    attentive = False
    while ticks < 4000:
        path = plan(snake, stones, food, direction)
        careless = rng.random() < 0.018 * (len(snake) - 3) * (mu / 0.22)
        survive = path is None or (not careless and not route_safe(snake, path, stones, food))
        if survive:
            d = survival_move(snake, stones, direction)
            if d is None:
                return eaten
            moves = [d]
            timing = None
        else:
            moves = path
            timing = True
        step = step_time(p, eaten)
        # turn events: (move index i, key number j)
        prev = direction
        turns = []
        for i, d in enumerate(moves):
            if d != prev:
                turns.append(i)
            prev = d
        r = (0.0 if attentive else lognorm(rng, mu)) if timing else 0.0
        attentive = False
        avail0 = rng.random() * step
        overshoot_at = None   # (move index, extra straight cells)
        mis_at = None
        t_key = r
        for j, i in enumerate(turns):
            if j > 0:
                t_key += lognorm(rng, 0.17, 0.2)
            if timing and rng.random() < q_mis:
                mis_at = i
                break
            avail = avail0 + i * step
            if timing and t_key > avail:
                overshoot_at = (i, int(math.ceil((t_key - avail) / step)))
                break
        seq = []
        replan = False
        if overshoot_at is not None:
            i, m = overshoot_at
            seq = list(moves[:i])
            straight = moves[i - 1] if i > 0 else direction
            seq += [straight] * m
            replan = True
        elif mis_at is not None:
            i = mis_at
            seq = list(moves[:i])
            cur = moves[i - 1] if i > 0 else direction
            sides = [x for x in DIRS if x != cur and x != (-cur[0], -cur[1])]
            seq.append(rng.choice(sides))
            replan = True
        else:
            seq = list(moves)
        for d in seq:
            head = (snake[0][0] + d[0], snake[0][1] + d[1])
            ticks += 1
            eating = head == food
            blen = len(snake) if eating else len(snake) - 1
            lethal = (not (0 <= head[0] < G and 0 <= head[1] < G)) or head in stones or head in snake[:blen]
            if lethal:
                # The player sees the wall coming: a quick reflex turn saves the run if it fits inside ~1.5 cells of travel.
                if timing is not None and lognorm(rng, 0.55 * mu) <= 1.5 * step:
                    d2 = survival_move(snake, stones, direction)
                    if d2 is not None:
                        d = d2
                        head = (snake[0][0] + d[0], snake[0][1] + d[1])
                        eating = head == food
                        blen = len(snake) if eating else len(snake) - 1
                        replan = True
                        lethal = (not (0 <= head[0] < G and 0 <= head[1] < G)) or head in stones or head in snake[:blen]
                if lethal:
                    return eaten
            snake.insert(0, head)
            direction = d
            if eating:
                eaten += 1
                if eaten >= stop_at or len(snake) >= G * G:
                    return eaten
                food = spawn(snake, stones, rng)
                replan = False
                break
            snake.pop()
            step = step_time(p, eaten)
        if replan:
            attentive = True
        if not survive and not replan and not seq:
            return eaten
    return eaten

def rates(p, mu, runs, seed):
    rng = random.Random(seed)
    win = three = 0
    for _ in range(runs):
        e = play(p, mu, rng)
        if e >= p["goal"]:
            win += 1
        if e >= p["three_eaten"]:
            three += 1
    return win / runs, three / runs
