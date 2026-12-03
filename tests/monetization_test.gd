extends SceneTree
# Phase 59: monetization rules, mock providers, Coin Store, results ad bonus and Restore Purchases. Mock providers only: no real money, no real ads.
const Probe = preload("res://tests/reward_probe_main.gd")
const Rules = preload("res://scripts/monetization_rules.gd")
const Money = preload("res://scripts/monetization.gd")


func _initialize() -> void:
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

func _has(main: Node, needle: String) -> bool:
    var labels: Array = []
    _collect(main, labels, "Label")
    for l in labels:
        if str((l as Label).text).contains(needle):
            return true
    var buttons: Array = []
    _collect(main, buttons, "Button")
    for b in buttons:
        if str((b as Button).text).contains(needle):
            return true
    return false

func _frames(n: int) -> void:
    for i in range(n):
        await process_frame

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not _check(directory.contains("phase_59_monetization_sandbox"), "isolated user-data directory"):
        return

    # ---- rules: products ----
    if not _check(Rules.PRODUCTS.size() == 65 and not Rules.find("coins_small").is_empty() and Rules.find("nope").is_empty(), "product catalogue"):
        return
    var ledger: Array = []
    if not _check(Rules.can_buy("coins_small", ledger) and Rules.can_buy("supporter", ledger) and not Rules.can_buy("nope", ledger), "can buy anything that exists"):
        return
    if not _check(Rules.record(ledger, "coins_small", "t1", 100) and Rules.record(ledger, "coins_small", "t2", 101) and ledger.size() == 2, "consumables can be bought again"):
        return
    if not _check(not Rules.record(ledger, "coins_small", "t1", 102) and ledger.size() == 2, "a repeated transaction id is ignored"):
        return
    if not _check(not Rules.record(ledger, "coins_small", "", 102) and not Rules.record(ledger, "nope", "t9", 102), "empty transaction or unknown product is refused"):
        return
    if not _check(Rules.record(ledger, "supporter", "t3", 103) and not Rules.can_buy("supporter", ledger) and not Rules.record(ledger, "supporter", "t4", 104) and Rules.is_supporter(ledger), "one-time product is bought once"):
        return
    # restore
    if not _check(Rules.restore_plan(["supporter"], []) == ["supporter"] and Rules.restore_plan(["supporter"], ledger).is_empty(), "restore only adds what is missing"):
        return
    if not _check(Rules.restore_plan(["coins_small", "nope", "supporter", "supporter"], []) == ["supporter"], "restore ignores consumables, unknown ids and duplicates"):
        return
    # ads
    var ads: Dictionary = {}
    if not _check(Rules.check_ad(ads, "2026-11-16", 1000) == "ok" and Rules.ads_left(ads, "2026-11-16") == Rules.AD_DAILY_CAP, "a fresh day allows ads"):
        return
    ads = Rules.record_ad(ads, "2026-11-16", 1000)
    if not _check(Rules.check_ad(ads, "2026-11-16", 1000 + Rules.AD_COOLDOWN_S - 1) == "cooldown" and Rules.check_ad(ads, "2026-11-16", 1000 + Rules.AD_COOLDOWN_S) == "ok", "cooldown between ads"):
        return
    var t := 1000
    for i in range(Rules.AD_DAILY_CAP - 1):
        t += 100
        ads = Rules.record_ad(ads, "2026-11-16", t)
    if not _check(Rules.check_ad(ads, "2026-11-16", t + 1000) == "cap" and Rules.ads_left(ads, "2026-11-16") == 0 and Rules.check_ad(ads, "2026-11-17", t + 1000) == "ok", "daily cap resets on a new day"):
        return
    if not _check(Rules.bonus_for(0) == 0 and Rules.bonus_for(1) == Rules.BONUS_MIN and Rules.bonus_for(40) == 40 and Rules.bonus_for(99999) == Rules.BONUS_MAX, "bonus is clamped"):
        return
    # untrusted saves
    var dirty: Array = [{"product": "supporter", "tx": "a", "time": 5}, {"product": "supporter", "tx": "b", "time": 6}, {"product": "ghost", "tx": "c"}, {"product": "coins_small", "tx": "a"}, "junk", {"product": "coins_large", "tx": ""}]
    var cleaned: Array = Rules.clean_ledger(dirty)
    if not _check(cleaned.size() == 1 and Rules.clean_ledger("x").is_empty() and Rules.clean_ledger(null).is_empty(), "clean ledger drops bad rows"):
        return
    var cleaned_ads: Dictionary = Rules.clean_ad_state({"day": 5, "count": -3, "last": "x"})
    if not _check(int(cleaned_ads["count"]) == 0 and Rules.clean_ad_state("x").is_empty(), "clean ad state"):
        return

    # ---- mock providers ----
    var money = Money.new()
    var got: Array = []
    money.store.purchase("coins_small", func(r): got.append(r))
    money.store.mode = "cancel"
    money.store.purchase("coins_small", func(r): got.append(r))
    money.store.mode = "error"
    money.store.purchase("coins_small", func(r): got.append(r))
    money.store.mode = "ok"
    money.store.purchase("supporter", func(r): got.append(r))
    if not _check(got.size() == 4 and got[0]["ok"] and str(got[0]["transaction_id"]).begins_with("mock-") and got[1]["error"] == "cancelled" and got[2]["error"] == "error" and money.store.owned == ["supporter"], "mock store modes"):
        return
    var restored: Array = []
    money.store.restore(func(r): restored.append(r))
    if not _check(restored[0]["ok"] and restored[0]["products"] == ["supporter"], "mock restore returns owned one-time products"):
        return
    var ad_results: Array = []
    for mode in ["ok", "cancel", "no_fill", "error"]:
        money.ads.mode = mode
        money.ads.show_rewarded("x", func(r): ad_results.append(r))
    if not _check(ad_results[0]["completed"] and not ad_results[1]["completed"] and ad_results[2]["error"] == "no_fill" and not ad_results[3]["ok"], "mock ad modes"):
        return

    # ---- the Coin Store in the game ----
    var main = Probe.new()
    main.sound_enabled = false
    root.add_child(main)
    await _frames(4)
    main.coins = 100
    main.purchase_ledger = []
    main.ad_state = {}
    main.shop_message = ""
    # 74.0: coin packs and free coins are on the Store's Coins page, and the Supporter Pack on its Premium page.
    main._open_shop_category("store_coins")
    await _frames(3)
    if not _check(_has(main, "TEST MODE") and main.find_child("Buy_coins_small", true, false) != null and main.find_child("RestorePurchases", true, false) != null and main.find_child("FreeCoinsAd", true, false) != null, "the Coins page shows packs, test-mode notice, free coins and restore"):
        return
    main.find_child("Buy_coins_small", true, false).pressed.emit()
    await _frames(3)
    if not _check(main.coins == 600 and main.purchase_ledger.size() == 1 and _has(main, "+500 coins"), "buying a pack adds its coins once"):
        return
    main.billing.store.mode = "cancel"
    main.find_child("Buy_coins_small", true, false).pressed.emit()
    await _frames(3)
    if not _check(main.coins == 600 and main.purchase_ledger.size() == 1 and _has(main, "cancelled"), "cancelled purchase changes nothing"):
        return
    main.billing.store.mode = "error"
    main.find_child("Buy_coins_small", true, false).pressed.emit()
    await _frames(3)
    if not _check(main.coins == 600 and _has(main, "went wrong"), "failed purchase changes nothing"):
        return
    main.billing.store.mode = "ok"
    main._open_shop_category("store")
    await _frames(3)
    main.find_child("Buy_supporter", true, false).pressed.emit()
    await _frames(3)
    if not _check(main.coins == 2100 and Rules.is_supporter(main.purchase_ledger) and main.find_child("Buy_supporter", true, false).disabled, "supporter pack pays once and becomes OWNED"):
        return
    # restore on a fresh install: item returns, coins do not
    main.purchase_ledger = []
    main.find_child("RestorePurchases", true, false).pressed.emit()
    await _frames(3)
    if not _check(main.coins == 2100 and Rules.is_supporter(main.purchase_ledger) and _has(main, "Restored"), "restore brings the pack back without paying coins again"):
        return
    main.find_child("RestorePurchases", true, false).pressed.emit()
    await _frames(3)
    if not _check(main.coins == 2100 and main.purchase_ledger.size() == 1 and _has(main, "Nothing to restore"), "a second restore does nothing"):
        return
    # free-coins ad
    main._open_shop_category("store_coins")
    await _frames(3)
    main.find_child("FreeCoinsAd", true, false).pressed.emit()
    await _frames(3)
    if not _check(main.coins == 2110 and Rules.ads_today(main.ad_state, Time.get_date_string_from_system()) == 1, "free-coins ad pays and is counted"):
        return
    main.find_child("FreeCoinsAd", true, false).pressed.emit()
    await _frames(3)
    if not _check(main.coins == 2110 and _has(main, "wait a moment"), "the cooldown blocks an immediate second ad"):
        return
    main.ad_state = {"day": Time.get_date_string_from_system(), "count": Rules.AD_DAILY_CAP, "last": 0}
    main.find_child("FreeCoinsAd", true, false).pressed.emit()
    await _frames(3)
    if not _check(main.coins == 2110 and _has(main, "all %d bonus ads" % Rules.AD_DAILY_CAP), "the daily cap blocks ads"):
        return
    main.ad_state = {}
    main.billing.ads.mode = "cancel"
    main.find_child("FreeCoinsAd", true, false).pressed.emit()
    await _frames(3)
    if not _check(main.coins == 2110 and _has(main, "closed early") and Rules.ads_today(main.ad_state, Time.get_date_string_from_system()) == 0, "closing an ad early pays nothing and uses no allowance"):
        return
    main.billing.ads.mode = "no_fill"
    main.find_child("FreeCoinsAd", true, false).pressed.emit()
    await _frames(3)
    if not _check(main.coins == 2110 and _has(main, "No ad is available"), "no ad available pays nothing"):
        return
    main.billing.ads.mode = "ok"

    # ---- results screen bonus ----
    main.coins = 0
    main.ad_state = {}
    main._results_page("fast", 100, 40, false, 10, 3, 1, 50, true)
    await _frames(3)
    var ad_button: Button = main.find_child("ResultAdButton", true, false)
    if not _check(ad_button != null and ad_button.text.contains("+40"), "results screen offers a matching bonus ad"):
        return
    ad_button.pressed.emit()
    await _frames(3)
    if not _check(main.coins == 40 and ad_button.disabled == true and ad_button.text.contains("ADDED"), "result bonus pays once"):
        return
    main._results_page("fast", 0, 0, false, 0, 0, 1, 50, false)
    await _frames(3)
    if not _check(main.find_child("ResultAdButton", true, false) == null, "no bonus ad when the round paid nothing"):
        return

    # ---- settings restore + save round trip ----
    main.purchase_ledger = []
    main.billing.store.owned = ["supporter"]
    main._settings_page("about")
    await _frames(3)
    var restore_button: Button = null
    var buttons: Array = []
    _collect(main, buttons, "Button")
    for b in buttons:
        if (b as Button).text == "RESTORE":
            restore_button = b
    if not _check(restore_button != null, "settings has a Restore Purchases row"):
        return
    restore_button.pressed.emit()
    await _frames(3)
    if not _check(Rules.is_supporter(main.purchase_ledger) and _has(main, "Restored"), "restore from settings works"):
        return
    main.purchase_ledger = [{"product": "coins_large", "tx": "z1", "time": 7}]
    main.ad_state = {"day": "2026-11-16", "count": 2, "last": 99}
    main._save()
    var again = Probe.new()
    again.sound_enabled = false
    root.add_child(again)
    await _frames(4)
    if not _check(again.purchase_ledger.size() == 1 and str(again.purchase_ledger[0]["tx"]) == "z1" and int(again.ad_state["count"]) == 2, "ledger and ad allowance survive a save and load"):
        return
    print("QA_DONE monetization")
    quit(0)
