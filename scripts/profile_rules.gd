extends RefCounted
# Phase 42: pure Profile rules (no UI): which top tab a sub-page belongs to, the customization tiles, the games list.

const TABS := ["overview", "customize", "progress", "games"]
# 74.2: "avatars" added, so avatars can be changed here as well as in the Shop.
const CUSTOMIZE_SECTIONS := ["showcase", "name_styles", "identity", "decorations", "banners", "avatars", "frames", "badges", "titles", "collection"]
const PROGRESS_SECTIONS := ["milestones"]
const GAMES_PAGE_SIZE := 10


# Sub-pages (frames, badges, milestones...) belong to a top tab, so that tab stays highlighted.
static func tab_for(section: String) -> String:
    if TABS.has(section):
        return section
    if CUSTOMIZE_SECTIONS.has(section):
        return "customize"
    return "progress"


# Where the back button of a sub-page goes ("" = it is a top tab, no back button).
static func back_target(section: String) -> String:
    if TABS.has(section):
        return ""
    return tab_for(section)


static func tab_label(tab: String) -> String:
    return tab.capitalize()


static func games_visible(total: int, pages_shown: int) -> int:
    return mini(total, maxi(1, pages_shown) * GAMES_PAGE_SIZE)


# "Next rank" progress for a game: [current wins, target wins, is_max]
static func mastery_progress(wins: int, targets: Array) -> Array:
    var tier: int = 0
    for i in range(targets.size()):
        if wins >= int(targets[i]):
            tier = i
    if tier >= targets.size() - 1:
        return [wins, int(targets[targets.size() - 1]), true]
    return [wins, int(targets[tier + 1]), false]


# ---- Phase 45: cosmetic cards (frames first; other Profile pages can reuse these) ----
# "equipped", "owned" or "locked".
static func cosmetic_state(owned: bool, equipped: bool) -> String:
    if equipped:
        return "equipped"
    return "owned" if owned else "locked"


static func coins_missing(coins: int, price: int) -> int:
    return maxi(0, price - coins)


# Text of the card button: EQUIPPED (inactive), EQUIP, UNLOCK <price>, or NEED <n> MORE when too poor.
static func action_text(state: String, price: int, coins: int) -> String:
    if state == "equipped":
        return "EQUIPPED"
    if state == "owned":
        return "EQUIP"
    if coins < price:
        return "NEED %d MORE" % coins_missing(coins, price)
    return "UNLOCK  %d" % price


static func owned_count(owned: Dictionary, ids: Array) -> int:
    var n: int = 0
    for id in ids:
        if owned.has(str(id)):
            n += 1
    return n


# Phase 46: button text for any cosmetic card: EQUIPPED, EQUIP, REACH LEVEL n, NEED n MORE or UNLOCK price.
static func button_for(state: String, price: int, level_required: int, coins: int, level: int) -> String:
    if state == "equipped":
        return "EQUIPPED"
    if state == "owned":
        return "EQUIP"
    if level_required > level:
        return "REACH LEVEL %d" % level_required
    return action_text("locked", price, coins)


# Index of the highest rank reached (levels = ascending level needed for each rank).
static func rank_index(level: int, levels: Array) -> int:
    var index: int = 0
    for i in range(levels.size()):
        if level >= int(levels[i]):
            index = i
    return index


static func percent(owned: int, total: int) -> int:
    return int(round(100.0 * float(owned) / float(maxi(total, 1))))


# "claimed", "ready" or "locked" for a collection reward.
static func reward_state(total_owned: int, threshold: int, claimed: bool) -> String:
    if claimed:
        return "claimed"
    return "ready" if total_owned >= threshold else "locked"
