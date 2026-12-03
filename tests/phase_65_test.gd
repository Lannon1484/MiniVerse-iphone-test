extends SceneTree
# Phase 65: new avatars that react and are shown in more places. Premium avatars move, and any avatar can be previewed.
# It also draws every moving avatar and theme at many moments, because a shape that crosses itself isn't drawn.
# Every check runs, so one failure does not hide the others.
# Run through RUN_TESTS.bat (sandboxed user data).
const Main = preload("res://scripts/main.gd")
const Economy = preload("res://scripts/economy.gd")
const ART := "res://scripts/avatar_art.gd"
const OLD_AVATARS := ["star", "fox", "cat", "slime", "robot"]
var failures := 0
var main


# Counts errors that Godot reports while drawing.
class ErrorCounter extends Logger:
    var count := 0

    func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String, _editor: bool, type: int, _trace: Array) -> void:
        if type != ERROR_TYPE_WARNING:
            count += 1


class Stage extends Control:
    var scene
    var moment := 0.0

    func _draw() -> void:
        if scene != null:
            scene.draw_motion(self, moment)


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

func _new_main():
    var fresh = Main.new()
    fresh.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(fresh)
    await _frames(4)
    fresh.sound_enabled = false
    return fresh

# Every drawn avatar on the page.
func _avatars(node: Node) -> Array:
    return node.find_children("*", "Control", true, false).filter(func(c): return not c.is_queued_for_deletion() and c.get_script() != null and c.get_script().resource_path == ART)

func _moving(node: Node) -> int:
    return _avatars(node).filter(func(avatar): return avatar.is_processing()).size()

func _header() -> Button:
    for node in main.find_children("HeaderAvatar*", "Button", true, false):
        if not node.is_queued_for_deletion():
            return node
    return null

func _text() -> String:
    var out := ""
    for node in main.content.find_children("*", "Label", true, false) + main.content.find_children("*", "Button", true, false):
        out += str(node.text) + "|"
    return out

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not directory.contains("phase_65_sandbox"):
        print("QA_FAIL not an isolated user-data directory; refusing to run")
        quit(2)
        return
    root.size = Vector2i(720, 1280)
    main = await _new_main()
    _catalog()
    var ready: bool = ResourceLoader.exists(ART)
    _check(ready, "avatars are drawn, so they can have moods and move")
    if ready:
        _art()
        await _places()
        await _results()
        await _preview()
        await _drawing()
    await _earned()
    await _old_save()
    main.queue_free()
    await _frames(4)
    print("PHASE_65_TEST failures=%d" % failures)
    quit(1 if failures > 0 else 0)

func _catalog() -> void:
    var types := {"money": 0, "coins": 0, "earned": 0, "free": 0}
    var ids: Array = []
    var blank: Array = []
    for item in main.SHOP_AVATARS:
        types[Economy.unlock_type(item)] += 1
        ids.append(str(item["id"]))
        if str(item.get("description", "")) == "":
            blank.append(item["id"])
    _check(ids.size() >= 20, "there are %d avatars (64.0: 5)" % ids.size())
    _check(types["money"] >= 7 and types["coins"] >= 6 and types["earned"] >= 6, "avatars to buy with money, buy with coins and earn: %s" % [types])
    _check(blank.is_empty(), "every avatar has a description: %s" % [blank])
    _check(OLD_AVATARS.all(func(id): return ids.has(id)) and not main.MonetizationRules.find("look_robot_avatar").is_empty(), "every earlier avatar is still here, and the robot keeps its product id")

func _art() -> void:
    var art = load(ART)
    var wrong: Array = []
    for item in main.SHOP_AVATARS:
        var id: String = str(item["id"])
        if not art.LOOKS.has(id):
            wrong.append(id + " has no look")
            continue
        var living: bool = bool(art.LOOKS[id]["living"])
        var avatar: Control = art.make(id, 100, true)
        if not avatar.has_method("_" + id):
            wrong.append(id + " is not drawn")
        if avatar.moving != living:
            wrong.append(id + " moves at the wrong time")
        avatar.free()
        if Economy.unlock_type(item) == "money" and not living:
            wrong.append(id + " is premium but does not move")
        if Economy.unlock_type(item) == "coins" and living:
            wrong.append(id + " costs coins but moves")
        if str(item["description"]).contains("Moves:") != living:
            wrong.append(id + " has the wrong description")
    _check(wrong.is_empty() and art.LOOKS.size() == main.SHOP_AVATARS.size(), "every avatar is drawn, and only the right ones move: %s" % [wrong])
    var unknown: Control = art.make("not_an_avatar", 100, false, "not_a_mood")
    _check(unknown.id == "star" and unknown.mood == "calm", "an unknown avatar or mood still shows something")
    unknown.free()

