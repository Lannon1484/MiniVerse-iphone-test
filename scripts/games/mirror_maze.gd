extends "res://scripts/games/mini_base.gd"
# Phase 52: Mirror Maze. Tap a mirror to turn it. Steer the beam of light through every gem.
const Rules = preload("res://scripts/games/mirror_maze_rules.gd")

var cols := 5
var rows := 5
var source := 0
var dir := 1
var orient: Dictionary = {}
var start_orient: Dictionary = {}
var targets: Array = []
var par := 0
var solution: Array = []
var reset_button: Button
var clock := 0.0

func start_game() -> void:
    game_id = "mirror"
    _load_level()
    cols = int(params.get("cols", 5))
    rows = int(params.get("rows", 5))
    source = int(params.get("source", 0))
    dir = int(params.get("dir", 1))
    solution = []
    for v in params.get("solution", []):
        solution.append(int(v))
    targets = []
    for v in params.get("targets", []):
        targets.append(int(v))
    var cells: Array = []
    var starts: Array = []
    for v in params.get("mirror_cells", []):
        cells.append(int(v))
    for v in params.get("mirror_start", []):
        starts.append(int(v))
    if cells.is_empty() or cells.size() != starts.size() or targets.is_empty():
        # No level data: one mirror that bounces the beam down onto the gem.
        cols = 5
        rows = 5
        source = 0
        dir = 1
        cells = [2]
        starts = [0]
        targets = [22]
        solution = [2]
    start_orient = Rules.make_mirrors(cells, starts)
    orient = start_orient.duplicate()
    par = int(params.get("par", solution.size())) if params.has("par") else solution.size()
    _build_frame("MIRROR MAZE", "", 470.0)
    field.draw_cb = _draw_field
    field.input_cb = _on_input
    reset_button = Button.new()
    reset_button.text = "RESET"
    reset_button.custom_minimum_size = Vector2(0, 52)
    reset_button.pressed.connect(reset_board)
    root_box.add_child(reset_button)
    if is_instance_valid(hint_label):
        hint_label.text = "Level %d: tap a mirror to flip it. Make the beam pass through %s. Par %d turns." % [difficulty_level, "the gem" if targets.size() == 1 else "all %d gems" % targets.size(), par]
    running = true

func _process(delta: float) -> void:
    clock += delta
    _redraw()

func _layout() -> Dictionary:
    var s: Vector2 = field.size if is_instance_valid(field) else Vector2.ZERO
    if s.x < 60.0 or s.y < 60.0:
        s = Vector2(520.0, 470.0)
    var cell: float = minf(minf((s.x - 24.0) / float(cols), (s.y - 44.0) / float(rows)), 80.0)
    return {"cell": cell, "origin": Vector2((s.x - cell * float(cols)) * 0.5, (s.y - 28.0 - cell * float(rows)) * 0.5 + 4.0)}

func _center(i: int, lay: Dictionary) -> Vector2:
    var cell: float = lay["cell"]
    var o: Vector2 = lay["origin"]
    return o + Vector2(float(i % cols) + 0.5, floorf(float(i) / float(cols)) + 0.5) * cell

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
        toggle_mirror(y * cols + x)

func lit_cells() -> Array:
    return Rules.trace(cols, rows, orient, source, dir)

# Turns the mirror in `cell`. Returns true when a mirror was turned.
func toggle_mirror(cell: int) -> bool:
    if not running or not orient.has(cell):
        return false
    orient[cell] = 1 - int(orient[cell])
    moves += 1
    gameplay_sound.emit("connect")
    if Rules.lights_all(cols, rows, orient, source, dir, targets):
        _finish()
    return true

func reset_board() -> void:
    if not running:
        return
    orient = start_orient.duplicate()
    moves = 0
    gameplay_sound.emit("oops")

func _finish() -> void:
    running = false
    var points: int = maxi(25, 500 - maxi(0, moves - par) * 15)
    finished.emit("mirror", points, {"won": true, "completed": true, "moves": moves, "par": par, "undos_used": 0})

func _draw_field(f: Control) -> void:
    var lay: Dictionary = _layout()
    var cell: float = lay["cell"]
    var o: Vector2 = lay["origin"]
    for i in range(cols * rows):
        var rect := Rect2(o + Vector2(float(i % cols), floorf(float(i) / float(cols))) * cell, Vector2(cell, cell)).grow(-1.5)
        f.draw_rect(rect, Color(0.08, 0.06, 0.24, 0.7))
    var visited: Array = lit_cells()
    var lit: Dictionary = {}
    for c in visited:
        lit[int(c)] = true
    # the beam
    var d0: int = dir
    var entry: Vector2 = _center(source, lay) - Vector2(float(Rules.DX[d0]), float(Rules.DY[d0])) * cell * 0.5
    var prev: Vector2 = entry
    for c in visited:
        var pc: Vector2 = _center(int(c), lay)
        f.draw_line(prev, pc, Color("#fff2a8"), 7.0)
        f.draw_line(prev, pc, Color(1.0, 0.9, 0.4, 0.25), 15.0)
        prev = pc
    for t in targets:
        var tc: Vector2 = _center(int(t), lay)
        var on: bool = lit.has(int(t))
        f.draw_circle(tc, cell * 0.26, Color("#ffd166") if on else Color("#5a4a8a"))
        f.draw_circle(tc + Vector2(-cell * 0.06, -cell * 0.06), cell * 0.07, Color(1, 1, 1, 0.8 if on else 0.3))
    for k in orient.keys():
        var mc: Vector2 = _center(int(k), lay)
        var h: float = cell * 0.36
        var a: Vector2 = Vector2(-h, h) if int(orient[k]) == 0 else Vector2(-h, -h)
        var b: Vector2 = Vector2(h, -h) if int(orient[k]) == 0 else Vector2(h, h)
        f.draw_line(mc + a, mc + b, Color("#4fc3f7"), 15.0)
        f.draw_line(mc + a, mc + b, Color.WHITE, 6.0)
    var sc: Vector2 = _center(source, lay)
    f.draw_circle(sc, cell * 0.2, Color("#ff9a3d"))
    _status(Vector2(f.size.x * 0.5, f.size.y - 8.0), "TURNS %d     PAR %d" % [moves, par], 20, Color("#e8ecff"), 400.0)
