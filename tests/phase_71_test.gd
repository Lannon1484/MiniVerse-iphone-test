extends SceneTree
# Phase 71: every menu background is drawn behind the menus, premium ones move, and they're in the Shop with previews.
# It also draws every moving background at many moments, because a shape that crosses itself isn't drawn.
# Every check runs, so one failure does not hide the others.
# Run through RUN_TESTS.bat (sandboxed user data).
const Main = preload("res://scripts/main.gd")
const Economy = preload("res://scripts/economy.gd")
const ART := "res://scripts/backdrop_art.gd"
const OLD_BACKGROUNDS := ["midnight", "nebula", "ocean", "forest", "sunset", "galaxy", "lava", "ice", "gold"]
const EARLIER_EARNED := ["ice", "gold"]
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
    # 73.0: this test starts games that are for sale, so it owns every game.
    load("res://scripts/main.gd").every_game_owned = true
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

# Every background on the page, or behind it.
func _drawn(node: Node) -> Array:
    return node.find_children("*", "Control", true, false).filter(func(c): return not c.is_queued_for_deletion() and c.get_script() != null and c.get_script().resource_path == ART)

func _moving(node: Node) -> int:
    return _drawn(node).filter(func(decoration): return decoration.is_processing()).size()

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
    if not directory.contains("phase_71_sandbox"):
        print("QA_FAIL not an isolated user-data directory; refusing to run")
        quit(2)
        return
    root.size = Vector2i(720, 1280)
    main = await _new_main()
    main.purchase_ledger = []
    main.ad_state = {}
    _catalog()
    await _shop_button()
    var ready: bool = ResourceLoader.exists(ART)
    _check(ready, "backgrounds are drawn, not just a color")
    if ready:
        _art()
        await _see_through()
        await _places()
        await _shop()
        await _preview()
        await _settings()
        await _drawing()
    await _earned()
    await _old_save()
    main.queue_free()
    await _frames(4)
    print("PHASE_71_TEST failures=%d" % failures)
    quit(1 if failures > 0 else 0)

func _catalog() -> void:
    var types := {"money": 0, "coins": 0, "earned": 0, "free": 0}
    var ids: Array = []
    var descriptions := {}
    for item in main.MENU_BACKGROUNDS:
        types[Economy.unlock_type(item)] += 1
        ids.append(str(item["id"]))
        descriptions[str(item["description"])] = true
    _check(ids.size() == 23, "there are %d menu backgrounds (70.0: 9)" % ids.size())
    _check(types == {"money": 6, "coins": 6, "earned": 6, "free": 5}, "backgrounds to buy with money, buy with coins and earn: %s" % [types])
    _check(descriptions.size() == ids.size() and not descriptions.has(""), "every background has its own description")
    _check(OLD_BACKGROUNDS.all(func(id): return ids.has(id)), "every earlier background is still here")
    _check(int(Economy.find_item("background", "galaxy")["price"]) == 300 and int(Economy.find_item("background", "ice")["level_required"]) == 5 and int(Economy.find_item("background", "gold")["level_required"]) == 10 and str(Economy.find_item("background", "lava")["product"]) == "look_lava_background" and str(main.MonetizationRules.find("look_lava_background")["mock_price"]) == "$0.99", "the earlier ones cost the same, or have the same goal")
    var wrong: Array = []
    for item in main.MENU_BACKGROUNDS:
        for pair in [["levels_cleared_required", Economy.LEVEL_MILESTONES], ["achievement_claims_required", Economy.ACHIEVEMENT_MILESTONES]]:
            if int(item.get(pair[0], 0)) > 0 and not pair[1].has(int(item[pair[0]])):
                wrong.append(str(item["id"]) + " goal")
        if Economy.unlock_type(item) != "money":
            continue
        var product: Dictionary = main.MonetizationRules.find(str(item["product"]))
        if product.is_empty() or product["unlocks"] != [{"kind": "background", "id": item["id"]}]:
            wrong.append(item["id"])
    _check(wrong.is_empty(), "every premium background has its own product, and goals use the milestones: %s" % [wrong])

