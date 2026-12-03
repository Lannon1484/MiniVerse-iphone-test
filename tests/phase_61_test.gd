extends SceneTree
# Phase 61: smaller rewards, and cosmetics split into real money, earned and coins.
# Uses the real screens and buttons. Every check runs, so one failure does not hide the others.
# Run through RUN_TESTS.bat (sandboxed user data).
const Main = preload("res://scripts/main.gd")
const Difficulty = preload("res://scripts/difficulty.gd")
const LevelData = preload("res://scripts/level_data.gd")
const Rules = preload("res://scripts/monetization_rules.gd")
const KINDS := ["theme", "avatar", "effect", "frame", "name_style", "decoration", "banner", "background"]
var failures := 0
var main

# A store that answers later, like a real one.
class LateStore extends RefCounted:
    var waiting: Array = []
    func name() -> String:
        return "LATE"
    func price_text(product: Dictionary) -> String:
        return "TEST " + str(product.get("mock_price", ""))
    func purchase(id: String, done: Callable) -> void:
        waiting.append([id, done])
    func restore(_done: Callable) -> void:
        pass

func _initialize() -> void:
    # 73.0: this test starts games that are for sale, so it owns every game.
    load("res://scripts/main.gd").every_game_owned = true
    create_timer(120.0).timeout.connect(_watchdog)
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
    var m = Main.new()
    m.sound_enabled = false
    root.add_child(m)
    m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    await _frames(5)
    m.sound_enabled = false
    for game in m.GAMES:
        m.seen_tutorials[game.id] = true
    return m

func _catalog(kind: String) -> Array:
    match kind:
        "theme": return main.SHOP_THEMES
        "avatar": return main.SHOP_AVATARS
        "effect": return main.SHOP_EFFECTS
        "frame": return main.AVATAR_FRAMES
        "name_style": return main.NAME_STYLES
        "decoration": return main.BANNER_DECORATIONS
        "banner": return main.PROFILE_BANNERS
    return main.MENU_BACKGROUNDS

func _owned(kind: String) -> Dictionary:
    match kind:
        "theme": return main.owned_themes
        "avatar": return main.owned_avatars
        "effect": return main.owned_effects
        "frame": return main.owned_avatar_frames
        "name_style": return main.owned_name_styles
        "decoration": return main.owned_banner_decorations
        "banner": return main.owned_banners
    return main.owned_backgrounds

# The same call that each page's button makes.
func _choose(kind: String, id: String) -> void:
    match kind:
        "theme": main._shop_purchase(id)
        "avatar": main._avatar_purchase(id)
        "effect": main._effect_purchase(id)
        "frame": main._frame_select(id)
        "name_style": main._choose_name_style(id)
        "decoration": main._choose_banner_decoration(id)
        "banner": main._equip_banner(id)
        "background": main._equip_background(id)

func _equipped(kind: String) -> String:
    match kind:
        "theme": return main.equipped_theme
        "avatar": return main.equipped_avatar
        "effect": return main.equipped_effect
        "frame": return main.equipped_avatar_frame
        "name_style": return main.equipped_name_style
        "decoration": return main.equipped_banner_decoration
        "banner": return main.equipped_banner
    return main.equipped_background

func _open_page(kind: String) -> void:
    match kind:
        "theme", "avatar", "effect": main._open_shop_category(kind + "s")
        "frame": main._open_profile_section("frames")
        "name_style": main._open_profile_section("name_styles")
        "decoration": main._open_profile_section("decorations")
        "banner": main._open_profile_section("banners")
        "background": main._settings_page("backgrounds")

func _type(item: Dictionary) -> String:
    if item.has("product"):
        return "money"
    if int(item.get("level_required", 0)) + int(item.get("levels_cleared_required", 0)) + int(item.get("achievement_claims_required", 0)) > 0:
        return "earned"
    return "coins" if int(item.get("price", 0)) > 0 else "free"

func _text() -> String:
    var out := ""
    for node in main.content.find_children("*", "Label", true, false):
        out += (node as Label).text + "|"
    for node in main.content.find_children("*", "Button", true, false):
        out += (node as Button).text + "|"
    return out

