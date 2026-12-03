extends SceneTree
# Phase 40: the redesigned Game Library - browsing rules (checked with a pretend 50-game list) and the screen itself.
const Probe = preload("res://tests/reward_probe_main.gd")
const Rules = preload("res://scripts/library_rules.gd")


func _initialize() -> void:
    # If a script error stops the test half-way, Godot would otherwise wait forever. Fail loudly after 3 minutes instead.
    create_timer(180.0).timeout.connect(_watchdog)
    call_deferred("_run")

func _watchdog() -> void:
    print("QA_FAIL watchdog: the test did not finish in 3 minutes (look for SCRIPT ERROR above)")
    push_error("QA_FAIL watchdog timeout")
    quit(3)

func _check(ok: bool, message: String) -> bool:
    if not ok:
        print("QA_FAIL " + message)
        push_error("QA_FAIL " + message)
        quit(2)
        return false
    print("QA_PASS " + message)
    return true

func _collect(node: Node, out: Array, type_name: String) -> void:
    if node.is_class(type_name):
        out.append(node)
    for child in node.get_children():
        _collect(child, out, type_name)

func _texts(node: Node) -> Array:
    var labels: Array = []
    var buttons: Array = []
    _collect(node, labels, "Label")
    _collect(node, buttons, "Button")
    var texts: Array = []
    for l in labels:
        texts.append(str((l as Label).text))
    for b in buttons:
        texts.append(str((b as Button).text))
    return texts

func _button(node: Node, text: String) -> Button:
    var buttons: Array = []
    _collect(node, buttons, "Button")
    for b in buttons:
        if (b as Button).text == text:
            return b
    return null

func _ids(list: Array) -> Array:
    var ids: Array = []
    for g in list:
        ids.append(str(g.id))
    return ids

