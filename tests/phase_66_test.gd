extends SceneTree
# Phase 66: every avatar frame has its own drawing, premium frames move, and frames are in the Shop with previews.
# It also draws every moving frame at many moments, because a shape that crosses itself isn't drawn.
# Every check runs, so one failure does not hide the others.
# Run through RUN_TESTS.bat (sandboxed user data).
const Main = preload("res://scripts/main.gd")
const Economy = preload("res://scripts/economy.gd")
const ART := "res://scripts/frame_art.gd"
const OLD_FRAMES := ["classic", "bronze", "ocean", "royal", "legend"]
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

# Every drawn frame on the page.
func _drawn(node: Node) -> Array:
    return node.find_children("*", "Control", true, false).filter(func(c): return not c.is_queued_for_deletion() and c.get_script() != null and c.get_script().resource_path == ART)

func _moving(node: Node) -> int:
    return _drawn(node).filter(func(frame): return frame.is_processing()).size()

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

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not directory.contains("phase_66_sandbox"):
        print("QA_FAIL not an isolated user-data directory; refusing to run")
        quit(2)
        return
    root.size = Vector2i(720, 1280)
    main = await _new_main()
    main.purchase_ledger = []
    main.ad_state = {}
    _catalog()
    await _shop_tile()
    var ready: bool = ResourceLoader.exists(ART)
    _check(ready, "frames are drawn, so they can have their own shapes and move")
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
    print("PHASE_66_TEST failures=%d" % failures)
    quit(1 if failures > 0 else 0)

func _catalog() -> void:
    var types := {"money": 0, "coins": 0, "earned": 0, "free": 0}
    var ids: Array = []
    var descriptions := {}
    for item in main.AVATAR_FRAMES:
        types[Economy.unlock_type(item)] += 1
        ids.append(str(item["id"]))
        descriptions[str(item["description"])] = true
    _check(ids.size() >= 20, "there are %d frames (65.2: 5)" % ids.size())
    _check(types["money"] >= 7 and types["coins"] >= 6 and types["earned"] >= 6, "frames to buy with money, buy with coins and earn: %s" % [types])
    _check(descriptions.size() == ids.size() and not descriptions.has(""), "every frame has its own description")
    _check(OLD_FRAMES.all(func(id): return ids.has(id)) and str(Economy.find_item("frame", "legend")["product"]) == "look_legend_frame" and not main.MonetizationRules.find("look_legend_frame").is_empty(), "every earlier frame is still here, and Legendary Rose keeps its product id")
    _check(int(Economy.find_item("frame", "bronze")["price"]) == 250 and int(Economy.find_item("frame", "ocean")["price"]) == 450 and int(Economy.find_item("frame", "royal")["achievement_claims_required"]) == 50, "the earlier frames cost the same, or have the same goal")
    var wrong: Array = []
    for item in main.AVATAR_FRAMES:
        if Economy.unlock_type(item) != "money":
            continue
        var product: Dictionary = main.MonetizationRules.find(str(item["product"]))
        if product.is_empty() or product["unlocks"] != [{"kind": "frame", "id": item["id"]}]:
            wrong.append(item["id"])
    _check(wrong.is_empty(), "every premium frame has its own product: %s" % [wrong])

func _shop_tile() -> void:
    main._open_shop_category("home")
    await _frames(SETTLE)
    _check(_text().contains("1 / %d OWNED" % main.AVATAR_FRAMES.size()), "the Shop's Frames tile shows how many frames you own")
    for tile in main.content.find_children("*", "TextureButton", true, false):
        if tile.texture_normal != null and tile.texture_normal.resource_path.ends_with("shop_cat_frames.png"):
            tile.pressed.emit()
            break
    await _frames(SETTLE)
    _check(main.current_tab == "shop" and main.shop_category == "frames", "it opens the Shop's own Frames page, not Profile (%s, %s)" % [main.current_tab, main.shop_category])

func _art() -> void:
    var art = load(ART)
    var wrong: Array = []
    for item in main.AVATAR_FRAMES:
        var id: String = str(item["id"])
        if not art.LIVING.has(id):
            wrong.append(id + " is not listed")
            continue
        var living: bool = art.LIVING[id]
        var frame: Control = art.make(id, true)
        if not frame.has_method("_" + id) or not art.source_code.contains("\"%s\": _%s()" % [id, id]) and art.source_code != "":
            wrong.append(id + " is not drawn")
        if frame.moving != living:
            wrong.append(id + " moves at the wrong time")
        frame.free()
        if Economy.unlock_type(item) == "money" and not living:
            wrong.append(id + " is premium but does not move")
        if Economy.unlock_type(item) in ["coins", "free"] and living:
            wrong.append(id + " moves but is not premium or earned")
        if str(item["description"]).contains("Moves:") != living:
            wrong.append(id + " has the wrong description")
    _check(wrong.is_empty() and art.LIVING.size() == main.AVATAR_FRAMES.size(), "every frame is drawn, and only the right ones move: %s" % [wrong])
    var unknown: Control = art.make("not_a_frame", true)
    _check(unknown.id == "classic" and not unknown.moving, "an unknown frame shows the Classic one")
    unknown.free()

