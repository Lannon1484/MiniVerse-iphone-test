extends Control
class_name PerfectStack
const TextSize = preload("res://scripts/text_size.gd")
# Perfect Stack (balance version): blocks of different sizes and weights slide across the top; tap DROP BLOCK to place the
# current one (the next one is shown). The tower falls when the centre of mass of any block plus its load leaves what it
# stands on. Score = blocks placed. Rules: scripts/stack_rules.gd.
const FantasyObjects = preload("res://scripts/fantasy_arcade_objects.gd")
const StackPlayfield = preload("res://scripts/stack_playfield.gd")
const Difficulty = preload("res://scripts/difficulty.gd")
const GameWait = preload("res://scripts/game_wait.gd")
const LevelData = preload("res://scripts/level_data.gd")
const StackRules = preload("res://scripts/stack_rules.gd")
signal finished(game_id: String, score: int, extra: Dictionary)

var score := 0
var running := true
var difficulty_level: int = 1
var tower: Array = []
var block_x := 0.0
var direction := 1.0
var speed := 100.0
var current: Dictionary = {}
var next_block: Dictionary = {}
var rng := RandomNumberGenerator.new()
const LANE_PAD := 70.0           # the lane is the table plus 70 px each side, widened by LANE_SCALE
const LANE_SCALE := 1.35
var topple_delay := 0.9          # seconds the fall animation plays before the result is reported (tests set 0)
var min_margin := 1.0e9          # smallest stability margin seen this round (px)
var area
var score_label: Label
var hint: Label
# Level rules (data/levels/stack.json). These defaults are used only if the level file is missing.
var target_height := 5
var table_width := 270.0
var min_w := 110
var max_w := 150
var max_h := 30
var heavy_chance := 0.0
var grip := 16.0
var speed_gain := 4.0
var speed_cap := 160.0
var max_height := 20

func start_game():
    var root:=VBoxContainer.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_theme_constant_override("separation",10); add_child(root)
    var title:=Label.new(); title.text="PERFECT STACK"; title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; title.add_theme_font_size_override("font_size", TextSize.px(25)); title.add_theme_color_override("font_color",Color("#ffe19a")); root.add_child(title)
    var desc:=Label.new(); desc.text="Stack blocks of every size. Keep the tower from toppling."; desc.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; desc.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; desc.add_theme_color_override("font_color",Color("#e2e8ff")); root.add_child(desc)
    score_label=Label.new(); score_label.text="BLOCKS 0"; score_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; score_label.add_theme_font_size_override("font_size", TextSize.px(20)); score_label.add_theme_color_override("font_color",Color("#fbbf24")); root.add_child(score_label)
    area=StackPlayfield.new(); area.name="StackPlayfield"; area.size_flags_horizontal=Control.SIZE_EXPAND_FILL; area.size_flags_vertical=Control.SIZE_EXPAND_FILL; area.custom_minimum_size=Vector2(280, 400); area.clip_contents=true; root.add_child(area)
    hint=Label.new(); hint.text="Heavy blocks tip the tower. Balance the weight over what is below."; hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; hint.add_theme_color_override("font_color",Color("#e2e8ff")); root.add_child(hint)
    var buttons:=HBoxContainer.new(); root.add_child(buttons)
    var drop:=Button.new(); drop.text="DROP BLOCK"; drop.custom_minimum_size.y=60; drop.size_flags_horizontal=Control.SIZE_EXPAND_FILL; drop.add_theme_font_size_override("font_size", TextSize.px(18)); FantasyObjects.set_text_color(drop, Color("#17172b")); drop.add_theme_stylebox_override("pressed",_button_style(Color("#e0a316"))); drop.add_theme_stylebox_override("normal",_button_style(Color("#fbbf24"))); drop.add_theme_stylebox_override("hover",_button_style(Color("#fde68a"))); drop.pressed.connect(_drop); buttons.add_child(drop)
    var reset:=Button.new(); reset.text="RESTART"; reset.custom_minimum_size.y=60; reset.add_theme_stylebox_override("normal",_button_style(Color("#252b4c"))); reset.add_theme_stylebox_override("hover",_button_style(Color("#353d66"))); reset.pressed.connect(_restart); buttons.add_child(reset)
    # Wait for the container layout pass so area.size is valid before the table is placed.
    _setup_after_layout()

