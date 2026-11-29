extends Control
const TextSize = preload("res://scripts/text_size.gd")
const FantasyObjects = preload("res://scripts/fantasy_arcade_objects.gd")
const GameplayPop = preload("res://scripts/gameplay_pop.gd")
signal finished(game_id: String, score: int, extra: Dictionary)

const SKY := Color("#142755")
const AQUA := Color("#76e6c3")
const GOLD := Color("#ffe18c")
const WIDTH := 360.0
const HEIGHT := 610.0
const GRAVITY := 1150.0
const JUMP := -525.0
const SPEED := 235.0
const Difficulty = preload("res://scripts/difficulty.gd")
const LevelData = preload("res://scripts/level_data.gd")
var difficulty_level: int = 1

# Level data (Phase 30). goal 0 = no data for this level: the original endless rules apply.
var goal: int = 0
var three_score: int = 0
var gap: float = 85.0
var gap_jitter: float = 0.0
var drift: float = 115.0
var half: float = 49.0
var mover_chance: float = 0.0
var crumble_chance: float = 0.0
var mover_amp: float = 50.0
var mover_w: float = 1.2
var star_chance: float = 0.55
var star_value: int = 25
# One entry per platform in `platforms`: kind 0 normal, 1 moving, 2 crumbling; base_x; phase; broke_at (-1 = still whole); gone;
# back_at (when a crumbling platform last came back, if it has).
var plat_info: Array = []
var clock: float = 0.0
var star_points: int = 0
var goal_reached: bool = false

var player := Vector2(180, 440)
var velocity := Vector2.ZERO
var platforms: Array[Vector2] = []
var stars: Array[Vector2] = []
var camera_y := 0.0
var highest := 0.0
var score := 0
var running := false
var left_down := false
var right_down := false
var drag_direction := 0.0
var touch_start := Vector2.ZERO
var rng := RandomNumberGenerator.new()
var arena: HopperArena
var score_label: Label
var message: Label
var finished_once := false

func start_game() -> void:
    rng.randomize()
    var layout := VBoxContainer.new()
    layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    layout.add_theme_constant_override("separation", 8)
    add_child(layout)
    var title := Label.new()
    title.text = "SKY HOPPER"
    title.visible = false    # the bar above the game already shows it
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", TextSize.px(26))
    title.add_theme_color_override("font_color", GOLD)
    layout.add_child(title)
    score_label = Label.new()
    score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    score_label.add_theme_font_size_override("font_size", TextSize.px(19))
    layout.add_child(score_label)
    arena = HopperArena.new()
    arena.clip_contents = true
    arena.owner_game = self
    arena.custom_minimum_size = Vector2(0, 589)
    arena.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    arena.size_flags_vertical = Control.SIZE_EXPAND_FILL
    arena.mouse_filter = Control.MOUSE_FILTER_STOP
    arena.gui_input.connect(_arena_input)
    layout.add_child(arena)
    message = Label.new()
    message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    message.text = "Hold LEFT / RIGHT or drag across the sky"
    layout.add_child(message)
    var controls := HBoxContainer.new()
    controls.add_theme_constant_override("separation", 12)
    layout.add_child(controls)
    for sign in [-1, 1]:
        var button := Button.new()
        FantasyObjects.style_button(button, true)
        button.text = "LEFT" if sign == -1 else "RIGHT"
        button.custom_minimum_size.y = 82
        button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        button.add_theme_font_size_override("font_size", TextSize.px(24))
        controls.add_child(button)
        button.button_down.connect(_set_button.bind(sign, true))
        button.button_up.connect(_set_button.bind(sign, false))
    var run_buttons := HBoxContainer.new()
    run_buttons.add_theme_constant_override("separation", 12)
    layout.add_child(run_buttons)
    var restart := Button.new()
    restart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    FantasyObjects.style_button(restart, false)
    restart.text = "NEW RUN"
    restart.custom_minimum_size.y = 52
    restart.pressed.connect(_restart)
    run_buttons.add_child(restart)
    var finish_button := Button.new()
    FantasyObjects.style_button(finish_button, false)
    finish_button.text = "FINISH RUN & CLAIM SCORE"
    finish_button.custom_minimum_size.y = 52
    finish_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    finish_button.pressed.connect(_finish_run)
    run_buttons.add_child(finish_button)
    _restart()

