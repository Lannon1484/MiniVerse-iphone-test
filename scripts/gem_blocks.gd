extends Control
const TextSize = preload("res://scripts/text_size.gd")
# Gem Blocks: touch-first, 8x8 block placement puzzle.
signal finished(game_id: String, score: int, extra: Dictionary)
signal gameplay_sound(kind: String)
const Difficulty = preload("res://scripts/difficulty.gd")
const LevelData = preload("res://scripts/level_data.gd")
const FantasyObjects = preload("res://scripts/fantasy_arcade_objects.gd")
const SIZE := 8
# Faceted gem pictures (drawn by tools/gen_art_icons.py), same order as COLORS.
const GEM_TEXTURES := [
    preload("res://assets/ui/gem_0.png"), preload("res://assets/ui/gem_1.png"), preload("res://assets/ui/gem_2.png"),
    preload("res://assets/ui/gem_3.png"), preload("res://assets/ui/gem_4.png")
]
const COLORS := [Color("#ff55cc"), Color("#43e9ff"), Color("#ffd15a"), Color("#a25be4"), Color("#42d77d")]
const SHAPES := [
    [Vector2i(0,0)], [Vector2i(0,0),Vector2i(1,0)],
    [Vector2i(0,0),Vector2i(0,1)], [Vector2i(0,0),Vector2i(1,0),Vector2i(0,1)],
    [Vector2i(0,0),Vector2i(1,0),Vector2i(2,0)],
    [Vector2i(0,0),Vector2i(0,1),Vector2i(0,2)],
    [Vector2i(0,0),Vector2i(1,0),Vector2i(0,1),Vector2i(1,1)],
    [Vector2i(0,0),Vector2i(1,0),Vector2i(2,0),Vector2i(1,1)],
    [Vector2i(0,0),Vector2i(0,1),Vector2i(1,1)]
]
var board: Array = []
var offers: Array[int] = []
var selected := -1
var score := 0
var goal := 100
var data_mode := false          # true when the level comes from data/levels/gems.json
var three_score := 0
var single_chance := 1.0        # chance that a set contains the 1-cell gem
var big_bias := 0.5             # chance that a non-single shape is a big one
var goal_reached := false
var running := false
var rng := RandomNumberGenerator.new()
var cell_buttons: Array[Button] = []
var offer_buttons: Array[Button] = []
var cell_side := 40
var score_label: Label
var help_label: Label

func start_game() -> void:
    rng.randomize()
    var level: int = Difficulty.level("gems")
    var targets := [100, 150, 200, 250, 300]
    goal = targets[level - 1] if level <= 5 else int(round(300.0 * (1.0 + 0.10 * float(level - 5))))
    score = 0
    selected = -1
    running = true
    goal_reached = false
    var start_rows: Array = _load_level(level)
    board.clear()
    cell_buttons.clear()
    offer_buttons.clear()
    for y in range(SIZE):
        var row: Array[int] = []
        for x in range(SIZE):
            row.append(-1)
        board.append(row)
    for y in range(mini(SIZE, start_rows.size())):
        var line: String = str(start_rows[y])
        for x in range(mini(SIZE, line.length())):
            if line[x] == "#":
                board[y][x] = (x + y) % COLORS.size()
    _refill_offers()
    # a data level may start crowded: never begin with a set that has no legal move
    var tries := 0
    while data_mode and not _has_moves() and tries < 20:
        _refill_offers()
        tries += 1
    _build_ui()
    _refresh()

# Reads the level data (single chance, shape sizes, start board, goal, 3-star score). Without data the original rules stay.
# Returns the start rows ('#' = filled).
func _load_level(level: int) -> Array:
    data_mode = false
    three_score = 0
    single_chance = 1.0
    big_bias = 0.5
    var cfg: Dictionary = LevelData.get_level("gems", level)
    var params: Dictionary = cfg.get("params", {})
    if cfg.is_empty() or not params.has("single_chance"):
        return []
    data_mode = true
    goal = int(cfg.get("goal_score", goal))
    three_score = int((cfg.get("stars", {}) as Dictionary).get("three_score", 0))
    single_chance = float(params.get("single_chance", 1.0))
    big_bias = float(params.get("big_bias", 0.5))
    return params.get("start", []) as Array

