extends SceneTree
# Phase 67: every name style is its own nameplate, premium ones move, and they're in the Shop with previews.
# It also draws every moving nameplate at many moments, because a shape that crosses itself isn't drawn.
# Every check runs, so one failure does not hide the others.
# Run through RUN_TESTS.bat (sandboxed user data).
const Main = preload("res://scripts/main.gd")
const Economy = preload("res://scripts/economy.gd")
const ART := "res://scripts/name_art.gd"
const OLD_STYLES := ["classic", "sky", "rose", "mint", "gold", "royal", "legend"]
const LONG_NAME := "MiniVerse Explorer"
# About the widest name there can be.
const WIDEST_NAME := "WWWWWWWWWWWWWWWWWW"
# Enough for any page to finish opening.
const SETTLE := 14
var failures := 0
var main


# Counts errors that Godot reports while drawing.
class ErrorCounter extends Logger:
    var count := 0

    func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String, _editor: bool, type: int, _trace: Array) -> void:
        if type != ERROR_TYPE_WARNING:
            count += 1


func _initialize() -> void:
    create_timer(180.0).timeout.connect(_watchdog)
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

func _new_main():
    var fresh = Main.new()
    fresh.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(fresh)
    await _frames(4)
    fresh.sound_enabled = false
    return fresh

# Every nameplate on the page.
func _drawn(node: Node) -> Array:
    return node.find_children("*", "Control", true, false).filter(func(c): return not c.is_queued_for_deletion() and c.get_script() != null and c.get_script().resource_path == ART)

func _moving(node: Node) -> int:
    return _drawn(node).filter(func(plate): return plate.is_processing()).size()

func _find(button_name: String) -> Button:
    var found: Node = main.content.find_child(button_name, true, false)
    # 73.2: a pinned back button is in the strip under the header.
    if found == null and is_instance_valid(main.pinned_bar):
        found = main.pinned_bar.find_child(button_name, true, false)
    return found

# The Shop, Profile and other buttons along the bottom.
func _nav(text: String) -> Button:
    for node in main.find_children("*", "Button", true, false):
        if (node as Button).text == text and not node.is_queued_for_deletion() and not main.content.is_ancestor_of(node):
            return node
    return null

func _text() -> String:
    var out := ""
    for node in main.content.find_children("*", "Label", true, false) + main.content.find_children("*", "Button", true, false):
        out += str(node.text) + "|"
    return out

func _place() -> int:
    return main.lobby_scroll.scroll_vertical

func _contrast(a: Color, b: Color) -> float:
    var light: Array = []
    for color in [a, b]:
        var c: Color = color.srgb_to_linear()
        light.append(0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b + 0.05)
    return maxf(light[0], light[1]) / minf(light[0], light[1])

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not directory.contains("phase_67_sandbox"):
        print("QA_FAIL not an isolated user-data directory; refusing to run")
        quit(2)
        return
    root.size = Vector2i(720, 1280)
    main = await _new_main()
    main.purchase_ledger = []
    main.ad_state = {}
    _catalog()
    await _shop_tiles()
    var ready: bool = ResourceLoader.exists(ART)
    _check(ready, "names are drawn on nameplates")
    if ready:
        _art()
        await _fit()
        await _places()
        await _shop()
        await _preview()
        await _profile()
        await _drawing()
    await _earned()
    await _old_save()
    main.queue_free()
    await _frames(4)
    print("PHASE_67_TEST failures=%d" % failures)
    quit(1 if failures > 0 else 0)

func _catalog() -> void:
    var types := {"money": 0, "coins": 0, "earned": 0, "free": 0}
    var ids: Array = []
    var descriptions := {}
    for item in main.NAME_STYLES:
        types[Economy.unlock_type(item)] += 1
        ids.append(str(item["id"]))
        descriptions[str(item["description"])] = true
    _check(ids.size() >= 21, "there are %d name styles (66.0: 7)" % ids.size())
    _check(types["money"] >= 6 and types["coins"] >= 6 and types["earned"] >= 6 and types["free"] == 3, "name styles to buy with money, buy with coins and earn: %s" % [types])
    _check(descriptions.size() == ids.size() and not descriptions.has(""), "every name style has its own description")
    _check(OLD_STYLES.all(func(id): return ids.has(id)), "every earlier name style is still here")
    _check(str(Economy.find_item("name_style", "gold")["product"]) == "supporter" and int(Economy.find_item("name_style", "mint")["price"]) == 250 and int(Economy.find_item("name_style", "royal")["level_required"]) == 5 and int(Economy.find_item("name_style", "legend")["level_required"]) == 10, "the earlier ones cost the same, or have the same goal")
    var wrong: Array = []
    for item in main.NAME_STYLES:
        if Economy.unlock_type(item) != "money" or str(item["id"]) == "gold":
            continue
        var product: Dictionary = main.MonetizationRules.find(str(item["product"]))
        if product.is_empty() or product["unlocks"] != [{"kind": "name_style", "id": item["id"]}]:
            wrong.append(item["id"])
    _check(wrong.is_empty(), "every other premium name style has its own product: %s" % [wrong])

