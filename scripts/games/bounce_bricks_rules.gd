extends RefCounted
# Phase 54: Bounce Bricks rules. A paddle keeps a ball in play while it chips away at a wall of bricks.
# Everything is plain floats with a fixed 1/120 s step and no trigonometry, so the same moves always give the same game.
# tools/gen_levels_batch_f.py has a line-for-line port of step() that the level generator uses to set the goals.
const W := 360.0
const H := 520.0
const BALL_R := 7.0
const PADDLE_Y := 480.0
const PADDLE_H := 10.0
const PADDLE_SPEED := 620.0
const BW := 40.0
const BH := 18.0
const TOP := 56.0
const DT := 1.0 / 120.0
const SERVE_DELAY := 0.6
const MAX_ROWS := 10

static func required_params() -> Array:
    return ["cols", "bricks", "pw", "speed", "lives", "round_s"]

static func brick_x(cols: int, c: int) -> float:
    return (W - float(cols) * BW) * 0.5 + float(c) * BW

static func brick_y(r: int) -> float:
    return TOP + float(r) * BH

static func total_value(bricks: Array) -> int:
    var n := 0
    for b in bricks:
        n += int((b as Array)[3])
    return n

# A fresh game state from a level's params. `target` is where the paddle is heading (the player's finger).
static func new_state(p: Dictionary) -> Dictionary:
    var bricks: Array = []
    for b in p.get("bricks", []):
        bricks.append([int(b[0]), int(b[1]), int(b[2]), int(b[3])])
    return {"bricks": bricks, "cols": int(p.get("cols", 8)), "pw": float(p.get("pw", 30.0)), "speed": float(p.get("speed", 300.0)),
        "lives": int(p.get("lives", 3)), "round_s": float(p.get("round_s", 60.0)), "px": W * 0.5, "target": W * 0.5,
        "x": W * 0.5, "y": PADDLE_Y - BALL_R, "vx": 0.0, "vy": 0.0, "serve": SERVE_DELAY, "serve_dir": 1.0,
        "clock": 0.0, "score": 0, "hits": 0, "done": ""}

# One fixed step. s["done"] becomes "cleared", "lost" or "time" when the round is over.
static func step(s: Dictionary) -> void:
    if str(s["done"]) != "":
        return
    s["clock"] = float(s["clock"]) + DT
    if float(s["clock"]) >= float(s["round_s"]):
        s["done"] = "time"
        return
    var pw: float = float(s["pw"])
    var m: float = PADDLE_SPEED * DT
    var px: float = float(s["px"]) + clampf(float(s["target"]) - float(s["px"]), -m, m)
    s["px"] = clampf(px, pw, W - pw)
    if float(s["serve"]) > 0.0:
        s["serve"] = float(s["serve"]) - DT
        s["x"] = s["px"]
        s["y"] = PADDLE_Y - BALL_R
        if float(s["serve"]) <= 0.0:
            var sp: float = float(s["speed"])
            var sv: float = sp * 0.35 * float(s["serve_dir"])
            s["vx"] = sv
            s["vy"] = -sqrt(sp * sp - sv * sv)
            s["serve_dir"] = -float(s["serve_dir"])
        return
    var x: float = float(s["x"]) + float(s["vx"]) * DT
    var y: float = float(s["y"]) + float(s["vy"]) * DT
    var vx: float = float(s["vx"])
    var vy: float = float(s["vy"])
    if x < BALL_R:
        x = BALL_R
        vx = absf(vx)
    elif x > W - BALL_R:
        x = W - BALL_R
        vx = -absf(vx)
    if y < BALL_R:
        y = BALL_R
        vy = absf(vy)
    var bricks: Array = s["bricks"]
    var cols: int = int(s["cols"])
    for i in range(bricks.size()):
        var b: Array = bricks[i]
        var bx: float = brick_x(cols, int(b[0]))
        var by: float = brick_y(int(b[1]))
        var cx: float = clampf(x, bx, bx + BW)
        var cy: float = clampf(y, by, by + BH)
        var dx: float = x - cx
        var dy: float = y - cy
        if dx * dx + dy * dy >= BALL_R * BALL_R:
            continue
        if x < bx:
            vx = -absf(vx)
        elif x > bx + BW:
            vx = absf(vx)
        elif y < by:
            vy = -absf(vy)
        else:
            vy = absf(vy)
        b[2] = int(b[2]) - 1
        if int(b[2]) <= 0:
            s["score"] = int(s["score"]) + int(b[3])
            bricks.remove_at(i)
        break
    if vy > 0.0 and y + BALL_R >= PADDLE_Y and y - BALL_R <= PADDLE_Y + PADDLE_H and absf(x - float(s["px"])) <= pw + BALL_R:
        var off: float = clampf((x - float(s["px"])) / (pw + BALL_R), -1.0, 1.0)
        var sp2: float = float(s["speed"])
        vx = off * 0.85 * sp2
        vy = -sqrt(sp2 * sp2 - vx * vx)
        y = PADDLE_Y - BALL_R
        s["hits"] = int(s["hits"]) + 1
    s["x"] = x
    s["y"] = y
    s["vx"] = vx
    s["vy"] = vy
    if bricks.is_empty():
        s["done"] = "cleared"
        return
    if y - BALL_R > H:
        s["lives"] = int(s["lives"]) - 1
        if int(s["lives"]) <= 0:
            s["done"] = "lost"
            return
        s["serve"] = SERVE_DELAY
        s["x"] = s["px"]
        s["y"] = PADDLE_Y - BALL_R
        s["vx"] = 0.0
        s["vy"] = 0.0

