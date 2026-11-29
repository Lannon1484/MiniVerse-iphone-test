extends RefCounted
const Economy = preload("res://scripts/economy.gd")
# Data-driven level definitions (Phase 22).
#
# A game with a file at res://data/levels/<game_id>.json is "converted": it gets one
# entry per level (params, objective, star thresholds, rewards, unlock rule).
# Games without a file keep their original behaviour and the original 20-level cap.
#
# NOTE FOR EXPORTS: JSON files are not Godot resources. In Project > Export, add
# "*.json" to "Filters to export non-resource files/folders" or the data will be
# missing on device and the games silently fall back to their legacy behaviour.

const GameRegistry = preload("res://scripts/game_registry.gd")
const DATA_DIR := "res://data/levels/"
const LEGACY_MAX_LEVEL := 20
const TIERS := [[1, 5, "Tutorial"], [6, 10, "Easy"], [11, 20, "Normal"], [21, 30, "Challenging"], [31, 40, "Hard"], [41, 49, "Expert"], [50, 50, "Master"]]
# Required numeric params per converted game, used by the validator.
const REQUIRED_PARAMS := {
    "memory": ["pairs", "preview_seconds", "flip_back_seconds", "move_limit", "time_limit_seconds", "shuffle_every_mistakes"],
    "forge": ["strikes", "speed", "zone_width", "perfect_half", "item", "targets", "drift_amplitude", "drift_period_seconds"],
    "fast": ["round_seconds", "target_size", "lifetime", "decoy_chance", "decoy_penalty", "move_speed"],
    "whack": ["round_seconds", "snake_chance", "visible_base", "visible_decay", "visible_min", "spawn_gap", "max_active", "snake_penalty"],
    "merge": ["spawn_four", "start_tiles", "undos"],
    "sort": ["colors", "empty", "layout", "par"],
    "gems": ["start", "single_chance", "big_bias"],
    "runner": ["round_length", "spawn_start", "spawn_min", "spawn_decay", "speed_start", "speed_gain", "hazard_chance", "wall_chance", "gold_chance", "gold_value"],
    "bubble": ["colors", "shots", "push_every", "layout"],
    "fruit": ["round_length", "spawn_start", "spawn_min", "spawn_decay", "speed_start", "speed_gain", "bomb_start", "bomb_max", "bomb_ramp", "catch_half", "gold_chance", "gold_value", "sway_chance"],
    "slide": ["cols", "rows", "tiles", "par", "solution"],
    "dodge": ["round_length", "spawn_start", "spawn_min", "spawn_decay", "speed_start", "speed_gain", "aim_chance", "aim_spread", "drift_chance", "drift_speed", "wave_interval", "wave_gap", "wave_tight"],
    "rhythm": ["beat_interval", "hit_window", "perfect_window", "travel_time", "lanes", "max_jump", "offbeat_chance", "chord_chance", "note_total", "chart", "max_score"],
    "hopper": ["gap", "gap_jitter", "drift", "half", "mover_chance", "crumble_chance", "mover_amp", "mover_w", "star_chance", "star_value"],
    "dots": ["grid", "pairs", "endpoints", "solution"],
    "snake": ["goal", "three_eaten", "step_start", "speed_gain", "step_min", "stones"],
    "stack": ["table_width", "min_w", "max_w", "max_h", "heavy_chance", "grip", "speed_start", "speed_gain", "speed_cap", "max_height"]
}
const CONVERTED_GAMES := ["memory", "forge", "fast", "whack", "merge", "stack", "sort", "snake", "dots", "hopper", "rhythm", "dodge", "slide", "fruit", "bubble", "runner", "gems", "pulse", "clock", "lights", "pipes", "slicer", "echo", "flood", "glide", "mender", "lift", "sorter", "flash", "swap", "mirror", "runes", "trail", "blocks", "orbit", "cove", "golf", "bricks", "sprites", "rally", "guard", "maze", "herd", "lane", "bumper", "claw", "pyramid", "blend", "bridges", "dice"]

static var _cache: Dictionary = {}

static func clear_cache() -> void:
    _cache.clear()

static func _load(game_id: String) -> Dictionary:
    if _cache.has(game_id):
        return _cache[game_id]
    var result: Dictionary = {}
    var path: String = DATA_DIR + game_id + ".json"
    if FileAccess.file_exists(path):
        var file := FileAccess.open(path, FileAccess.READ)
        if file != null:
            var parsed = JSON.parse_string(file.get_as_text())
            file.close()
            if typeof(parsed) == TYPE_DICTIONARY and typeof(parsed.get("levels", null)) == TYPE_ARRAY:
                result = parsed
    _cache[game_id] = result
    return result

static func has_levels(game_id: String) -> bool:
    return not _load(game_id).is_empty()

static func max_level(game_id: String) -> int:
    var data: Dictionary = _load(game_id)
    if data.is_empty():
        return LEGACY_MAX_LEVEL
    return (data["levels"] as Array).size()

static func get_level(game_id: String, level: int) -> Dictionary:
    var data: Dictionary = _load(game_id)
    if data.is_empty():
        return {}
    var levels: Array = data["levels"]
    if level < 1 or level > levels.size():
        return {}
    var entry = levels[level - 1]
    if typeof(entry) != TYPE_DICTIONARY:
        return {}
    return entry

static func first_clear_coins(game_id: String, level: int) -> int:
    var rewards: Dictionary = get_level(game_id, level).get("rewards", {})
    return Economy.first_clear_coins(int(rewards.get("first_clear_coins", 0)))

# Score the player must reach to clear the level, or 0 when the level does not define one.
static func goal_score(game_id: String, level: int) -> int:
    return maxi(0, int(get_level(game_id, level).get("goal_score", 0)))

# 1-3 stars from the result, or 0 when this level has no thresholds for it.
# Move-based levels (Memory Match): fewer moves is better. Score-based levels (Forge Master): higher is better.
static func stars_from_result(game_id: String, level: int, extra: Dictionary) -> int:
    var stars: Dictionary = get_level(game_id, level).get("stars", {})
    if stars.is_empty():
        return 0
    if stars.has("three_score") and extra.has("score"):
        var score: int = int(extra["score"])
        if score >= int(stars["three_score"]):
            return 3
        if score >= int(stars.get("two_score", stars["three_score"])):
            return 2
        return 1
    # Connect Dots: three stars for covering every cell, two for joining every pair.
    if stars.has("three_full"):
        return 3 if bool(extra.get("full", false)) else 2
    if stars.has("three_moves") and extra.has("moves"):
        var moves: int = int(extra["moves"])
        if moves <= int(stars["three_moves"]):
            # Levels that offer undos: the third star needs a run without any undo.
            if int(stars.get("three_needs_no_undo", 0)) == 1 and int(extra.get("undos_used", 0)) > 0:
                return 2
            return 3
        if moves <= int(stars.get("two_moves", stars["three_moves"])):
            return 2
        return 1
    return 0

# Highest score a perfect run can reach, mirroring forge_master.gd's bonus rules.
static func forge_max_score(level: int, strikes: int) -> int:
    var best: int = strikes * 100
    if level >= 6:
        best += floori(strikes / 3.0) * 25
    if level >= 11:
        best += floori(strikes / 3.0) * 50
    if level >= 16:
        best += 75
    return best

# Practical ceiling for the two reaction games: a human cannot clear a target faster than about 0.45 s on average,
# and the combo bonus tops out at 30 points per target. Mirrors the rules in fast_fingers.gd / whack_a_mole.gd.
static func fast_max_score(round_seconds: float) -> int:
    var total: int = 0
    for i in range(int(round_seconds / 0.45)):
        total += 10 + mini(i, 10) * 2
    return total