func _build_ui() -> void:
    var root := VBoxContainer.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_theme_constant_override("separation", 7)
    add_child(root)
    score_label = Label.new()
    score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    score_label.add_theme_font_size_override("font_size", TextSize.px(19))
    score_label.add_theme_color_override("font_color", Color("#ffe3a1"))
    root.add_child(score_label)
    help_label = Label.new()
    help_label.text = "Choose a shape, then tap the board to place it."
    help_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    help_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    help_label.add_theme_font_size_override("font_size", TextSize.px(14))
    help_label.add_theme_color_override("font_color", Color("#e4d5ff"))
    root.add_child(help_label)

    var center := CenterContainer.new()
    center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    root.add_child(center)
    var grid := GridContainer.new()
    grid.columns = SIZE
    grid.add_theme_constant_override("h_separation", 3)
    grid.add_theme_constant_override("v_separation", 3)
    center.add_child(grid)
    # Board is intentionally capped to keep shape choices visible on iPhone.
    var viewport: Vector2 = get_viewport_rect().size
    # Cap by both dimensions: the board and all three piece choices
    # must fit on short phones without pushing controls below the fold.
    var width: float = minf(minf(500.0, viewport.x - 52.0), viewport.y * 0.46)
    var side: float = maxf(24.0, floorf((width - 21.0) / float(SIZE)))
    cell_side = int(side)
    for y in range(SIZE):
        for x in range(SIZE):
            var cell := Button.new()
            cell.custom_minimum_size = Vector2(side, side)
            cell.focus_mode = Control.FOCUS_NONE
            cell.pressed.connect(_place.bind(x,y))
            grid.add_child(cell)
            cell_buttons.append(cell)

    var title := Label.new()
    title.text = "CHOOSE A GEM SHAPE"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", TextSize.px(17))
    title.add_theme_color_override("font_color", Color("#ffde94"))
    # The title sits on the crystal picture.
    title.add_theme_color_override("font_outline_color", Color("#170b38"))
    title.add_theme_constant_override("outline_size", 8)
    root.add_child(title)
    var offer_row := HBoxContainer.new()
    offer_row.alignment = BoxContainer.ALIGNMENT_CENTER
    offer_row.add_theme_constant_override("separation", 8)
    root.add_child(offer_row)
    for i in range(3):
        var offer := Button.new()
        offer.custom_minimum_size = Vector2(128, 96)
        offer.focus_mode = Control.FOCUS_NONE
        offer.add_theme_font_size_override("font_size", TextSize.px(26))
        offer.pressed.connect(_select.bind(i))
        offer_row.add_child(offer)
        offer_buttons.append(offer)

func _refill_offers() -> void:
    offers.clear()
    if data_mode:
        # the 1-cell gem is only offered with probability single_chance; other shapes lean big or small by big_bias
        offers.append(0 if rng.randf() < single_chance else _pick_shape())
        offers.append(_pick_shape())
        offers.append(_pick_shape())
        offers.shuffle()
        return
    # Mix small and large shapes; a single-cell piece ensures new players
    # can usually recover from a crowded board.
    offers.append(0)
    offers.append(rng.randi_range(1, SHAPES.size()-1))
    offers.append(rng.randi_range(1, SHAPES.size()-1))
    offers.shuffle()

# Big shapes: the 3-in-a-line pieces (4, 5), the 2x2 square (6) and the T (7). Small: 2-in-a-line (1, 2) and the two corner pieces (3, 8).
func _pick_shape() -> int:
    var big: Array[int] = [4, 5, 6, 7]
    var small: Array[int] = [1, 2, 3, 8]
    return big[rng.randi_range(0, 3)] if rng.randf() < big_bias else small[rng.randi_range(0, 3)]

func _shape_text(shape_id: int) -> String:
    var cells: Array = SHAPES[shape_id]
    var width := 0
    var height := 0
    for p in cells:
        width = maxi(width, p.x + 1)
        height = maxi(height, p.y + 1)
    var result := ""
    for y in range(height):
        if y > 0:
            result += "\n"
        for x in range(width):
            result += "◆" if Vector2i(x,y) in cells else " "
    return result

func _style(color: Color, active: bool = false) -> StyleBoxFlat:
    var st: StyleBoxFlat = FantasyObjects.surface(color, active)
    st.set_corner_radius_all(9)
    st.set_border_width_all(3 if active else 2)
    st.shadow_size = 3 if active else 1
    st.shadow_offset = Vector2(0, 1)
    return st

# An empty board square (inset, thin border) or the dark socket behind a gem picture.
func _socket(color: Color, empty: bool) -> StyleBoxFlat:
    var st := StyleBoxFlat.new()
    st.bg_color = color
    st.set_corner_radius_all(9)
    st.set_border_width_all(2 if empty else 0)
    st.border_color = Color("#6a4aa8")
    st.set_content_margin_all(0)
    return st

