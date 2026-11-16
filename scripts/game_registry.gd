extends RefCounted
# Phase 49: the list of games built on the shared new-game framework (scripts/games/).
# Adding a game = a game script, a rules script, a level file (data/levels/<id>.json) and one entry here.
#
# The rules scripts are preloaded here because LevelData asks them to validate levels. The game scripts are NOT preloaded:
# they use LevelData themselves, and two scripts that preload each other make Godot refuse to parse either one.

const PulseRules = preload("res://scripts/games/pulse_pop_rules.gd")
const ClockRules = preload("res://scripts/games/stop_the_clock_rules.gd")
const LightsRules = preload("res://scripts/games/lantern_lights_rules.gd")
const PipesRules = preload("res://scripts/games/pipe_flow_rules.gd")
const SlicerRules = preload("res://scripts/games/crystal_slicer_rules.gd")
const EchoRules = preload("res://scripts/games/echo_tiles_rules.gd")
const FloodRules = preload("res://scripts/games/paint_flood_rules.gd")
const GlideRules = preload("res://scripts/games/ice_glide_rules.gd")
const MenderRules = preload("res://scripts/games/meteor_mender_rules.gd")
const LiftRules = preload("res://scripts/games/lantern_lift_rules.gd")
const SorterRules = preload("res://scripts/games/gate_sorter_rules.gd")
const FlashRules = preload("res://scripts/games/flash_count_rules.gd")
const SwapRules = preload("res://scripts/games/crystal_swap_rules.gd")
const MirrorRules = preload("res://scripts/games/mirror_maze_rules.gd")
const RunesRules = preload("res://scripts/games/rune_squares_rules.gd")
const TrailRules = preload("res://scripts/games/number_trail_rules.gd")
const BlocksRules = preload("res://scripts/games/block_fit_rules.gd")
const OrbitRules = preload("res://scripts/games/orbit_shot_rules.gd")
const CoveRules = preload("res://scripts/games/cannon_cove_rules.gd")
const GolfRules = preload("res://scripts/games/meadow_golf_rules.gd")
const BricksRules = preload("res://scripts/games/bounce_bricks_rules.gd")
const SpritesRules = preload("res://scripts/games/sling_sprites_rules.gd")
const RallyRules = preload("res://scripts/games/ricochet_rally_rules.gd")
const GuardRules = preload("res://scripts/games/star_guard_rules.gd")
const MazeRules = preload("res://scripts/games/treasure_maze_rules.gd")
const HerdRules = preload("res://scripts/games/herd_home_rules.gd")
const LaneRules = preload("res://scripts/games/lane_defender_rules.gd")
const BumperRules = preload("res://scripts/games/bumper_bounce_rules.gd")
const ClawRules = preload("res://scripts/games/claw_grab_rules.gd")
const PyramidRules = preload("res://scripts/games/pair_pyramid_rules.gd")
const BlendRules = preload("res://scripts/games/color_blend_rules.gd")
const BridgesRules = preload("res://scripts/games/number_bridges_rules.gd")
const DiceRules = preload("res://scripts/games/dice_quest_rules.gd")

