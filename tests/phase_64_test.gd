extends SceneTree
# Phase 64: every theme changes the whole menu, premium themes move, and any theme can be previewed.
# Every check runs, so one failure does not hide the others.
# Run through RUN_TESTS.bat (sandboxed user data).
const Main = preload("res://scripts/main.gd")
const Economy = preload("res://scripts/economy.gd")
const Difficulty = preload("res://scripts/difficulty.gd")
const OLD_THEMES := ["classic", "sunset", "ocean", "emerald", "rose", "challenger", "champion", "master", "legend"]
const PAGES := ["home", "games", "earn", "themes", "store", "customize", "look", "backgrounds", "preview"]
var failures := 0
# Loaded here, so this test can also run on older versions and show what they lack.
var Fantasy = load("res://ui/fantasy_theme.gd")
var main

func _initialize() -> void:
    # 73.0: this test starts games that are for sale, so it owns every game.
    load("res://scripts/main.gd").every_game_owned = true
    create_timer(220.0).timeout.connect(_watchdog)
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

func _luminance(color: Color) -> float:
    var c := color.srgb_to_linear()
    return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b

func _contrast(one: Color, two: Color) -> float:
    var a := _luminance(one)
    var b := _luminance(two)
    return (maxf(a, b) + 0.05) / (minf(a, b) + 0.05)

func _new_main():
    var fresh = Main.new()
    fresh.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(fresh)
    await _frames(4)
    fresh.sound_enabled = false
    return fresh

func _open(page: String, id: String) -> void:
    match page:
        "home": main.home()
        "games": main.library()
        "earn": main._rewards_hub()
        "themes", "store": main._open_shop_category(page)
        "customize": main._open_profile_section("customize")
        "look", "backgrounds": main._settings_page(page)
        "preview": main.theme_preview_page(id)

# A theme's main colors and shapes on Home.
func _look() -> Array:
    main.home()
    var card: StyleBoxFlat = Fantasy.panel_style()
    var sample: Button = main._button("X", func(): pass, main.PANEL2)
    var button: StyleBoxFlat = sample.get_theme_stylebox("normal")
    sample.free()
    var tab: StyleBoxFlat = Fantasy.navigation_style(true)
    return [card.bg_color, card.border_color, card.corner_radius_top_left, button.bg_color, tab.bg_color]

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not directory.contains("phase_64_sandbox"):
        print("QA_FAIL not an isolated user-data directory; refusing to run")
        quit(2)
        return
    root.size = Vector2i(720, 1280)
    main = await _new_main()
    _catalog()
    await _different()
    var ready: bool = ResourceLoader.exists("res://scripts/theme_looks.gd")
    _check(ready, "each theme has a full look")
    if ready:
        _looks()
        await _readable()
        await _motion()
        await _preview()
    await _backgrounds()
    await _earned()
    await _old_save()
    main.queue_free()
    await _frames(4)
    print("PHASE_64_TEST failures=%d" % failures)
    quit(1 if failures > 0 else 0)

func _catalog() -> void:
    var types := {"money": 0, "coins": 0, "earned": 0, "free": 0}
    var ids: Array = []
    for item in main.SHOP_THEMES:
        types[Economy.unlock_type(item)] += 1
        ids.append(str(item["id"]))
    _check(ids.size() >= 20, "there are %d themes (63.1: 9)" % ids.size())
    _check(types["money"] >= 7 and types["coins"] >= 6 and types["earned"] >= 6, "themes to buy with money, buy with coins and earn: %s" % [types])
    _check(OLD_THEMES.all(func(id): return ids.has(id)), "every earlier theme is still here")
    _check(not main.MonetizationRules.find("look_rose_theme").is_empty(), "Rose Sparkle keeps its product id")

func _different() -> void:
    var seen: Dictionary = {}
    var same: Array = []
    var classic: Array = []
    var small: Array = []
    for item in main.SHOP_THEMES:
        var id: String = str(item["id"])
        main.equipped_theme = id
        var look: Array = _look()
        if id == "classic":
            classic = look
        else:
            var changed := 0
            for i in range(look.size()):
                changed += 1 if look[i] != classic[i] else 0
            if changed < 4:
                small.append("%s changes %d" % [id, changed])
        if seen.has(str(look)):
            same.append("%s and %s" % [id, seen[str(look)]])
        seen[str(look)] = id
        await _frames(1)
    _check(small.is_empty(), "every theme changes cards, borders, buttons and the menu bar: %s" % [small])
    _check(same.is_empty(), "no two themes look the same: %s" % [same])
    main.equipped_theme = "sunset"
    main.home()
    main.equipped_theme = "classic"
    _check(_look() == classic, "going back to Classic brings back its exact look")

