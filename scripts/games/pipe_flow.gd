extends "res://scripts/games/mini_base.gd"
# Phase 49: Pipe Flow. Tap a tile to turn it a quarter turn. Get water from the golden source to every tile.
const Rules = preload("res://scripts/games/pipe_flow_rules.gd")
const DIRS := {1: Vector2(0, -1), 2: Vector2(1, 0), 4: Vector2(0, 1), 8: Vector2(-1, 0)}

var cols := 3
var rows := 3
var source := 0
var par := 0
var tiles: Array = []
var start_tiles: Array = []
var solution: Array = []
var target_tiles: Array = []
var locked: Array = []
var wet: Array = []
var hints_used := 0
var hint_cell := -1
var hint_time := 0.0
var clock := 0.0
var hint_button: Button
var reset_button: Button

func start_game() -> void:
    game_id = "pipes"
    _load_level()
    cols = int(params.get("cols", 3))
    rows = int(params.get("rows", 3))
    source = int(params.get("source", 0))
    var given = params.get("tiles", [])
    start_tiles = []
    solution = []
    locked = []
    if typeof(given) == TYPE_ARRAY and (given as Array).size() == cols * rows:
        for v in given:
            start_tiles.append(int(v))
        for v in params.get("solution", []):
            solution.append(int(v))
        for v in params.get("locked", []):
            locked.append(int(v))
    if start_tiles.is_empty() or solution.size() != start_tiles.size():
        # No level data: a board of crosses is already connected, so the first tap finishes it.
        cols = 3
        rows = 3
        source = 4
        start_tiles = []
        solution = []
        for i in range(9):
            start_tiles.append(15)
            solution.append(0)
    par = int(params.get("par", 0))
    if par <= 0:
        par = 0
        for c in solution:
            par += int(c)
    target_tiles = Rules.apply_clicks(start_tiles, solution)
    tiles = start_tiles.duplicate()
    wet = Rules.lit(tiles, cols, rows, source)
    _build_frame("PIPE FLOW", "", 520.0)
    field.draw_cb = _draw_field
    field.input_cb = _on_input
    var bar := HBoxContainer.new()
    bar.add_theme_constant_override("separation", 12)
    root_box.add_child(bar)
    hint_button = Button.new()
    hint_button.text = "HINT"
    hint_button.custom_minimum_size = Vector2(0, 56)
    hint_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    hint_button.pressed.connect(show_hint)
    bar.add_child(hint_button)
    reset_button = Button.new()
    reset_button.text = "RESET"
    reset_button.custom_minimum_size = Vector2(0, 56)
    reset_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    reset_button.pressed.connect(reset_board)
    bar.add_child(reset_button)
    _update_hint()
    running = true

func _update_hint() -> void:
    if is_instance_valid(hint_label):
        var text: String = "Level %d: tap tiles to turn them until water from the golden well reaches every tile. PAR %d turns." % [difficulty_level, par]
        if not locked.is_empty():
            text += " Pinned tiles cannot turn."
        hint_label.text = text

func _process(delta: float) -> void:
    clock += delta
    hint_time = maxf(0.0, hint_time - delta)
    _redraw()

func _layout() -> Dictionary:
    var s: Vector2 = field.size if is_instance_valid(field) else Vector2.ZERO
    if s.x < 60.0 or s.y < 60.0:
        s = Vector2(520.0, 520.0)
    var cell: float = minf(minf((s.x - 16.0) / float(cols), (s.y - 16.0) / float(rows)), 120.0)
    var origin := Vector2((s.x - cell * float(cols)) * 0.5, (s.y - cell * float(rows)) * 0.5)
    return {"cell": cell, "origin": origin}

func _cell_at(p: Vector2) -> int:
    var lay: Dictionary = _layout()
    var cell: float = lay["cell"]
    var o: Vector2 = lay["origin"]
    var x: int = floori((p.x - o.x) / cell)
    var y: int = floori((p.y - o.y) / cell)
    if p.x < o.x or p.y < o.y or x < 0 or y < 0 or x >= cols or y >= rows:
        return -1
    return y * cols + x