func _places() -> void:
    main.owned_avatar_frames["dragon"] = true
    main.equipped_avatar_frame = "dragon"
    main.reduce_motion = false
    var wrong: Array = []
    for page in ["home", "games", "earn", "shop", "profile", "identity", "settings", "results"]:
        match page:
            "home": main.home()
            "games": main.library()
            "earn": main._rewards_hub()
            "shop": main._open_shop_category("home")
            "profile": main._open_profile_section("overview")
            "identity": main._open_profile_section("identity")
            "settings": main._settings_page("general")
            "results": main._results_page("dice", 500, 5, false, 20, 2, 4, 1, true)
        await _frames(6)
        var shown: Array = _drawn(main).filter(func(frame): return frame.id == "dragon")
        if shown.is_empty():
            wrong.append(page + " has no frame")
        for frame in shown:
            var avatar: Control = frame.get_parent().get_child(0)
            var outside: Rect2 = frame.get_global_rect()
            var inside: Rect2 = avatar.get_global_rect()
            # Square, with the avatar in the middle, and inside the screen.
            if absf(frame.size.x - frame.size.y) > 1.0 or outside.get_center().distance_to(inside.get_center()) > 1.5 and page != "results":
                wrong.append("%s: %s around %s" % [page, outside, inside])
            if absf(frame.size.x / avatar.size.x - 1.32) > 0.02:
                wrong.append("%s: %s around %s is the wrong size" % [page, frame.size, avatar.size])
            if outside.position.x < 0.0 or outside.end.x > 720.0:
                wrong.append("%s: off the screen at %s" % [page, outside])
            if frame.mouse_filter != Control.MOUSE_FILTER_IGNORE:
                wrong.append(page + " takes taps")
    _check(wrong.is_empty(), "the frame is on every page, to scale, around the avatar, and never takes taps: %s" % [wrong])
    main.home()
    await _frames(4)
    _check(_moving(main) == 2, "a premium frame moves at the top and on Home (%d)" % _moving(main))
    main.reduce_motion = true
    var still_moving: Array = []
    for page in ["home", "frames", "store", "preview", "profile"]:
        match page:
            "home": main.home()
            "preview": main.frame_preview_page("koi")
            "profile": main._open_profile_section("frames")
            _: main._open_shop_category(page)
        await _frames(3)
        if _moving(main) > 0:
            still_moving.append(page)
    _check(still_moving.is_empty(), "nothing moves with Reduce Motion on: %s" % [still_moving])
    main.reduce_motion = false
    main.seen_tutorials["lights"] = true
    main.launch("lights")
    await _frames(5)
    _check(not _drawn(main).is_empty() and _moving(main) == 0, "in games it stays still")
    main.home()
    await _frames(3)

func _fresh() -> void:
    main.purchase_ledger = []
    main.owned_avatar_frames = {"classic": true}
    main.equipped_avatar_frame = "classic"
    main.coins = 1000
    main.level = 1
    main.level_wins = {}
    main.game_achievement_claimed = {}
    main.game_stat_cache = {}
    main.billing.store.mode = "ok"