# Where a perfect player keeps the paddle: under the ball, nudged to one side so the shots vary.
static func bot_target(s: Dictionary) -> float:
    var side: float = 0.55 if int(s["hits"]) % 2 == 0 else -0.55
    return float(s["x"]) + side * float(s["pw"])

static func validate_level(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var p: Dictionary = lv.get("params", {})
    var bricks = p.get("bricks", [])
    var cols: int = int(p.get("cols", 0))
    var pw: float = float(p.get("pw", 0.0))
    var speed: float = float(p.get("speed", 0.0))
    var lives: int = int(p.get("lives", 0))
    var round_s: float = float(p.get("round_s", 0.0))
    if cols < 6 or cols > 8:
        errors.append(tag + ": 6-8 brick columns")
        return
    if pw < 18.0 or pw > 40.0 or speed < 240.0 or speed > 430.0 or lives < 3 or lives > 5 or round_s < 35.0 or round_s > 95.0:
        errors.append(tag + ": paddle, speed, lives or round time out of range")
        return
    if typeof(bricks) != TYPE_ARRAY or (bricks as Array).size() < 6 or (bricks as Array).size() > 56:
        errors.append(tag + ": 6-56 bricks")
        return
    var seen := {}
    for b in bricks:
        if typeof(b) != TYPE_ARRAY or (b as Array).size() != 4:
            errors.append(tag + ": a brick must be [column, row, hits, value]")
            return
        var c: int = int(b[0])
        var r: int = int(b[1])
        var hp: int = int(b[2])
        var v: int = int(b[3])
        if c < 0 or c >= cols or r < 0 or r >= MAX_ROWS or hp < 1 or hp > 3 or v < 10 or v > 60:
            errors.append(tag + ": a brick is outside the wall or has bad hits/value")
            return
        var key: int = r * 100 + c
        if seen.has(key):
            errors.append(tag + ": two bricks share a square")
            return
        seen[key] = true
    if speed < float(state.get("bb_speed", 0.0)) - 0.0001:
        errors.append(tag + ": the ball must never get slower")
    if pw > float(state.get("bb_pw", 999.0)) + 0.0001:
        errors.append(tag + ": the paddle must never get wider")
    if lives > int(state.get("bb_lives", 9)):
        errors.append(tag + ": lives must never rise")
    var best: int = total_value(bricks)
    var goal: int = int(lv.get("goal_score", 0))
    var stars: Dictionary = lv.get("stars", {})
    var two: int = int(stars.get("two_score", -1))
    var three: int = int(stars.get("three_score", -1))
    if goal <= 0 or goal > int(best * 0.85):
        errors.append(tag + ": goal_score must be positive and at most 85 percent of the wall (%d)" % best)
    if two < goal or three <= two or three > best:
        errors.append(tag + ": need goal <= two_score < three_score <= the whole wall")
    state["bb_speed"] = speed
    state["bb_pw"] = pw
    state["bb_lives"] = lives