func _on_input(event: InputEvent) -> void:
    var p: Vector2 = _tap_position(event)
    if p.x < 0.0:
        return
    var idx: int = _cell_at(p)
    if idx >= 0:
        turn_tile(idx)

# Turns tile `idx` once. Returns true when this turn connected every tile. Pinned tiles do not turn.
func turn_tile(idx: int) -> bool:
    if not running or idx < 0 or idx >= tiles.size() or locked.has(idx):
        return false
    tiles[idx] = Rules.rotate_mask(int(tiles[idx]))
    moves += 1
    hint_time = 0.0
    wet = Rules.lit(tiles, cols, rows, source)
    gameplay_sound.emit("connect")
    if Rules.is_solved(tiles, cols, rows, source):
        _finish()
        return true
    return false

func show_hint() -> void:
    if not running:
        return
    for i in range(tiles.size()):
        if int(tiles[i]) != int(target_tiles[i]) and not locked.has(i):
            hint_cell = i
            hint_time = 3.0
            hints_used += 1
            gameplay_sound.emit("collect")
            return

func reset_board() -> void:
    if not running:
        return
    tiles = start_tiles.duplicate()
    wet = Rules.lit(tiles, cols, rows, source)
    moves = 0
    hint_time = 0.0
    gameplay_sound.emit("oops")

func _finish() -> void:
    running = false
    var points: int = maxi(25, 500 - maxi(0, moves - par) * 6)
    # "undos_used" is the key LevelData looks at for "no help" third stars; here it counts hints.
    finished.emit("pipes", points, {"won": true, "completed": true, "moves": moves, "par": par, "undos_used": hints_used})

func _draw_field(f: Control) -> void:
    var lay: Dictionary = _layout()
    var cell: float = lay["cell"]
    var o: Vector2 = lay["origin"]
    for i in range(tiles.size()):
        var x: int = i % cols
        var y: int = floori(float(i) / float(cols))
        var rect := Rect2(o + Vector2(float(x) * cell, float(y) * cell) + Vector2(2, 2), Vector2(cell - 4.0, cell - 4.0))
        var is_wet: bool = bool(wet[i])
        f.draw_rect(rect, Color("#2c2166") if is_wet else Color("#1a1445"))
        f.draw_rect(rect, Color("#6a5aa8") if not is_wet else Color("#35d6ff"), false, 2.0)
        var c: Vector2 = rect.position + rect.size * 0.5
        var width: float = cell * 0.2
        var m: int = int(tiles[i])
        var pipe_color: Color = Color("#5fd8ff") if is_wet else Color("#b07a4a")
        var edge_color: Color = Color("#1f6a9a") if is_wet else Color("#4a3020")
        for bit in [1, 2, 4, 8]:
            if (m & bit) != 0:
                var end: Vector2 = c + (DIRS[bit] as Vector2) * (cell * 0.5 - 2.0)
                f.draw_line(c, end, edge_color, width + 6.0)
        f.draw_circle(c, width * 0.5 + 3.0, edge_color)
        for bit in [1, 2, 4, 8]:
            if (m & bit) != 0:
                var end2: Vector2 = c + (DIRS[bit] as Vector2) * (cell * 0.5 - 2.0)
                f.draw_line(c, end2, pipe_color, width)
        f.draw_circle(c, width * 0.5 + 1.0, pipe_color)
        if i == source:
            f.draw_arc(c, width * 1.15, 0.0, TAU, 28, Color("#ffd24a"), 4.0, true)
            f.draw_circle(c, width * 0.42, Color("#ffd24a"))
        if locked.has(i):
            for corner in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
                f.draw_circle(c + (corner as Vector2) * cell * 0.36, 3.0, Color("#c9c2e8"))
        if i == hint_cell and hint_time > 0.0:
            var pulse: float = 0.5 + 0.5 * sin(clock * 9.0)
            f.draw_rect(rect.grow(-2.0 - pulse * 2.0), Color("#ffd24a"), false, 4.0)