func _wipe_owned() -> void:
    main.purchase_ledger = []
    for kind in KINDS:
        _owned(kind).clear()
    main.owned_themes["classic"] = true
    main.owned_avatars["star"] = true
    main.owned_effects["classic"] = true
    main.owned_avatar_frames["classic"] = true
    main.billing.store.owned = []
    main.billing.store.mode = "ok"
    main.equipped_theme = "classic"
    main.equipped_avatar = "star"
    main.equipped_effect = "classic"
    main.equipped_avatar_frame = "classic"
    main.equipped_name_style = "classic"
    main.equipped_banner_decoration = "sparkles"
    main.equipped_banner = "starlight"
    main.equipped_background = "midnight"

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not directory.contains("phase_61_sandbox"):
        print("QA_FAIL not an isolated user-data directory; refusing to run")
        quit(2)
        return
    main = await _new_main()
    _rewards()
    await _round_rewards()
    _groups()
    _packs()
    await _money_items()
    await _late_purchase()
    await _keep_what_you_have()
    await _earned_items()
    await _erase_keeps_purchases()
    await _achievement_looks_stay_equipped()
    await _name_previews()
    main.queue_free()
    await _frames(6)
    if failures > 0:
        print("QA_RESULT=FAIL %d checks failed" % failures)
        quit(2)
    else:
        print("QA_RESULT=PASS phase 61 checks")
        quit(0)

# One very active day: 10 new levels, every daily goal, and a seventh of the weekly goals and login calendar.
func _rewards() -> void:
    var clears := 0.0
    for game in main.GAMES:
        for level in range(1, 51):
            clears += LevelData.first_clear_coins(str(game.id), level)
    var missions := 0
    for mission in main._mission_definitions():
        missions += int(mission["coins"])
    var weekly := 0
    for challenge in main._weekly_definitions():
        weekly += int(challenge["coins"])
    var login := 0
    for amount in main.EarnRules.LOGIN_COINS:
        login += int(amount)
    var day: float = clears / 250.0 + missions + int(main._daily_bonus_definition()["coins"]) + main.DAILY_FEATURE_COINS + (weekly + login) / 7.0
    _check(day <= 130.0, "first clears, daily, weekly and login rewards stay small: %.0f coins for a very active day (60.0: about 1,200)" % day)
    main.mission_day = main._mission_today()
    main.challenge_streak = 30
    main.challenge_streak_last_day = Time.get_date_string_from_unix_time(Time.get_unix_time_from_datetime_string(main.mission_day + "T12:00:00") - 86400.0)
    for mission in main._mission_definitions():
        main.mission_claimed[str(mission["id"])] = true
    main.coins = 0
    main._challenge_streak_reward()
    _check(main.coins > 0 and main.coins <= 15, "a 31-day streak pays %d coins (60.0: 175)" % main.coins)
    main.mission_claimed = {}
    main.coins = 0
    main.xp = main._xp_for_level(10)
    main.last_rewarded_level = 9
    main._apply_level_rewards()
    _check(main.coins > 0 and main.coins <= 20, "reaching level 10 pays %d coins (60.0: 70)" % main.coins)
    main.xp = 0
    main.level = 1
    main.last_rewarded_level = 1
    var once: int = 0
    for tier in main.GAME_ACHIEVEMENT_TIERS:
        once += int(tier["coins"])
    for tier in main.MASTERY_TIERS:
        once += int(tier["coins"])
    _check(once > 0 and once <= 90, "all achievements and mastery ranks in one game pay %d coins (60.0: 830)" % once)
    _check(Rules.FREE_COINS_AD * Rules.AD_DAILY_CAP <= 60, "free-coin ads pay at most %d coins a day (60.0: 400)" % (Rules.FREE_COINS_AD * Rules.AD_DAILY_CAP))

# Coins and XP from one finished round, without one-time bonuses.
func _pay(id: String, win: bool, score: int) -> Array:
    main.xp = 0
    main.level = 1
    main.last_rewarded_level = 99
    for achievement in main.ACHIEVEMENT_INFO:
        main.achievement_claimed[str(achievement["id"])] = true
    main.discovery_rewards_claimed[id] = true
    main.game_play_counts[id] = 1000
    for rounds in [5, 15, 30, 60]:
        main.replay_milestones_claimed["%s:%d" % [id, rounds]] = true
    main.coins = 0
    main._finished(id, score, {"completed": win})
    await _frames(2)
    return [main.coins, main.xp]

