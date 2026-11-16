extends SceneTree
# Phase 43: the redesigned Settings - rules, tabs, toggles, volume, saving, pickers, resets and the About page.
const Probe = preload("res://tests/reward_probe_main.gd")
const Rules = preload("res://scripts/settings_rules.gd")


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
    if not _check(directory.contains("phase_43_settings_sandbox"), "isolated user-data directory"):
        return

    # ---- rules ----
    if not _check(Rules.tab_for("general") == "general" and Rules.tab_for("look") == "look" and Rules.tab_for("data") == "data" and Rules.tab_for("home") == "general" and Rules.tab_for("audio") == "general" and Rules.tab_for("tutorials") == "general" and Rules.tab_for("appearance") == "look" and Rules.tab_for("backgrounds") == "look" and Rules.tab_for("reset_one") == "data" and Rules.tab_for("confirm_reset_one") == "data" and Rules.tab_for("about") == "about", "every page belongs to a tab (including the tabs themselves)"):
        return
    if not _check(Rules.back_target("general") == "" and Rules.back_target("home") == "" and Rules.back_target("backgrounds") == "look" and Rules.back_target("tutorials") == "general" and Rules.back_target("reset_one") == "data" and Rules.back_target("confirm_reset_one") == "data", "sub-pages go back to their tab; tabs have no back button"):
        return
    if not _check(Rules.step_volume(100, 10) == 100 and Rules.step_volume(0, -10) == 0 and Rules.step_volume(100, -10) == 90 and Rules.step_volume(55, 10) == 70 and Rules.step_volume(40, -10) == 30, "volume steps by 10 and stays between 0 and 100"):
        return
    if not _check(Rules.volume_db(0) == -80.0 and absf(Rules.volume_db(100)) < 0.001 and Rules.volume_db(50) < -5.9 and Rules.volume_db(50) > -6.1, "volume converts to decibels (0 = silent, 100 = full)"):
        return

    # ---- screen ----
    var main = Probe.new()
    main.sound_enabled = false
    root.add_child(main)
    await _frames(4)
    if not _check(ResourceLoader.exists("res://assets/lobby/settings_banner.png"), "the settings banner exists"):
        return
    main.settings_section = "home"
    main.settings()
    await _frames(3)
    var texts: Array = _texts(main.content)
    for label in ["General", "Look", "Data", "About", "SOUND EFFECTS", "VOLUME", "HAPTICS", "REDUCE MOTION", "HOW TO PLAY"]:
        if not _check(texts.has(label), "General tab shows: " + label):
            return
    # sound / haptics / reduce motion toggles
    main.sound_enabled = true
    main._settings_toggle("sound")
    await _frames(2)
    if not _check(main.sound_enabled == false, "the sound toggle switches sound off"):
        return
    main._settings_toggle("haptics")
    main._settings_toggle("reduce_motion")
    await _frames(2)
    if not _check(main.haptics_enabled == false and main.reduce_motion == true, "haptics and reduce-motion toggles work"):
        return
    # volume
    _button(main.content, "-").pressed.emit()
    await _frames(3)
    if not _check(main.master_volume == 90 and _texts(main.content).has("90%"), "the minus button lowers the volume to 90%"):
        return
    if not _check(absf(AudioServer.get_bus_volume_db(0) - Rules.volume_db(90)) < 0.01, "the Master audio bus follows the volume"):
        return
    # saved and loaded again
    var main2 = Probe.new()
    main2.sound_enabled = false
    root.add_child(main2)
    await _frames(3)
    if not _check(main2.master_volume == 90 and main2.haptics_enabled == false and main2.reduce_motion == true and main2.sound_enabled == false, "volume, haptics, reduce motion and sound are saved and come back"):
        return
    main2.queue_free()
    await process_frame
    # Look tab
    _button(main.content, "Look").pressed.emit()
    await _frames(3)
    var look: Array = _texts(main.content)
    for label in ["MENU BACKGROUND", "BACKGROUND GLOW", "COMPACT MENUS", "ANIMATED BANNER", "HEADER TAGLINE"]:
        if not _check(look.has(label), "Look tab shows: " + label):
            return
    var glow_before: bool = main.show_background_glow
    main._settings_toggle("glow")
    await _frames(2)
    if not _check(main.show_background_glow == (not glow_before) and main.settings_section == "look", "the glow toggle flips and stays on its tab"):
        return
    main._settings_page("look")
    await _frames(2)
    _button(main.content, "CHANGE").pressed.emit()
    await _frames(3)
    if not _check(main.settings_section == "backgrounds" and _button(main.content, "BACK TO SETTINGS") != null, "CHANGE opens the backgrounds page with a back button"):
        return
    _button(main.content, "BACK TO SETTINGS").pressed.emit()
    await _frames(3)
    if not _check(main.settings_section == "look", "back from backgrounds returns to the Look tab"):
        return
    # tutorials picker
    main._settings_page("home")
    await _frames(2)
    _button(main.content, "OPEN").pressed.emit()
    await _frames(3)
    var released: int = main.GAMES.size()
    var tiles: Array = []
    _collect(main.content, tiles, "TextureButton")
    if not _check(main.settings_section == "tutorials" and tiles.size() == main.LibraryRules.visible_count(released, 1), "the tutorials page lists the games (first page)"):
        return
    var hidden: int = released - main.LibraryRules.visible_count(released, 1)
    if hidden > 0:
        var more: Button = _button(main.content, "SHOW MORE  (%d MORE)" % hidden)
        if not _check(more != null, "the tutorials page has SHOW MORE while games are hidden"):
            return
        more.pressed.emit()
        await _frames(3)
        tiles.clear()
        _collect(main.content, tiles, "TextureButton")
        if not _check(tiles.size() == main.LibraryRules.visible_count(released, 2), "SHOW MORE lists more games"):
            return
    # Data tab: reset one game
    main.Difficulty.complete("fruit")
    main.Difficulty.complete("fruit")
    if not _check(main.Difficulty.level("fruit") == 3, "setup: Fruit Catch is on level 3"):
        return
    main._settings_page("data")
    await _frames(3)
    var data: Array = _texts(main.content)
    if not _check(data.has("RESET ONE GAME") and data.has("RESET ALL LEVELS") and data.has("ERASE EVERYTHING"), "Data tab shows the three reset options"):
        return
    _button(main.content, "CHOOSE").pressed.emit()
    await _frames(3)
    if not _check(main.settings_section == "reset_one", "CHOOSE opens the one-game reset picker"):
        return
    main.settings_target_game = "fruit"
    main._settings_page("confirm_reset_one")
    await _frames(3)
    if not _check(_button(main.content, "YES, RESET FRUIT CATCH") != null and _button(main.content, "CANCEL") != null, "the reset needs a confirmation"):
        return
    _button(main.content, "CANCEL").pressed.emit()
    await _frames(3)
    if not _check(main.Difficulty.level("fruit") == 3 and main.settings_section == "reset_one", "CANCEL changes nothing"):
        return
    main.settings_target_game = "fruit"
    main._settings_page("confirm_reset_one")
    await _frames(2)
    _button(main.content, "YES, RESET FRUIT CATCH").pressed.emit()
    await _frames(3)
    if not _check(main.Difficulty.level("fruit") == 1 and main.settings_section == "data" and _texts(main.content).has("Fruit Catch was reset to Level 1."), "confirming resets that game and shows a message"):
        return
    # erase everything
    main.coins = 500
    main.favorite_games["fast"] = true
    main.owned_backgrounds["x"] = true
    main.custom_player_name = "Zed"
    main.reset_progress()
    await _frames(3)
    if not _check(main.coins == 0 and main.favorite_games.is_empty() and main.owned_backgrounds.is_empty() and main.custom_player_name == "Player", "erase everything clears coins, favorites, cosmetics and the name"):
        return
    if not _check(main.master_volume == 90 and main.reduce_motion == true, "erase everything keeps your settings"):
        return
    if not _check(_texts(main.content).has("Everything was erased. Welcome back to the start!"), "erase everything shows a message"):
        return
    # About
    _button(main.content, "About").pressed.emit()
    await _frames(3)
    var about: Array = _texts(main.content)
    for label in ["PRIVACY POLICY", "TERMS OF SERVICE", "CREDITS"]:
        if not _check(about.has(label), "About tab shows: " + label):
            return
    if main.PRIVACY_URL == "":
        _button(main.content, "OPEN").pressed.emit()
        await _frames(3)
        if not _check(_texts(main.content).has("The Privacy Policy link will be added before release."), "an empty legal link says it is coming"):
            return
    main.master_volume = 100
    main._apply_audio()
    main.queue_free()
    await process_frame
    print("QA_ALL_PASS settings_screen")
    quit(0)
