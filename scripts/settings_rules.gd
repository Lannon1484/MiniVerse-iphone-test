extends RefCounted
# Phase 43: pure Settings rules (no UI): which tab a page belongs to, where back goes, volume steps.

const TABS := ["general", "look", "data", "about"]
const TAB_LABELS := {"general": "General", "look": "Look", "data": "Data", "about": "About"}
const VOLUME_STEP := 10


static func tab_for(section: String) -> String:
    match section:
        "general", "home", "audio", "help", "tutorials":
            return "general"
        "look", "appearance", "backgrounds":
            return "look"
        "data", "reset_one", "confirm_reset_one":
            return "data"
        "about":
            return "about"
    return "general"


# Sub-pages return to their tab; the tabs themselves have no back button ("").
static func back_target(section: String) -> String:
    if TABS.has(section) or ["home", "audio", "help", "appearance"].has(section):
        return ""
    return tab_for(section)


static func tab_label(tab: String) -> String:
    return str(TAB_LABELS.get(tab, tab.capitalize()))


static func step_volume(current: int, delta: int) -> int:
    return clampi(roundi(current / float(VOLUME_STEP)) * VOLUME_STEP + delta, 0, 100)


static func volume_db(percent: int) -> float:
    if percent <= 0:
        return -80.0
    return linear_to_db(clampf(percent / 100.0, 0.0, 1.0))