func _shop() -> void:
    _fresh()
    main.owned_avatars["dragon"] = true
    main.equipped_avatar = "dragon"
    main._open_shop_category("frames")
    await _frames(SETTLE)
    var problems: Array = []
    for item in main.AVATAR_FRAMES:
        var id: String = str(item["id"])
        var button := _find("PreviewFrame_" + id)
        if (button != null) == (id == "classic"):
            problems.append(id + " button")
        elif button != null and button.size.y < 62.0:
            problems.append(id + " is hard to tap")
    var shown: Array = _drawn(main.content)
    _check(problems.is_empty() and shown.size() == main.AVATAR_FRAMES.size() and shown.all(func(frame): return frame.size.x >= 180.0), "the Shop shows every frame large, with Preview on all but the equipped one: %s" % [problems])
    _check(_text().contains("PREMIUM FRAMES") and _text().contains("COIN FRAMES") and _text().contains("FRAMES TO EARN"), "frames are grouped by how to get them")
    _check(_moving(main.content) == 8 and shown.all(func(frame): return not frame.get_parent().get_child(0).moving), "moving frames move there, and the avatars inside stay still (%d)" % _moving(main.content))
    var wide: Array = []
    for button in main.content.find_children("*", "Button", true, false):
        if button.get_global_rect().end.x > 705.0:
            wide.append(button.text)
    _check(wide.is_empty(), "the Shop tabs fit: %s" % [wide])
    for node in main.content.find_children("*", "Button", true, false):
        if node.text == "BUY FOR 250 COINS":
            main.lobby_scroll.scroll_vertical = int(node.global_position.y - main.content.global_position.y) - 500
            await _frames(2)
            var place: int = _place()
            node.pressed.emit()
            await _frames(SETTLE)
            _check(place > 0 and main.owned_avatar_frames.has("bronze") and main.equipped_avatar_frame == "bronze" and main.coins == 750 and main.current_tab == "shop" and absi(_place() - place) <= 1, "buying a frame there equips it and keeps your place (%d -> %d)" % [place, _place()])
            break
    main._open_shop_category("store")
    await _frames(SETTLE)
    var missing: Array = []
    for item in main.AVATAR_FRAMES:
        if Economy.unlock_type(item) == "money" and _find("PreviewFrame_" + str(item["id"])) == null:
            missing.append(item["id"])
    _check(missing.is_empty() and _text().contains("PREMIUM FRAMES"), "the store has its own section for premium frames, with Preview: %s" % [missing])

func _preview() -> void:
    _fresh()
    for pair in [["frames", "Shop"], ["frames", "Back"], ["store", "Shop"], ["store", "Back"]]:
        main._open_shop_category(pair[0])
        await _frames(SETTLE)
        var button := _find("PreviewFrame_storm")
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
    main.frame_preview_page("storm")
    await _frames(SETTLE)
    var big: Control = main.content.find_child("PreviewFrameBig", true, false)
    var shown: Array = _drawn(main.content)
    _check(big != null and big.size.x >= 300.0 and big.get_child(0).id == main.equipped_avatar and shown.size() == 4 and shown.all(func(frame): return frame.id == "storm"), "Preview shows the frame large around your avatar, and around three others")
    var bottom: float = main.lobby_scroll.get_global_rect().end.y
    _check(_find("PreviewAction").text.contains("$1.99") and _find("PreviewBack").get_global_rect().end.y <= bottom, "its price and Back can be seen without scrolling (%d of %d)" % [int(_find("PreviewBack").get_global_rect().end.y), int(bottom)])
    var small: Array = []
    for label in main.content.find_children("*", "Label", true, false):
        if label.get_theme_font_size("font_size") < 22:
            small.append(label.text)
    _check(small.is_empty(), "the preview page has no small text: %s" % [small])
    main._save()
    var again = await _new_main()
    _check(again.equipped_avatar_frame == "classic" and not again.owned_avatar_frames.has("storm") and main.purchase_ledger.is_empty(), "a preview never unlocks, equips or saves anything")
    again.queue_free()
    await _frames(2)
    main.frame_preview_page("candy")
    await _frames(3)
    _find("PreviewAction").pressed.emit()
    await _frames(SETTLE)
    _check(main.owned_avatar_frames.has("candy") and main.equipped_avatar_frame == "candy" and main.coins == 400, "a coin frame can be bought from its preview")
    main.frame_preview_page("frost")
    await _frames(3)
    _find("PreviewAction").pressed.emit()
    await _frames(SETTLE)
    _check(not main.owned_avatar_frames.has("frost") and main.coins == 400, "it still needs enough coins")
    main.frame_preview_page("eternal")
    await _frames(3)
    _check(_find("PreviewAction").disabled and _text().contains("0 / 200"), "an earned frame can't be bought, and its goal is shown")
    for mode in ["cancel", "ok"]:
        main.billing.store.mode = mode
        main.frame_preview_page("koi")
        await _frames(3)
        _find("PreviewAction").pressed.emit()
        await _frames(SETTLE)
        _check(main.owned_avatar_frames.has("koi") == (mode == "ok") and main.coins == 400 and main.purchase_ledger.size() == (1 if mode == "ok" else 0), "a premium frame is unlocked only if the purchase goes through (%s), and costs no coins" % mode)