func _shop_button() -> void:
    main.level = 1
    main.owned_backgrounds = {}
    main._open_shop_category("home")
    await _frames(SETTLE)
    var button := _find("ShopBackgrounds")
    var decor := _find("ShopDecorations")
    var store: Button = null
    for node in main.content.find_children("*", "Button", true, false):
        if node.text.begins_with("STORE:"):
            store = node
    var bottom: float = main.lobby_scroll.get_global_rect().end.y
    var font: Font = button.get_theme_font("font") if button != null else null
    var fits: bool = button != null and [button, decor].all(func(b): return b.size.y >= 62.0 and Array(b.text.split("\n")).all(func(line): return font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x <= b.size.x - 8.0))
    _check(fits and button.text.contains("5 / 23 OWNED") and decor.text.contains("3 / 21 OWNED"), "the main Shop page has buttons for backgrounds and decorations, which count the free ones")
    # 74.0: the gold Store button became 4 Store tiles, further down the page.
    _check(store == null and main.content.find_child("StoreTiles", true, false) != null, "the Store has its own tiles on the Shop's front page")
    if button != null:
        button.pressed.emit()
        await _frames(SETTLE)
    _check(main.current_tab == "shop" and main.shop_category == "backgrounds", "it opens the Shop's backgrounds page (%s, %s)" % [main.current_tab, main.shop_category])

func _art() -> void:
    var art = load(ART)
    var wrong: Array = []
    for item in main.MENU_BACKGROUNDS:
        var id: String = str(item["id"])
        if not art.LIVING.has(id):
            wrong.append(id + " is not listed")
            continue
        var living: bool = art.LIVING[id]
        var backdrop: Control = art.make(id, true)
        var still: Control = art.make(id, false)
        if backdrop.moving != living or still.moving or not backdrop.clip_contents:
            wrong.append(id + " moves at the wrong time")
        backdrop.free()
        still.free()
        if living != (Economy.unlock_type(item) == "money" or id == "wormhole"):
            wrong.append(id + " should not be like that")
        if str(item["description"]).contains("Moves:") != living:
            wrong.append(id + " has the wrong description")
    _check(wrong.is_empty() and art.LIVING.size() == main.MENU_BACKGROUNDS.size(), "every background is drawn, and only the right ones move: %s" % [wrong])
    var unknown: Control = art.make("not_a_background", true)
    _check(unknown.id == "midnight" and not unknown.moving, "an unknown background draws nothing")
    unknown.free()

# Cards are a little see-through with a background on. This is the worst case: the brightest part of the theme's scene,
# then the background's color, then the brightest part of its scenery, all behind a card.
func _see_through() -> void:
    var looks = load("res://scripts/theme_looks.gd")
    var hard: Array = []
    var worst := 99.0
    var levels := {}
    for theme in ["classic"] + Array(looks.LOOKS.keys()).filter(func(id): return id != "classic"):
        main.FantasyTheme.apply(theme, looks.find(theme))
        for item in main.MENU_BACKGROUNDS:
            if str(item["id"]) == "midnight":
                continue
            var behind := Color.WHITE.lerp(Color("#17103d") if theme == "classic" else main.FantasyTheme.NAVY, 0.35 if theme == "classic" else 0.76)
            behind = behind.lerp(Color(main._background_tint(str(item["id"])), 1.0), 0.75)
            behind = behind.lerp(Color.WHITE, 0.5)
            var solid: float = main.FantasyTheme.see_through(main._background_tint(str(item["id"])))
            levels[theme] = minf(levels.get(theme, 1.0), solid)
            for panel in [main.FantasyTheme.PANEL, main.FantasyTheme.READY, main.FantasyTheme.DONE]:
                var card: Color = behind.lerp(panel, solid)
                for ink in [Color("#e4eaff"), main.TEXT, main.MUTED]:
                    worst = minf(worst, _contrast(ink, card))
                    if _contrast(ink, card) < 4.5:
                        hard.append("%s %s %s: %.1f" % [theme, item["id"], ink.to_html(false), _contrast(ink, card)])
    main.FantasyTheme.apply("classic", looks.find("classic"))
    _check(hard.is_empty(), "with a background on, text on see-through cards is easy to read in every theme, even over its brightest parts (worst %.1f): %s" % [worst, hard.slice(0, 6)])
    var clear: Array = levels.keys().filter(func(theme): return levels[theme] <= 0.86)
    print("INFO how solid cards are, by theme: %s" % [levels])
    _check(levels["classic"] <= 0.80 and clear.size() >= levels.size() * 2 / 3, "backgrounds can be seen through the cards in most themes (%d of %d)" % [clear.size(), levels.size()])
    main.equipped_background = "warp"
    main.home()
    await _frames(3)
    var solid: float = main.FantasyTheme.SOLID
    main.equipped_background = "midnight"
    main.home()
    await _frames(3)
    _check(solid < 1.0 and main.FantasyTheme.SOLID == 1.0, "cards are see-through only with a background on (%.2f, %.2f)" % [solid, main.FantasyTheme.SOLID])

func _behind() -> Array:
    return main.get_children().filter(func(c): return not c.is_queued_for_deletion() and c.get_script() != null and c.get_script().resource_path == ART)