# Reads this level's rules. Without level data the original values are used.
func _load_level() -> void:
    goal = 0
    three_score = 0
    gap_jitter = 0.0
    half = 49.0
    mover_chance = 0.0
    crumble_chance = 0.0
    var params: Dictionary = LevelData.get_level("hopper", difficulty_level).get("params", {})
    if params.has("gap"):
        var cfg: Dictionary = LevelData.get_level("hopper", difficulty_level)
        goal = int(cfg.get("goal_score", 0))
        three_score = int(cfg.get("stars", {}).get("three_score", goal))
        gap = float(params["gap"])
        gap_jitter = float(params.get("gap_jitter", 0.0))
        drift = float(params.get("drift", 70.0))
        half = float(params.get("half", 49.0))
        mover_chance = float(params.get("mover_chance", 0.0))
        crumble_chance = float(params.get("crumble_chance", 0.0))
        mover_amp = float(params.get("mover_amp", 50.0))
        mover_w = float(params.get("mover_w", 1.2))
        star_chance = float(params.get("star_chance", 0.5))
        star_value = int(params.get("star_value", 25))

# Adds one platform (and maybe a star) above the highest one.
func _add_platform() -> void:
    var last: Vector2 = platforms.back()
    var last_info: Dictionary = plat_info.back()
    var index: int = platforms.size()
    var y: float
    var x: float
    var kind: int = 0
    if goal > 0:
        y = last.y - (gap + rng.randf_range(-gap_jitter, gap_jitter))
        var shift: float = 0.0 if index <= 2 else rng.randf_range(-drift, drift)
        x = clampf(float(last_info["base_x"]) + shift, 75.0, 285.0)
        if index > 2 and int(last_info["kind"]) != 2:
            var roll: float = rng.randf()
            if roll < mover_chance:
                kind = 1
            elif roll < mover_chance + crumble_chance:
                kind = 2
        if rng.randf() < star_chance:
            stars.append(Vector2(x, y - 49.0))
    else:
        y = last.y - _platform_spacing()
        # The original game used +-70 px for the first 30 platforms and +-115 px after that.
        var legacy_range: float = 70.0 if index < 30 else 115.0
        var legacy_drift: float = 0.0 if index <= 2 else rng.randf_range(-legacy_range, legacy_range)
        x = clampf(float(last_info["base_x"]) + legacy_drift, 70.0, 290.0)
        if rng.randf() < 0.55:
            stars.append(Vector2(x, y - 49.0))
    platforms.append(Vector2(x, y))
    plat_info.append({"kind": kind, "base_x": x, "phase": rng.randf_range(0.0, TAU), "broke_at": -1.0, "gone": false})

func _restart() -> void:
    difficulty_level = Difficulty.level("hopper")
    _load_level()
    player = Vector2(180, 440)
    velocity = Vector2(0, JUMP)
    platforms = [Vector2(180, 495)]
    plat_info = [{"kind": 0, "base_x": 180.0, "phase": 0.0, "broke_at": -1.0, "gone": false}]
    stars.clear()
    clock = 0.0
    star_points = 0
    goal_reached = false
    for i in range(1, 30):
        _add_platform()
    camera_y = 0.0
    highest = player.y
    score = 0
    running = true
    finished_once = false
    left_down = false
    right_down = false
    drag_direction = 0
    if goal > 0:
        message.text = "LEVEL %d  |  Climb to %d points!" % [difficulty_level, goal]
    else:
        message.text = "LEVEL %d  |  Bounce automatically • Steer to islands" % difficulty_level
    _refresh()

func _platform_spacing() -> float:
    # Five introductory levels: 85, 91, 97, 103, 109 pixels.
    # Later levels cap at 112 to stay within jump reach.
    return minf(112.0, 85.0 + float(difficulty_level - 1) * 6.0)

func _set_button(sign: int, down: bool) -> void:
    if sign < 0:
        left_down = down
    else:
        right_down = down

func _arena_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            touch_start = event.position
            drag_direction = -1.0 if event.position.x < arena.size.x * 0.5 else 1.0
        else:
            drag_direction = 0.0
    elif event is InputEventScreenDrag:
        drag_direction = clampf(event.relative.x / 12.0, -1.0, 1.0)
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        drag_direction = (-1.0 if event.position.x < arena.size.x * 0.5 else 1.0) if event.pressed else 0.0
    elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
        drag_direction = -1.0 if event.position.x < arena.size.x * 0.5 else 1.0