func _setup_after_layout():
    await get_tree().process_frame
    await get_tree().process_frame
    _restart()

func _load_rules() -> void:
    var cfg: Dictionary = LevelData.get_level("stack", difficulty_level)
    var p: Dictionary = cfg.get("params", {})
    if p.is_empty():
        return
    target_height = LevelData.goal_score("stack", difficulty_level)
    table_width = float(p.get("table_width", 270.0))
    min_w = int(p.get("min_w", 110))
    max_w = maxi(min_w, int(p.get("max_w", 150)))
    max_h = maxi(24, int(p.get("max_h", 30)))
    heavy_chance = clampf(float(p.get("heavy_chance", 0.0)), 0.0, 0.6)
    grip = maxf(0.0, float(p.get("grip", 16.0)))
    speed = float(p.get("speed_start", 100.0))
    speed_gain = float(p.get("speed_gain", 4.0))
    speed_cap = float(p.get("speed_cap", 160.0))
    max_height = maxi(5, int(p.get("max_height", 20)))

# Draws the next block: width and height are whole px inside the level's ranges, heavy with probability heavy_chance.
func _draw_block() -> Dictionary:
    var w: float = float(rng.randi_range(min_w, max_w))
    var h: float = float(rng.randi_range(24, max_h))
    var heavy: bool = rng.randf() < heavy_chance
    if is_instance_valid(area) and area.size.x > 0.0:
        w = minf(w, area.size.x * 0.45)
    return {"w": w, "h": h, "heavy": heavy, "m": StackRules.block_mass(w, h, heavy)}

func _restart():
    if not is_instance_valid(area) or area.size.x <= 0.0:
        _setup_after_layout()
        return
    difficulty_level = Difficulty.level("stack")
    rng.randomize()
    _load_rules()
    score = 0
    running = true
    direction = 1.0
    min_margin = 1.0e9
    var table_w: float = minf(table_width, area.size.x - 20.0)
    tower.clear()
    tower.append(StackRules.make_table(area.size.x, table_w))
    current = _draw_block()
    next_block = _draw_block()
    block_x = _lane().x
    score_label.text = "BLOCKS 0 / %d" % target_height
    hint.text = "The block slides by itself. Tap DROP BLOCK to place it. The first block always lands on the table."
    area.reset_effects()
    _sync_playfield()

func _process(delta):
    if not running or not is_instance_valid(area) or current.is_empty():
        return
    block_x += direction * speed * delta
    var lane: Vector2 = _lane()
    var max_x: float = maxf(lane.x, lane.y - float(current["w"]))
    if block_x < lane.x:
        block_x = lane.x
        direction = 1.0
    if block_x > max_x:
        block_x = max_x
        direction = -1.0
    _sync_playfield()

# Left and right ends of the block's travel: a lane around the table (table + 70 px each side, x1.35).
func _lane() -> Vector2:
    var left := 0.0
    var right: float = area.size.x if is_instance_valid(area) else 540.0
    if not tower.is_empty():
        var lane_w: float = (float(tower[0]["w"]) + 2.0 * LANE_PAD) * LANE_SCALE
        var centre: float = float(tower[0]["x"]) + float(tower[0]["w"]) * 0.5
        left = maxf(0.0, centre - lane_w * 0.5)
        right = minf(right, centre + lane_w * 0.5)
    return Vector2(left, right)

func _sync_playfield():
    if not is_instance_valid(area):
        return
    area.tower = tower
    area.moving = {"x": block_x, "w": current.get("w", 0.0), "h": current.get("h", 0.0), "heavy": current.get("heavy", false)}
    area.next_block = next_block
    area.running = running
    area.queue_redraw()

