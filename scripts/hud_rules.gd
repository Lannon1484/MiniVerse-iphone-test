extends RefCounted
# Phase 48: pure rules for the in-game HUD (no UI): which live stats each game shows and how they read.

# Games that expose a `goal` value next to `score`.
const GOAL_GAMES := ["hopper", "rhythm", "dodge", "fruit", "bubble", "runner", "gems", "pulse", "clock", "lift"]
const MOVE_GAMES := ["sort", "dots", "slide", "lights", "pipes", "glide", "swap", "mirror", "runes", "trail", "blocks", "golf", "sprites", "rally", "maze", "herd", "pyramid", "blend", "bridges", "dice"]


# Up to three stats per game: {"label", "prop", "kind"} (kind: int, time, goal, pair with "prop2").
static func stat_defs(game_id: String) -> Array:
    var score := {"label": "SCORE", "prop": "score", "kind": "int"}
    var moves := {"label": "MOVES", "prop": "moves", "kind": "int"}
    if MOVE_GAMES.has(game_id):
        return [moves]
    match game_id:
        "merge":
            return [score, moves]
        "stack":
            return [score]
        "snake":
            # The level goal counts stars, not points.
            return [score, {"label": "STARS", "prop": "eaten", "prop2": "goal", "kind": "pair"}]
        "memory":
            return [score, moves]
        "forge":
            return [score, {"label": "STRIKES", "prop": "strikes_done", "prop2": "strikes_required", "kind": "pair"}]
        "fast":
            return [score, {"label": "TIME", "prop": "time_left", "kind": "time"}]
        "whack":
            return [score, {"label": "COMBO", "prop": "combo", "kind": "int"}]
    match game_id:
        "mender", "sorter", "flash", "bricks", "guard", "lane":
            return [score, {"label": "GOAL", "prop": "goal", "kind": "goal"}, {"label": "LIVES", "prop": "lives", "kind": "int"}]
        "claw":
            return [score, {"label": "GOAL", "prop": "goal", "kind": "goal"}, {"label": "DROPS", "prop": "drops_left", "kind": "int"}]
        "bumper":
            return [score, {"label": "GOAL", "prop": "goal", "kind": "goal"}, {"label": "BALLS", "prop": "balls_left", "kind": "int"}]
        "orbit", "cove":
            return [score, {"label": "GOAL", "prop": "goal", "kind": "goal"}, {"label": "SHOTS", "prop": "shots_left", "kind": "int"}]
        "slicer":
            return [score, {"label": "GOAL", "prop": "goal", "kind": "goal"}, {"label": "TIME", "prop": "time_left", "kind": "time"}]
        "echo":
            return [{"label": "ROUND", "prop": "round_now", "prop2": "rounds", "kind": "pair"}, {"label": "LIVES", "prop": "lives", "kind": "int"}]
        "flood":
            return [{"label": "MOVES", "prop": "moves", "prop2": "move_limit", "kind": "pair"}]
    if GOAL_GAMES.has(game_id):
        return [score, {"label": "GOAL", "prop": "goal", "kind": "goal"}]
    return [score]


static func value_text(kind: String, value, value2 = null) -> String:
    match kind:
        "time":
            return "%d s" % int(ceil(maxf(float(value), 0.0)))
        "goal":
            return "—" if int(value) <= 0 else str(int(value))
        "pair":
            return "%d / %d" % [int(value), int(value2)] if int(value2) > 0 else str(int(value))
    return str(int(value))


static func level_line(level: int, best: int) -> String:
    return "LEVEL %d  •  BEST %d" % [level, best]


# The pause menu buttons in order.
static func pause_actions() -> Array:
    return ["resume", "help", "restart", "quit"]
