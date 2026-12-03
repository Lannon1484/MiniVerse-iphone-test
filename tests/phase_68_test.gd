extends SceneTree
# Phase 68: every banner is its own scene, premium ones move, and they're in the Shop with previews.
# It also draws every moving banner at many moments, because a shape that crosses itself isn't drawn.
# Every check runs, so one failure does not hide the others.
# Run through RUN_TESTS.bat (sandboxed user data).
const Main = preload("res://scripts/main.gd")
const Economy = preload("res://scripts/economy.gd")
const ART := "res://scripts/banner_art.gd"
const OLD_BANNERS := ["starlight", "aurora", "royal", "ember", "prism", "champion", "supporter", "explorer", "legend", "bronze_master", "diamond_master", "achievement_hunter", "achievement_legend"]
const EARLIER_EARNED := ["explorer", "legend", "bronze_master", "diamond_master", "champion", "achievement_hunter", "achievement_legend"]
const LONG_NAME := "MiniVerse Explorer"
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

# Every banner on the page, without the extra layers of moving ones.
func _drawn(node: Node) -> Array:
    return node.find_children("*", "Control", true, false).filter(func(c): return not c.is_queued_for_deletion() and c.get_script() != null and c.get_script().resource_path == ART and c.part in ["all", "back"])

func _moving(node: Node) -> int:
    return _drawn(node).filter(func(banner): return banner.live != null and banner.live.is_processing()).size()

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
    if not directory.contains("phase_68_sandbox"):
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
    _check(ready, "banners are drawn as scenes")
    if ready:
        _art()
        await _places()
        await _shop()
        await _preview()
        await _profile()
        await _drawing()
    await _earned()
    await _old_save()
    main.queue_free()
    await _frames(4)
    print("PHASE_68_TEST failures=%d" % failures)
    quit(1 if failures > 0 else 0)

func _catalog() -> void:
    var types := {"money": 0, "coins": 0, "earned": 0, "free": 0}
    var ids: Array = []
    var descriptions := {}
    var coin_total := 0
    for item in main.PROFILE_BANNERS:
        types[Economy.unlock_type(item)] += 1
        ids.append(str(item["id"]))
        descriptions[str(item["description"])] = true
        if Economy.unlock_type(item) == "coins":
            coin_total += int(item["price"])
    _check(ids.size() == 24, "there are %d banners (67.0: 13)" % ids.size())
    _check(types == {"money": 6, "coins": 6, "earned": 8, "free": 4} and coin_total == 3450, "banners to buy with money, buy with coins and earn: %s, %d coins" % [types, coin_total])
    _check(descriptions.size() == ids.size() and not descriptions.has(""), "every banner has its own description")
    _check(OLD_BANNERS.all(func(id): return ids.has(id)), "every earlier banner is still here")
    var goals := {"prism": ["price", 250], "champion": ["levels_cleared_required", 120], "bronze_master": ["levels_cleared_required", 15], "diamond_master": ["levels_cleared_required", 80], "explorer": ["level_required", 5], "legend": ["level_required", 10], "achievement_hunter": ["achievement_claims_required", 10], "achievement_legend": ["achievement_claims_required", 75]}
    var changed: Array = goals.keys().filter(func(id): return int(Economy.find_item("banner", id).get(goals[id][0], 0)) != goals[id][1])
    _check(changed.is_empty() and str(Economy.find_item("banner", "supporter")["product"]) == "supporter", "the earlier ones cost the same, or have the same goal: %s" % [changed])
    var wrong: Array = []
    for item in main.PROFILE_BANNERS:
        if int(item.get("levels_cleared_required", 0)) > 0 and not main.Economy.LEVEL_MILESTONES.has(int(item["levels_cleared_required"])):
            wrong.append(item["id"])
        if Economy.unlock_type(item) != "money" or str(item["id"]) == "supporter":
            continue
        var product: Dictionary = main.MonetizationRules.find(str(item["product"]))
        if product.is_empty() or product["unlocks"] != [{"kind": "banner", "id": item["id"]}]:
            wrong.append(item["id"])
    _check(wrong.is_empty(), "every other premium banner has its own product, and goals use the level milestones: %s" % [wrong])

