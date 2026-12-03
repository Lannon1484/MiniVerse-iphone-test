extends SceneTree
# Phase 65.2: buttons in the Shop, and on the pages for looks in Profile and Settings, don't jump to the top.
# Presses the real buttons from partway down the page. Every check runs, so one failure does not hide the others.
# Run through RUN_TESTS.bat (sandboxed user data).
const Main = preload("res://scripts/main.gd")
# Enough for any page to finish opening.
const SETTLE := 14
var failures := 0
var main
# The frames where the page could be seen in the wrong place.
var flashes: Array = []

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

func _place() -> int:
    return main.lobby_scroll.scroll_vertical

func _find(text: String, nth: int = 0) -> Button:
    # 73.2: a pinned back button is in the strip under the header.
    for node in main.content.find_children("*", "Button", true, false) + main.pinned_bar.find_children("*", "Button", true, false):
        if (node as Button).text.begins_with(text) and not (node as Button).disabled:
            if nth == 0:
                return node
            nth -= 1
    return null

# The Shop, Home and other buttons along the bottom.
func _nav(text: String) -> Button:
    for node in main.find_children("*", "Button", true, false):
        if (node as Button).text == text and not node.is_queued_for_deletion() and not main.content.is_ancestor_of(node):
            return node
    return null

# Scrolls until the button is in view, and returns how far down that is.
func _show(button: Control) -> int:
    main.lobby_scroll.scroll_vertical = maxi(int(button.global_position.y - main.content.global_position.y) - 500, 0)
    await _frames(2)
    return _place()

# Presses a button, then waits for the page. Nobody should see it anywhere except at "place".
func _press(button: Button, place: int) -> void:
    var text: String = button.text
    var seen := false
    button.pressed.emit()
    for i in range(SETTLE):
        await process_frame
        if not seen and place > 0 and main.lobby_scroll.modulate.a > 0.0 and absi(_place() - place) > 1:
            seen = true
            flashes.append("%s: %d, not %d" % [text, _place(), place])

func _toast_says(text: String) -> bool:
    for node in main.get_children():
        if node is PanelContainer and not node.is_queued_for_deletion() and node.get_child(0) is Label and text in (node.get_child(0) as Label).text:
            var box: Rect2 = node.get_global_rect()
            return Rect2(Vector2.ZERO, Vector2(root.size)).encloses(box) and node.mouse_filter == Control.MOUSE_FILTER_IGNORE
    return false

func _stays(what: String, button: Button, message: String = "") -> void:
    if button == null:
        _check(false, what + ": the button is missing")
        return
    var before: int = await _show(button)
    await _press(button, before)
    _check(before > 0 and absi(_place() - before) <= 1, "%s keeps your place (%d -> %d)" % [what, before, _place()])
    if message != "":
        _check(_toast_says(message), "%s: the message can be seen there, and never blocks taps" % what)

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not directory.contains("phase_65_2_sandbox"):
        print("QA_FAIL not an isolated user-data directory; refusing to run")
        quit(2)
        return
    root.size = Vector2i(720, 1280)
    main = Main.new()
    main.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(main)
    await _frames(5)
    main.sound_enabled = false
    main.purchase_ledger = []
    main.ad_state = {}
    main.coins = 5000
    await _previews()
    await _shop()
    await _store()
    await _other_pages()
    _check(flashes.is_empty(), "the page is never seen jumping: %s" % [flashes])
    _check(main.lobby_scroll.modulate.a == 1.0, "the page is shown again afterwards")
    main.queue_free()
    await _frames(4)
    print("PHASE_65_2_TEST failures=%d" % failures)
    quit(1 if failures > 0 else 0)

# Opens a preview from the shop. Returns how far down the shop was.
func _open_preview(category: String, button_name: String) -> int:
    main._open_shop_category(category)
    await _frames(SETTLE)
    var button: Button = main.content.find_child(button_name, true, false)
    var place: int = await _show(button)
    button.pressed.emit()
    await _frames(SETTLE)
    return place

