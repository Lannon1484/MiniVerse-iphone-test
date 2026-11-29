extends Control
# Developer playground: play any level (1-50) of a converted game directly.
# Nothing here touches your save file or real level progress.
const LevelData = preload("res://scripts/level_data.gd")
const Difficulty = preload("res://scripts/difficulty.gd")
const Memory = preload("res://scripts/memory_match.gd")
const Forge = preload("res://scripts/forge_master.gd")
const Fast = preload("res://scripts/fast_fingers.gd")
const Whack = preload("res://scripts/whack_a_mole.gd")
const Merge = preload("res://scripts/number_merge.gd")
const Stack = preload("res://scripts/perfect_stack.gd")
const Sort = preload("res://scripts/color_sort.gd")
const Snake = preload("res://scripts/neon_snake.gd")
const Dots = preload("res://scripts/connect_dots.gd")
const Hopper = preload("res://scripts/sky_hopper.gd")
const Rhythm = preload("res://scripts/rhythm_rush.gd")
const Dodge = preload("res://scripts/neon_dodge.gd")
const Slide = preload("res://scripts/tile_slide.gd")
const Fruit = preload("res://scripts/fruit_catch.gd")
const Bubble = preload("res://scripts/bubble_burst.gd")
const Runner = preload("res://scripts/rune_runner.gd")
const Gems = preload("res://scripts/gem_blocks.gd")
const GameRegistry = preload("res://scripts/game_registry.gd")
const GAME_IDS := ["memory", "forge", "fast", "whack", "merge", "stack", "sort", "snake", "dots", "hopper", "rhythm", "dodge", "slide", "fruit", "bubble", "runner", "gems", "pulse", "clock", "lights", "pipes", "slicer", "echo", "flood", "glide", "mender", "lift", "sorter", "flash", "swap", "mirror", "runes", "trail", "blocks", "orbit", "cove", "golf", "bricks", "sprites", "rally", "guard", "maze", "herd", "lane", "bumper", "claw", "pyramid", "blend", "bridges", "dice"]
const GAME_NAMES := ["Memory Match", "Forge Master", "Fast Fingers", "Whack-a-Mole", "Number Merge", "Perfect Stack", "Color Sort", "Neon Snake", "Connect Dots", "Sky Hopper", "Rhythm Rush", "Neon Dodge", "Tile Slide", "Fruit Catch", "Bubble Burst", "Rune Runner", "Gem Blocks", "Pulse Pop", "Stop the Clock", "Lantern Lights", "Pipe Flow", "Crystal Slicer", "Echo Tiles", "Paint Flood", "Ice Glide", "Meteor Mender", "Lantern Lift", "Gate Sorter", "Flash Count", "Crystal Swap", "Mirror Maze", "Rune Squares", "Number Trail", "Block Fit", "Orbit Shot", "Cannon Cove", "Meadow Golf", "Bounce Bricks", "Sling Sprites", "Ricochet Rally", "Star Guard", "Treasure Maze", "Herd Home", "Lane Defender", "Bumper Bounce", "Claw Grab", "Pair Pyramid", "Color Blend", "Number Bridges", "Dice Quest"]
const SCORE_GAMES := ["forge", "fast", "whack", "merge", "stack", "snake", "hopper", "rhythm", "dodge", "fruit", "bubble", "runner", "gems", "pulse", "clock", "slicer", "mender", "lift", "sorter", "flash", "orbit", "cove", "bricks", "guard", "lane", "bumper", "claw"]

var game_box: OptionButton
var level_box: SpinBox
var info: Label
var holder: Control
var current: Control

func _ready() -> void:
    preload("res://scripts/symbol_font.gd").install()
    var bg := ColorRect.new()
    bg.color = Color("#17152f")
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(bg)
    var column := VBoxContainer.new()
    column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    column.offset_left = 14
    column.offset_right = -14
    column.offset_top = 14
    column.offset_bottom = -14
    column.add_theme_constant_override("separation", 10)
    add_child(column)
    var bar := HBoxContainer.new()
    bar.add_theme_constant_override("separation", 10)
    column.add_child(bar)
    game_box = OptionButton.new()
    for game_name in GAME_NAMES:
        game_box.add_item(game_name)
    game_box.custom_minimum_size = Vector2(190, 56)
    bar.add_child(game_box)
    level_box = SpinBox.new()
    level_box.min_value = 1
    level_box.max_value = 50
    level_box.value = 1
    level_box.custom_minimum_size = Vector2(120, 56)
    bar.add_child(level_box)
    var start := Button.new()
    start.text = "START"
    start.custom_minimum_size = Vector2(130, 56)
    start.pressed.connect(_start_level)
    bar.add_child(start)
    info = Label.new()
    info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    info.add_theme_color_override("font_color", Color("#ffd15a"))
    info.text = "Pick a game and level, then press START. (Playground only: nothing is saved.)"
    column.add_child(info)
    holder = Control.new()
    holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
    holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    column.add_child(holder)

func _start_level() -> void:
    var game_id: String = GAME_IDS[game_box.selected]
    var level: int = int(level_box.value)
    if is_instance_valid(current):
        current.queue_free()
    Difficulty.set_retry_level(game_id, level)
    var cfg: Dictionary = LevelData.get_level(game_id, level)
    info.text = "%s level %d (%s): %s" % [GAME_NAMES[game_box.selected], level, str(cfg.get("tier", "?")), str(cfg.get("objective", ""))]
    match game_id:
        "memory":
            current = Memory.new()
        "forge":
            current = Forge.new()
        "fast":
            current = Fast.new()
        "merge":
            current = Merge.new()
        "stack":
            current = Stack.new()
        "sort":
            current = Sort.new()
        "snake":
            current = Snake.new()
        "dots":
            current = Dots.new()
        "hopper":
            current = Hopper.new()
        "rhythm":
            current = Rhythm.new()
        "dodge":
            current = Dodge.new()
        "slide":
            current = Slide.new()
        "fruit":
            current = Fruit.new()
        "bubble":
            current = Bubble.new()
        "runner":
            current = Runner.new()
        "gems":
            current = Gems.new()
        _:
            current = GameRegistry.create(game_id) if GameRegistry.has(game_id) else Whack.new()
    current.finished.connect(_on_finished.bind(level))
    holder.add_child(current)
    current.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    current.start_game()

func _on_finished(id: String, score: int, extra: Dictionary, level: int) -> void:
    var won: bool = bool(extra.get("completed", true))
    if id in SCORE_GAMES:
        won = score >= LevelData.goal_score(id, level)
    var star_input: Dictionary = extra.duplicate()
    star_input["score"] = score
    var stars: int = maxi(1, LevelData.stars_from_result(id, level, star_input))
    if won:
        info.text = "LEVEL %d CLEARED  |  %d star%s  |  score %d. Press START to replay." % [level, stars, "" if stars == 1 else "s", score]
    else:
        var why: String = str(extra.get("reason", ""))
        if id in SCORE_GAMES:
            why = ("needed a %d-block tower" if id == "stack" else "needed %d points") % LevelData.goal_score(id, level)
        info.text = "LEVEL %d FAILED (%s)  |  score %d. Press START to retry." % [level, why, score]