func _looks() -> void:
    var looks = load("res://scripts/theme_looks.gd")
    var marks = load("res://scripts/theme_marks.gd")
    var wrong: Array = []
    for item in main.SHOP_THEMES:
        var id: String = str(item["id"])
        if not looks.LOOKS.has(id):
            wrong.append(id + " has no look")
            continue
        var look: Dictionary = looks.LOOKS[id]
        var scene: Control = load("res://scripts/theme_scene.gd").make(id)
        if not scene.has_method("_" + id):
            wrong.append(id + " has no scene")
        scene.free()
        if not marks.KINDS.has(str(look["mark"])):
            wrong.append(id + " has no divider shape")
        if Economy.unlock_type(item) == "money" and not bool(look["living"]):
            wrong.append(id + " is premium but does not move")
        if Economy.unlock_type(item) == "coins" and bool(look["living"]):
            wrong.append(id + " costs coins but moves")
        if str(item["description"]).contains("Moving scene") and not bool(look["living"]):
            wrong.append(id + " says it moves")
    _check(wrong.is_empty() and looks.LOOKS.size() == main.SHOP_THEMES.size(), "every theme has a scene and a divider, and only the right ones move: %s" % [wrong])

# Text needs a contrast of at least 4.5. Cards let a little of the scene through, so a light patch behind them is checked too.
func _readable() -> void:
    var bad: Array = []
    var bad_buttons: Dictionary = {}
    var checked := 0
    var small: Dictionary = {}
    for item in main.SHOP_THEMES:
        var id: String = str(item["id"])
        main.equipped_theme = id
        main.home()
        var card: Color = Fantasy.panel_style().bg_color
        var behind := Color.WHITE.lerp(Fantasy.NAVY, 0.76)
        var light_card := behind.lerp(Color(card, 1.0), card.a)
        for text in [["body", Color("#e4eaff")], ["soft", main.MUTED], ["card title", Fantasy.GOLD], ["title", Fantasy.TITLE], ["coins", Color("#ffe39c")]]:
            for back in [["card", Color(card, 1.0)], ["light card", light_card], ["ready card", Fantasy.READY], ["claimed card", Fantasy.DONE], ["search box", Fantasy.NAVY]]:
                var value := _contrast(text[1], back[1])
                if value < 4.5:
                    bad.append("%s: %s on %s %.1f" % [id, text[0], back[0], value])
        if _contrast(Fantasy.CYAN, card) < 4.5 or _contrast(main._menu_accent_text(main._theme_color()), light_card) < 4.5:
            bad.append("%s: highlighted text" % id)
        if _contrast(Color("#b9b0e0"), main._button_fill(Fantasy.OFF)) < 4.5:
            bad.append("%s: locked level numbers" % id)
        for page in PAGES:
            _open(page, id)
            await _frames(2)
            for node in main.find_children("*", "Button", true, false):
                var button := node as Button
                if button.text.strip_edges() == "" or button.is_queued_for_deletion():
                    continue
                var state := "disabled" if button.disabled else "normal"
                var box := button.get_theme_stylebox(state) as StyleBoxFlat
                if box == null:
                    continue
                checked += 1
                var value := _contrast(button.get_theme_color("font_disabled_color" if button.disabled else "font_color"), box.bg_color)
                if value < 4.5:
                    bad_buttons["%s %s %s" % [id, button.text.substr(0, 14), state]] = snappedf(value, 0.1)
            if page in ["themes", "store", "preview"]:
                for node in main.content.find_children("*", "Label", true, false):
                    if (node as Label).get_theme_font_size("font_size") < 22:
                        small[(node as Label).text] = true
    _check(bad.is_empty(), "text is readable in every theme: %s" % [bad])
    _check(checked > 2000 and bad_buttons.is_empty(), "all %d buttons checked are readable: %s" % [checked, bad_buttons])
    _check(small.is_empty(), "the theme pages have no small text: %s" % [small.keys()])
    main.equipped_theme = "classic"

func _moving(node: Node) -> int:
    var count := 0
    for child in node.find_children("*", "Control", true, false):
        if not child.is_queued_for_deletion() and child.get("motion") != null and child.motion.is_processing():
            count += 1
    return count

# The scene behind the menus.
func _scene() -> Control:
    for layer in main.get_children():
        if layer.get("look") != null and not layer.is_queued_for_deletion():
            return layer
    return null