func _round_rewards() -> void:
    var id := "lights"
    Difficulty.reset_game(id)
    main.level_wins.erase(id)
    main.level_stars.erase(id)
    var lost: Array = await _pay(id, false, 5000)
    _check(Difficulty.level(id) == 1 and lost[0] >= 1 and lost[0] <= 2, "an unfinished level pays %d coins" % lost[0])
    var first: Array = await _pay(id, true, 5000)
    _check(first[0] <= 20 and first[0] >= 5 and Difficulty.level(id) == 2, "a first clear with a high score pays %d coins (60.0: 92)" % first[0])
    Difficulty.set_retry_level(id, 1)
    var replay: Array = await _pay(id, true, 5000)
    _check(replay[0] == 1, "replaying a cleared level pays 1 coin, whatever the score (paid %d)" % replay[0])
    _check(replay[1] > 0 and replay[1] * 4 <= first[1] and lost[1] < first[1], "a replay gives much less XP (%d) than a first clear (%d)" % [replay[1], first[1]])
    _check(_text().contains("cleared before"), "the results screen says why a replay pays less")
    Difficulty.set_retry_level(id, 1)
    var failed_replay: Array = await _pay(id, false, 5000)
    _check(failed_replay[0] == 1 and failed_replay[1] <= replay[1], "losing a replay never pays more than winning it")
    Difficulty.clear_retry_level(id)
    var milestones := 0
    main.coins = 0
    main.replay_milestones_claimed = {}
    main.game_play_counts["pipes"] = 59
    main.level_wins["pipes"] = {"1": 1}
    main._finished("pipes", 10, {"completed": true})
    milestones = main.coins
    _check(milestones <= 45, "all four replay milestones together pay little (%d coins with the round; 60.0: 330)" % milestones)
    main.home()
    await _frames(2)

func _groups() -> void:
    var missing: Array = []
    var mixed: Array = []
    var totals := {"money": 0, "earned": 0, "coins": 0, "free": 0}
    var coin_cost := 0
    for kind in KINDS:
        for item in _catalog(kind):
            var type: String = _type(item)
            totals[type] += 1
            if type == "coins":
                coin_cost += int(item["price"])
            elif int(item.get("price", 0)) > 0:
                mixed.append("%s %s" % [kind, item["id"]])
            if str(item["description"] if item.has("description") else "").contains("coins"):
                mixed.append("%s %s text" % [kind, item["id"]])
            if type != "money":
                continue
            var product: Dictionary = Rules.find(str(item["product"]))
            var listed := false
            for look in product.get("unlocks", []):
                listed = listed or (str(look["kind"]) == kind and str(look["id"]) == str(item["id"]))
            if not listed or str(product.get("kind", "")) != "non_consumable" or str(product.get("mock_price", "")) == "":
                missing.append("%s %s" % [kind, item["id"]])
    _check(totals["money"] >= 8 and totals["earned"] >= 20 and totals["coins"] >= 10, "three groups of cosmetics: %s" % [totals])
    _check(missing.is_empty(), "every real-money item has a one-time, restorable product with a price: %s" % [missing])
    _check(mixed.is_empty(), "no item has two unlock types, and no description repeats a price: %s" % [mixed])
    var dangling: Array = []
    for product in Rules.PRODUCTS:
        for look in product.get("unlocks", []):
            if str(look["kind"]) == "game":
                continue   # 73.0: game packs unlock games, not cosmetics
            var found := false
            for item in _catalog(str(look["kind"])):
                found = found or (str(item["id"]) == str(look["id"]) and str(item.get("product", "")) == str(product["id"]))
            if not found:
                dangling.append(look)
    _check(dangling.is_empty(), "every product unlocks real-money items only: %s" % [dangling])
    var largest := 0
    for product in Rules.PRODUCTS:
        if str(product["kind"]) == "consumable":
            largest = maxi(largest, int(product["coins"]))
    _check(coin_cost >= largest, "coin items cost %d in total, so even the largest pack (%d) can be spent" % [coin_cost, largest])
    var free_count := 0
    for kind in ["theme", "avatar", "frame", "effect"]:
        for item in _catalog(kind):
            if _type(item) != "money":
                free_count += 1
    for milestone in main.COSMETIC_REWARD_MILESTONES:
        free_count = free_count if int(milestone["count"]) <= free_count else -1
    _check(free_count > 0, "every collection reward can be reached without paying")

