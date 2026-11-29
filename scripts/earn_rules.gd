extends RefCounted
# Phase 44: pure Earn / rewards rules (no UI): task states, button wording, login calendar, achievement filters.

const SECTIONS := ["login", "missions", "weekly", "achievements", "mastery", "events"]
const ACHIEVEMENT_FILTERS := ["ALL", "UNLOCKED", "LOCKED"]
const ACHIEVEMENT_PAGE_SIZE := 10
const Economy = preload("res://scripts/economy.gd")
const LOGIN_COINS = Economy.LOGIN_COINS
const LOGIN_XP = Economy.LOGIN_XP


# "claimed", "ready" (done, waiting to be claimed) or "progress".
static func task_state(progress: int, target: int, claimed: bool) -> String:
    if claimed:
        return "claimed"
    if progress >= target:
        return "ready"
    return "progress"


# Text for the card's action button ("" = no button).
static func button_text(state: String, game_name: String) -> String:
    if state == "ready":
        return "CLAIM"
    if state == "progress" and game_name != "":
        return "PLAY %s" % game_name
    return ""


static func status_text(state: String, progress: int, target: int) -> String:
    if state == "claimed":
        return "CLAIMED"
    if state == "ready":
        return "READY!"
    return "%d / %d" % [mini(progress, target), target]


# Where the login calendar stands. Returns {"next_day": 1..7 (0 = nothing to claim today), "claimed": days shown as done}.
# streak = current login streak (0..7), can_claim = today's reward is still open,
# consecutive = the last claim was yesterday (so the streak continues).
static func login_state(streak: int, can_claim: bool, consecutive: bool) -> Dictionary:
    if not can_claim:
        return {"next_day": 0, "claimed": clampi(streak, 0, 7)}
    var next_day: int = 1
    if consecutive and streak > 0:
        next_day = mini(streak + 1, 7)
    return {"next_day": next_day, "claimed": next_day - 1}


# "claimed", "next" or "upcoming" for calendar day 1..7.
static func day_state(day: int, state: Dictionary) -> String:
    if day == int(state["next_day"]):
        return "next"
    if day <= int(state["claimed"]):
        return "claimed"
    return "upcoming"


static func filter_matches(unlocked: bool, filter: String) -> bool:
    if filter == "UNLOCKED":
        return unlocked
    if filter == "LOCKED":
        return not unlocked
    return true


static func visible_count(total: int, pages_shown: int) -> int:
    return mini(total, maxi(1, pages_shown) * ACHIEVEMENT_PAGE_SIZE)


static func filter_label(filter: String, unlocked: int, total: int) -> String:
    if filter == "UNLOCKED":
        return "UNLOCKED (%d)" % unlocked
    if filter == "LOCKED":
        return "LOCKED (%d)" % (total - unlocked)
    return "ALL (%d)" % total