func _shop_tiles() -> void:
    main.level = 1
    main._open_shop_category("home")
    await _frames(SETTLE)
    _check(_text().contains("3 / %d OWNED" % main.NAME_STYLES.size()), "the Shop's Names tile shows how many you own, with the free ones")
    var store: Button = null
    for node in main.content.find_children("*", "Button", true, false):
        if node.text.begins_with("STORE:"):
            store = node
    var bottom: float = main.lobby_scroll.get_global_rect().end.y
    # 74.0: the gold Store button became 4 Store tiles, further down the page.
    _check(store == null and main.content.find_child("StoreTiles", true, false) != null, "the Store has its own tiles on the Shop's front page")
    var tiles: Array = main.content.find_children("*", "TextureButton", true, false)
    var small: Array = tiles.filter(func(tile): return tile.size.x < 200.0 or tile.size.y < 160.0 or tile.texture_normal == null)
    _check(tiles.size() == 10 and small.is_empty(), "there are ten tiles that are easy to tap, 4 of them for the Store (%d)" % tiles.size())
    for pair in [["prof_banners.png", "shop", "banners"], ["prof_name_styles.png", "shop", "name_styles"]]:
        main._open_shop_category("home")
        await _frames(3)
        for tile in main.content.find_children("*", "TextureButton", true, false):
            if tile.texture_normal != null and tile.texture_normal.resource_path.ends_with(pair[0]):
                tile.pressed.emit()
                break
        await _frames(SETTLE)
        var section: String = main.profile_section if pair[1] == "profile" else main.shop_category
        _check(main.current_tab == pair[1] and section == pair[2], "the %s tile opens the right page (%s, %s)" % [pair[2], main.current_tab, section])

func _art() -> void:
    var art = load(ART)
    var wrong: Array = []
    var plain: Array = []
    for item in main.NAME_STYLES:
        var id: String = str(item["id"])
        if not art.LOOKS.has(id):
            wrong.append(id + " is not listed")
            continue
        var look: Dictionary = art.LOOKS[id]
        var living: bool = look["living"]
        var plate: Control = art.make(id, "Player", 64, true)
        if plate.moving != living:
            wrong.append(id + " moves at the wrong time")
        plate.free()
        if Economy.unlock_type(item) == "money" and not living:
            wrong.append(id + " is premium but does not move")
        if Economy.unlock_type(item) in ["coins", "free"] and living:
            wrong.append(id + " moves but is not premium or earned")
        if str(item["description"]).contains("Moves:") != living:
            wrong.append(id + " has the wrong description")
        var inks: Array = look["inks"]
        if inks.size() < 2 or inks.size() > art.MOST_INKS:
            wrong.append(id + " has the wrong number of colors")
        # Every color the letters can be, on both ends of the plate.
        for k in range(inks.size()):
            for step in range(5):
                var ink := Color(str(inks[k])).lerp(Color(str(inks[(k + 1) % inks.size()] if look.get("across", false) else inks[mini(k + 1, inks.size() - 1)])), step / 4.0)
                for side in look["plate"]:
                    if _contrast(ink, Color(str(side))) < 4.5:
                        plain.append("%s %s on %s: %.1f" % [id, ink.to_html(false), side, _contrast(ink, Color(str(side)))])
    _check(wrong.is_empty() and art.LOOKS.size() == main.NAME_STYLES.size(), "every name style is drawn, and only the right ones move: %s" % [wrong])
    _check(plain.is_empty(), "every name is easy to read, whatever color its letters are: %s" % [plain])
    var unknown: Control = art.make("not_a_style", "Player", 64, true)
    _check(unknown.id == "classic" and not unknown.moving, "an unknown name style shows the Classic one")
    unknown.free()