func _packs() -> void:
    var last := 0.0
    var rising := true
    var first := 0.0
    var claims: Array = []
    for product in Rules.PRODUCTS:
        if str(product["kind"]) != "consumable":
            continue
        var value: float = int(product["coins"]) / str(product["mock_price"]).trim_prefix("$").to_float()
        if first == 0.0:
            first = value
        rising = rising and value > last
        last = value
        var blurb: String = str(product["blurb"])
        if blurb.contains("%"):
            var claimed: float = blurb.substr(0, blurb.find("%")).get_slice(" ", blurb.substr(0, blurb.find("%")).get_slice_count(" ") - 1).to_float()
            if absf(claimed - (value / first - 1.0) * 100.0) > 1.0:
                claims.append("%s: %s" % [product["id"], blurb])
        if blurb.contains("popular"):
            claims.append("%s: no sales data for this claim" % product["id"])
    _check(rising, "bigger coin packs give more coins per dollar")
    _check(claims.is_empty(), "coin pack descriptions are true: %s" % [claims])

func _money_items() -> void:
    var bought_with_coins: Array = []
    var wrong_page: Array = []
    var not_unlocked: Array = []
    var count := 0
    for kind in KINDS:
        for item in _catalog(kind):
            if _type(item) != "money":
                continue
            count += 1
            var id: String = str(item["id"])
            var product: Dictionary = Rules.find(str(item["product"]))
            _wipe_owned()
            main.coins = 99999
            main.billing.store.mode = "cancel"
            _choose(kind, id)
            await _frames(2)
            if main.coins != 99999 or _owned(kind).has(id) or _equipped(kind) == id:
                bought_with_coins.append("%s %s" % [kind, id])
            _open_page(kind)
            await _frames(2)
            var page := _text()
            var bundle: bool = (product["unlocks"] as Array).size() > 1
            if not page.contains("SUPPORTER PACK" if bundle else str(product["mock_price"])):
                wrong_page.append("%s %s" % [kind, id])
            main.billing.store.mode = "ok"
            if bundle:
                main._store_buy(str(product["id"]))
            else:
                _choose(kind, id)
            await _frames(2)
            _choose(kind, id)
            await _frames(2)
            if not _owned(kind).has(id) or _equipped(kind) != id or main.coins != 99999 + int(product["coins"]) or main.purchase_ledger.size() != 1:
                not_unlocked.append("%s %s" % [kind, id])
            # A new phone: nothing saved except what the store says was bought.
            var bought: Array = main.billing.store.owned.duplicate()
            _wipe_owned()
            main.billing.store.owned = bought
            main.coins = 5
            main._restore_purchases()
            await _frames(2)
            if not _owned(kind).has(id) or main.coins != 5:
                not_unlocked.append("%s %s restore" % [kind, id])
    _check(count >= 8 and bought_with_coins.is_empty(), "coins can never buy a real-money item: %s" % [bought_with_coins])
    _check(count >= 8 and wrong_page.is_empty(), "every page shows the real price, or which pack the item is in: %s" % [wrong_page])
    _check(count >= 8 and not_unlocked.is_empty(), "buying unlocks each item once, it can be equipped, and Restore brings it back without coins: %s" % [not_unlocked])
    # The store lists every product, and refuses to sell something the player has.
    # 74.0: the Store is four pages. Every product is on one of them.
    _wipe_owned()
    var unlisted: Array = Rules.PRODUCTS.map(func(product): return str(product["id"]))
    for page in ["store_games", "store", "store_coins", "store_pass"]:
        main._open_shop_category(page)
        await _frames(2)
        for product in Rules.PRODUCTS:
            var button: Button = main.find_child("Buy_" + str(product["id"]), true, false)
            if button != null and button.text.contains(str(product["mock_price"])) and button.size.y >= 52.0:
                unlisted.erase(str(product["id"]))
    main._open_shop_category("store")
    await _frames(2)
    _check(unlisted.is_empty(), "the store lists every product with its price: %s" % [unlisted])
    var charged: Array = []
    for kind in KINDS:
        for item in _catalog(kind):
            if _type(item) != "money" or (Rules.find(str(item["product"]))["unlocks"] as Array).size() > 1:
                continue
            _wipe_owned()
            _owned(kind)[str(item["id"])] = true
            main._store_buy(str(item["product"]))
            await _frames(2)
            if not main.purchase_ledger.is_empty():
                charged.append(item["id"])
            main._open_shop_category("store")
            await _frames(2)
            var button: Button = main.find_child("Buy_" + str(item["product"]), true, false)
            if button == null or not button.disabled:
                charged.append(str(item["id"]) + " button")
    _check(count >= 8 and charged.is_empty(), "a player who already has an item is never charged for it: %s" % [charged])

