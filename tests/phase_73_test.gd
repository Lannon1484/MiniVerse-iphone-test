extends SceneTree
# Phase 73: 10 games come with the app. The other 40 are bought one at a time for coins, or 4 at a time in a pack for
# real money (the test store: nothing is charged). Games played before they went on sale stay the player's.
# Every check runs, so one failure does not hide the others.
# Run through RUN_TESTS.bat (sandboxed user data).
const Main = preload("res://scripts/main.gd")
const Economy = preload("res://scripts/economy.gd")
const Rules = preload("res://scripts/monetization_rules.gd")
const SETTLE := 6
var failures := 0
var main


func _initialize() -> void:
    create_timer(90.0).timeout.connect(_watchdog)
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
    return main.content.find_child(name, true, false)

func _texts() -> String:
    var out := ""
    for node in main.content.find_children("*", "Label", true, false) + main.content.find_children("*", "Button", true, false):
        if not node.is_queued_for_deletion():
            out += str(node.text) + "|"
    return out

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
    if not directory.contains("phase_73_sandbox"):
        print("QA_FAIL not an isolated user-data directory; refusing to run")
        quit(2)
        return
    root.size = Vector2i(720, 1280)
    await _new_main()
    main.billing.store.owned = []
    main.billing.store.mode = "ok"

    # ---- the rules ----
    var first_ten: Array = []
    for i in range(10):
        first_ten.append(str(main.GAMES[i].id))
    _check(Economy.FREE_GAMES == first_ten, "the 10 games that come with the app are the first 10: %s" % [Economy.FREE_GAMES])
    var packs: Array = Economy.game_packs()
    var in_packs: Array = []
    var bad_packs: Array = []
    for pack in packs:
        var ids: Array = pack["unlocks"].map(func(u): return str(u["id"]))
        in_packs.append_array(ids)
        if ids.size() != 4 or str(pack["kind"]) != "non_consumable" or str(pack["mock_price"]) != "$1.99" or int(pack["coins"]) != 0:
            bad_packs.append(pack["id"])
        for id in ids:
            if not str(pack["blurb"]).contains(main._game_name(id)):
                bad_packs.append("%s doesn't name %s" % [pack["id"], id])
    var for_sale: Array = main.GAMES.map(func(g): return str(g.id)).filter(func(id): return not Economy.FREE_GAMES.has(id))
    var unsold: Array = for_sale.filter(func(id): return in_packs.count(id) != 1)
    _check(packs.size() == 10 and bad_packs.is_empty(), "10 packs of 4 games, $1.99 each, naming their games: %s" % [bad_packs])
    _check(for_sale.size() == 40 and unsold.is_empty() and in_packs.size() == 40, "each of the other 40 games is in exactly one pack: %s" % [unsold])
    _check(Economy.GAME_PRICE == 500, "a game costs 500 coins on its own")

    # ---- a new player owns the 10 ----
    var owned: Array = main.GAMES.filter(func(g): return main._game_owned(str(g.id))).map(func(g): return str(g.id))
    _check(owned == first_ten and main._owned_game_count() == 10, "a new player owns the 10 free games and no others: %s" % [owned])

    # Starting a locked game opens its page instead.
    main.launch("pipes")
    await _frames(SETTLE)
    _check(not is_instance_valid(main.game_root) and main.library_detail_id == "pipes", "starting a locked game opens its page, not the game")
    _check(_find("BuyWithCoins") != null and str(_find("BuyWithCoins").text).contains("500 COINS"), "its page has UNLOCK: 500 COINS")
    _check(_find("Buy_games_logic") != null and _texts().contains("LOGIC GAMES PACK") and _texts().contains("THIS GAME IS LOCKED"), "and offers the pack it comes in")
    _check(_find("ChooseLevelButton") == null, "and no CHOOSE LEVEL while it's locked")
    main.level_picker_page("pipes")
    await _frames(2)
    _check(main.content.find_child("LevelGrid", true, false) == null, "its level picker can't be opened either")

    # Free games still start.
    main.launch("merge")
    await _frames(SETTLE)
    _check(is_instance_valid(main.game_root), "a free game starts as before")
    main.library()
    await _frames(SETTLE)

    # The Games page marks the locked ones.
    main.library_query = "pipe"
    main._library_refresh()
    await _frames(3)
    _check(_find("Unlock_pipes") != null and _find("LockBadge") != null and _texts().contains("LOCKED  •  500 COINS"), "the Games page shows a padlock, the price and UNLOCK on locked games")
    main.library_query = "merge"
    main._library_refresh()
    await _frames(3)
    _check(_find("LockBadge") == null and _texts().contains("▶ PLAY"), "free games show PLAY")
    main.library_query = ""
    main._library_refresh()
    await _frames(2)
    _check(_texts().contains("10 OF 50 GAMES OWNED"), "the Games page says how many games are owned")

    # ---- buying one game with coins ----
    main.coins = 499
    main.library_game_page("pipes")
    await _frames(2)
    _find("BuyWithCoins").pressed.emit()
    await _frames(2)
    _check(main.coins == 499 and not main._game_owned("pipes"), "with too few coins, nothing is bought")
    main.coins = 650
    _find("BuyWithCoins").pressed.emit()
    await _frames(3)
    _check(main.coins == 150 and main._game_owned("pipes"), "with 500 coins, the game is bought (%d coins left)" % main.coins)
    _check(main.library_detail_id == "pipes" and _find("ChooseLevelButton") != null and _find("BuyWithCoins") == null and _texts().contains("▶ PLAY"), "its page now has PLAY and CHOOSE LEVEL")
    main.launch("pipes")
    await _frames(SETTLE)
    _check(is_instance_valid(main.game_root), "and the game starts")
    main.library()
    await _frames(SETTLE)

    # ---- buying a pack ----
    main.library_game_page("dodge")
    await _frames(2)
    var pack_button: Button = _find("Buy_games_reflex")
    _check(pack_button != null and pack_button.text.contains("$1.99"), "Neon Dodge's page sells the Reflex pack for $1.99 (%s)" % (pack_button.text if pack_button else "missing"))
    if pack_button != null:
        pack_button.pressed.emit()
        await _frames(3)
    var reflex: Array = ["dodge", "fruit", "runner", "slicer"]
    _check(reflex.all(func(id): return main._game_owned(id)), "buying the pack unlocks its 4 games")
    _check(main.coins == 150 and Rules.has_purchase(main.purchase_ledger, "games_reflex"), "it costs no coins, and the purchase is recorded")
    _check(main.library_detail_id == "dodge" and _texts().contains("▶ PLAY"), "the page stays open and now has PLAY")

    # The store lists the packs, and a pack of games the player owns says OWNED.
    main.owned_games["lights"] = true
    main.owned_games["flood"] = true
    main._open_shop_category("store_games")   # 74.0: the Store's Game Packs page
    await _frames(3)
    var listed: Array = packs.filter(func(p): return main.content.find_child("Product_" + str(p["id"]), true, false) != null)
    _check(listed.size() == 10 and _texts().contains("GAME PACKS"), "the store lists all 10 game packs")
    var bought: Button = main.content.find_child("Buy_games_reflex", true, false)
    _check(bought != null and bought.disabled and bought.text == "OWNED", "a bought pack says OWNED")
    _check(_texts().contains("You already own 3 of them."), "a pack says when some of its games are already owned (Pipe Flow, Lantern Lights, Paint Flood)")
    main.owned_games.erase("lights")
    main.owned_games.erase("flood")

    # ---- saved, restored and erased ----
    main._save()
    await _new_main()
    _check(main._game_owned("pipes") and main._game_owned("runner") and not main._game_owned("gems"), "bought games are still owned after reopening")
    # A new phone: the save knows nothing, but the store account owns the pack.
    main.purchase_ledger.clear()
    main.owned_games.clear()
    main.billing.store.owned = ["games_reflex"]
    main._restore_purchases()
    await _frames(2)
    _check(reflex.all(func(id): return main._game_owned(id)) and not main._game_owned("pipes"), "Restore Purchases brings the pack's games back (coin games aren't in the store)")
    main.owned_games["pipes"] = true
    main.reset_progress()
    await _frames(2)
    _check(reflex.all(func(id): return main._game_owned(id)) and not main._game_owned("pipes") and main.coins == 0, "Erase Everything keeps games bought with real money, and erases games bought with coins")

    # ---- an older save keeps the games it has played ----
    var old_save := {"save_version": 2, "achievement_rules": 2, "coins": 40, "game_play_counts": {"gems": 3, "fast": 2}, "best_scores": {"orbit": 120}, "level_records": {"maze": {"1": 50}}}
    var file := FileAccess.open(Main.SAVE_PATH, FileAccess.WRITE)
    file.store_string(JSON.stringify(old_save))
    file.close()
    main.billing.store.owned = []
    await _new_main()
    _check(main._game_owned("gems") and main._game_owned("orbit") and main._game_owned("maze"), "games played before 73.0 stay unlocked, so no progress is lost")
    _check(not main._game_owned("pipes") and not main._game_owned("dice"), "games never played are locked")

    # ---- missions, the daily game and Random only use owned games ----
    var picked: Array = []
    for n in range(400):
        var id: String = main._owned_mission_game(n)
        if not main._game_owned(id):
            picked.append(id)
    _check(picked.is_empty(), "daily missions and the daily game only pick owned games: %s" % [picked])
    var feature: String = str(main._daily_feature()["id"])
    var spotlight: Array = main._mission_definitions().filter(func(m): return m.has("game")).map(func(m): return str(m["game"]))
    _check(main._game_owned(feature) and spotlight.all(func(id): return main._game_owned(id)), "today's featured game and missions are owned (%s, %s)" % [feature, spotlight])
    var randoms: Array = []
    for i in range(40):
        main._random_game()
        await _frames(1)
        randoms.append(main.game_id)
    _check(randoms.all(func(id): return main._game_owned(id)), "a random game is always an owned one")

    print("QA_RESULT=%s failures=%d" % ["PASS" if failures == 0 else "FAIL", failures])
    quit(0 if failures == 0 else 1)