# The real sizes: beside an avatar, on a card, and on a preview.
func _fit() -> void:
    var art = load(ART)
    var outside: Array = []
    var small: Array = []
    for id in art.LOOKS:
        for spot in [[64.0, 440.0], [90.0, 640.0], [130.0, 688.0]]:
            for text in ["A", "Player", LONG_NAME, WIDEST_NAME, ""]:
                var plate: Control = art.make(id, text, spot[0], false, true)
                plate.size = Vector2(spot[1], spot[0])
                root.add_child(plate)
                var look: Dictionary = art.LOOKS[id]
                var real: float = plate.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, plate.text_size).x
                var room: float = spot[1] - (float(look["start"]) + float(look["end"])) * plate.unit
                if real > room + 0.5 or plate.left < 0.0 or plate.left + plate.w * plate.unit > spot[1] + 0.5 or plate.text_at.x + real > plate.left + (plate.w - float(look["end"])) * plate.unit + 1.5:
                    outside.append("%s %s in %d" % [id, text, int(spot[1])])
                if text != WIDEST_NAME and plate.text_size < 22:
                    small.append("%s %s in %d: %d" % [id, text, int(spot[1]), plate.text_size])
                plate.free()
    _check(outside.is_empty(), "names of any length fit on every nameplate: %s" % [outside])
    _check(small.is_empty(), "normal names are never too small to read: %s" % [small])
    await _frames(2)

func _places() -> void:
    main.owned_name_styles["rainbow"] = true
    main.equipped_name_style = "rainbow"
    main.custom_player_name = LONG_NAME
    main.reduce_motion = false
    var wrong: Array = []
    for page in ["home", "profile", "identity", "win", "lose"]:
        match page:
            "home": main.home()
            "profile": main._open_profile_section("overview")
            "identity": main._open_profile_section("identity")
            "win": main._results_page("dice", 500, 5, true, 20, 3, 4, 1, true)
            "lose": main._results_page("dice", 500, 5, false, 20, 0, 4, 1, false)
        await _frames(6)
        var shown: Array = _drawn(main)
        if shown.is_empty():
            wrong.append(page + " has no nameplate")
        for plate in shown:
            var edge: Rect2 = plate.get_global_rect()
            if plate.id != "rainbow" or plate.text != LONG_NAME or plate.text_size < 22:
                wrong.append("%s: %s, %s, %d" % [page, plate.id, plate.text, plate.text_size])
            if edge.position.x < 0.0 or edge.position.x + plate.left + plate.w * plate.unit > 710.0:
                wrong.append("%s: off the screen at %s" % [page, edge])
            if plate.mouse_filter != Control.MOUSE_FILTER_IGNORE or plate.get_children().any(func(layer): return layer.mouse_filter != Control.MOUSE_FILTER_IGNORE):
                wrong.append(page + " takes taps")
        if page == "win":
            await _frames(50)
            var next: Button = main.content.find_child("NextButton", true, false)
            var bottom: float = main.lobby_scroll.get_global_rect().end.y
            _check(main.content.find_child("ResultName", true, false) != null and next.get_global_rect().end.y < bottom, "it's on the results screen, where Next Level can still be seen without scrolling (%d of %d)" % [int(next.get_global_rect().end.y), int(bottom)])
    _check(wrong.is_empty(), "the nameplate is on Home, in Profile and on results, fits there and never takes taps: %s" % [wrong])
    main.home()
    await _frames(4)
    _check(_moving(main) == 1, "a premium nameplate moves on Home (%d)" % _moving(main))
    main.reduce_motion = true
    var still_moving: Array = []
    for page in ["home", "name_styles", "store", "preview", "profile", "results"]:
        match page:
            "home": main.home()
            "preview": main.name_preview_page("inferno")
            "profile": main._open_profile_section("name_styles")
            "results": main._results_page("dice", 500, 5, true, 20, 3, 4, 1, true)
            _: main._open_shop_category(page)
        await _frames(3)
        if _moving(main) > 0 or _drawn(main).is_empty():
            still_moving.append(page)
    _check(still_moving.is_empty(), "nothing moves with Reduce Motion on: %s" % [still_moving])
    main.reduce_motion = false
    main._save_player_identity("Nova", "Hi")
    main.home()
    await _frames(4)
    _check(_drawn(main).all(func(plate): return plate.text == "Nova"), "changing your name changes the nameplate")
    await _frames(2)