func _previews() -> void:
    for pair in [["themes", "Preview_sakura"], ["avatars", "PreviewAvatar_ghost"], ["store", "Preview_rose"]]:
        var what := "after a preview from %s" % pair[0]
        var place: int = await _open_preview(pair[0], pair[1])
        var back: Button = main.find_child("PreviewBack", true, false)
        var bottom: float = main.lobby_scroll.get_global_rect().end.y
        _check(_place() == 0 and back.get_global_rect().end.y <= bottom, "%s: Back can be seen without scrolling (%d of %d)" % [what, back.get_global_rect().end.y, bottom])
        await _press(back, place)
        _check(place > 0 and absi(_place() - place) <= 1, "%s, Back keeps your place (%d -> %d)" % [what, place, _place()])
        place = await _open_preview(pair[0], pair[1])
        main.lobby_scroll.scroll_vertical = 60
        _nav("Shop").pressed.emit()
        await _frames(SETTLE)
        _check(main.shop_category == "home" and _place() == 0, "%s, the Shop tab opens the Shop's front page (74.1)" % what)
    # Several in a row, without scrolling back down.
    var first: int = await _open_preview("themes", "Preview_candy")
    for id in ["frost", "candy", "emerald"]:
        await _press(main.find_child("PreviewBack", true, false), first)
        main.content.find_child("Preview_" + id, true, false).pressed.emit()
        await _frames(SETTLE)
    await _press(main.find_child("PreviewBack", true, false), first)
    _check(first > 0 and absi(_place() - first) <= 1, "previewing several themes in a row keeps your place (%d -> %d)" % [first, _place()])
    # Buying and equipping from the preview.
    var place: int = await _open_preview("themes", "Preview_emerald")
    await _press(main.find_child("PreviewAction", true, false), place)
    _check(main.equipped_theme == "emerald" and absi(_place() - place) <= 1 and _toast_says("Emerald Magic"), "buying a coin theme from its preview keeps your place, and says so (%d -> %d)" % [place, _place()])
    main.billing.store.mode = "cancel"
    place = await _open_preview("themes", "Preview_coral")
    await _press(main.find_child("PreviewAction", true, false), place)
    _check(absi(_place() - place) <= 1 and _toast_says("not charged"), "cancelling a purchase from a preview keeps your place, and says you weren't charged (%d -> %d)" % [place, _place()])
    main.billing.store.mode = "ok"

func _shop() -> void:
    main._open_shop_category("themes")
    await _frames(SETTLE)
    await _stays("buying a theme", _find("BUY FOR", 2), "Unlocked and equipped")
    await _stays("equipping a theme", _find("EQUIP", 0), "Equipped")
    await _stays("test-buying a theme", _find("BUY  TEST", 5), "Thank you!")
    main._open_shop_category("avatars")
    await _frames(SETTLE)
    await _stays("buying an avatar", _find("BUY FOR", 3), "Unlocked and equipped")
    # Tabs and filters stay under your finger.
    var moved: Array = []
    for text in ["THEMES", "AVATARS", "OWNED", "AVAILABLE", "ALL"]:
        main.lobby_scroll.scroll_vertical = 150
        await _frames(2)
        var button: Button = _find(text)
        var spot: float = button.global_position.y
        var before: int = _place()
        await _press(button, before)
        if before == 0 or absf(_find(text).global_position.y - spot) > 1.0:
            moved.append("%s %d -> %d" % [text, spot, _find(text).global_position.y])
    _check(moved.is_empty(), "shop tabs and filters stay where you tapped them: %s" % [moved])
    # Leaving and coming back.
    main._open_shop_category("themes", 0)
    await _frames(SETTLE)
    main.lobby_scroll.scroll_vertical = 1500
    await _frames(2)
    _nav("Home").pressed.emit()
    await _frames(SETTLE)
    _check(_place() == 0, "other pages still open at the top")
    _nav("Shop").pressed.emit()
    await _frames(SETTLE)
    _check(main.shop_category == "home" and _place() == 0, "coming back to the Shop from another tab opens its front page (74.1)")
    main._open_shop_category("themes", 0)
    await _frames(SETTLE)
    main.lobby_scroll.scroll_vertical = 1500
    await _frames(2)
    _nav("Home").pressed.emit()
    await _frames(SETTLE)
    main.shop(1500)
    main.shop()
    main.shop()
    await _frames(1)
    main.shop()
    await _frames(SETTLE)
    _check(_place() == 1500, "tapping before the page has finished opening keeps your place (%d)" % _place())
    _nav("Shop").pressed.emit()
    await _frames(SETTLE)
    _check(main.shop_category == "home" and _place() == 0, "tapping the Shop tab while the Shop is open goes to its front page, at the top")
    main._open_shop_category("themes", 0)
    await _frames(SETTLE)
    main.lobby_scroll.scroll_vertical = 1500
    await _frames(2)
    _find("BACK TO SHOP").pressed.emit()
    await _frames(SETTLE)
    _check(main.shop_category == "home" and _place() == 0, "BACK TO SHOP opens the category page at the top")

