extends SceneTree
# Phase 42: the redesigned Profile hub - tab rules and the screen (header, tabs, stat grid, customization grid, game mastery list).
const Probe = preload("res://tests/reward_probe_main.gd")
const Rules = preload("res://scripts/profile_rules.gd")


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

func _frames(n: int) -> void:
    for i in range(n):
        await process_frame

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not _check(directory.contains("phase_42_profile_sandbox"), "isolated user-data directory"):
        return

    # ---- rules ----
    if not _check(Rules.tab_for("overview") == "overview" and Rules.tab_for("games") == "games" and Rules.tab_for("frames") == "customize" and Rules.tab_for("name_styles") == "customize" and Rules.tab_for("collection") == "customize" and Rules.tab_for("milestones") == "progress", "sub-pages keep their parent tab highlighted"):
        return
    for section in Rules.CUSTOMIZE_SECTIONS:
        if not _check(Rules.tab_for(section) == "customize" and Rules.back_target(section) == "customize", "customize page '%s' belongs to Customize" % section):
            return
    if not _check(Rules.back_target("overview") == "" and Rules.back_target("milestones") == "progress", "top tabs have no back target; milestones goes back to Progress"):
        return
    if not _check(Rules.games_visible(50, 1) == 10 and Rules.games_visible(50, 5) == 50 and Rules.games_visible(4, 1) == 4, "game list paging: 10 at a time"):
        return
    var targets := [0, 3, 10, 25, 50]
    if not _check(Rules.mastery_progress(0, targets) == [0, 3, false] and Rules.mastery_progress(3, targets) == [3, 10, false] and Rules.mastery_progress(24, targets) == [24, 25, false] and Rules.mastery_progress(50, targets) == [50, 50, true] and Rules.mastery_progress(80, targets) == [80, 50, true], "mastery progress points at the next rank, or max"):
        return

    # ---- screen ----
    var main = Probe.new()
    main.sound_enabled = false
    root.add_child(main)
    await _frames(4)
    if not _check(ResourceLoader.exists("res://assets/lobby/profile_banner.png"), "the Hero Hall banner exists"):
        return
    for section in Rules.CUSTOMIZE_SECTIONS:
        if not _check(ResourceLoader.exists("res://assets/lobby/prof_%s.png" % section), "tile picture exists: " + section):
            return
    main.profile_section = "overview"
    main.player_profile()
    await _frames(3)
    if not _check(main.current_tab == "profile", "the profile opens on the Profile tab"):
        return
    var pictures: Array = []
    _collect(main.content, pictures, "TextureRect")
    var has_header := false
    for p in pictures:
        if (p as TextureRect).texture == main.PROFILE_HEADER:
            has_header = true
    if not _check(has_header, "the Hero Hall banner is shown"):
        return
    var texts: Array = _texts(main.content)
    if not _check(texts.has("Overview") and texts.has("Customize") and texts.has("Progress") and texts.has("Games"), "the four tabs are shown"):
        return
    for label in ["ROUNDS", "WINS", "WIN RATE", "STARS", "ACHIEVEMENTS", "FAVORITE"]:
        if not _check(texts.has(label), "overview stat tile: " + label):
            return
    # customize
    _button(main.content, "Customize").pressed.emit()
    await _frames(3)
    var tiles: Array = []
    _collect(main.content, tiles, "TextureButton")
    if not _check(main.profile_section == "customize" and tiles.size() == 10, "Customize shows ten picture tiles, Avatars included (74.2)"):
        return
    var cap: Array = _texts(main.content)
    if not _check(cap.has("1 / 20 unlocked") and cap.has("Pick a badge") and cap.has("Name & motto"), "tiles show live captions (frames unlocked, hints)"):
        return
    (tiles[6] as TextureButton).pressed.emit()   # Frames, after Avatars (74.2)
    await _frames(3)
    if not _check(main.profile_section == "frames" and _button(main.content, "BACK TO CUSTOMIZATION") != null, "a tile opens its page with a back button"):
        return
    _button(main.content, "BACK TO CUSTOMIZATION").pressed.emit()
    await _frames(3)
    if not _check(main.profile_section == "customize", "the back button returns to Customize"):
        return
    for key in Rules.CUSTOMIZE_SECTIONS:
        main.profile_section = key
        main.player_profile()
        await _frames(2)
        if not _check(main.current_tab == "profile" and _button(main.content, "BACK TO CUSTOMIZATION") != null, "page opens without errors: " + key):
            return
    # progress
    _button(main.content, "Progress").pressed.emit()
    await _frames(3)
    if not _check(_button(main.content, "PROGRESSION OVERVIEW") != null and _button(main.content, "VIEW PLAYER MILESTONES") != null, "Progress shows its buttons"):
        return
    main.profile_section = "milestones"
    main.player_profile()
    await _frames(3)
    if not _check(_button(main.content, "BACK TO PLAYER PROGRESS") != null, "milestones page opens with its back button"):
        return
    # games list
    _button(main.content, "Games").pressed.emit()
    await _frames(3)
    var rows: Array = []
    _collect(main.content, rows, "TextureButton")
    var released: int = main.GAMES.size()
    if not _check(rows.size() == Rules.games_visible(released, 1), "the Games tab lists %d games first" % Rules.games_visible(released, 1)):
        return
    var hidden: int = released - Rules.games_visible(released, 1)
    var more: Button = _button(main.content, "SHOW MORE  (%d MORE)" % hidden)
    if not _check((more != null) == (hidden > 0), "SHOW MORE appears while games are hidden"):
        return
    if hidden > 0:
        more.pressed.emit()
        await _frames(3)
        rows.clear()
        _collect(main.content, rows, "TextureButton")
        if not _check(rows.size() == Rules.games_visible(released, 2), "SHOW MORE lists more games"):
            return
    (rows[0] as TextureButton).pressed.emit()
    await _frames(3)
    if not _check(main.library_detail_id != "", "tapping a game row opens that game's page"):
        return
    main.queue_free()
    await process_frame
    print("QA_ALL_PASS profile_screen")
    quit(0)
