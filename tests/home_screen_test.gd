extends SceneTree
# Phase 39: the redesigned Home screen - hero, play button, shortcuts, daily challenge, player card, recent-games tiles, header logo.
const Probe = preload("res://tests/reward_probe_main.gd")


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

func _texts(main) -> Array:
    var labels: Array = []
    var buttons: Array = []
    _collect(main, labels, "Label")
    _collect(main, buttons, "Button")
    var texts: Array = []
    for l in labels:
        texts.append(str((l as Label).text))
    for b in buttons:
        texts.append(str((b as Button).text))
    return texts

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not _check(directory.contains("phase_39_home_sandbox"), "isolated user-data directory"):
        return
    var main = Probe.new()
    main.sound_enabled = false
    root.add_child(main)
    for i in range(4):
        await process_frame
    if not _check(main.current_tab == "home" and main.content.get_child_count() >= 6, "the home screen is built"):
        return
    var texts: Array = _texts(main)
    if not _check(texts.has("PLAY A RANDOM GAME") and texts.has("PLAY DAILY CHALLENGE"), "home has the random game and daily challenge buttons"):
        return
    if not _check(texts.has("✦  DAILY CHALLENGE  ✦") and texts.has("MY PROFILE"), "home has the daily challenge card and quick access"):
        return
    var pictures: Array = []
    _collect(main, pictures, "TextureRect")
    var has_hero := false
    var has_logo := false
    for p in pictures:
        if (p as TextureRect).texture == main.HOME_HERO:
            has_hero = true
        if (p as TextureRect).texture == main.LOGO_WORDMARK:
            has_logo = true
    if not _check(has_hero and has_logo, "the hero scene and the header logo picture are shown"):
        return
    var shortcuts: Array = []
    _collect(main.content, shortcuts, "TextureButton")
    if not _check(shortcuts.size() == 3, "three illustrated shortcut tiles (games, earn, shop) and no recent tiles yet"):
        return
    for tile in shortcuts:
        if not _check((tile as TextureButton).texture_normal != null and (tile as TextureButton).custom_minimum_size.y >= 98.0, "a shortcut tile has its picture and a sensible height"):
            return
    if not _check(_texts(main.content).has("READY TO PLAY?"), "no recent games: a hint card is shown"):
        return

    # two recent games -> two picture tiles with their names and levels
    main.recent_games.clear()
    main.recent_games.append("fruit")
    main.recent_games.append("gems")
    main.home()
    for i in range(3):
        await process_frame
    var tiles: Array = []
    _collect(main.content, tiles, "TextureButton")
    if not _check(tiles.size() == 5, "two recent games add two tiles (3 shortcuts + 2)"):
        return
    var t2: Array = _texts(main.content)
    if not _check(t2.has("Fruit Catch") and t2.has("Gem Blocks") and t2.has("LEVEL %d" % 1) and not t2.has("READY TO PLAY?"), "recent tiles show the game name and level"):
        return
    var missing := 0
    for g in main.GAMES:
        if not ResourceLoader.exists("res://assets/lobby/tile_%s.png" % str(g.id)) or not ResourceLoader.exists("res://assets/lobby/wide_card_%s.png" % str(g.id)):
            missing += 1
    if not _check(missing == 0, "every game has a card picture and a recent-games tile picture"):
        return
    # the bonus line reflects whether today's reward was already claimed
    var feature: Dictionary = main._daily_feature()
    main.daily_feature_reward_day = str(feature["date"])
    main.home()
    for i in range(3):
        await process_frame
    var claimed: bool = false
    for t in _texts(main.content):
        if str(t).begins_with("BONUS CLAIMED"):
            claimed = true
    if not _check(claimed, "the daily card shows that the bonus was claimed"):
        return
    main.queue_free()
    await process_frame
    print("QA_ALL_PASS home_screen")
    quit(0)