func _fresh() -> void:
    main.purchase_ledger = []
    main.owned_name_styles = {}
    main.equipped_name_style = "classic"
    main.custom_player_name = LONG_NAME
    main.coins = 1000
    main.level = 1
    main.level_wins = {}
    main.game_achievement_claimed = {}
    main.game_stat_cache = {}
    main.billing.store.mode = "ok"

func _shop() -> void:
    _fresh()
    main._open_shop_category("name_styles")
    await _frames(SETTLE)
    var problems: Array = []
    for item in main.NAME_STYLES:
        var id: String = str(item["id"])
        var button := _find("PreviewName_" + id)
        if (button != null) == (id == "classic"):
            problems.append(id + " button")
        elif button != null and button.size.y < 62.0:
            problems.append(id + " is hard to tap")
    var shown: Array = _drawn(main.content)
    _check(problems.is_empty() and shown.size() == main.NAME_STYLES.size() and shown.all(func(plate): return plate.text == LONG_NAME and plate.size.y >= 88.0 and plate.text_size >= 30), "the Shop shows your name on every nameplate, with Preview on all but the equipped one: %s" % [problems])
    _check(_text().contains("PREMIUM NAMES") and _text().contains("COIN NAMES") and _text().contains("NAMES TO EARN"), "they're grouped by how to get them")
    _check(_moving(main.content) == 7, "moving ones move there (%d)" % _moving(main.content))
    var wide: Array = []
    for button in main.content.find_children("*", "Button", true, false):
        var font: Font = button.get_theme_font("font")
        var text_wide: float = font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, button.get_theme_font_size("font_size")).x
        if button.get_global_rect().end.x > 705.0 or text_wide > button.size.x - 8.0:
            wide.append(button.text)
    _check(wide.is_empty(), "the five Shop tabs and all other buttons fit: %s" % [wide])
    for node in main.content.find_children("*", "Button", true, false):
        if node.text == "BUY FOR 250 COINS":
            main.lobby_scroll.scroll_vertical = int(node.global_position.y - main.content.global_position.y) - 500
            await _frames(2)
            var place: int = _place()
            node.pressed.emit()
            await _frames(SETTLE)
            _check(place > 0 and main.owned_name_styles.has("mint") and main.equipped_name_style == "mint" and main.coins == 750 and main.current_tab == "shop" and absi(_place() - place) <= 1, "buying one there equips it and keeps your place (%d -> %d)" % [place, _place()])
            break
    main.shop_filter = "OWNED"
    main.shop()
    await _frames(3)
    _check(_drawn(main.content).size() == 4, "the Owned filter shows the free ones and the new one (%d)" % _drawn(main.content).size())
    main.shop_filter = "ALL"
    main._open_shop_category("store")
    await _frames(SETTLE)
    var missing: Array = []
    for item in main.NAME_STYLES:
        if Economy.unlock_type(item) == "money" and _find("PreviewName_" + str(item["id"])) == null:
            missing.append(item["id"])
    _check(missing.is_empty() and _text().contains("PREMIUM NAME STYLES") and _drawn(main.content).size() == 6, "the store has its own section for premium name styles, and Golden is shown in the Supporter Pack, all with Preview: %s" % [missing])

