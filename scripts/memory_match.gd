extends Control
class_name MemoryMatch
const TextSize = preload("res://scripts/text_size.gd")
const GameplayPop = preload("res://scripts/gameplay_pop.gd")
const GameWait = preload("res://scripts/game_wait.gd")
const FantasyObjects = preload("res://scripts/fantasy_arcade_objects.gd")

signal finished(game_id: String, score: int, extra: Dictionary)

const Difficulty = preload("res://scripts/difficulty.gd")
const LevelData = preload("res://scripts/level_data.gd")
var difficulty_level: int = 1
# Per-level rules from data/levels/memory.json (all zero/legacy when the file is absent).
var move_limit := 0
var time_limit := 0.0
var time_left := 0.0
var timer_active := false
var shuffle_every := 0
var mistakes := 0
var flip_back_seconds := 0.75
var time_label: Label
const CARD_BACK = preload("res://assets/lobby/fantasy_memory_back.png")
const SYMBOLS := ["star", "heart", "moon", "diamond", "flower", "sun", "rocket", "cloud"]
const PICTURES := {
    "star": preload("res://assets/memory_symbols/star.png"),
    "heart": preload("res://assets/memory_symbols/heart.png"),
    "moon": preload("res://assets/memory_symbols/moon.png"),
    "diamond": preload("res://assets/memory_symbols/diamond.png"),
    "flower": preload("res://assets/memory_symbols/flower.png"),
    "sun": preload("res://assets/memory_symbols/sun.png"),
    "rocket": preload("res://assets/memory_symbols/rocket.png"),
    "cloud": preload("res://assets/memory_symbols/cloud.png")
}
const FACE_COLORS := [Color("#f97373"), Color("#38bdf8"), Color("#fbbf24"), Color("#c084fc"), Color("#34d399"), Color("#fb923c"), Color("#f472b6"), Color("#a3e635")]
const CARD := Color("#40306e")
const ACCENT := Color("#43e9ff")

var cards: Array[String] = []
var buttons: Array[Button] = []
var matched: Array[bool] = []
var first_pick := -1
var lock_board := false
var moves := 0
var pairs_found := 0
var score := 0
var status_label: Label
var moves_label: Label
var score_label: Label
var grid: GridContainer
var running := true
var round_serial := 0

# The pause and tutorial overlays are see-through, so hide the cards while the game is frozen.
# Otherwise pausing would give unlimited time to memorize them.
func _notification(what: int) -> void:
    if what == NOTIFICATION_DISABLED and is_instance_valid(grid):
        grid.modulate.a = 0.0
    elif what == NOTIFICATION_ENABLED and is_instance_valid(grid):
        grid.modulate.a = 1.0

func start_game() -> void:
    _build_ui()
    _new_round()

func _build_ui() -> void:
    var root := VBoxContainer.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_theme_constant_override("separation", 16)
    add_child(root)
    var title := Label.new()
    title.text = "MEMORY MATCH"
    title.visible = false    # the bar above the game already shows it
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", TextSize.px(34))
    title.add_theme_color_override("font_color", Color("#ffd15a"))
    root.add_child(title)
    var subtitle := Label.new()
    subtitle.text = "Match the colorful pictures! Clear the pairs to unlock harder levels."
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    subtitle.add_theme_color_override("font_color", Color("#c4cbe8"))
    root.add_child(subtitle)
    var stats := HBoxContainer.new()
    stats.add_theme_constant_override("separation", 8)
    root.add_child(stats)
    moves_label = _stat_label("Moves: 0")
    score_label = _stat_label("Score: 0")
    stats.add_child(moves_label)
    stats.add_child(score_label)
    time_label = _stat_label("")
    time_label.visible = false
    stats.add_child(time_label)
    grid = GridContainer.new()
    grid.columns = 4
    grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    grid.add_theme_constant_override("h_separation", 12)
    grid.add_theme_constant_override("v_separation", 12)
    root.add_child(grid)
    status_label = Label.new()
    status_label.text = "Tap any card to reveal it."
    status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    status_label.add_theme_color_override("font_color", ACCENT)
    root.add_child(status_label)
    var restart := Button.new()
    restart.text = "↻  SHUFFLE & RESTART"
    restart.custom_minimum_size.y = 68
    restart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _style_restart(restart)
    restart.pressed.connect(_new_round)
    root.add_child(restart)
func _stat_label(value: String) -> Label:
    var label := Label.new()
    label.text = value
    label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.add_theme_font_size_override("font_size", TextSize.px(23))
    label.add_theme_color_override("font_color", Color("#f8fafc"))
    return label

