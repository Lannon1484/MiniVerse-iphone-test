"""Bubble Burst rules and player model (the player model is an ASSUMPTION, not measured on real players).

Rules copied from scripts/bubble_burst.gd: 7 columns x 9 rows, row 0 is the ceiling. A shot in a lane lands directly below the
lowest bubble of that lane (row 0 when the lane is empty). A group of 3+ touching bubbles (4 directions) of the landing colour
pops: 15 points per bubble + 5 for every bubble above 3. Bubbles no longer connected to the ceiling fall: +10 each. The next
colour is chosen at random from the colours still on the board (at random from all colours when the board is empty).
The round ends at the 3-star score, when the shots run out, or when the bottom row is occupied after a shot.
New in the level version: every push_every shots a new random row appears at the ceiling and pushes the board down one row.

Simulated players (both always know the colour they are about to shoot, but not the colour after it):
  good:    plays the lane with the best result (points now), tie-break: lowest stack.
  average: 35% of shots go to a random open lane; otherwise plays for the biggest group only (ignores falling bubbles),
           tie-break: random.
"""
import random
COLS, ROWS = 7, 9

def empty_board():
    return [[-1] * COLS for _ in range(ROWS)]

def lowest(board, col):
    for r in range(ROWS - 1, -1, -1):
        if board[r][col] >= 0:
            return r
    return -1

def landing_row(board, col):
    r = lowest(board, col) + 1
    return r if r < ROWS else None

def connected(board, r, c, kind):
    seen = set(); stack = [(r, c)]
    while stack:
        y, x = stack.pop()
        if (y, x) in seen or y < 0 or y >= ROWS or x < 0 or x >= COLS or board[y][x] != kind:
            continue
        seen.add((y, x))
        stack += [(y, x + 1), (y, x - 1), (y + 1, x), (y - 1, x)]
    return seen

def drop_floating(board):
    seen = set(); stack = [(0, c) for c in range(COLS) if board[0][c] >= 0]
    while stack:
        y, x = stack.pop()
        if (y, x) in seen or y < 0 or y >= ROWS or x < 0 or x >= COLS or board[y][x] < 0:
            continue
        seen.add((y, x))
        stack += [(y, x + 1), (y, x - 1), (y + 1, x), (y - 1, x)]
    pts = 0
    for y in range(ROWS):
        for x in range(COLS):
            if board[y][x] >= 0 and (y, x) not in seen:
                board[y][x] = -1; pts += 10
    return pts

def shoot(board, col, color):
    """mutates board, returns (points, popped)"""
    r = landing_row(board, col)
    board[r][col] = color
    group = connected(board, r, col, color)
    if len(group) >= 3:
        for y, x in group: board[y][x] = -1
        pts = len(group) * 15 + max(0, len(group) - 3) * 5
        pts += drop_floating(board)
        return pts, True
    return 0, False

def copy(board): return [row[:] for row in board]

def bottom_occupied(board): return any(board[ROWS - 1][c] >= 0 for c in range(COLS))

def next_color(board, colors, rng):
    avail = sorted({v for row in board for v in row if v >= 0})
    if not avail: return rng.randrange(colors)
    return rng.choice(avail)

def push_row(board, colors, rng):
    board.pop()
    board.insert(0, [rng.randrange(colors) for _ in range(COLS)])

def height(board):
    return max([lowest(board, c) for c in range(COLS)] + [-1])

def choose(board, color, model, rng):
    lanes = [c for c in range(COLS) if landing_row(board, c) is not None]
    if not lanes: return None
    if model == "avg" and rng.random() < 0.35:
        return rng.choice(lanes)
    best, best_key = [], None
    for c in lanes:
        if model == "good":
            b = copy(board); pts, popped = shoot(b, c, color)
            key = (pts, -height(b))
        else:
            r = landing_row(board, c)
            n = len(connected(board_with(board, r, c, color), r, c, color))
            key = (n if n >= 3 else 0,)
        if best_key is None or key > best_key:
            best, best_key = [c], key
        elif key == best_key:
            best.append(c)
    return rng.choice(best) if model == "avg" else best[0]

def board_with(board, r, c, color):
    b = copy(board); b[r][c] = color; return b

def play(layout, p, model, rng):
    """layout: list of start rows. returns score at the end of the round."""
    board = empty_board()
    for i, row in enumerate(layout): board[i] = list(row)
    score = 0; shots = p["shots"]; taken = 0
    nxt = next_color(board, p["colors"], rng)
    while True:
        c = choose(board, nxt, model, rng)
        if c is None: break
        pts, _ = shoot(board, c, nxt)
        score += pts; shots -= 1; taken += 1
        if p["push_every"] and taken % p["push_every"] == 0 and shots > 0:
            if bottom_occupied(board): break
            push_row(board, p["colors"], rng)
        nxt = next_color(board, p["colors"], rng)
        if score >= p["three_score"] or shots <= 0 or bottom_occupied(board):
            break
    return score

def samples(layout, p, model, runs, seed):
    rng = random.Random(seed)
    return [play(layout, p, model, rng) for _ in range(runs)]