func _fake_games(count: int) -> Array:
    var games: Array = []
    for i in range(count):
        games.append({"id": "g%d" % i, "title": "Game %02d" % (count - i if i % 2 == 0 else i), "genre": "GENRE %d" % (i % 3), "desc": "does thing %d" % i})
    return games

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not _check(directory.contains("phase_40_library_sandbox"), "isolated user-data directory"):
        return

    # ---- browsing rules with a pretend 50-game catalogue ----
    var fake: Array = _fake_games(50)
    var cats: Dictionary = {}
    for i in range(50):
        cats["g%d" % i] = ["ARCADE", "PUZZLE", "REFLEX", "STRATEGY", "RPG", "CARDS"][i % 6]
    var filters: Array = Rules.filters(fake, cats)
    if not _check(filters == ["ALL", "NEW", "FAVORITES", "ARCADE", "PUZZLE", "REFLEX", "STRATEGY", "CARDS", "RPG"], "category row: fixed chips, known categories first, new ones alphabetically (%s)" % str(filters)):
        return
    var ctx := {"categories": cats, "favorites": {"g3": true, "g7": true}, "play_counts": {"g5": 9, "g6": 2}, "completed": {"g10": 30, "g11": 5, "g12": 5}}
    if not _check(Rules.new_ids(fake) == ["g45", "g46", "g47", "g48", "g49"], "NEW means the last five games"):
        return
    var all: Array = Rules.browse(fake, "ALL", "", "NEWEST", ctx)
    if not _check(all.size() == 50 and str(all[0].id) == "g49" and str(all[49].id) == "g0", "NEWEST puts the latest game first"):
        return
    if not _check(Rules.browse(fake, "NEW", "", "NEWEST", ctx).size() == 5 and _ids(Rules.browse(fake, "FAVORITES", "", "NEWEST", ctx)) == ["g7", "g3"], "NEW and FAVORITES filters"):
        return
    var arcade: Array = Rules.browse(fake, "ARCADE", "", "NEWEST", ctx)
    var all_arcade := true
    for g in arcade:
        if str(cats[str(g.id)]) != "ARCADE":
            all_arcade = false
    if not _check(arcade.size() == 9 and all_arcade, "a category filter keeps only that category (9 of 50)"):
        return
    var az: Array = Rules.browse(fake, "ALL", "", "A-Z", ctx)
    var sorted_ok := true
    for i in range(1, az.size()):
        if str(az[i - 1].title).naturalnocasecmp_to(str(az[i].title)) > 0:
            sorted_ok = false
    if not _check(sorted_ok, "A-Z sorts by title"):
        return
    var progress: Array = Rules.browse(fake, "ALL", "", "MY PROGRESS", ctx)
    if not _check(str(progress[0].id) == "g10" and str(progress[1].id) == "g12" and str(progress[2].id) == "g11", "MY PROGRESS: most levels cleared first, newest breaks ties"):
        return
    var played: Array = Rules.browse(fake, "ALL", "", "MOST PLAYED", ctx)
    if not _check(str(played[0].id) == "g5" and str(played[1].id) == "g6", "MOST PLAYED: most rounds first"):
        return
    if not _check(Rules.browse(fake, "ALL", "game 07", "NEWEST", ctx).size() == 1, "search finds a title"):
        return
    if not _check(Rules.browse(fake, "ALL", "does thing 49", "NEWEST", ctx).size() == 1 and Rules.browse(fake, "ALL", "PuZzLe", "NEWEST", ctx).size() == 9, "search matches description and category, ignoring case, all words must match"):
        return
    if not _check(Rules.browse(fake, "PUZZLE", "puzzle", "NEWEST", ctx).size() == 9 and Rules.browse(fake, "ARCADE", "puzzle", "NEWEST", ctx).is_empty() and Rules.browse(fake, "ALL", "nothing like this", "NEWEST", ctx).is_empty(), "filter and search combine; no match gives an empty list"):
        return
    if not _check(Rules.visible_count(50, 1) == 12 and Rules.visible_count(50, 5) == 50 and Rules.hidden_count(50, 1) == 38 and Rules.hidden_count(50, 5) == 0 and Rules.visible_count(5, 1) == 5, "show-more paging: 12 at a time"):
        return
    if not _check(Rules.coming_soon(17) == 33 and Rules.coming_soon(50) == 0 and Rules.coming_soon(60) == 0, "coming-soon count"):
        return
    if not _check(Rules.next_sort("NEWEST") == "A-Z" and Rules.next_sort("MOST PLAYED") == "NEWEST", "the sort button cycles through every mode"):
        return

    # ---- the screen ----
    var main = Probe.new()
    main.sound_enabled = false
    root.add_child(main)
    for i in range(4):
        await process_frame
    for path in ["res://assets/lobby/library_banner.png", "res://assets/lobby/tile_soon.png"]:
        if not _check(ResourceLoader.exists(path), "picture exists: " + path):
            return
    var released: int = main.GAMES.size()
    main.library()
    for i in range(3):
        await process_frame
    if not _check(main.current_tab == "games" and main.library_detail_id == "", "the library opens on the Games tab"):
        return
    var top: Array = _texts(main.content)
    if not _check(top.has("SORT: NEWEST") and top.has("ALL (%d)" % released) and top.has("NEW (5)") and top.has("FAVORITES (0)"), "chips with counts and the sort button are shown"):
        return
    var tiles: Array = []
    _collect(main.library_dynamic, tiles, "TextureButton")
    if not _check(tiles.size() == Rules.visible_count(released, 1), "the first page shows %d game tiles" % Rules.visible_count(released, 1)):
        return
    var hidden: int = Rules.hidden_count(released, 1)
    var more: Button = _button(main.library_dynamic, "SHOW MORE  (%d MORE)" % hidden)
    if not _check((more != null) == (hidden > 0), "the SHOW MORE button appears while games are hidden"):
        return
    if hidden > 0:
        more.pressed.emit()
        for i in range(3):
            await process_frame
        tiles.clear()
        _collect(main.library_dynamic, tiles, "TextureButton")
        if not _check(tiles.size() == Rules.visible_count(released, 2) and main.library_pages == 2, "SHOW MORE reveals the next page"):
            return
    if Rules.coming_soon(released) > 0 and Rules.hidden_count(released, main.library_pages) == 0:
        var found_soon := false
        for t in _texts(main.library_dynamic):
            if str(t).begins_with("%d MORE GAMES ARE COMING" % Rules.coming_soon(released)):
                found_soon = true
        if not _check(found_soon, "the coming-soon card tells how many games are still to come"):
            return
    # sort
    _button(main.library_dynamic, "SORT: NEWEST").pressed.emit()
    for i in range(2):
        await process_frame
    if not _check(main.library_sort == "A-Z" and _button(main.library_dynamic, "SORT: A-Z") != null, "the sort button switches to A-Z"):
        return
    main.library_sort = "NEWEST"
    # search
    main.library_query = "forge"
    main._library_refresh()
    for i in range(2):
        await process_frame
    tiles.clear()
    _collect(main.library_dynamic, tiles, "TextureButton")
    if not _check(tiles.size() == 1 and _texts(main.library_dynamic).has("Forge Master"), "searching 'forge' leaves only Forge Master"):
        return
    main.library_query = "zzzz nothing"
    main._library_refresh()
    for i in range(2):
        await process_frame
    if not _check(_texts(main.library_dynamic).has("NO MATCHES"), "a search with no result shows NO MATCHES"):
        return
    main.library_query = ""
    # favourite from a tile keeps the filter and search
    main.library_filter = "ALL"
    main._library_refresh()
    for i in range(2):
        await process_frame
    main._toggle_game_favorite("fast")
    for i in range(3):
        await process_frame
    if not _check(main.current_tab == "games" and bool(main.favorite_games.get("fast", false)) and _texts(main.library_dynamic).has("FAVORITES (1)"), "favoriting a game updates the FAVORITES chip and stays in the library"):
        return
    main.library_filter = "FAVORITES"
    main._library_refresh()
    for i in range(2):
        await process_frame
    tiles.clear()
    _collect(main.library_dynamic, tiles, "TextureButton")
    if not _check(tiles.size() == 1, "the FAVORITES filter shows the favourite"):
        return
    # detail page (73.0: Color Sort comes with the app; Gem Blocks is for sale)
    main.library_game_page("sort")
    for i in range(3):
        await process_frame
    var detail: Array = _texts(main.content)
    if not _check(main.library_detail_id == "sort" and detail.has("BACK TO LIBRARY") and detail.has("YOUR PROGRESS") and detail.has("Color Sort"), "a game page shows the card, the progress and a back button"):
        return
    main._toggle_game_favorite("sort")
    for i in range(3):
        await process_frame
    if not _check(main.library_detail_id == "sort" and bool(main.favorite_games.get("sort", false)), "favoriting on the game page stays on the game page"):
        return
    main.library()
    for i in range(3):
        await process_frame
    if not _check(main.library_detail_id == "", "back to the library clears the game page"):
        return
    var done: Dictionary = main.Difficulty.completed_map()
    if not _check(typeof(done) == TYPE_DICTIONARY, "Difficulty.completed_map returns a dictionary"):
        return
    main.queue_free()
    await process_frame
    print("QA_ALL_PASS library_screen")
    quit(0)
