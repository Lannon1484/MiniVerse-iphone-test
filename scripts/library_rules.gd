extends RefCounted
# Phase 40: pure browsing rules for the Game Library (no UI), so they scale to 50+ games and can be tested.
# A "game" is a Dictionary with at least id, title, genre, desc (the GAMES entries in main.gd).

const SORT_MODES := ["NEWEST", "A-Z", "MY PROGRESS", "MOST PLAYED"]
const NEW_COUNT := 5
const PAGE_SIZE := 12
const TARGET_GAMES := 50
const CATEGORY_ORDER := ["ARCADE", "PUZZLE", "REFLEX", "STRATEGY"]


# Filter chips: ALL, NEW, FAVORITES, then every category in use (known ones first, new ones alphabetically).
static func filters(games: Array, categories: Dictionary) -> Array:
    var result: Array = ["ALL", "NEW", "FAVORITES"]
    var used: Array = []
    for g in games:
        var c: String = str(categories.get(str(g.id), ""))
        if c != "" and not used.has(c):
            used.append(c)
    for c in CATEGORY_ORDER:
        if used.has(c):
            result.append(c)
    var extra: Array = []
    for c in used:
        if not CATEGORY_ORDER.has(c):
            extra.append(c)
    extra.sort()
    result.append_array(extra)
    return result


# The newest NEW_COUNT games are "new" (the end of the GAMES list is the newest).
static func new_ids(games: Array) -> Array:
    var ids: Array = []
    var start: int = maxi(0, games.size() - NEW_COUNT)
    for i in range(start, games.size()):
        ids.append(str(games[i].id))
    return ids


static func matches_filter(g: Dictionary, filter: String, categories: Dictionary, new_list: Array, favorites: Dictionary) -> bool:
    var id: String = str(g.id)
    if filter == "ALL":
        return true
    if filter == "NEW":
        return new_list.has(id)
    if filter == "FAVORITES":
        return bool(favorites.get(id, false))
    return str(categories.get(id, "")) == filter


# Case-insensitive; every word typed must appear in the title, genre, category or description.
static func matches_search(g: Dictionary, query: String, categories: Dictionary) -> bool:
    var q: String = query.strip_edges().to_lower()
    if q == "":
        return true
    var hay: String = ("%s %s %s %s" % [str(g.title), str(g.genre), str(categories.get(str(g.id), "")), str(g.desc)]).to_lower()
    for word in q.split(" ", false):
        if not hay.contains(word):
            return false
    return true


# ctx: {"categories": {}, "favorites": {}, "play_counts": {}, "completed": {}}  ("completed" = levels cleared per game)
static func browse(games: Array, filter: String, query: String, sort_mode: String, ctx: Dictionary) -> Array:
    var categories: Dictionary = ctx.get("categories", {})
    var favorites: Dictionary = ctx.get("favorites", {})
    var new_list: Array = new_ids(games)
    var rows: Array = []
    for i in range(games.size()):
        var g: Dictionary = games[i]
        if matches_filter(g, filter, categories, new_list, favorites) and matches_search(g, query, categories):
            rows.append({"game": g, "index": i})
    var plays: Dictionary = ctx.get("play_counts", {})
    var done: Dictionary = ctx.get("completed", {})
    # 73.1: games the player owns come before games that are for sale, whatever the sort.
    var locked: Dictionary = ctx.get("locked", {})
    rows.sort_custom(func(a, b) -> bool:
        var ga: Dictionary = a["game"]
        var gb: Dictionary = b["game"]
        var la: bool = locked.has(str(ga.id))
        var lb: bool = locked.has(str(gb.id))
        if la != lb:
            return lb
        match sort_mode:
            "A-Z":
                return str(ga.title).naturalnocasecmp_to(str(gb.title)) < 0
            "MY PROGRESS":
                var pa: int = int(done.get(str(ga.id), 0))
                var pb: int = int(done.get(str(gb.id), 0))
                if pa != pb:
                    return pa > pb
            "MOST PLAYED":
                var ca: int = int(plays.get(str(ga.id), 0))
                var cb: int = int(plays.get(str(gb.id), 0))
                if ca != cb:
                    return ca > cb
        return int(a["index"]) > int(b["index"])   # newest first, also the tie-breaker
    )
    var result: Array = []
    for r in rows:
        result.append(r["game"])
    return result


static func next_sort(current: String) -> String:
    var i: int = SORT_MODES.find(current)
    return SORT_MODES[(i + 1) % SORT_MODES.size()]


# "Show more" paging: how many tiles are visible, and how many remain hidden.
static func visible_count(total: int, pages_shown: int) -> int:
    return mini(total, maxi(1, pages_shown) * PAGE_SIZE)


static func hidden_count(total: int, pages_shown: int) -> int:
    return maxi(0, total - visible_count(total, pages_shown))


static func coming_soon(released: int) -> int:
    return maxi(0, TARGET_GAMES - released)
