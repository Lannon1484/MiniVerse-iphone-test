extends Control
class_name WhackAMole
const TextSize = preload("res://scripts/text_size.gd")

signal finished(game_id: String, score: int, extra: Dictionary)
signal gameplay_sound(kind: String)

const ROUND_SECONDS := 20.0
const Difficulty = preload("res://scripts/difficulty.gd")
const LevelData = preload("res://scripts/level_data.gd")
var difficulty_level: int = 1
const MOLE_IMAGE := preload("res://assets/whack/mole.png")
const SNAKE_IMAGE := preload("res://assets/whack/snake.png")
const HOLE_IMAGE := preload("res://assets/whack/hole.png")
const GOOD := Color("#7df2b3")
const BAD := Color("#ff6aab")
const BASE := Color("#362060")

var rng := RandomNumberGenerator.new()
var slots: Array[Button] = []
# Per-slot state so several moles can be up at once (max_active > 1). active_slot / active_decoy
# mirror the first live slot for older tests and code.
var slot_live: Array[bool] = []
var slot_decoy: Array[bool] = []
var slot_timer: Array[float] = []
var active_slot := -1
var active_decoy := false
var round_seconds := ROUND_SECONDS
var snake_chance := -1.0
var visible_base := 0.0
var visible_decay := 0.009
var visible_min := 0.70
var spawn_gap := 0.15
var max_active := 1
var snake_penalty := 25
var data_rules := false
var seconds_left := ROUND_SECONDS
var next_spawn := 0.4
var score := 0
var combo := 0
var hits := 0
var misses := 0
var playing := false
var time_label: Label
var score_label: Label
var message_label: Label
var level_label: Label

func start_game() -> void:
    rng.randomize()
    _build()
    _restart()

func _build() -> void:
    var root := VBoxContainer.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_theme_constant_override("separation", 15)
    add_child(root)
    var heading := Label.new()
    heading.text = "WHACK-A-MOLE"
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size", TextSize.px(29))
    heading.add_theme_color_override("font_color", Color("#fff2b0"))
    root.add_child(heading)
    var instruction := Label.new()
    instruction.text = "Whack the moles! Do NOT tap the snakes."
    instruction.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    instruction.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    instruction.add_theme_font_size_override("font_size", TextSize.px(17))
    root.add_child(instruction)
    var stats := HBoxContainer.new()
    root.add_child(stats)
    time_label = _label("TIME 20", 19)
    score_label = _label("SCORE 0", 19)
    level_label = _label("LEVEL 1", 19)
    stats.add_child(level_label)
    stats.add_child(time_label)
    stats.add_child(score_label)
    var grid := GridContainer.new()
    grid.columns = 3
    grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    grid.add_theme_constant_override("h_separation", 9)
    grid.add_theme_constant_override("v_separation", 9)
    root.add_child(grid)
    for i in range(9):
        var b := Button.new()
        b.custom_minimum_size = Vector2(0, 150)
        b.icon = HOLE_IMAGE
        b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
        b.expand_icon = true
        b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        b.add_theme_font_size_override("font_size", TextSize.px(36))
        b.add_theme_stylebox_override("normal", _style(BASE))
        b.add_theme_stylebox_override("hover", _style(BASE.lightened(0.1)))
        b.add_theme_stylebox_override("pressed", _style(Color("#7c3d9d")))
        b.pressed.connect(_tap.bind(i))
        grid.add_child(b)
        slots.append(b)
    message_label = _label("Ready? Go!", 19)
    message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    root.add_child(message_label)
    var restart := Button.new()
    restart.text = "RESTART ROUND"
    restart.custom_minimum_size.y = 56
    restart.add_theme_font_size_override("font_size", TextSize.px(18))
    restart.pressed.connect(_restart)
    root.add_child(restart)
func _label(value: String, font_size: int) -> Label:
    var l := Label.new()
    l.text = value
    l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    l.add_theme_font_size_override("font_size", TextSize.px(font_size))
    l.add_theme_color_override("font_color", Color("#f8fafc"))
    return l

func _style(color: Color) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = color
    s.set_corner_radius_all(19)
    s.set_border_width_all(5)
    s.border_color = Color("#ffdc85")
    s.shadow_color = Color("#291051", 0.75)
    s.shadow_size = 8
    s.shadow_offset = Vector2(0, 4)
    return s

# Level rules come from the whack level data file (res://data/levels/whack.json). Without it the original formulas apply.
func _load_rules() -> void:
    var cfg: Dictionary = LevelData.get_level("whack", difficulty_level)
    var p: Dictionary = cfg.get("params", {})
    data_rules = not p.is_empty()
    if data_rules:
        round_seconds = float(p.get("round_seconds", ROUND_SECONDS))
        snake_chance = float(p.get("snake_chance", 0.0))
        visible_base = float(p.get("visible_base", 1.4))
        visible_decay = float(p.get("visible_decay", 0.009))
        visible_min = float(p.get("visible_min", 0.70))
        spawn_gap = float(p.get("spawn_gap", 0.15))
        max_active = clampi(int(p.get("max_active", 1)), 1, 3)
        snake_penalty = int(p.get("snake_penalty", 25))
        return
    var early_snakes := [0.0, 0.04, 0.07, 0.10, 0.13]
    var first_five_visibility := [2.0, 1.85, 1.7, 1.55, 1.4]
    round_seconds = ROUND_SECONDS
    snake_chance = early_snakes[difficulty_level - 1] if difficulty_level <= 5 else minf(0.29, 0.13 + float(difficulty_level - 5) * 0.015)
    visible_base = first_five_visibility[difficulty_level - 1] if difficulty_level <= 5 else 1.4 - float(difficulty_level - 5) * 0.05
    visible_decay = 0.008 if difficulty_level <= 5 else 0.009
    visible_min = 0.70
    spawn_gap = 0.15
    max_active = 1
    snake_penalty = 25

