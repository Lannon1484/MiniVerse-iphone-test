extends SceneTree
# Phase 73.1: on the Games page, the games the player owns come first, then the games for sale, in every sort and filter.
# Every check runs, so one failure does not hide the others.
# Run through RUN_TESTS.bat (sandboxed user data).
const Main = preload("res://scripts/main.gd")
const Economy = preload("res://scripts/economy.gd")
const LibraryRules = preload("res://scripts/library_rules.gd")
var failures := 0
var main


func _initialize() -> void:
    create_timer(60.0).timeout.connect(_watchdog)
    call_deferred("_run")

func _watchdog() -> void:
    print("QA_FAIL watchdog: the test did not finish (look for SCRIPT ERROR above)")
    quit(3)

func _check(ok: bool, message: String) -> void:
    if ok:
        print("QA_PASS " + message)
    else:
        failures += 1
        print("QA_FAIL " + message)

func _frames(n: int) -> void:
    for i in range(n):
        await process_frame

# True when no owned game comes after a locked one.
func _owned_first(ids: Array) -> bool:
    var seen_locked := false
    for id in ids:
        if not main._game_owned(str(id)):
            seen_locked = true
        elif seen_locked:
            return false
    return true

func _list(filter: String, sort_mode: String) -> Array:
    return LibraryRules.browse(main.GAMES, filter, "", sort_mode, main._library_context()).map(func(g): return str(g.id))

# The games on the Games page, top to bottom, from their tile pictures.
func _shown() -> Array:
    var ids: Array = []
    for node in main.library_dynamic.find_children("*", "TextureButton", true, false):
        var path: String = (node as TextureButton).texture_normal.resource_path
        if path.contains("/tile_"):
            ids.append(path.get_file().get_basename().trim_prefix("tile_"))
    return ids

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not directory.contains("phase_73_1_sandbox"):
        print("QA_FAIL not an isolated user-data directory; refusing to run")
        quit(2)
        return
    root.size = Vector2i(720, 1280)
    main = Main.new()
    main.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(main)
    await _frames(4)
    main.sound_enabled = false

    # A new player: the 10 free games first, newest first among them.
    var newest: Array = _list("ALL", "NEWEST")
    var free_newest: Array = Economy.FREE_GAMES.duplicate()
    free_newest.reverse()
    _check(newest.slice(0, 10) == free_newest, "the 10 free games come first, newest first: %s" % [newest.slice(0, 10)])
    _check(newest.size() == 50 and newest[10] == "dice", "then the games for sale, newest first (%s)" % [newest[10] if newest.size() > 10 else "none"])

    # Every sort and filter puts owned games first.
    main.owned_games["gems"] = true
    main.owned_games["dice"] = true
    var wrong: Array = []
    for sort_mode in LibraryRules.SORT_MODES:
        for filter in ["ALL", "NEW", "ARCADE", "PUZZLE", "REFLEX", "STRATEGY"]:
            var ids: Array = _list(filter, sort_mode)
            if not _owned_first(ids):
                wrong.append("%s/%s" % [filter, sort_mode])
    _check(wrong.is_empty(), "owned games come first in every sort and filter: %s" % [wrong])
    var az: Array = _list("ALL", "A-Z")
    var owned_az: Array = az.slice(0, 12)
    var sorted_az: Array = owned_az.duplicate()
    sorted_az.sort_custom(func(a, b): return main._game_name(a).naturalnocasecmp_to(main._game_name(b)) < 0)
    _check(owned_az == sorted_az and owned_az.has("gems") and owned_az.has("dice"), "within the owned games, the sort still applies (A-Z): %s" % [owned_az])

    # The Games page shows them in that order, and a bought game moves up.
    main.library_query = ""
    main.library_filter = "ALL"
    main.library_sort = "NEWEST"
    main.library()
    await _frames(4)
    var shown: Array = _shown()
    _check(shown.size() >= 12 and _owned_first(shown) and shown[0] == "dice", "the Games page lists owned games first, newest first (%s)" % [shown.slice(0, 3)])
    main.coins = 500
    main.library_game_page("bridges")
    await _frames(2)
    main._buy_game_with_coins("bridges")
    await _frames(2)
    main.library()
    await _frames(4)
    shown = _shown()
    _check(shown.find("bridges") >= 0 and shown.find("bridges") < 13 and _owned_first(shown), "a game that was just bought joins the owned games at the top (place %d)" % (shown.find("bridges") + 1))

    print("QA_RESULT=%s failures=%d" % ["PASS" if failures == 0 else "FAIL", failures])
    quit(0 if failures == 0 else 1)