func _motion() -> void:
    main.reduce_motion = false
    main.equipped_theme = "dragonfire"
    main.home()
    await _frames(3)
    _check(_moving(main) == 2, "a premium theme moves behind the menus and at the top of Home (%d)" % _moving(main))
    main.reduce_motion = true
    for page in ["home", "themes", "preview"]:
        _open(page, "coral")
        await _frames(3)
        _check(_moving(main) == 0, "nothing moves on the %s page with Reduce Motion on" % page)
    main.reduce_motion = false
    main.seen_tutorials["lights"] = true
    main.launch("lights")
    await _frames(5)
    _check(_scene() != null and _moving(main) == 0, "the scene stays still in games")
    main.equipped_theme = "candy"
    main.home()
    await _frames(3)
    _check(_moving(main) == 0, "coin themes stay still")
    main.equipped_theme = "classic"
    # Scenes never take taps.
    main.home()
    await _frames(2)
    main._open_shop_category("themes")
    await _frames(3)
    var blocking: Array = []
    for node in main.find_children("ThemeThumb_*", "Control", true, false) + [_scene()]:
        for part in [node] + node.find_children("*", "Control", true, false):
            if part.mouse_filter != Control.MOUSE_FILTER_IGNORE:
                blocking.append(part.name)
    _check(blocking.is_empty(), "scenes never take taps: %s" % [blocking])
    main.recent_games.clear()
    main.home()
    await _frames(3)
    var left := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
    for i in range(5):
        main.home()
        await _frames(3)
        main.theme_preview_page("coral")
        await _frames(3)
    _check(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) == left, "opening Home and previews leaves nothing behind")

func _preview() -> void:
    main.purchase_ledger = []
    main.owned_themes = {"classic": true}
    main.equipped_theme = "classic"
    main.coins = 1000
    main._save()
    var problems: Array = []
    main._open_shop_category("themes")
    await _frames(4)
    for item in main.SHOP_THEMES:
        var id: String = str(item["id"])
        var button: Button = main.content.find_child("Preview_" + id, true, false)
        if (button != null) == (id == "classic"):
            problems.append(id + " button")
        elif button != null and button.size.y < 62.0:
            problems.append(id + " is hard to tap")
    _check(problems.is_empty(), "every theme except the equipped one has a Preview button: %s" % [problems])
    main.lobby_scroll.scroll_vertical = 900
    await _frames(2)
    main.content.find_child("Preview_dragonfire", true, false).pressed.emit()
    await _frames(4)
    _check(Fantasy.applied == "dragonfire" and main.find_child("ThemeHero", true, false) != null, "Preview shows the whole page in that theme")
    _check(main.equipped_theme == "classic" and not main.owned_themes.has("dragonfire") and main.purchase_ledger.is_empty(), "previewing doesn't unlock or equip the theme")
    main._save()
    var again = await _new_main()
    _check(again.equipped_theme == "classic" and not again.owned_themes.has("dragonfire"), "a preview is never saved")
    again.queue_free()
    await _frames(2)
    main.theme_preview_page("dragonfire", "themes", 900)
    await _frames(4)
    main.find_child("PreviewBack", true, false).pressed.emit()
    await _frames(8)
    _check(Fantasy.applied == "classic" and main.shop_category == "themes" and main.lobby_scroll.scroll_vertical == 900, "Back returns to the same place in the shop, in the player's own theme (%s)" % main.lobby_scroll.scroll_vertical)
    for page in ["home", "games", "look"]:
        main.theme_preview_page("coral")
        await _frames(1)
        _open(page, "")
        _check(Fantasy.applied == "classic" and main.previewing_theme == "", "opening the %s page ends the preview" % page)
        await _frames(1)
    main.theme_preview_page("coral")
    await _frames(1)
    main.launch("lights")
    await _frames(3)
    _check(Fantasy.applied == "classic", "a game never uses a previewed theme")
    main.home()
    # Every kind of unlock, from the preview page.
    main.theme_preview_page("sunset")
    await _frames(2)
    main.find_child("PreviewAction", true, false).pressed.emit()
    await _frames(3)
    _check(main.owned_themes.has("sunset") and main.equipped_theme == "sunset" and main.coins == 700, "a coin theme can be bought from its preview")
    main.theme_preview_page("candy")
    await _frames(2)
    main.find_child("PreviewAction", true, false).pressed.emit()
    await _frames(3)
    _check(not main.owned_themes.has("candy") and main.coins == 700, "it still needs enough coins")
    main.theme_preview_page("legend")
    await _frames(2)
    _check(main.find_child("PreviewAction", true, false).disabled, "an earned theme can be previewed but not bought")
    main.billing.store.mode = "cancel"
    main.theme_preview_page("coral")
    await _frames(2)
    var action: Button = main.find_child("PreviewAction", true, false)
    _check(action.text.contains("$2.99") and action.size.y >= 72.0, "a premium theme's preview shows its price (%s)" % action.text)
    action.pressed.emit()
    await _frames(3)
    _check(not main.owned_themes.has("coral") and Fantasy.applied == "sunset", "a cancelled purchase ends the preview and unlocks nothing")
    main.billing.store.mode = "ok"
    main.theme_preview_page("coral")
    await _frames(2)
    main.find_child("PreviewAction", true, false).pressed.emit()
    await _frames(3)
    _check(main.owned_themes.has("coral") and main.coins == 700 and main.purchase_ledger.size() == 1, "a premium theme can be bought from its preview, and costs no coins")
    main._open_shop_category("store")
    await _frames(3)
    var missing: Array = []
    for item in main.SHOP_THEMES:
        if Economy.unlock_type(item) == "money" and main.content.find_child("Preview_" + str(item["id"]), true, false) == null:
            missing.append(item["id"])
    _check(missing.is_empty(), "premium themes can be previewed in the store too: %s" % [missing])
    main.purchase_ledger = []
    main.owned_themes = {"classic": true}
    main.equipped_theme = "classic"

