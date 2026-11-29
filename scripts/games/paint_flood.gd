extends "res://scripts/games/mini_base.gd"
# Phase 50: Paint Flood. Pick a colour to repaint the corner region. Make the whole board one colour within the move limit.
const Rules = preload("res://scripts/games/paint_flood_rules.gd")
const FOOTER := 36.0          # space for the counters below the board
const PALETTE := [Color("#ff6b8a"), Color("#4fb8ff"), Color("#ffd166"), Color("#7ee08a"), Color("#c49bff"), Color("#ff9a3d")]

var cols := 5
var rows := 5
var colors := 3
var par := 0
var move_limit := 0
var start_grid: Array = []
var grid_cells: Array = []
var solution: Array = []
var buttons: Array = []
var reset_button: Button
var clock := 0.0

func start_game() -> void:
    game_id = "flood"
    _load_level()
    cols = int(params.get("cols", 5))
    rows = int(params.get("rows", 5))
    colors = clampi(int(params.get("colors", 3)), 2, PALETTE.size())
    solution = []
    for v in params.get("solution", []):
        solution.append(int(v))
    start_grid = []
    var given = params.get("grid", [])
    if typeof(given) == TYPE_ARRAY and (given as Array).size() == cols * rows:
        for v in given:
            start_grid.append(int(v))
        par = int(params.get("par", solution.size()))
        move_limit = int(params.get("limit", par + 2))
    else:
        # No level data: a 3x3 board that takes two moves.
        cols = 3
        rows = 3
        colors = 3
        start_grid = [0, 1, 1, 0, 1, 2, 0, 0, 2]
        solution = [1, 2]
        par = 2
        move_limit = 4
    grid_cells = start_grid.duplicate()
    _build_frame("PAINT FLOOD", "", 440.0)
    field.draw_cb = _draw_field
    field.input_cb = _on_input
    var bar := HBoxContainer.new()
    bar.add_theme_constant_override("separation", 8)
    root_box.add_child(bar)
    for c in range(colors):
        var b := Button.new()
        b.custom_minimum_size = Vector2(0, 64)
        b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        var normal := StyleBoxFlat.new()
        normal.bg_color = PALETTE[c]
        normal.set_corner_radius_all(14)
        b.add_theme_stylebox_override("normal", normal)
        var hover: StyleBoxFlat = normal.duplicate()
        hover.bg_color = (PALETTE[c] as Color).lightened(0.2)
        b.add_theme_stylebox_override("hover", hover)
        b.add_theme_stylebox_override("pressed", hover)
        b.pressed.connect(pick_color.bind(c))
        bar.add_child(b)
        buttons.append(b)
    reset_button = Button.new()
    reset_button.text = "RESET"
    reset_button.custom_minimum_size = Vector2(0, 52)
    reset_button.pressed.connect(reset_board)
    root_box.add_child(reset_button)
    _update_hint()
    running = true

func _update_hint() -> void:
    if is_instance_valid(hint_label):
        hint_label.text = "Level %d: pick a colour to flood the top-left region. Fill the board in %d moves or fewer (par %d)." % [difficulty_level, move_limit, par]

func _process(delta: float) -> void:
    clock += delta
    _redraw()

func _layout() -> Dictionary:
    var s: Vector2 = field.size if is_instance_valid(field) else Vector2.ZERO
    if s.x < 60.0 or s.y < 60.0:
        s = Vector2(520.0, 440.0)
    var cell: float = minf(minf((s.x - 24.0) / float(cols), (s.y - 14.0 - FOOTER) / float(rows)), 80.0)
    return {"cell": cell, "origin": Vector2((s.x - cell * float(cols)) * 0.5, (s.y - FOOTER - cell * float(rows)) * 0.5)}

func _on_input(event: InputEvent) -> void:
    var p: Vector2 = _tap_position(event)
    if p.x < 0.0:
        return
    var lay: Dictionary = _layout()
    var cell: float = lay["cell"]
    var o: Vector2 = lay["origin"]
    if p.x < o.x or p.y < o.y:
        return
    var x: int = floori((p.x - o.x) / cell)
    var y: int = floori((p.y - o.y) / cell)
    if x >= 0 and y >= 0 and x < cols and y < rows:
        pick_color(int(grid_cells[y * cols + x]))

# Floods the painted region with colour c. Returns true when it used a move.
func pick_color(c: int) -> bool:
    if not running or c < 0 or c >= colors:
        return false
    if not Rules.flood(grid_cells, cols, rows, c):
        return false
    moves += 1
    gameplay_sound.emit("connect")
    if Rules.is_solved(grid_cells):
        _finish(true)
    elif moves >= move_limit:
        _finish(false)
    return true

func reset_board() -> void:
    if not running:
        return
    grid_cells = start_grid.duplicate()
    moves = 0
    gameplay_sound.emit("oops")

func _finish(won: bool) -> void:
    running = false
    var points: int = maxi(25, 500 - maxi(0, moves - par) * 15) if won else 25
    finished.emit("flood", points, {"won": won, "completed": won, "moves": moves, "par": par, "undos_used": 0})

func _draw_field(f: Control) -> void:
    var lay: Dictionary = _layout()
    var cell: float = lay["cell"]
    var o: Vector2 = lay["origin"]
    var painted: Array = Rules.region(grid_cells, cols, rows)
    for i in range(cols * rows):
        var x: int = i % cols
        var y: int = floori(float(i) / float(cols))
        var rect := Rect2(o + Vector2(float(x), float(y)) * cell, Vector2(cell, cell))
        f.draw_rect(rect.grow(-1.5), PALETTE[int(grid_cells[i]) % PALETTE.size()])
    var mark := Rect2(o + Vector2(6, 6), Vector2(cell * 0.3, cell * 0.3))
    f.draw_rect(mark, Color(1, 1, 1, 0.8))
    f.draw_rect(Rect2(o, Vector2(cell * float(cols), cell * float(rows))), Color(1, 1, 1, 0.35), false, 3.0)
    _status(Vector2(f.size.x * 0.5, f.size.y - 8.0), "MOVES %d / %d     PAINTED %d / %d" % [moves, move_limit, painted.size(), cols * rows], 20, Color("#e8ecff"), 480.0)
