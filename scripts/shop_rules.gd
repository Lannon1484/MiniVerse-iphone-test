extends RefCounted
# Phase 41: pure Shop rules (no UI) so the cosmetic catalogue can grow and be tested.
# An item is a Dictionary from the catalogs in economy.gd, which also explains the unlock types.
const Economy = preload("res://scripts/economy.gd")

const CATEGORIES := ["themes", "avatars", "frames", "name_styles", "banners", "decorations", "effects", "backgrounds"]
# What the Shop calls a category, if it isn't just its name.
const LABELS := {"name_styles": "NAMES", "decorations": "DECOR"}
const FILTERS := ["ALL", "OWNED", "AVAILABLE"]


# "equipped", "owned", "premium" (real money), "locked" (still to be earned), "buy" (can pay) or "poor" (cannot pay yet)
static func item_state(item: Dictionary, owned: bool, equipped: bool, coins: int, player_level: int) -> String:
    if equipped:
        return "equipped"
    if owned:
        return "owned"
    if Economy.unlock_type(item) == "money":
        return "premium"
    if int(item.get("level_required", 0)) > player_level or int(item.get("levels_cleared_required", 0)) > 0 or int(item.get("achievement_claims_required", 0)) > 0:
        return "locked"
    return "buy" if coins >= int(item.get("price", 0)) else "poor"


static func button_text(item: Dictionary, state: String) -> String:
    match state:
        "equipped":
            return "EQUIPPED"
        "owned":
            return "EQUIP"
        "locked":
            return "UNLOCK AT LEVEL %d" % int(item.get("level_required", 0))
    return "BUY FOR %d COINS" % int(item.get("price", 0))


static func label(category: String) -> String:
    return str(LABELS.get(category, category.to_upper()))


static func price_text(item: Dictionary, state: String) -> String:
    if state == "equipped" or state == "owned":
        return "OWNED"
    if state == "locked":
        return "LEVEL %d" % int(item.get("level_required", 0))
    if int(item.get("price", 0)) <= 0:
        return "FREE"
    return str(int(item.get("price", 0)))


static func filter_items(items: Array, filter: String, owned: Dictionary) -> Array:
    var result: Array = []
    for item in items:
        var has_it: bool = owned.has(str(item["id"]))
        if filter == "OWNED" and not has_it:
            continue
        if filter == "AVAILABLE" and has_it:
            continue
        result.append(item)
    return result


static func owned_count(items: Array, owned: Dictionary) -> int:
    var count: int = 0
    for item in items:
        if owned.has(str(item["id"])):
            count += 1
    return count