func _physics_process(delta: float) -> void:
    if not running:
        return
    var steering: float = float(int(right_down) - int(left_down))
    if absf(drag_direction) > 0.05:
        steering = drag_direction
    if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
        steering = -1.0
    if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
        steering = 1.0
    player.x = wrapf(player.x + steering * SPEED * delta, 8.0, WIDTH - 8.0)
    clock += delta
    _update_platforms()
    var old_y: float = player.y
    velocity.y += GRAVITY * delta
    player.y += velocity.y * delta
    if velocity.y > 0.0:
        for i in range(platforms.size()):
            var platform: Vector2 = platforms[i]
            if bool(plat_info[i]["gone"]):
                continue
            if old_y + 15.0 <= platform.y and player.y + 15.0 >= platform.y and absf(player.x - platform.x) < half:
                player.y = platform.y - 15.0
                velocity.y = JUMP
                if int(plat_info[i]["kind"]) == 2:
                    plat_info[i]["broke_at"] = clock
                _restore_next(i)
                break
    if player.y < highest:
        highest = player.y
    camera_y = minf(camera_y, player.y - 260.0)
    for i in range(stars.size() - 1, -1, -1):
        if player.distance_to(stars[i]) < 30.0:
            stars.remove_at(i)
            if goal > 0:
                star_points += star_value
                GameplayPop.celebrate(message, "STAR COLLECTED!  +%d" % star_value, GOLD)
            else:
                score += 75
                GameplayPop.celebrate(message, "STAR COLLECTED!  +75", GOLD)
    if goal > 0:
        score = int((440.0 - highest) / 6.0) + star_points
    else:
        score = maxi(score, int((440.0 - highest) / 6.0))
    if goal > 0 and score >= goal and not goal_reached:
        goal_reached = true
        GameplayPop.celebrate(message, "SUMMIT REACHED!  Climb on for 3 stars", GOLD)
    if goal > 0 and score >= three_score and running:
        _refresh()
        _finish_run()
        return
    if player.y - camera_y > HEIGHT + 60:
        _game_over()
        return
    # Extend the sky indefinitely as the player climbs.
    if platforms.back().y > camera_y - 250.0:
        for i in range(12):
            _add_platform()
    _refresh()

# A jump can never cross two gaps, so a player who falls below a used crumbling platform has no way back up.
# That platform comes back when they land just below it, and crumbles again after one more bounce.
func _restore_next(landed: int) -> void:
    var next: int = landed + 1
    if next >= plat_info.size() or not bool(plat_info[next]["gone"]):
        return
    plat_info[next]["gone"] = false
    plat_info[next]["broke_at"] = -1.0
    plat_info[next]["back_at"] = clock
    GameplayPop.celebrate(message, "PLATFORM RESTORED!", GOLD)

# Moving platforms slide around their base position; crumbling ones vanish shortly after being bounced on.
func _update_platforms() -> void:
    for i in range(platforms.size()):
        var info: Dictionary = plat_info[i]
        var kind: int = int(info["kind"])
        if kind == 1:
            platforms[i] = Vector2(float(info["base_x"]) + mover_amp * sin(clock * mover_w + float(info["phase"])), platforms[i].y)
        elif kind == 2 and float(info["broke_at"]) >= 0.0 and clock - float(info["broke_at"]) > 0.18:
            info["gone"] = true

func _refresh() -> void:
    if is_instance_valid(score_label):
        if goal > 0:
            score_label.text = "SCORE  %d / %d   •   HEIGHT  %dm" % [score, goal, maxi(0, int((440.0 - highest) / 10.0))]
        else:
            score_label.text = "SCORE  %d   •   HEIGHT  %dm" % [score, maxi(0, int((440.0 - highest) / 10.0))]
    if is_instance_valid(arena):
        arena.queue_redraw()

func _game_over() -> void:
    if finished_once:
        return
    running = false
    finished_once = true
    message.text = "You fell! Tap NEW RUN to retry, or FINISH RUN to claim your score."
    _refresh()

func _finish_run() -> void:
    # Only an explicit finish action leaves Sky Hopper. A missed platform
    # must never unexpectedly send the player to the lobby/results.
    if finished_once and running:
        return
    running = false
    finished_once = true
    finished.emit("hopper", score, {"coins": maxi(5, int(score / 80.0)), "xp": 35, "goal": goal, "completed": goal == 0 or score >= goal})

