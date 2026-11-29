extends "res://scripts/games/mini_base.gd"
# Phase 50: Echo Tiles. Watch the tiles light up, then repeat the sequence. Each round adds one more tile.
const Rules = preload("res://scripts/games/echo_tiles_rules.gd")
const PALETTE := [Color("#ff79b2"), Color("#6ee7ff"), Color("#ffd166"), Color("#9bf08a"), Color("#c49bff"), Color("#ff9a3d"), Color("#4fb8ff"), Color("#f4f4a0"), Color("#ff6b6b")]

var tile_count := 4
var cols := 2
var rows := 2
var rounds := 3
var sequence: Array = []
var show_time := 0.6
var gap := 0.3
var lives := 3
var reverse := false
var round_now := 1
var input_pos := 0
var mistakes := 0
var rounds_cleared := 0
var phase := "intro"
var phase_time := 0.0
var lit := -1
var lit_time := 0.0
var clock := 0.0
var status_text := ""

func start_game() -> void:
    game_id = "echo"
    _load_level()
    tile_count = int(params.get("tiles", 4))
    cols = int(params.get("cols", 2))
    rows = int(params.get("rows", 2))
    rounds = int(params.get("rounds", 3))
    show_time = float(params.get("show_time", show_time))
    gap = float(params.get("gap", gap))
    lives = int(params.get("lives", lives))
    reverse = int(params.get("reverse", 0)) == 1
    sequence = []
    for v in params.get("sequence", []):
        sequence.append(int(v))
    if sequence.size() != rounds or sequence.is_empty():
        # No level data: a short fixed pattern.
        tile_count = 4
        cols = 2
        rows = 2
        sequence = [0, 1, 3]
        rounds = 3
    _build_frame("ECHO TILES", "Level %d: watch the tiles, then repeat the sequence%s. %d lives." % [difficulty_level, " in REVERSE ORDER (last tile first)" if reverse else "", lives], 520.0)
    field.draw_cb = _draw_field
    field.input_cb = _on_input
    _start_show()
    running = true

func _start_show() -> void:
    phase = "intro"
    phase_time = 0.0
    lit = -1
    status_text = "WATCH"

func _process(delta: float) -> void:
    clock += delta
    if running:
        step(delta)
    _redraw()

func step(delta: float) -> void:
    if not running:
        return
    lit_time = maxf(0.0, lit_time - delta)
    if phase == "intro":
        phase_time += delta
        if phase_time >= 0.7:
            phase = "show"
            phase_time = 0.0
    elif phase == "show":
        phase_time += delta
        var slot: float = show_time + gap
        var idx: int = floori(phase_time / slot)
        if idx >= round_now:
            begin_input()
        else:
            lit = int(sequence[idx]) if (phase_time - float(idx) * slot) < show_time else -1
    elif phase == "input" and lit_time <= 0.0:
        lit = -1

func begin_input() -> void:
    phase = "input"
    input_pos = 0
    lit = -1
    status_text = "YOUR TURN (reverse)" if reverse else "YOUR TURN"

func _layout() -> Dictionary:
    var s: Vector2 = field.size if is_instance_valid(field) else Vector2.ZERO
    if s.x < 100.0 or s.y < 100.0:
        s = Vector2(520.0, 520.0)
    var cell: float = minf((s.x - 20.0) / float(cols), (s.y - 80.0) / float(rows))
    cell = minf(cell, 170.0)
    return {"cell": cell, "origin": Vector2((s.x - cell * float(cols)) * 0.5, 60.0 + (s.y - 80.0 - cell * float(rows)) * 0.5)}

func _on_input(event: InputEvent) -> void:
    var p: Vector2 = _tap_position(event)
    if p.x < 0.0:
        return
    var lay: Dictionary = _layout()
    var cell: float = lay["cell"]
    var o: Vector2 = lay["origin"]
    var x: int = floori((p.x - o.x) / cell)
    var y: int = floori((p.y - o.y) / cell)
    if p.x >= o.x and p.y >= o.y and x >= 0 and y >= 0 and x < cols and y < rows:
        press_tile(y * cols + x)

# The player presses a tile. Returns "ok", "wrong" or "" when it is not the player's turn.
func press_tile(i: int) -> String:
    if not running or phase != "input" or i < 0 or i >= tile_count:
        return ""
    lit = i
    lit_time = 0.25
    if i == Rules.expected(sequence, round_now, input_pos, reverse):
        input_pos += 1
        gameplay_sound.emit("collect")
        if input_pos >= round_now:
            rounds_cleared += 1
            if round_now >= rounds:
                _finish(true)
            else:
                round_now += 1
                _start_show()
        return "ok"
    lives -= 1
    mistakes += 1
    moves = mistakes
    gameplay_sound.emit("oops")
    if lives <= 0:
        _finish(false)
    else:
        _start_show()
    return "wrong"

func _finish(won: bool) -> void:
    running = false
    phase = "done"
    score = maxi(25, rounds_cleared * 40 + maxi(0, lives) * 30)
    finished.emit("echo", score, {"won": won, "completed": won, "moves": mistakes, "rounds": rounds_cleared, "undos_used": 0})

func _draw_field(f: Control) -> void:
    var lay: Dictionary = _layout()
    var cell: float = lay["cell"]
    var o: Vector2 = lay["origin"]
    _status(Vector2(f.size.x * 0.5, 34.0), status_text, 26, Color("#fef08a"), 360.0)
    for i in range(tile_count):
        var x: int = i % cols
        var y: int = floori(float(i) / float(cols))
        var rect := Rect2(o + Vector2(float(x) * cell, float(y) * cell) + Vector2(6, 6), Vector2(cell - 12.0, cell - 12.0))
        var base: Color = PALETTE[i % PALETTE.size()]
        var on: bool = lit == i
        f.draw_rect(rect.grow(6.0 if on else 0.0), Color(base.r, base.g, base.b, 0.35) if on else Color(0, 0, 0, 0))
        f.draw_rect(rect, base if on else base.darkened(0.62))
        f.draw_rect(rect, base.lightened(0.3) if on else base.darkened(0.3), false, 4.0)
    _status(Vector2(f.size.x * 0.5, f.size.y - 14.0), "ROUND %d / %d     LIVES %d" % [round_now, rounds, lives], 20, Color("#e8ecff"), 400.0)