func _shop_tiles() -> void:
    main.level = 1
    main._open_shop_category("home")
    await _frames(SETTLE)
    _check(_text().contains("4 / %d OWNED" % main.PROFILE_BANNERS.size()) and not _text().contains("In Profile|"), "the Shop's Banners tile shows how many you own, with the free ones")
    var store: Button = null
    for node in main.content.find_children("*", "Button", true, false):
        if node.text.begins_with("STORE:"):
            store = node
    var bottom: float = main.lobby_scroll.get_global_rect().end.y
    # 74.0: the gold Store button became 4 Store tiles, further down the page.
    _check(store == null and main.content.find_child("StoreTiles", true, false) != null, "the Store has its own tiles on the Shop's front page")
    for tile in main.content.find_children("*", "TextureButton", true, false):
        if tile.texture_normal != null and tile.texture_normal.resource_path.ends_with("prof_banners.png"):
            tile.pressed.emit()
            break
    await _frames(SETTLE)
    _check(main.current_tab == "shop" and main.shop_category == "banners", "the Banners tile opens the Shop's Banners page (%s, %s)" % [main.current_tab, main.shop_category])

func _art() -> void:
    var art = load(ART)
    var wrong: Array = []
    var plain: Array = []
    for item in main.PROFILE_BANNERS:
        var id: String = str(item["id"])
        if not art.LOOKS.has(id):
            wrong.append(id + " is not listed")
            continue
        var living: bool = art.LOOKS[id]["living"]
        var banner: Control = art.make(id, 180, true)
        var still: Control = art.make(id, 180, false)
        if banner.moving != living or still.moving or banner.get_child_count() != (2 if living else 0) or still.get_child_count() > 0:
            wrong.append(id + " moves at the wrong time")
        banner.free()
        still.free()
        if living != (Economy.unlock_type(item) == "money" or id == "sky_kingdom"):
            wrong.append(id + " should not be like that")
        if str(item["description"]).contains("Moves:") != living:
            wrong.append(id + " has the wrong description")
        # The card under the banner on Home, and the strip on it.
        main.equipped_banner = id
        for ink in ["#ffe29e", "#e4eaff", "#f2f5ff"]:
            if _contrast(Color(ink), main._banner_card_color()) < 4.5:
                plain.append("%s %s: %.1f" % [id, ink, _contrast(Color(ink), main._banner_card_color())])
        for badge in main.PROFILE_BADGES:
            if _contrast(Color(str(badge["color"])), main._banner_card_color()) < 4.5:
                plain.append("%s badge %s: %.1f" % [id, badge["id"], _contrast(Color(str(badge["color"])), main._banner_card_color())])
        var button: Button = main._button("Decor", func(): pass, Color(str(item["color"])), 62)
        var box := button.get_theme_stylebox("normal") as StyleBoxFlat
        if _contrast(button.get_theme_color("font_color"), box.bg_color) < 4.5:
            plain.append("%s button: %.1f" % [id, _contrast(button.get_theme_color("font_color"), box.bg_color)])
        button.free()
    main.equipped_banner = "starlight"
    _check(wrong.is_empty() and art.LOOKS.size() == main.PROFILE_BANNERS.size(), "every banner is drawn, and only the right ones move: %s" % [wrong])
    _check(plain.is_empty(), "the words and buttons on its Home card are easy to read: %s" % [plain])
    var unknown: Control = art.make("not_a_banner", 180, true)
    _check(unknown.id == "starlight" and not unknown.moving, "an unknown banner shows Starlight")
    unknown.free()