func _preview() -> void:
    _fresh()
    for pair in [["name_styles", "Shop"], ["name_styles", "Back"], ["store", "Shop"], ["store", "Back"]]:
        main._open_shop_category(pair[0])
        await _frames(SETTLE)
        var button := _find("PreviewName_neon")
        main.lobby_scroll.scroll_vertical = int(button.global_position.y - main.content.global_position.y) - 500
        await _frames(2)
        var place: int = _place()
        button.pressed.emit()
        await _frames(SETTLE)
        (_find("PreviewBack") if pair[1] == "Back" else _nav("Shop")).pressed.emit()
        await _frames(SETTLE)
        # 74.1: Back returns to your place; the Shop tab opens the Shop's front page.
        if pair[1] == "Back":
            _check(place > 0 and main.shop_category == pair[0] and absi(_place() - place) <= 1, "after a preview from %s, Back keeps your place (%d -> %d)" % [pair[0], place, _place()])
        else:
            _check(main.shop_category == "home" and _place() == 0, "after a preview from %s, the Shop tab opens the Shop's front page (%s, %d)" % [pair[0], main.shop_category, _place()])
    main.name_preview_page("neon")
    await _frames(SETTLE)
    var big: Control = main.content.find_child("PreviewNameBig", true, false)
    var shown: Array = _drawn(main.content)
    _check(big != null and big.size.y >= 120.0 and shown.size() == 2 and shown.all(func(plate): return plate.id == "neon" and plate.text == LONG_NAME), "Preview shows your name on a big nameplate, and beside your avatar")
    var bottom: float = main.lobby_scroll.get_global_rect().end.y
    _check(_find("PreviewAction").text.contains("$0.99") and _find("PreviewBack").get_global_rect().end.y <= bottom, "its price and Back can be seen without scrolling (%d of %d)" % [int(_find("PreviewBack").get_global_rect().end.y), int(bottom)])
    var small: Array = []
    for label in main.content.find_children("*", "Label", true, false):
        if label.get_theme_font_size("font_size") < 22:
            small.append(label.text)
    _check(small.is_empty(), "the preview page has no small text: %s" % [small])
    main._save()
    var again = await _new_main()
    _check(again.equipped_name_style == "classic" and not again.owned_name_styles.has("neon") and main.purchase_ledger.is_empty(), "a preview never unlocks, equips or saves anything")
    again.queue_free()
    await _frames(2)
    main.name_preview_page("pixel")
    await _frames(3)
    _find("PreviewAction").pressed.emit()
    await _frames(SETTLE)
    _check(main.owned_name_styles.has("pixel") and main.equipped_name_style == "pixel" and main.coins == 400, "a coin name style can be bought from its preview")
    main.name_preview_page("frozen")
    await _frames(3)
    _find("PreviewAction").pressed.emit()
    await _frames(SETTLE)
    _check(not main.owned_name_styles.has("frozen") and main.coins == 400, "it still needs enough coins")
    main.name_preview_page("rose")
    await _frames(3)
    _find("PreviewAction").pressed.emit()
    await _frames(SETTLE)
    _check(main.equipped_name_style == "rose" and main.coins == 400, "a free one can be equipped from its preview")
    main.name_preview_page("celestial")
    await _frames(3)
    _check(_find("PreviewAction").disabled and _text().contains("LEVEL 50"), "an earned one can't be bought, and its goal is shown")
    main.name_preview_page("gold")
    await _frames(3)
    _find("PreviewAction").pressed.emit()
    await _frames(SETTLE)
    var pack: Control = main.find_child("Product_supporter", true, false)
    _check(main.shop_category == "store" and pack != null and main.lobby_scroll.get_global_rect().intersects(pack.get_global_rect()) and not main.owned_name_styles.has("gold"), "Golden's preview goes to the Supporter Pack")
    for mode in ["cancel", "ok"]:
        main.billing.store.mode = mode
        main.name_preview_page("dragon")
        await _frames(3)
        _find("PreviewAction").pressed.emit()
        await _frames(SETTLE)
        _check(main.owned_name_styles.has("dragon") == (mode == "ok") and main.coins == 400 and main.purchase_ledger.size() == (1 if mode == "ok" else 0), "a premium one is unlocked only if the purchase goes through (%s), and costs no coins" % mode)

func _profile() -> void:
    _fresh()
    for way in ["Back", "Profile", "buy", "cancel"]:
        main._open_profile_section("name_styles")
        await _frames(SETTLE)
        var id := "garden" if way == "cancel" else "bubblegum"
        var button := _find("PreviewName_" + id)
        main.lobby_scroll.scroll_vertical = int(button.global_position.y - main.content.global_position.y) - 500
        await _frames(2)
        var place: int = _place()
        button.pressed.emit()
        await _frames(SETTLE)
        var in_profile: bool = main.current_tab == "profile" and _place() == 0
        main.billing.store.mode = "cancel" if way == "cancel" else "ok"
        match way:
            "Back": _find("PreviewBack").pressed.emit()
            "Profile": _nav("Profile").pressed.emit()
            _: _find("PreviewAction").pressed.emit()
        await _frames(SETTLE)
        _check(in_profile and place > 0 and main.current_tab == "profile" and main.profile_section == "name_styles" and absi(_place() - place) <= 1, "after a preview from Profile, %s keeps your place (%d -> %d)" % [way, place, _place()])
    _check(main.equipped_name_style == "bubblegum" and main.coins == 650 and not main.owned_name_styles.has("garden"), "one can be bought from that preview, and a cancelled purchase unlocks nothing")
    main.billing.store.mode = "ok"
    # The Preview button used to be made for the equipped one too, and then never removed from memory.
    var before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
    for i in range(5):
        main._open_profile_section("name_styles")
        await _frames(4)
    var after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
    _check(after <= before, "opening the page again and again doesn't leave anything behind (%d -> %d)" % [before, after])

