extends "res://scripts/games/mini_base.gd"
# Phase 57: Pair Pyramid. Remove free cards: a 13 alone, or two cards that add up to 13. Clear the pyramid.
const Rules = preload("res://scripts/games/pair_pyramid_rules.gd")

var rows := 3
var cards: Array = []
var removed: Array = []
var selected := -1
var par := 4
var history: Array = []
var undos := 0
var undo_button: Button
var reset_button: Button

func start_game() -> void:
    game_id = "pyramid"
    _load_level()
    var p: Dictionary = params
    if not p.has("cards"):
        # No level data: a 3-row pyramid of easy pairs.
        p = {"rows": 3, "cards": [13, 6, 7, 1, 12, 2], "par": 4}
    rows = int(p["rows"])
    cards = []
    for c in p["cards"]:
        cards.append(int(c))
    par = int(p["par"])
    reset_board()
    _build_frame("PAIR PYRAMID", "", 480.0)
    field.draw_cb = _draw_field
    field.input_cb = _on_input
    var bar := HBoxContainer.new()
    bar.add_theme_constant_override("separation", 8)
    root_box.add_child(bar)
    undo_button = Button.new()
    undo_button.text = "UNDO (+1 MOVE)"
    undo_button.custom_minimum_size = Vector2(0, 48)
    undo_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    undo_button.pressed.connect(undo_step)
    bar.add_child(undo_button)
    reset_button = Button.new()
    reset_button.text = "RESTART"
    reset_button.custom_minimum_size = Vector2(0, 48)
    reset_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    reset_button.pressed.connect(reset_board)
    bar.add_child(reset_button)
    if is_instance_valid(hint_label):
        hint_label.text = "Level %d: tap two free cards that add up to 13, or a 13 on its own. A card is free when nothing sits below it. Clear all %d cards; %d removals is the best." % [difficulty_level, cards.size(), par]
    running = true

func reset_board() -> void:
    removed = []
    for i in range(cards.size()):
        removed.append(false)
    selected = -1
    history = []
    moves = 0
    undos = 0

func cards_left() -> int:
    var n := 0
    for r in removed:
        if not bool(r):
            n += 1
    return n

func _process(_delta: float) -> void:
    _redraw()

func _view() -> Dictionary:
    var s: Vector2 = field.size if is_instance_valid(field) else Vector2.ZERO
    if s.x < 60.0 or s.y < 60.0:
        s = Vector2(520.0, 480.0)
    var cw: float = minf((s.x - 16.0) / float(rows) - 4.0, ((s.y - 44.0) / float(rows) - 4.0) * 0.72)
    return {"cw": cw, "ch": cw / 0.72, "o": Vector2(s.x * 0.5, 8.0)}

func _card_rect(i: int) -> Rect2:
    var v: Dictionary = _view()
    var cw: float = float(v["cw"])
    var ch: float = float(v["ch"])
    var r: int = Rules.row_of(i)
    var c: int = Rules.col_of(i)
    var x: float = float(v["o"].x) + (float(c) - float(r) * 0.5) * (cw + 4.0) - cw * 0.5
    return Rect2(x, float(v["o"].y) + float(r) * (ch + 4.0), cw, ch)

func _on_input(event: InputEvent) -> void:
    var pos: Vector2 = _tap_position(event)
    if pos.x < 0.0 or not running:
        return
    for i in range(cards.size()):
        if not bool(removed[i]) and _card_rect(i).has_point(pos):
            tap_card(i)
            return

# Tap on card i. Returns true when it removed something.
func tap_card(i: int) -> bool:
    if not running or i < 0 or i >= cards.size() or bool(removed[i]):
        return false
    if not Rules.is_free(rows, removed, i):
        gameplay_sound.emit("oops")
        return false
    if int(cards[i]) == 13:
        _remove(i, -1)
        return true
    if selected == i:
        selected = -1
        return false
    if selected < 0:
        selected = i
        gameplay_sound.emit("connect")
        return false
    if int(cards[selected]) + int(cards[i]) == 13:
        var first: int = selected
        selected = -1
        _remove(first, i)
        return true
    gameplay_sound.emit("oops")
    selected = i
    return false

func _remove(i: int, j: int) -> void:
    history.append(removed.duplicate())
    Rules.take(rows, cards, removed, i, j)
    moves += 1
    selected = -1
    gameplay_sound.emit("collect")
    if Rules.all_removed(removed):
        _finish()

func undo_step() -> bool:
    if not running or history.is_empty():
        return false
    removed = history.pop_back()
    selected = -1
    moves += 1
    undos += 1
    return true

func _finish() -> void:
    if not running:
        return
    running = false
    var points: int = maxi(25, 500 - maxi(0, moves - par) * 30)
    finished.emit("pyramid", points, {"won": true, "completed": true, "moves": moves, "par": par, "undos_used": undos})

func _draw_field(f: Control) -> void:
    for i in range(cards.size()):
        if bool(removed[i]):
            continue
        var r: Rect2 = _card_rect(i)
        var free: bool = Rules.is_free(rows, removed, i)
        var col := Color("#f6f1e4") if free else Color("#9a97a8")
        if selected == i:
            col = Color("#ffe58a")
        f.draw_rect(r, col)
        f.draw_rect(r, Color("#2a1a4a") if free else Color("#4a4560"), false, 2.0)
        var label: String = str(cards[i])
        var tint := Color("#b3203a") if int(cards[i]) == 13 else Color("#2a1a4a")
        _text(Vector2(r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.62), label, int(clampf(r.size.x * 0.5, 14.0, 30.0)), tint, r.size.x)
    var note := "NO MOVES LEFT - UNDO OR RESTART" if not Rules.has_move(rows, cards, removed) and running else "REMOVALS %d     BEST %d     CARDS %d" % [moves, par, cards_left()]
    _status(Vector2(f.size.x * 0.5, f.size.y - 10.0), note, 17, Color("#e8ecff"), 480.0)