func _places() -> void:
    main.owned_backgrounds["warp"] = true
    main.equipped_background = "warp"
    main.reduce_motion = false
    var wrong: Array = []
    for page in ["home", "shop", "profile", "settings", "results"]:
        match page:
            "home": main.home()
            "shop": main._open_shop_category("themes")
            "profile": main._open_profile_section("overview")
            "settings": main._settings_page("look")
            "results": main._results_page("dice", 500, 5, true, 20, 3, 4, 1, true)
        await _frames(6)
        var shown: Array = _behind()
        # After a game, like the theme's scene, it stays still.
        if shown.size() != 1 or shown[0].id != "warp" or shown[0].is_processing() == (page == "results"):
            wrong.append(page + " has the wrong background")
            continue
        var backdrop: Control = shown[0]
        var lobby: Node = main.lobby_scroll
        while lobby.get_parent() != main:
            lobby = lobby.get_parent()
        if backdrop.get_global_rect().size != Vector2(720, 1280) or backdrop.mouse_filter != Control.MOUSE_FILTER_IGNORE or backdrop.get_index() > lobby.get_index():
            wrong.append(page + ": it is in the wrong place")
    _check(wrong.is_empty(), "the background fills the screen behind the menus on every page, and never takes taps: %s" % [wrong])
    main.seen_tutorials["lights"] = true
    main.launch("lights")
    await _frames(6)
    var in_game: Array = _behind()
    _check(in_game.size() == 1 and not in_game[0].is_processing(), "it stays still during a game")
    main.home()
    await _frames(4)
    main.equipped_background = "midnight"
    main.home()
    await _frames(4)
    _check(_behind().is_empty(), "Midnight draws nothing, so the theme shows as it is")
    main.equipped_background = "warp"
    main.reduce_motion = true
    var still_moving: Array = []
    for page in ["home", "backgrounds", "store", "preview", "settings"]:
        match page:
            "home": main.home()
            "preview": main.background_preview_page("lava")
            "settings": main._settings_page("backgrounds")
            _: main._open_shop_category(page)
        await _frames(3)
        if _moving(main) > 0 or _drawn(main).is_empty():
            still_moving.append(page)
    _check(still_moving.is_empty(), "nothing moves with Reduce Motion on: %s" % [still_moving])
    main.reduce_motion = false
    main.equipped_background = "midnight"

func _fresh() -> void:
    main.purchase_ledger = []
    main.owned_backgrounds = {}
    main.equipped_background = "midnight"
    main.custom_player_name = LONG_NAME
    main.coins = 1000
    main.level = 1
    main.level_wins = {}
    main.game_achievement_claimed = {}
    main.game_stat_cache = {}
    main.billing.store.mode = "ok"

func _shop() -> void:
    _fresh()
    main._open_shop_category("backgrounds")
    await _frames(SETTLE)
    var problems: Array = []
    for item in main.MENU_BACKGROUNDS:
        var id: String = str(item["id"])
        var button := _find("PreviewBackground_" + id)
        if (button != null) == (id == "midnight"):
            problems.append(id + " button")
        elif button != null and button.size.y < 62.0:
            problems.append(id + " is hard to tap")
    var shown: Array = _drawn(main.content)
    _check(problems.is_empty() and shown.size() == main.MENU_BACKGROUNDS.size() and shown.all(func(background): return background.size.y >= 230.0 and background.size.x >= 290.0), "the Shop shows every background, with Preview on all but the equipped one: %s" % [problems])
    _check(_text().contains("PREMIUM BACKGROUNDS") and _text().contains("COIN BACKGROUNDS") and _text().contains("BACKGROUNDS TO EARN"), "they're grouped by how to get them")
    _check(_moving(main.content) == 7, "moving ones move there (%d)" % _moving(main.content))
    var wide: Array = []
    for button in main.content.find_children("*", "Button", true, false):
        var font: Font = button.get_theme_font("font")
        var text_wide: float = font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, button.get_theme_font_size("font_size")).x
        if button.get_global_rect().end.x > 705.0 or text_wide > button.size.x - 8.0:
            wide.append(button.text)
    _check(wide.is_empty(), "the eight Shop tabs and all other buttons fit: %s" % [wide])
    for node in main.content.find_children("*", "Button", true, false):
        if node.text == "BUY FOR 250 COINS":
            main.lobby_scroll.scroll_vertical = int(node.global_position.y - main.content.global_position.y) - 500
            await _frames(2)
            var place: int = _place()
            node.pressed.emit()
            await _frames(SETTLE)
            _check(place > 0 and main.owned_backgrounds.has("starfield") and main.equipped_background == "starfield" and main.coins == 750 and main.current_tab == "shop" and absi(_place() - place) <= 1, "buying one there equips it and keeps your place (%d -> %d)" % [place, _place()])
            break
    main.shop_filter = "OWNED"
    main.shop()
    await _frames(3)
    _check(_drawn(main.content).size() == 6, "the Owned filter shows the free ones and the new one (%d)" % _drawn(main.content).size())
    main.shop_filter = "ALL"
    main._open_shop_category("store")
    await _frames(SETTLE)
    var missing: Array = []
    for item in main.MENU_BACKGROUNDS:
        if Economy.unlock_type(item) == "money" and _find("PreviewBackground_" + str(item["id"])) == null:
            missing.append(item["id"])
    _check(missing.is_empty() and _text().contains("PREMIUM BACKGROUNDS") and _drawn(main.content).size() == 6, "the store has its own section for premium backgrounds, all with Preview: %s" % [missing])