func _new_round() -> void:
    difficulty_level = Difficulty.level("memory")
    round_serial += 1
    var this_round: int = round_serial
    cards.clear(); buttons.clear(); matched.clear()
    first_pick = -1; lock_board = false; moves = 0; pairs_found = 0; score = 0; running = true
    # Levels 1-10 use the same formulas as before; the data file defines every level.
    var params: Dictionary = LevelData.get_level("memory", difficulty_level).get("params", {})
    mistakes = 0
    timer_active = false
    flip_back_seconds = float(params.get("flip_back_seconds", 0.75))
    move_limit = int(params.get("move_limit", 0))
    time_limit = float(params.get("time_limit_seconds", 0))
    time_left = time_limit
    shuffle_every = int(params.get("shuffle_every_mistakes", 0))
    var pair_count: int = mini(8, int(params.get("pairs", 2 + difficulty_level)))
    for i in range(pair_count):
        var symbol: String = SYMBOLS[i]
        cards.append(symbol); cards.append(symbol)
    grid.columns = 4 if pair_count >= 5 else 3
    # Four columns are kept for larger decks, while smaller early
    # decks have wider cards and remain comfortable to tap on phones.
    cards.shuffle()
    # First rounds show cards briefly to teach the symbols.
    for child in grid.get_children(): child.queue_free()
    for i in range(cards.size()):
        matched.append(false)
        var button := Button.new()
        button.text = ""
        button.icon = CARD_BACK
        button.expand_icon = true
        button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
        button.alignment = HORIZONTAL_ALIGNMENT_CENTER
        button.custom_minimum_size = Vector2(0, 125)
        button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        button.add_theme_font_size_override("font_size", TextSize.px(54))
        button.add_theme_color_override("font_color", Color("#ffffff"))
        button.add_theme_color_override("font_hover_color", Color("#ffffff"))
        button.add_theme_color_override("font_pressed_color", Color("#ffffff"))
        button.add_theme_color_override("font_disabled_color", Color("#ffffff"))
        button.add_theme_stylebox_override("normal", _card_style(CARD))
        button.add_theme_stylebox_override("hover", _card_style(Color("#62409d")))
        button.add_theme_stylebox_override("pressed", _card_style(Color("#287bff")))
        button.pressed.connect(_pick.bind(i))
        grid.add_child(button); buttons.append(button)
    _refresh_stats()
    status_label.text = "Level %d • Find %d pairs!" % [difficulty_level, pair_count]
    # Every level includes a memorization preview. Later levels shorten
    # the preview gradually, but never remove it altogether.
    lock_board = true
    var preview_seconds: float = float(params.get("preview_seconds", maxf(2.5, 5.0 - 0.35 * float(difficulty_level - 1))))
    status_label.text = "Level %d • Memorize the pictures! (%.1f seconds)" % [difficulty_level, preview_seconds]
    for i in range(buttons.size()):
        buttons[i].icon = PICTURES[cards[i]]
    await GameWait.seconds(self, preview_seconds)
    if not is_inside_tree() or this_round != round_serial:
        return
    for i in range(buttons.size()):
        buttons[i].icon = CARD_BACK
    lock_board = false
    timer_active = time_limit > 0.0
    status_label.text = "Level %d • Find the matching pictures!" % difficulty_level

func _style_restart(button: Button) -> void:
    button.add_theme_stylebox_override("normal", FantasyObjects.action_button(true))
    button.add_theme_stylebox_override("hover", FantasyObjects.surface(Color("#4897ff")))
    button.add_theme_stylebox_override("pressed", FantasyObjects.surface(Color("#2259b5")))
    button.add_theme_color_override("font_color", Color.WHITE)
    button.add_theme_color_override("font_hover_color", Color.WHITE)
    button.add_theme_font_size_override("font_size", TextSize.px(20))

func _card_style(color: Color) -> StyleBoxFlat:
    # One shared surface language for both covered and revealed cards.
    return FantasyObjects.surface(color)

