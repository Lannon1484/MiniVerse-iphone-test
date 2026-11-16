extends RefCounted
# Phase 47: pure rules for the results screen (no UI).

# Puzzle games have no score-vs-goal meter.
const NO_METER_GAMES := ["memory", "sort", "dots"]


static func headline(passed: bool) -> String:
    return "VICTORY!" if passed else "KEEP GOING!"


static func subtitle(played_level: int, passed: bool) -> String:
    return "Level %d  •  %s" % [played_level, "Goal reached!" if passed else "You can retry this level."]


static func has_goal_meter(game_id: String) -> bool:
    return not NO_METER_GAMES.has(game_id)


# Score as a percent of the goal (can pass 100).
static func goal_percent(score: int, goal: int) -> int:
    return int(round(float(score) / float(maxi(goal, 1)) * 100.0))


static func meter_value(score: int, goal: int) -> float:
    return clampf(float(score) / float(maxi(goal, 1)) * 100.0, 0.0, 100.0)


static func star_earned(star_index: int, stars: int) -> bool:
    return star_index < stars


# Button list for the action area, in display order: "next", "retry", "home" ("song" is added for rhythm).
static func actions(passed: bool, game_id: String) -> Array:
    var list: Array = []
    if passed:
        list.append("next")
    if passed and game_id == "rhythm":
        list.append("song")
    list.append("retry")
    list.append("home")
    return list
