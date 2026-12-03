extends SceneTree
# Phase 70: every victory effect is drawn and plays after a win, and they're in the Shop with previews.
# It also draws every effect at many moments, because a shape that crosses itself isn't drawn.
# Every check runs, so one failure does not hide the others.
# Run through RUN_TESTS.bat (sandboxed user data).
const Main = preload("res://scripts/main.gd")
const Economy = preload("res://scripts/economy.gd")
const ART := "res://scripts/effect_art.gd"
const OLD_EFFECTS := ["classic", "starlight", "ocean", "hearts"]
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

# Every effect on the page, or on the screen.
func _drawn(node: Node) -> Array:
    return node.find_children("*", "Control", true, false).filter(func(c): return not c.is_queued_for_deletion() and c.get_script() != null and c.get_script().resource_path == ART)

func _moving(node: Node) -> int:
    return _drawn(node).filter(func(effect): return effect.is_processing()).size()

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
    if not directory.contains("phase_70_sandbox"):
        print("QA_FAIL not an isolated user-data directory; refusing to run")
        quit(2)
        return
    root.size = Vector2i(720, 1280)
    main = await _new_main()
    main.purchase_ledger = []
    main.ad_state = {}
    _catalog()
    var ready: bool = ResourceLoader.exists(ART)
    _check(ready, "victory effects are drawn, not pictures")
    if ready:
        _art()
        await _after_a_win()
        await _shop()
        await _preview()
        await _drawing()
    await _earned()
    await _old_save()
    main.queue_free()
    await _frames(4)
    print("PHASE_70_TEST failures=%d" % failures)
    quit(1 if failures > 0 else 0)

func _catalog() -> void:
    var types := {"money": 0, "coins": 0, "earned": 0, "free": 0}
    var ids: Array = []
    var descriptions := {}
    var coin_total := 0
    for item in main.SHOP_EFFECTS:
        types[Economy.unlock_type(item)] += 1
        ids.append(str(item["id"]))
        descriptions[str(item["description"])] = true
        if Economy.unlock_type(item) == "coins":
            coin_total += int(item["price"])
    _check(ids.size() == 20, "there are %d victory effects (69.0: 4)" % ids.size())
    _check(types == {"money": 7, "coins": 6, "earned": 6, "free": 1} and coin_total == 3450, "effects to buy with money, buy with coins and earn: %s, %d coins" % [types, coin_total])
    _check(descriptions.size() == ids.size() and not descriptions.has(""), "every effect has its own description")
    _check(OLD_EFFECTS.all(func(id): return ids.has(id)), "every earlier effect is still here")
    _check(int(Economy.find_item("effect", "starlight")["price"]) == 450 and int(Economy.find_item("effect", "ocean")["levels_cleared_required"]) == 60 and str(Economy.find_item("effect", "hearts")["product"]) == "look_hearts_effect" and str(main.MonetizationRules.find("look_hearts_effect")["mock_price"]) == "$1.99", "the earlier ones cost the same, or have the same goal")
    var wrong: Array = []
    for item in main.SHOP_EFFECTS:
        for pair in [["levels_cleared_required", Economy.LEVEL_MILESTONES], ["achievement_claims_required", Economy.ACHIEVEMENT_MILESTONES]]:
            if int(item.get(pair[0], 0)) > 0 and not pair[1].has(int(item[pair[0]])):
                wrong.append(str(item["id"]) + " goal")
        if Economy.unlock_type(item) != "money":
            continue
        var product: Dictionary = main.MonetizationRules.find(str(item["product"]))
        if product.is_empty() or product["unlocks"] != [{"kind": "effect", "id": item["id"]}]:
            wrong.append(item["id"])
    _check(wrong.is_empty(), "every premium effect has its own product, and goals use the milestones: %s" % [wrong])

func _art() -> void:
    var art = load(ART)
    var missing: Array = main.SHOP_EFFECTS.map(func(item): return str(item["id"])).filter(func(id): return not art.KINDS.has(id))
    _check(missing.is_empty() and art.KINDS.size() == main.SHOP_EFFECTS.size(), "every effect is drawn: %s" % [missing])
    var unknown: Control = art.make("not_an_effect")
    _check(unknown.id == "classic", "an unknown effect shows Classic Confetti")
    unknown.free()

