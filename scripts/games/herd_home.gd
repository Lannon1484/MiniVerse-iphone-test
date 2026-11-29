extends "res://scripts/games/mini_base.gd"
# Phase 55: Herd Home. You are the shepherd. Walk into a sheep to push it one square (never pull). Get every sheep into a pen.
const Rules = preload("res://scripts/games/herd_home_rules.gd")

var cols := 5
var rows := 5
var walls: Array = []
var sheep: Array = []
var pens: Array = []
var player: Array = [0, 0]
var par := 10
var history: Array = []
var undo_button: Button
var reset_button: Button

func start_game() -> void:
    game_id = "herd"
    _load_level()
    var p: Dictionary = params
    if not p.has("sheep"):
        # No level data: one sheep two squares from its pen.
        p = {"cols": 5, "rows": 5, "walls": [], "sheep": [11], "pens": [13], "start": [0, 2], "par": 2}
    cols = int(p["cols"])
    rows = int(p["rows"])
    walls = []
    for w in p["walls"]:
        walls.append(int(w))
    pens = []
    for c in p["pens"]:
        pens.append(int(c))
    par = int(p["par"])
    reset_board()
    _build_frame("HERD HOME", "", 480.0)
    field.draw_cb = _draw_field
    field.input_cb = _on_input
    var bar := HBoxContainer.new()
    bar.add_theme_constant_override("separation", 8)
    root_box.add_child(bar)
    undo_button = Button.new()
    undo_button.text = "UNDO"
    undo_button.custom_minimum_size = Vector2(0, 48)
    undo_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    undo_button.pressed.connect(undo_step)
    bar.add_child(undo_button)
    reset_button = Button.new()
    reset_button.text = "RESTART FIELD"
    reset_button.custom_minimum_size = Vector2(0, 48)
    reset_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    reset_button.pressed.connect(reset_board)
    bar.add_child(reset_button)
    if is_instance_valid(hint_label):
        hint_label.text = "Level %d: tap beside the shepherd to step. Walking into a sheep pushes it one square. Fill all %d pen%s. %d steps is the best." % [difficulty_level, pens.size(), "" if pens.size() == 1 else "s", par]
    running = true

func reset_board() -> void:
    var p: Dictionary = params
    sheep = []
    if p.has("sheep"):
        for c in p["sheep"]:
            sheep.append(int(c))
        player = [int(p["start"][0]), int(p["start"][1])]
    else:
        sheep = [11]
        player = [0, 2]
    history = []
    moves = 0

func sheep_home() -> int:
    var n := 0
    for s in sheep:
        if pens.has(s):
            n += 1
    return n

func _process(_delta: float) -> void:
    _redraw()

func _view() -> Dictionary:
    var s: Vector2 = field.size if is_instance_valid(field) else Vector2.ZERO
    if s.x < 60.0 or s.y < 60.0:
        s = Vector2(520.0, 480.0)
    var cell: float = minf((s.x - 16.0) / float(cols), (s.y - 44.0) / float(rows))
    return {"cell": cell, "o": Vector2((s.x - cell * float(cols)) * 0.5, 8.0 + (s.y - 44.0 - cell * float(rows)) * 0.5)}

func _on_input(event: InputEvent) -> void:
    var pos: Vector2 = _tap_position(event)
    if pos.x < 0.0 or not running:
        return
    var v: Dictionary = _view()
    var cell: float = float(v["cell"])
    var o: Vector2 = v["o"]
    var centre: Vector2 = o + Vector2(float(player[0]) + 0.5, float(player[1]) + 0.5) * cell
    var d: Vector2 = pos - centre
    if d.length() < cell * 0.4:
        return
    if absf(d.x) > absf(d.y):
        step_dir("R" if d.x > 0.0 else "L")
    else:
        step_dir("D" if d.y > 0.0 else "U")

# One step in direction "U", "D", "L" or "R". Returns false when blocked or the game is over.
func step_dir(ch: String) -> bool:
    if not running:
        return false
    var d: Vector2i = Rules.dir_of(ch)
    var before_sheep: Array = sheep.duplicate()
    var before_player: Array = player.duplicate()
    var r: int = Rules.step(cols, rows, walls, sheep, player, d.x, d.y)
    if r == 0:
        gameplay_sound.emit("oops")
        return false
    history.append([before_player, before_sheep])
    moves += 1
    gameplay_sound.emit("collect" if r == 2 and pens.has(sheep[sheep.size() - 1]) else "connect")
    if Rules.is_won(sheep, pens):
        _finish()
    return true