func _late_purchase() -> void:
    _wipe_owned()
    var normal = main.billing.store
    var late := LateStore.new()
    main.billing.store = late
    main._open_profile_section("frames")
    await _frames(2)
    main._frame_select("legend")
    await _frames(2)
    main.launch("lights")
    await _frames(5)
    var game = main.game_root
    var waiting: bool = late.waiting.size() == 1
    if waiting:
        late.waiting[0][1].call({"ok": true, "transaction_id": "late-1", "product_id": late.waiting[0][0]})
    await _frames(4)
    _check(waiting and main.owned_avatar_frames.has("legend") and is_instance_valid(game) and main.game_root == game and game.is_inside_tree(), "a purchase approved during a game unlocks the item and does not close the game")
    if waiting:
        late.waiting[0][1].call({"ok": true, "transaction_id": "late-1", "product_id": late.waiting[0][0]})
    _check(main.purchase_ledger.size() == 1, "a repeated answer from the store counts once")
    main.billing.store = normal
    main.home()
    await _frames(3)

# A player from 60.0 with everything: all items bought with coins, and coins left over.
func _keep_what_you_have() -> void:
    _wipe_owned()
    main.coins = 1656
    main.game_win_counts = {}
    main.level_wins = {}
    main.level_stars = {}
    main.game_achievement_claimed = {}
    main.xp = 0
    main.level = 1
    main.last_rewarded_level = 1
    var old_items := {
        "theme": ["sunset", "ocean", "emerald", "rose"], "avatar": ["fox", "cat", "slime", "robot"],
        "effect": ["starlight", "ocean", "hearts"], "frame": ["bronze", "ocean", "royal", "legend"],
        "name_style": ["mint", "gold"], "decoration": ["crown", "diamonds"], "banner": ["prism", "champion"], "background": ["galaxy", "lava"]}
    for kind in old_items:
        for id in old_items[kind]:
            _owned(kind)[id] = true
    main._save()
    var old_main = main
    main = await _new_main()
    var lost: Array = []
    for kind in old_items:
        for id in old_items[kind]:
            _choose(kind, id)
            await _frames(1)
            if _equipped(kind) != id:
                lost.append("%s %s" % [kind, id])
    _check(main.coins == 1656 and main.purchase_ledger.is_empty() and lost.is_empty(), "players keep their coins and every item they bought, and can still equip them: %s" % [lost])
    main._save()
    var again = await _new_main()
    _check(again.equipped_banner == "champion" and again.equipped_name_style == "gold" and again.equipped_avatar == "robot", "they are still equipped after reopening the game")
    again.queue_free()
    old_main.queue_free()
    # A Supporter Pack bought before it had looks.
    _wipe_owned()
    main.purchase_ledger = [{"product": "supporter", "tx": "old-1", "time": 1}]
    main.coins = 10
    main._save()
    var supporter = await _new_main()
    _check(supporter.coins == 10 and supporter.owned_name_styles.has("gold") and supporter.owned_banners.has("supporter"), "an earlier Supporter Pack gets the new looks, and no coins again")
    supporter.queue_free()
    await _frames(3)