func _after_a_win() -> void:
    main.owned_effects["fireworks"] = true
    main.equipped_effect = "fireworks"
    main.reduce_motion = false
    main._results_page("dice", 500, 5, true, 20, 3, 4, 1, true)
    await _frames(6)
    var shown: Array = _drawn(main)
    var effect: Control = shown[0] if shown.size() == 1 else null
    _check(effect != null and effect.id == "fireworks" and effect.get_global_rect().size == Vector2(720, 1280) and effect.mouse_filter == Control.MOUSE_FILTER_IGNORE and not effect.clip_contents, "after a win, your effect plays over the whole screen and never takes taps")
    var next: Button = main.content.find_child("NextButton", true, false)
    next.grab_focus()
    _check(effect != null and effect.get_parent() == main and main.content.find_child("VictoryEffect", true, false) == null, "it's over the page, not part of it, so it never moves the buttons")
    if effect != null:
        effect.started -= 3.0
        await _frames(4)
        _check(is_instance_valid(effect) and not effect.is_queued_for_deletion() and effect.modulate.a < 1.0, "it fades out at the end")
        effect.started -= 2.0
        await _frames(4)
        _check(not is_instance_valid(effect) or effect.is_queued_for_deletion(), "then it goes away by itself")
    main._results_page("dice", 100, 1, false, 10, 0, 4, 500, false)
    await _frames(4)
    _check(_drawn(main).is_empty(), "nothing plays after a level that isn't cleared")
    main.reduce_motion = true
    main._results_page("dice", 500, 5, true, 20, 3, 4, 1, true)
    await _frames(4)
    var after_win: int = _drawn(main).size()
    main._open_shop_category("effects")
    await _frames(4)
    var in_shop: int = _drawn(main.content).size()
    var moving: int = _moving(main.content)
    _check(after_win == 0 and in_shop == main.SHOP_EFFECTS.size() and moving == 0, "with Reduce Motion on, nothing plays after a win, and the Shop shows still pictures (%d, %d, %d)" % [after_win, in_shop, moving])
    main.reduce_motion = false

func _fresh() -> void:
    main.purchase_ledger = []
    main.owned_effects = {"classic": true}
    main.equipped_effect = "classic"
    main.custom_player_name = LONG_NAME
    main.coins = 1000
    main.level = 1
    main.level_wins = {}
    main.game_achievement_claimed = {}
    main.game_stat_cache = {}
    main.billing.store.mode = "ok"

func _shop() -> void:
    _fresh()
    main._open_shop_category("effects")
    await _frames(SETTLE)
    var problems: Array = []
    for item in main.SHOP_EFFECTS:
        var id: String = str(item["id"])
        var button := _find("PreviewEffect_" + id)
        if (button != null) == (id == "classic"):
            problems.append(id + " button")
        elif button != null and button.size.y < 62.0:
            problems.append(id + " is hard to tap")
    var shown: Array = _drawn(main.content)
    _check(problems.is_empty() and shown.size() == main.SHOP_EFFECTS.size() and shown.all(func(effect): return effect.size.y >= 200.0 and effect.size.x >= 290.0), "the Shop shows every effect, with Preview on all but the equipped one: %s" % [problems])
    _check(_text().contains("PREMIUM EFFECTS") and _text().contains("COIN EFFECTS") and _text().contains("EFFECTS TO EARN"), "they're grouped by how to get them")
    _check(_moving(main.content) == 20, "they all play there (%d)" % _moving(main.content))
    var wide: Array = []
    for button in main.content.find_children("*", "Button", true, false):
        var font: Font = button.get_theme_font("font")
        var text_wide: float = font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, button.get_theme_font_size("font_size")).x
        if button.get_global_rect().end.x > 705.0 or text_wide > button.size.x - 8.0:
            wide.append(button.text)
    _check(wide.is_empty(), "the seven Shop tabs and all other buttons fit: %s" % [wide])
    for node in main.content.find_children("*", "Button", true, false):
        if node.text == "BUY FOR 250 COINS":
            main.lobby_scroll.scroll_vertical = int(node.global_position.y - main.content.global_position.y) - 500
            await _frames(2)
            var place: int = _place()
            node.pressed.emit()
            await _frames(SETTLE)
            _check(place > 0 and main.owned_effects.has("balloons") and main.equipped_effect == "balloons" and main.coins == 750 and main.current_tab == "shop" and absi(_place() - place) <= 1, "buying one there equips it and keeps your place (%d -> %d)" % [place, _place()])
            break
    main.shop_filter = "OWNED"
    main.shop()
    await _frames(3)
    _check(_drawn(main.content).size() == 2, "the Owned filter shows the free one and the new one (%d)" % _drawn(main.content).size())
    main.shop_filter = "ALL"
    main._open_shop_category("store")
    await _frames(SETTLE)
    var missing: Array = []
    for item in main.SHOP_EFFECTS:
        if Economy.unlock_type(item) == "money" and _find("PreviewEffect_" + str(item["id"])) == null:
            missing.append(item["id"])
    _check(missing.is_empty() and _text().contains("PREMIUM VICTORY EFFECTS") and _drawn(main.content).size() == 7, "the store has its own section for premium effects, all with Preview: %s" % [missing])