static func whack_max_score(round_seconds: float) -> int:
    var total: int = 0
    for i in range(int(round_seconds / 0.45)):
        total += 10 + mini(i + 1, 10) * 2
    return total

static func _tier_for(level: int) -> String:
    for t in TIERS:
        if level >= int(t[0]) and level <= int(t[1]):
            return str(t[2])
    return ""

# Returns a list of human-readable problems. An empty list means the data is valid.
static func validate(game_id: String) -> Array[String]:
    var errors: Array[String] = []
    var data: Dictionary = _load(game_id)
    if data.is_empty():
        errors.append("%s: level file missing or unreadable" % game_id)
        return errors
    if int(data.get("schema", 0)) != 1:
        errors.append("%s: unsupported schema" % game_id)
    if str(data.get("game", "")) != game_id:
        errors.append("%s: file declares a different game id" % game_id)
    var levels: Array = data["levels"]
    if levels.size() != 50:
        errors.append("%s: expected 50 levels, found %d" % [game_id, levels.size()])
    var state: Dictionary = {"prev_preview": 1000.0, "prev_flip": 1000.0, "prev_speed": 0.0, "prev_perfect": 1000.0, "prev_strikes": 0,
        "prev_round": 1000.0, "prev_size": 1000.0, "prev_life": 1000.0, "prev_decoy": 0.0, "prev_move": 0.0, "prev_goal": 0,
        "prev_active": 1, "prev_vis_eff": 1000.0, "prev_vis_min": 1000.0, "prev_snake": 0.0, "prev_gap": 1000.0,
        "prev_sfour": 0.0, "prev_undos": 99, "prev_width": 1000.0, "prev_v0": 0.0, "prev_maxh": 0, "prev_minw": 1000, "prev_maxw": 0, "prev_heavy": 0.0, "prev_grip": 1000.0, "prev_tall": 0, "prev_colors": 0, "prev_empty": 99, "prev_par": 0, "sn_goal": 0, "sn_start": 9.0, "sn_min": 9.0, "sn_gain": 0.0, "sn_stones": 0, "dt_grid": 0, "dt_pairs": 0, "hp_gap": 0.0, "hp_drift": 0.0, "hp_half": 999.0, "hp_mover": 0.0, "hp_crumble": 0.0, "hp_goal": 0, "rh_beat": 9.0, "rh_hit": 9.0, "rh_perf": 9.0, "rh_travel": 9.0, "rh_lanes": 0, "rh_goal": 0, "sl_cells": 0, "sl_par": 0, "gm": {"cells": "", "single": 1.0, "big": 0.0, "goal": 0, "three": 0}, "rn": {"round": 0.0, "start": 9.0, "min": 9.0, "decay": 0.0, "speed": 0.0, "gain": 0.0, "haz": 0.0, "wall": 0.0, "gold": 0.0, "goal": 0, "three": 0}, "bb": {"colors": 0, "shots": 0, "rows": 0, "push": 9999, "pushing": false, "goal": 0, "three": 0}, "fr": {"round": 0.0, "start": 9.0, "min": 9.0, "decay": 0.0, "speed": 0.0, "gain": 0.0, "bstart": 0.0, "bmax": 0.0, "bramp": 0.0, "catch": 9.0, "gold": 0.0, "sway": 0.0, "goal": 0, "three": 0}, "nx": {}, "dg": {"round": 0.0, "start": 9.0, "min": 9.0, "decay": 0.0, "speed": 0.0, "gain": 0.0, "aim": 0.0, "drift": 0.0, "dspeed": 0.0, "wave": 9999.0, "gap": 99, "tight": 0.0, "goal": 0}}
    for i in range(levels.size()):
        var n: int = i + 1
        var tag: String = "%s level %d" % [game_id, n]
        if typeof(levels[i]) != TYPE_DICTIONARY:
            errors.append(tag + ": entry is not an object")
            continue
        var lv: Dictionary = levels[i]
        if int(lv.get("level", -1)) != n:
            errors.append(tag + ": level number out of sequence")
        if str(lv.get("tier", "")) != _tier_for(n):
            errors.append(tag + ": wrong difficulty tier")
        if str(lv.get("objective", "")).strip_edges() == "":
            errors.append(tag + ": missing objective")
        var unlock: Dictionary = lv.get("unlock", {})
        if int(unlock.get("requires_level", -1)) != n - 1:
            errors.append(tag + ": unlock must require the previous level")
        var rewards: Dictionary = lv.get("rewards", {})
        if int(rewards.get("first_clear_coins", -1)) < 0:
            errors.append(tag + ": bad first_clear_coins")
        var params: Dictionary = lv.get("params", {})
        for key in REQUIRED_PARAMS.get(game_id, GameRegistry.required_params(game_id)):
            if not params.has(key):
                errors.append(tag + ": missing param " + str(key))
        if game_id == "memory" and params.has("pairs"):
            _validate_memory(lv, n, tag, state, errors)
        elif game_id == "forge" and params.has("strikes"):
            _validate_forge(lv, n, tag, state, errors)
        elif game_id == "fast" and params.has("target_size"):
            _validate_fast(lv, n, tag, state, errors)
        elif game_id == "whack" and params.has("max_active"):
            _validate_whack(lv, n, tag, state, errors)
        elif game_id == "merge" and params.has("undos"):
            _validate_merge(lv, n, tag, state, errors)
        elif game_id == "gems" and params.has("single_chance"):
            _validate_gems(lv, n, tag, state, errors)
        elif game_id == "runner" and params.has("round_length"):
            _validate_runner(lv, n, tag, state, errors)
        elif game_id == "bubble" and params.has("layout"):
            _validate_bubble(lv, n, tag, state, errors)
        elif game_id == "fruit" and params.has("round_length"):
            _validate_fruit(lv, n, tag, state, errors)
        elif game_id == "slide" and params.has("tiles"):
            _validate_slide(lv, n, tag, state, errors)
        elif game_id == "dodge" and params.has("round_length"):
            _validate_dodge(lv, n, tag, state, errors)
        elif game_id == "rhythm" and params.has("chart"):
            _validate_rhythm(lv, n, tag, state, errors)
        elif game_id == "hopper" and params.has("gap"):
            _validate_hopper(lv, n, tag, state, errors)
        elif game_id == "dots" and params.has("endpoints"):
            _validate_dots(lv, n, tag, state, errors)
        elif game_id == "snake" and params.has("three_eaten"):
            _validate_snake(lv, n, tag, state, errors)
        elif game_id == "sort" and params.has("layout"):
            _validate_sort(lv, n, tag, state, errors)
        elif game_id == "stack" and params.has("grip"):
            _validate_stack(lv, n, tag, state, errors)
        elif GameRegistry.has(game_id):
            GameRegistry.validate_level(game_id, lv, n, tag, state, errors)
    return errors