func _earned_items() -> void:
    _wipe_owned()
    main.xp = 0
    main.level = 1
    main.game_win_counts = {}
    main.level_wins = {}
    main.level_stars = {}
    main.game_achievement_claimed = {}
    var with_coins: Array = []
    var unclear: Array = []
    var still_locked: Array = []
    var kinds := {}
    for kind in KINDS:
        for item in _catalog(kind):
            if _type(item) != "earned":
                continue
            kinds[kind] = true
            main.coins = 99999
            _choose(kind, str(item["id"]))
            await _frames(1)
            if main.coins != 99999 or _owned(kind).has(str(item["id"])) or _equipped(kind) == str(item["id"]):
                with_coins.append("%s %s" % [kind, item["id"]])
            _open_page(kind)
            await _frames(1)
            var goal: int = maxi(int(item.get("levels_cleared_required", 0)), int(item.get("achievement_claims_required", 0)))
            if not _text().to_upper().contains("/ %d " % goal if goal > 0 else "LEVEL %d" % int(item["level_required"])):
                unclear.append("%s %s" % [kind, item["id"]])
    _check(kinds.size() == KINDS.size(), "every kind of cosmetic has something to earn by playing: %s" % [kinds.keys()])
    _check(with_coins.is_empty(), "coins can never buy an earned item: %s" % [with_coins])
    _check(unclear.is_empty(), "every page shows how to earn its items: %s" % [unclear])
    _clear_150_levels()
    _claim_every_achievement()
    main.xp = main._xp_for_level(50)
    main.last_rewarded_level = 50
    main._save()
    for kind in KINDS:
        for item in _catalog(kind):
            if _type(item) != "earned":
                continue
            _choose(kind, str(item["id"]))
            await _frames(1)
            if _equipped(kind) != str(item["id"]):
                still_locked.append("%s %s" % [kind, item["id"]])
    _check(still_locked.is_empty(), "reaching the goals unlocks every earned item: %s" % [still_locked])
    main.game_win_counts = {}
    main.level_wins = {}
    main.level_stars = {}
    main.game_achievement_claimed = {}

func _clear_150_levels() -> void:
    for id in ["lights", "dice", "golf"]:
        for n in range(1, 51):
            main._set_level_stat(main.level_wins, id, str(n), 1)

func _claim_every_achievement() -> void:
    for game in main.GAMES:
        for tier in main.GAME_ACHIEVEMENT_TIERS:
            main.game_achievement_claimed[str(game.id) + ":" + str(tier["id"])] = true

func _erase_keeps_purchases() -> void:
    _wipe_owned()
    main._store_buy("look_rose_theme")
    main.owned_themes["sunset"] = true
    await _frames(2)
    main.reset_progress()
    await _frames(3)
    _check(main.owned_themes.has("rose") and not main.owned_themes.has("sunset") and main.coins == 0, "Erase Everything keeps items bought with real money and clears the rest")
    main._confirm_reset_progress()
    await _frames(2)
    _check(_text().contains("real money"), "Erase Everything says that those purchases stay")

func _achievement_looks_stay_equipped() -> void:
    var reset: Array = []
    for pair in [["banner", "achievement_hunter"], ["banner", "achievement_legend"], ["decoration", "achievement_star"], ["decoration", "achievement_crown"]]:
        _claim_every_achievement()
        _choose(pair[0], pair[1])
        await _frames(1)
        main._save()
        var again = await _new_main()
        if pair[1] != (again.equipped_banner if pair[0] == "banner" else again.equipped_banner_decoration):
            reset.append(pair[1])
        again.queue_free()
        await _frames(2)
    _check(reset.is_empty(), "achievement banners and decorations stay equipped after reopening the game: %s" % [reset])

# The name preview used to be squeezed to one letter per line. Now it's a nameplate.
func _name_previews() -> void:
    main._open_profile_section("name_styles")
    await _frames(5)
    var squeezed: Array = []
    for item in main.NAME_STYLES:
        var plates: Array = main.find_child("Cosmetic_" + str(item["id"]), true, false).find_children("*", "Control", true, false).filter(func(c): return c.get_script() == main.NameArt)
        if plates.size() != 1 or plates[0].text != main.custom_player_name or plates[0].text_size < 22:
            squeezed.append(item["id"])
    _check(squeezed.is_empty(), "name style previews are readable: %s" % [squeezed])