func _store() -> void:
    main._open_shop_category("store_coins")   # 74.0: coins, free coins and restore are on the Store's Coins page
    await _frames(SETTLE)
    await _stays("buying coins", main.find_child("Buy_coins_small", true, false), "+500 coins")
    await _stays("watching an ad", main.find_child("FreeCoinsAd", true, false), "Thanks for watching")
    await _stays("restoring purchases", main.find_child("RestorePurchases", true, false), "restore")
    main._toast("Gone soon")
    var toast: Node = main.get_child(main.get_child_count() - 1)
    _check(_toast_says("Gone soon"), "a message shows")
    await create_timer(5.0).timeout
    _check(not is_instance_valid(toast), "then goes away by itself")

func _other_pages() -> void:
    main._open_shop_category("home")
    await _frames(SETTLE)
    var tried := ""
    for kind in main.Economy.CATALOGS:
        for item in main.Economy.CATALOGS[kind]:
            if tried == "" and main._in_bundle(item) and not main._item_owned(kind, item):
                tried = str(item["name"])
                main._choose_cosmetic(kind, str(item["id"]))
    await _frames(SETTLE)
    var pack: Control = main.find_child("Product_supporter", true, false)
    _check(tried != "" and pack != null and main.lobby_scroll.get_global_rect().encloses(pack.get_global_rect()) and _place() > 0, "SEE SUPPORTER PACK goes straight to the pack (%s)" % tried)
    main.level = 60
    main.owned_avatar_frames = {"classic": true}
    main.owned_name_styles = {"classic": true}
    for page in [["frames", "frame"], ["name_styles", "name_style"], ["decorations", "decoration"], ["banners", "banner"]]:
        main._open_profile_section(page[0])
        await _frames(SETTLE)
        await _check_page(page[0], page[1])
    main._settings_page("backgrounds")
    await _frames(SETTLE)
    await _check_page("backgrounds", "background")
    main._open_profile_section("titles")
    await _frames(SETTLE)
    await _reopens("titles", func(): main._equip_profile_title("explorer"), "Now displaying")
    main._open_profile_section("badges")
    await _frames(SETTLE)
    await _reopens("badges", func(): main._equip_profile_badge(str(main.PROFILE_BADGES[0]["id"])), "Now displaying")
    main._open_profile_section("showcase")
    await _frames(SETTLE)
    await _stays("SHOW MORE in the showcase", _find("SHOW MORE"))
    await _stays("choosing a showcase game", _find("FEATURE", 8), "Featured game updated")

# Equipping an item the player already has.
func _check_page(page: String, kind: String) -> void:
    var items: Array = main.Economy.CATALOGS[kind]
    main._owned_items(kind)[str(items[0]["id"])] = true
    await _reopens(page, func(): main._choose_cosmetic(kind, str(items[0]["id"])), "Equipped")

func _reopens(page: String, change: Callable, message: String) -> void:
    main.lobby_scroll.scroll_vertical = 300
    await _frames(2)
    var before: int = _place()
    change.call()
    await _frames(SETTLE)
    _check(before > 0 and absi(_place() - before) <= 1 and _toast_says(message), "the %s page keeps your place, and its message can be seen (%d -> %d)" % [page, before, _place()])