func _places() -> void:
    main.owned_avatars["dragon"] = true
    main.equipped_avatar = "dragon"
    main.reduce_motion = false
    var missing: Array = []
    for page in ["home", "games", "earn", "shop", "profile", "settings"]:
        match page:
            "home": main.home()
            "games": main.library()
            "earn": main._rewards_hub()
            "shop": main._open_shop_category("home")
            "profile": main._open_profile_section("overview")
            "settings": main._settings_page("general")
        await _frames(4)
        var header := _header()
        if header == null or _avatars(header).size() != 1 or _avatars(header)[0].id != "dragon":
            missing.append(page)
        elif header.size.x < 88.0 or header.size.y < 80.0 or header.mouse_filter == Control.MOUSE_FILTER_IGNORE or header.get_global_rect().end.x > 720.0 or header.get_global_rect().end.y > main.lobby_scroll.global_position.y + 1.0:
            missing.append("%s: %s" % [page, header.get_global_rect()])
    _check(missing.is_empty(), "the avatar is at the top of every page, fits there and is easy to tap: %s" % [missing])
    # A large number of coins must not push it off the screen.
    main.coins = 9999999
    main.home()
    await _frames(4)
    _check(_header().get_global_rect().end.x <= 705.0, "it still fits with a lot of coins (ends at %d)" % int(_header().get_global_rect().end.x))
    main.coins = 500
    main.home()
    await _frames(4)
    var biggest := 0.0
    for avatar in _avatars(main.content):
        biggest = maxf(biggest, avatar.size.x)
    _check(biggest >= 110.0, "the avatar on Home is bigger (%d, was 62)" % int(biggest))
    _check(_moving(main) == 2, "a premium avatar moves at the top and on Home (%d)" % _moving(main))
    _header().pressed.emit()
    await _frames(4)
    _check(main.current_tab == "profile", "tapping it opens Profile")
    biggest = 0.0
    for avatar in _avatars(main.content):
        biggest = maxf(biggest, avatar.size.x)
    _check(biggest >= 120.0, "the avatar on Profile is bigger (%d, was 84)" % int(biggest))
    main.reduce_motion = true
    var still_moving: Array = []
    for page in ["home", "avatars", "store", "preview"]:
        match page:
            "home": main.home()
            "preview": main.avatar_preview_page("unicorn")
            _: main._open_shop_category(page)
        await _frames(3)
        if _moving(main) > 0:
            still_moving.append(page)
    _check(still_moving.is_empty(), "nothing moves with Reduce Motion on: %s" % [still_moving])
    main.reduce_motion = false
    main.seen_tutorials["lights"] = true
    main.launch("lights")
    await _frames(5)
    _check(_header() != null and _header().mouse_filter == Control.MOUSE_FILTER_IGNORE and _moving(main) == 0, "in games it stays still and can't be tapped")
    var catching: Array = []
    main.home()
    await _frames(3)
    for avatar in _avatars(main):
        if avatar.mouse_filter != Control.MOUSE_FILTER_IGNORE:
            catching.append(avatar.id)
    _check(catching.is_empty(), "avatars never take taps: %s" % [catching])

func _results() -> void:
    for pair in [[true, "happy"], [false, "sad"]]:
        main._results_page("dice", 500, 5, false, 20, 2 if pair[0] else 0, 4, 1, pair[0])
        await _frames(4)
        var shown: Control = main.content.find_child("ResultAvatar", true, false)
        var mood: String = _avatars(shown)[0].mood if shown != null and _avatars(shown).size() == 1 else "none"
        _check(mood == pair[1] and shown.size.x >= 120.0, "the avatar looks %s when a level is %s (%s)" % [pair[1], "cleared" if pair[0] else "not cleared", mood])
    var stars: Control = main.content.find_child("ResultStars", true, false)
    var avatar: Control = main.content.find_child("ResultAvatar", true, false)
    _check(stars.get_child_count() == 3 and not stars.get_global_rect().intersects(avatar.get_global_rect()) and stars.get_global_rect().end.x <= 700.0, "the stars fit beside it")
    main._results_page("dice", 500, 5, true, 20, 3, 4, 1, true)
    await _frames(50)
    var next: Button = main.content.find_child("NextButton", true, false)
    _check(next.get_global_rect().end.y < main.lobby_scroll.get_global_rect().end.y, "Next Level can still be seen without scrolling (ends at %d of %d)" % [int(next.get_global_rect().end.y), int(main.lobby_scroll.get_global_rect().end.y)])
    main.home()
    await _frames(2)