func _places() -> void:
    main.owned_banners["whale"] = true
    main.equipped_banner = "whale"
    main.custom_player_name = LONG_NAME
    main.reduce_motion = false
    main.banner_animation_enabled = true
    var wrong: Array = []
    for page in [["home", "HomeBanner"], ["profile", "ProfileBanner"], ["win", "ResultBanner"], ["lose", "ResultBanner"]]:
        match page[0]:
            "home": main.home()
            "profile": main._open_profile_section("overview")
            "win": main._results_page("dice", 500, 5, true, 20, 3, 4, 1, true)
            "lose": main._results_page("dice", 500, 5, false, 20, 0, 4, 1, false)
        await _frames(8)
        var box: Control = main.content.find_child(page[1], true, false)
        var shown: Array = _drawn(main)
        if box == null or shown.size() != 1 or shown[0].id != "whale" or _moving(main) != 1:
            wrong.append("%s has the wrong banner" % page[0])
            continue
        var edge: Rect2 = shown[0].get_global_rect()
        if edge.size.x < 560.0 or edge.size.y < 200.0 or edge.position.x < 0.0 or edge.end.x > 715.0:
            wrong.append("%s: %s" % [page[0], edge])
        # The avatar, nameplate and decoration stay on it. Nothing on it stops you from scrolling.
        for node in box.find_children("*", "Control", true, false):
            if not edge.grow(1.0).encloses(node.get_global_rect()):
                wrong.append("%s: %s is outside" % [page[0], node.name])
            if node.mouse_filter == Control.MOUSE_FILTER_STOP:
                wrong.append("%s: %s takes taps" % [page[0], node.name])
        if page[0] in ["win", "lose"]:
            await _frames(50)
            var next: Button = main.content.find_child("NextButton" if page[0] == "win" else "RetryButton", true, false)
            if next == null:
                next = main.content.find_children("*", "Button", true, false)[0]
            var bottom: float = main.lobby_scroll.get_global_rect().end.y
            _check(next.get_global_rect().end.y < bottom, "on the results screen (%s), %s can still be seen without scrolling (%d of %d)" % [page[0], next.text, int(next.get_global_rect().end.y), int(bottom)])
    _check(wrong.is_empty(), "the banner is on Home, in Profile and on results, and everything fits on it: %s" % [wrong])
    main.equipped_banner_decoration = "hearts"
    main.home()
    await _frames(3)
    _check(main.content.find_child("HomeBanner", true, false).get_child(1).id == "hearts", "banner decorations are still shown")
    main.equipped_banner_decoration = "sparkles"
    main.banner_animation_enabled = false
    main.home()
    await _frames(3)
    var worn: int = _moving(main)
    main.banner_preview_page("rocket")
    await _frames(3)
    _check(worn == 0 and _moving(main) == 2, "Animated Banner in Settings stops your banner, but not previews (%d, %d)" % [worn, _moving(main)])
    main.banner_animation_enabled = true
    main.reduce_motion = true
    var still_moving: Array = []
    for page in ["home", "banners", "store", "preview", "profile", "results"]:
        match page:
            "home": main.home()
            "preview": main.banner_preview_page("dragon")
            "profile": main._open_profile_section("banners")
            "results": main._results_page("dice", 500, 5, true, 20, 3, 4, 1, true)
            _: main._open_shop_category(page)
        await _frames(3)
        if _moving(main) > 0 or _drawn(main).is_empty():
            still_moving.append(page)
    _check(still_moving.is_empty(), "nothing moves with Reduce Motion on: %s" % [still_moving])
    main.reduce_motion = false

func _fresh() -> void:
    main.purchase_ledger = []
    main.owned_banners = {}
    main.equipped_banner = "starlight"
    main.equipped_banner_decoration = "sparkles"
    main.custom_player_name = LONG_NAME
    main.coins = 1000
    main.level = 1
    main.level_wins = {}
    main.game_achievement_claimed = {}
    main.game_stat_cache = {}
    main.billing.store.mode = "ok"