# The menu picture used to hide every Menu Background, including the one sold for real money.
func _backgrounds() -> void:
    var hidden: Array = []
    for theme in ["classic", "coral"]:
        main.equipped_theme = theme
        for item in main.MENU_BACKGROUNDS:
            main.equipped_background = str(item["id"])
            main.home()
            await _frames(2)
            # The layers of color that no full-screen picture covers.
            var tints: Array = []
            for layer in main.get_children():
                if layer is ColorRect:
                    tints.append(layer)
                elif layer is TextureRect and layer.size.y >= main.size.y:
                    tints.clear()
            var found: bool = tints.any(func(tint): return tint.color.a >= 0.5 and absf(tint.color.h - Color(str(item["color"])).h) < 0.02)
            if found == (str(item["id"]) == "midnight"):
                hidden.append("%s %s" % [theme, item["id"]])
            elif found and _contrast(main.MUTED, Color(main._background_tint(), 1.0)) < 4.5:
                hidden.append("%s is too light for text" % item["id"])
    _check(hidden.is_empty(), "every Menu Background can be seen: %s" % [hidden])
    main.equipped_background = "midnight"
    main.equipped_theme = "classic"
    main.home()
    await _frames(2)

func _earned() -> void:
    main.owned_themes = {"classic": true}
    main.level_wins = {}
    main.game_achievement_claimed = {}
    for id in ["lights", "dice"]:
        for n in range(1, 50):
            main._set_level_stat(main.level_wins, id, str(n), 1)
    main.game_stat_cache = {}
    main._grant_milestone_cosmetics()
    _check(not main.owned_themes.has("meadow"), "98 levels cleared is not enough for Moonlit Meadow")
    for id in ["lights", "dice"]:
        main._set_level_stat(main.level_wins, id, "50", 1)
    main.game_stat_cache = {}
    main.cosmetic_earned_notice = ""
    main._grant_milestone_cosmetics()
    _check(main.owned_themes.has("meadow") and main.cosmetic_earned_notice.contains("Moonlit Meadow"), "clearing 100 levels earns Moonlit Meadow and says so")
    var claims := 0
    for game in main.GAMES:
        for tier in main.GAME_ACHIEVEMENT_TIERS:
            if claims < 100:
                main.game_achievement_claimed[str(game.id) + ":" + str(tier["id"])] = true
                claims += 1
    main._grant_milestone_cosmetics()
    _check(main.owned_themes.has("cavern") and not main.owned_themes.has("dragonfire"), "claiming 100 achievements earns Crystal Cavern, and never a premium theme")
    main._open_profile_section("milestones")
    await _frames(3)
    var text := ""
    for node in main.content.find_children("*", "Label", true, false):
        text += (node as Label).text + "|"
    _check(text.contains("Moonlit Meadow") and text.contains("Crystal Cavern"), "the milestones page lists both")
    main.level_wins = {}
    main.game_achievement_claimed = {}

func _old_save() -> void:
    var lost: Array = []
    for id in OLD_THEMES:
        main.owned_themes = {"classic": true}
        for owned in OLD_THEMES:
            main.owned_themes[owned] = true
        main.equipped_theme = id
        main.coins = 321
        main._save()
        var again = await _new_main()
        if again.equipped_theme != id or again.owned_themes.size() != OLD_THEMES.size() or again.coins != 321 or again._theme_color() != Color(str(Economy.find_item("theme", id)["color"])):
            lost.append(id)
        again.queue_free()
        await _frames(2)
    _check(lost.is_empty(), "players keep the themes they have, and the one they use: %s" % [lost])
