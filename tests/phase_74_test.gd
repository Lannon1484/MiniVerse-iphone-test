extends SceneTree
# Phase 74: the Store is four picture tiles on the Shop's front page (Game Packs, Premium, Coins, Ad Skips), each with its
# own page. The Ad Skip Pass ($4.99 a month, test store) gives 5 ad skips a day: an ad's coins without watching it.
# Every check runs, so one failure does not hide the others.
# Run through RUN_TESTS.bat (sandboxed user data).
const Main = preload("res://scripts/main.gd")
const Economy = preload("res://scripts/economy.gd")
const Rules = preload("res://scripts/monetization_rules.gd")
var failures := 0
var main


func _initialize() -> void:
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

func _find(name: String) -> Node:
    return main.find_child(name, true, false)

func _texts() -> String:
    var out := ""
    for node in main.find_children("*", "Label", true, false) + main.find_children("*", "Button", true, false):
        if not node.is_queued_for_deletion():
            out += str(node.text) + "|"
    return out

func _today() -> String:
    return Time.get_date_string_from_system()

func _now() -> int:
    return int(Time.get_unix_time_from_system())

func _new_main() -> void:
    if main != null and is_instance_valid(main):
        main.queue_free()
        await _frames(2)
    main = Main.new()
    main.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(main)
    await _frames(4)
    main.sound_enabled = false

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not directory.contains("phase_74_sandbox"):
        print("QA_FAIL not an isolated user-data directory; refusing to run")
        quit(2)
        return
    root.size = Vector2i(720, 1280)
    await _new_main()
    main.billing.store.owned = []
    main.billing.store.mode = "ok"

    # ---- the rules ----
    var pass_product: Dictionary = Rules.find("ad_skip_pass")
    _check(not pass_product.is_empty() and str(pass_product["kind"]) == "subscription" and str(pass_product["mock_price"]) == "$4.99" and str(pass_product["period"]) == "MONTH", "the Ad Skip Pass is a $4.99 monthly subscription")
    _check(Economy.AD_SKIPS_PER_DAY == 5, "it gives 5 skips a day")
    var ledger: Array = []
    var t0 := 1_800_000_000
    _check(Rules.record(ledger, "ad_skip_pass", "s1", t0) and not Rules.record(ledger, "ad_skip_pass", "s2", t0 + 100), "it can't be bought twice while it's active")
    _check(Rules.subscription_active(ledger, "ad_skip_pass", t0 + 29 * 86400) and not Rules.subscription_active(ledger, "ad_skip_pass", t0 + 31 * 86400), "it lasts a month in the test store")
    _check(Rules.record(ledger, "ad_skip_pass", "s3", t0 + 31 * 86400) and Rules.subscription_active(ledger, "ad_skip_pass", t0 + 50 * 86400), "it can be bought again once it has ended")
    var state: Dictionary = {}
    for i in range(5):
        state = Rules.record_skip(state, "2026-12-03")
    _check(Rules.skips_left(state, ledger, "2026-12-03", t0 + 40 * 86400) == 0 and Rules.skips_left(state, ledger, "2026-12-04", t0 + 40 * 86400) == 5, "5 skips a day, and they don't carry over")
    _check(Rules.skips_left({}, [], "2026-12-03", t0) == 0, "no skips without the pass")
    _check(Rules.check_skip({"day": "2026-12-03", "count": Rules.AD_DAILY_CAP}, ledger, "2026-12-03", t0 + 40 * 86400) == "cap", "a skip counts toward the day's bonus ads")
    var cleaned: Dictionary = Rules.clean_ad_state(Rules.record_ad(state, "2026-12-03", 5))
    _check(int(cleaned["skips"]) == 5 and str(cleaned["skip_day"]) == "2026-12-03" and int(cleaned["count"]) == 6, "watching an ad keeps the day's skips, and saving keeps both")

    # ---- the Shop's front page ----
    main._open_shop_category("home")
    await _frames(3)
    var tiles: Array = []
    for page in ["store_games", "store", "store_coins", "store_pass"]:
        var tile: TextureButton = main.content.find_child("StoreTile_" + page, true, false)
        if tile != null and tile.texture_normal != null and tile.size.x >= 200.0 and tile.size.y >= 160.0:
            tiles.append(page)
    _check(tiles.size() == 4, "the Shop's front page has 4 Store tiles that are easy to tap: %s" % [tiles])
    var old_button := false
    for node in main.content.find_children("*", "Button", true, false):
        old_button = old_button or str((node as Button).text).begins_with("STORE:")
    _check(not old_button, "the old gold STORE button is gone")
    _check(_texts().contains("10 / 50 GAMES OWNED") and _texts().contains("$4.99 A MONTH"), "the tiles say how many games are owned and what the pass costs")

    # ---- each page ----
    var expect := {"store_games": "Buy_games_reflex", "store": "Buy_supporter", "store_coins": "Buy_coins_small", "store_pass": "Buy_ad_skip_pass"}
    var wrong: Array = []
    for page in expect:
        main._open_shop_category("home")
        await _frames(2)
        main.content.find_child("StoreTile_" + page, true, false).pressed.emit()
        await _frames(3)
        if main.shop_category != page:
            wrong.append(page + " (the tile opened " + main.shop_category + ")")
        var tabs_ok: bool = main.content.find_child("StoreTabs", true, false) != null
        if _find(expect[page]) == null or not tabs_ok or _find("RestorePurchases") == null or main.pinned_bar.find_child("*", true, false) == null:
            wrong.append(page)
        main._open_shop_category("home")
        await _frames(2)
    _check(wrong.is_empty(), "each tile opens its page, with tabs, Restore Purchases and a pinned back button: %s" % [wrong])
    main._open_shop_category("store_games")
    await _frames(3)
    _check(Economy.game_packs().all(func(p): return _find("Buy_" + str(p["id"])) != null) and _find("Buy_coins_small") == null and _find("Buy_supporter") == null, "Game Packs lists only the 10 packs")
    main._open_shop_category("store")
    await _frames(3)
    var looks_missing: Array = main._premium_looks().filter(func(p): return _find("Buy_" + str(p["id"])) == null).map(func(p): return p["id"])
    _check(looks_missing.is_empty() and _find("Buy_games_reflex") == null and _find("Buy_coins_small") == null, "Premium lists every premium look and the Supporter Pack, and nothing else: %s" % [looks_missing])
    _find("StoreTab_store_coins").pressed.emit()
    await _frames(3)
    _check(main.shop_category == "store_coins" and _find("FreeCoinsAd") != null and _find("FreeCoinsSkip") == null, "the tabs switch pages, and without the pass there's no skip button")

    # ---- buying the pass ----
    main._open_shop_category("store_pass")
    await _frames(3)
    var subscribe: Button = _find("Buy_ad_skip_pass")
    _check(subscribe != null and subscribe.text.contains("$4.99") and subscribe.text.contains("MONTH"), "the pass says SUBSCRIBE with its monthly price (%s)" % (subscribe.text if subscribe else "missing"))
    main.coins = 0
    subscribe.pressed.emit()
    await _frames(3)
    _check(main._pass_active() and main.coins == 0 and _find("Buy_ad_skip_pass").text == "ACTIVE" and _find("Buy_ad_skip_pass").disabled, "subscribing turns it on, pays no coins, and it shows ACTIVE")
    _check(_texts().contains("5 of 5 skips left today") and _texts().contains("Renews on"), "its page shows today's skips and when it renews")

    # ---- skipping the free-coins ad ----
    main.ad_state = {}
    main.billing.ads.mode = "error"   # proves no ad is shown
    main._open_shop_category("store_coins")
    await _frames(3)
    var skip: Button = _find("FreeCoinsSkip")
    _check(skip != null and skip.text.contains("5 SKIPS LEFT"), "with the pass, the Coins page has SKIP THE AD")
    skip.pressed.emit()
    await _frames(3)
    _check(main.coins == Rules.FREE_COINS_AD and main._skips_left() == 4 and Rules.ads_today(main.ad_state, _today()) == 1, "a skip pays the coins without an ad, and uses a skip and one of the day's ads")
    _find("FreeCoinsSkip").pressed.emit()
    await _frames(3)
    _check(main.coins == 2 * Rules.FREE_COINS_AD, "skips don't wait between ads")
    main.ad_state = {"day": _today(), "count": 2, "skip_day": _today(), "skips": 5}
    main._open_shop_category("store_coins")
    await _frames(3)
    _check(_find("FreeCoinsSkip") == null, "with no skips left, the button is gone")

    # ---- skipping the bonus ad after a round ----
    main.ad_state = {}
    main.coins = 0
    main._results("fast", 100, 6, false, 30, 1, 1, 50, true)
    await _frames(4)
    var result_skip: Button = _find("ResultSkipButton")
    _check(result_skip != null and _find("ResultAdButton") != null, "after a round, SKIP THE AD sits under the bonus ad")
    if result_skip != null:
        var before: int = main.coins
        result_skip.pressed.emit()
        await _frames(2)
        var bonus: int = Rules.bonus_for(6)
        _check(main.coins == before + bonus and result_skip.disabled and not _find("ResultAdButton").visible and main._skips_left() == 4, "it pays the bonus once, without the ad, and the ad button goes away")
    main.billing.ads.mode = "ok"

    # ---- saving, restoring, ending ----
    main._save()
    await _new_main()
    main.billing.store.owned = ["ad_skip_pass"]
    _check(main._pass_active() and main._skips_left() == 4, "the pass and today's skips are kept after reopening")
    main.purchase_ledger.clear()
    main._restore_purchases()
    await _frames(2)
    _check(main._pass_active(), "Restore Purchases brings back an active pass")
    main.purchase_ledger = [{"product": "ad_skip_pass", "tx": "old", "time": _now() - 31 * 86400}]
    _check(not main._pass_active() and main._skips_left() == 0, "when it ends, there are no more skips")
    main._open_shop_category("store_pass")
    await _frames(3)
    _check(not _find("Buy_ad_skip_pass").disabled and _texts().contains("Not active"), "and it can be subscribed to again")

    print("QA_RESULT=%s failures=%d" % ["PASS" if failures == 0 else "FAIL", failures])
    quit(0 if failures == 0 else 1)
