"""Simulator for the sliding Number Merge rules (mirrors scripts/number_merge.gd). Used by gen_merge_levels.py."""
import random
N = 4
_memo = {}
def slide_line(line):
    """Slide one line toward index 0. -1 = stone. Returns (new_line, gain)."""
    r = _memo.get(line)
    if r is not None: return r
    out = []; gain = 0; seg = []
    def flush():
        nonlocal gain
        vals = [v for v in seg if v]
        res = []; i = 0
        while i < len(vals):
            if i + 1 < len(vals) and vals[i] == vals[i + 1]:
                res.append(vals[i] * 2); gain += vals[i] * 2; i += 2
            else:
                res.append(vals[i]); i += 1
        out.extend(res + [0] * (len(seg) - len(res)))
        seg.clear()
    for v in line:
        if v == -1:
            flush(); out.append(-1)
        else:
            seg.append(v)
    flush()
    r = (tuple(out), gain)
    _memo[line] = r
    return r
IDX = {
 'L': [[(y * N + x) for x in range(N)] for y in range(N)],
 'R': [[(y * N + x) for x in range(N - 1, -1, -1)] for y in range(N)],
 'U': [[(y * N + x) for y in range(N)] for x in range(N)],
 'D': [[(y * N + x) for y in range(N - 1, -1, -1)] for x in range(N)],
}
def move(b, d):
    nb = list(b); gain = 0
    for line in IDX[d]:
        new, g = slide_line(tuple(b[i] for i in line))
        gain += g
        for i, v in zip(line, new): nb[i] = v
    return nb, gain, nb != b
W = [[15,14,13,12],[8,9,10,11],[7,6,5,4],[0,1,2,3]]
WF = [W[y][x] for y in range(N) for x in range(N)]
def heur(b):
    e = sum(1 for v in b if v == 0)
    s = 0.0
    for i, v in enumerate(b):
        if v > 0: s += v * (4 ** (WF[i] / 4.0))
    return s + e * 40
def valid_moves(b):
    out = []
    for d in 'LRUD':
        nb, g, ch = move(b, d)
        if ch: out.append((d, nb, g))
    return out
def spawn(b, rng, p4):
    em = [i for i, v in enumerate(b) if v == 0]
    if not em: return
    b[rng.choice(em)] = 4 if rng.random() < p4 else 2
def new_game(rng, stones, tiles, p4):
    b = [0] * 16
    for i in rng.sample(range(16), stones): b[i] = -1
    for _ in range(tiles): spawn(b, rng, p4)
    return b
def play(rng, target, p4, stones, tiles, undos, eps, limit=0, cap=700):
    """One game. Returns (moves to reach target, why) or (None, why). stones/limit are unused (0) in the shipped levels."""
    b = new_game(rng, stones, tiles, p4); score = 0; moves = 0
    prev = None; banned = None
    while True:
        vm = valid_moves(b)
        if not vm:
            if undos > 0 and prev is not None:
                undos -= 1; b, score, moves, banned = prev[0][:], prev[1], prev[2], prev[3]; prev = None
                continue
            return None, 'locked'
        cand = [m for m in vm if m[0] != banned] or vm
        if rng.random() < eps: d, nb, g = rng.choice(cand)
        else: d, nb, g = max(cand, key=lambda m: heur(m[1]) + m[2] * 0.5)
        prev = (b[:], score, moves, d)
        banned = None
        b = nb; score += g; moves += 1
        spawn(b, rng, p4)
        if score >= target: return moves, 'win'
        if limit and moves >= limit: return None, 'moves'
        if moves >= cap: return None, 'cap'