class HopperArena extends Control:
    var owner_game: Control
    func _draw() -> void:
        var g = owner_game
        if g == null:
            return
        var scale_factor: float = minf(size.x / WIDTH, size.y / HEIGHT)
        var offset: Vector2 = (size - Vector2(WIDTH, HEIGHT) * scale_factor) * 0.5
        draw_rect(Rect2(Vector2.ZERO, size), Color("#35206f"), true)
        # Decorative sky glow and a gold-framed arcade playfield.
        draw_circle(offset + Vector2(WIDTH * 0.62, HEIGHT * 0.22) * scale_factor, 105.0 * scale_factor, Color("#bc76ff", 0.12))
        # Darker sides make the part you can move in stand out.
        for side_x in [0.0, size.x - offset.x]:
            draw_rect(Rect2(side_x, 0.0, offset.x, size.y), Color("#130a35", 0.6), true)
        draw_rect(Rect2(offset, Vector2(WIDTH, HEIGHT) * scale_factor), Color("#ffd77e", 0.62), false, 3.0)
        for i in range(22):
            var sx: float = fposmod(float(i * 97), WIDTH)
            var sy: float = fposmod(float(i * 167) - g.camera_y * 0.17, HEIGHT)
            draw_circle(offset + Vector2(sx, sy) * scale_factor, 2.0 * scale_factor, Color("#c2e9ff", 0.55))
        for pi in range(g.platforms.size()):
            var platform: Vector2 = g.platforms[pi]
            var info: Dictionary = g.plat_info[pi]
            if bool(info["gone"]):
                continue
            var y: float = platform.y - g.camera_y
            if y < -50 or y > HEIGHT + 50:
                continue
            var pos: Vector2 = offset + Vector2(platform.x, y) * scale_factor
            var hw: float = g.half
            var kind: int = int(info["kind"])
            var top_color := Color("#7bf3e7")        # normal
            var side_color := Color("#8762b3")
            if kind == 1:
                top_color = Color("#9bb8ff")         # moving: blue
            elif kind == 2:
                top_color = Color("#ffb86b")         # crumbling: orange, turns red as it breaks
                if float(info["broke_at"]) >= 0.0:
                    top_color = Color("#ff6b5e")
            # A short glow shows which platform came back.
            var glow: float = 1.0 - (g.clock - float(info.get("back_at", -10.0))) / 0.8
            if glow > 0.0:
                draw_rect(Rect2(pos + Vector2(-hw - 8.0, -16.0) * scale_factor, Vector2(hw * 2.0 + 16.0, 40.0) * scale_factor), Color("#fff3a5", 0.75 * glow), true)
            draw_rect(Rect2(pos + Vector2(-hw, -2) * scale_factor, Vector2(hw * 2.0, 18) * scale_factor), side_color, true)
            draw_rect(Rect2(pos + Vector2(-hw, -7) * scale_factor, Vector2(hw * 2.0, 10) * scale_factor), top_color, true)
            draw_line(pos + Vector2(-hw + 1.0, -8) * scale_factor, pos + Vector2(hw - 1.0, -8) * scale_factor, Color("#ffe3a0"), 3.0 * scale_factor)
            draw_circle(pos + Vector2(-hw + 14.0, -9) * scale_factor, 5 * scale_factor, Color("#d3ffe3"))
            if kind == 2:
                draw_line(pos + Vector2(-4, -7) * scale_factor, pos + Vector2(2, 8) * scale_factor, Color("#7a3d2a"), 2.0 * scale_factor)
        for star in g.stars:
            var y: float = star.y - g.camera_y
            if y < -40 or y > HEIGHT + 40:
                continue
            var pos: Vector2 = offset + Vector2(star.x, y) * scale_factor
            var shimmer: float = 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.006 + pos.x * 0.03)
            draw_circle(pos, (13.0 + shimmer * 5.0) * scale_factor, Color("#fff3a5", 0.15 + shimmer * 0.20))
            draw_circle(pos, 10 * scale_factor, Color("#ffe5a0"))
            draw_circle(pos, 7 * scale_factor, GOLD)
            draw_circle(pos + Vector2(-2, -2) * scale_factor, 2 * scale_factor, Color.WHITE)
        var hero: Vector2 = offset + Vector2(g.player.x, g.player.y - g.camera_y) * scale_factor
        var trail_dir: float = -1.0 if g.velocity.x >= 0.0 else 1.0
        draw_circle(hero + Vector2(trail_dir * 18.0, 8.0) * scale_factor, 6.0 * scale_factor, Color("#ffe6a8", 0.30))
        draw_circle(hero + Vector2(trail_dir * 27.0, 12.0) * scale_factor, 3.5 * scale_factor, Color("#b4f8ff", 0.42))
        draw_circle(hero, 18 * scale_factor, Color("#ffa8dd", 0.22))
        draw_circle(hero, 15 * scale_factor, Color("#ffe3a2"))
        draw_circle(hero, 12 * scale_factor, Color("#ff8bc9"))
        draw_circle(hero + Vector2(-5, -3) * scale_factor, 2.4 * scale_factor, Color("#213454"))
        draw_circle(hero + Vector2(5, -3) * scale_factor, 2.4 * scale_factor, Color("#213454"))
        draw_arc(hero, 13 * scale_factor, 0, TAU, 32, Color("#ffffff", 0.8), 1.5 * scale_factor)