func undo_step() -> bool:
    if not running or history.is_empty():
        return false
    var h: Array = history.pop_back()
    player = h[0]
    sheep = h[1]
    moves -= 1
    return true

func _finish() -> void:
    if not running:
        return
    running = false
    var points: int = maxi(25, 500 - maxi(0, moves - par) * 15)
    finished.emit("herd", points, {"won": true, "completed": true, "moves": moves, "par": par, "undos_used": 0})

func _draw_field(f: Control) -> void:
    var v: Dictionary = _view()
    var cell: float = float(v["cell"])
    var o: Vector2 = v["o"]
    for y in range(rows):
        for x in range(cols):
            var col := Color("#5aa84f") if (x + y) % 2 == 0 else Color("#64b458")
            f.draw_rect(Rect2(o + Vector2(float(x), float(y)) * cell, Vector2(cell, cell)), col)
    for c in pens:
        var a: Vector2 = o + Vector2(float(int(c) % cols), float(int(floor(float(c) / float(cols))))) * cell
        f.draw_rect(Rect2(a + Vector2(3, 3), Vector2(cell - 6.0, cell - 6.0)), Color("#8a5a2b"), false, 4.0)
        f.draw_rect(Rect2(a + Vector2(6, 6), Vector2(cell - 12.0, cell - 12.0)), Color(0.55, 0.35, 0.17, 0.35))
    for c in walls:
        var a2: Vector2 = o + Vector2(float(int(c) % cols), float(int(floor(float(c) / float(cols))))) * cell
        f.draw_rect(Rect2(a2 + Vector2(2, 2), Vector2(cell - 4.0, cell - 4.0)), Color("#7b7f8c"))
        f.draw_rect(Rect2(a2 + Vector2(2, 2), Vector2(cell - 4.0, cell - 4.0)), Color("#454a5a"), false, 2.0)
    for c in sheep:
        var sc: Vector2 = o + (Vector2(float(int(c) % cols), float(int(floor(float(c) / float(cols))))) + Vector2(0.5, 0.5)) * cell
        var home: bool = pens.has(c)
        f.draw_circle(sc, cell * 0.32, Color("#fff7ea") if not home else Color("#ffe9a8"))
        f.draw_circle(sc + Vector2(-cell * 0.14, -cell * 0.1), cell * 0.12, Color("#fffdf6"))
        f.draw_circle(sc + Vector2(cell * 0.14, -cell * 0.1), cell * 0.12, Color("#fffdf6"))
        f.draw_circle(sc + Vector2(0, cell * 0.12), cell * 0.14, Color("#3b2b2b"))
        f.draw_circle(sc + Vector2(-cell * 0.06, cell * 0.08), cell * 0.03, Color("#ffffff"))
        f.draw_circle(sc + Vector2(cell * 0.06, cell * 0.08), cell * 0.03, Color("#ffffff"))
    var pc: Vector2 = o + (Vector2(float(player[0]), float(player[1])) + Vector2(0.5, 0.5)) * cell
    f.draw_circle(pc + Vector2(1.5, 2.5), cell * 0.28, Color(0, 0, 0, 0.3))
    f.draw_circle(pc, cell * 0.28, Color("#6ee7ff"))
    f.draw_rect(Rect2(pc + Vector2(-cell * 0.3, -cell * 0.36), Vector2(cell * 0.6, cell * 0.12)), Color("#c9824a"))
    f.draw_circle(pc + Vector2(-cell * 0.08, -cell * 0.02), cell * 0.04, Color("#1a1040"))
    f.draw_circle(pc + Vector2(cell * 0.08, -cell * 0.02), cell * 0.04, Color("#1a1040"))
    _status(Vector2(f.size.x * 0.5, f.size.y - 10.0), "STEPS %d     HOME %d / %d     BEST %d" % [moves, sheep_home(), sheep.size(), par], 18, Color("#e8ecff"), 480.0)
