extends SceneTree
# Launches a single minigame in isolation without touching saved progression.
const Difficulty = preload("res://scripts/difficulty.gd")
const GAME_SCRIPTS := {
    "fast": "fast_fingers.gd", "merge": "number_merge.gd",
    "stack": "perfect_stack.gd", "memory": "memory_match.gd",
    "whack": "whack_a_mole.gd", "sort": "color_sort.gd",
    "snake": "neon_snake.gd", "dots": "connect_dots.gd",
    "hopper": "sky_hopper.gd", "rhythm": "rhythm_rush.gd",
    "dodge": "neon_dodge.gd", "slide": "tile_slide.gd",
    "fruit": "fruit_catch.gd", "bubble": "bubble_burst.gd",
    "runner": "rune_runner.gd", "gems": "gem_blocks.gd", "forge": "forge_master.gd",
    "pulse": "games/pulse_pop.gd", "clock": "games/stop_the_clock.gd", "lights": "games/lantern_lights.gd", "pipes": "games/pipe_flow.gd", "slicer": "games/crystal_slicer.gd", "echo": "games/echo_tiles.gd", "flood": "games/paint_flood.gd", "glide": "games/ice_glide.gd", "mender": "games/meteor_mender.gd", "lift": "games/lantern_lift.gd", "sorter": "games/gate_sorter.gd", "flash": "games/flash_count.gd", "swap": "games/crystal_swap.gd", "mirror": "games/mirror_maze.gd", "runes": "games/rune_squares.gd", "trail": "games/number_trail.gd", "blocks": "games/block_fit.gd", "orbit": "games/orbit_shot.gd", "cove": "games/cannon_cove.gd", "golf": "games/meadow_golf.gd", "bricks": "games/bounce_bricks.gd", "sprites": "games/sling_sprites.gd", "rally": "games/ricochet_rally.gd", "guard": "games/star_guard.gd", "maze": "games/treasure_maze.gd", "herd": "games/herd_home.gd", "lane": "games/lane_defender.gd", "bumper": "games/bumper_bounce.gd", "claw": "games/claw_grab.gd", "pyramid": "games/pair_pyramid.gd", "blend": "games/color_blend.gd", "bridges": "games/number_bridges.gd", "dice": "games/dice_quest.gd"
}

func _initialize() -> void:
    call_deferred("_run_test")

func _run_test() -> void:
    var game_id := ""
    var test_level := 3
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--game="):
            game_id = arg.trim_prefix("--game=")
        elif arg.begins_with("--level="):
            test_level = int(arg.trim_prefix("--level="))
    if not GAME_SCRIPTS.has(game_id) or test_level < 1 or test_level > 50:
        push_error("QA_FAIL invalid game or level: %s %d" % [game_id, test_level])
        quit(2)
        return
    print("QA_BEGIN game=%s level=%d" % [game_id, test_level])
    Difficulty.set_retry_level(game_id, test_level)
    var path: String = "res://scripts/" + GAME_SCRIPTS[game_id]
    var game_script: Script = load(path)
    if game_script == null or not game_script.can_instantiate():
        push_error("QA_FAIL cannot instantiate: " + path)
        quit(3)
        return
    var game = game_script.new()
    if not game is Control:
        push_error("QA_FAIL script is not a Control: " + path)
        quit(4)
        return
    var holder := Control.new()
    holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(holder)
    holder.add_child(game)
    game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    if not game.has_method("start_game"):
        push_error("QA_FAIL missing start_game: " + path)
        quit(5)
        return
    game.start_game()
    # Allow deferred initialization, timers, and UI layout to execute.
    for i in range(24):
        await process_frame
    if not is_instance_valid(game) or game.get_child_count() == 0:
        push_error("QA_FAIL game missing or empty: " + path)
        quit(6)
        return
    if Difficulty.level(game_id) != test_level:
        push_error("QA_FAIL difficulty mismatch: " + path)
        quit(7)
        return
    print("QA_PASS game=%s level=%d children=%d" % [game_id, test_level, game.get_child_count()])
    Difficulty.clear_retry_level(game_id)
    quit(0)