func _profile() -> void:
    _fresh()
    for way in ["Back", "Profile", "buy", "cancel"]:
        main._open_profile_section("frames")
        await _frames(SETTLE)
        var id := "orbit" if way == "cancel" else "vine"
        var button := _find("PreviewFrame_" + id)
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
        _check(in_profile and place > 0 and main.current_tab == "profile" and main.profile_section == "frames" and absi(_place() - place) <= 1, "after a preview from Profile, %s keeps your place (%d -> %d)" % [way, place, _place()])
    _check(main.equipped_avatar_frame == "vine" and main.coins == 650 and not main.owned_avatar_frames.has("orbit"), "a frame can be bought from that preview, and a cancelled purchase unlocks nothing")
    main.billing.store.mode = "ok"
    _nav("Home").pressed.emit()
    await _frames(SETTLE)
    _nav("Profile").pressed.emit()
    await _frames(SETTLE)
    _check(main.current_tab == "profile" and _place() == 0, "after that, the Profile tab works as usual")

# Draws every frame. Moving ones are drawn at many moments.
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
        for side in [74.0, 317.0]:
            var frame: Control = art.make(id, true)
            frame.size = Vector2(side, side)
            root.add_child(frame)
            frame.set_process(false)
            counter.count = 0
            for n in range(200 if frame.moving else 2):
                # The last moments are like those after a phone has been on for days.
                frame.chosen_time = n * 0.197 if n < 150 else 400000.0 + n * 0.197
                frame.queue_redraw()
                await process_frame
                drawn += 1
            if counter.count > 0:
                broken.append("%s at %d" % [id, side])
            frame.free()
    _check(drawn >= 3000 and broken.is_empty(), "frames are drawn without errors at %d moments: %s" % [drawn, broken])
    OS.remove_logger(counter)

func _earned() -> void:
    _fresh()
    main.xp = 0
    main.last_rewarded_level = 1
    main._grant_milestone_cosmetics()
    _check(main.owned_avatar_frames.size() == 1, "a new player has only the Classic frame")
    var late: Array = []
    for pair in [["arena", 15], ["moon", 30]]:
        main.level = pair[1] - 1
        main._grant_milestone_cosmetics()
        if main.owned_avatar_frames.has(pair[0]):
            late.append("%s came early" % pair[0])
        main.level = pair[1]
        main.cosmetic_earned_notice = ""
        main._grant_milestone_cosmetics()
        if not main.owned_avatar_frames.has(pair[0]) or not main.cosmetic_earned_notice.contains("Shop > Frames"):
            late.append(pair[0])
    _check(late.is_empty(), "levels 15 and 30 each earn a frame and say where to find it: %s" % [late])
    for id in ["lights", "dice", "golf"]:
        for n in range(1, 41):
            main._set_level_stat(main.level_wins, id, str(n), 1)
    var claims := 0
    for game in main.GAMES:
        for tier in main.GAME_ACHIEVEMENT_TIERS:
            if claims < 199:
                main.game_achievement_claimed[str(game.id) + ":" + str(tier["id"])] = true
                claims += 1
    main.game_stat_cache = {}
    main._grant_milestone_cosmetics()
    _check(main.owned_avatar_frames.has("laurel") and main.owned_avatar_frames.has("gem") and main.owned_avatar_frames.has("royal") and not main.owned_avatar_frames.has("eternal"), "clearing 120 levels and claiming 199 achievements earns three more, but not Eternal Star")
    for game in main.GAMES:
        for tier in main.GAME_ACHIEVEMENT_TIERS:
            main.game_achievement_claimed[str(game.id) + ":" + str(tier["id"])] = true
    main.game_stat_cache = {}
    main._grant_milestone_cosmetics()
    _check(main.owned_avatar_frames.has("eternal"), "claiming all 200 earns Eternal Star")
    _check(not main.owned_avatar_frames.has("dragon") and not main.owned_avatar_frames.has("bronze"), "playing never unlocks premium or coin frames")
    _fresh()
    main.home()
    await _frames(2)

func _old_save() -> void:
    var lost: Array = []
    for id in OLD_FRAMES:
        _fresh()
        for owned in OLD_FRAMES:
            main.owned_avatar_frames[owned] = true
        main.equipped_avatar_frame = id
        main.coins = 321
        main._save()
        var again = await _new_main()
        if again.equipped_avatar_frame != id or again.owned_avatar_frames.size() != OLD_FRAMES.size() or again.coins != 321:
            lost.append(id)
        again.queue_free()
        await _frames(2)
    _check(lost.is_empty(), "players keep the frames they have, and the one they use: %s" % [lost])