func _drop():
    if not running or tower.is_empty():
        hint.text = "Round ended. Press RESTART to play again."
        return
    if area.size.x <= 0.0:
        hint.text = "Preparing playfield… try DROP again in a moment."
        _setup_after_layout()
        return
    var w: float = float(current["w"])
    # The first block always lands centred on the table so the opening drop cannot fail.
    if score == 0:
        block_x = float(tower[0]["x"]) + float(tower[0]["w"]) * 0.5 - w * 0.5
    var idx: int = StackRules.place(tower, block_x, w, float(current["h"]), float(current["m"]), bool(current["heavy"]))
    if idx < 0:
        # Missed the whole tower: the block just falls away.
        area.start_miss(block_x, w, float(current["h"]), bool(current["heavy"]))
        _end_round("Missed the tower! Final tower: %d blocks." % score, false)
        return
    var bad: int = StackRules.first_unstable(tower, grip)
    if bad >= 0:
        var direction_of_fall: float = 1.0 if float(StackRules.subtree(tower, bad)["com"]) > float(tower[bad]["x"]) + float(tower[bad]["w"]) * 0.5 else -1.0
        area.start_topple(StackRules.falling_set(tower, bad), direction_of_fall)
        _end_round("The tower toppled! It held %d blocks." % score, false)
        return
    score += 1
    speed = minf(speed_cap, speed + speed_gain)
    var margin: float = StackRules.tower_margin(tower, grip)
    min_margin = minf(min_margin, margin)
    var placed: Dictionary = tower[tower.size() - 1]
    area.trigger_drop_effect(float(placed["x"]) + float(placed["w"]) * 0.5, float(placed["y"]) + float(placed["h"]) * 0.5)
    area.set_wobble(clampf(1.0 - margin / 14.0, 0.0, 1.0))
    score_label.text = "BLOCKS %d / %d" % [score, target_height]
    if margin < 5.0:
        hint.text = "DANGER! The tower is about to tip. Balance the next block carefully."
        hint.add_theme_color_override("font_color", Color("#fca5a5"))
    elif margin < 14.0:
        hint.text = "WOBBLY! Put the next block over the middle."
        hint.add_theme_color_override("font_color", Color("#fde68a"))
    else:
        hint.text = "STURDY! Block %d placed." % score
        hint.add_theme_color_override("font_color", Color("#a5f3fc"))
    score_label.scale = Vector2(0.85, 0.85)
    var score_tween := create_tween()
    score_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    score_tween.tween_property(score_label, "scale", Vector2(1.12, 1.12), 0.10)
    score_tween.tween_property(score_label, "scale", Vector2.ONE, 0.14)
    if score >= max_height:
        _end_round("Tower complete! %d blocks stand." % score, true)
        return
    current = next_block
    next_block = _draw_block()
    var lane_now: Vector2 = _lane()
    block_x = clampf(block_x, lane_now.x, maxf(lane_now.x, lane_now.y - float(current["w"])))
    _sync_playfield()

func _end_round(message: String, completed: bool) -> void:
    running = false
    hint.text = message
    _sync_playfield()
    var extra := {"height": score, "blocks": score, "completed_tower": completed, "toppled": not completed, "min_margin": snappedf(minf(min_margin, 999.0), 0.1)}
    if topple_delay > 0.0 and not completed and is_inside_tree():
        await GameWait.seconds(self, topple_delay)
    finished.emit("stack", score, extra)

func _button_style(c: Color) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = c
    s.corner_radius_top_left = 14
    s.corner_radius_top_right = 14
    s.corner_radius_bottom_left = 14
    s.corner_radius_bottom_right = 14
    s.content_margin_left = 12
    s.content_margin_right = 12
    s.content_margin_top = 10
    s.content_margin_bottom = 10
    return s