# Draws every nameplate. Moving ones are drawn at many moments.
func _drawing() -> void:
    main.home()
    await _frames(2)
    var counter := ErrorCounter.new()
    OS.add_logger(counter)
    var crossed := Control.new()
    crossed.size = Vector2(20, 20)
    crossed.draw.connect(func(): crossed.draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(10, 10), Vector2(10, 0), Vector2(0, 10)]), Color.RED))
    root.add_child(crossed)
    await _frames(3)
    _check(counter.count > 0, "a shape that crosses itself is noticed (the error above is on purpose)")
    crossed.free()
    var art = load(ART)
    var broken: Array = []
    var drawn := 0
    for id in art.LOOKS:
        # Each length moves the decorations.
        for text in ["", "A", "Player", LONG_NAME, WIDEST_NAME]:
            var plate: Control = art.make(id, text, 64, true)
            plate.size = Vector2(480, 64)
            root.add_child(plate)
            plate.set_process(false)
            counter.count = 0
            for n in range(100 if plate.moving else 2):
                # The last moments are like those after a phone has been on for days.
                plate.chosen_time = n * 0.197 if n < 80 else 400000.0 + n * 0.197
                plate._refresh()
                await process_frame
                drawn += 1
            if counter.count > 0:
                broken.append("%s %s" % [id, text])
            plate.free()
    _check(drawn >= 3500 and broken.is_empty(), "nameplates are drawn without errors at %d moments: %s" % [drawn, broken])
    OS.remove_logger(counter)

func _earned() -> void:
    _fresh()
    main.xp = 0
    main.last_rewarded_level = 1
    main._grant_milestone_cosmetics()
    _check(main.owned_name_styles.is_empty(), "a new player has only the free name styles")
    var late: Array = []
    for pair in [["royal", 5], ["legend", 10], ["celestial", 50]]:
        main.level = pair[1] - 1
        main._grant_milestone_cosmetics()
        if main.owned_name_styles.has(pair[0]):
            late.append("%s came early" % pair[0])
        main.level = pair[1]
        main.cosmetic_earned_notice = ""
        main._grant_milestone_cosmetics()
        if not main.owned_name_styles.has(pair[0]) or not main.cosmetic_earned_notice.contains("Shop > Names"):
            late.append(pair[0])
    _check(late.is_empty(), "levels 5, 10 and 50 each earn one and say where to find it: %s" % [late])
    for id in ["lights", "dice"]:
        for n in range(1, 51):
            main._set_level_stat(main.level_wins, id, str(n), 1)
    var claims := 0
    for game in main.GAMES:
        for tier in main.GAME_ACHIEVEMENT_TIERS:
            if claims < 25:
                main.game_achievement_claimed[str(game.id) + ":" + str(tier["id"])] = true
                claims += 1
    main.game_stat_cache = {}
    main._grant_milestone_cosmetics()
    _check(main.owned_name_styles.has("explorer") and main.owned_name_styles.has("medal") and main.owned_name_styles.has("victory"), "clearing 100 levels and claiming 25 achievements earns the other three")
    _check(not main.owned_name_styles.has("dragon") and not main.owned_name_styles.has("gold") and not main.owned_name_styles.has("mint"), "playing never unlocks premium or coin name styles")
    _fresh()
    main.home()
    await _frames(2)

func _old_save() -> void:
    var lost: Array = []
    for id in OLD_STYLES:
        _fresh()
        main.level = 1
        for owned in OLD_STYLES:
            main.owned_name_styles[owned] = true
        main.equipped_name_style = id
        main.coins = 321
        main._save()
        var again = await _new_main()
        if again.equipped_name_style != id or again.owned_name_styles.size() != OLD_STYLES.size() or again.coins != 321 or again.custom_player_name != LONG_NAME:
            lost.append(id)
        again.queue_free()
        await _frames(2)
    _check(lost.is_empty(), "players keep the name styles they have, the one they use and their name: %s" % [lost])
