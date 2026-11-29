extends "res://scripts/games/mini_base.gd"
# Phase 57: Number Bridges. Tap an island, then another in a straight line, to build a bridge (tap again for two, again to remove).
const Rules = preload("res://scripts/games/number_bridges_rules.gd")

var cols := 5
var rows := 5
var islands: Array = []
var bridges: Dictionary = {}
var selected := -1
var par := 2
var reset_button: Button

func start_game() -> void:
    game_id = "bridges"
    _load_level()
    var p: Dictionary = params
    if not p.has("islands"):
        # No level data: three islands in an L.
        p = {"cols": 5, "rows": 5, "islands": [[0, 0, 1], [3, 0, 2], [3, 3, 1]], "par": 2}
    cols = int(p["cols"])
    rows = int(p["rows"])
    islands = p["islands"]
    par = int(p["par"])
    reset_board()
    _build_frame("NUMBER BRIDGES", "", 460.0)
    field.draw_cb = _draw_field
    field.input_cb = _on_input
    reset_button = Button.new()
    reset_button.text = "CLEAR ALL BRIDGES"
    reset_button.custom_minimum_size = Vector2(0, 48)
    reset_button.pressed.connect(reset_board)
    root_box.add_child(reset_button)
    if is_instance_valid(hint_label):
        hint_label.text = "Level %d: tap an island, then another in a straight line, to bridge them (tap again for a double bridge, again to remove). Each island needs exactly its number; bridges cannot cross; everything must connect." % difficulty_level
    running = true

func reset_board() -> void:
    bridges = {}
    selected = -1
    moves = 0

func islands_done() -> int:
    var n := 0
    for i in range(islands.size()):
        if Rules.degree(bridges, i) == int(islands[i][2]):
            n += 1
    return n

func _process(_delta: float) -> void:
    _redraw()

func _view() -> Dictionary:
    var s: Vector2 = field.size if is_instance_valid(field) else Vector2.ZERO
    if s.x < 60.0 or s.y < 60.0:
        s = Vector2(520.0, 460.0)
    var cell: float = minf((s.x - 24.0) / float(cols), (s.y - 44.0) / float(rows))
    return {"cell": cell, "o": Vector2((s.x - cell * float(cols)) * 0.5, 8.0)}

func _island_pos(i: int) -> Vector2:
    var v: Dictionary = _view()
    var cell: float = float(v["cell"])
    return Vector2(v["o"]) + (Vector2(float(islands[i][0]), float(islands[i][1])) + Vector2(0.5, 0.5)) * cell

func _on_input(event: InputEvent) -> void:
    var pos: Vector2 = _tap_position(event)
    if pos.x < 0.0 or not running:
        return
    var cell: float = float(_view()["cell"])
    for i in range(islands.size()):
        if _island_pos(i).distance_to(pos) <= cell * 0.5:
            tap_island(i)
            return

# Tap on island i. Returns true when a bridge changed.
func tap_island(i: int) -> bool:
    if not running or i < 0 or i >= islands.size():
        return false
    if selected < 0:
        selected = i
        gameplay_sound.emit("connect")
        return false
    if selected == i:
        selected = -1
        return false
    var a: int = selected
    var r: int = Rules.cycle(islands, bridges, a, i)
    if r < 0:
        gameplay_sound.emit("oops")
        selected = i
        return false
    selected = -1
    moves += 1
    gameplay_sound.emit("collect" if r > 0 else "connect")
    if Rules.is_solved(islands, bridges):
        _finish()
    return true

func _finish() -> void:
    if not running:
        return
    running = false
    var points: int = maxi(25, 500 - maxi(0, moves - par) * 15)
    finished.emit("bridges", points, {"won": true, "completed": true, "moves": moves, "par": par, "undos_used": 0})

func _draw_field(f: Control) -> void:
    var cell: float = float(_view()["cell"])
    for key in bridges.keys():
        var a: Vector2 = _island_pos(int(key) >> 6)
        var b: Vector2 = _island_pos(int(key) & 63)
        var n: int = int(bridges[key])
        var d: Vector2 = (b - a).normalized()
        var perp := Vector2(-d.y, d.x) * 4.0
        if n == 1:
            f.draw_line(a, b, Color("#e8dcc0"), 4.0)
        else:
            f.draw_line(a + perp, b + perp, Color("#e8dcc0"), 3.5)
            f.draw_line(a - perp, b - perp, Color("#e8dcc0"), 3.5)
    for i in range(islands.size()):
        var c: Vector2 = _island_pos(i)
        var need: int = int(islands[i][2])
        var have: int = Rules.degree(bridges, i)
        var col := Color("#4a8dff")
        if have == need:
            col = Color("#4dd16a")
        elif have > need:
            col = Color("#ff4d5a")
        f.draw_circle(c, cell * 0.36, col)
        f.draw_arc(c, cell * 0.36, 0.0, TAU, 24, Color("#ffffff") if selected == i else Color(0, 0, 0, 0.4), 3.0)
        _text(c + Vector2(0, cell * 0.14), str(need), int(clampf(cell * 0.42, 14.0, 30.0)), Color("#ffffff"), cell)
    _status(Vector2(f.size.x * 0.5, f.size.y - 10.0), "BRIDGE TAPS %d     BEST %d     ISLANDS DONE %d / %d" % [moves, par, islands_done(), islands.size()], 16, Color("#e8ecff"), 500.0)