func _preview() -> void:
    _fresh()
    for pair in [["backgrounds", "Shop"], ["backgrounds", "Back"], ["store", "Shop"], ["store", "Back"]]:
        main._open_shop_category(pair[0])
        await _frames(SETTLE)
        var button := _find("PreviewBackground_rain")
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
    main.background_preview_page("rain")
    await _frames(SETTLE)
    var big: Control = main.content.find_child("PreviewBackgroundNote", true, false)
    var shown: Array = _drawn(main.content)
    _check(big != null and _behind().size() == 1 and _behind()[0].id == "rain" and _behind()[0].is_processing() and main.equipped_background == "midnight" and main.content.find_children("*", "Control", true, false).any(func(c): return c.get_script() != null and c.get_script().resource_path.ends_with("name_art.gd") and c.text == LONG_NAME), "Preview shows the background behind the whole page, with your banner, without equipping it")
    var bottom: float = main.lobby_scroll.get_global_rect().end.y
    _check(_find("PreviewAction").text.contains("$0.99") and _find("PreviewBack").get_global_rect().end.y <= bottom, "its price and Back can be seen without scrolling (%d of %d)" % [int(_find("PreviewBack").get_global_rect().end.y), int(bottom)])
    var small: Array = []
    for label in main.content.find_children("*", "Label", true, false):
        if label.get_theme_font_size("font_size") < 22:
            small.append(label.text)
    _check(small.is_empty(), "the preview page has no small text: %s" % [small])
    main._save()
    var again = await _new_main()
    _check(again.equipped_background == "midnight" and not again.owned_backgrounds.has("rain") and main.purchase_ledger.is_empty(), "a preview never unlocks, equips or saves anything")
    again.queue_free()
    await _frames(2)
    main.background_preview_page("candy")
    await _frames(3)
    _find("PreviewAction").pressed.emit()
    await _frames(SETTLE)
    _check(main.owned_backgrounds.has("candy") and main.equipped_background == "candy" and main.coins == 550, "a coin background can be bought from its preview")
    main.background_preview_page("runes")
    await _frames(3)
    _find("PreviewAction").pressed.emit()
    await _frames(SETTLE)
    _check(not main.owned_backgrounds.has("runes") and main.coins == 550, "it still needs enough coins")
    main.background_preview_page("nebula")
    await _frames(3)
    _find("PreviewAction").pressed.emit()
    await _frames(SETTLE)
    _check(main.equipped_background == "nebula" and main.coins == 550, "a free one can be equipped from its preview")
    main.background_preview_page("wormhole")
    await _frames(3)
    _check(_find("PreviewAction").disabled and _text().contains("0 / 100 ACHIEVEMENTS CLAIMED"), "an earned one can't be bought, and its goal is shown")
    for mode in ["cancel", "ok"]:
        main.billing.store.mode = mode
        main.background_preview_page("snow")
        await _frames(3)
        _find("PreviewAction").pressed.emit()
        await _frames(SETTLE)
        _check(main.owned_backgrounds.has("snow") == (mode == "ok") and main.coins == 550 and main.purchase_ledger.size() == (1 if mode == "ok" else 0), "a premium one is unlocked only if the purchase goes through (%s), and costs no coins" % mode)