func _restart() -> void:
    difficulty_level = Difficulty.level("whack")
    _load_rules()
    playing = true
    seconds_left = round_seconds
    next_spawn = 0.4
    score = 0
    combo = 0
    hits = 0
    misses = 0
    _clear_target()
    message_label.text = "Level %d: Whack moles, avoid snakes!" % difficulty_level
    if max_active > 1:
        message_label.text = "Level %d: up to %d moles at once. Avoid snakes!" % [difficulty_level, max_active]
    _update_labels()
    set_process(true)

func _live_count() -> int:
    var count := 0
    for live in slot_live:
        if live:
            count += 1
    return count

func _refresh_primary() -> void:
    active_slot = -1
    active_decoy = false
    for i in range(slot_live.size()):
        if slot_live[i]:
            active_slot = i
            active_decoy = slot_decoy[i]
            return

func _process(delta: float) -> void:
    if not playing:
        return
    seconds_left -= delta
    if seconds_left <= 0.0:
        seconds_left = 0.0
        playing = false
        _clear_target()
        _update_labels()
        message_label.text = "Round finished! Opening rewards..."
        set_process(false)
        # Reward handling and level advancement belong to the shared results screen.
        finished.emit("whack", score, {"hits": hits, "misses": misses})
        return
    var cleared_now := false
    for i in range(slot_live.size()):
        if not slot_live[i]:
            continue
        slot_timer[i] -= delta
        if slot_timer[i] <= 0.0:
            if not slot_decoy[i]:
                combo = 0
                misses += 1
            _clear_slot(i)
            _after_clear()
            cleared_now = true
    if not cleared_now and _live_count() < max_active:
        next_spawn -= delta
        if next_spawn <= 0.0:
            _spawn()
    _update_labels()

# One mole: wait spawn_gap after it leaves. Several moles: keep any shorter pending wait.
func _after_clear() -> void:
    if max_active == 1:
        next_spawn = spawn_gap
    else:
        next_spawn = minf(next_spawn, spawn_gap)

func _spawn() -> void:
    var free: Array[int] = []
    for i in range(slot_live.size()):
        if not slot_live[i]:
            free.append(i)
    if free.is_empty():
        return
    var index: int = free[rng.randi_range(0, free.size() - 1)]
    var decoy: bool = rng.randf() < snake_chance
    slot_live[index] = true
    slot_decoy[index] = decoy
    slot_timer[index] = maxf(visible_min, visible_base - float(hits) * visible_decay)
    next_spawn = spawn_gap
    _refresh_primary()
    var b := slots[index]
    b.text = ""
    b.icon = SNAKE_IMAGE if decoy else MOLE_IMAGE
    b.add_theme_color_override("font_color", Color("#ffffff"))
    b.add_theme_stylebox_override("normal", _style(BAD if decoy else GOOD))
    b.add_theme_stylebox_override("hover", _style((BAD if decoy else GOOD).lightened(0.1)))

func _tap(index: int) -> void:
    if not playing:
        return
    if index >= 0 and index < slot_live.size() and slot_live[index]:
        if slot_decoy[index]:
            gameplay_sound.emit("oops")
            combo = 0
            score = maxi(0, score - snake_penalty)
            message_label.text = "Oops! You hit a snake: -%d" % snake_penalty
            message_label.add_theme_color_override("font_color", Color("#ff8eb8"))
        else:
            gameplay_sound.emit("collect")
            hits += 1
            combo += 1
            var points := 10 + mini(combo, 10) * 2
            score += points
            message_label.text = "COMBO x%d! +%d" % [combo, points] if combo >= 3 else "+%d points!" % points
            message_label.add_theme_color_override("font_color", Color("#fef08a") if combo >= 3 else Color("#a5f3fc"))
            var hit_pulse := create_tween()
            hit_pulse.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
            hit_pulse.tween_property(score_label, "scale", Vector2(1.22, 1.22), 0.10)
            hit_pulse.tween_property(score_label, "scale", Vector2.ONE, 0.20)
            # A quick golden pulse makes successful hits feel magical.
            var hit_button: Button = slots[index]
            hit_button.pivot_offset = hit_button.size * 0.5
            hit_button.scale = Vector2.ONE
            var slot_tween := create_tween()
            slot_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
            slot_tween.tween_property(hit_button, "scale", Vector2(1.10, 1.10), 0.09)
            slot_tween.tween_property(hit_button, "scale", Vector2.ONE, 0.17)
        _clear_slot(index)
        _after_clear()
    else:
        gameplay_sound.emit("oops")
        combo = 0
        misses += 1
        message_label.text = "Empty hole! Keep looking."
    _update_labels()

func _clear_slot(index: int) -> void:
    slot_live[index] = false
    slot_decoy[index] = false
    slot_timer[index] = 0.0
    var b := slots[index]
    b.text = ""
    b.icon = HOLE_IMAGE
    b.add_theme_stylebox_override("normal", _style(BASE))
    b.add_theme_stylebox_override("hover", _style(BASE.lightened(0.1)))
    _refresh_primary()

func _clear_target() -> void:
    if slot_live.size() != slots.size():
        slot_live.clear()
        slot_decoy.clear()
        slot_timer.clear()
        for i in range(slots.size()):
            slot_live.append(false)
            slot_decoy.append(false)
            slot_timer.append(0.0)
    for i in range(slots.size()):
        _clear_slot(i)

func _update_labels() -> void:
    level_label.text = "LEVEL %d" % difficulty_level
    time_label.text = "TIME %d" % ceili(seconds_left)
    score_label.text = "SCORE %d" % score