func _pick(index: int) -> void:
    if not running or lock_board or matched[index] or index == first_pick: return
    buttons[index].text = ""
    buttons[index].icon = PICTURES[cards[index]]
    var face_color: Color = FACE_COLORS[SYMBOLS.find(cards[index])]
    buttons[index].add_theme_stylebox_override("normal", _card_style(face_color))
    # Gentle card-reveal pop that does not delay the next touch.
    buttons[index].pivot_offset = buttons[index].size * 0.5
    buttons[index].scale = Vector2(0.92, 0.92)
    var reveal := create_tween()
    reveal.tween_property(buttons[index], "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    if first_pick == -1:
        first_pick = index
        return
    moves += 1
    if cards[first_pick] == cards[index]:
        matched[first_pick] = true; matched[index] = true
        buttons[first_pick].add_theme_stylebox_override("disabled", _card_style(Color("#167c64")))
        buttons[index].add_theme_stylebox_override("disabled", _card_style(Color("#167c64")))
        buttons[first_pick].disabled = true; buttons[index].disabled = true
        for card_index in [first_pick, index]:
            var card: Button = buttons[card_index]
            card.pivot_offset = card.size * 0.5
            var glow := create_tween()
            glow.tween_property(card, "scale", Vector2(1.08, 1.08), 0.11)
            glow.tween_property(card, "scale", Vector2.ONE, 0.17).set_trans(Tween.TRANS_BACK)
        pairs_found += 1
        score += maxi(20, 100 - moves * 2)
        first_pick = -1
        GameplayPop.celebrate(status_label, "MATCH FOUND!  %d / %d pairs" % [pairs_found, int(cards.size() / 2)], Color("#67e8f9"))
        _refresh_stats()
        if pairs_found == int(cards.size() / 2):
            running = false
            score += maxi(0, 200 - moves * 5)
            _refresh_stats()
            status_label.text = "✨ All pairs found in %d moves!" % moves
            status_label.text = "Level %d complete! Collecting rewards..." % difficulty_level
            # The shared results screen handles rewards, Retry and Next Level.
            timer_active = false
            finished.emit("memory", score, {"moves": moves, "pairs": pairs_found})
        elif move_limit > 0 and moves >= move_limit:
            _fail_round("moves")
    else:
        lock_board = true
        mistakes += 1
        status_label.text = "Not a match — try again!"
        var old_pick := first_pick
        first_pick = -1
        var this_round: int = round_serial
        _refresh_stats()
        await GameWait.seconds(self, flip_back_seconds)
        if not is_inside_tree() or this_round != round_serial or not running: return
        if not matched[old_pick]:
            buttons[old_pick].text = ""
            buttons[old_pick].icon = CARD_BACK
            buttons[old_pick].add_theme_stylebox_override("normal", _card_style(CARD))
        if not matched[index]:
            buttons[index].text = ""
            buttons[index].icon = CARD_BACK
            buttons[index].add_theme_stylebox_override("normal", _card_style(CARD))
        if move_limit > 0 and moves >= move_limit:
            _fail_round("moves")
            return
        if shuffle_every > 0 and mistakes % shuffle_every == 0:
            _reshuffle_unmatched()
        lock_board = false

func _refresh_stats() -> void:
    if move_limit > 0:
        moves_label.text = "Moves: %d / %d" % [moves, move_limit]
    else:
        moves_label.text = "Moves: %d" % moves
    score_label.text = "Score: %d" % score
    if time_label != null:
        time_label.visible = time_limit > 0.0
        time_label.text = "Time: %d" % int(ceil(time_left))

func _process(delta: float) -> void:
    if not timer_active or not running:
        return
    time_left -= delta
    if time_left <= 0.0:
        time_left = 0.0
        _refresh_stats()
        _fail_round("time")
        return
    _refresh_stats()

# Ends the round as a loss (move or time limit). The shared results screen handles Retry.
func _fail_round(reason: String) -> void:
    if not running:
        return
    running = false
    timer_active = false
    lock_board = true
    var why: String = "Out of moves!" if reason == "moves" else "Time's up!"
    status_label.text = "Level %d • %s Let's try again." % [difficulty_level, why]
    finished.emit("memory", score, {"moves": moves, "pairs": pairs_found, "completed": false, "reason": reason})

# Reshuffles every unmatched card (all are face down). The player's memory of positions
# is wiped, which is the mechanic introduced on the Hard levels.
func _reshuffle_unmatched() -> void:
    var free_indices: Array[int] = []
    var symbols: Array[String] = []
    for i in range(cards.size()):
        if not matched[i]:
            free_indices.append(i)
            symbols.append(cards[i])
    symbols.shuffle()
    for n in range(free_indices.size()):
        cards[free_indices[n]] = symbols[n]
        var card: Button = buttons[free_indices[n]]
        card.pivot_offset = card.size * 0.5
        var pulse := create_tween()
        pulse.tween_property(card, "scale", Vector2(0.9, 0.9), 0.1)
        pulse.tween_property(card, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK)
    GameplayPop.celebrate(status_label, "THE CARDS SHUFFLED!", Color("#43e9ff"))