func _shop() -> void:
    _fresh()
    main._open_shop_category("banners")
    await _frames(SETTLE)
    var problems: Array = []
    for item in main.PROFILE_BANNERS:
        var id: String = str(item["id"])
        var button := _find("PreviewBanner_" + id)
        if (button != null) == (id == "starlight"):
            problems.append(id + " button")
        elif button != null and button.size.y < 62.0:
            problems.append(id + " is hard to tap")
    var shown: Array = _drawn(main.content)
    _check(problems.is_empty() and shown.size() == main.PROFILE_BANNERS.size() and shown.all(func(banner): return banner.size.y >= 170.0 and banner.size.x >= 600.0), "the Shop shows every banner, with Preview on all but the equipped one: %s" % [problems])
    _check(_text().contains("PREMIUM BANNERS") and _text().contains("COIN BANNERS") and _text().contains("BANNERS TO EARN"), "they're grouped by how to get them")
    _check(_moving(main.content) == 7, "moving ones move there (%d)" % _moving(main.content))
    var wide: Array = []
    for button in main.content.find_children("*", "Button", true, false):
        var font: Font = button.get_theme_font("font")
        var text_wide: float = font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, button.get_theme_font_size("font_size")).x
        if button.get_global_rect().end.x > 705.0 or text_wide > button.size.x - 8.0:
            wide.append(button.text)
    _check(wide.is_empty(), "the six Shop tabs and all other buttons fit: %s" % [wide])
    for node in main.content.find_children("*", "Button", true, false):
        if node.text == "BUY FOR 250 COINS":
            main.lobby_scroll.scroll_vertical = int(node.global_position.y - main.content.global_position.y) - 500
            await _frames(2)
            var place: int = _place()
            node.pressed.emit()
            await _frames(SETTLE)
            _check(place > 0 and main.owned_banners.has("prism") and main.equipped_banner == "prism" and main.coins == 750 and main.current_tab == "shop" and absi(_place() - place) <= 1, "buying one there equips it and keeps your place (%d -> %d)" % [place, _place()])
            break
    main.shop_filter = "OWNED"
    main.shop()
    await _frames(3)
    _check(_drawn(main.content).size() == 5, "the Owned filter shows the free ones and the new one (%d)" % _drawn(main.content).size())
    main.shop_filter = "ALL"
    main._open_shop_category("store")
    await _frames(SETTLE)
    # There are 6 premium banners, and 6 more under the premium decorations.
    var missing: Array = []
    for item in main.PROFILE_BANNERS:
        if Economy.unlock_type(item) == "money" and _find("PreviewBanner_" + str(item["id"])) == null:
            missing.append(item["id"])
    _check(missing.is_empty() and _text().contains("PREMIUM BANNERS") and _drawn(main.content).size() == 12, "the store has its own section for premium banners, and the Supporter banner is shown in the Supporter Pack, all with Preview: %s" % [missing])

