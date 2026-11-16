extends RefCounted
# Phase 52.2: tutorial pages - the data (data/tutorials.json) and the rules for paging. No scene code lives here, so it is easy to test.
const DATA_PATH := "res://data/tutorials.json"
const MAX_PAGES := 4
const MAX_TEXT := 240

static var _cache: Dictionary = {}
static var _loaded := false

static func _load() -> void:
    if _loaded:
        return
    _loaded = true
    _cache = {}
    if not FileAccess.file_exists(DATA_PATH):
        return
    var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
    if parsed is Dictionary and (parsed as Dictionary).get("tutorials") is Dictionary:
        _cache = (parsed as Dictionary)["tutorials"]

static func has(id: String) -> bool:
    _load()
    return _cache.has(id)

# Every page is {"title": String, "text": String}. An unknown game gets one plain page, so the app never shows an empty card.
static func pages(id: String) -> Array:
    _load()
    var result: Array = []
    if _cache.has(id) and (_cache[id] as Dictionary).get("pages") is Array:
        for raw in (_cache[id] as Dictionary)["pages"]:
            if raw is Dictionary:
                result.append({"title": str(raw.get("title", "")), "text": str(raw.get("text", ""))})
    if result.is_empty():
        result.append({"title": "THE BASICS", "text": "Follow the goal shown at the top of the screen and have fun!"})
    return result

static func page_count(id: String) -> int:
    return pages(id).size()

static func clamp_page(index: int, count: int) -> int:
    return clampi(index, 0, maxi(0, count - 1))

static func is_last(index: int, count: int) -> bool:
    return index >= count - 1

# What the two buttons say on a page. Back is hidden on the first page; Skip is hidden on the last.
static func labels(index: int, count: int) -> Dictionary:
    var last: bool = is_last(index, count)
    return {"next": "LET'S PLAY!" if last else "NEXT", "show_back": index > 0, "show_skip": not last}

# One problem per line; empty when every listed game has well-formed pages.
static func validate(ids: Array) -> Array[String]:
    _load()
    var problems: Array[String] = []
    for id in ids:
        if not _cache.has(str(id)):
            problems.append("%s has no tutorial" % str(id))
            continue
        var list: Array = pages(str(id))
        if list.size() < 1 or list.size() > MAX_PAGES:
            problems.append("%s has %d pages (1 to %d allowed)" % [str(id), list.size(), MAX_PAGES])
        for page in list:
            if str(page["title"]).strip_edges().is_empty() or str(page["text"]).strip_edges().is_empty():
                problems.append("%s has an empty title or text" % str(id))
            elif str(page["text"]).length() > MAX_TEXT:
                problems.append("%s has a page longer than %d characters" % [str(id), MAX_TEXT])
    for key in _cache.keys():
        if not ids.has(str(key)):
            problems.append("tutorial for unknown game %s" % str(key))
    return problems