func _preview() -> void:
    _fresh()
    for pair in [["effects", "Shop"], ["effects", "Back"], ["store", "Shop"], ["store", "Back"]]:
        main._open_shop_category(pair[0])
        await _frames(SETTLE)
        var button := _find("PreviewEffect_dragon")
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
    main.effect_preview_page("dragon")
    await _frames(SETTLE)
    var big: Control = main.content.find_child("PreviewEffectBig", true, false)
    var shown: Array = _drawn(main.content)
    _check(big != null and big.size.y >= 400.0 and shown.size() == 1 and shown[0].id == "dragon" and big.find_child("*", true, false) != null and big.find_children("*", "Control", true, false).any(func(c): return c.get_script() != null and c.get_script().resource_path.ends_with("avatar_art.gd") and c.mood == "happy"), "Preview plays the effect over a sample win, with your avatar")
    var bottom: float = main.lobby_scroll.get_global_rect().end.y
    _check(_find("PreviewAction").text.contains("$2.99") and _find("PreviewBack").get_global_rect().end.y <= bottom, "its price and Back can be seen without scrolling (%d of %d)" % [int(_find("PreviewBack").get_global_rect().end.y), int(bottom)])
    var small: Array = []
    for label in main.content.find_children("*", "Label", true, false):
        if label.get_theme_font_size("font_size") < 22:
            small.append(label.text)
    _check(small.is_empty(), "the preview page has no small text: %s" % [small])
    main._save()
    var again = await _new_main()
    _check(again.equipped_effect == "classic" and not again.owned_effects.has("dragon") and main.purchase_ledger.is_empty(), "a preview never unlocks, equips or saves anything")
    again.queue_free()
    await _frames(2)
    main.effect_preview_page("snow")
    await _frames(3)
    _find("PreviewAction").pressed.emit()
    await _frames(SETTLE)
    _check(main.owned_effects.has("snow") and main.equipped_effect == "snow" and main.coins == 400, "a coin effect can be bought from its preview")
    main.effect_preview_page("coins")
    await _frames(3)
    _find("PreviewAction").pressed.emit()
    await _frames(SETTLE)
    _check(not main.owned_effects.has("coins") and main.coins == 400, "it still needs enough coins")
    main.effect_preview_page("classic")
    await _frames(3)
    _find("PreviewAction").pressed.emit()
    await _frames(SETTLE)
    _check(main.equipped_effect == "classic" and main.coins == 1000 - 600 - 0, "a free one can be equipped from its preview")
    main.effect_preview_page("supernova")
    await _frames(3)
    _check(_find("PreviewAction").disabled and _text().contains("0 / 200 ACHIEVEMENTS CLAIMED"), "an earned one can't be bought, and its goal is shown")
    for mode in ["cancel", "ok"]:
        main.billing.store.mode = mode
        main.effect_preview_page("dragon")
        await _frames(3)
        _find("PreviewAction").pressed.emit()
        await _frames(SETTLE)
        _check(main.owned_effects.has("dragon") == (mode == "ok") and main.coins == 400 and main.purchase_ledger.size() == (1 if mode == "ok" else 0), "a premium one is unlocked only if the purchase goes through (%s), and costs no coins" % mode)

# Draws every effect from start to finish, in four shapes.
# Draws every effect from start to finish, in four shapes.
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
    for id in art.KINDS:
        # A phone screen, a Shop card, the Store and a preview.
        for shape in [Vector2(720, 1280), Vector2(320, 220), Vector2(640, 220), Vector2(656, 470)]:
            var effect: Control = art.make(id, true)
            effect.size = shape
            root.add_child(effect)
            effect.set_process(false)
            counter.count = 0
            # The first moments, when shapes are tiny, are the hardest to draw.
            for n in range(48):
                effect.chosen_time = n * 0.1 if n < 36 else (n - 36) * 0.004
                effect._refresh()
                await process_frame
                drawn += 1
            if counter.count > 0:
                broken.append("%s %s" % [id, shape])
            effect.free()
    _check(drawn >= 3800 and broken.is_empty(), "every effect is drawn without errors at %d moments: %s" % [drawn, broken])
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
    _check(main.owned_effects.keys() == ["classic"], "a new player has only the free effect")
    var wrong: Array = []
    for item in main.SHOP_EFFECTS:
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
            var told: bool = main.cosmetic_earned_notice.contains("%s victory effect is yours. Find it in Shop > Effects." % item["name"])
            if main.owned_effects.has(id) != (short == 0) or told != (short == 0):
                wrong.append("%s, %d short" % [id, short])
    _check(wrong.is_empty(), "each earned effect comes exactly at its goal, and says where to find it: %s" % [wrong])
    _fresh()
    main.level = 60
    _clear_levels(150)
    _claim(200)
    main._grant_milestone_cosmetics()
    _check(main.owned_effects.size() == 7 and not main.owned_effects.has("dragon") and not main.owned_effects.has("balloons"), "playing never unlocks premium or coin effects (%d)" % main.owned_effects.size())
    _fresh()
    main.home()
    await _frames(2)

func _old_save() -> void:
    var lost: Array = []
    for id in OLD_EFFECTS:
        _fresh()
        main.level = 1
        for owned in OLD_EFFECTS:
            main.owned_effects[owned] = true
        main.equipped_effect = id
        main.coins = 321
        main._save()
        var again = await _new_main()
        if again.equipped_effect != id or again.owned_effects.size() != OLD_EFFECTS.size() or again.coins != 321 or again.custom_player_name != LONG_NAME:
            lost.append(id)
        again.queue_free()
        await _frames(2)
    _check(lost.is_empty(), "players keep the effects they have, the one they use and their name: %s" % [lost])
