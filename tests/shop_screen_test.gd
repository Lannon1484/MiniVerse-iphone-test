extends SceneTree
# Phase 41: the redesigned Shop (Treasure Market) - shop rules and the screen.
const Probe = preload("res://tests/reward_probe_main.gd")
const Rules = preload("res://scripts/shop_rules.gd")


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
    if not _check(directory.contains("phase_41_shop_sandbox"), "isolated user-data directory"):
        return

    # ---- rules ----
    var item := {"id": "x", "name": "X", "price": 150}
    if not _check(Rules.item_state(item, false, false, 200, 1) == "buy" and Rules.item_state(item, false, false, 100, 1) == "poor" and Rules.item_state(item, true, false, 0, 1) == "owned" and Rules.item_state(item, true, true, 0, 1) == "equipped", "item states: buy, poor, owned, equipped"):
        return
    var locked := {"id": "y", "name": "Y", "price": 0, "level_required": 10}
    if not _check(Rules.item_state(locked, false, false, 999, 9) == "locked" and Rules.item_state(locked, false, false, 0, 10) == "buy" and Rules.item_state(locked, true, false, 0, 1) == "owned", "a level-locked item stays locked until that level; owning wins"):
        return
    if not _check(Rules.button_text(item, "buy") == "BUY FOR 150 COINS" and Rules.button_text(item, "poor") == "BUY FOR 150 COINS" and Rules.button_text(item, "owned") == "EQUIP" and Rules.button_text(item, "equipped") == "EQUIPPED" and Rules.button_text(locked, "locked") == "UNLOCK AT LEVEL 10", "button texts"):
        return
    if not _check(Rules.price_text(item, "buy") == "150" and Rules.price_text(item, "owned") == "OWNED" and Rules.price_text(locked, "locked") == "LEVEL 10" and Rules.price_text({"id": "z", "price": 0}, "buy") == "FREE", "price texts"):
        return
    var list: Array = [{"id": "a"}, {"id": "b"}, {"id": "c"}]
    var owned := {"a": true, "c": true}
    if not _check(Rules.filter_items(list, "ALL", owned).size() == 3 and Rules.filter_items(list, "OWNED", owned).size() == 2 and Rules.filter_items(list, "AVAILABLE", owned).size() == 1 and Rules.owned_count(list, owned) == 2, "filters and owned count"):
        return

    # ---- screen ----
    var main = Probe.new()
    main.sound_enabled = false
    root.add_child(main)
    await _frames(4)
    var missing := 0
    for category in Rules.CATEGORIES:
        # The others are drawn instead (see phase_64_test.gd, phase_65_test.gd, phase_66_test.gd, phase_67_test.gd, phase_68_test.gd and phase_69_test.gd).
        for entry in main._shop_items(category) if category == "effects" else []:
            if main._shop_preview_texture(category, str(entry["id"])) == null:
                missing += 1
    if not _check(missing == 0, "every shop item has a preview picture"):
        return
    for key in ["themes", "avatars", "effects", "frames"]:
        if not _check(ResourceLoader.exists("res://assets/lobby/shop_cat_%s.png" % key), "category picture exists: " + key):
            return
    main.shop_category = "home"
    main.shop()
    await _frames(3)
    if not _check(main.current_tab == "shop", "the shop opens on the Shop tab"):
        return
    var tiles: Array = []
    _collect(main.content, tiles, "TextureButton")
    var landing: Array = _texts(main.content)
    if not _check(tiles.size() == 6 and landing.has("✦  CHOOSE A CATEGORY  ✦"), "the landing page shows six tiles"):
        return
    if not _check(landing.count("1 / 20 OWNED") == 3 and landing.has("1 / 4 OWNED"), "category tiles show how many items are owned"):
        return
    # themes
    main._open_shop_category("themes")
    await _frames(3)
    var grid_buttons: Array = []
    _collect(main.content, grid_buttons, "Button")
    var themes: Array = _texts(main.content)
    if not _check(themes.has("EQUIPPED") and themes.has("BUY FOR 300 COINS") and themes.has("BUY  TEST $1.99") and themes.has("UNLOCK AT LEVEL 10") and themes.has("THEMES"), "themes: the equipped theme, a coin theme, a real-money theme and a locked theme are shown"):
        return
    if not _check(_button(main.content, "UNLOCK AT LEVEL 10").disabled and _button(main.content, "EQUIPPED").disabled, "locked and equipped buttons are disabled"):
        return
    # buying without enough coins
    main.coins = 10
    main.shop()
    await _frames(3)
    _button(main.content, "BUY FOR 300 COINS").pressed.emit()
    await _frames(3)
    if not _check(not main.owned_themes.has("sunset") and main.coins == 10 and _texts(main).has("You need 290 more coins to unlock Sunset Glow."), "not enough coins: nothing is bought and a message explains why"):
        return
    # buying
    main.coins = 1200
    main.shop()
    await _frames(3)
    _button(main.content, "BUY FOR 300 COINS").pressed.emit()
    await _frames(3)
    if not _check(main.owned_themes.has("sunset") and main.equipped_theme == "sunset" and main.coins == 900 and main.shop_category == "themes", "buying a theme spends the coins, equips it and stays in the category"):
        return
    # filters
    main.shop_filter = "OWNED"
    main.shop()
    await _frames(3)
    var owned_cards: Array = []
    _collect(main.content, owned_cards, "GridContainer")
    var shown := 0
    for grid in owned_cards:
        shown += grid.get_child_count() if grid.name != "ShopTabs" else 0
    if not _check(shown == 2, "OWNED filter shows the two owned themes"):
        return
    main.shop_filter = "AVAILABLE"
    main.shop()
    await _frames(3)
    owned_cards.clear()
    _collect(main.content, owned_cards, "GridContainer")
    shown = 0
    for grid in owned_cards:
        shown += grid.get_child_count() if grid.name != "ShopTabs" else 0
    if not _check(shown == 18, "AVAILABLE filter shows the 18 themes not owned yet"):
        return
    # avatars and effects use the same screen
    main._open_shop_category("avatars")
    await _frames(3)
    if not _check(main.shop_filter == "ALL" and _texts(main.content).has("EQUIPPED") and _texts(main.content).has("BUY FOR 350 COINS"), "switching category resets the filter; avatars are listed"):
        return
    _button(main.content, "BUY FOR 350 COINS").pressed.emit()
    await _frames(3)
    if not _check(main.owned_avatars.has("fox") and main.equipped_avatar == "fox", "buying an avatar works"):
        return
    main._open_shop_category("effects")
    await _frames(3)
    _button(main.content, "BUY FOR 450 COINS").pressed.emit()
    await _frames(3)
    if not _check(main.owned_effects.has("starlight") and main.equipped_effect == "starlight", "buying a victory effect works"):
        return
    # back to the landing page
    _button(main.content, "BACK TO SHOP").pressed.emit()
    await _frames(3)
    if not _check(main.shop_category == "home", "BACK TO SHOP returns to the landing page"):
        return
    main.queue_free()
    await process_frame
    print("QA_ALL_PASS shop_screen")
    quit(0)