func _preview() -> void:
    main.purchase_ledger = []
    main.owned_avatars = {"star": true}
    main.equipped_avatar = "star"
    main.coins = 1000
    main.level = 1
    main.level_wins = {}
    main.game_stat_cache = {}
    main._open_shop_category("avatars")
    await _frames(4)
    var problems: Array = []
    for item in main.SHOP_AVATARS:
        var id: String = str(item["id"])
        var button: Button = main.content.find_child("PreviewAvatar_" + id, true, false)
        if (button != null) == (id == "star"):
            problems.append(id + " button")
        elif button != null and button.size.y < 62.0:
            problems.append(id + " is hard to tap")
    _check(problems.is_empty() and _avatars(main.content).size() == main.SHOP_AVATARS.size(), "the Shop shows every avatar, with Preview on all but the equipped one: %s" % [problems])
    var page := _text()
    _check(page.contains("PREMIUM AVATARS") and page.contains("COIN AVATARS") and page.contains("AVATARS TO EARN"), "avatars are grouped by how to get them")
    main.lobby_scroll.scroll_vertical = 700
    await _frames(2)
    main.content.find_child("PreviewAvatar_unicorn", true, false).pressed.emit()
    await _frames(4)
    var big: Control = main.content.find_child("PreviewAvatarBig", true, false)
    var moods: Array = _avatars(main.content).map(func(avatar): return avatar.mood)
    _check(big != null and big.size.x >= 260.0 and _avatars(big)[0].id == "unicorn" and moods.has("happy") and moods.has("sad"), "Preview shows the avatar large, with its moods: %s" % [moods])
    var small: Array = []
    for label in main.content.find_children("*", "Label", true, false):
        if label.get_theme_font_size("font_size") < 22:
            small.append(label.text)
    _check(small.is_empty(), "the preview page has no small text: %s" % [small])
    var action: Button = main.content.find_child("PreviewAction", true, false)
    _check(action.text.contains("$2.99") and action.size.y >= 72.0 and action.get_global_rect().end.y < main.lobby_scroll.get_global_rect().end.y, "its price button can be seen without scrolling (%s)" % action.text)
    _check(main.equipped_avatar == "star" and not main.owned_avatars.has("unicorn") and main.purchase_ledger.is_empty(), "previewing doesn't unlock or equip the avatar")
    main._save()
    var again = await _new_main()
    _check(again.equipped_avatar == "star" and not again.owned_avatars.has("unicorn"), "a preview is never saved")
    again.queue_free()
    await _frames(2)
    main.pinned_bar.find_child("PreviewBack", true, false).pressed.emit()   # 73.2: pinned under the header
    await _frames(8)
    _check(main.shop_category == "avatars" and main.lobby_scroll.scroll_vertical == 700, "Back returns to the same place in the shop (%d)" % main.lobby_scroll.scroll_vertical)
    main.avatar_preview_page("frog")
    await _frames(2)
    main.content.find_child("PreviewAction", true, false).pressed.emit()
    await _frames(3)
    _check(main.owned_avatars.has("frog") and main.equipped_avatar == "frog" and main.coins == 750, "a coin avatar can be bought from its preview")
    main.avatar_preview_page("axolotl")
    await _frames(2)
    main.content.find_child("PreviewAction", true, false).pressed.emit()
    await _frames(3)
    _check(not main.owned_avatars.has("axolotl") and main.coins == 750, "it still needs enough coins")
    main.avatar_preview_page("phoenix")
    await _frames(2)
    _check(main.content.find_child("PreviewAction", true, false).disabled and _text().contains("LEVEL 50"), "an earned avatar can't be bought, and its goal is shown")
    main.billing.store.mode = "cancel"
    main.avatar_preview_page("dragon")
    await _frames(2)
    main.content.find_child("PreviewAction", true, false).pressed.emit()
    await _frames(3)
    _check(not main.owned_avatars.has("dragon"), "a cancelled purchase unlocks nothing")
    main.billing.store.mode = "ok"
    main.avatar_preview_page("dragon")
    await _frames(2)
    main.content.find_child("PreviewAction", true, false).pressed.emit()
    await _frames(3)
    _check(main.owned_avatars.has("dragon") and main.coins == 750 and main.purchase_ledger.size() == 1, "a premium avatar can be bought from its preview, and costs no coins")
    main._open_shop_category("store")
    await _frames(3)
    var missing: Array = []
    for item in main.SHOP_AVATARS:
        if Economy.unlock_type(item) == "money" and main.content.find_child("PreviewAvatar_" + str(item["id"]), true, false) == null:
            missing.append(item["id"])
    _check(missing.is_empty() and _text().contains("PREMIUM AVATARS"), "the store has its own section for premium avatars, with Preview: %s" % [missing])

