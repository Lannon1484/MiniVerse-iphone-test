"""Color Sort rules and a solver (Python mirror of scripts/sort_rules.gd). Used by tools/gen_sort_levels.py.

A tube is a tuple of colour ids from bottom to top, capacity 4. A pour moves the whole run of the top colour from tube a to tube b
(as many units as fit). Legal when a is not empty, b is not full, and b is empty or has the same top colour.
"""
import heapq, random
CAP = 4

def legal(tubes, a, b):
    if a == b or not tubes[a]: return False
    if len(tubes[b]) >= CAP: return False
    return (not tubes[b]) or tubes[b][-1] == tubes[a][-1]

def pour(tubes, a, b):
    t = [list(x) for x in tubes]
    c = t[a][-1]
    while t[a] and t[a][-1] == c and len(t[b]) < CAP:
        t[b].append(t[a].pop())
    return tuple(tuple(x) for x in t)

def solved(tubes):
    return all((not t) or (len(t) == CAP and len(set(t)) == 1) for t in tubes)

def canon(tubes):
    return tuple(sorted(tubes))

def useful(tubes, a, b):
    ta, tb = tubes[a], tubes[b]
    # pouring a uniform tube into an empty tube just moves it around
    if not tb and len(set(ta)) == 1: return False
    # pouring a uniform non-full tube onto a bigger run of the same colour is fine; the reverse is wasteful but legal
    return True

def moves(tubes):
    out = []
    for a in range(len(tubes)):
        if not tubes[a]: continue
        if len(tubes[a]) == CAP and len(set(tubes[a])) == 1: continue      # a finished tube never needs to move
        for b in range(len(tubes)):
            if legal(tubes, a, b) and useful(tubes, a, b):
                out.append((a, b))
    return out

def heuristic(tubes):
    """Optimistic-ish estimate: every unit that sits above a different colour must be poured at least once per run."""
    h = 0
    for t in tubes:
        if not t: continue
        # runs above the bottom run
        runs = 1
        for i in range(1, len(t)):
            if t[i] != t[i - 1]: runs += 1
        h += runs - 1
    return h

def solve(start, node_limit=300000, weight=1.4):
    """Weighted A*. Returns a list of (a, b) pours (a solution, usually near-optimal) or None."""
    start = tuple(tuple(t) for t in start)
    if solved(start): return []
    counter = 0
    heap = [(weight * heuristic(start), 0, counter, start, None)]
    best_g = {canon(start): 0}
    parents = {}
    expanded = 0
    while heap and expanded < node_limit:
        f, g, _, state, _ = heapq.heappop(heap)
        key = canon(state)
        if best_g.get(key, 1e9) < g: continue
        expanded += 1
        for a, b in moves(state):
            nxt = pour(state, a, b)
            nk = canon(nxt)
            ng = g + 1
            if best_g.get(nk, 1e9) <= ng: continue
            best_g[nk] = ng
            parents[nk] = (key, state, (a, b))
            if solved(nxt):
                path = []
                k = nk
                while k in parents:
                    pk, ps, mv = parents[k]
                    path.append((mv, ps))
                    k = pk
                path.reverse()
                # re-express moves against the original tube order by replaying with real indices
                seq = []
                cur = start
                for (mv, ps) in path:
                    # find the move on 'cur' that yields the same canonical state as ps->next
                    a2, b2 = _match(cur, ps, mv)
                    seq.append((a2, b2))
                    cur = pour(cur, a2, b2)
                return seq
            counter += 1
            heapq.heappush(heap, (ng + weight * heuristic(nxt), ng, counter, nxt, None))
    return None

def _match(cur, ps, mv):
    """parents store states in canonical-sorted-equivalent order; map the move onto the real tube indices of `cur`."""
    target = canon(pour(ps, mv[0], mv[1]))
    for a, b in moves(cur):
        if canon(pour(cur, a, b)) == target:
            return a, b
    raise RuntimeError("could not map move")

def reverse_scramble(colors, empty, steps, rng):
    """Start from the solved layout and undo random pours, so the result is always solvable."""
    tubes = [tuple([c] * CAP) for c in range(colors)] + [tuple() for _ in range(empty)]
    tubes = [list(t) for t in tubes]
    done = 0; guard = 0
    while done < steps and guard < steps * 40:
        guard += 1
        src = rng.randrange(len(tubes))                # tube that received the pour (reverse: take units from it)
        if not tubes[src]: continue
        c = tubes[src][-1]
        run = 0
        while run < len(tubes[src]) and tubes[src][-1 - run] == c: run += 1
        k = rng.randint(1, run)
        if k == run and len(tubes[src]) > run: continue   # the forward pour needs the receiving tube's top to be this colour (or empty)
        dst = rng.randrange(len(tubes))
        if dst == src: continue
        if len(tubes[dst]) + k > CAP: continue
        if tubes[dst] and tubes[dst][-1] == c: continue  # the forward pour would have moved those units too
        # do not leave a source whose remaining top equals... (any is fine)
        for _ in range(k): tubes[dst].append(tubes[src].pop())
        done += 1
    return tuple(tuple(t) for t in tubes)