func _preview() -> void:
    _fresh()
    for pair in [["banners", "Shop"], ["banners", "Back"], ["store", "Shop"], ["store", "Back"]]:
        main._open_shop_category(pair[0])
        await _frames(SETTLE)
        var button := _find("PreviewBanner_racer")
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
    main.banner_preview_page("racer")
    await _frames(SETTLE)
    var big: Control = main.content.find_child("PreviewBannerBig", true, false)
    var shown: Array = _drawn(main.content)
    _check(big != null and big.size.y >= 200.0 and shown.size() == 2 and shown.all(func(banner): return banner.id == "racer") and big.find_children("*", "Control", true, false).any(func(c): return c.get_script() != null and c.get_script().resource_path.ends_with("name_art.gd") and c.text == LONG_NAME), "Preview shows the banner with your nameplate on it, and the whole picture")
    var bottom: float = main.lobby_scroll.get_global_rect().end.y
    _check(_find("PreviewAction").text.contains("$1.99") and _find("PreviewBack").get_global_rect().end.y <= bottom, "its price and Back can be seen without scrolling (%d of %d)" % [int(_find("PreviewBack").get_global_rect().end.y), int(bottom)])
    var small: Array = []
    for label in main.content.find_children("*", "Label", true, false):
        if label.get_theme_font_size("font_size") < 22:
            small.append(label.text)
    _check(small.is_empty(), "the preview page has no small text: %s" % [small])
    main._save()
    var again = await _new_main()
    _check(again.equipped_banner == "starlight" and not again.owned_banners.has("racer") and main.purchase_ledger.is_empty(), "a preview never unlocks, equips or saves anything")
    again.queue_free()
    await _frames(2)
    main.banner_preview_page("cove")
    await _frames(3)
    _find("PreviewAction").pressed.emit()
    await _frames(SETTLE)
    _check(main.owned_banners.has("cove") and main.equipped_banner == "cove" and main.coins == 400, "a coin banner can be bought from its preview")
    main.banner_preview_page("manor")
    await _frames(3)
    _find("PreviewAction").pressed.emit()
    await _frames(SETTLE)
    _check(not main.owned_banners.has("manor") and main.coins == 400, "it still needs enough coins")
    main.banner_preview_page("ember")
    await _frames(3)
    _find("PreviewAction").pressed.emit()
    await _frames(SETTLE)
    _check(main.equipped_banner == "ember" and main.coins == 400, "a free one can be equipped from its preview")
    main.banner_preview_page("sky_kingdom")
    await _frames(3)
    _check(_find("PreviewAction").disabled and _text().contains("0 / 150 LEVELS CLEARED"), "an earned one can't be bought, and its goal is shown")
    main.banner_preview_page("supporter")
    await _frames(3)
    _find("PreviewAction").pressed.emit()
    await _frames(SETTLE)
    var pack: Control = main.find_child("Product_supporter", true, false)
    _check(main.shop_category == "store" and pack != null and main.lobby_scroll.get_global_rect().intersects(pack.get_global_rect()) and not main.owned_banners.has("supporter"), "the Supporter banner's preview goes to the Supporter Pack")
    for mode in ["cancel", "ok"]:
        main.billing.store.mode = mode
        main.banner_preview_page("dragon")
        await _frames(3)
        _find("PreviewAction").pressed.emit()
        await _frames(SETTLE)
        _check(main.owned_banners.has("dragon") == (mode == "ok") and main.coins == 400 and main.purchase_ledger.size() == (1 if mode == "ok" else 0), "a premium one is unlocked only if the purchase goes through (%s), and costs no coins" % mode)

func _profile() -> void:
    _fresh()
    for way in ["Back", "Profile", "buy", "cancel"]:
        main._open_profile_section("banners")
        await _frames(SETTLE)
        var id := "carnival" if way == "cancel" else "balloons"
        var button := _find("PreviewBanner_" + id)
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
        _check(in_profile and place > 0 and main.current_tab == "profile" and main.profile_section == "banners" and absi(_place() - place) <= 1, "after a preview from Profile, %s keeps your place (%d -> %d)" % [way, place, _place()])
    _check(main.equipped_banner == "balloons" and main.coins == 650 and not main.owned_banners.has("carnival"), "one can be bought from that preview, and a cancelled purchase unlocks nothing")
    main.billing.store.mode = "ok"
    var before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
    for i in range(5):
        main._open_profile_section("banners")
        await _frames(4)
    var after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
    _check(after <= before, "opening the page again and again doesn't leave anything behind (%d -> %d)" % [before, after])

# Draws every banner. Moving ones are drawn at many moments.
# Draws every banner. Moving ones are drawn at many moments.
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
        # From shorter than usual to very long.
        for long in [2.2, 2.9, 3.5, 5.0]:
            var banner: Control = art.make(id, 100, true)
            banner.size = Vector2(100.0 * long, 100)
            root.add_child(banner)
            if banner.live != null:
                banner.live.set_process(false)
            counter.count = 0
            for n in range(100 if banner.moving else 2):
                # The last moments are like those after a phone has been on for days.
                banner.chosen_time = n * 0.197 if n < 80 else 400000.0 + n * 0.197
                banner._refresh()
                await process_frame
                drawn += 1
            if counter.count > 0:
                broken.append("%s %.1f" % [id, long])
            banner.free()
    _check(drawn >= 2800 and broken.is_empty(), "banners are drawn without errors at %d moments: %s" % [drawn, broken])
    OS.remove_logger(counter)