# Draws every avatar in every mood, and every theme. Moving ones are drawn at many moments.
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
        for mood in art.MOODS:
            var avatar: Control = art.make(id, 100, true, mood)
            avatar.size = Vector2(100, 100)
            root.add_child(avatar)
            avatar.set_process(false)
            counter.count = 0
            for n in range(150 if avatar.moving else 1):
                avatar.chosen_time = n * 0.197
                avatar.queue_redraw()
                await process_frame
                drawn += 1
            if counter.count > 0:
                broken.append("%s %s" % [id, mood])
            avatar.free()
    _check(drawn >= 3000 and broken.is_empty(), "avatars are drawn without errors at %d moments: %s" % [drawn, broken])
    var scenes = load("res://scripts/theme_scene.gd")
    broken = []
    drawn = 0
    for id in load("res://scripts/theme_looks.gd").LOOKS:
        for size in [Vector2(720, 1280), Vector2(660, 371)]:
            var scene: Control = scenes.make(id)
            scene.size = size
            root.add_child(scene)
            var stage := Stage.new()
            stage.scene = scene
            root.add_child(stage)
            counter.count = 0
            for n in range(150 if bool(scene.look["living"]) else 2):
                stage.moment = n * 0.197
                stage.queue_redraw()
                await process_frame
                drawn += 1
            if counter.count > 0:
                broken.append("%s %s" % [id, size])
            stage.free()
            scene.free()
    _check(drawn >= 2000 and broken.is_empty(), "themes are drawn without errors at %d moments: %s" % [drawn, broken])
    OS.remove_logger(counter)

func _earned() -> void:
    main.owned_avatars = {"star": true}
    main.level_wins = {}
    main.game_achievement_claimed = {}
    main.game_stat_cache = {}
    main.xp = 0
    main.level = 1
    main.last_rewarded_level = 1
    main._grant_milestone_cosmetics()
    _check(main.owned_avatars.size() == 1, "a new player has only Star Sprite")
    var late: Array = []
    for pair in [["knight", 10], ["wizard", 25], ["phoenix", 50]]:
        main.level = pair[1] - 1
        main._grant_milestone_cosmetics()
        if main.owned_avatars.has(pair[0]):
            late.append("%s came early" % pair[0])
        main.level = pair[1]
        main.cosmetic_earned_notice = ""
        main._grant_milestone_cosmetics()
        if not main.owned_avatars.has(pair[0]) or main.cosmetic_earned_notice == "":
            late.append(pair[0])
    _check(late.is_empty(), "levels 10, 25 and 50 each earn an avatar and say so: %s" % [late])
    for id in ["lights", "dice", "golf"]:
        for n in range(1, 51):
            main._set_level_stat(main.level_wins, id, str(n), 1)
    var claims := 0
    for game in main.GAMES:
        for tier in main.GAME_ACHIEVEMENT_TIERS:
            if claims < 75:
                main.game_achievement_claimed[str(game.id) + ":" + str(tier["id"])] = true
                claims += 1
    main.game_stat_cache = {}
    main._grant_milestone_cosmetics()
    _check(main.owned_avatars.has("slime") and main.owned_avatars.has("lion") and main.owned_avatars.has("golem"), "clearing levels and claiming achievements earns the other three")
    _check(not main.owned_avatars.has("dragon") and not main.owned_avatars.has("frog"), "playing never unlocks premium or coin avatars")
    main.level_wins = {}
    main.game_achievement_claimed = {}
    main.level = 1
    main.home()
    await _frames(2)

func _old_save() -> void:
    var lost: Array = []
    main.purchase_ledger = []
    for id in OLD_AVATARS:
        main.owned_avatars = {}
        for owned in OLD_AVATARS:
            main.owned_avatars[owned] = true
        main.equipped_avatar = id
        main.coins = 321
        main._save()
        var again = await _new_main()
        if again.equipped_avatar != id or again.owned_avatars.size() != OLD_AVATARS.size() or again.coins != 321:
            lost.append(id)
        again.queue_free()
        await _frames(2)
    _check(lost.is_empty(), "players keep the avatars they have, and the one they use: %s" % [lost])