# kind: "score" = cleared by reaching goal_score; "puzzle" = cleared by solving it (extra.completed).
const ENTRIES := {
    "pulse": {"script": "res://scripts/games/pulse_pop.gd", "kind": "score"},
    "clock": {"script": "res://scripts/games/stop_the_clock.gd", "kind": "score"},
    "lights": {"script": "res://scripts/games/lantern_lights.gd", "kind": "puzzle"},
    "pipes": {"script": "res://scripts/games/pipe_flow.gd", "kind": "puzzle"},
    "slicer": {"script": "res://scripts/games/crystal_slicer.gd", "kind": "score"},
    "echo": {"script": "res://scripts/games/echo_tiles.gd", "kind": "puzzle"},
    "flood": {"script": "res://scripts/games/paint_flood.gd", "kind": "puzzle"},
    "glide": {"script": "res://scripts/games/ice_glide.gd", "kind": "puzzle"},
    "mender": {"script": "res://scripts/games/meteor_mender.gd", "kind": "score"},
    "lift": {"script": "res://scripts/games/lantern_lift.gd", "kind": "score"},
    "sorter": {"script": "res://scripts/games/gate_sorter.gd", "kind": "score"},
    "flash": {"script": "res://scripts/games/flash_count.gd", "kind": "score"},
    "swap": {"script": "res://scripts/games/crystal_swap.gd", "kind": "puzzle"},
    "mirror": {"script": "res://scripts/games/mirror_maze.gd", "kind": "puzzle"},
    "runes": {"script": "res://scripts/games/rune_squares.gd", "kind": "puzzle"},
    "trail": {"script": "res://scripts/games/number_trail.gd", "kind": "puzzle"},
    "blocks": {"script": "res://scripts/games/block_fit.gd", "kind": "puzzle"},
    "orbit": {"script": "res://scripts/games/orbit_shot.gd", "kind": "score"},
    "cove": {"script": "res://scripts/games/cannon_cove.gd", "kind": "score"},
    "golf": {"script": "res://scripts/games/meadow_golf.gd", "kind": "puzzle"},
    "bricks": {"script": "res://scripts/games/bounce_bricks.gd", "kind": "score"},
    "sprites": {"script": "res://scripts/games/sling_sprites.gd", "kind": "puzzle"},
    "rally": {"script": "res://scripts/games/ricochet_rally.gd", "kind": "puzzle"},
    "guard": {"script": "res://scripts/games/star_guard.gd", "kind": "score"},
    "maze": {"script": "res://scripts/games/treasure_maze.gd", "kind": "puzzle"},
    "herd": {"script": "res://scripts/games/herd_home.gd", "kind": "puzzle"},
    "lane": {"script": "res://scripts/games/lane_defender.gd", "kind": "score"},
    "bumper": {"script": "res://scripts/games/bumper_bounce.gd", "kind": "score"},
    "claw": {"script": "res://scripts/games/claw_grab.gd", "kind": "score"},
    "pyramid": {"script": "res://scripts/games/pair_pyramid.gd", "kind": "puzzle"},
    "blend": {"script": "res://scripts/games/color_blend.gd", "kind": "puzzle"},
    "bridges": {"script": "res://scripts/games/number_bridges.gd", "kind": "puzzle"},
    "dice": {"script": "res://scripts/games/dice_quest.gd", "kind": "puzzle"}
}

static func ids() -> Array:
    return ENTRIES.keys()

static func has(id: String) -> bool:
    return ENTRIES.has(id)

static func is_puzzle(id: String) -> bool:
    return ENTRIES.has(id) and str(ENTRIES[id]["kind"]) == "puzzle"

static func script_path(id: String) -> String:
    return str(ENTRIES[id]["script"]) if ENTRIES.has(id) else ""

# A fresh game control, or null when the id is not a registry game.
static func create(id: String):
    if not ENTRIES.has(id):
        return null
    var s: Script = load(script_path(id))
    if s == null or not s.can_instantiate():
        return null
    return s.new()

static func _rules(id: String):
    match id:
        "pulse": return PulseRules
        "clock": return ClockRules
        "lights": return LightsRules
        "pipes": return PipesRules
        "slicer": return SlicerRules
        "echo": return EchoRules
        "flood": return FloodRules
        "glide": return GlideRules
        "mender": return MenderRules
        "lift": return LiftRules
        "sorter": return SorterRules
        "flash": return FlashRules
        "swap": return SwapRules
        "mirror": return MirrorRules
        "runes": return RunesRules
        "trail": return TrailRules
        "blocks": return BlocksRules
        "orbit": return OrbitRules
        "cove": return CoveRules
        "golf": return GolfRules
        "bricks": return BricksRules
        "sprites": return SpritesRules
        "rally": return RallyRules
        "guard": return GuardRules
        "maze": return MazeRules
        "herd": return HerdRules
        "lane": return LaneRules
        "bumper": return BumperRules
        "claw": return ClawRules
        "pyramid": return PyramidRules
        "blend": return BlendRules
        "bridges": return BridgesRules
        "dice": return DiceRules
    return null

static func required_params(id: String) -> Array:
    var r = _rules(id)
    return r.required_params() if r != null else []

# Game-specific checks for one level. `state` is the shared validation state (the "nx" entry is for these games).
static func validate_level(id: String, lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var r = _rules(id)
    if r != null:
        r.validate_level(lv, n, tag, state["nx"], errors)