func _clear_levels(count: int) -> void:
    main.level_wins = {}
    for n in range(count):
        main._set_level_stat(main.level_wins, ["lights", "dice", "memory"][n / 50], str(n % 50 + 1), 1)
    main.game_stat_cache = {}

func _claim(count: int) -> void:
    main.game_achievement_claimed = {}
    for game in main.GAMES:
        for tier in main.GAME_ACHIEVEMENT_TIERS:
            if main.game_achievement_claimed.size() < count:
                main.game_achievement_claimed[str(game.id) + ":" + str(tier["id"])] = true
    main.game_stat_cache = {}

func _earned() -> void:
    _fresh()
    main.xp = 0
    main.last_rewarded_level = 1
    main._grant_milestone_cosmetics()
    _check(main.owned_banners.is_empty(), "a new player has only the free banners")
    var wrong: Array = []
    for item in main.PROFILE_BANNERS:
        if Economy.unlock_type(item) != "earned":
            continue
        var id: String = str(item["id"])
        for short in [1, 0]:
            _fresh()
            main.level = maxi(int(item.get("level_required", 0)) - short, 1)
            _clear_levels(maxi(int(item.get("levels_cleared_required", 0)) - short, 0))
            _claim(maxi(int(item.get("achievement_claims_required", 0)) - short, 0))
            main.cosmetic_earned_notice = ""
            main._grant_milestone_cosmetics()
            var told: bool = main.cosmetic_earned_notice.contains("%s banner is yours. Find it in Shop > Banners." % item["name"])
            if main.owned_banners.has(id) != (short == 0) or told != (short == 0):
                wrong.append("%s, %d short" % [id, short])
    _check(wrong.is_empty(), "each earned banner comes exactly at its goal, and says where to find it: %s" % [wrong])
    _fresh()
    main.level = 60
    _clear_levels(150)
    _claim(200)
    main._grant_milestone_cosmetics()
    _check(main.owned_banners.size() == 8 and not main.owned_banners.has("dragon") and not main.owned_banners.has("prism"), "playing never unlocks premium or coin banners (%d)" % main.owned_banners.size())
    # A save from before 68.0, when earned banners weren't saved.
    main.xp = 100000
    main.level = main._level_from_xp(main.xp)
    main.last_rewarded_level = main.level
    main._save()
    var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(main.SAVE_PATH))
    saved["owned_banners"] = {}
    var file := FileAccess.open(main.SAVE_PATH, FileAccess.WRITE)
    file.store_string(JSON.stringify(saved))
    file.close()
    var again = await _new_main()
    if again.owned_banners.is_empty():
        _check(false, "banners earned before 68.0 are kept")
    else:
        var told: Array = EARLIER_EARNED.filter(func(id): return again.cosmetic_earned_notice.contains("%s banner" % Economy.find_item("banner", id)["name"]))
        _check(EARLIER_EARNED.all(func(id): return again.owned_banners.has(id)) and told.is_empty() and again.cosmetic_earned_notice.contains("Sky Kingdom banner"), "banners earned before 68.0 are kept without new messages, and only the new one is announced: %s" % [told])
    again.queue_free()
    _fresh()
    main.home()
    await _frames(2)

func _old_save() -> void:
    var lost: Array = []
    for id in OLD_BANNERS:
        _fresh()
        main.level = 1
        for owned in OLD_BANNERS:
            main.owned_banners[owned] = true
        main.equipped_banner = id
        main.coins = 321
        main._save()
        var again = await _new_main()
        if again.equipped_banner != id or again.owned_banners.size() != OLD_BANNERS.size() or again.coins != 321 or again.custom_player_name != LONG_NAME:
            lost.append(id)
        again.queue_free()
        await _frames(2)
    _check(lost.is_empty(), "players keep the banners they have, the one they use and their name: %s" % [lost])