static func _validate_memory(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var params: Dictionary = lv.get("params", {})
    var pairs: int = int(params.get("pairs", 0))
    var limit: int = int(params.get("move_limit", 0))
    var preview: float = float(params.get("preview_seconds", 0.0))
    var flip: float = float(params.get("flip_back_seconds", 0.0))
    if pairs < 2 or pairs > 8:
        errors.append(tag + ": pairs must be 2-8 (only 8 symbol images exist)")
    if limit != 0 and limit < pairs:
        errors.append(tag + ": move_limit below the minimum possible moves")
    if preview < 1.0 or preview > state["prev_preview"] + 0.0001:
        errors.append(tag + ": preview must be at least 1s and never increase")
    if flip < 0.2 or flip > state["prev_flip"] + 0.0001:
        errors.append(tag + ": flip-back delay out of range or increasing")
    if int(params.get("time_limit_seconds", 0)) < 0 or int(params.get("shuffle_every_mistakes", 0)) < 0:
        errors.append(tag + ": negative time or shuffle value")
    state["prev_preview"] = preview
    state["prev_flip"] = flip
    var stars: Dictionary = lv.get("stars", {})
    var three: int = int(stars.get("three_moves", -1))
    var two: int = int(stars.get("two_moves", -1))
    if three < pairs or two < three:
        errors.append(tag + ": star thresholds must satisfy pairs <= three <= two")
    if limit != 0 and two > limit:
        errors.append(tag + ": two-star threshold exceeds the move limit")

static func _validate_forge(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var params: Dictionary = lv.get("params", {})
    var strikes: int = int(params.get("strikes", 0))
    var speed: float = float(params.get("speed", 0.0))
    var zone: float = float(params.get("zone_width", 0.0))
    var perfect: float = float(params.get("perfect_half", 0.0))
    var amp: float = float(params.get("drift_amplitude", -1.0))
    var period: float = float(params.get("drift_period_seconds", -1.0))
    if strikes < 5 or strikes > 10 or strikes < int(state["prev_strikes"]):
        errors.append(tag + ": strikes must be 5-10 and never decrease")
    if speed < 50.0 or speed > 260.0 or speed < float(state["prev_speed"]):
        errors.append(tag + ": speed out of range or decreasing")
    if zone < 8.0 or zone * 0.5 < perfect:
        errors.append(tag + ": zone too narrow for the perfect window")
    if perfect < 2.0 or perfect > 6.0 or perfect > float(state["prev_perfect"]) + 0.0001:
        errors.append(tag + ": perfect window out of range or widening")
    if int(params.get("item", -1)) < 0 or int(params.get("item", -1)) > 3:
        errors.append(tag + ": item must be 0-3")
    var targets = params.get("targets", [])
    if typeof(targets) != TYPE_ARRAY or (targets as Array).is_empty():
        errors.append(tag + ": targets missing")
    else:
        for t in targets:
            if float(t) - amp < 6.0 or float(t) + amp > 94.0:
                errors.append(tag + ": a target (with drift) leaves the meter")
                break
    if amp < 0.0 or (amp > 0.0 and period < 1.0):
        errors.append(tag + ": bad drift settings")
    var goal: int = int(lv.get("goal_score", 0))
    var best: int = forge_max_score(n, strikes)
    var stars: Dictionary = lv.get("stars", {})
    var two: int = int(stars.get("two_score", -1))
    var three: int = int(stars.get("three_score", -1))
    if goal <= 0 or goal > int(best * 0.85):
        errors.append(tag + ": goal_score must be positive and at most 85 percent of the best possible score (%d)" % best)
    if two < goal or three <= two or three > int(best * 0.95):
        errors.append(tag + ": need goal <= two_score < three_score <= 95 percent of the best possible score")
    state["prev_speed"] = speed
    state["prev_perfect"] = perfect
    state["prev_strikes"] = strikes

static func _check_score_band(lv: Dictionary, bound: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var goal: int = int(lv.get("goal_score", 0))
    var stars: Dictionary = lv.get("stars", {})
    var two: int = int(stars.get("two_score", -1))
    var three: int = int(stars.get("three_score", -1))
    if goal <= 0 or goal > int(bound * 0.85):
        errors.append(tag + ": goal_score must be positive and at most 85 percent of the practical maximum (%d)" % bound)
    if two < goal or three <= two or three > int(bound * 0.95):
        errors.append(tag + ": need goal <= two_score < three_score <= 95 percent of the practical maximum")
    if goal < int(state["prev_goal"]):
        errors.append(tag + ": goal must never fall as levels get harder")
    state["prev_goal"] = goal

static func _validate_fast(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var params: Dictionary = lv.get("params", {})
    var round_s: float = float(params.get("round_seconds", 0.0))
    var size: float = float(params.get("target_size", 0.0))
    var life: float = float(params.get("lifetime", -1.0))
    var decoy: float = float(params.get("decoy_chance", -1.0))
    var penalty: int = int(params.get("decoy_penalty", -1))
    var move: float = float(params.get("move_speed", -1.0))
    if round_s < 10.0 or round_s > 40.0 or round_s > float(state["prev_round"]) + 0.0001:
        errors.append(tag + ": round time out of range or increasing")
    if size < 44.0 or size > 130.0 or size > float(state["prev_size"]) + 0.0001:
        errors.append(tag + ": target size must be 44-130 px (finger friendly) and never grow")
    if life < 0.0 or (life > 0.0 and life < 0.6) or life > 4.0:
        errors.append(tag + ": lifetime must be 0 (never vanishes) or 0.6-4 seconds")
    elif float(state["prev_life"]) < 999.0 and float(state["prev_life"]) > 0.0 and (life <= 0.0 or life > float(state["prev_life"]) + 0.0001):
        errors.append(tag + ": lifetime must not disappear or grow once targets vanish")
    if decoy < 0.0 or decoy > 0.5 or decoy < float(state["prev_decoy"]) - 0.0001:
        errors.append(tag + ": decoy chance out of range or decreasing")
    if (decoy > 0.0 and penalty <= 0) or penalty < 0 or penalty > 60:
        errors.append(tag + ": decoys need a penalty of 1-60 points")
    if move < 0.0 or move > 150.0 or move < float(state["prev_move"]) - 0.0001:
        errors.append(tag + ": move speed out of range or decreasing")
    _check_score_band(lv, fast_max_score(round_s), tag, state, errors)
    state["prev_round"] = round_s
    state["prev_size"] = size
    state["prev_life"] = life
    state["prev_decoy"] = decoy
    state["prev_move"] = move

static func _validate_whack(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var params: Dictionary = lv.get("params", {})
    var round_s: float = float(params.get("round_seconds", 0.0))
    var snake: float = float(params.get("snake_chance", -1.0))
    var base: float = float(params.get("visible_base", 0.0))
    var vmin: float = float(params.get("visible_min", 0.0))
    var decay: float = float(params.get("visible_decay", -1.0))
    var gap: float = float(params.get("spawn_gap", 0.0))
    var active: int = int(params.get("max_active", 0))
    var penalty: int = int(params.get("snake_penalty", -1))
    if round_s < 10.0 or round_s > 40.0:
        errors.append(tag + ": round time out of range")
    if active < 1 or active > 3 or active < int(state["prev_active"]):
        errors.append(tag + ": max_active must be 1-3 and never decrease")
    if snake < 0.0 or snake > 0.5:
        errors.append(tag + ": snake chance must be 0-0.5")
    if base < 0.5 or base > 2.5 or vmin < 0.45 or vmin > 0.9 or decay < 0.0 or decay > 0.02:
        errors.append(tag + ": mole visibility settings out of range")
    if gap < 0.05 or gap > 0.8:
        errors.append(tag + ": spawn gap must be 0.05-0.8 s")
    if penalty < 0 or penalty > 60:
        errors.append(tag + ": snake penalty must be 0-60")
    var eff: float = maxf(vmin, base)
    # A new mole-count (2 moles at level 31, 3 at level 50) resets the pace; inside a block it only gets harder.
    if active == int(state["prev_active"]):
        if eff > float(state["prev_vis_eff"]) + 0.0001 or vmin > float(state["prev_vis_min"]) + 0.0001:
            errors.append(tag + ": moles must not stay visible longer than on the previous level")
        if snake < float(state["prev_snake"]) - 0.0001:
            errors.append(tag + ": snake chance must not decrease within the same mole count")
        if gap > float(state["prev_gap"]) + 0.0001:
            errors.append(tag + ": spawn gap must not grow within the same mole count")
    _check_score_band(lv, whack_max_score(round_s), tag, state, errors)
    state["prev_active"] = active
    state["prev_vis_eff"] = eff
    state["prev_vis_min"] = vmin
    state["prev_snake"] = snake
    state["prev_gap"] = gap

static func _validate_merge(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var params: Dictionary = lv.get("params", {})
    var goal: int = int(lv.get("goal_score", 0))
    var four: float = float(params.get("spawn_four", -1.0))
    var tiles: int = int(params.get("start_tiles", 0))
    var undos: int = int(params.get("undos", -1))
    var stars: Dictionary = lv.get("stars", {})
    var two: int = int(stars.get("two_moves", -1))
    var three: int = int(stars.get("three_moves", -1))
    if goal < 16 or goal > 6000 or goal <= int(state["prev_goal"]):
        errors.append(tag + ": target score must be 16-6000 and rise every level")
    state["prev_goal"] = goal
    if four < 0.05 or four > 0.35 or four < float(state["prev_sfour"]) - 0.0001:
        errors.append(tag + ": 4-tile chance must be 0.05-0.35 and never decrease")
    if tiles < 1 or tiles > 6:
        errors.append(tag + ": start_tiles must be 1-6")
    if undos < 0 or undos > 9 or undos > int(state["prev_undos"]):
        errors.append(tag + ": undos must be 0-9 and never increase")
    if three < 1 or two < three:
        errors.append(tag + ": star thresholds must satisfy 1 <= three_moves <= two_moves")
    if int(stars.get("three_needs_no_undo", -1)) != (1 if undos > 0 else 0):
        errors.append(tag + ": three_needs_no_undo must be 1 exactly when the level offers undos")
    state["prev_sfour"] = four
    state["prev_undos"] = undos

# Perfect Stack (balance version): the score is the number of blocks the tower holds. Everything that makes a level harder only
# moves in the harder direction: narrower table, narrower smallest block, wider biggest block, taller blocks, more heavy blocks,
# less grip, faster start. The goal never falls.
static func _validate_stack(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var params: Dictionary = lv.get("params", {})
    var goal: int = int(lv.get("goal_score", 0))
    var table: float = float(params.get("table_width", 0.0))
    var min_w: int = int(params.get("min_w", 0))
    var max_w: int = int(params.get("max_w", 0))
    var max_h: int = int(params.get("max_h", 0))
    var heavy: float = float(params.get("heavy_chance", -1.0))
    var grip: float = float(params.get("grip", -1.0))
    var v0: float = float(params.get("speed_start", 0.0))
    var gain: float = float(params.get("speed_gain", -1.0))
    var cap: float = float(params.get("speed_cap", 0.0))
    var max_blocks: int = int(params.get("max_height", 0))
    var stars: Dictionary = lv.get("stars", {})
    var two: int = int(stars.get("two_score", -1))
    var three: int = int(stars.get("three_score", -1))
    if goal < 3 or goal >= max_blocks or goal < int(state["prev_goal"]):
        errors.append(tag + ": goal must be at least 3 blocks, below the tower cap, and never fall")
    if table < 100.0 or table > 320.0 or table > float(state["prev_width"]) + 0.0001:
        errors.append(tag + ": table_width must be 100-320 and never grow")
    if min_w < 20 or min_w > 150 or min_w > int(state["prev_minw"]):
        errors.append(tag + ": min_w must be 20-150 and never grow")
    if max_w < min_w or max_w > 260 or max_w < int(state["prev_maxw"]):
        errors.append(tag + ": max_w must be between min_w and 260 and never shrink")
    if max_h < 24 or max_h > 72 or max_h < int(state["prev_tall"]):
        errors.append(tag + ": max_h (tallest block) must be 24-72 and never shrink")
    if heavy < 0.0 or heavy > 0.6 or heavy < float(state["prev_heavy"]) - 0.0001:
        errors.append(tag + ": heavy_chance must be 0-0.6 and never fall")
    if grip < 0.0 or grip > 30.0 or grip > float(state["prev_grip"]) + 0.0001:
        errors.append(tag + ": grip must be 0-30 px and never grow")
    if v0 < 60.0 or v0 > 400.0 or v0 < float(state["prev_v0"]) - 0.0001:
        errors.append(tag + ": speed_start must be 60-400 and never fall")
    if gain < 0.0 or gain > 20.0 or cap < v0 or cap > 600.0:
        errors.append(tag + ": speed_gain must be 0-20 and speed_cap between speed_start and 600")
    if max_blocks < 8 or max_blocks > 80:
        errors.append(tag + ": max_height (tower cap) must be 8-80 blocks")
    if two != goal or three <= two or three > max_blocks:
        errors.append(tag + ": stars need two_score == goal and goal < three_score <= max_height")
    state["prev_goal"] = goal
    state["prev_width"] = table
    state["prev_minw"] = min_w
    state["prev_maxw"] = max_w
    state["prev_tall"] = max_h
    state["prev_heavy"] = heavy
    state["prev_grip"] = grip
    state["prev_v0"] = v0

# Color Sort: every level is a fixed layout. Checks the layout is a legal, unfinished puzzle; colours never decrease, empty tubes
# never increase, and the solver-found par never falls by more than 2 pours (the solution itself is replayed by the tests).
static func _validate_sort(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var params: Dictionary = lv.get("params", {})
    var colors: int = int(params.get("colors", 0))
    var empty: int = int(params.get("empty", -1))
    var par: int = int(params.get("par", 0))
    var layout: Array = params.get("layout", [])
    var stars: Dictionary = lv.get("stars", {})
    var three: int = int(stars.get("three_moves", -1))
    var two: int = int(stars.get("two_moves", -1))
    if colors < 2 or colors > 8 or colors < int(state["prev_colors"]):
        errors.append(tag + ": colors must be 2-8 and never decrease")
    if empty < 1 or empty > 3 or empty > int(state["prev_empty"]):
        errors.append(tag + ": empty tubes must be 1-3 and never increase")
    if layout.size() != colors + empty or layout.size() > 10:
        errors.append(tag + ": layout must have colors + empty tubes (at most 10)")
    else:
        var counts := {}
        var blank := 0
        for tube in layout:
            if typeof(tube) != TYPE_ARRAY or (tube as Array).size() > 4:
                errors.append(tag + ": every tube must be a list of at most 4 colours")
                return
            if (tube as Array).is_empty():
                blank += 1
            for c in tube:
                var cid: int = int(c)
                if cid < 0 or cid >= colors:
                    errors.append(tag + ": colour id out of range")
                    return
                counts[cid] = int(counts.get(cid, 0)) + 1
        if blank != empty:
            errors.append(tag + ": the number of empty tubes does not match")
        for cid in range(colors):
            if int(counts.get(cid, 0)) != 4:
                errors.append(tag + ": each colour must appear exactly 4 times")
                break
        var finished := true
        for tube in layout:
            if not (tube as Array).is_empty() and not ((tube as Array).size() == 4 and int((tube as Array).count(tube[0])) == 4):
                finished = false
        if finished:
            errors.append(tag + ": the puzzle starts already solved")
    if par < 1 or par < int(state["prev_par"]) - 2:
        errors.append(tag + ": par must be at least 1 and not fall by more than 2")
    if three < par or two < three:
        errors.append(tag + ": star thresholds must satisfy par <= three_moves <= two_moves")
    state["prev_colors"] = colors
    state["prev_empty"] = empty
    state["prev_par"] = par

# Neon Snake score for eating n stars, using the game's own formula (10 + min(eaten, 20) per star).
static func snake_points(n: int) -> int:
    var total := 0
    for k in range(1, n + 1):
        total += 10 + mini(k, 20)
    return total

# Neon Snake: goal never falls, the snake never gets slower, stones never get fewer, stones stay out of the start area and the arena.
static func _validate_snake(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var params: Dictionary = lv.get("params", {})
    var goal: int = int(params.get("goal", 0))
    var three: int = int(params.get("three_eaten", 0))
    var start: float = float(params.get("step_start", 0.0))
    var floor_t: float = float(params.get("step_min", 0.0))
    var gain: float = float(params.get("speed_gain", -1.0))
    var rocks: Array = params.get("stones", [])
    var stars: Dictionary = lv.get("stars", {})
    if goal < 1 or goal > 100 or goal < int(state["sn_goal"]):
        errors.append(tag + ": goal must be 1-100 and never fall")
    if three <= goal or three > 150:
        errors.append(tag + ": three_eaten must be above the goal")
    if floor_t < 0.08 or start < floor_t or start > 0.5:
        errors.append(tag + ": need 0.08 <= step_min <= step_start <= 0.5 seconds")
    if start > float(state["sn_start"]) + 0.0001 or floor_t > float(state["sn_min"]) + 0.0001:
        errors.append(tag + ": the snake must not get slower than the previous level")
    if gain < 0.0 or gain > 0.01 or gain < float(state["sn_gain"]) - 0.0001:
        errors.append(tag + ": speed_gain must be 0-0.01 and never fall")
    if rocks.size() < int(state["sn_stones"]) or rocks.size() > 25:
        errors.append(tag + ": stone count must never fall and be at most 25")
    var seen := {}
    for cell in rocks:
        var x: int = int(cell[0])
        var y: int = int(cell[1])
        if x < 0 or y < 0 or x > 14 or y > 14:
            errors.append(tag + ": a stone is outside the arena")
        elif x >= 2 and x <= 11 and y >= 5 and y <= 9:
            errors.append(tag + ": a stone is in the start area")
        if seen.has(Vector2i(x, y)):
            errors.append(tag + ": two stones on the same cell")
        seen[Vector2i(x, y)] = true
    if int(lv.get("goal_score", 0)) != snake_points(goal):
        errors.append(tag + ": goal_score must equal the points for eating the goal")
    if int(stars.get("two_score", -1)) != snake_points(goal) or int(stars.get("three_score", -1)) != snake_points(three):
        errors.append(tag + ": star scores must match the points for goal and three_eaten")
    state["sn_goal"] = goal
    state["sn_start"] = start
    state["sn_min"] = floor_t
    state["sn_gain"] = gain
    state["sn_stones"] = rocks.size()

# Connect Dots: board never gets smaller, pairs never fall on the same board size, and the stored solution is a real full-cover solution.
static func _validate_dots(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var params: Dictionary = lv.get("params", {})
    var grid: int = int(params.get("grid", 0))
    var pairs: int = int(params.get("pairs", 0))
    var ends: Array = params.get("endpoints", [])
    var solution: Array = params.get("solution", [])
    if grid < 5 or grid > 8 or grid < int(state["dt_grid"]):
        errors.append(tag + ": grid must be 5-8 and never shrink")
    if pairs < 3 or pairs > 8 or (grid == int(state["dt_grid"]) and pairs < int(state["dt_pairs"])):
        errors.append(tag + ": pairs must be 3-8 and not fall on the same board size")
    if ends.size() != pairs or solution.size() != pairs:
        errors.append(tag + ": endpoints and solution must have one entry per pair")
        return
    var dots := {}
    var covered := {}
    for i in range(pairs):
        var e: Array = ends[i]
        if e.size() != 4:
            errors.append(tag + ": an endpoint entry must be [x0, y0, x1, y1]")
            return
        var a := Vector2i(int(e[0]), int(e[1]))
        var b := Vector2i(int(e[2]), int(e[3]))
        for c in [a, b]:
            if c.x < 0 or c.y < 0 or c.x >= grid or c.y >= grid:
                errors.append(tag + ": a dot is outside the board")
                return
            if dots.has(c):
                errors.append(tag + ": two dots on the same cell")
                return
            dots[c] = true
        var path: Array = solution[i]
        if path.size() < 2:
            errors.append(tag + ": a solution path is too short")
            return
        var first := Vector2i(int(path[0][0]), int(path[0][1]))
        var last := Vector2i(int(path[path.size() - 1][0]), int(path[path.size() - 1][1]))
        if not ((first == a and last == b) or (first == b and last == a)):
            errors.append(tag + ": a solution path does not join its pair")
            return
        var prev := first
        for k in range(path.size()):
            var c := Vector2i(int(path[k][0]), int(path[k][1]))
            if k > 0 and absi(c.x - prev.x) + absi(c.y - prev.y) != 1:
                errors.append(tag + ": a solution path has a gap")
                return
            if c.x < 0 or c.y < 0 or c.x >= grid or c.y >= grid or covered.has(c):
                errors.append(tag + ": solution paths overlap or leave the board")
                return
            covered[c] = true
            prev = c
    if covered.size() != grid * grid:
        errors.append(tag + ": the solution must cover every cell")
    if int(lv.get("stars", {}).get("three_full", 0)) != 1:
        errors.append(tag + ": stars must define three_full")
    state["dt_grid"] = grid
    state["dt_pairs"] = pairs

# Sky Hopper: how far (px) a jump over `gap` px can carry the hero sideways and still land on a platform of half-width `half`.
# Jump speed 525, gravity 1150, steering 235 px/s (the same numbers as scripts/sky_hopper.gd).
static func hopper_reach(gap: float, half: float) -> float:
    var disc: float = 525.0 * 525.0 - 2.0 * 1150.0 * gap
    var t: float = (525.0 + sqrt(maxf(0.0, disc))) / 1150.0
    return 235.0 * t + half

# Sky Hopper: levels never get easier in any knob, every jump is within reach (the arena wraps, so the sideways distance is at most half the 344 px field).
static func _validate_hopper(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var params: Dictionary = lv.get("params", {})
    var gap: float = float(params.get("gap", 0.0))
    var jitter: float = float(params.get("gap_jitter", -1.0))
    var drift: float = float(params.get("drift", -1.0))
    var half: float = float(params.get("half", 0.0))
    var mover: float = float(params.get("mover_chance", -1.0))
    var crumble: float = float(params.get("crumble_chance", -1.0))
    var amp: float = float(params.get("mover_amp", -1.0))
    var chance: float = float(params.get("star_chance", -1.0))
    var goal: int = int(lv.get("goal_score", 0))
    var stars: Dictionary = lv.get("stars", {})
    if gap < 60.0 or jitter < 0.0 or gap + jitter > 112.0:
        errors.append(tag + ": gap + jitter must be 60-112 px (the jump reaches about 119)")
    if gap < float(state["hp_gap"]) - 0.05:
        errors.append(tag + ": platform gap must not shrink")
    if drift < 0.0 or drift > 130.0 or drift < float(state["hp_drift"]) - 0.05:
        errors.append(tag + ": drift must be 0-130 px and never fall")
    if half < 24.0 or half > 49.5 or half > float(state["hp_half"]) + 0.05:
        errors.append(tag + ": platform half-width must be 24-49 px and never grow")
    if mover < 0.0 or mover > 0.5 or mover < float(state["hp_mover"]) - 0.0005:
        errors.append(tag + ": mover_chance must be 0-0.5 and never fall")
    if crumble < 0.0 or crumble > 0.4 or crumble < float(state["hp_crumble"]) - 0.0005 or mover + crumble > 0.7:
        errors.append(tag + ": crumble_chance must be 0-0.4, never fall, and mover + crumble at most 0.7")
    if chance < 0.1 or chance > 1.0:
        errors.append(tag + ": star_chance must be 0.1-1")
    var swing: float = drift + (2.0 * amp if mover > 0.0 else 0.0)
    var sideways: float = minf(swing, 344.0 - swing) if swing < 344.0 else 0.0
    if sideways > hopper_reach(gap + jitter, half) - 8.0:
        errors.append(tag + ": a sideways jump of %d px is not reachable" % int(sideways))
    if goal < 1 or goal < int(state["hp_goal"]):
        errors.append(tag + ": goal must be at least 1 and never fall")
    if int(stars.get("two_score", -1)) != goal or int(stars.get("three_score", 0)) <= goal:
        errors.append(tag + ": two_score must equal the goal and three_score must be higher")
    state["hp_gap"] = gap
    state["hp_drift"] = drift
    state["hp_half"] = half
    state["hp_mover"] = mover
    state["hp_crumble"] = crumble
    state["hp_goal"] = goal

# Rhythm Rush: perfect-run score of a chart with the game's own rule (100 + 3 x min(combo, 25) per note).
static func rhythm_max_score(note_count: int) -> int:
    var total := 0
    for k in range(1, note_count + 1):
        total += 100 + 3 * mini(k, 25)
    return total

# Rhythm Rush: tempo and windows never get easier, lanes never fall, the chart is legal and the goal never falls.
static func _validate_rhythm(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var params: Dictionary = lv.get("params", {})
    var beat: float = float(params.get("beat_interval", 0.0))
    var hit: float = float(params.get("hit_window", 0.0))
    var perfect: float = float(params.get("perfect_window", 0.0))
    var travel: float = float(params.get("travel_time", 0.0))
    var lanes: int = int(params.get("lanes", 0))
    var chart: Array = params.get("chart", [])
    var goal: int = int(lv.get("goal_score", 0))
    var stars: Dictionary = lv.get("stars", {})
    if beat < 0.3 or beat > 1.2 or beat > float(state["rh_beat"]) + 0.0005:
        errors.append(tag + ": beat_interval must be 0.3-1.2 s and never get slower")
    if hit < 0.1 or hit > 0.6 or hit > float(state["rh_hit"]) + 0.0005 or perfect <= 0.03 or perfect >= hit or perfect > float(state["rh_perf"]) + 0.0005:
        errors.append(tag + ": hit_window 0.1-0.6 and perfect_window (above 0.03, below the hit window) must never get wider")
    if travel < 1.0 or travel > 2.5 or travel > float(state["rh_travel"]) + 0.0005:
        errors.append(tag + ": travel_time must be 1.0-2.5 s and never get longer")
    if lanes < 2 or lanes > 4 or lanes < int(state["rh_lanes"]):
        errors.append(tag + ": lanes must be 2-4 and never fall")
    if chart.size() < 8 or chart.size() > 150 or chart.size() < int(params.get("note_total", 0)):
        errors.append(tag + ": chart must have 8-150 notes (at least note_total)")
        return
    var last_in_lane := {}
    var prev_beat := -1.0
    for entry in chart:
        if typeof(entry) != TYPE_ARRAY or (entry as Array).size() != 2:
            errors.append(tag + ": every chart note must be [beat, lane]")
            return
        var b: float = float(entry[0])
        var lane: int = int(entry[1])
        if b < prev_beat - 0.0001 or b < 0.0:
            errors.append(tag + ": chart beats must not go backwards")
            return
        if lane < 0 or lane >= lanes:
            errors.append(tag + ": a note is outside the active lanes")
            return
        if last_in_lane.has(lane) and (b - float(last_in_lane[lane])) * beat < 1.8 * hit - 0.001:
            errors.append(tag + ": two notes in one lane are closer than 1.8 hit windows")
            return
        last_in_lane[lane] = b
        prev_beat = b
    if int(params.get("max_score", 0)) != rhythm_max_score(chart.size()):
        errors.append(tag + ": max_score does not match the chart")
    if goal < 1 or goal < int(state["rh_goal"]) or goal >= int(params.get("max_score", 0)):
        errors.append(tag + ": goal must be at least 1, never fall and stay below the best possible score")
    if int(stars.get("two_score", -1)) != goal or int(stars.get("three_score", 0)) <= goal or int(stars.get("three_score", 0)) > int(params.get("max_score", 0)):
        errors.append(tag + ": two_score must equal the goal and three_score must be above it and reachable")
    state["rh_beat"] = beat
    state["rh_hit"] = hit
    state["rh_perf"] = perfect
    state["rh_travel"] = travel
    state["rh_lanes"] = lanes
    state["rh_goal"] = goal

# Neon Dodge: the round only gets longer, hazards only get faster / denser / smarter, the goal never falls.
static func _validate_dodge(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var params: Dictionary = lv.get("params", {})
    var prev: Dictionary = state["dg"]
    var round_len: float = float(params.get("round_length", 0.0))
    var start: float = float(params.get("spawn_start", 0.0))
    var smin: float = float(params.get("spawn_min", 0.0))
    var decay: float = float(params.get("spawn_decay", -1.0))
    var speed: float = float(params.get("speed_start", 0.0))
    var gain: float = float(params.get("speed_gain", -1.0))
    var aim: float = float(params.get("aim_chance", -1.0))
    var spread: float = float(params.get("aim_spread", 0.0))
    var drift: float = float(params.get("drift_chance", -1.0))
    var dspeed: float = float(params.get("drift_speed", -1.0))
    var wave: float = float(params.get("wave_interval", -1.0))
    var gap: int = int(params.get("wave_gap", 0))
    var tight: float = float(params.get("wave_tight", -1.0))
    var goal: int = int(lv.get("goal_score", 0))
    var stars: Dictionary = lv.get("stars", {})
    var eps := 0.0005
    if round_len < 15.0 or round_len > 90.0 or round_len < float(prev["round"]):
        errors.append(tag + ": round_length must be 15-90 s and never get shorter")
    if smin < 0.12 or start < smin or start > 1.2 or smin > float(prev["min"]) + eps or start > float(prev["start"]) + eps:
        errors.append(tag + ": spawn_min (at least 0.12 s) and spawn_start must never get slower, and start must be at least min")
    if decay < 0.0 or decay > 0.03 or decay < float(prev["decay"]) - eps:
        errors.append(tag + ": spawn_decay must be 0-0.03 and never fall")
    if speed < 120.0 or speed > 450.0 or speed < float(prev["speed"]) - eps or gain < 0.0 or gain > 10.0 or gain < float(prev["gain"]) - eps:
        errors.append(tag + ": speed_start (120-450) and speed_gain (0-10) must never fall")
    if aim < 0.0 or aim > 0.9 or aim < float(prev["aim"]) - eps or spread < 0.03 or spread > 0.5:
        errors.append(tag + ": aim_chance must be 0-0.9 and never fall, aim_spread 0.03-0.5")
    if drift < 0.0 or drift > 0.8 or drift < float(prev["drift"]) - eps or dspeed < 0.0 or dspeed > 0.4 or dspeed < float(prev["dspeed"]) - eps:
        errors.append(tag + ": drift_chance (0-0.8) and drift_speed (0-0.4) must never fall")
    if wave < 0.0 or (wave > 0.0 and (wave < 2.5 or wave > float(prev["wave"]) + eps)):
        errors.append(tag + ": wave_interval must be 0 (none) or at least 2.5 s and never get longer once walls start")
    if float(prev["wave"]) < 9000.0 and wave <= 0.0:
        errors.append(tag + ": walls must not stop once they have started")
    if wave > 0.0 and (gap < 1 or gap > 3 or gap > int(prev["gap"])):
        errors.append(tag + ": wave_gap must be 1-3 slots and never grow")
    if tight < 0.0 or tight > 1.0 or tight < float(prev["tight"]) - eps or (tight > 0.0 and wave <= 0.0):
        errors.append(tag + ": wave_tight must be 0-1, never fall and only apply when walls exist")
    if goal < 5 or goal < int(prev["goal"]) or float(goal) > round_len - 3.0:
        errors.append(tag + ": goal must be at least 5 s, never fall and be at least 3 s shorter than the round")
    if int(stars.get("two_score", -1)) != goal or int(stars.get("three_score", 0)) != int(round_len):
        errors.append(tag + ": two_score must equal the goal and three_score must equal the round length")
    prev["round"] = round_len
    prev["start"] = start
    prev["min"] = smin
    prev["decay"] = decay
    prev["speed"] = speed
    prev["gain"] = gain
    prev["aim"] = aim
    prev["drift"] = drift
    prev["dspeed"] = dspeed
    if wave > 0.0:
        prev["wave"] = wave
        prev["gap"] = gap
    prev["tight"] = tight
    prev["goal"] = goal

# Tile Slide: the board is a legal permutation, the stored solution really solves it in `par` moves,
# boards only grow, par never falls by more than 2 on the same board size.
static func _validate_slide(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var params: Dictionary = lv.get("params", {})
    var cols: int = int(params.get("cols", 0))
    var rows: int = int(params.get("rows", 0))
    var tiles: Array = params.get("tiles", [])
    var solution: Array = params.get("solution", [])
    var par: int = int(params.get("par", 0))
    var stars: Dictionary = lv.get("stars", {})
    var three: int = int(stars.get("three_moves", -1))
    var two: int = int(stars.get("two_moves", -1))
    var cells: int = cols * rows
    if cols < 2 or cols > 4 or rows < 2 or rows > 5 or cells < int(state["sl_cells"]):
        errors.append(tag + ": board must be 2-4 columns by 2-5 rows and never get smaller")
        return
    if tiles.size() != cells:
        errors.append(tag + ": tiles must list every cell")
        return
    var seen := {}
    for t in tiles:
        var v: int = int(t)
        if v < 0 or v >= cells or seen.has(v):
            errors.append(tag + ": tiles must be 0 (empty) and 1.." + str(cells - 1) + " once each")
            return
        seen[v] = true
    var board: Array = []
    for t in tiles:
        board.append(int(t))
    var solved_board: Array = []
    for v in range(1, cells):
        solved_board.append(v)
    solved_board.append(0)
    if board == solved_board:
        errors.append(tag + ": the puzzle starts already solved")
        return
    var empty: int = board.find(0)
    for step in solution:
        var c: int = int(step)
        var dx: int = absi(c % cols - empty % cols)
        var dy: int = absi(int(c / cols) - int(empty / cols))
        if c < 0 or c >= cells or dx + dy != 1:
            errors.append(tag + ": the stored solution makes an illegal move")
            return
        board[empty] = board[c]
        board[c] = 0
        empty = c
    if board != solved_board:
        errors.append(tag + ": the stored solution does not solve the puzzle")
        return
    if par != solution.size() or par < 1:
        errors.append(tag + ": par must equal the stored solution length")
    if cells == int(state["sl_cells"]) and par < int(state["sl_par"]) - 2:
        errors.append(tag + ": par must not fall by more than 2 on the same board size")
    if three < par or two < three:
        errors.append(tag + ": star thresholds must satisfy par <= three_moves <= two_moves")
    state["sl_cells"] = cells
    state["sl_par"] = par

# Fruit Catch: rounds only get longer, objects faster and denser, bombs more likely, the basket narrower; goals never fall.
static func _validate_fruit(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var params: Dictionary = lv.get("params", {})
    var prev: Dictionary = state["fr"]
    var round_len: float = float(params.get("round_length", 0.0))
    var start: float = float(params.get("spawn_start", 0.0))
    var smin: float = float(params.get("spawn_min", 0.0))
    var decay: float = float(params.get("spawn_decay", -1.0))
    var speed: float = float(params.get("speed_start", 0.0))
    var gain: float = float(params.get("speed_gain", -1.0))
    var bstart: float = float(params.get("bomb_start", -1.0))
    var bmax: float = float(params.get("bomb_max", -1.0))
    var bramp: float = float(params.get("bomb_ramp", -1.0))
    var catch_half: float = float(params.get("catch_half", 0.0))
    var gold: float = float(params.get("gold_chance", -1.0))
    var gold_value: int = int(params.get("gold_value", 0))
    var sway: float = float(params.get("sway_chance", -1.0))
    var goal: int = int(lv.get("goal_score", 0))
    var stars: Dictionary = lv.get("stars", {})
    var three: int = int(stars.get("three_score", 0))
    var eps := 0.0005
    if round_len < 20.0 or round_len > 90.0 or round_len < float(prev["round"]):
        errors.append(tag + ": round_length must be 20-90 s and never get shorter")
    if smin < 0.12 or start < smin or start > 1.2 or smin > float(prev["min"]) + eps or start > float(prev["start"]) + eps:
        errors.append(tag + ": spawn_min (at least 0.12 s) and spawn_start must never get slower, and start must be at least min")
    if decay < 0.0 or decay > 0.03 or decay < float(prev["decay"]) - eps:
        errors.append(tag + ": spawn_decay must be 0-0.03 and never fall")
    if speed < 120.0 or speed > 450.0 or speed < float(prev["speed"]) - eps or gain < 0.0 or gain > 10.0 or gain < float(prev["gain"]) - eps:
        errors.append(tag + ": speed_start (120-450) and speed_gain (0-10) must never fall")
    if bstart < 0.0 or bmax < bstart or bmax > 0.5 or bramp < 0.0 or bramp > 0.01 or bstart < float(prev["bstart"]) - eps or bmax < float(prev["bmax"]) - eps or bramp < float(prev["bramp"]) - eps:
        errors.append(tag + ": bomb chances must satisfy 0 <= start <= max <= 0.5, ramp 0-0.01, and never fall")
    if catch_half < 0.05 or catch_half > 0.2 or catch_half > float(prev["catch"]) + eps:
        errors.append(tag + ": catch_half must be 0.05-0.2 and never grow")
    if gold < 0.0 or gold > 0.5 or gold < float(prev["gold"]) - eps or gold_value < 10 or gold_value > 100 or sway < 0.0 or sway > 0.9 or sway < float(prev["sway"]) - eps:
        errors.append(tag + ": gold_chance (0-0.5), gold_value (10-100) and sway_chance (0-0.9) must be in range and never fall")
    if goal < 20 or goal < int(prev["goal"]):
        errors.append(tag + ": goal must be at least 20 and never fall")
    # a flawless run catches every fruit: at most one object per spawn_min seconds, each worth the golden value at most
    var ceiling: float = (round_len / smin + 1.0) * float(gold_value)
    if float(three) > ceiling or int(stars.get("two_score", -1)) != goal or three <= goal or three < int(prev["three"]):
        errors.append(tag + ": two_score must equal the goal, three_score must be above it, never fall and be reachable")
    prev["round"] = round_len
    prev["start"] = start
    prev["min"] = smin
    prev["decay"] = decay
    prev["speed"] = speed
    prev["gain"] = gain
    prev["bstart"] = bstart
    prev["bmax"] = bmax
    prev["bramp"] = bramp
    prev["catch"] = catch_half
    prev["gold"] = gold
    prev["sway"] = sway
    prev["goal"] = goal
    prev["three"] = three

# Bubble Burst: a legal starting board, colours / shots / start rows never fall, new rows only get more frequent, goals never fall.
static func _validate_bubble(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var params: Dictionary = lv.get("params", {})
    var prev: Dictionary = state["bb"]
    var colors: int = int(params.get("colors", 0))
    var shots: int = int(params.get("shots", 0))
    var push: int = int(params.get("push_every", -1))
    var layout: Array = params.get("layout", [])
    var goal: int = int(lv.get("goal_score", 0))
    var stars: Dictionary = lv.get("stars", {})
    var three: int = int(stars.get("three_score", 0))
    if colors < 3 or colors > 5 or colors < int(prev["colors"]):
        errors.append(tag + ": colors must be 3-5 and never fall")
    if shots < 15 or shots > 45 or shots < int(prev["shots"]):
        errors.append(tag + ": shots must be 15-45 and never fall")
    if layout.size() < 1 or layout.size() > 6 or layout.size() < int(prev["rows"]):
        errors.append(tag + ": the start layout must have 1-6 rows and never get smaller")
    else:
        for row in layout:
            if typeof(row) != TYPE_ARRAY or (row as Array).size() != 7:
                errors.append(tag + ": every start row must have 7 bubbles")
                return
            for c in row:
                if int(c) < 0 or int(c) >= colors:
                    errors.append(tag + ": a start bubble uses a colour that is not in play")
                    return
    if push != 0 and (push < 3 or push > 12):
        errors.append(tag + ": push_every must be 0 (never) or 3-12 shots")
    if push == 0 and bool(prev["pushing"]):
        errors.append(tag + ": new rows must not stop once they have started")
    if push > 0 and push > int(prev["push"]):
        errors.append(tag + ": push_every must never get longer")
    if goal < 60 or goal < int(prev["goal"]):
        errors.append(tag + ": goal must be at least 60 and never fall")
    if int(stars.get("two_score", -1)) != goal or three <= goal or three < int(prev["three"]) or three > 3000:
        errors.append(tag + ": two_score must equal the goal, three_score must be above it and never fall")
    prev["colors"] = colors
    prev["shots"] = shots
    prev["rows"] = layout.size()
    if push > 0:
        prev["push"] = push
        prev["pushing"] = true
    prev["goal"] = goal
    prev["three"] = three

# Gem Blocks: a legal start board that only ever gains gems, the 1-cell gem never gets more common, shapes never get smaller, goals never fall.
static func _validate_gems(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var params: Dictionary = lv.get("params", {})
    var prev: Dictionary = state["gm"]
    var start: Array = params.get("start", [])
    var single: float = float(params.get("single_chance", -1.0))
    var big: float = float(params.get("big_bias", -1.0))
    var goal: int = int(lv.get("goal_score", 0))
    var stars: Dictionary = lv.get("stars", {})
    var three: int = int(stars.get("three_score", 0))
    var eps := 0.0001
    var cells := ""
    if start.size() != 8:
        errors.append(tag + ": the start board must have 8 rows")
    else:
        for row in start:
            if typeof(row) != TYPE_STRING or str(row).length() != 8:
                errors.append(tag + ": every start row must be a string of 8 characters")
                cells = ""
                break
            for ch in str(row):
                if ch != "#" and ch != ".":
                    errors.append(tag + ": start rows may only contain # and .")
                    return
            cells += str(row)
        if cells.length() == 64:
            var filled := 0
            for i in range(64):
                if cells[i] == "#":
                    filled += 1
            if filled > 30:
                errors.append(tag + ": at most 30 start gems")
            for k in range(8):
                var full_row := true
                var full_col := true
                for j in range(8):
                    if cells[k * 8 + j] != "#":
                        full_row = false
                    if cells[j * 8 + k] != "#":
                        full_col = false
                if full_row or full_col:
                    errors.append(tag + ": no row or column may start full")
                    break
            var before: String = str(prev["cells"])
            if before.length() == 64:
                for i in range(64):
                    if before[i] == "#" and cells[i] != "#":
                        errors.append(tag + ": the start board must keep every gem of the previous level")
                        break
    if single < 0.0 or single > 1.0 or single > float(prev["single"]) + eps:
        errors.append(tag + ": single_chance must be 0-1 and never rise")
    if big < 0.3 or big > 0.9 or big < float(prev["big"]) - eps:
        errors.append(tag + ": big_bias must be 0.3-0.9 and never fall")
    if goal < 60 or goal < int(prev["goal"]):
        errors.append(tag + ": goal must be at least 60 and never fall")
    if int(stars.get("two_score", -1)) != goal or three <= goal or three < int(prev["three"]) or three > 6000:
        errors.append(tag + ": two_score must equal the goal, three_score must be above it and never fall")
    if cells.length() == 64:
        prev["cells"] = cells
    prev["single"] = single
    prev["big"] = maxf(big, float(prev["big"]))
    prev["goal"] = goal
    prev["three"] = three

# Rune Runner: runs only get longer, objects faster and denser, crystals and walls more likely, goals never fall.
static func _validate_runner(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var params: Dictionary = lv.get("params", {})
    var prev: Dictionary = state["rn"]
    var round_len: float = float(params.get("round_length", 0.0))
    var start: float = float(params.get("spawn_start", 0.0))
    var smin: float = float(params.get("spawn_min", 0.0))
    var decay: float = float(params.get("spawn_decay", -1.0))
    var speed: float = float(params.get("speed_start", 0.0))
    var gain: float = float(params.get("speed_gain", -1.0))
    var haz: float = float(params.get("hazard_chance", -1.0))
    var wall: float = float(params.get("wall_chance", -1.0))
    var gold: float = float(params.get("gold_chance", -1.0))
    var gold_value: int = int(params.get("gold_value", 0))
    var goal: int = int(lv.get("goal_score", 0))
    var stars: Dictionary = lv.get("stars", {})
    var three: int = int(stars.get("three_score", 0))
    var eps := 0.0005
    if round_len < 20.0 or round_len > 90.0 or round_len < float(prev["round"]):
        errors.append(tag + ": round_length must be 20-90 s and never get shorter")
    if smin < 0.3 or start < smin or start > 1.5 or smin > float(prev["min"]) + eps or start > float(prev["start"]) + eps:
        errors.append(tag + ": spawn_min (at least 0.3 s) and spawn_start must never get slower, and start must be at least min")
    if decay < 0.0 or decay > 0.02 or decay < float(prev["decay"]) - eps:
        errors.append(tag + ": spawn_decay must be 0-0.02 and never fall")
    if speed < 0.2 or speed > 1.0 or speed < float(prev["speed"]) - eps or gain < 0.0 or gain > 0.02 or gain < float(prev["gain"]) - eps:
        errors.append(tag + ": speed_start (0.2-1.0) and speed_gain (0-0.02) must never fall")
    if haz < 0.2 or haz > 0.8 or haz < float(prev["haz"]) - eps or wall < 0.0 or wall > 0.6 or wall < float(prev["wall"]) - eps:
        errors.append(tag + ": hazard_chance (0.2-0.8) and wall_chance (0-0.6) must be in range and never fall")
    if gold < 0.0 or gold > 0.5 or gold < float(prev["gold"]) - eps or gold_value < 12 or gold_value > 100:
        errors.append(tag + ": gold_chance (0-0.5) must never fall and gold_value must be 12-100")
    if goal < 40 or goal < int(prev["goal"]):
        errors.append(tag + ": goal must be at least 40 and never fall")
    # a flawless run collects at most one rune per spawn (golden value at most) and gets one point per second
    var ceiling: float = (round_len / smin + 1.0) * float(gold_value) + round_len
    if float(three) > ceiling or int(stars.get("two_score", -1)) != goal or three <= goal or three < int(prev["three"]):
        errors.append(tag + ": two_score must equal the goal, three_score must be above it, never fall and be reachable")
    prev["round"] = round_len
    prev["start"] = start
    prev["min"] = smin
    prev["decay"] = decay
    prev["speed"] = speed
    prev["gain"] = gain
    prev["haz"] = haz
    prev["wall"] = wall
    prev["gold"] = gold
    prev["goal"] = goal
    prev["three"] = three