func _refresh() -> void:
    if data_mode and three_score > 0:
        score_label.text = "SCORE %d / %d  •  3 STARS AT %d" % [score, goal, three_score]
    else:
        score_label.text = "SCORE %d / %d  •  CLEAR FULL LINES" % [score,goal]
    for y in range(SIZE):
        for x in range(SIZE):
            var index: int = y*SIZE+x
            var color_id: int = board[y][x]
            var cell := cell_buttons[index]
            cell.text = ""
            if color_id >= 0:
                # a faceted gem picture on a dark socket
                cell.icon = GEM_TEXTURES[color_id % GEM_TEXTURES.size()]
                cell.expand_icon = true
                cell.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
                cell.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
                cell.add_theme_constant_override("icon_max_width", cell_side)
                cell.add_theme_stylebox_override("normal", _socket(Color("#251650"), false))
                cell.add_theme_stylebox_override("hover", _socket(Color("#251650"), false))
                cell.add_theme_stylebox_override("pressed", _socket(Color("#251650"), false))
            else:
                cell.icon = null
                cell.add_theme_stylebox_override("normal", _socket(Color("#30205c"), true))
                cell.add_theme_stylebox_override("hover", _socket(Color("#513382"), true))
                cell.add_theme_stylebox_override("pressed", _style(Color("#8159bf"), true))
            cell.disabled = not running
    for i in range(3):
        var button := offer_buttons[i]
        var has_piece: bool = offers[i] >= 0
        button.text = _shape_text(offers[i]) if has_piece else "USED"
        button.disabled = not running or not has_piece
        button.add_theme_color_override("font_color", Color("#fff2be"))
        button.add_theme_stylebox_override("normal", _style(Color("#7440a7") if has_piece else Color("#30254a"), selected == i))
        button.add_theme_stylebox_override("hover", _style(Color("#9461ca"), true))

func _select(i: int) -> void:
    if not running or offers[i] < 0:
        return
    selected = i
    help_label.text = "Tap the top-left square for this shape."
    _refresh()

func _fits(shape_id: int, ox: int, oy: int) -> bool:
    for p in SHAPES[shape_id]:
        var x: int = ox + p.x
        var y: int = oy + p.y
        if x < 0 or y < 0 or x >= SIZE or y >= SIZE or board[y][x] != -1:
            return false
    return true

func _place(x: int, y: int) -> void:
    if not running:
        return
    if selected < 0 or offers[selected] < 0:
        help_label.text = "Choose one of the shapes first!"
        return
    var shape_id: int = offers[selected]
    if not _fits(shape_id, x, y):
        help_label.text = "That shape won't fit there. Choose an empty area."
        gameplay_sound.emit("error")
        return
    for p in SHAPES[shape_id]:
        board[y+p.y][x+p.x] = (shape_id + selected) % COLORS.size()
    score += SHAPES[shape_id].size() * 5
    offers[selected] = -1
    selected = -1
    var cleared := _clear_lines()
    if cleared > 0:
        score += cleared * 40
        help_label.text = "%d line(s) cleared! +%d bonus" % [cleared,cleared*40]
        gameplay_sound.emit("collect")
    else:
        help_label.text = "Nice placement! Complete a line for bonus points."
        gameplay_sound.emit("tap")
    if data_mode:
        # the round goes on after the goal: it ends at the 3-star score or when nothing fits any more
        if score >= goal and not goal_reached:
            goal_reached = true
            help_label.text += "  GOAL REACHED! Go on for 3 stars."
        if three_score > 0 and score >= three_score:
            _end()
            return
    elif score >= goal:
        _end()
        return
    if offers[0] < 0 and offers[1] < 0 and offers[2] < 0:
        _refill_offers()
    if not _has_moves():
        _end()
        return
    _refresh()

func _clear_lines() -> int:
    var rows: Array[int] = []
    var cols: Array[int] = []
    for y in range(SIZE):
        var full := true
        for x in range(SIZE):
            if board[y][x] < 0:
                full = false
        if full:
            rows.append(y)
    for x in range(SIZE):
        var full := true
        for y in range(SIZE):
            if board[y][x] < 0:
                full = false
        if full:
            cols.append(x)
    for y in rows:
        for x in range(SIZE):
            board[y][x] = -1
    for x in cols:
        for y in range(SIZE):
            board[y][x] = -1
    return rows.size() + cols.size()

func _has_moves() -> bool:
    for shape_id in offers:
        if shape_id < 0:
            continue
        for y in range(SIZE):
            for x in range(SIZE):
                if _fits(shape_id,x,y):
                    return true
    return false

func _end() -> void:
    running = false
    _refresh()
    finished.emit("gems", score, {"goal": goal, "completed": score >= goal, "three": three_score})