func _settings() -> void:
    _fresh()
    for way in ["Back", "buy", "cancel"]:
        main._settings_page("backgrounds")
        await _frames(SETTLE)
        var id := "jellyfish" if way == "cancel" else "candy"
        var button := _find("PreviewBackground_" + id)
        main.lobby_scroll.scroll_vertical = int(button.global_position.y - main.content.global_position.y) - 500
        await _frames(2)
        var place: int = _place()
        button.pressed.emit()
        await _frames(SETTLE)
        var in_profile: bool = main.settings_place >= 0 and _place() == 0
        main.billing.store.mode = "cancel" if way == "cancel" else "ok"
        match way:
            "Back": _find("PreviewBack").pressed.emit()
            _: _find("PreviewAction").pressed.emit()
        await _frames(SETTLE)
        _check(in_profile and place > 0 and main.settings_section == "backgrounds" and absi(_place() - place) <= 1, "after a preview from Settings, %s keeps your place (%d -> %d)" % [way, place, _place()])
    _check(main.equipped_background == "candy" and main.coins == 550 and not main.owned_backgrounds.has("jellyfish"), "one can be bought from that preview, and a cancelled purchase unlocks nothing")
    main.billing.store.mode = "ok"
    var before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
    for i in range(5):
        main._settings_page("backgrounds")
        await _frames(4)
    var after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
    _check(after <= before, "opening the page again and again doesn't leave anything behind (%d -> %d)" % [before, after])

# Draws every background. Moving ones are drawn at many moments.
# Draws every background. Moving ones are drawn at many moments.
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
    for id in art.LIVING:
        # From shorter than usual to very long.
        for long in [2.2, 2.9, 3.5, 5.0]:
            var backdrop: Control = art.make(id, true)
            backdrop.size = Vector2(100.0 * long, 100)
            root.add_child(backdrop)
            backdrop.set_process(false)
            counter.count = 0
            for n in range(100 if backdrop.moving else 2):
                # The last moments are like those after a phone has been on for days.
                backdrop.chosen_time = n * 0.197 if n < 80 else 400000.0 + n * 0.197
                backdrop._refresh()
                await process_frame
                drawn += 1
            if counter.count > 0:
                broken.append("%s %.1f" % [id, long])
            backdrop.free()
    _check(drawn >= 2800 and broken.is_empty(), "backgrounds are drawn without errors at %d moments: %s" % [drawn, broken])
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
    _check(main.owned_backgrounds.is_empty(), "a new player has only the free backgrounds")
    var wrong: Array = []
    for item in main.MENU_BACKGROUNDS:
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
            var told: bool = main.cosmetic_earned_notice.contains("%s menu background is yours. Find it in Shop > Backgrounds." % item["name"])
            if main.owned_backgrounds.has(id) != (short == 0) or told != (short == 0):
                wrong.append("%s, %d short" % [id, short])
    _check(wrong.is_empty(), "each earned background comes exactly at its goal, and says where to find it: %s" % [wrong])
    _fresh()
    main.level = 60
    _clear_levels(150)
    _claim(200)
    main._grant_milestone_cosmetics()
    _check(main.owned_backgrounds.size() == 6 and not main.owned_backgrounds.has("dragon") and not main.owned_backgrounds.has("starfield"), "playing never unlocks premium or coin backgrounds (%d)" % main.owned_backgrounds.size())
    # A save from before 71.0, when earned backgrounds weren't saved.
    main.xp = 100000
    main.level = main._level_from_xp(main.xp)
    main.last_rewarded_level = main.level
    main._save()
    var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(main.SAVE_PATH))
    saved["owned_backgrounds"] = {}
    var file := FileAccess.open(main.SAVE_PATH, FileAccess.WRITE)
    file.store_string(JSON.stringify(saved))
    file.close()
    var again = await _new_main()
    if again.owned_backgrounds.is_empty():
        _check(false, "backgrounds earned before 71.0 are kept")
    else:
        var told: Array = EARLIER_EARNED.filter(func(id): return again.cosmetic_earned_notice.contains("%s background" % Economy.find_item("background", id)["name"]))
        _check(EARLIER_EARNED.all(func(id): return again.owned_backgrounds.has(id)) and told.is_empty(), "backgrounds earned before 71.0 are kept without new messages: %s" % [told])
    again.queue_free()
    _fresh()
    main.home()
    await _frames(2)

func _old_save() -> void:
    var lost: Array = []
    for id in OLD_BACKGROUNDS:
        _fresh()
        main.level = 1
        for owned in OLD_BACKGROUNDS:
            main.owned_backgrounds[owned] = true
        main.equipped_background = id
        main.coins = 321
        main._save()
        var again = await _new_main()
        if again.equipped_background != id or again.owned_backgrounds.size() != OLD_BACKGROUNDS.size() or again.coins != 321 or again.custom_player_name != LONG_NAME:
            lost.append(id)
        again.queue_free()
        await _frames(2)
    _check(lost.is_empty(), "players keep the backgrounds they have, the one they use and their name: %s" % [lost])
